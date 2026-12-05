import 'package:flutter/services.dart';

/// Tap feedback: a click sound plus a light vibration on phones.
/// Uses only built-in Flutter services (no extra package).
void tapFeedback() {
  SystemSound.play(SystemSoundType.click);
  HapticFeedback.selectionClick();
}
