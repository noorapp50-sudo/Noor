import '../shell.dart';
import 'home_tracker.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:ui' as ui;
import '../prayer_clock.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../character_coach.dart';
import '../theme.dart';
import '../icons.dart';
import '../state.dart';
import '../daily_ayahs_data.dart';
import '../app_scope.dart';
import '../quran_meta.dart';
import '../ui_kit.dart';
import 'quran.dart' show SurahReader;
import 'hijri_calendar.dart' show HijriCalendarPage, nextHijriOccasion;
import 'dart:convert' show jsonDecode;

/// Home screen — 1:1 port of Home.tsx.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  /// Golden tests set this so the one-second ticker does not outlive the test.
  @visibleForTesting
  static bool testMode = false;

  /// Golden tests set this so the countdown advances with the harness's own
  /// clock, one second per second of video, instead of the wall clock.
  @visibleForTesting
  static DateTime Function()? clockOverride;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _kHijriAdjust = 'noor_hijri_adjust';

  int _dateOffset = 0;
  int _hijriAdjust = 0;
  Timer? _ticker;
  String _countdown = '00:00:00';

  static const _prayers = [
    ('fajr', 'الفجر'),
    ('sunrise', 'الشروق'),
    ('dhuhr', 'الظهر'),
    ('asr', 'العصر'),
    ('maghrib', 'المغرب'),
    ('isha', 'العشاء'),
  ];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getInt(_kHijriAdjust) ?? 0;
      if (mounted && v != 0) setState(() => _hijriAdjust = v);
    });
    if (!HomePage.testMode) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
    // The first tick reads AppScope, which cannot be looked up while initState
    // is still running, so it waits for the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  (String, DateTime)? _nextPrayer(Map<String, DateTime> times) {
    final now = DateTime.now();
    for (final p in _prayers) {
      final t = times[p.$1]!;
      if (t.isAfter(now)) return (p.$2, t);
    }
    return (_prayers.first.$2, times['fajr']!);
  }

  void _tick() {
    if (!mounted) return;
    final profile = AppScope.of(context).profile;
    if (profile == null || _dateOffset != 0) return;
    // The countdown runs to the same instant the alarm fires at, so it reaches
    // zero exactly when the notification and the adhan land. See PrayerClock.
    final now = HomePage.clockOverride?.call() ?? DateTime.now();
    final times =
        PrayerClock.effective(profile.governorate.lat, profile.governorate.lng, now);
    final next = _nextPrayer(times);
    if (next == null) return;
    var target = next.$2;
    if (!target.isAfter(now)) {
      // After Isha: tomorrow's Fajr, not today's plus 24h (times drift daily).
      target = PrayerClock.effective(profile.governorate.lat,
          profile.governorate.lng, PrayerClock.dayInZone(1, now: now))['fajr']!;
    }
    final diff = target.difference(now);
    final hh = diff.inHours.toString().padLeft(2, '0');
    final mm = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final ss = (diff.inSeconds % 60).toString().padLeft(2, '0');
    final s = '$hh:$mm:$ss';
    if (s != _countdown && mounted) setState(() => _countdown = s);
  }

  void _changeHijriAdjust(int delta) async {
    final next = _hijriAdjust + delta;
    setState(() => _hijriAdjust = next);
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kHijriAdjust, next);
  }

  static const _arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  static String arNum(Object v) => '$v'.split('').map((c) {
        final i = int.tryParse(c);
        return i == null ? c : _arDigits[i];
      }).join();

  String _fmt12(DateTime t) {
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final period = t.hour < 12 ? 'ص' : 'م';
    return '$h12:${t.minute.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.profile;
    if (profile == null) return const SizedBox.shrink();

    final displayDate = DateTime.now().add(Duration(days: _dateOffset));
    // Printed times on the app's clock, so they read the same wherever the
    // phone is. See PrayerClock.
    final times = PrayerClock.display(profile.governorate.lat,
        profile.governorate.lng, PrayerClock.dayInZone(_dateOffset));
    final next = _dateOffset == 0 ? _nextPrayer(times) : null;

    // Hijri label (with manual adjust)
    HijriCalendar.language = 'ar';
    final h = HijriCalendar.fromDate(
        displayDate.add(Duration(days: _hijriAdjust)));
    // Separate runs, not one string: a leading digit in an RTL line gets
    // pushed to the far left, so "1 رجب 1448 هـ" rendered with the day last.
    final hijriLabel = _hijriRuns(h);
    final gregorianLabel = arNum(
        DateFormat('EEEE، d MMMM y', 'ar').format(displayDate));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
      children: [
        const SizedBox.shrink(),
        _headerBanner(hijriLabel, gregorianLabel, next, times),
        const SizedBox(height: 20),
        _prayerGrid(times, next?.$1, profile),
        const SizedBox(height: 20),
        const DailyAyahCard(),
        const SizedBox(height: 20),
        const DailyHadithCard(),
        const DayContextCard(),
        const ContinueReadingCard(),
        const NextOccasionCard(),
        const HomeTracker(),
        const SizedBox(height: 8),
        _dhikrFooter(),
      ],
    );
  }

  String _heroImage(Map<String, DateTime> times) {
    final now = DateTime.now();
    if (now.isBefore(times['fajr']!)) return 'night';
    if (now.isBefore(times['sunrise']!)) return 'fajr';
    if (now.isBefore(times['asr']!)) return 'noon';
    if (now.isBefore(times['isha']!)) return 'maghrib';
    return 'night';
  }

  double _progress(Map<String, DateTime> times, DateTime nextT) {
    final now = DateTime.now();
    DateTime? prev;
    for (final p in _prayers) {
      final t = times[p.$1]!;
      if (!t.isAfter(now)) prev = t;
    }
    prev ??= nextT.subtract(const Duration(hours: 6));
    final total = nextT.difference(prev).inSeconds;
    if (total <= 0) return 0;
    return (now.difference(prev).inSeconds / total).clamp(0.0, 1.0);
  }

  Widget _hijriRuns(HijriCalendar h) {
    // Three runs, not one string: as a single string the day was stranded at
    // the far left of the line. This combination - an explicit LTR direction
    // with the day first - is the one that renders "1 رجب 1448 هـ" in order;
    // checked on the rendered pixels, twice.
    const style = TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.bold,
        fontSize: 15,
        color: Colors.white,
        shadows: [Shadow(blurRadius: 8, color: Colors.black54)]);
    // RTL, day first: in an RTL Row the first child is the RIGHTMOST, so this
    // reads ٣ رجب ١٤٤٨ هـ right to left. The earlier LTR version put the day
    // at the left end, where an Arabic reader meets the year first.
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(arNum(h.hDay), style: style),
        const SizedBox(width: 5),
        Text(h.longMonthName, style: style),
        const SizedBox(width: 5),
        Text(arNum(h.hYear), style: style),
        const SizedBox(width: 4),
        Text('هـ', style: style),
      ]),
    );
  }

  Widget _headerBanner(Widget hijriLabel, String gregorianLabel,
      (String, DateTime)? next, Map<String, DateTime> times) {
    final img = _heroImage(times);
    final dark = context.isDark;
    return Container(
      height: 400,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 30,
              offset: const Offset(0, 14)),
        ],
      ),
      // The outline is painted over the photograph, on the very same rounded
      // rectangle that clips it, so the picture and the card edge are one
      // shape: no inset, no gap and no hairline seam along the border.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 900),
          child: SizedBox.expand(
            key: ValueKey(img),
            child: Image.asset('assets/images/v2/home_$img.webp',
                fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
        ),
         DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              // The bottom stops stay translucent enough that the photograph
              // itself reaches the card's bottom edge instead of flattening
              // into a black strip above it.
              // Light themes end in the page's own cream, fully opaque, so the
              // photograph cannot ghost through as a milky band under the
              // progress line. Dark themes keep the deep card tint they had.
              // Both branches end on a solid dark strip, the way the dark
              // themes always have: the photograph keeps its edge and the
              // progress line sits on something deliberate instead of on a
              // milky fade with the picture ghosting through it.
              colors: dark
                  ? [const Color(0xB3000000), const Color(0x33000000), const Color(0x55000000), const Color(0x99000000), NoorColors.card.withValues(alpha: 0.77)]
                  : [const Color(0xB3000000), const Color(0x33000000), const Color(0x55000000), const Color(0x99000000), const Color(0xF2100C07)],
              stops: const [0.0, 0.34, 0.5, 0.7, 1.0],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _roundArrow(Icons.chevron_left, () => setState(() => _dateOffset--)),
              // Flexible + min-size column: the date pill has to stay between
              // the two arrows. Unbounded, it sized past the card edge and the
              // date ran off the right of the hero.
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0x8C140E06),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color:
                            NoorColors.accentSoft.withValues(alpha: 0.3)),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    hijriLabel,
                    const SizedBox(height: 2),
                    Text(gregorianLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            color: const Color(0xCCFFFFFF),
                            shadows: const [
                              Shadow(blurRadius: 8, color: Colors.black54)
                            ])),
                  ]),
                ),
              ),
              _roundArrow(Icons.chevron_right, () => setState(() => _dateOffset++)),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(color: const Color(0x73140E06), borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                _adjBtn('−', () => _changeHijriAdjust(-1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                      _hijriAdjust == 0 ? 'تعديل الهجري' : 'تعديل الهجري ${_hijriAdjust > 0 ? '+' : '−'}${arNum(_hijriAdjust.abs())}',
                      style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: Color(0xCCFFFFFF))),
                ),
                _adjBtn('+', () => _changeHijriAdjust(1)),
              ])),
            ),
            if (_dateOffset != 0)
              GestureDetector(
                onTap: () => setState(() => _dateOffset = 0),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('العودة لليوم',
                      style:  TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          color: kGold,
                          decoration: TextDecoration.underline)),
                ),
              ),
            const Spacer(),
            if (_dateOffset == 0 && next != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0x99140E06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4)),
                ),
                child:  Text('الصلاة القادمة',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.bold, color: NoorColors.accentSoft)),
              ),
              const SizedBox(height: 10),
              ShaderMask(
                // The prayer name sits on the photograph, so it keeps a bright
                // cream-to-gold ramp on every theme; starting at the body ink
                // made it look washed out over the dome on light.
                shaderCallback: (r) =>  LinearGradient(
                        colors: dark
                            ? [NoorColors.fg, NoorColors.accentSoft, NoorColors.accent]
                            : [const Color(0xFFFFF3D6), NoorColors.accentSoft, NoorColors.accent])
                    .createShader(r),
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text(next.$1,
                    style:  TextStyle(
                        fontFamily: 'NoorTitle',
                        fontWeight: FontWeight.bold,
                        fontSize: 54,
                        height: 1.45,
                        color: Colors.white,
                        // A soft dark edge keeps the gold letters separate from
                        // the bright dome on the light theme.
                        shadows: dark
                            ? null
                            : [Shadow(blurRadius: 10, color: Colors.black.withValues(alpha: 0.45))]))),
              ),
              Directionality(
                textDirection: ui.TextDirection.ltr,
                child: Text(_countdown,
                    // the display font substitutes Arabic-Indic digits under an
                    // ar locale; the countdown reads as a clock, so pin it to
                    // Latin digits the way the original and the prayer times do
                    locale: const Locale('en'),
                    style:  TextStyle(
                        locale: const Locale('en'),
                        fontFamily: 'NoorDisplay',
                        fontSize: 44,
                        height: 1.1,
                        letterSpacing: 2,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: Colors.white,
                        shadows: [
                          dark
                              ? Shadow(blurRadius: 14, color: NoorColors.accentSoft.withValues(alpha: 0.53))
                              : Shadow(blurRadius: 12, color: Colors.black.withValues(alpha: 0.35))
                        ])),
              ),
              const SizedBox(height: 8),
              Text('الساعة ${_fmt12(next.$2)}',
                  style:  TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      color: const Color(0xCCFFFFFF))),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  value: _progress(times, next.$2),
                  backgroundColor: const Color(0x33FFFFFF),
                  valueColor: AlwaysStoppedAnimation(NoorColors.accentSoft),
                ),
              ),
            ] else
              Text(
                _dateOffset > 0
                    ? 'مواقيت بعد ${arNum(_dateOffset)} ${_dateOffset == 1 ? 'يوم' : 'أيام'}'
                    : 'مواقيت قبل ${arNum(_dateOffset.abs())} ${_dateOffset.abs() == 1 ? 'يوم' : 'أيام'}',
                style:  TextStyle(
                    fontFamily: 'NoorTitle', fontSize: 30, color: Colors.white),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _adjBtn(String t, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x33FFFFFF), border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.33))),
          child: Text(t, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 15, height: 1.1, color: NoorColors.accentSoft)),
        ),
      );

  Widget _glow(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          backgroundBlendMode: BlendMode.screen,
        ),
      );

  Widget _roundArrow(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: Colors.white),
      ),
    );
  }


  Widget _countdownCard((String, DateTime) next) {
    final segs = _countdown.split(':');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
           Text('الصلاة القادمة',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  letterSpacing: 3,
                  color: Color(0x99FFFFFF))),
          const SizedBox(height: 4),
          Text(next.$1,
              style:  TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [Shadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 1))])),
          const SizedBox(height: 8),
          Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < segs.length; i++) ...[
                  Container(
                    constraints: const BoxConstraints(minWidth: 52),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(segs[i],
                        textAlign: TextAlign.center,
                        style:  TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                            color: Colors.white)),
                  ),
                  if (i < segs.length - 1)
                     Padding(
                      padding: EdgeInsets.only(bottom: 4, left: 4, right: 4),
                      child: Text(':',
                          style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0x99FFFFFF))),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(_fmt12(next.$2),
              style:  TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: Color(0x99FFFFFF))),
        ],
      ),
    );
  }

  Widget _prayerGrid(
      Map<String, DateTime> times, String? nextName, UserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.noorBorder),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  NoorIcon(NoorIcons.mosque, size: 22, color: NoorColors.primary),
                  const SizedBox(width: 8),
                  const Text('مواقيت الصلاة',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              GestureDetector(
                onTap: () => _showGovPicker(context, profile),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: NoorColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_on,
                          size: 12, color: NoorColors.primary),
                      const SizedBox(width: 4),
                      Text(profile.governorate.name,
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              color: NoorColors.primary)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < _prayers.length; i++)
            _prayerRow(_prayers[i].$2, times[_prayers[i].$1]!,
                _dateOffset == 0 && nextName == _prayers[i].$2,
                _dateOffset == 0 && times[_prayers[i].$1]!.isBefore(DateTime.now()) && nextName != _prayers[i].$2,
                i == _prayers.length - 1),
        ],
      ),
    );
  }

  Widget _prayerRow(String name, DateTime t, bool isNext, bool passed, bool last) {
    final gold = kGold;
    final fg = context.noorFg;
    return Container(
      margin: EdgeInsets.only(bottom: last ? 0 : 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: isNext
            ? LinearGradient(colors: [
                NoorColors.primary.withValues(alpha: 0.28),
                NoorColors.primary.withValues(alpha: 0.08)
              ])
            : null,
        color: isNext ? null : fg.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isNext ? gold.withValues(alpha: 0.7) : fg.withValues(alpha: 0.06)),
      ),
      child: Row(children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: passed ? NoorColors.primary.withValues(alpha: 0.2) : Colors.transparent,
            border: Border.all(
                color: isNext ? gold : NoorColors.primary.withValues(alpha: passed ? 0.0 : 0.35),
                width: isNext ? 2 : 1.2),
          ),
          child: passed
              ? Icon(Icons.check, size: 15, color: NoorColors.primary)
              : isNext
                  ? Center(child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: gold)))
                  : null,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(name,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 17,
                  fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
                  color: isNext ? gold : fg.withValues(alpha: passed ? 0.45 : 0.85))),
        ),
        if (isNext)
          Container(
            margin: const EdgeInsetsDirectional.only(end: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
            child: Text('القادمة', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, fontWeight: FontWeight.w700, color: gold)),
          ),
        SizedBox(
          width: 84,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(_fmt12(t),
                style: TextStyle(
                    fontFamily: 'NoorDisplay',
                    fontSize: 19,
                    color: isNext ? gold : fg.withValues(alpha: passed ? 0.45 : 0.9))),
          ),
        ),
      ]),
    );
  }

  Widget _prayerTile(String name, String time, bool isNext) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isNext
            ? NoorColors.primary.withValues(alpha: 0.15)
            : Theme.of(context).colorScheme.secondary.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNext
              ? NoorColors.primary.withValues(alpha: 0.5)
              : context.noorBorder.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 14,
                  fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
                  color: isNext
                      ? NoorColors.primary
                      : context.noorFg.withValues(alpha: 0.7))),
          Text(time,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isNext
                      ? NoorColors.primary
                      : context.noorFg.withValues(alpha: 0.9))),
        ],
      ),
    );
  }

  Widget _dhikrFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        children: [
          Container(
            height: 1,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                context.noorFg.withValues(alpha: 0.2),
                Colors.transparent,
              ]),
            ),
          ),
          Text(
            'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ ۝ البقرة: ٢٠١',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 14,
                height: 2,
                color: context.noorMutedFg),
          ),
        ],
      ),
    );
  }

  void _showGovPicker(BuildContext context, UserProfile profile) {
    final state = AppScope.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: context.isDark ? NoorColors.bgDark : NoorColors.bgLight,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.2)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('اختر محافظتك',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: NoorColors.primary)),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: NoorColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close,
                              size: 16, color: NoorColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(ctx).size.height * 0.55),
                  child: GridView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.05),
                    itemCount: kGovernorates.length,
                    itemBuilder: (_, i) {
                      final gov = kGovernorates[i];
                      final active = profile.governorate.id == gov.id;
                      return GestureDetector(
                        onTap: () {
                          state.saveProfile(UserProfile(
                              name: profile.name,
                              gender: profile.gender,
                              governorate: gov));
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: NoorColors.primary
                                .withValues(alpha: active ? 0.18 : 0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: NoorColors.primary
                                  .withValues(alpha: active ? 0.6 : 0.15),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: NoorColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.asset(gov.flag,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink()),
                              ),
                              const SizedBox(height: 4),
                              Text(gov.name,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: active
                                          ?  NoorColors.accentDeep
                                          : context.noorFg)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// آية اليوم — port of the DailyAyah card in Home.tsx.
class DailyAyahCard extends StatelessWidget {
  const DailyAyahCard({super.key});

  DailyAyah _today() {
    final now = DateTime.now();
    final start = DateTime(now.year, 1, 0);
    final dayOfYear = now.difference(start).inDays;
    return kDailyAyahs[dayOfYear % kDailyAyahs.length];
  }

  @override
  Widget build(BuildContext context) {
    final ayah = _today();
    final isDark = context.isDark;
    final titleColor = isDark ? NoorColors.primary :  NoorColors.border;
    final badgeColor = isDark ?  NoorColors.accentSoft :  NoorColors.accentDeep;
    final ayahColor = isDark
        ?  NoorColors.accentSoft.withValues(alpha: 0.93)
        :  NoorColors.card.withValues(alpha: 0.9);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: isDark
              ?  [NoorColors.card.withValues(alpha: 0.95), NoorColors.card.withValues(alpha: 0.9)]
              :  [NoorColors.accentSoft.withValues(alpha: 0.98), NoorColors.accentSoft.withValues(alpha: 0.95)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: NoorColors.primary.withValues(alpha: isDark ? 0.3 : 0.25)),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : NoorColors.primary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: NoorColors.primary.withValues(alpha: isDark ? 0.12 : 0.1),
              border: Border(
                bottom: BorderSide(
                    color: NoorColors.primary
                        .withValues(alpha: isDark ? 0.2 : 0.15)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text('📖', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text('آية اليوم',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: titleColor)),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color:
                        NoorColors.primary.withValues(alpha: isDark ? 0.18 : 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('${ayah.surah} : ${ayah.ayah}',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: badgeColor)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text(
              ayah.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontSize: 20,
                height: 2.4 / 1.25,
                color: ayahColor,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Row(
              children: [
                _actionBtn(context, 'نسخ', isDark, titleColor),
                const SizedBox(width: 8),
                _actionBtn(context, 'مشاركة', isDark, badgeColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(
      BuildContext context, String label, bool isDark, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: NoorColors.primary.withValues(alpha: isDark ? 0.18 : 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: NoorColors.primary.withValues(alpha: 0.4)),
        ),
        child: Center(
          child: Text(label,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color)),
        ),
      ),
    );
  }
}


/// تابع قراءتك: jumps back to the saved bookmark (quran_bookmark).
class ContinueReadingCard extends StatefulWidget {
  const ContinueReadingCard({super.key});
  @override
  State<ContinueReadingCard> createState() => _ContinueReadingCardState();
}

class _ContinueReadingCardState extends State<ContinueReadingCard> {
  int? _s, _a;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var raw = (await SharedPreferences.getInstance()).getString('quran_bookmark');
    final demo = kIsWeb ? Uri.base.queryParameters['bm'] : null; // screenshot helper: ?bm=2:255
    if (demo != null) { final p = demo.split(':'); raw = '{"surah":${p[0]},"ayah":${p[1]}}'; }
    if (raw == null || !mounted) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final s = m['surah'] as int, a = m['ayah'] as int;
      if (s >= 1 && s <= 114) setState(() { _s = s; _a = a; });
    } catch (_) {}
  }

  String _ar(int n) => n.toString().split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join();

  @override
  Widget build(BuildContext context) {
    if (_s == null) return const SizedBox.shrink();
    final meta = kSurahs[_s! - 1];
    final state = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(
            builder: (ctx) => AppScope(
              state: state,
              child: Scaffold(
                backgroundColor: noorPhotoBg( NoorColors.bgA),
                body: SafeArea(
                  bottom: false,
                  child: SurahReader(
                    surah: meta,
                    initialAyah: _a!,
                    onBack: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ),
            ),
          ));
          _load();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: noorCardDeco(),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration:  BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: NoorColors.accentGradient),
              ),
              child:  Icon(Icons.menu_book_rounded, color: NoorColors.onAccent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                 Text('تابع قراءتك',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: kMuted)),
                const SizedBox(height: 2),
                Text('سورة ${meta.name} · الآية ${_ar(_a!)}',
                    style:  TextStyle(
                        fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w800, color: kCream)),
              ]),
            ),
             Icon(Icons.chevron_right_rounded, color: kGold, size: 28),
          ]),
        ),
      ),
    );
  }
}


