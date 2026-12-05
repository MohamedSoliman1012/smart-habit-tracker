import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/habit_database.dart';
import '../models/habit.dart';

/// Shared app state for habits (Lecture 7: ChangeNotifier + Provider).
/// The model owns the data, calls notifyListeners(), and widgets rebuild.
class HabitProvider extends ChangeNotifier {
  HabitProvider({HabitDatabase? database})
      : _db = database ?? HabitDatabase.instance;
  final HabitDatabase _db;

  List<Habit> _habits = [];
  /// habit id -> the days it was completed ("yyyy-MM-dd").
  Map<int, Set<String>> _logs = {};
  bool _loading = true;
  String? _error;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get isLoading => _loading;
  String? get error => _error;

  Map<int, Set<String>> get logs => Map.unmodifiable(_logs);

  int get total => _habits.length;
  int get doneCount => _habits.where((h) => h.isDone).length;
  double get progress => total == 0 ? 0 : doneCount / total;

  List<Habit> byCategory(String? category) => category == null
      ? habits
      : _habits.where((h) => h.category == category).toList();

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _habits = await _db.getAll();
      _logs = await _db.getLogs();
    } catch (e) {
      _error = 'Could not load habits: $e';
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> add(Habit habit) async {
    final id = await _db.insert(habit);
    final saved = habit.copyWith(id: id);
    _habits.insert(0, saved);
    final day = saved.doneOn;
    if (day != null) {
      await _db.setLog(id, day, true);
      _logs.putIfAbsent(id, () => <String>{}).add(day);
    }
    notifyListeners();
  }

  Future<void> edit(Habit habit) async {
    await _db.update(habit);
    final i = _habits.indexWhere((h) => h.id == habit.id);
    if (i != -1) _habits[i] = habit;
    notifyListeners();
  }

  Future<void> remove(int id) async {
    await _db.delete(id);
    await _db.deleteLogsFor(id);
    _habits.removeWhere((h) => h.id == id);
    _logs.remove(id);
    notifyListeners();
  }

  /// Mark a habit Done / Not Done for today.
  /// Two things change: the habit row (done_on, used by the list) and the
  /// history table (used by the streaks and the chart).
  Future<void> setDone(Habit habit, bool done) async {
    await edit(habit.withDone(done));
    final id = habit.id;
    if (id == null) return;
    final today = Habit.todayKey();
    await _db.setLog(id, today, done);
    final days = _logs.putIfAbsent(id, () => <String>{});
    done ? days.add(today) : days.remove(today);
    notifyListeners();
  }

  /// Delete all habits from the database and the list (sign out).
  Future<void> clearAll() async {
    await _db.deleteAll();
    _habits = [];
    _logs = {};
    notifyListeners();
  }

  // ------------------------------------------------------- history and stats

  Set<String> logsFor(int? habitId) => _logs[habitId] ?? const <String>{};

  /// How many days in a row the habit was completed, counting back from today.
  /// A habit that is not ticked yet today still keeps the streak it had
  /// yesterday, so opening the app in the morning does not reset it.
  int streakOf(int? habitId) {
    final days = logsFor(habitId);
    if (days.isEmpty) return 0;
    var cursor = DateTime.now();
    if (!days.contains(Habit.todayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(Habit.todayKey(cursor))) return 0;
    }
    var streak = 0;
    while (days.contains(Habit.todayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// The longest streak across all habits.
  int get bestStreak =>
      _habits.map((h) => streakOf(h.id)).fold(0, math.max);

  /// Number of habits completed on each of the last [days] days,
  /// oldest day first. Used by the weekly chart.
  List<int> lastDays(int days) {
    final now = DateTime.now();
    return List<int>.generate(days, (i) {
      final key = Habit.todayKey(now.subtract(Duration(days: days - 1 - i)));
      return _logs.values.where((d) => d.contains(key)).length;
    });
  }

  /// Every completion ever recorded, across all habits.
  int get totalCompletions =>
      _logs.values.fold(0, (sum, days) => sum + days.length);

  /// Small milestone badges derived from the best streak.
  List<String> get badges {
    final best = bestStreak;
    return [
      if (best >= 3) '3-day streak',
      if (best >= 7) '1 week',
      if (best >= 30) '1 month',
      if (totalCompletions >= 50) '50 ticks',
    ];
  }
}
