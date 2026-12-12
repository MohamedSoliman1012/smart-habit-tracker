import 'package:shared_preferences/shared_preferences.dart';

/// Local settings and the offline copy of the profile (Lecture 9:
/// SharedPreferences with setBool / setString and async getters).
/// The account itself lives in Cloud Firestore; what is stored here is the
/// user's device preferences plus a cached copy of the profile JSON, so the
/// dashboard paints before the network answers.
class SettingsService {
  SettingsService([SharedPreferencesAsync? prefs]) : _prefsOverride = prefs;
  final SharedPreferencesAsync? _prefsOverride;

  /// Created on first use, so tests can build this without the plugin.
  SharedPreferencesAsync get _prefs =>
      _prefsOverride ?? SharedPreferencesAsync();

  static const _darkModeKey = 'darkMode';
  static const _showQuoteKey = 'showQuote';
  static const _profileKey = 'profileJson';
  static const _quoteKey = 'lastQuoteJson';

  Future<bool> getDarkMode() async => await _prefs.getBool(_darkModeKey) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_darkModeKey, value);

  Future<bool> getShowQuote() async => await _prefs.getBool(_showQuoteKey) ?? true;
  Future<void> setShowQuote(bool value) => _prefs.setBool(_showQuoteKey, value);

  /// The cached profile, as JSON text (Lecture 9: jsonEncode / jsonDecode).
  Future<String?> getProfileJson() => _prefs.getString(_profileKey);
  Future<void> setProfileJson(String? json) async {
    if (json == null) {
      await _prefs.remove(_profileKey);
    } else {
      await _prefs.setString(_profileKey, json);
    }
  }

  Future<String?> getQuoteJson() => _prefs.getString(_quoteKey);
  Future<void> setQuoteJson(String json) => _prefs.setString(_quoteKey, json);

  /// Remove the cached account after sign out. Dark mode and the quote
  /// preference are device settings and stay.
  Future<void> clearAccount() async {
    await _prefs.remove(_profileKey);
  }
}
