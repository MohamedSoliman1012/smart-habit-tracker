import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/habit.dart';

/// Local SQLite cache of the habits (Lecture 9: SQLite, local CRUD).
///
/// Cloud Firestore is the source of truth since the Firebase rebuild. This
/// database is the offline copy: the list is replaced with every Firestore
/// snapshot, and read back on launch so the app paints instantly and still
/// works with no signal. Nothing is written here that is not also in Firestore.
class HabitDatabase {
  HabitDatabase._();
  static final HabitDatabase instance = HabitDatabase._();

  static const _table = 'habits_cache';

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
        version: 3,
        onCreate: createSchema,
        onUpgrade: upgradeSchema,
      ),
    );
    _db = db;
    return db;
  }

  static Future<void> createSchema(Database db, int version) =>
      db.execute('''
      CREATE TABLE $_table (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        frequency TEXT NOT NULL,
        done_on TEXT,
        created_at INTEGER,
        logs TEXT
      )
    ''');

  /// Version 3 replaced the local `habits` / `habit_logs` tables with this
  /// single cache table (ids are Firestore document ids now). Rows from the
  /// old schema are copied across so an existing install keeps its habits.
  static Future<void> upgradeSchema(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $_table (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          category TEXT NOT NULL,
          frequency TEXT NOT NULL,
          done_on TEXT,
          created_at INTEGER,
          logs TEXT
        )
      ''');
      await _copyLegacyRows(db);
    }
  }

  static Future<void> _copyLegacyRows(Database db) async {
    try {
      final habits = await db.query('habits');
      final logs = await db.query('habit_logs');
      final byHabit = <Object?, List<String>>{};
      for (final row in logs) {
        byHabit.putIfAbsent(row['habit_id'], () => <String>[]).add(
              row['date'] as String,
            );
      }
      for (final row in habits) {
        final oldId = row['id'];
        final days = byHabit[oldId] ?? const <String>[];
        await db.insert(
          _table,
          {
            'id': 'legacy-$oldId',
            'title': row['title'],
            'description': row['description'],
            'category': row['category'],
            'frequency': row['frequency'],
            'done_on': row['done_on'],
            'created_at': 0,
            'logs': '{${days.map((d) => '"$d":true').join(',')}}',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    } catch (_) {
      // Fresh install: the old tables were never created. Nothing to copy.
    }
  }

  Future<List<Habit>> readAll() async {
    final db = await database;
    final rows = await db.query(_table);
    return rows.map(Habit.fromCacheMap).toList();
  }

  /// Replace the whole cache with the newest Firestore snapshot.
  Future<void> replaceAll(List<Habit> habits) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_table);
      for (final habit in habits) {
        final id = habit.id;
        if (id == null) continue;
        await txn.insert(_table, habit.toCacheMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> clear() async {
    final db = await database;
    await db.delete(_table);
  }
}
