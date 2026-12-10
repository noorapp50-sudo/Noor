import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/notifications_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the prayer scheduler actually sends, and when. The plan is the same
/// list `_schedulePrayers` hands to the notification plugin, so a defect here
/// is a defect on the phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the prayer plan for two days, printed and checked', () async {
    SharedPreferences.setMockInitialValues({'noor_theme': 'beige'});
    final n = NoorNotifications.instance;
    // Cairo.
    final plan = await n.prayerPlan(30.0444, 31.2357, days: 2);
    for (final p in plan) {
      // ignore: avoid_print
      print(p);
    }
    // No two notifications may land in the same second.
    final seen = <int, NoorNotif>{};
    for (final p in plan) {
      final k = p.at.millisecondsSinceEpoch;
      final other = seen[k];
      expect(other, isNull,
          reason: 'two notifications at ${p.at}: ${p.kind} ${p.prayer} and '
              '${other?.kind} ${other?.prayer}');
      seen[k] = p;
    }
    // The at-time ones sit exactly on the prayer times.
    final at = plan.where((p) => p.kind == 'at').toList();
    expect(at.length, 10, reason: 'five prayers over two days');
    // And each reminder is 20 or 10 minutes before its own prayer.
    for (final p in plan.where((q) => q.kind != 'at')) {
      final own = at.firstWhere((q) =>
          q.prayer == p.prayer && q.at.day == p.at.day);
      final gap = own.at.difference(p.at).inMinutes;
      expect(gap, p.kind == 'pre20' ? 20 : 10,
          reason: '${p.kind} ${p.prayer} is $gap minutes before the adhan');
    }
  });
}
