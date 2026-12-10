import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../notifications_service.dart';
import '../state.dart';
import '../sys_bridge.dart';
import '../adhan_player.dart';
import '../theme.dart';
import '../ui_kit.dart';
import 'adhan.dart';

const _prayerList = <(String, String)>[
  ('fajr', 'الفجر'),
  ('dhuhr', 'الظهر'),
  ('asr', 'العصر'),
  ('maghrib', 'المغرب'),
  ('isha', 'العشاء'),
];
/// Every hour of the day, midnight to midnight (١٢ص … ١١ص, ١٢م … ١١م).
const _hours = <(String, int)>[
  ('١٢ص', 0), ('١ص', 1), ('٢ص', 2), ('٣ص', 3), ('٤ص', 4), ('٥ص', 5),
  ('٦ص', 6), ('٧ص', 7), ('٨ص', 8), ('٩ص', 9), ('١٠ص', 10), ('١١ص', 11),
  ('١٢م', 12), ('١م', 13), ('٢م', 14), ('٣م', 15), ('٤م', 16), ('٥م', 17),
  ('٦م', 18), ('٧م', 19), ('٨م', 20), ('٩م', 21), ('١٠م', 22), ('١١م', 23),
];

/// Notifications + Android permissions in one place: every notification type
/// has its own switch, and every permission shows live status with a button.
class NotifSettingsPage extends StatefulWidget {
  final AppState state;
  /// Offscreen render mode: pretend the permissions were answered, since the
  /// platform channels are not there in a test.
  static bool testMode = false;
  const NotifSettingsPage({super.key, required this.state});
  @override
  State<NotifSettingsPage> createState() => _NotifSettingsPageState();
}

class _NotifSettingsPageState extends State<NotifSettingsPage> with WidgetsBindingObserver {
  final Map<String, bool> _on = {};
  int _hour = 17, _count = 1;
  Set<String> _cats = {'quran', 'hadith', 'azkar', 'sunnah'};
  bool _loaded = false;
  // permissions
  bool _pNotif = false, _pExact = false, _pBattery = false, _pFsi = true;

  bool _v(String k) => _on[k] ?? true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refreshPerms();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    for (final k in ['notif_pre20', 'notif_pre10', 'notif_at', 'adhan_sound', 'notif_daily', for (final x in _prayerList) 'notif_${x.$1}']) {
      _on[k] = (p.getString(k) ?? 'on') == 'on';
    }
    _hour = int.tryParse(p.getString('notif_daily_hour') ?? '17') ?? 17;
    _count = (int.tryParse(p.getString('notif_daily_count') ?? '1') ?? 1).clamp(1, 3);
    final raw = p.getString('notif_daily_cats');
    if (raw != null && raw.isNotEmpty) _cats = raw.split(',').toSet();
    await _refreshPerms();
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _refreshPerms() async {
    if (kIsWeb || NotifSettingsPage.testMode) {
      // Web demo: fake a mixed state so the layout can be checked.
      if (mounted) setState(() { _pNotif = true; _pExact = false; _pBattery = false; });
      return;
    }
    final n = await NoorNotifications.instance.checkPermission();
    final e = await NoorNotifications.instance.exactAllowed();
    final b = await NoorSys.batteryExempt();
    if (mounted) {
      final f = await NoorSys.canFsi();
      setState(() { _pNotif = n; _pExact = e; _pBattery = b; _pFsi = f; });
    }
  }

  Future<void> _setStr(String k, String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(k, v);
  }

  Future<void> _toggle(String k) async {
    final next = !_v(k);
    setState(() => _on[k] = next);
    await _setStr(k, next ? 'on' : 'off');
    _prayersChanged();
  }

  void _prayersChanged() {
    final g = widget.state.profile?.governorate;
    if (g != null) {
      Future.delayed(const Duration(milliseconds: 300), () => NoorNotifications.instance.reschedulePrayers(g.lat, g.lng));
    }
  }

