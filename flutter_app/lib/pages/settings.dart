import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../guard_bridge.dart';
import '../notifications_service.dart';
import 'adhan.dart';
import '../state.dart';
import '../theme.dart';
import '../ui_kit.dart';

/// الخصائص — 1:1 port of Settings.tsx

/// Pushed routes live outside AppScope; the settings sections read the
/// live AppState from here (set by _SettingsPageState.build).
late AppState activeSettingsState;

const kBgPresets = <(String, String)>[
  ('bg1', 'قبة الصخرة'),
  ('bg2', 'المسجد النبوي'),
  ('bg3', 'مكة الليل'),
  ('bg4', 'الكعبة المشرفة'),
  ('bg5', 'المسجد الحرام'),
  ('bg6', 'ساعة مكة'),
  ('bg7', 'القبة الخضراء'),
  ('bg8', 'الكعبة والبرج'),
  ('bg9', 'الكعبة ليلاً'),
  ('bg10', 'كثبان الصحراء'),
  ('bg11', 'غابة الضباب'),
  ('bg12', 'درب التبانة'),
  ('bg13', 'بحر هادئ'),
  ('bg14', 'خليج الكهف'),
  ('bg15', 'زهور الأزاليا'),
  ('bg16', 'ممر الزهور'),
  ('bg17', 'مطر المدينة'),
  ('bg18', 'مطر رمادي'),
];
class SettingsPage extends StatefulWidget {
  final AppState state;
  const SettingsPage({super.key, required this.state});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onState);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onState);
    super.dispose();
  }

  void _onState() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    activeSettingsState = state;
    final dark = context.isDark;
    final hasBg = state.hasBg;
    final sectionBg = hasBg
        ? (dark
            ? const Color(0xE00A0804)
            : const Color(0xEBFDFBF5))
        : (dark ? const Color(0x0AFFFFFF) : const Color(0x0FC19A6B));
    final borderColor =
        dark ? const Color(0x33C19A6B) : const Color(0x4DC19A6B);
    final textColor = dark ? const Color(0xFFE8D9B8) : NoorColors.panel;
    final subText =
        dark ? const Color(0x8CE8D9B8) : const Color(0xFF8B5E3C);

    return Scaffold(
      backgroundColor:
          hasBg ? Colors.transparent : (dark ? NoorColors.bgB : const Color(0xFFFDFBF5)),
      body: SafeArea(
        child: Column(children: [
          NoorHero(
            title: 'الخصائص',
            subtitle: 'خصّص التطبيق على ذوقك',
            icon: Icons.tune_rounded,
            chips: const ['التنبيهات', 'المظهر', 'نسخة احتياطية'],
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
              children: [
                _group('التنبيهات والصلاة', 'الأذان والإشعارات وحارس الأوقات', Icons.notifications_active_rounded),
                _NotificationsSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                _PrayerGuardSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                _group('المظهر', 'حجم الخط والشفافية والخلفية', Icons.palette_rounded),
                _FontSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                _OpacitySection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                _BackgroundSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                _group('بياناتك', 'احفظ تقدّمك واسترجعه', Icons.cloud_sync_rounded),
                _BackupSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x0FC19A6B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text('تُطبَّق التغييرات فوراً على التطبيق كله',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: subText)),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

Widget _group(String title, String sub, IconData icon) => Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Color(0xFFF1D9A0), Color(0xFFC19A6B)]),
            boxShadow: const [BoxShadow(color: Color(0x55C19A6B), blurRadius: 10)],
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF2A1A08)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE8C98F),
                    shadows: [Shadow(color: Color(0xCC000000), blurRadius: 8)])),
            Text(sub,
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: Color(0xFFF1E6CF),
                    shadows: [Shadow(color: Color(0xCC000000), blurRadius: 8)])),
          ]),
        ),
      ]),
    );

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final List<Color> gradient;
  final String title, subtitle;
  final Color textColor, subText;
  const _SectionHeader(
      {required this.icon,
      required this.gradient,
      required this.title,
      required this.subtitle,
      required this.textColor,
      required this.subText});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: gradient),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE8C98F), width: 1.4),
          boxShadow: [BoxShadow(color: gradient.first.withOpacity(0.45), blurRadius: 14)],
        ),
        child: Icon(icon, size: 20, color: Colors.white),
      ),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: const Color(0xFFF3E6C8))),
        const SizedBox(height: 2),
        Text(subtitle,
            style: TextStyle(
                fontFamily: 'Tajawal', fontSize: 12, color: subText)),
      ]),
    ]);
  }
}

