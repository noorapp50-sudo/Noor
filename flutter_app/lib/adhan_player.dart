import 'dart:io';

import 'package:flutter/services.dart';

/// Plays the full adhan through the Android foreground service, so it keeps
/// going with the screen locked and can be stopped.
///
/// The scheduled notification can only carry a notification sound, which
/// Android fixes per channel and cuts off, and which cannot be stopped. This
/// path exists for the adhan itself.
class AdhanPlayer {
  static const _ch = MethodChannel('noor/adhan');

  static Future<bool> play(String voice, {String label = 'الأذان'}) async {
    if (!Platform.isAndroid) return false;
    try {
      await _ch.invokeMethod('play', {'voice': voice, 'label': label});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// True while the service is still playing, so a screen that opens because
  /// the alarm already started the adhan does not restart it from the top.
  static Future<bool> isPlaying() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _ch.invokeMethod<bool>('isPlaying') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Arms the real prayer-time alarm a few minutes out, for testing.
  static Future<void> testIn(int seconds) async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod('testIn', {'seconds': seconds});
    } catch (_) {}
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod('stop');
    } catch (_) {}
  }
}
