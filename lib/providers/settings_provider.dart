import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/photo_service.dart';
import '../services/settings_service.dart';
import '../services/user_repository.dart';

/// Settings and account state.
///
/// Dark mode and the quote switch are device settings (SharedPreferences,
/// Lecture 9). The profile itself is a Cloud Firestore document
/// (users/{uid}) streamed with snapshots(), with a JSON copy cached locally so
/// the dashboard paints before the network answers.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    SettingsService? service,
    PhotoService? photos,
    UserRepository? users,
  })  : _service = service ?? SettingsService(),
        _users = users ?? UserRepository(),
        _photos = photos ?? PhotoService();

  final SettingsService _service;
  final UserRepository _users;
  final PhotoService _photos;

  bool _darkMode = false;
  bool _showQuote = true;
  bool _loaded = false;
  UserProfile? _profile;
  Uint8List? _photo;
  String? _uid;
  StreamSubscription<UserProfile?>? _sub;
  bool _disposed = false;

  bool get darkMode => _darkMode;
  bool get showQuote => _showQuote;
  bool get loaded => _loaded;
  UserProfile? get profile => _profile;
  Uint8List? get photo => _photo;
  String get userName => _profile?.firstName ?? '';
  bool get hasAccount => _profile != null;
  List<String> get categories => _profile?.categories ?? const [];
  String get email => _profile?.email ?? '';

  Future<void> load() async {
    _darkMode = await _service.getDarkMode();
    _showQuote = await _service.getShowQuote();
    // Offline copy of the profile.
    final cached = await _service.getProfileJson();
    if (cached != null) {
      try {
        final map = jsonDecode(cached);
        if (map is Map<String, Object?>) {
          _profile = UserProfile.fromMap(map);
          final photo = _profile?.photo;
          if (photo != null && photo.isNotEmpty) _photo = base64Decode(photo);
        }
      } catch (_) {
        // A corrupt cache is simply ignored; Firestore will fill it in.
      }
    }
    _photo ??= await _photos.load();
    _loaded = true;
    _notify();
  }

  /// Follow the signed-in user's profile document.
  void bind(String uid) {
    if (_uid == uid && _sub != null) return;
    _uid = uid;
    _sub?.cancel();
    _sub = _users.watchProfile(uid).listen((profile) {
      if (profile == null) return;
      _profile = profile;
      final encoded = profile.photo;
      if (encoded != null && encoded.isNotEmpty) {
        _photo = base64Decode(encoded);
      }
      _cacheProfile(profile);
      _notify();
    });
  }

  void unbind() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _cacheProfile(UserProfile profile) async {
    try {
      await _service.setProfileJson(jsonEncode(profile.toMap()));
    } catch (_) {
      // Caching is best effort.
    }
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    _notify();
    await _service.setDarkMode(value);
  }

  Future<void> setShowQuote(bool value) async {
    _showQuote = value;
    _notify();
    await _service.setShowQuote(value);
  }

  /// Rename the account. Written to Firestore, so every device follows.
  Future<void> setUserName(String value) async {
    final profile = _profile;
    final clean = value.trim();
    if (profile == null || clean.isEmpty) return;
    await updateProfile(profile.copyWith(firstName: clean));
  }

  /// Save a whole profile (body stats, categories, contact...).
  Future<void> updateProfile(UserProfile profile) async {
    _profile = profile;
    _notify();
    await _cacheProfile(profile);
    final uid = _uid;
    if (uid != null) {
      try {
        await _users.saveProfile(uid, profile);
      } catch (_) {
        // Offline: Firestore keeps the write queued on the device.
      }
    }
  }

  /// Add a new life category (ignored if it already exists).
  Future<void> addCategory(String name) async {
    final profile = _profile;
    final clean = name.trim();
    if (profile == null || clean.isEmpty) return;
    if (profile.categories.any((c) => c.toLowerCase() == clean.toLowerCase())) {
      return;
    }
    await updateProfile(
      profile.copyWith(categories: [...profile.categories, clean]),
    );
  }

  /// Save (or clear with null) the validated profile photo.
  /// The bytes are kept on the device for an instant avatar and stored as
  /// base64 in the Firestore profile document (see README for why Storage is
  /// not used).
  Future<void> setPhoto(Uint8List? bytes) async {
    _photo = bytes;
    _notify();
    bytes == null ? await _photos.remove() : await _photos.save(bytes);
    final uid = _uid;
    if (uid == null) return;
    try {
      await _users.savePhoto(uid, bytes == null ? null : base64Encode(bytes));
    } catch (_) {
      // Offline: the local copy still shows the new photo.
    }
  }

  /// Forget the cached account after sign out. The habits and the profile stay
  /// in Firestore, so signing back in restores everything.
  Future<void> clearLocal() async {
    unbind();
    _profile = null;
    _photo = null;
    await _service.clearAccount();
    await _photos.remove();
    _notify();
  }
}