Widget _section(
    {required Color bg, required Color border, required Widget child}) {
  final dark = bg.alpha < 0xF0 && bg != const Color(0x0FC19A6B) ? true : bg.computeLuminance() < 0.5;
  return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: dark
          ? const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF2A2218), Color(0xFF1A140C)])
          : null,
      color: dark ? null : bg,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0x40E8C98F)),
      boxShadow: const [
        BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8)),
        BoxShadow(color: Color(0x10E8C98F), blurRadius: 0, spreadRadius: 0),
      ],
    ),
    child: child,
  );
}

class _Toggle extends StatelessWidget {
  final bool on;
  final VoidCallback onToggle;
  const _Toggle({required this.on, required this.onToggle});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 24,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: on
              ? const LinearGradient(
                  colors: [Color(0xFF7B5EA7), Color(0xFF5B3E8A)])
              : null,
          color: on ? null : const Color(0x40969696),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 2)]),
          ),
        ),
      ),
    );
  }
}

/// الاشعارات — prayer + daily toggles (persisted; native scheduling lands with APK).
class _NotificationsSection extends StatefulWidget {
  final Color sectionBg, borderColor, textColor, subText;
  const _NotificationsSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});
  @override
  State<_NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<_NotificationsSection> {
  static const _hours = <(String, int)>[
    ('1م', 13), ('2م', 14), ('3م', 15), ('4م', 16), ('5م', 17),
    ('6م', 18), ('7م', 19), ('8م', 20), ('9م', 21),
  ];
  static const _prayers = <(String, String)>[
    ('fajr', 'الفجر'), ('dhuhr', 'الظهر'), ('asr', 'العصر'),
    ('maghrib', 'المغرب'), ('isha', 'العشاء'),
  ];
  final Map<String, bool> _prayerOn = {};
  bool _dailyOn = true;
  int _dailyHour = 17;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      setState(() {
        for (final (id, _) in _prayers) {
          _prayerOn[id] = (p.getString('notif_$id') ?? 'on') == 'on';
        }
        _dailyOn = (p.getString('notif_daily') ?? 'on') == 'on';
        _dailyHour = int.tryParse(p.getString('notif_daily_hour') ?? '17') ?? 17;
      });
    });
  }

  Future<void> _set(String key, bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, v ? 'on' : 'off');
  }

  @override
  Widget build(BuildContext context) {
    // On web the original shows an "Android only" card; the full UI ships on Android.
    if (kIsWeb) {
      return _section(
        bg: widget.sectionBg,
        border: widget.borderColor,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _SectionHeader(
              icon: Icons.notifications_outlined,
              gradient: const [Color(0xFF7B5EA7), Color(0xFF5B3E8A)],
              title: 'الاشعارات',
              subtitle: 'متاحة على تطبيق الاندرويد فقط',
              textColor: widget.textColor,
              subText: widget.subText),
          const SizedBox(height: 8),
          Center(
            child: Text('الاشعارات تعمل على النسخة المثبتة (APK)',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: widget.subText)),
          ),
        ]),
      );
    }

    return _section(
      bg: widget.sectionBg,
      border: widget.borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.notifications_outlined,
            gradient: const [Color(0xFF7B5EA7), Color(0xFF5B3E8A)],
            title: 'الاشعارات',
            subtitle: 'مجدولة لمدة 35 يوم — تعمل بدون نت وبدون انترنت',
            textColor: widget.textColor,
            subText: widget.subText),
        const SizedBox(height: 16),
        Text('اشعارات الصلاة — قبل 20 دقيقة، قبل 10 دقائق، عند الاذان',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: widget.subText)),
        const SizedBox(height: 8),
        ..._prayers.map((pr) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0x0FC19A6B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: widget.borderColor),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(pr.$2,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: widget.textColor)),
                ),
                _Toggle(
                  on: _prayerOn[pr.$1] ?? true,
                  onToggle: () {
                    final next = !(_prayerOn[pr.$1] ?? true);
                    setState(() => _prayerOn[pr.$1] = next);
                    _set('notif_${pr.$1}', next);
                    final g = activeSettingsState.profile?.governorate;
                    if (g != null) {
                      Future.delayed(const Duration(milliseconds: 300), () =>
                          NoorNotifications.instance
                              .reschedulePrayers(g.lat, g.lng));
                    }
                  },
                ),
              ]),
            )),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AdhanVoicePage(onChanged: () {
                    final g = activeSettingsState.profile?.governorate;
                    if (g != null) {
                      NoorNotifications.instance
                          .reschedulePrayers(g.lat, g.lng);
                    }
                  }))),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x0FC19A6B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.borderColor),
            ),
            child: Row(children: [
              Expanded(
                  child: Text('صوت الأذان (القطامي، العفاسي، مشايخ مصر)',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: widget.textColor))),
              const Icon(Icons.chevron_left, color: Color(0xFFC19A6B)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AdhanVoicePage(fajr: true, onChanged: () {
                    final g = activeSettingsState.profile?.governorate;
                    if (g != null) {
                      NoorNotifications.instance
                          .reschedulePrayers(g.lat, g.lng);
                    }
                  }))),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x0FC19A6B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.borderColor),
            ),
            child: Row(children: [
              Expanded(
                  child: Text('صوت أذان الفجر (فيه الصلاة خير من النوم)',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: widget.textColor))),
              const Icon(Icons.chevron_left, color: Color(0xFFC19A6B)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdhanDiagnosticPage())),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x0FC19A6B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.borderColor),
            ),
            child: Row(children: [
              Expanded(
                  child: Text('لماذا لم يعمل الأذان؟ (تشخيص)',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: widget.textColor))),
              const Icon(Icons.chevron_left, color: Color(0xFFC19A6B)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const AdhanPage(prayer: 'Maghrib', autoPlay: false))),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x0FC19A6B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.borderColor),
            ),
            child: Row(children: [
              Expanded(
                  child: Text('تجربة شاشة الأذان',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: widget.textColor))),
              const Icon(Icons.chevron_left, color: Color(0xFFC19A6B)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text('الاشعار اليومي — اية او حديث او ذكر',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: widget.subText)),
          ),
          _Toggle(
              on: _dailyOn,
              onToggle: () {
                setState(() => _dailyOn = !_dailyOn);
                _set('notif_daily', _dailyOn);
                Future.delayed(const Duration(milliseconds: 300),
                    () => NoorNotifications.instance.rescheduleDaily());
              }),
        ]),
        if (_dailyOn) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x0FC19A6B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.borderColor),
            ),
            child: Column(children: [
              Text('اختر الساعة التي تريد استقبال الاشعار فيها يومياً',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      color: widget.subText)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 9,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.55,
                children: _hours.map((h) {
                  final sel = _dailyHour == h.$2;
                  return InkWell(
                    onTap: () async {
                      setState(() => _dailyHour = h.$2);
                      final p = await SharedPreferences.getInstance();
                      await p.setString('notif_daily_hour', '${h.$2}');
                      NoorNotifications.instance.rescheduleDaily();
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: sel
                            ? const LinearGradient(colors: [
                                Color(0xFF7B5EA7),
                                Color(0xFF5B3E8A)
                              ])
                            : null,
                        color: sel ? null : const Color(0x14C19A6B),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: sel
                                ? const Color(0xFF7B5EA7)
                                : widget.borderColor,
                            width: 1.5),
                      ),
                      child: Text(h.$1,
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: sel ? Colors.white : widget.subText)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Text(
                'سيصلك الاشعار كل يوم الساعة ${_hours.firstWhere((h) => h.$2 == _dailyHour, orElse: () => _hours[4]).$1} بالضبط',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7B5EA7)),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Center(
          child: Text('الاشعارات مجدولة محليا — تشتغل حتى لو التطبيق مقفول',
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 12, color: widget.subText)),
        ),
      ]),
    );
  }
}

