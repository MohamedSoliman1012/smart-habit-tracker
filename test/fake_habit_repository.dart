import 'dart:async';

import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/services/habit_repository.dart';

/// In-memory stand-in for Cloud Firestore, so the provider can be tested
/// without a Firebase app. It behaves like the real repository: watch() emits
/// the current list and then one snapshot per change.
class FakeHabitRepository extends HabitRepository {
  FakeHabitRepository({List<Habit> initial = const [], this.offline = false})
      : _habits = List<Habit>.of(initial);

  final List<Habit> _habits;
  bool offline;
  /// When true every write throws, so the provider's rollback can be tested.
  bool failWrites = false;
  int _seq = 0;
  final _controller = StreamController<HabitSnapshot>.broadcast();

  int get writeCount => _writes;
  int _writes = 0;

  HabitSnapshot get _snapshot => HabitSnapshot(
        habits: List<Habit>.of(_habits),
        fromCache: offline,
        pendingWrites: false,
      );

  @override
  Stream<HabitSnapshot> watch(String uid) async* {
    yield _snapshot;
    yield* _controller.stream;
  }

  void _emit() => _controller.add(_snapshot);

  @override
  Future<String> add(String uid, Habit habit) async {
    _writes++;
    final id = 'h${_seq++}';
    // The real repository stamps createdAt on the server; do the same here so
    // "newest first" has something to sort on.
    _habits.add(habit.copyWith(
      id: id,
      createdAt: habit.createdAt ?? DateTime(2026, 1, 1).add(Duration(seconds: _seq)),
    ));
    _emit();
    return id;
  }

  @override
  Future<void> update(String uid, Habit habit) async {
    _writes++;
    final i = _habits.indexWhere((h) => h.id == habit.id);
    if (i != -1) _habits[i] = habit;
    _emit();
  }

  @override
  Future<void> delete(String uid, String habitId) async {
    _writes++;
    _habits.removeWhere((h) => h.id == habitId);
    _emit();
  }

  @override
  Future<void> setDone(String uid, String habitId, String day, bool done) async {
    if (failWrites) throw StateError('network down');
    _writes++;
    final i = _habits.indexWhere((h) => h.id == habitId);
    if (i == -1) return;
    final habit = _habits[i];
    final logs = Map<String, bool>.of(habit.logs);
    if (done) {
      logs[day] = true;
    } else {
      logs.remove(day);
    }
    _habits[i] = habit.copyWith(
      doneOn: done ? day : null,
      clearDone: !done,
      logs: logs,
    );
    _emit();
  }

  @override
  Future<void> addAll(String uid, List<Habit> habits) async {
    _writes++;
    for (final habit in habits) {
      _habits.add(habit.copyWith(id: 'h${_seq++}'));
    }
    _emit();
  }

  Future<void> close() => _controller.close();
}
