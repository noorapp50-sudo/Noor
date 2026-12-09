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

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod('stop');
    } catch (_) {}
  }
}