  Future<void> _dailyChanged() async {
    await NoorNotifications.instance.rescheduleDaily();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: noorPhotoBg( NoorColors.bgA),
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            NoorHero(
              title: 'الإشعارات والأذونات',
              subtitle: 'اتحكم في كل إشعار لوحده',
              icon: Icons.notifications_active_rounded,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: !_loaded
                  ?  Center(child: CircularProgressIndicator(color: kGold))
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
                      _permissions(),
                      const SizedBox(height: 16),
                      _prayerPanel(),
                      const SizedBox(height: 16),
                      _dailyPanel(),
                      const SizedBox(height: 16),
                      _toolsPanel(),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }

  // ---------- pieces ----------

  Widget _panel(String title, IconData icon, List<Widget> children, {String? sub}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: noorCardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration:  BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent])),
            child: Icon(icon, size: 19, color:  NoorColors.panel2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w800, color: kCream)),
              if (sub != null) Text(sub, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        ...children,
      ]),
    );
  }

  Widget _switchRow(String label, String sub, bool value, VoidCallback onTap, {bool enabled = true}) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14.5, fontWeight: FontWeight.w700, color: kCream)),
                if (sub.isNotEmpty) Text(sub, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted, height: 1.4)),
              ]),
            ),
            const SizedBox(width: 10),
            _GoldSwitch(on: value),
          ]),
        ),
      ),
    );
  }

  Widget _divider() => Container(height: 1, color:  NoorColors.accentSoft.withValues(alpha: 0.1));

  Widget _permRow(String label, String hint, bool ok, String btn, VoidCallback onTap, {bool optional = false}) {
    final c = ok ?  Color(0xFF4ADE80) : (optional ? kMuted :  NoorColors.border);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Icon(ok ? Icons.check_circle_rounded : (optional ? Icons.radio_button_unchecked_rounded : Icons.error_rounded), color: c, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w700, color: kCream)),
            Text(ok ? 'مفعّل' : hint, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted, height: 1.4)),
          ]),
        ),
        if (!ok) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient:  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent]),
              ),
              child: Text(btn, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w800, color: NoorColors.onAccent)),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _permissions() {
    final allOk = _pNotif && _pExact && _pBattery && _pFsi;
    return _panel(
      'الأذونات',
      Icons.verified_user_rounded,
      [
        _permRow('إذن الإشعارات', 'من غيره مفيش أي إشعار هيوصل', _pNotif, 'اسمح', () async {
          final ok = await NoorNotifications.instance.requestPermissions();
          if (!ok) await NoorSys.openNotifSettings();
          _refreshPerms();
        }),
        _permRow('التنبيه في الوقت بالظبط', 'من غيره الأذان ممكن يتأخر دقايق', _pExact, 'اسمح', () async {
          await NoorSys.openExactAlarm();
        }),
        _permRow('شاشة الأذان فوق القفل', 'من غيرها الشاشة مش هتفتح لوحدها والتليفون مقفول', _pFsi, 'اسمح', () async {
          await NoorSys.openFsi();
          _refreshPerms();
        }),
        _permRow('عدم تقييد البطارية', 'عشان الأذان يشتغل والتطبيق مقفول', _pBattery, 'استثنِ', () async {
          await NoorSys.requestBattery();
        }),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(child: _linkBtn(Icons.notifications_rounded, 'إعدادات إشعارات النظام', NoorSys.openNotifSettings)),
            const SizedBox(width: 8),
            Expanded(child: _linkBtn(Icons.settings_rounded, 'معلومات التطبيق', NoorSys.openAppSettings)),
          ]),
        ),
        if (allOk)
           Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('كل الأذونات الأساسية تمام', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Color(0xFF4ADE80))),
          ),
      ],
      sub: allOk ? 'كله تمام' : 'في أذونات ناقصة',
    );
  }

  Widget _linkBtn(IconData i, String t, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(color:  NoorColors.accentSoft.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.25))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(i, size: 16, color: kGold),
            const SizedBox(width: 6),
            Flexible(child: Text(t, textAlign: TextAlign.center, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kCream))),
          ]),
        ),
      );

  Widget _prayerPanel() {
    return _panel(
      'إشعارات الصلاة',
      Icons.mosque_rounded,
      [
        _switchRow('قبل الصلاة بـ ٢٠ دقيقة', 'تنبيه هادي إن الصلاة قربت', _v('notif_pre20'), () => _toggle('notif_pre20')),
        _divider(),
        _switchRow('قبل الصلاة بـ ١٠ دقايق', 'تنبيه تاني قبلها بشوية', _v('notif_pre10'), () => _toggle('notif_pre10')),
        _divider(),
        _switchRow('إشعار وقت الصلاة', 'يوصل في الميعاد بالظبط', _v('notif_at'), () => _toggle('notif_at')),
        _divider(),
        _switchRow('صوت الأذان', _v('notif_at') ? 'الأذان يتسمع مع إشعار الوقت' : 'فعّل إشعار وقت الصلاة الأول', _v('adhan_sound') && _v('notif_at'), () => _toggle('adhan_sound'), enabled: _v('notif_at')),
        _divider(),
         Padding(
          padding: EdgeInsets.only(top: 10, bottom: 6),
          child: Text('الصلوات اللي توصلك إشعاراتها', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w700, color: kGold)),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final pr in _prayerList)
            _chip(pr.$2, _v('notif_${pr.$1}'), () => _toggle('notif_${pr.$1}')),
        ]),
        const SizedBox(height: 12),
        _navRow(Icons.volume_up_rounded, 'صوت الأذان', 'اختار صوت الأذان العادي', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdhanVoicePage(onChanged: _prayersChanged)))),
        _navRow(Icons.nightlight_round, 'صوت أذان الفجر', 'فيه «الصلاة خير من النوم»', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdhanVoicePage(fajr: true, onChanged: _prayersChanged)))),
        const SizedBox(height: 4),
      ],
      sub: 'كل نوع ليه مفتاحه',
    );
  }

  Widget _chip(String t, bool on, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: on ?  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent]) : null,
            color: on ? null :  NoorColors.accentSoft.withValues(alpha: 0.08),
            border: Border.all(color: on ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.25)),
          ),
          child: Text(t, style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w800, color: on ?  NoorColors.panel2 : kCream)),
        ),
      );

  Widget _navRow(IconData i, String t, String sub, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Icon(i, size: 20, color: kGold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w700, color: kCream)),
                Text(sub, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
              ]),
            ),
             Icon(Icons.chevron_right_rounded, color: kGold),
          ]),
        ),
      );

  Widget _dailyPanel() {
    final on = _v('notif_daily');
    return _panel(
      'الإشعار اليومي',
      Icons.auto_awesome_rounded,
      [
        _switchRow('الإشعار اليومي', 'آية أو حديث أو ذكر، كل مرة حاجة مختلفة', on, () async {
          await _toggle('notif_daily');
          await _dailyChanged();
        }),
        if (on) ...[
          _divider(),
           Padding(
            padding: EdgeInsets.only(top: 10, bottom: 6),
            child: Text('كام إشعار في اليوم', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w700, color: kGold)),
          ),
          Row(children: [
            for (final n in [1, 2, 3]) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    setState(() => _count = n);
                    await _setStr('notif_daily_count', '$n');
                    _dailyChanged();
                  },
                  child: _segment(n == 1 ? 'مرة' : n == 2 ? 'مرتين' : '٣ مرات', _count == n),
                ),
              ),
              if (n != 3) const SizedBox(width: 8),
            ],
          ]),
           Padding(
            padding: EdgeInsets.only(top: 14, bottom: 6),
            child: Text('الساعة', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w700, color: kGold)),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final h in _hours)
              _chip(h.$1, _hour == h.$2, () async {
                setState(() => _hour = h.$2);
                await _setStr('notif_daily_hour', '${h.$2}');
                _dailyChanged();
              }),
          ]),
          if (_count > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_count == 2 ? 'مع إشعار ثابت الساعة ١٠ ص' : 'مع إشعارين ثابتين الساعة ٨:٣٠ ص و١٢ ظ',
                  style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
            ),
           Padding(
            padding: EdgeInsets.only(top: 14, bottom: 6),
            child: Text('نوع المحتوى', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w700, color: kGold)),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in NoorNotifications.dailyCats)
              _chip(c.$2, _cats.contains(c.$1), () async {
                final next = {..._cats};
                if (next.contains(c.$1)) {
                  if (next.length == 1) return; // keep at least one
                  next.remove(c.$1);
                } else {
                  next.add(c.$1);
                }
                setState(() => _cats = next);
                await _setStr('notif_daily_cats', next.join(','));
                _dailyChanged();
              }),
          ]),
        ],
      ],
      sub: on ? 'ما بيتكررش لحد ما المجموعة كلها تخلص' : 'مقفول',
    );
  }

  Widget _segment(String t, bool on) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: on ?  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent]) : null,
          color: on ? null :  NoorColors.accentSoft.withValues(alpha: 0.08),
          border: Border.all(color: on ? kGold :  NoorColors.accentSoft.withValues(alpha: 0.25)),
        ),
        child: Text(t, style: TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w800, color: on ?  NoorColors.panel2 : kCream)),
      );

  Widget _toolsPanel() {
    return _panel(
      'تجربة وتشخيص',
      Icons.build_circle_rounded,
      [
        _navRow(Icons.notifications_active_outlined, 'إشعار تجريبي (يومي)', 'يوصلك دلوقتي عشان تشوف شكله', () async {
          await NoorNotifications.instance.showTest(adhan: false);
        }),
        _navRow(Icons.volume_up_outlined, 'إشعار تجريبي (وقت الصلاة)', 'بصوت الأذان لو الصوت مفعّل', () async {
          await NoorNotifications.instance.showTest(adhan: true);
        }),
        _navRow(Icons.fullscreen_rounded, 'تجربة شاشة الأذان', 'الشاشة اللي بتفتح مع الأذان', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhanPage(prayer: 'Maghrib')))),
        _navRow(Icons.alarm_rounded, 'جرّب الأذان بعد دقيقتين', 'اقفل الشاشة وسيب الموبايل — ده منبه حقيقي', () async {
          await AdhanPlayer.testIn(120);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('اتظبط. اقفل الشاشة واستنى دقيقتين',
                  style: TextStyle(fontFamily: 'Tajawal'))));
        }),
        _navRow(Icons.troubleshoot_rounded, 'ليه الأذان ماشتغلش؟', 'فحص كامل لكل الإعدادات', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhanDiagnosticPage()))),
      ],
    );
  }
}

class _GoldSwitch extends StatelessWidget {
  final bool on;
  const _GoldSwitch({required this.on});
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 50,
      height: 28,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: on ?  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent]) : null,
        color: on ? null : const Color(0x33FFFFFF),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 180),
        alignment: on ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ?  NoorColors.panel2 :  NoorColors.accent),
        ),
      ),
    );
  }
}