/// حارس أوقات الصلاة — Android-only in the original; native service lands with APK.
class _PrayerGuardSection extends StatefulWidget {
  final Color sectionBg, borderColor, textColor, subText;
  const _PrayerGuardSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});
  @override
  State<_PrayerGuardSection> createState() => _PrayerGuardSectionState();
}

class _PrayerGuardSectionState extends State<_PrayerGuardSection>
    with WidgetsBindingObserver {
  bool _enabled = false, _loading = true, _overlay = false, _acc = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh().whenComplete(() {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!NoorGuard.isAndroid) return;
    final en = await NoorGuard.isEnabled();
    final p = await NoorGuard.checkPermissions();
    if (mounted) {
      setState(() {
        _enabled = en;
        _overlay = p.overlay;
        _acc = p.accessibility;
      });
    }
  }

  Widget _perm(bool ok, String label, String hint, String btn, VoidCallback onTap) {
    final c = ok ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withOpacity(ok ? 0.07 : 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withOpacity(ok ? 0.25 : 0.2)),
      ),
      child: Row(children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ok ? '$label ✓' : label,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: c)),
            if (!ok)
              Text(hint,
                  style: TextStyle(
                      fontFamily: 'Tajawal', fontSize: 12, color: widget.subText)),
          ]),
        ),
        if (!ok)
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: const Color(0xFFC19A6B),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(btn,
                  style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    const grad = [Color(0xFFC19A6B), Color(0xFF8B5E3C)];
    if (!NoorGuard.isAndroid) {
      return _section(
        bg: widget.sectionBg,
        border: widget.borderColor,
        child: _SectionHeader(
            icon: Icons.verified_user_outlined,
            gradient: grad,
            title: 'حارس أوقات الصلاة',
            subtitle: 'متاح على تطبيق الاندرويد فقط',
            textColor: widget.textColor,
            subText: widget.subText),
      );
    }
    final all = _overlay && _acc;
    return _section(
      bg: widget.sectionBg,
      border: widget.borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: grad),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.verified_user_outlined,
                size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('حارس أوقات الصلاة',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: widget.textColor)),
              Text('يوقف التطبيقات أثناء وقت الصلاة حتى تؤدّيها',
                  style: TextStyle(
                      fontFamily: 'Tajawal', fontSize: 12, color: widget.subText)),
            ]),
          ),
          if (!_loading)
            _Toggle(
                on: _enabled && all,
                onToggle: () async {
                  final next = !_enabled;
                  setState(() => _enabled = next);
                  await NoorGuard.setEnabled(next);
                }),
        ]),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  height: 1.7,
                  color: widget.subText),
              children: const [
                TextSpan(
                    text:
                        'عند دخول وقت الصلاة، تظهر شاشة فوق أي تطبيق تفتحه تذكّرك بأداء الصلاة. لا تختفي إلا بعد أن تضغط '),
                TextSpan(
                    text: '"أقسم بالله أني صليت"',
                    style: TextStyle(
                        color: Color(0xFFC19A6B), fontWeight: FontWeight.bold)),
                TextSpan(text: '.'),
              ]),
        ),
        _perm(_overlay, 'إذن العرض فوق التطبيقات', 'مطلوب لعرض شاشة التذكير', 'منح',
            () async {
          await NoorGuard.requestOverlayPermission();
          await Future.delayed(const Duration(milliseconds: 1500));
          _refresh();
        }),
        _perm(_acc, 'خدمة إمكانية الوصول', 'لاكتشاف التطبيق المفتوح فوراً', 'تفعيل',
            () async {
          await showAccessibilityDisclosure(context);
        }),
        if (all)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: InkWell(
              onTap: () => NoorGuard.previewOverlay(),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0x0FC19A6B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: widget.borderColor),
                ),
                child: Row(children: [
                  Expanded(
                      child: Text('معاينة شاشة القسم',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: widget.textColor))),
                  const Icon(Icons.chevron_left, color: Color(0xFFC19A6B)),
                ]),
              ),
            ),
          ),
        if (all && _enabled)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Color(0xFF22C55E), shape: BoxShape.circle)),
              const SizedBox(width: 8),
              const Text('الحارس مفعّل — يبدأ العمل عند دخول وقت الصلاة',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      color: Color(0xFF22C55E))),
            ]),
          ),
      ]),
    );
  }
}