class NextOccasionCard extends StatefulWidget {
  const NextOccasionCard({super.key});
  @override
  State<NextOccasionCard> createState() => _NextOccasionCardState();
}

class _NextOccasionCardState extends State<NextOccasionCard> {
  (String, String, int)? _o;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _o = nextHijriOccasion(p.getInt('noor_hijri_adjust') ?? 0));
    });
  }

  @override
  Widget build(BuildContext context) {
    final o = _o;
    if (o == null) return const SizedBox.shrink();
    final d = o.$3;
    final when = d == 0 ? 'اليوم' : d == 1 ? 'غداً' : d == 2 ? 'بعد يومين' : d <= 10 ? 'بعد ${arNum(d)} أيام' : 'بعد ${arNum(d)} يوماً';
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const ShellChild(page: HijriCalendarPage()))),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: noorCardDeco(),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration:  BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: NoorColors.accentGradient),
              ),
              child:  Icon(Icons.event_rounded, color: NoorColors.onAccent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('المناسبة القادمة · $when',
                    style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: kMuted)),
                const SizedBox(height: 2),
                Text(o.$1,
                    style:  TextStyle(
                        fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w800, color: kCream)),
              ]),
            ),
             Icon(Icons.chevron_right_rounded, color: kGold, size: 28),
          ]),
        ),
      ),
    );
  }
}


