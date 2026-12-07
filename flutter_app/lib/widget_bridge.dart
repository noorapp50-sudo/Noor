import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'state.dart';

/// Feeds the Android home-screen widget (port of widget-bridge.ts).
class WidgetBridge {
  static const _ch = MethodChannel('noor/widget');

  static Future<void> push(UserProfile? p, {String? hijri, bool? dark}) async {
    if (kIsWeb || p == null) return;
    try {
      await _ch.invokeMethod('setPrayerTimes', {
        'lat': p.governorate.lat,
        'lng': p.governorate.lng,
        'city': p.governorate.name,
        'username': p.name,
        if (hijri != null) 'hijriDate': hijri,
      });
      if (dark != null) {
        await _ch.invokeMethod('setTheme', {'theme': dark ? 'dark' : 'light'});
      }
    } catch (_) {}
  }
}