class _FontSection extends StatelessWidget {
  final Color sectionBg, borderColor, textColor, subText;
  const _FontSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});
  static const _labels = ['صغير', 'عادي', 'كبير', 'أكبر'];
  static const _values = [0.85, 1.0, 1.15, 1.3];

  @override
  Widget build(BuildContext context) {
    final state = activeSettingsState;
    final idx = _values.indexOf(state.fontScale);
    final sliderIdx = idx == -1 ? 1 : idx;
    return _section(
      bg: sectionBg,
      border: borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.text_fields,
            gradient: const [Color(0xFFC19A6B), Color(0xFF8B5E3C)],
            title: 'حجم الخط',
            subtitle: 'اضبط حجم النصوص في التطبيق',
            textColor: textColor,
            subText: subText),
        const SizedBox(height: 16),
        Row(children: [
          SizedBox(
              width: 32,
              child: Text('أ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: subText))),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFFC19A6B),
                thumbColor: const Color(0xFFC19A6B),
                trackHeight: 4,
              ),
              child: Slider(
                min: 0,
                max: 3,
                divisions: 3,
                value: sliderIdx.toDouble(),
                onChanged: (v) => state.setFontScale(_values[v.round()]),
              ),
            ),
          ),
          SizedBox(
              width: 32,
              child: Text('أ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: subText))),
        ]),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 4; i++)
              InkWell(
                onTap: () => state.setFontScale(_values[i]),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: state.fontScale == _values[i]
                        ? const Color(0xFFC19A6B)
                        : const Color(0x1AC19A6B),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_labels[i],
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          fontWeight: state.fontScale == _values[i]
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: state.fontScale == _values[i]
                              ? NoorColors.bgB
                              : subText)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0x14C19A6B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(children: [
            Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 14 * state.fontScale,
                    height: 1.8,
                    color: textColor)),
            const SizedBox(height: 4),
            Text('معاينة الحجم',
                style: TextStyle(
                    fontFamily: 'Tajawal', fontSize: 12, color: subText)),
          ]),
        ),
      ]),
    );
  }
}

