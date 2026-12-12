import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Result of picking a photo: either valid bytes or an error message.
class PhotoResult {
  const PhotoResult.ok(this.bytes) : error = null;
  const PhotoResult.error(this.error) : bytes = null;
  final Uint8List? bytes;
  final String? error;
}

/// Profile photo handling.
/// Privacy and security choices:
///  - the system photo picker is used, so the app never gets access to the
///    whole gallery and needs no storage permission;
///  - the picker resizes (max 512 px) and re-encodes the image, which also
///    removes EXIF data such as GPS location;
///  - the photo is only stored on this device (SharedPreferences) and is
///    never uploaded;
///  - the file is validated before it is accepted (see [validate]).
class PhotoService {
  PhotoService([SharedPreferencesAsync? prefs]) : _prefsOverride = prefs;
  final SharedPreferencesAsync? _prefsOverride;

  SharedPreferencesAsync get _prefs =>
      _prefsOverride ?? SharedPreferencesAsync();

  static const maxBytes = 2 * 1024 * 1024; // 2 MB limit after resizing
  static const _key = 'profilePhoto';

  Future<Uint8List?> load() async {
    final text = await _prefs.getString(_key);
    return text == null ? null : base64Decode(text);
  }

  Future<void> save(Uint8List bytes) => _prefs.setString(_key, base64Encode(bytes));
  Future<void> remove() => _prefs.remove(_key);

  /// Pick from the gallery and validate. Never throws.
  Future<PhotoResult> pick() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return const PhotoResult.error('No photo selected');
      final bytes = await file.readAsBytes();
      final problem = await validate(bytes, file.name);
      return problem == null ? PhotoResult.ok(bytes) : PhotoResult.error(problem);
    } catch (_) {
      return const PhotoResult.error('Could not open the photo picker');
    }
  }

  /// Returns an error text, or null when the file is a real, small image.
  static Future<String?> validate(Uint8List bytes, String name) async {
    // 1. Type: allowed extensions.
    final ext = name.split('.').last.toLowerCase();
    if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
      return 'Please choose a JPG, PNG or WebP image';
    }
    // 2. Size.
    if (bytes.isEmpty) return 'The file is empty';
    if (bytes.length > maxBytes) return 'Image is too large (max 2 MB)';
    // 3. Real content: check the file signature, not just the name.
    if (!_hasImageSignature(bytes)) return 'This file is not a real image';
    // 4. Decode check: the engine must be able to read the pixels.
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      codec.dispose();
    } catch (_) {
      return 'This image is damaged and cannot be opened';
    }
    return null;
  }

  static bool _hasImageSignature(Uint8List b) {
    if (b.length < 12) return false;
    final jpeg = b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;
    final png = b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;
    final webp = String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(b.sublist(8, 12)) == 'WEBP';
    return jpeg || png || webp;
  }
}
