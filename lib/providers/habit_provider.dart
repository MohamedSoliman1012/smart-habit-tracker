import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/habit_database.dart';
import '../models/habit.dart';
import '../services/analytics_service.dart';
import '../services/habit_repository.dart';

/// Shared app state for habits (Lecture 7: ChangeNotifier + Provider).
///
/// Cloud Firestore is the source of truth: [start] listens to the user's
/// habits collection with snapshots(), so the UI rebuilds in real time on
/// every device. The SQLite cache is painted first and then kept in step, so
/// the app still shows the user's habits with no signal.
class HabitProvider extends ChangeNotifier {
  HabitProvider({
    HabitDatabase? database,
    HabitRepository? repository,
    SharedPreferencesAsync? prefs,
  })  : _db = database ?? HabitDatabase.instance,
        _repo = repository ?? HabitRepository(),
        _prefsOverride = prefs;

  final HabitDatabase _db;
  final HabitRepository _repo;
  final SharedPreferencesAsync? _prefsOverride;

  /// Created on first use, so the provider can be built in a test without a
  /// preferences plugin.
  SharedPreferencesAsync get _prefs =>
      _prefsOverride ?? SharedPreferencesAsync();

  List<Habit> _habits = [];
  List<Habit> _cached = [];
  Map<String, Set<String>> _logs = {};
  bool _loading = true;
  bool _offline = false;
  bool _syncing = false;
  String? _error;
  String? _uid;
  StreamSubscription<HabitSnapshot>? _sub;
  Timer? _loadTimer;
  bool _disposed = false;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get isLoading => _loading;
  String? get error => _error;
  /// True only after a real connection failure (a stream error or a rejected
  /// write). Firestore marking a snapshot as "from cache" is NOT a connection
  /// failure: on the web that happens most of the time even on good wifi.
  bool get isOffline => _offline;
  /// True while a write is queued and not yet confirmed by the server.
  bool get isSyncing => _syncing;

  Map<String, Set<String>> get logs => Map.unmodifiable(_logs);

  int get total => _habits.length;
  int get doneCount => _habits.where((h) => h.isDone).length;
  double get progress => total == 0 ? 0 : doneCount / total;

  List<Habit> byCategory(String? category) => category == null
      ? habits
      : _habits.where((h) => h.category == category).toList();

  /// Follow one user's habits. Called when a session starts.
  Future<void> start(String uid) async {
    if (_uid == uid && _sub != null) return;
    final previous = _sub;
    _sub = null;
    _uid = uid;
    _loading = true;
    _error = null;
    _notify();

    // 1. Subscribe to Cloud Firestore FIRST. It is the source of truth, and
    //    nothing local may be allowed to delay it: on web the SQLite cache
    //    lives in a worker, and a stuck worker used to block this method
    //    before the listener was even attached, leaving the UI spinning.
    //
    //    The old listener is torn down in the background. Awaiting its
    //    cancel() here was the wedge: on the web that future can wait on a
    //    socket that never settles, so start() never attached a new listener
    //    and the guard below was never armed. Signing out and back in left the
    //    dashboard spinning forever.
    if (previous != null) {
      unawaited(previous.cancel().catchError((Object _) {}));
    }
    // 2. Arm the guard before anything that can wait, so the UI can never
    //    spin forever even if the stream never delivers a snapshot.
    _loadTimer?.cancel();
    _loadTimer = Timer(const Duration(seconds: 8), () {
      if (!_loading) return;
      _loading = false;
      if (_habits.isEmpty) {
        _error = 'Still waiting for the server. Pull down to try again.';
      }
      _notify();
    });
    _sub = _repo.watch(uid).listen(
      (snapshot) {
        _loadTimer?.cancel();
        _apply(snapshot.habits);
        _syncing = snapshot.pendingWrites;
        _loading = false;
        _offline = false;
        _error = null;
        _notify();
        unawaited(_cache(snapshot.habits));
        if (snapshot.habits.isEmpty) unawaited(_uploadLegacyIfNeeded(uid));
      },
      onError: (Object e) {
        _loadTimer?.cancel();
        _loading = false;
        _offline = true;
        _error = 'Could not reach the server. Showing your saved habits.';
        _notify();
      },
    );

    // 2. Paint the cached copy in parallel, so the first frame has data.
    unawaited(_paintCache());
  }

  /// Show the offline copy without waiting for the network. Never blocks.
  Future<void> _paintCache() async {
    try {
      final cached = await _db
          .readAll()
          .timeout(const Duration(seconds: 6));
      _cached = cached;
      if (cached.isNotEmpty && _loading) {
        _apply(cached);
        _loading = false;
        _notify();
      }
    } catch (_) {
      // A slow or broken cache must never stop the live data.
    }
  }

  /// Write the newest snapshot to the local cache. Fire and forget.
  Future<void> _cache(List<Habit> habits) async {
    try {
      await _db.replaceAll(habits).timeout(const Duration(seconds: 6));
    } catch (_) {
      // The cache is a convenience; ignore a write failure.
    }
  }

  /// Pull to refresh / Try again: re-read the cache and reconnect the stream.
  Future<void> load() async {
    final uid = _uid;
    if (uid == null) {
      _loading = false;
      _notify();
      return;
    }
    final previous = _sub;
    _sub = null;
    if (previous != null) {
      unawaited(previous.cancel().catchError((Object _) {}));
    }
    await start(uid);
  }