class _OpacitySection extends StatelessWidget {
  final Color sectionBg, borderColor, textColor, subText;
  const _OpacitySection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});
  @override
  Widget build(BuildContext context) {
    final state = activeSettingsState;
    final dark = context.isDark;
    final pct = (state.cardOpacity * 100).round();
    return _section(
      bg: sectionBg,
      border: borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.layers_outlined,
            gradient: const [Color(0xFF7B5EA7), Color(0xFF5B3E8A)],
            title: 'شفافية الخانات',
            subtitle: 'اضبط مستوى شفافية خانات التطبيق',
            textColor: textColor,
            subText: subText),
        const SizedBox(height: 16),
        Row(children: [
          SizedBox(
              width: 40,
              child: Text('شفاف', maxLines: 1, softWrap: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: subText))),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF7B5EA7),
                thumbColor: const Color(0xFF7B5EA7),
                trackHeight: 4,
              ),
              child: Slider(
                min: 0,
                max: 100,
                value: pct.toDouble(),
                onChanged: (v) => state.setCardOpacity(v / 100),
              ),
            ),
          ),
          SizedBox(
              width: 40,
              child: Text('صلب', maxLines: 1, softWrap: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: subText))),
        ]),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0x147B5EA7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (dark
                        ? NoorColors.cardDark
                        : const Color(0xFFFFFFFF))
                    .withValues(alpha: state.cardOpacity),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Column(children: [
                Text('معاينة الخانة',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor)),
                const SizedBox(height: 4),
                Text('هكذا ستبدو خانات التطبيق',
                    style: TextStyle(
                        fontFamily: 'Tajawal', fontSize: 12, color: subText)),
              ]),
            ),
            Text('الشفافية: $pct%',
                style: TextStyle(
                    fontFamily: 'Tajawal', fontSize: 12, color: subText)),
          ]),
        ),
      ]),
    );
  }
}

