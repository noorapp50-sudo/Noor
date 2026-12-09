import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'prayer_clock.dart';
import 'state.dart';

/// Feeds the Android home-screen widget (port of widget-bridge.ts).
class WidgetBridge {
  static const _ch = MethodChannel('noor/widget');

  static Future<void> push(UserProfile? p, {String? hijri, bool? dark}) async {
    if (kIsWeb || p == null) return;
    try {
      // Exact instants for the widget's countdown, so the widget and the
      // notification cannot disagree. The app is the single source of truth;
      // the Kotlin side only computes its own times when this is missing.
      final now = DateTime.now();
      final today =
          PrayerClock.effective(p.governorate.lat, p.governorate.lng, now);
      final order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
      final ms = [for (final k in order) today[k]!.millisecondsSinceEpoch];
      final nowMs = now.millisecondsSinceEpoch;
      var nextAt = 0;
      for (final t in ms) {
        if (t > nowMs) {
          nextAt = t;
          break;
        }
      }
      if (nextAt == 0) {
        nextAt = PrayerClock.effective(p.governorate.lat, p.governorate.lng,
            DateTime(now.year, now.month, now.day + 1, 12))['fajr']!.millisecondsSinceEpoch;
      }
      await _ch.invokeMethod('setPrayerTimes', {
        'lat': p.governorate.lat,
        'lng': p.governorate.lng,
        'city': p.governorate.name,
        'username': p.name,
        if (hijri != null) 'hijriDate': hijri,
        'timesDay': now.year * 10000 + now.month * 100 + now.day,
        'timesMs': ms.join(','),
        'nextAtMs': nextAt,
      });
      if (dark != null) {
        await _ch.invokeMethod('setTheme', {'theme': dark ? 'dark' : 'light'});
      }
    } catch (_) {}
  }
}
