import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/data/habit_database.dart';
import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/providers/habit_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_habit_repository.dart';

void main() {
  sqfliteFfiInit();

  late HabitProvider provider;

  Future<Habit> habitWithLogs(List<int> daysAgo) async {
    final now = DateTime.now();
    final logs = {
      for (final d in daysAgo) Habit.todayKey(now.subtract(Duration(days: d))): true,
    };
    final habit = Habit(
      id: 'seed',
      title: 'Walk',
      category: 'Health',
      doneOn: Habit.todayKey(),
      logs: logs,
      createdAt: now,
    );
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 3, onCreate: HabitDatabase.createSchema),
    );
    HabitDatabase.instance.useDatabase(db);
    provider = HabitProvider(
      database: HabitDatabase.instance,
      repository: FakeHabitRepository(initial: [habit]),
    );
    await provider.start('test-uid');
    await pumpEventQueue();
    return provider.habits.first;
  }

  test('a streak counts consecutive days back from today', () async {
    final habit = await habitWithLogs([0, 1, 2]);
    expect(provider.streakOf(habit.id), 3);
  });

  test('a missing day breaks the streak', () async {
    final habit = await habitWithLogs([0, 1, 3]);
    expect(provider.streakOf(habit.id), 2);
  });

  test('a habit not ticked yet today keeps yesterday\'s streak', () async {
    final habit = await habitWithLogs([1, 2, 3]);
    expect(provider.streakOf(habit.id), 3);
  });

  test('lastDays counts completions per day, oldest first', () async {
    await habitWithLogs([0, 2]);
    final week = provider.lastDays(7);
    expect(week.length, 7);
    expect(week.last, 1); // today
    expect(week[week.length - 3], 1); // two days ago
    expect(week.first, 0);
  });

  test('totalCompletions adds up every tick', () async {
    await habitWithLogs([0, 1, 2, 4]);
    expect(provider.totalCompletions, 4);
    expect(provider.badges, contains('3-day streak'));
  });

  test('a snapshot served from the cache is not reported as offline', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 3, onCreate: HabitDatabase.createSchema),
    );
    HabitDatabase.instance.useDatabase(db);
    provider = HabitProvider(
      database: HabitDatabase.instance,
      repository: FakeHabitRepository(
        initial: [const Habit(id: 'x', title: 'Walk', category: 'Health')],
        offline: true,
      ),
    );
    await provider.start('test-uid');
    await pumpEventQueue();
    expect(provider.total, 1);
    // Firestore marks snapshots as "from cache" routinely on the web; that is
    // not a connection failure and must not show an offline warning.
    expect(provider.isOffline, isFalse);
  });
}
