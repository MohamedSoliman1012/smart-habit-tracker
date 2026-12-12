import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/data/habit_database.dart';
import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/providers/habit_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_habit_repository.dart';

void main() {
  sqfliteFfiInit();

  late HabitProvider provider;
  late FakeHabitRepository repo;

  Future<void> setUpProvider({List<Habit> initial = const []}) async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 3, onCreate: HabitDatabase.createSchema),
    );
    HabitDatabase.instance.useDatabase(db);
    repo = FakeHabitRepository(initial: initial);
    provider = HabitProvider(database: HabitDatabase.instance, repository: repo);
    await provider.start('test-uid');
    await pumpEventQueue();
  }

  setUp(() async => setUpProvider());

  test('starts empty', () {
    expect(provider.total, 0);
    expect(provider.progress, 0);
  });

  test('add writes to the store and the list follows the snapshot', () async {
    final ok = await provider.add(
      const Habit(title: 'Walk', category: 'Health'),
    );
    await pumpEventQueue();
    expect(ok, isTrue);
    expect(provider.total, 1);
    expect(provider.habits.first.title, 'Walk');
    expect(provider.habits.first.id, isNotNull);
  });

  test('mark done, then not done, updates the history', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Health'));
    await pumpEventQueue();
    final habit = provider.habits.first;

    await provider.setDone(habit, true);
    await pumpEventQueue();
    expect(provider.habits.first.isDone, isTrue);
    expect(provider.logsFor(habit.id), contains(Habit.todayKey()));
    expect(provider.doneCount, 1);

    await provider.setDone(provider.habits.first, false);
    await pumpEventQueue();
    expect(provider.habits.first.isDone, isFalse);
    expect(provider.logsFor(habit.id), isEmpty);
  });

  test('edit changes the title', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Health'));
    await pumpEventQueue();
    final habit = provider.habits.first;
    await provider.edit(habit.copyWith(title: 'Walk 20 minutes'));
    await pumpEventQueue();
    expect(provider.habits.first.title, 'Walk 20 minutes');
  });

  test('remove deletes the habit', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Health'));
    await pumpEventQueue();
    final habit = provider.habits.first;
    await provider.remove(habit.id!);
    await pumpEventQueue();
    expect(provider.total, 0);
  });

  test('newest habit comes first', () async {
    await provider.add(const Habit(title: 'First', category: 'Health'));
    await pumpEventQueue();
    await provider.add(const Habit(title: 'Second', category: 'Health'));
    await pumpEventQueue();
    expect(provider.habits.first.title, 'Second');
  });

  test('byCategory filters the list', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Sports'));
    await pumpEventQueue();
    await provider.add(const Habit(title: 'Read', category: 'Study'));
    await pumpEventQueue();
    expect(provider.byCategory('Study').length, 1);
    expect(provider.byCategory('Study').first.title, 'Read');
    expect(provider.byCategory(null).length, 2);
  });

  test('a failed write rolls the tick back and reports offline', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Health'));
    await pumpEventQueue();
    final habit = provider.habits.first;
    repo.failWrites = true;
    await provider.setDone(habit, true);
    expect(provider.habits.first.isDone, isFalse);
    expect(provider.isOffline, isTrue);
    expect(provider.error, isNotNull);
  });

  test('a tick repaints before the write completes', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Health'));
    await pumpEventQueue();
    final habit = provider.habits.first;
    // Not awaited: the in-memory state must already be done.
    final future = provider.setDone(habit, true);
    expect(provider.habits.first.isDone, isTrue);
    await future;
  });

  test('stop clears the session', () async {
    await provider.add(const Habit(title: 'Walk', category: 'Health'));
    await pumpEventQueue();
    await provider.stop();
    expect(provider.total, 0);
  });
}
