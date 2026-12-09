import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/prayer_clock.dart';

void main() {
  const lat = 30.0444, lng = 31.2357; // Cairo

  test('times are on the app clock, not the phone clock', () {
    final winter = PrayerClock.display(lat, lng, DateTime(2026, 12, 9, 12));
    final summer = PrayerClock.display(lat, lng, DateTime(2026, 7, 1, 12));
    // Egypt: +2 in winter, +3 while DST runs. If the phone's zone leaked in,
    // these would follow the phone instead.
    expect(winter['fajr']!.timeZoneOffset, const Duration(hours: 2));
    expect(summer['fajr']!.timeZoneOffset, const Duration(hours: 3));
    expect(winter['dhuhr']!.hour, 11);
    expect(summer['maghrib']!.hour, greaterThanOrEqualTo(18));
  });

  test('the day is taken from the app clock, not the phone date', () {
    // 23:30 UTC on 9 Dec is 01:30 on 10 Dec in Cairo.
    final d = PrayerClock.dayInZone(0, now: DateTime.utc(2026, 12, 9, 23, 30));
    expect([d.year, d.month, d.day], [2026, 12, 10]);
    // and the next day rolls cleanly
    final n = PrayerClock.dayInZone(1, now: DateTime.utc(2026, 12, 9, 23, 30));
    expect([n.year, n.month, n.day], [2026, 12, 11]);
  });

  test('effective is never before the exact instant and stays in its minute', () {
    for (var day = 0; day < 30; day++) {
      final d = DateTime(2026, 3, 20, 12).add(Duration(days: day)); // spans the Apr DST change
      final eff = PrayerClock.effective(lat, lng, d);
      final disp = PrayerClock.display(lat, lng, d);
      for (final k in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
        expect(eff[k]!.isBefore(disp[k]!), isFalse, reason: '$k on $d');
        expect(eff[k]!.difference(disp[k]!).inSeconds, lessThan(60), reason: '$k on $d');
      }
    }
  });
}
