import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Simple key-value settings (Lecture 9: SharedPreferencesAsync with
/// setBool / setString and async getters).
class SettingsService {
  SettingsService([SharedPreferencesAsync? prefs])
      : _prefs = prefs ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _prefs;

  static const _darkModeKey = 'darkMode';
  static const _nameKey = 'userName';
  static const _showQuoteKey = 'showQuote';

  Future<bool> getDarkMode() async => await _prefs.getBool(_darkModeKey) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_darkModeKey, value);

  Future<String> getUserName() async => await _prefs.getString(_nameKey) ?? '';
  Future<void> setUserName(String value) => _prefs.setString(_nameKey, value);

  Future<bool> getShowQuote() async => await _prefs.getBool(_showQuoteKey) ?? true;
  Future<void> setShowQuote(bool value) => _prefs.setBool(_showQuoteKey, value);

  /// The profile is saved as separate keys (simple key-value pairs).
  Future<UserProfile?> getProfile() async {
    final first = await _prefs.getString('firstName');
    if (first == null) return null; // account not created yet
    return UserProfile(
      firstName: first,
      lastName: await _prefs.getString('lastName') ?? '',
      contact: await _prefs.getString('contact') ?? '',
      weightKg: (await _prefs.getInt('weightKg') ?? 70).toDouble(),
      heightCm: (await _prefs.getInt('heightCm') ?? 170).toDouble(),
      activityLevel: await _prefs.getString('activity') ?? 'Moderate',
      stepGoal: await _prefs.getInt('stepGoal') ?? 8000,
      categories: await _prefs.getStringList('categories') ?? <String>[],
    );
  }

  Future<void> saveProfile(UserProfile p) async {
    await _prefs.setString('firstName', p.firstName);
    await _prefs.setString('lastName', p.lastName);
    await _prefs.setString('contact', p.contact);
    await _prefs.setInt('weightKg', p.weightKg.round());
    await _prefs.setInt('heightCm', p.heightCm.round());
    await _prefs.setString('activity', p.activityLevel);
    await _prefs.setInt('stepGoal', p.stepGoal);
    await _prefs.setStringList('categories', p.categories);
  }

  /// Remove the account and all saved counters. Dark mode is kept.
  Future<void> clearAccount() async {
    final dark = await getDarkMode();
    await _prefs.clear();
    await setDarkMode(dark);
  }
}