class _BackgroundSection extends StatelessWidget {
  final Color sectionBg, borderColor, textColor, subText;
  const _BackgroundSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});

  Future<void> _pickCustom(BuildContext context) async {
    final state = activeSettingsState;
    final picker = ImagePicker();
    final file = await picker.pickImage(
        source: ImageSource.gallery, maxWidth: 1600, maxHeight: 2844);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final mime = file.mimeType ?? 'image/jpeg';
    await state.setBgCustom('data:$mime;base64,${base64Encode(bytes)}');
    await state.setBgType('custom');
  }

  @override
  Widget build(BuildContext context) {
    final state = activeSettingsState;
    final dark = context.isDark;
    return _section(
      bg: sectionBg,
      border: borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.image_outlined,
            gradient: const [Color(0xFF4A6FA5), Color(0xFF2D4A7A)],
            title: 'خلفية التطبيق',
            subtitle: 'اختر خلفية تملأ شاشة التطبيق',
            textColor: textColor,
            subText: subText),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => state.setBgType('none'),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: state.bgType == 'none'
                  ? const Color(0x26C19A6B)
                  : const Color(0x0DC19A6B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: state.bgType == 'none'
                      ? const Color(0xFFC19A6B)
                      : borderColor,
                  width: 1.5),
            ),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF1C1408)
                      : const Color(0xFFF7EDD6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: const Icon(Icons.close,
                    size: 20, color: Color(0xFFC19A6B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('بدون خلفية',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: textColor)),
                      Text('الوضع الافتراضي للتطبيق',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              color: subText)),
                    ]),
              ),
              if (state.bgType == 'none') const _CheckDot(),
            ]),
          ),
        ),
        Text('صور إسلامية مقترحة',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: subText)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.62,
          children: kBgPresets.map((bg) {
            final selected = state.bgType == 'preset' && state.bgPreset == bg.$1;
            return InkWell(
              onTap: () {
                state.setBgPreset(bg.$1);
                state.setBgType('preset');
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: selected
                          ? const Color(0xFFC19A6B)
                          : Colors.transparent,
                      width: 2.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9.5),
                  child: Stack(fit: StackFit.expand, children: [
                    Image.asset('assets/images/bg/${bg.$1}.webp',
                        fit: BoxFit.cover),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.center,
                          colors: [Color(0x99000000), Colors.transparent],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 4,
                      right: 0,
                      left: 0,
                      child: Text(bg.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 10,
                              height: 1.2,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ),
                    if (selected)
                      const Positioned(
                          top: 6, left: 6, child: _CheckDot()),
                  ]),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text('أو اختر من معرض صورك',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: subText)),
        const SizedBox(height: 8),
        if (state.bgCustom.isNotEmpty && state.bgType == 'custom')
          SizedBox(
            height: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(fit: StackFit.expand, children: [
                Image.memory(
                    base64Decode(state.bgCustom.split(',').last),
                    fit: BoxFit.cover),
                Container(
                  color: const Color(0x4D000000),
                  alignment: Alignment.center,
                  child: TextButton(
                    onPressed: () => _pickCustom(context),
                    style: TextButton.styleFrom(
                        backgroundColor: const Color(0xCCC19A6B),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6)),
                    child: const Text('تغيير الصورة',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: InkWell(
                    onTap: () {
                      state.setBgType('none');
                      state.setBgCustom('');
                    },
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xA6000000),
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: const Icon(Icons.close,
                          size: 14, color: Colors.white),
                    ),
                  ),
                ),
                const Positioned(top: 8, right: 8, child: _CheckDot()),
              ]),
            ),
          )
        else
          InkWell(
            onTap: () => _pickCustom(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x0DC19A6B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: borderColor,
                    width: 1.5,
                    style: BorderStyle.solid),
              ),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0x1AC19A6B),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.upload_outlined,
                      size: 20, color: Color(0xFFC19A6B)),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('اختر صورة من معرضك',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: textColor)),
                  Text('JPG, PNG, WEBP مدعومة',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: subText)),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _CheckDot extends StatelessWidget {
  const _CheckDot();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
          shape: BoxShape.circle, color: Color(0xFFC19A6B)),
      child: const Icon(Icons.check, size: 12, color: Colors.white),
    );
  }
}

