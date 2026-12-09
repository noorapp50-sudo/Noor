import 'package:adhan/adhan.dart';

/// One place that decides when a prayer actually is.
///
/// The adhan library rounds every time to the nearest minute, so a prayer whose
/// real instant is 14:29:39 is handed to the app as 14:30:00 and a prayer at
/// 05:04:15 becomes 05:04:00. Scheduling the notification on that rounded value
/// can therefore call the adhan up to half a minute before the prayer has
/// entered - the "it fires ~20 seconds early" report.
///
/// [display] keeps the rounded minute, which is what a printed timetable shows
/// and what the app prints. [effective] is the instant the alarm and the
/// countdown use: the later of the rounded minute and the exact instant, so the
/// adhan never lands before the printed minute and never lands before the
/// prayer has actually entered.
class PrayerClock {
  static PrayerTimes times(double lat, double lng, DateTime day) => PrayerTimes(
        Coordinates(lat, lng),
        DateComponents.from(day),
        CalculationMethod.egyptian.getParameters(),
      );

  /// The rounded minute, for display only.
  static Map<String, DateTime> display(double lat, double lng, DateTime day) {
    final pt = times(lat, lng, day);
    return {
      'fajr': pt.fajr,
      'sunrise': pt.sunrise,
      'dhuhr': pt.dhuhr,
      'asr': pt.asr,
      'maghrib': pt.maghrib,
      'isha': pt.isha,
    };
  }

  /// The instant the notification, the adhan and the countdown all use.
  static Map<String, DateTime> effective(double lat, double lng, DateTime day) {
    final pt = times(lat, lng, day);
    DateTime later(DateTime rounded, DateTime exact) =>
        exact.isAfter(rounded) ? exact : rounded;
    return {
      'fajr': later(pt.fajr, pt.fajrExact),
      'sunrise': later(pt.sunrise, pt.sunriseExact),
      'dhuhr': later(pt.dhuhr, pt.dhuhrExact),
      'asr': later(pt.asr, pt.asrExact),
      'maghrib': later(pt.maghrib, pt.maghribExact),
      'isha': later(pt.isha, pt.ishaExact),
    };
  }

  /// Same day, moved by [dayOffset] days, at noon so DST edges cannot shift it.
  static DateTime dayFrom(DateTime now, int dayOffset) =>
      DateTime(now.year, now.month, now.day + dayOffset, 12);
}
