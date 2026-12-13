// Firebase configuration for the Smart Habit Tracker.
//
// Generated from the Firebase console (project mohamed-s-portfolio-5d3fa,
// the project that hosts smart-habit-tracker-ms.web.app). These are public
// client identifiers, not secrets: they are safe to commit, which is exactly
// how the FlutterFire CLI ships them too.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Default [FirebaseOptions] for the current platform.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const String _apiKey = 'AIzaSyD5D5cyPn1QwEFS4RRWbKjr9z2qyN6KW40';
  static const String _projectId = 'mohamed-s-portfolio-5d3fa';
  static const String _senderId = '413157370436';
  static const String _authDomain = '$_projectId.firebaseapp.com';
  static const String _storageBucket = '$_projectId.firebasestorage.app';

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:413157370436:web:fc7f7bf670c9ecbf4d2a11',
    messagingSenderId: _senderId,
    projectId: _projectId,
    authDomain: _authDomain,
    storageBucket: _storageBucket,
    // Firebase Analytics (Google Analytics 4) for the web build. Public, like
    // the rest of this file: it is the measurement ID the browser sends with
    // each event.
    measurementId: 'G-0ZV500MFJM',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:413157370436:android:795ac3136eecd9f84d2a11',
    messagingSenderId: _senderId,
    projectId: _projectId,
    storageBucket: _storageBucket,
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:413157370436:ios:7d705a4d5ba26d204d2a11',
    messagingSenderId: _senderId,
    projectId: _projectId,
    storageBucket: _storageBucket,
    iosBundleId: 'edu.anu.smartHabitTracker',
  );
}
