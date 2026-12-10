import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'prayer_clock.dart';
import 'state.dart';

/// Feeds the Android home-screen widget (port of widget-bridge.ts).
class WidgetBridge {
  /// yyyyMMdd on the app's clock, so the widget drops times across a day
  /// boundary even when the phone's own date differs.
  static int _zoneDayNumber(DateTime now) {
    final d = PrayerClock.inZone(now);
    return d.year * 10000 + d.month * 100 + d.day;
  }

  static const _ch = MethodChannel('noor/widget');

  static Future<void> push(UserProfile? p, {String? hijri, bool? dark}) async {
    if (kIsWeb || p == null) return;
    try {
      // Exact instants for the widget's countdown, so the widget and the
      // notification cannot disagree. The app is the single source of truth;
      // the Kotlin side only computes its own times when this is missing.
      final now = DateTime.now();
      final order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
      // Today and tomorrow: the native alarm reads this list, and with one day
      // in it the adhan went quiet for a whole day whenever the app was not
      // opened again.
      final ms = <int>[];
      for (var d = 0; d < 2; d++) {
        final day = PrayerClock.effective(p.governorate.lat,
            p.governorate.lng, PrayerClock.dayInZone(d, now: now));
        ms.addAll([for (final k in order) day[k]!.millisecondsSinceEpoch]);
      }
      final nowMs = now.millisecondsSinceEpoch;
      var nextAt = 0;
      for (final t in ms) {
        if (t > nowMs) {
          nextAt = t;
          break;
        }
      }
      if (nextAt == 0) nextAt = ms.last;
      await _ch.invokeMethod('setPrayerTimes', {
        'lat': p.governorate.lat,
        'lng': p.governorate.lng,
        'city': p.governorate.name,
        'username': p.name,
        if (hijri != null) 'hijriDate': hijri,
        'timesDay': _zoneDayNumber(now),
        'timesMs': ms.join(','),
        'nextAtMs': nextAt,
      });
      if (dark != null) {
        await _ch.invokeMethod('setTheme', {'theme': dark ? 'dark' : 'light'});
      }
    } catch (_) {}
  }
}
