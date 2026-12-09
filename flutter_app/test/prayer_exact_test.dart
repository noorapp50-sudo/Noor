import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';

PrayerTimes _pt(double lat, double lng, DateTime d) => PrayerTimes(
      Coordinates(lat, lng),
      DateComponents.from(d),
      CalculationMethod.egyptian.getParameters(),
    );

void main() {
  test('exact times keep the seconds the rounded values drop', () {
    final pt = _pt(31.2597, 32.2841, DateTime(2026, 12, 9, 12));
    final pairs = {
      'fajr': [pt.fajr, pt.fajrExact],
      'dhuhr': [pt.dhuhr, pt.dhuhrExact],
      'asr': [pt.asr, pt.asrExact],
      'maghrib': [pt.maghrib, pt.maghribExact],
      'isha': [pt.isha, pt.ishaExact],
    };
    for (final e in pairs.entries) {
      final rounded = e.value[0], exact = e.value[1];
      expect(rounded.second, 0, reason: '${e.key} display stays on the minute');
      expect(rounded.millisecond, 0);
      final drift = exact.difference(rounded).inSeconds.abs();
      expect(drift, lessThan(31), reason: '${e.key} drift must stay under half a minute');
      // rounding is still round-to-nearest-minute
      final expectMinute = exact.minute + (exact.second / 60).round();
      expect(rounded.minute % 60, expectMinute % 60, reason: '${e.key} rounding unchanged');
      print('${e.key}: display=${rounded.toIso8601String()} exact=${exact.toIso8601String()} drift=${exact.difference(rounded).inMilliseconds}ms');
    }
  });

  test('exact times stay inside the day and in order', () {
    for (var day = 0; day < 60; day++) {
      final d = DateTime(2026, 1, 1, 12).add(Duration(days: day));
      final pt = _pt(30.0444, 31.2357, d);
      final seq = [pt.fajrExact, pt.dhuhrExact, pt.asrExact, pt.maghribExact, pt.ishaExact];
      for (var i = 1; i < seq.length; i++) {
        expect(seq[i].isAfter(seq[i - 1]), isTrue, reason: 'order on $d');
      }
      expect(pt.fajrExact.second, isNot(0), reason: 'a day with a whole-minute fajr is unlikely: $d');
    }
  });
}
