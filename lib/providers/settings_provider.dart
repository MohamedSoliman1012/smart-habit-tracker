
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/photo_service.dart';
import '../services/settings_service.dart';

/// Settings state: reads from and writes to SharedPreferences
/// (Lecture 9: "Load -> State -> UI -> Action -> Save").
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsService? service})
      : _service = service ?? SettingsService();
  final SettingsService _service;

  bool _darkMode = false;
  String _userName = '';
  bool _showQuote = true;
  bool _loaded = false;
  UserProfile? _profile;
  final PhotoService _photos = PhotoService();
  Uint8List? _photo;

  bool get darkMode => _darkMode;
  String get userName => _userName;
  bool get showQuote => _showQuote;
  bool get loaded => _loaded;
  UserProfile? get profile => _profile;
  Uint8List? get photo => _photo;

  /// False until the account has been created on first launch.
  bool get hasAccount => _profile != null;
  List<String> get categories => _profile?.categories ?? const [];

  Future<void> load() async {
    _darkMode = await _service.getDarkMode();
    _userName = await _service.getUserName();
    _showQuote = await _service.getShowQuote();
    _profile = await _service.getProfile();
    if (_profile != null) _userName = _profile!.firstName;
    _photo = await _photos.load();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _service.setDarkMode(value);
  }

  Future<void> setUserName(String value) async {
    _userName = value.trim();
    notifyListeners();
    await _service.setUserName(_userName);
  }

  Future<void> setShowQuote(bool value) async {
    _showQuote = value;
    notifyListeners();
    await _service.setShowQuote(value);
  }

  /// Called when the sign-up form is submitted.
  Future<void> createAccount(UserProfile profile) async {
    _profile = profile;
    _userName = profile.firstName;
    notifyListeners();
    await _service.saveProfile(profile);
    await _service.setUserName(profile.firstName);
  }

  /// Add a new life category (ignored if it already exists).
  Future<void> addCategory(String name) async {
    final p = _profile;
    final clean = name.trim();
    if (p == null || clean.isEmpty) return;
    if (p.categories.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    _profile = p.copyWith(categories: [...p.categories, clean]);
    notifyListeners();
    await _service.saveProfile(_profile!);
  }

  /// Save (or clear with null) the validated profile photo.
  Future<void> setPhoto(Uint8List? bytes) async {
    _photo = bytes;
    notifyListeners();
    bytes == null ? await _photos.remove() : await _photos.save(bytes);
  }

  /// Sign out: forget the account and photo. main.dart then shows the
  /// sign-up screen again because hasAccount becomes false.
  Future<void> signOut() async {
    await _service.clearAccount();
    _profile = null;
    _photo = null;
    _userName = '';
    notifyListeners();
  }
}
