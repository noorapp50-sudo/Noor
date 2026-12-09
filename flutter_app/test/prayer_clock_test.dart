import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/prayer_clock.dart';

void main() {
  test('the alarm never lands before the prayer has entered', () {
    const lat = 31.2597, lng = 32.2841;
    for (var day = 0; day < 90; day++) {
      final d = DateTime(2026, 1, 1, 12).add(Duration(days: day));
      final display = PrayerClock.display(lat, lng, d);
      final eff = PrayerClock.effective(lat, lng, d);
      final exact = PrayerClock.times(lat, lng, d);
      final exactMap = {
        'fajr': exact.fajrExact,
        'dhuhr': exact.dhuhrExact,
        'asr': exact.asrExact,
        'maghrib': exact.maghribExact,
        'isha': exact.ishaExact,
      };
      for (final k in exactMap.keys) {
        expect(eff[k]!.isBefore(exactMap[k]!), isFalse, reason: '$k early on $d');
        expect(eff[k]!.isBefore(display[k]!), isFalse, reason: '$k before its printed minute on $d');
        expect(eff[k]!.difference(display[k]!).inSeconds, lessThan(60), reason: '$k drift on $d');
      }
    }
  });
}
