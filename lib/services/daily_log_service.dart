import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';

/// Small per-day counters for the category tools (water glasses, steps,
/// meals, prayers). Stored in SharedPreferences under "key:yyyy-MM-dd",
/// so every new day starts again from zero (Lecture 9).
class DailyLogService {
  DailyLogService([SharedPreferencesAsync? prefs]) : _prefsOverride = prefs;
  final SharedPreferencesAsync? _prefsOverride;

  SharedPreferencesAsync get _prefs =>
      _prefsOverride ?? SharedPreferencesAsync();

  String _key(String name) => '$name:${Habit.todayKey()}';

  Future<int> getCount(String name) async => await _prefs.getInt(_key(name)) ?? 0;
  Future<void> setCount(String name, int value) =>
      _prefs.setInt(_key(name), value < 0 ? 0 : value);

  Future<List<String>> getList(String name) async =>
      await _prefs.getStringList(_key(name)) ?? <String>[];
  Future<void> setList(String name, List<String> value) =>
      _prefs.setStringList(_key(name), value);
}
