import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/data/habit_database.dart';
import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/providers/habit_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late HabitProvider provider;
  late Database db;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: HabitDatabase.createSchema,
      ),
    );
    // sqflite reuses the same in-memory database for the whole test file,
    // so every test starts by emptying both tables.
    await db.delete('habit_logs');
    await db.delete('habits');
    HabitDatabase.instance.useDatabase(db);
    provider = HabitProvider();
    await provider.load();
  });

  Future<Habit> addHabit(String title, {String frequency = 'Daily'}) async {
    await provider
        .add(Habit(title: title, category: 'Health', frequency: frequency));
    return provider.habits.firstWhere((h) => h.title == title);
  }

  test('ticking a habit writes one history row for today', () async {
    final habit = await addHabit('Walk');
    await provider.setDone(habit, true);

    expect(provider.logsFor(habit.id), contains(Habit.todayKey()));
    expect(provider.totalCompletions, 1);

    await provider.setDone(habit, false);
    expect(provider.logsFor(habit.id), isEmpty);
    expect(provider.totalCompletions, 0);
  });

  test('streak counts consecutive days and survives an unticked today',
      () async {
    final habit = await addHabit('Read');
    final now = DateTime.now();
    for (final daysAgo in [1, 2]) {
      await db.insert('habit_logs', {
        'habit_id': habit.id,
        'date': Habit.todayKey(now.subtract(Duration(days: daysAgo))),
      });
    }
    await provider.load();
    // Today not ticked yet: the streak still stands at 2.
    expect(provider.streakOf(habit.id), 2);

    await provider.setDone(habit, true);
    expect(provider.streakOf(habit.id), 3);
  });

  test('a gap in the history breaks the streak', () async {
    final habit = await addHabit('Stretch');
    final now = DateTime.now();
    await db.insert('habit_logs', {
      'habit_id': habit.id,
      'date': Habit.todayKey(now.subtract(const Duration(days: 2))),
    });
    await provider.load();
    expect(provider.streakOf(habit.id), 0);
  });

  test('weekly habits stay done for the whole week', () {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekly = Habit(
      title: 'Deep clean',
      category: 'Health',
      frequency: 'Weekly',
      doneOn: Habit.todayKey(monday),
    );
    expect(weekly.isDone, isTrue, reason: 'done earlier this week');

    final lastWeek = Habit(
      title: 'Deep clean',
      category: 'Health',
      frequency: 'Weekly',
      doneOn: Habit.todayKey(monday.subtract(const Duration(days: 1))),
    );
    expect(lastWeek.isDone, isFalse, reason: 'done before this week started');
  });

  test('lastDays counts completions per day', () async {
    final a = await addHabit('Walk');
    final b = await addHabit('Water');
    await provider.setDone(a, true);
    await provider.setDone(b, true);

    final week = provider.lastDays(7);
    expect(week.length, 7);
    expect(week.last, 2, reason: 'both habits ticked today');
    expect(provider.bestStreak, 1);
    expect(provider.badges, isEmpty);
  });

  test('deleting a habit removes its history too', () async {
    final habit = await addHabit('Journal');
    await provider.setDone(habit, true);
    await provider.remove(habit.id!);
    expect(provider.totalCompletions, 0);
    expect(provider.logsFor(habit.id), isEmpty);
  });
}