  /// Called when the user signs out.
  Future<void> stop() async {
    _loadTimer?.cancel();
    final previous = _sub;
    _sub = null;
    _uid = null;
    _habits = [];
    _cached = [];
    _logs = {};
    // Signed out is not "loading": nothing is on its way, so the next screen
    // must never wait on this provider.
    _loading = false;
    _offline = false;
    _error = null;
    _notify();
    if (previous != null) {
      unawaited(previous.cancel().catchError((Object _) {}));
    }
    // Never leave one account's habits on the device for the next session.
    try {
      await _db.clear().timeout(const Duration(seconds: 6));
    } catch (_) {
      // The cache is a convenience; a failed clear must not block sign-out.
    }
  }

  void _apply(List<Habit> habits) {
    _habits = List<Habit>.of(habits)
      ..sort((a, b) {
        final da = a.createdAt, db = b.createdAt;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da); // newest first
      });
    _logs = {
      for (final habit in _habits)
        if (habit.id != null) habit.id!: habit.logs.keys.toSet(),
    };
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _loadTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------------ writes

  Future<bool> add(Habit habit) async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      await _repo.add(uid, habit);
      Analytics.instance.habitCreated(habit.category);
      return true;
    } catch (e) {
      _error = 'Could not save "${habit.title}". Check your connection.';
      _notify();
      return false;
    }
  }

  Future<bool> edit(Habit habit) async {
    final uid = _uid;
    final id = habit.id;
    if (uid == null || id == null) return false;
    final index = _habits.indexWhere((h) => h.id == id);
    final previous = index == -1 ? null : _habits[index];
    // Optimistic: repaint now, write after. A tap must never wait for a
    // network round trip.
    if (index != -1) {
      _habits[index] = habit;
      _logs[id] = habit.logs.keys.toSet();
      _notify();
    }
    try {
      await _repo.update(uid, habit);
      return true;
    } catch (e) {
      if (previous != null) {
        _habits[index] = previous;
        _logs[id] = previous.logs.keys.toSet();
      }
      _offline = true;
      _error = 'Could not save "${habit.title}". Check your connection.';
      _notify();
      return false;
    }
  }

  Future<bool> remove(String id) async {
    final uid = _uid;
    if (uid == null) return false;
    final index = _habits.indexWhere((h) => h.id == id);
    final previous = index == -1 ? null : _habits[index];
    final previousLogs = _logs[id];
    if (index != -1) {
      _habits.removeAt(index);
      _logs.remove(id);
      _notify();
    }
    try {
      await _repo.delete(uid, id);
      Analytics.instance.habitDeleted();
      return true;
    } catch (e) {
      if (previous != null) {
        _habits.insert(index, previous);
        if (previousLogs != null) _logs[id] = previousLogs;
      }
      _offline = true;
      _error = 'Could not delete that habit.';
      _notify();
      return false;
    }
  }

  /// Mark a habit Done / Not Done for today. The list repaints immediately and
  /// the Firestore write happens behind it; if the write fails the tick is
  /// rolled back and the message says so.
  Future<bool> setDone(Habit habit, bool done) async {
    final uid = _uid;
    final id = habit.id;
    if (uid == null || id == null) return false;
    final index = _habits.indexWhere((h) => h.id == id);
    if (index == -1) return false;
    final previous = _habits[index];
    final day = Habit.todayKey();
    final logs = Map<String, bool>.of(previous.logs);
    if (done) {
      logs[day] = true;
    } else {
      logs.remove(day);
    }
    _habits[index] = previous.copyWith(
      doneOn: done ? day : null,
      clearDone: !done,
      logs: logs,
    );
    _logs[id] = logs.keys.toSet();
    _notify();
    try {
      await _repo.setDone(uid, id, day, done);
      if (done) {
        Analytics.instance.habitCompleted(previous.category, previous.frequency);
      }
      return true;
    } catch (e) {
      _habits[index] = previous;
      _logs[id] = previous.logs.keys.toSet();
      _offline = true;
      _error = 'Could not save that tick. It will retry when you are online.';
      _notify();
      return false;
    }
  }

  /// One-time move of habits that only lived in the old local database.
  Future<void> _uploadLegacyIfNeeded(String uid) async {
    if (_cached.isEmpty) return;
    final key = 'cloudSeeded:$uid';
    try {
      if (await _prefs.getBool(key) ?? false) return;
      await _prefs.setBool(key, true);
      await _repo.addAll(uid, _cached);
      _cached = [];
    } catch (_) {
      // No preferences store (or the upload failed): try again next launch.
    }
  }

  // ------------------------------------------------------- history and stats

  Set<String> logsFor(String? habitId) =>
      habitId == null ? const <String>{} : (_logs[habitId] ?? const <String>{});

  /// How many days in a row the habit was completed, counting back from today.
  /// A habit that is not ticked yet today still keeps the streak it had
  /// yesterday, so opening the app in the morning does not reset it.
  int streakOf(String? habitId) {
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
  int get bestStreak => _habits.map((h) => streakOf(h.id)).fold(0, math.max);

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