/// One short, authentic hadith per day, taken from the bundled Bukhari/Muslim
/// texts (matn only, chain omitted). Source book only, no hadith number.
class DailyHadithCard extends StatefulWidget {
  const DailyHadithCard({super.key});
  @override
  State<DailyHadithCard> createState() => _DailyHadithCardState();
}

class _DailyHadithCardState extends State<DailyHadithCard> {
  Map<String, dynamic>? _h;
  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/daily-hadith.json').then((raw) {
      final l = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final now = DateTime.now();
      final doy = now.difference(DateTime(now.year, 1, 0)).inDays;
      if (mounted) setState(() => _h = l[(doy + 3) % l.length]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = _h;
    if (h == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: noorCardDeco(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
             Icon(Icons.format_quote_rounded, color: kGold, size: 20),
            const SizedBox(width: 6),
             Text('حديث اليوم', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.bold, color: kGold)),
            const Spacer(),
            Text(h['b'] as String, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
          ]),
          const SizedBox(height: 10),
           Text('عن النبي ﷺ', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: kMuted)),
          const SizedBox(height: 4),
          Text(h['t'] as String,
              textAlign: TextAlign.center,
              textDirection: ui.TextDirection.rtl,
              style:  TextStyle(fontFamily: 'Scheherazade New', fontSize: 20, height: 1.9, color: kCream)),
        ]),
      ),
    );
  }
}


