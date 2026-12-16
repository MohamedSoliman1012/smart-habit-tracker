import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

import 'daily_log_service.dart';

/// Where the number on screen comes from, so the UI never has to guess.
enum StepSource {
  checking, // still asking the phone
  sensor, // the hardware step counter is delivering readings
  manual, // no sensor: the user is counting by hand
  unavailable, // no sensor, and nothing counted by hand yet
}

/// The one place that owns today's step count.
///
/// The hardware sensor reports the steps since the phone booted, so the first
/// reading of the day is saved as a baseline and every later reading has that
/// baseline subtracted. The count is written to the daily log
/// (SharedPreferences), which is what the dashboard card and the Sports tool
/// both read, so the two can never disagree.
///
/// It starts at app launch rather than when the Sports tab opens, so steps
/// taken while the user is on another screen are not lost.
///
/// If the device has no sensor, or the permission is refused, the service says
/// so and stays at [StepSource.unavailable]. It never invents a number: the
/// screen shows a dash until the user counts by hand.
class StepService extends ChangeNotifier {
  StepService({DailyLogService? log}) : _log = log ?? DailyLogService(); // A test can pass its own storage.
  final DailyLogService _log; // Where today's count is kept.

  StreamSubscription<StepCount>? _sub; // The live sensor feed, once it starts.
  Timer? _firstReading; // Gives up on a silent sensor instead of waiting for ever.
  int _steps = 0; // Today's steps so far.
  StepSource _source = StepSource.checking; // Where that number comes from.
  String _status = 'Checking the step sensor...'; // One sentence for the screen.
  bool _disposed = false; // Guards notifyListeners after dispose.

  int get steps => _steps;
  StepSource get source => _source;
  String get status => _status;
  bool get isChecking => _source == StepSource.checking;
  bool get hasSensor => _source == StepSource.sensor;

  /// True only when there is a number worth showing: measured by the sensor,
  /// or counted by the user by hand.
  bool get hasCount =>
      _source == StepSource.sensor || _source == StepSource.manual;

  /// Called once, at app start.
  Future<void> start() async {
    // The stored value is today's: the key carries the date, so a count from
    // yesterday cannot leak into today.
    _steps = await _log.getCount('steps');
    _notify();
    if (kIsWeb) {
      _set(StepSource.unavailable,
          'No step sensor in a browser. Count by hand instead.');
      return;
    }
    try {
      // Android 10 and later ask the user once for activity recognition.
      final status = await Permission.activityRecognition.request();
      if (!status.isGranted) {
        _set(StepSource.unavailable,
            'Step permission was not granted. Count by hand instead.');
        return;
      }
      _sub = Pedometer.stepCountStream.listen(
        _onStep,
        onError: (Object _) => _set(StepSource.unavailable,
            'This device has no step sensor. Count by hand instead.'),
        cancelOnError: true,
      );
      // Some devices accept the permission and then never send a reading. After
      // six seconds without one, say so instead of leaving "checking" on screen.
      _firstReading = Timer(const Duration(seconds: 6), () {
        if (_source == StepSource.checking) {
          _set(StepSource.unavailable,
              'No step readings from this device. Count by hand instead.');
        }
      });
    } catch (_) {
      _set(StepSource.unavailable,
          'The step sensor could not be opened. Count by hand instead.');
    }
  }

  Future<void> _onStep(StepCount event) async {
    _firstReading?.cancel(); // The sensor is alive, so the guard can go.
    // The sensor total since the phone booted, so today's count is the part
    // above the first reading of the day.
    var base = await _log.getCount('stepBase');
    if (base == 0 || event.steps < base) {
      // First reading today, or the phone rebooted and the total restarted.
      base = event.steps;
      await _log.setCount('stepBase', base);
    }
    final today = event.steps - base;
    if (today != _steps) {
      _steps = today;
      await _log.setCount('steps', today);
    }
    _source = StepSource.sensor;
    _status = 'Live from your phone sensor';
    _notify();
  }

  /// For a device with no sensor: the user adds or removes steps by hand.
  Future<void> addManually(int delta) async {
    _steps = (_steps + delta).clamp(0, 1000000);
    if (_source != StepSource.sensor) _source = StepSource.manual;
    await _log.setCount('steps', _steps);
    _notify();
  }

  void _set(StepSource source, String status) {
    _source = source;
    _status = status;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _firstReading?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
