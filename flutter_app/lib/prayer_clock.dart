import 'package:adhan/adhan.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One place that decides when a prayer actually is.
///
/// Two things used to go wrong here:
///
/// 1. The adhan library rounds every time to the nearest minute, so a prayer
///    whose real instant is 14:29:39 was handed to the app as 14:30:00 and the
///    notification could fire up to half a minute before the prayer entered.
///    [display] keeps the rounded minute (what a printed timetable shows);
///    [effective] is the later of the rounded minute and the true instant, so
///    the adhan never lands before the printed minute and never before the
///    prayer has actually entered.
///
/// 2. Prayer times were built in the phone's own timezone. When the phone is
///    abroad that both shows the times in the wrong clock and, near midnight,
///    asks for the wrong day. Everything here is expressed in the app's own
///    zone ([zoneName]), so the alarm is the same instant wherever he is.
class PrayerClock {
  /// The clock the app lives on. Every Egyptian governorate is in this zone.
  static const zoneName = 'Africa/Cairo';

  static bool _ready = false;

  static tz.Location zone() {
    if (!_ready) {
      tzdata.initializeTimeZones();
      _ready = true;
    }
    return tz.getLocation(zoneName);
  }

  /// [when] expressed on the app's clock, same instant.
  static DateTime inZone(DateTime when) => tz.TZDateTime.from(when, zone());

  /// The calendar date in the app's zone, as a plain noon DateTime carrying
  /// that date's year/month/day. Noon keeps DST edges from shifting the day.
  static DateTime dayInZone(int dayOffset, {DateTime? now}) {
    final n = inZone(now ?? DateTime.now());
    return DateTime(n.year, n.month, n.day + dayOffset, 12);
  }

  static PrayerTimes times(double lat, double lng, DateTime day) => PrayerTimes(
        Coordinates(lat, lng),
        DateComponents.from(day),
        CalculationMethod.egyptian.getParameters(),
      );

  /// The rounded minute, on the app's clock, for display only.
  static Map<String, DateTime> display(double lat, double lng, DateTime day) {
    final pt = times(lat, lng, day);
    return {
      'fajr': inZone(pt.fajr),
      'sunrise': inZone(pt.sunrise),
      'dhuhr': inZone(pt.dhuhr),
      'asr': inZone(pt.asr),
      'maghrib': inZone(pt.maghrib),
      'isha': inZone(pt.isha),
    };
  }

  /// The instant the notification, the adhan and the countdown all use.
  static Map<String, DateTime> effective(double lat, double lng, DateTime day) {
    final pt = times(lat, lng, day);
    DateTime later(DateTime rounded, DateTime exact) =>
        exact.isAfter(rounded) ? exact : rounded;
    return {
      'fajr': inZone(later(pt.fajr, pt.fajrExact)),
      'sunrise': inZone(later(pt.sunrise, pt.sunriseExact)),
      'dhuhr': inZone(later(pt.dhuhr, pt.dhuhrExact)),
      'asr': inZone(later(pt.asr, pt.asrExact)),
      'maghrib': inZone(later(pt.maghrib, pt.maghribExact)),
      'isha': inZone(later(pt.isha, pt.ishaExact)),
    };
  }
}
