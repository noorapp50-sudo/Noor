import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../backup_io.dart';
import 'notif_settings.dart';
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
            ?  NoorColors.card.withValues(alpha: 0.88)
            :  NoorColors.accentSoft.withValues(alpha: 0.92))
        : (dark ?  Color(0x0AFFFFFF) :  NoorColors.accent.withValues(alpha: 0.06));
    final borderColor =
        dark ?  NoorColors.accent.withValues(alpha: 0.2) :  NoorColors.accent.withValues(alpha: 0.3);
    final textColor = dark ?  NoorColors.mutedFg : NoorColors.fg;
    final subText =
        dark ?  NoorColors.accentSoft.withValues(alpha: 0.55) :  NoorColors.mutedFg;

    return Scaffold(
      backgroundColor:
          hasBg ? Colors.transparent : (dark ? NoorColors.bgB :  NoorColors.bg),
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
                _group('التنبيهات والصلاة', 'الأذان والإشعارات', Icons.notifications_active_rounded),
                _NotificationsSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
                _group('المظهر', 'الثيم والخط والشفافية والخلفية', Icons.palette_rounded),
                _ThemeSection(
                    sectionBg: sectionBg,
                    borderColor: borderColor,
                    textColor: textColor,
                    subText: subText),
                const SizedBox(height: 20),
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
                    color:  NoorColors.accent.withValues(alpha: 0.06),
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
            gradient:  LinearGradient(colors: [NoorColors.accentSoft, NoorColors.accent]),
            boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.33), blurRadius: 10)],
          ),
          child: Icon(icon, size: 18, color: NoorColors.onAccent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:  TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: NoorTheme.current.dark
                        ? NoorColors.accentSoft
                        : NoorColors.accentDeep,
                    shadows: NoorTheme.current.dark
                        ? [const Shadow(color: Color(0xCC000000), blurRadius: 8)]
                        : null)),
            Text(sub,
                style:  TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: NoorColors.fg,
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
   _SectionHeader(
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
          border: Border.all(color:  NoorColors.accentSoft, width: 1.4),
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
                color:  NoorColors.fg)),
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
  final dark = bg.alpha < 0xF0 && bg !=  NoorColors.accent.withValues(alpha: 0.06) ? true : bg.computeLuminance() < 0.5;
  return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: dark
          ?  LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [NoorColors.panel, NoorColors.bgA])
          : null,
      color: dark ? null : bg,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.25)),
      boxShadow:  [
        BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8)),
        BoxShadow(color: NoorColors.accentSoft.withValues(alpha: 0.06), blurRadius: 0, spreadRadius: 0),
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
              ?  LinearGradient(
                  colors: [NoorColors.accentDeep, NoorColors.border])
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
            decoration:  BoxDecoration(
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
   _NotificationsSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});
  @override
  State<_NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<_NotificationsSection> {
  static const _prayers = <(String, String)>[
    ('fajr', 'الفجر'), ('dhuhr', 'الظهر'), ('asr', 'العصر'),
    ('maghrib', 'المغرب'), ('isha', 'العشاء'),
  ];
  final Map<String, bool> _prayerOn = {};
  bool _dailyOn = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        for (final (id, _) in _prayers) {
          _prayerOn[id] = (p.getString('notif_$id') ?? 'on') == 'on';
        }
        for (final k in ['pre20', 'pre10', 'at']) {
          _prayerOn[k] = (p.getString('notif_$k') ?? 'on') == 'on';
        }
        _prayerOn['sound'] = (p.getString('adhan_sound') ?? 'on') == 'on';
        _dailyOn = (p.getString('notif_daily') ?? 'on') == 'on';
      });
    });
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
              gradient:  [NoorColors.accentDeep, NoorColors.border],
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

    final rows = <(String, bool Function(), String)>[
      ('تذكير قبل الصلاة بـ ٢٠ دقيقة', () => _prayerOn['pre20'] ?? true, 'notif_pre20'),
      ('تذكير قبل الصلاة بـ ١٠ دقائق', () => _prayerOn['pre10'] ?? true, 'notif_pre10'),
      ('إشعار وقت الصلاة', () => _prayerOn['at'] ?? true, 'notif_at'),
      ('الأذان الصوتي', () => _prayerOn['sound'] ?? true, 'adhan_sound'),
      ('الإشعار اليومي', () => _dailyOn, 'notif_daily'),
    ];
    final onCount = rows.where((r) => r.$2()).length;
    return _section(
      bg: widget.sectionBg,
      border: widget.borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.notifications_outlined,
            gradient:  [NoorColors.accentDeep, NoorColors.border],
            title: 'الاشعارات',
            subtitle: 'مجدولة لمدة ${arNum(35)} يوم • تعمل بدون إنترنت',
            textColor: widget.textColor,
            subText: widget.subText),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:  NoorColors.accent.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.borderColor),
          ),
          child: Row(children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onCount == rows.length ? const Color(0x1A22C55E) : const Color(0x1AEFB100),
              ),
              child: Icon(
                onCount == rows.length ? Icons.check_circle_rounded : Icons.notifications_paused_rounded,
                color: onCount == rows.length ?  Color(0xFF22C55E) :  NoorColors.mutedFg,
                size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                onCount == rows.length
                    ? 'كل الاشعارات شغالة — الصلاة، الأذان الصوتي واليومي'
                    : '$onCount من ${rows.length} أنواع اشعارات شغالة',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: widget.textColor)),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            await Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => NotifSettingsPage(state: activeSettingsState)));
            _reload();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient:  LinearGradient(
                  colors: [NoorColors.accentDeep, NoorColors.border]),
              borderRadius: BorderRadius.circular(12),
            ),
            child:  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.tune_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('التحكم الكامل في الاشعارات والأذونات',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _FontSection extends StatelessWidget {
  final Color sectionBg, borderColor, textColor, subText;
   _FontSection(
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
            gradient:  [NoorColors.accent, NoorColors.accentDeep],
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
                activeTrackColor:  NoorColors.accent,
                thumbColor:  NoorColors.accent,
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
                        ?  NoorColors.accent
                        :  NoorColors.accent.withValues(alpha: 0.1),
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
            color:  NoorColors.accent.withValues(alpha: 0.08),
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
   _OpacitySection(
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
            gradient:  [NoorColors.accentDeep, NoorColors.border],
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
                activeTrackColor: NoorColors.accentDeep,
                thumbColor: NoorColors.accentDeep,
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
            color: NoorColors.accent.withValues(alpha: 0.08),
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
   _BackgroundSection(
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
            gradient:  [NoorColors.border, NoorColors.border],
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
                  ?  NoorColors.accent.withValues(alpha: 0.15)
                  :  NoorColors.accent.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: state.bgType == 'none'
                      ?  NoorColors.accent
                      : borderColor,
                  width: 1.5),
            ),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: dark
                      ?  NoorColors.bgA
                      :  NoorColors.panel,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child:  Icon(Icons.close,
                    size: 20, color: NoorColors.accent),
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
                          ?  NoorColors.accent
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
                          style:  TextStyle(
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
                        backgroundColor:  NoorColors.accent.withValues(alpha: 0.8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6)),
                    child:  Text('تغيير الصورة',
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
                      child:  Icon(Icons.close,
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
                color:  NoorColors.accent.withValues(alpha: 0.05),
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
                    color:  NoorColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:  Icon(Icons.upload_outlined,
                      size: 20, color: NoorColors.accent),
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
      decoration:  BoxDecoration(
          shape: BoxShape.circle, color: NoorColors.accent),
      child:  Icon(Icons.check, size: 12, color: Colors.white),
    );
  }
}

/// النسخة الاحتياطية — export/import of all SharedPreferences as JSON.
class _BackupSection extends StatefulWidget {
  final Color sectionBg, borderColor, textColor, subText;
   _BackupSection(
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
      final json =  JsonEncoder.withIndent('  ').convert(_dump(p));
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
      await restoreNoorBackup(utf8.decode(bytes));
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
            gradient:  [NoorColors.accent, NoorColors.accentDeep],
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
        ?  Color(0xFFEF4444)
        : done
            ?  Color(0xFF22C55E)
            :  NoorColors.accent;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: failed
              ?  Color(0x14EF4444)
              : done
                  ?  Color(0x1A22C55E)
                  :  NoorColors.accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: failed
                  ?  Color(0x40EF4444)
                  : done
                      ?  Color(0x5922C55E)
                      :  NoorColors.accent.withValues(alpha: 0.25),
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
                ?  Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: NoorColors.accent))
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

/// Three palettes: the light one, the dark one, and the deep Islamic green.
class _ThemeSection extends StatelessWidget {
  final Color sectionBg, borderColor, textColor, subText;
  _ThemeSection(
      {required this.sectionBg,
      required this.borderColor,
      required this.textColor,
      required this.subText});

  static const _entries = [
    ('beige', 'فاتح', Icons.light_mode_rounded),
    ('brown', 'غامق', Icons.dark_mode_rounded),
    ('green', 'أخضر إسلامي', Icons.mosque_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final state = activeSettingsState;
    return _section(
      bg: sectionBg,
      border: borderColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionHeader(
            icon: Icons.palette_rounded,
            gradient: [NoorColors.accent, NoorColors.accentDeep],
            title: 'ثيم التطبيق',
            subtitle: 'فاتح، غامق، أو أخضر إسلامي',
            textColor: textColor,
            subText: subText),
        const SizedBox(height: 14),
        Row(children: [
          for (final e in _entries) ...[
            Expanded(
              child: InkWell(
                onTap: () => state.setTheme(e.$1),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: state.themeId == e.$1
                        ? NoorColors.accent.withValues(alpha: 0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: state.themeId == e.$1
                            ? NoorColors.accent
                            : borderColor,
                        width: state.themeId == e.$1 ? 1.6 : 1),
                  ),
                  child: Column(children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: NoorTheme.byId(e.$1).bg,
                        border: Border.all(
                            color: NoorTheme.byId(e.$1).accent, width: 1.4),
                      ),
                      child: Icon(e.$3,
                          size: 17, color: NoorTheme.byId(e.$1).accent),
                    ),
                    const SizedBox(height: 6),
                    Text(e.$2,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11.5,
                            fontWeight: state.themeId == e.$1
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: state.themeId == e.$1
                                ? NoorColors.accent
                                : subText)),
                  ]),
                ),
              ),
            ),
            if (e != _entries.last) const SizedBox(width: 8),
          ],
        ]),
      ]),
    );
  }
}
