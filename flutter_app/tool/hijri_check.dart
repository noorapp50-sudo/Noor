import 'package:hijri/hijri_calendar.dart';
void main() {
  HijriCalendar.language = 'ar';
  final h = HijriCalendar.fromDate(DateTime(2026, 12, 8));
  print('2026-12-08 -> ${h.hYear}-${h.hMonth}-${h.hDay} ${h.longMonthName}');
  print('weekday: ${DateTime(2026,12,8).weekday}'); // 2 = Tuesday
  // known anchor: 1 Muharram 1447 was 2025-06-26
  final a = HijriCalendar.fromDate(DateTime(2025, 6, 26));
  print('2025-06-26 -> ${a.hYear}-${a.hMonth}-${a.hDay}');
}