/// Shown only on Fridays (Al-Kahf shortcut) and on the white days
/// (13, 14, 15 of the Hijri month, fasting reminder). Otherwise nothing.
class DayContextCard extends StatefulWidget {
  const DayContextCard({super.key});
  @override
  State<DayContextCard> createState() => _DayContextCardState();
}

class _DayContextCardState extends State<DayContextCard> {
  String? _kind; // 'friday' | 'white'
  int _hDay = 0;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final adj = p.getInt('noor_hijri_adjust') ?? 0;
      final now = DateTime.now();
      HijriCalendar.language = 'ar';
      final h = HijriCalendar.fromDate(now.add(Duration(days: adj)));
      var k = now.weekday == DateTime.friday ? 'friday' : null;
      if (h.hDay >= 13 && h.hDay <= 15) k = 'white';
      if (kIsWeb) {
        final f = Uri.base.queryParameters['ctx'];
        if (f == 'friday' || f == 'white') k = f;
      }
      if (mounted) setState(() { _kind = k; _hDay = h.hDay; });
    });
  }

  @override
  Widget build(BuildContext context) {
    final k = _kind;
    if (k == null) return const SizedBox.shrink();
    final friday = k == 'friday';
    final title = friday ? 'جمعة مباركة' : 'الأيام البيض';
    final sub = friday ? 'اقرأ سورة الكهف، ومن الصلاة على النبي ﷺ' : 'يُستحب صيام ١٣ و١٤ و١٥ من كل شهر هجري';
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: friday
            ? () async {
                final state = AppScope.of(context);
                final meta = kSurahs[17];
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (ctx) => AppScope(
                    state: state,
                    child: Scaffold(
                      backgroundColor: noorPhotoBg( NoorColors.bgA),
                      body: SafeArea(
                        bottom: false,
                        child: SurahReader(surah: meta, initialAyah: 1, onBack: () => Navigator.of(ctx).pop()),
                      ),
                    ),
                  ),
                ));
              }
            : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient:  LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: NoorColors.surfaceGradient),
            border: Border.all(color: kGold.withValues(alpha: 0.55)),
          ),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration:  BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: NoorColors.accentGradient)),
              child: Icon(friday ? Icons.menu_book_rounded : Icons.nights_stay_rounded, color:  NoorColors.panel2),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w800, color: kCream)),
                const SizedBox(height: 2),
                Text(friday ? sub : '$sub · اليوم ${_hDay.toString().split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join()}', style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: kMuted)),
              ]),
            ),
            if (friday)  Icon(Icons.chevron_right_rounded, color: kGold, size: 28),
          ]),
        ),
      ),
    );
  }
}
