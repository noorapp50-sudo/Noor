import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'daily_messages.dart';

/// Prayer + daily notifications — port of notifications.ts.
/// Same ID scheme, channels, messages and Egypt-pinned times as the original.
class NoorNotifications {
  NoorNotifications._();
  static final NoorNotifications instance = NoorNotifications._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _prayers = [
    ('Fajr', 'الفجر', 0, 'notif_fajr'),
    ('Dhuhr', 'الظهر', 1, 'notif_dhuhr'),
    ('Asr', 'العصر', 2, 'notif_asr'),
    ('Maghrib', 'المغرب', 3, 'notif_maghrib'),
    ('Isha', 'العشاء', 4, 'notif_isha'),
  ];

  int _prayerNotifId(int day, int prayerIdx, int type) =>
      day * 10000 + prayerIdx * 100 + type;
  int _dailyNotifId(int slot) => 500000 + slot;

  Future<void> init(void Function(String route) onTapRoute) async {
    if (_initialized) return;
    _initialized = true;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    } catch (_) {}
    const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_noor'));
    await _plugin.initialize(settings: settings,
        onDidReceiveNotificationResponse: (resp) {
      final route = resp.payload;
      if (route != null && route.isNotEmpty) {
        try {
          onTapRoute(route);
        } catch (_) {}
      }
    });
  }

  Future<bool> _ensurePermission() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    try {
      await android.requestExactAlarmsPermission();
    } catch (_) {}
    return granted ?? false;
  }

  Future<bool> checkPermission() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return await android.areNotificationsEnabled() ?? false;
  }

  Map<String, DateTime> _timesForDay(double lat, double lng, int dayOffset) {
    final now = DateTime.now();
    final d = DateTime(now.year, now.month, now.day + dayOffset, 12);
    final pt = PrayerTimes(Coordinates(lat, lng), DateComponents.from(d),
        CalculationMethod.egyptian.getParameters());
    return {
      'Fajr': pt.fajr,
      'Dhuhr': pt.dhuhr,
      'Asr': pt.asr,
      'Maghrib': pt.maghrib,
      'Isha': pt.isha,
    };
  }

  NotificationDetails _details(String channelId, String channelName,
      String channelDesc, Importance importance) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: importance,
        priority: Priority.high,
        icon: 'ic_stat_noor',
        color: const Color(0xFFC19A6B),
        enableVibration: true,
      ),
    );
  }

  Future<void> _zoned(int id, String body, DateTime at, String route,
      NotificationDetails details) async {
    final when = tz.TZDateTime.from(at, tz.local);
    if (when.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
        id: id,
        title: 'نُور',
        body: body,
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: route);
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  Future<void> cancelPrayers() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final n in pending) {
      if (n.id < 500000) await _plugin.cancel(id: n.id);
    }
  }

  Future<void> cancelDaily() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final n in pending) {
      if (n.id >= 500000) await _plugin.cancel(id: n.id);
    }
  }

  Future<void> _schedulePrayers(double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    final details = _details('prayers', 'إشعارات الصلاة',
        'تذكير بمواقيت الصلاة', Importance.max);
    for (var day = 0; day < 14; day++) {
      final times = _timesForDay(lat, lng, day);
      for (final p in _prayers) {
        final enabled = (prefs.getString(p.$4) ?? 'on') == 'on';
        if (!enabled) continue;
        final t = times[p.$1];
        if (t == null) continue;
        await _zoned(_prayerNotifId(day, p.$3, 0),
            'صلاة ${p.$2} بعد 20 دقيقة ♥️',
            t.subtract(const Duration(minutes: 20)), '/', details);
        await _zoned(_prayerNotifId(day, p.$3, 1),
            'صلاة ${p.$2} بعد 10 دقائق ♥️',
            t.subtract(const Duration(minutes: 10)), '/', details);
        await _zoned(_prayerNotifId(day, p.$3, 2),
            'حان الآن موعد صلاة ${p.$2} — قم للصلاة ♥️', t, '/', details);
      }
    }
  }

  Future<void> _scheduleDaily() async {
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getString('notif_daily') ?? 'on') != 'on') return;
    final hour = (int.tryParse(
                prefs.getString('notif_daily_hour') ?? '17') ??
            17)
        .clamp(13, 21);
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final epochDay = todayMidnight.millisecondsSinceEpoch ~/ 86400000;
    final details = _details('daily', 'الإشعار اليومي',
        'آيات وأحاديث وأذكار يومية', Importance.high);
    for (var slot = 0; slot < 30; slot++) {
      final at = DateTime(todayMidnight.year, todayMidnight.month,
          todayMidnight.day + slot, hour);
      if (!at.isAfter(now)) continue;
      final msg = kDailyMessages[(epochDay + slot) % kDailyMessages.length];
      await _zoned(_dailyNotifId(slot), msg.text, at, msg.route, details);
    }
  }

  /// Full schedule: permission → cancel → reschedule prayers + daily.
  /// Called on app startup and governorate change.
  Future<void> scheduleAll(double lat, double lng) async {
    if (!_initialized) return;
    if (!await _ensurePermission()) return;
    await cancelAll();
    await _schedulePrayers(lat, lng);
    await _scheduleDaily();
  }

  Future<void> reschedulePrayers(double lat, double lng) async {
    if (!_initialized || !await checkPermission()) return;
    await cancelPrayers();
    await _schedulePrayers(lat, lng);
  }

  Future<void> rescheduleDaily() async {
    if (!_initialized || !await checkPermission()) return;
    await cancelDaily();
    await _scheduleDaily();
  }
}
