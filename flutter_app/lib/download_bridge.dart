import 'package:flutter/services.dart';

/// Tells Android that a surah is being saved, so it keeps the app alive in the
/// background and shows the progress in the notification shade. Everything is
/// best effort: on the web, in tests, and on a build without the native side
/// there is simply no service and the download still runs in the foreground.
class DownloadBridge {
  static const _ch = MethodChannel('noor/download');
  static bool _active = false;

  static Future<void> start(String title, String sub) async {
    _active = true;
    try {
      await _ch.invokeMethod('start', {'title': title, 'sub': sub, 'pct': -1});
    } catch (_) {}
  }

  static Future<void> update(String title, String sub, int pct) async {
    if (!_active) return;
    try {
      await _ch.invokeMethod('update', {'title': title, 'sub': sub, 'pct': pct});
    } catch (_) {}
  }

  static Future<void> stop() async {
    if (!_active) return;
    _active = false;
    try {
      await _ch.invokeMethod('stop');
    } catch (_) {}
  }
}
