import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Analytics behind a wall the app can never fall through.
///
/// Every call is fire-and-forget and wrapped in a try/catch: if the analytics
/// SDK is missing, blocked by the browser, or the project has no Analytics
/// property, the app behaves exactly as it did before. Analytics is a
/// nice-to-have, never a dependency.
class Analytics {
  Analytics._();
  static final Analytics instance = Analytics._();

  FirebaseAnalytics? _analytics;
  bool _ready = false;

  /// True once the SDK answered. Tests and debug builds can check this.
  bool get isReady => _ready;

  /// Start in the background: the first frame never waits for analytics.
  void start() {
    unawaited(_init());
  }

  Future<void> _init() async {
    try {
      final analytics = FirebaseAnalytics.instance;
      _analytics = analytics;
      await analytics
          .setAnalyticsCollectionEnabled(true)
          .timeout(const Duration(seconds: 5));
      _ready = true;
    } catch (_) {
      // No analytics on this platform or in this browser. Stay silent.
      _ready = false;
    }
  }

  /// Send one event. Never throws, never awaits.
  void log(String name, [Map<String, Object>? parameters]) {
    final analytics = _analytics;
    if (!_ready || analytics == null) return;
    try {
      unawaited(
        analytics
            .logEvent(name: name, parameters: parameters)
            .catchError((Object _) {}),
      );
    } catch (_) {
      // A failed event must never surface to the user.
    }
  }

  /// A screen view for the main tabs and the pushed screens.
  void screen(String name) {
    log('screen_view', <String, Object>{
      'screen_name': name,
      if (kIsWeb) 'screen_class': 'web',
    });
  }

  void login() => log('login', <String, Object>{'method': 'password'});

  void signUp() => log('sign_up', <String, Object>{'method': 'password'});

  void logout() => log('logout');

  void habitCreated(String category) =>
      log('habit_created', <String, Object>{'category': category});

  void habitCompleted(String category, String frequency) =>
      log('habit_completed', <String, Object>{
        'category': category,
        'frequency': frequency,
      });

  void habitDeleted() => log('habit_deleted');
}