/// النسخة الاحتياطية — export/import of all SharedPreferences as JSON.
class _BackupSection extends StatefulWidget {
  final Color sectionBg, borderColor, textColor, subText;
  const _BackupSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});
  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<_BackupSection> {
  bool _saving = false, _saveDone = false, _importing = false;
  bool? _importOk;
  String? _importMsg;

  Map<String, dynamic> _dump(SharedPreferences p) {
    final out = <String, dynamic>{};
    for (final k in p.getKeys()) {
      out[k] = p.get(k);
    }
    return out;
  }

  Future<void> _export() async {
    setState(() {
      _saving = true;
      _saveDone = false;
    });
    try {
      final p = await SharedPreferences.getInstance();
      final json = const JsonEncoder.withIndent('  ').convert(_dump(p));
      final fileName =
          'noor-backup-${DateTime.now().toIso8601String().split('T').first}.json';
      final bytes = utf8.encode(json);
      await Share.shareXFiles(
        [XFile.fromData(bytes, name: fileName, mimeType: 'application/json')],
        subject: 'نسخة احتياطية - نور',
      );
      setState(() => _saveDone = true);
      await Future.delayed(const Duration(seconds: 4));
      if (mounted) setState(() => _saveDone = false);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _import() async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.custom, allowedExtensions: ['json'], withData: true);
    if (result == null || result.files.isEmpty) return;
    setState(() {
      _importing = true;
      _importOk = null;
      _importMsg = null;
    });
    try {
      final bytes = result.files.first.bytes;
      if (bytes == null) throw StateError('no data');
      final map = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final p = await SharedPreferences.getInstance();
      for (final e in map.entries) {
        final v = e.value;
        if (v is bool) {
          await p.setBool(e.key, v);
        } else if (v is int) {
          await p.setInt(e.key, v);
        } else if (v is double) {
          await p.setDouble(e.key, v);
        } else if (v is String) {
          await p.setString(e.key, v);
        } else if (v is List) {
          await p.setStringList(e.key, v.map((x) => '$x').toList());
        }
      }
      setState(() {
        _importOk = true;
        _importMsg = 'تم استعادة البيانات';
      });
      // Reload appearance/profile into live state.
      await activeSettingsState.load();
    } catch (_) {
      setState(() {
        _importOk = false;
        _importMsg = 'ملف غير صالح';
      });
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _section(
      bg: widget.sectionBg,
      border: widget.borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.sd_storage_outlined,
            gradient: const [Color(0xFFC19A6B), Color(0xFF8B5E3C)],
            title: 'النسخة الاحتياطية',
            subtitle: 'صدّر أو استعِد بياناتك على جهازك',
            textColor: widget.textColor,
            subText: widget.subText),
        const SizedBox(height: 16),
        _backupButton(
          done: _saveDone,
          okColor: true,
          icon: _saveDone ? Icons.check_circle : Icons.download_outlined,
          title: _saving
              ? 'جاري التصدير...'
              : _saveDone
                  ? 'تم التصدير'
                  : 'تصدير ومشاركة النسخة',
          subtitle: 'ملف noor-backup.json بكل بياناتك',
          loading: _saving,
          onTap: _saving ? null : _export,
        ),
        const SizedBox(height: 8),
        _backupButton(
          done: _importOk == true,
          failed: _importOk == false,
          okColor: _importOk != false,
          icon: _importOk == true
              ? Icons.check_circle
              : Icons.folder_open_outlined,
          title: _importing
              ? 'جاري الاستعادة...'
              : (_importMsg ?? 'استعادة من ملف'),
          subtitle: 'اختر ملف نسخة احتياطية سابق',
          loading: _importing,
          onTap: _importing ? null : _import,
        ),
      ]),
    );
  }

  Widget _backupButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool loading,
    required VoidCallback? onTap,
    bool done = false,
    bool failed = false,
    bool okColor = true,
  }) {
    final accent = failed
        ? const Color(0xFFEF4444)
        : done
            ? const Color(0xFF22C55E)
            : const Color(0xFFC19A6B);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: failed
              ? const Color(0x14EF4444)
              : done
                  ? const Color(0x1A22C55E)
                  : const Color(0x14C19A6B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: failed
                  ? const Color(0x40EF4444)
                  : done
                      ? const Color(0x5922C55E)
                      : const Color(0x40C19A6B),
              width: 1.5),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: loading
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Color(0xFFC19A6B)))
                : Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: done || failed ? accent : widget.textColor)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
                      color: widget.subText)),
            ]),
          ),
        ]),
      ),
    );
  }
}
