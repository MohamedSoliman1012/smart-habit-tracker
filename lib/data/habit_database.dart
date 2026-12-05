import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/habit.dart';

/// Local SQLite storage for habits (Lecture 9: SQLite, local CRUD:
/// insert, query, update, delete).
class HabitDatabase {
  HabitDatabase._();
  static final HabitDatabase instance = HabitDatabase._();

  static const _table = 'habits';
  static const _logTable = 'habit_logs';
  Database? _db;

  /// Lets tests (or other platforms) provide an already-open database.
  void useDatabase(Database db) => _db = db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    // sqflite does not run in the browser, so the web build uses the
    // WebAssembly implementation of the same API.
    final factory = kIsWeb ? databaseFactoryFfiWeb : databaseFactory;
    final path = kIsWeb
        ? 'smart_habits.db'
        : p.join(await factory.getDatabasesPath(), 'smart_habits.db');
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: createSchema,
        onUpgrade: upgradeSchema,
      ),
    );
    _db = db;
    return db;
  }

  static Future<void> createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        frequency TEXT NOT NULL,
        done_on TEXT
      )
    ''');
    await _createLogTable(db);
  }

  /// Version 2 adds the history table. Existing installs only run this.
  static Future<void> upgradeSchema(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _createLogTable(db);
  }

  /// One row per habit per day it was completed. The pair is the primary key,
  /// so a day can never be counted twice.
  static Future<void> _createLogTable(Database db) {
    return db.execute('''
      CREATE TABLE IF NOT EXISTS $_logTable (
        habit_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        PRIMARY KEY (habit_id, date)
      )
    ''');
  }

  Future<int> insert(Habit habit) async {
    final db = await database;
    return db.insert(_table, habit.toMap()..remove('id'));
  }

  Future<List<Habit>> getAll() async {
    final db = await database;
    final rows = await db.query(_table, orderBy: 'id DESC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> update(Habit habit) async {
    final db = await database;
    return db.update(_table, habit.toMap(),
        where: 'id = ?', whereArgs: [habit.id]);
  }

  Future<int> delete(int id) async {
    final db = await database;
    return db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  /// Remove every habit (used by sign out).
  Future<int> deleteAll() async {
    final db = await database;
    await db.delete(_logTable);
    return db.delete(_table);
  }

  // ---------------------------------------------------------------- history

  /// Save or remove one completion of [habitId] on [date] (yyyy-MM-dd).
  Future<void> setLog(int habitId, String date, bool done) async {
    final db = await database;
    if (done) {
      await db.insert(
        _logTable,
        {'habit_id': habitId, 'date': date},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } else {
      await db.delete(_logTable,
          where: 'habit_id = ? AND date = ?', whereArgs: [habitId, date]);
    }
  }

  /// All completions, grouped by habit id.
  Future<Map<int, Set<String>>> getLogs() async {
    final db = await database;
    final rows = await db.query(_logTable);
    final result = <int, Set<String>>{};
    for (final row in rows) {
      final id = row['habit_id'] as int;
      result.putIfAbsent(id, () => <String>{}).add(row['date'] as String);
    }
    return result;
  }

  Future<int> deleteLogsFor(int habitId) async {
    final db = await database;
    return db.delete(_logTable, where: 'habit_id = ?', whereArgs: [habitId]);
  }
}
