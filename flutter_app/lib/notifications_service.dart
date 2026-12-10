import 'theme.dart';
import 'dart:math' as math;
import 'prayer_clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'daily_messages.dart';
import 'adhan_player.dart';

/// Prayer + daily notifications — port of notifications.ts.
/// Same ID scheme, channels, messages and Egypt-pinned times as the original.
class NoorNotifications {
  NoorNotifications._();
  static final NoorNotifications instance = NoorNotifications._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? pendingLaunchRoute;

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
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final lp = launch?.notificationResponse?.payload;
    if (launch?.didNotificationLaunchApp == true && lp != null && lp.startsWith('/adhan/')) {
      pendingLaunchRoute = lp;
    }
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

  Future<bool> requestPermissions() => _ensurePermission();

  Future<bool> exactAllowed() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> checkPermission() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return await android.areNotificationsEnabled() ?? false;
  }

  Map<String, DateTime> _timesForDay(double lat, double lng, int dayOffset) {
    // Exact instants, not the library's rounded minute: the alarm must never
    // land before the prayer has entered. See PrayerClock.
    final t = PrayerClock.effective(lat, lng, PrayerClock.dayInZone(dayOffset));
    return {
      'Fajr': t['fajr']!,
      'Dhuhr': t['dhuhr']!,
      'Asr': t['asr']!,
      'Maghrib': t['maghrib']!,
      'Isha': t['isha']!,
    };
  }

  /// Adhan voices: id -> (Arabic label, short credit). Files live in
  /// android res/raw/adhan_<id>.ogg, the only copy of the adhan sounds.
  static const _kiwi = 'مكتبة Kiwifu/adhan-mp3 (بلا ترخيص موثق، للاستخدام الشخصي)';
  static const adhanVoices = <String, (String, String)>{
    'qatami': ('الشيخ ناصر القطامي', _kiwi),
    'alafasy': ('الشيخ مشاري العفاسي', _kiwi),
    'abdulbasit': ('الشيخ عبد الباسط عبد الصمد (مصر)', _kiwi),
    'mustafa': ('الشيخ مصطفى إسماعيل (مصر)', _kiwi),
    'refaat': ('الشيخ محمد رفعت (القاهرة)', _kiwi),
    'hussary': ('الشيخ محمود خليل الحصري (القاهرة)', _kiwi),
    'banna': ('الشيخ محمود علي البنا (القاهرة)', _kiwi),
    'shuaisha': ('الشيخ أبو العينين شعيشع (القاهرة)', _kiwi),
    'fajr_cairo': ('أذان الفجر، القاهرة', _kiwi),
    'fajr_alafasy': ('أذان الفجر، مشاري العفاسي', _kiwi),
    'fajr_abdulbasit': ('أذان الفجر، عبد الباسط عبد الصمد', _kiwi),
    'fajr_makki': ('أذان الفجر، الحرم المكي', _kiwi),
  };
  static const fajrVoiceIds = ['fajr_cairo', 'fajr_alafasy', 'fajr_abdulbasit', 'fajr_makki'];

  /// Voice to use for [prayer] given the user's choices.
  static Future<String> adhanVoiceFor(String prayer) async {
    final prefs = await SharedPreferences.getInstance();
    if (prayer == 'Fajr') {
      final f = prefs.getString('adhan_fajr_voice') ?? 'fajr_cairo';
      return fajrVoiceIds.contains(f) ? f : 'fajr_cairo';
    }
    final v = prefs.getString('adhan_voice') ?? 'qatami';
    return (adhanVoices.containsKey(v) && !fajrVoiceIds.contains(v)) ? v : 'qatami';
  }

  /// The prayer-time notification. Silent on purpose: the adhan sound has one
  /// owner, the foreground service, which plays the whole adhan and can be
  /// stopped. A channel sound here played a second copy of the adhan a second
  /// after the service started, which is what the two overlapping adhans were.
  /// It still opens the adhan screen on the lock screen, and that screen starts
  /// the service if the alarm has not already.
  static NotificationDetails adhanDetailsFor(String voice) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'adhan_${voice}_v3',
        'الأذان - ${adhanVoices[voice]?.$1 ?? voice}',
        channelDescription: 'تنبيه دخول وقت الصلاة، والصوت من خدمة الأذان',
        importance: Importance.max,
        priority: Priority.max,
        icon: 'ic_stat_noor',
        color:  NoorColors.accent,
        playSound: false,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
  }

  /// Diagnostic: why might the adhan not fire? Each entry: (label, ok, hint).
  Future<List<(String, bool, String)>> diagnose() async {
    final out = <(String, bool, String)>[];
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) {
      out.add(('النظام', false, 'التشخيص متاح على أندرويد فقط'));
      return out;
    }
    final notif = await android.areNotificationsEnabled() ?? false;
    out.add(('إذن الإشعارات', notif,
        notif ? 'مفعّل' : 'فعّله من إعدادات التطبيق ثم الإشعارات'));
    bool exact = false;
    try {
      exact = await android.canScheduleExactNotifications() ?? false;
    } catch (_) {}
    out.add(('التنبيه في الوقت بالظبط', exact,
        exact ? 'مسموح' : 'اسمح بـ "المنبهات والتذكيرات" من إعدادات التطبيق'));
    final prefs = await SharedPreferences.getInstance();
    final soundOn = (prefs.getString('adhan_sound') ?? 'on') == 'on';
    out.add(('صوت الأذان داخل التنبيه', soundOn,
        soundOn ? 'مفعّل' : 'فعّله من الإعدادات'));
    final pending = await _plugin.pendingNotificationRequests();
    final adhanPending = pending.where((n) => (n.payload ?? '').startsWith('/adhan/')).length;
    out.add(('أذانات مجدولة', adhanPending > 0,
        adhanPending > 0 ? '$adhanPending أذان مجدول للأيام القادمة' : 'لا يوجد أذان مجدول، افتح التطبيق مرة لإعادة الجدولة'));
    try {
      final ch = await android.getNotificationChannels();
      final c = ch?.where((x) => x.id.startsWith('adhan_')).toList() ?? [];
      final ok = c.isNotEmpty && c.every((x) => x.importance == Importance.max);
      out.add(('قناة الأذان', ok,
          ok ? 'صوت عالي مفعّل' : 'قناة الأذان مكتومة أو غير موجودة، افتح إعدادات الإشعارات وارفع الأهمية'));
    } catch (_) {}
    return out;
  }

  /// Silent: the sound comes from the foreground service, not the channel.
  NotificationDetails _silentAdhanDetails() => NotificationDetails(
        android: AndroidNotificationDetails(
          'noor_adhan_now',
          'الأذان الآن',
          channelDescription: 'إشعار صامت أثناء تشغيل الأذان',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_noor',
          color:  NoorColors.accent,
          playSound: false,
          enableVibration: false,
          ongoing: true,
          visibility: NotificationVisibility.public,
        ),
      );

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
        color:  NoorColors.accent,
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

  /// Everything the prayer scheduler would send, as data. `_schedulePrayers`
  /// only hands these to the plugin, so a test that inspects this list is
  /// looking at exactly what the phone is told to do.
  Future<List<NoorNotif>> prayerPlan(double lat, double lng,
      {int days = 14}) async {
    final prefs = await SharedPreferences.getInstance();
    final pre20 = (prefs.getString('notif_pre20') ?? 'on') == 'on';
    final pre10 = (prefs.getString('notif_pre10') ?? 'on') == 'on';
    final atTime = (prefs.getString('notif_at') ?? 'on') == 'on';
    final adhanOn = (prefs.getString('adhan_sound') ?? 'on') == 'on';
    final out = <NoorNotif>[];
    for (var day = 0; day < days; day++) {
      final times = _timesForDay(lat, lng, day);
      for (final p in _prayers) {
        if ((prefs.getString(p.$4) ?? 'on') != 'on') continue;
        final t = times[p.$1];
        if (t == null) continue;
        if (pre20) {
          out.add(NoorNotif(
              id: _prayerNotifId(day, p.$3, 0),
              at: t.subtract(const Duration(minutes: 20)),
              body: 'صلاة ${p.$2} بعد ٢٠ دقيقة ♥️',
              route: '/',
              prayer: p.$1,
              kind: 'pre20'));
        }
        if (pre10) {
          out.add(NoorNotif(
              id: _prayerNotifId(day, p.$3, 1),
              at: t.subtract(const Duration(minutes: 10)),
              body: 'صلاة ${p.$2} بعد ١٠ دقائق ♥️',
              route: '/',
              prayer: p.$1,
              kind: 'pre10'));
        }
        if (atTime) {
          out.add(NoorNotif(
              id: _prayerNotifId(day, p.$3, 2),
              at: t,
              body: 'حان الآن موعد صلاة ${p.$2} — قم للصلاة ♥️',
              route: adhanOn ? '/adhan/${p.$1}' : '/',
              prayer: p.$1,
              kind: 'at'));
        }
      }
    }
    return out;
  }

  Future<void> _schedulePrayers(double lat, double lng) async {
    final details = _details('prayers', 'إشعارات الصلاة',
        'تذكير بمواقيت الصلاة', Importance.max);
    final prefs = await SharedPreferences.getInstance();
    final adhanOn = (prefs.getString('adhan_sound') ?? 'on') == 'on';
    for (final n in await prayerPlan(lat, lng)) {
      if (n.kind != 'at') {
        await _zoned(n.id, n.body, n.at, n.route, details);
        continue;
      }
      final voice = await adhanVoiceFor(n.prayer);
      await _zoned(n.id, n.body, n.at, n.route,
          adhanOn ? adhanDetailsFor(voice) : details);
    }
  }

  static const dailyCats = <(String, String, String)>[
    ('quran', 'آيات', '/quran'),
    ('hadith', 'أحاديث', '/hadith'),
    ('azkar', 'أذكار وأدعية', '/azkar'),
    ('sunnah', 'سنن وآداب', '/sunnah'),
  ];

  static const _fridayMsgs = [
    'جمعة مباركة، لا تنس قراءة سورة الكهف والإكثار من الصلاة على النبي ﷺ',
    'يوم الجمعة فيه ساعة إجابة، ادعُ الله بما تحب',
    'من الجمعة إلى الجمعة، جدّد نيتك واقرأ الكهف',
  ];

  /// Deterministic, interleaved pool: categories alternate and each category is
  /// shuffled with a fixed seed, so the order is stable across reschedules and
  /// no message repeats until the whole pool has been used.
  List<DailyMessage> _dailyPool(Set<String> cats) {
    final seen = <String>{};
    final byCat = <String, List<DailyMessage>>{};
    for (final m in kDailyMessages) {
      if (!seen.add(m.text)) continue;
      final id = switch (m.route) {
        '/quran' => 'quran',
        '/hadith' => 'hadith',
        '/azkar' => 'azkar',
        '/sunnah' => 'sunnah',
        _ => 'other',
      };
      if (id == 'other' || !cats.contains(id)) continue;
      byCat.putIfAbsent(id, () => []).add(m);
    }
    final lists = <List<DailyMessage>>[];
    var seed = 7;
    for (final c in dailyCats) {
      final l = byCat[c.$1];
      if (l == null) continue;
      l.shuffle(math.Random(seed++));
      lists.add(l);
    }
    final out = <DailyMessage>[];
    var i = 0;
    while (out.length < lists.fold<int>(0, (a, l) => a + l.length)) {
      for (final l in lists) {
        if (i < l.length) out.add(l[i]);
      }
      i++;
    }
    return out;
  }

  /// The planned daily notifications: (time, message), up to 35 days ahead.
  Future<List<(DateTime, DailyMessage)>> dailyPlan({int days = 35}) async {
    final prefs = await SharedPreferences.getInstance();
    final out = <(DateTime, DailyMessage)>[];
    if ((prefs.getString('notif_daily') ?? 'on') != 'on') return out;
    final hour = (int.tryParse(prefs.getString('notif_daily_hour') ?? '17') ?? 17).clamp(0, 23);
    final count = (int.tryParse(prefs.getString('notif_daily_count') ?? '1') ?? 1).clamp(1, 3);
    final raw = prefs.getString('notif_daily_cats');
    final cats = (raw == null || raw.isEmpty ? dailyCats.map((c) => c.$1).toList() : raw.split(',')).toSet();
    final pool = _dailyPool(cats);
    if (pool.isEmpty) return out;
    final fixed = switch (count) {
      1 => <(int, int)>[],
      2 => <(int, int)>[(10, 0)],
      _ => <(int, int)>[(8, 30), (12, 0)],
    };
    // Any hour of the day is allowed, so the chosen hour can land on a fixed
    // slot (10:00 with two a day, 08:30/12:00 with three). Nudge the later copy
    // by 5 minutes rather than firing two notifications at the same instant.
    final seen = <int>{};
    final times = <(int, int)>[];
    for (final slot in [...fixed, (hour, 0)]) {
      var mins = slot.$1 * 60 + slot.$2;
      while (seen.contains(mins) && mins < 23 * 60 + 55) {
        mins += 5;
      }
      seen.add(mins);
      times.add((mins ~/ 60, mins % 60));
    }
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final epochDay = midnight.millisecondsSinceEpoch ~/ 86400000;
    for (var d = 0; d < days; d++) {
      final day = DateTime(midnight.year, midnight.month, midnight.day + d);
      for (var k = 0; k < times.length; k++) {
        final at = DateTime(day.year, day.month, day.day, times[k].$1, times[k].$2);
        if (!at.isAfter(now)) continue;
        if (day.weekday == DateTime.friday && k == 0) {
          out.add((at, DailyMessage(_fridayMsgs[(epochDay + d) ~/ 7 % _fridayMsgs.length], '/quran')));
          continue;
        }
        out.add((at, pool[((epochDay + d) * times.length + k) % pool.length]));
      }
    }
    return out;
  }

  Future<void> _scheduleDaily() async {
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getString('notif_daily') ?? 'on') != 'on') return;
    final details = _details('daily', 'الإشعار اليومي',
        'آيات وأحاديث وأذكار يومية', Importance.high);
    final plan = await dailyPlan();
    for (var i = 0; i < plan.length; i++) {
      await _zoned(_dailyNotifId(i), plan[i].$2.text, plan[i].$1, plan[i].$2.route, details);
    }
  }

  /// Fires a notification right now so the user can see/hear how it looks.
  Future<void> showTest({required bool adhan}) async {
    if (!_initialized) return;
    if (!await checkPermission()) await _ensurePermission();
    final prefs = await SharedPreferences.getInstance();
    final voice = await adhanVoiceFor('Dhuhr');
    final details = adhan && (prefs.getString('adhan_sound') ?? 'on') == 'on'
        ? adhanDetailsFor(voice)
        : _details('daily', 'الإشعار اليومي', 'آيات وأحاديث وأذكار يومية', Importance.high);
    final msg = kDailyMessages[DateTime.now().second % kDailyMessages.length];
    if (adhan && (prefs.getString('adhan_sound') ?? 'on') == 'on') {
      // Full adhan through the foreground service, so it survives a locked
      // screen and can be stopped from the notification.
      if (await AdhanPlayer.play(voice)) {
        await _plugin.show(
            id: 999001,
            title: 'نُور',
            body: 'الأذان شغّال — اقفل الشاشة وجرّبه',
            notificationDetails: _silentAdhanDetails(),
            payload: '/');
        return;
      }
    }
    await _plugin.show(
        id: 999001,
        title: 'نُور',
        body: adhan ? 'هكذا يظهر إشعار وقت الصلاة ♥️' : msg.text,
        notificationDetails: details,
        payload: adhan ? '/' : msg.route);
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

/// One planned prayer notification: what would be sent, and when.
class NoorNotif {
  final int id;
  final DateTime at;
  final String body;
  final String route;
  final String prayer;

  /// pre20, pre10 or at.
  final String kind;
  const NoorNotif({
    required this.id,
    required this.at,
    required this.body,
    required this.route,
    required this.prayer,
    required this.kind,
  });

  @override
  String toString() => '$kind ${prayer} ${at.toIso8601String()} id=$id';
}
