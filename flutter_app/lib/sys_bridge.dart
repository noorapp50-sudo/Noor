import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Small bridge to Android system settings screens (battery, exact alarms, app info).
class NoorSys {
  static const _ch = MethodChannel('noor/sys');
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> batteryExempt() async {
    if (!isAndroid) return false;
    try {
      return (await _ch.invokeMethod<bool>('batteryExempt')) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Copies a res/raw sound into the app cache and returns the file path, so
  /// the in-app player plays the same single copy the notification uses.
  static Future<String?> rawAudioFile(String name) async {
    if (!isAndroid) return null;
    try {
      return await _ch.invokeMethod<String>('rawAudioFile', {'name': name});
    } catch (_) {
      return null;
    }
  }

  static Future<void> _call(String m) async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod(m);
    } catch (_) {}
  }

  static Future<bool> canFsi() async {
    if (!isAndroid) return true;
    try {
      return (await _ch.invokeMethod<bool>('canFsi')) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openFsi() => _call('openFsi');
  static Future<void> requestBattery() => _call('requestBattery');
  static Future<void> openAppSettings() => _call('openAppSettings');
  static Future<void> openNotifSettings() => _call('openNotifSettings');
  static Future<void> openExactAlarm() => _call('openExactAlarm');
}
