import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/data/habit_database.dart';
import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/providers/habit_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late HabitProvider provider;

  setUp(() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: HabitDatabase.createSchema,
      ),
    );
    HabitDatabase.instance.useDatabase(db);
    provider = HabitProvider();
    await provider.load();
  });

  test('starts empty', () {
    expect(provider.total, 0);
    expect(provider.progress, 0);
  });

  test('add, edit, mark done and delete a habit (SQLite CRUD)', () async {
    await provider.add(const Habit(title: 'Pray on time', category: 'Religion'));
    await provider.add(const Habit(title: 'Run 3 km', category: 'Health'));
    expect(provider.total, 2);

    var habit = provider.habits.firstWhere((h) => h.title == 'Run 3 km');
    await provider.edit(habit.copyWith(title: 'Run 5 km'));
    expect(provider.habits.any((h) => h.title == 'Run 5 km'), isTrue);

    habit = provider.habits.firstWhere((h) => h.title == 'Run 5 km');
    await provider.setDone(habit, true);
    expect(provider.doneCount, 1);
    expect(provider.progress, 0.5);

    // Data really lives in SQLite: a fresh provider sees the same rows.
    final reloaded = HabitProvider();
    await reloaded.load();
    expect(reloaded.total, 2);
    expect(reloaded.doneCount, 1);

    await provider.remove(habit.id!);
    expect(provider.total, 1);
    expect(provider.byCategory('Health'), isEmpty);
    expect(provider.byCategory('Religion'), hasLength(1));
  });
}
