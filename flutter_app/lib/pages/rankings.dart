import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../character_coach.dart';
import '../ui_kit.dart';
import '../icons.dart';
import '../app_scope.dart';
import '../hisn_data.dart';

const _tasbihLabels = {
  'subhan': 'التسبيح',
  'hamd': 'الحمد',
  'akbar': 'التكبير',
  'laila': 'التهليل',
  'istghfar': 'الاستغفار',
  'hawl': 'الحوقلة',
  'subhanw': 'سبحانه وبحمده',
  'subhang': 'سبحانه العظيم',
  'salah': 'الصلاة على النبي',
  'hasbi': 'حسبي الله',
  'laila2': 'لا إله إلا الله',
  'bism': 'البسملة',
};

/// إحصائياتي — port of Rankings.tsx.
class RankingsPage extends StatefulWidget {
  const RankingsPage({super.key});

  @override
  State<RankingsPage> createState() => _RankingsPageState();
}

class _RankingsPageState extends State<RankingsPage> {
  Map<String, int> _totals = {};
  Map<String, int> _daily = {}; // 'yyyy-mm-dd' -> tasbih count
  final Map<String, int> _scores = {}; // 'yyyy-mm-dd' -> 0..8
  bool _loaded = false;
  bool _showAll = false;
  int _quranCompletions = 0, _lastSurah = 1, _tadabburStreak = 0, _azkarStreak = 0;

  static const _morningCat = 27, _eveningCat = 9001;

  @override
  void initState() {
    super.initState();
    // Screenshot helper (web): ?demo=1 seeds a few weeks of counts so the page
    // can be checked without tapping through the app first.
    if (kIsWeb && Uri.base.queryParameters['demo'] == '1') {
      final now = DateTime.now();
      for (var i = 0; i < 21; i++) {
        final d = now.subtract(Duration(days: i));
        final k = _key(d);
        _daily[k] = 40 + (i * 37) % 120;
        _scores[k] = 60 + (i * 53) % 140;
      }
      _totals
        ..clear()
        ..addAll({'subhan': 1420, 'hamd': 860, 'akbar': 640, 'salah': 410});
      _quranCompletions = 2;
      _lastSurah = 18;
      _tadabburStreak = 9;
      _azkarStreak = 14;
      _loaded = true;
      return;
    }
    _load();
  }

  bool _catDone(Map<String, int> prog, int catId) {
    final items = kHisnItems[catId] ?? kHisnItems[_morningCat] ?? [];
    if (items.isEmpty) return false;
    // Progress keys are '<catId>/<index>' (Azkar screen); evening falls back
    // to the morning list like the original.
    for (var i = 0; i < items.length; i++) {
      if ((prog['$catId/$i'] ?? 0) < items[i].count) return false;
    }
    return true;
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final totals = p.getString('noor_tasbih_totals');
    final daily = <String, int>{};
    final days = <String>{};
    final azkarOk = <String>{};
    final scores = <String, int>{};
    final trackerRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    for (final k in p.getKeys()) {
      if (k.startsWith('noor_tasbih_daily/')) {
        final d = k.substring('noor_tasbih_daily/'.length);
        daily[d] = p.getInt(k) ?? 0;
        days.add(d);
      } else if (k.startsWith('noor_tracker_')) {
        days.add(k.substring('noor_tracker_'.length));
      } else if (k.startsWith('noor_azkar_')) {
        days.add(k.substring('noor_azkar_'.length));
      }
    }
    for (final d in days) {
      if (!trackerRe.hasMatch(d)) continue;
      var score = 0;
      final tr = p.getString('noor_tracker_$d');
      if (tr != null) {
        try {
          final m = jsonDecode(tr) as Map<String, dynamic>;
          final pr = (m['prayers'] as Map?) ?? {};
          score += pr.values.where((v) => v == true).length;
          if (m['quranWird'] == true) score += 1;
        } catch (_) {}
      }
      final az = p.getString('noor_azkar_$d');
      if (az != null) {
        try {
          final prog = (jsonDecode(az) as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, (v as num).toInt()));
          final mo = _catDone(prog, _morningCat);
          final ev = _catDone(prog, _eveningCat);
          if (mo) score += 1;
          if (ev) score += 1;
          if (mo || ev) azkarOk.add(d);
        } catch (_) {}
      }
      if ((daily[d] ?? 0) >= 500) score += 1;
      scores[d] = score;
    }
    // Consecutive days (ending today, or yesterday) with an azkar set done.
    var streak = 0;
    var cur = DateTime.now();
    cur = DateTime(cur.year, cur.month, cur.day);
    if (!azkarOk.contains(_key(cur))) cur = cur.subtract(const Duration(days: 1));
    while (azkarOk.contains(_key(cur))) {
      streak++;
      cur = cur.subtract(const Duration(days: 1));
    }
    Map<String, int> decoded = {};
    if (totals != null) {
      try {
        decoded = (jsonDecode(totals) as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _totals = decoded;
        _daily = daily;
        _scores
          ..clear()
          ..addAll(scores);
        _quranCompletions = p.getInt('quran_completions') ?? 0;
        _lastSurah = p.getInt('last_surah') ?? 1;
        _tadabburStreak = p.getInt('tadabbur_streak') ?? 0;
        _azkarStreak = streak;
        _loaded = true;
      });
    }
  }

  int _dayScore(String dateKey) => _scores[dateKey] ?? 0;

  Color _cellColor(int score, bool isToday) {
    if (isToday && score == 0) return  NoorColors.accent.withValues(alpha: 0.14);
    if (score == 0) return  NoorColors.accent.withValues(alpha: 0.06);
    if (score <= 2) return  NoorColors.border;
    if (score <= 4) return  NoorColors.accentDeep;
    if (score <= 6) return  NoorColors.accent2;
    if (score <= 7) return  NoorColors.accent;
    return  NoorColors.accent;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final gold = isDark ?  NoorColors.accentSoft :  NoorColors.accentDeep;
    final subText =
        isDark ? NoorColors.accentSoft.withValues(alpha: 0.55) : NoorColors.accentDeep;
    // Solid cards: at 6-8% the wallpaper read straight through the stat tiles
    // and the numerals fought the photo behind them.
    final cardBg = context.noorCard.withValues(alpha: NoorColors.cardOpacity);
    final cardBorder =
        NoorColors.primary.withValues(alpha: isDark ? 0.2 : 0.3);
    final profile = AppScope.of(context).profile;

    final totalTasbeeh = _totals.values.fold(0, (a, b) => a + b);
    final todayKey = _key(DateTime.now());
    final todayTasbeeh = _daily[todayKey] ?? 0;
    final top = _totals.entries.isEmpty
        ? null
        : _totals.entries.reduce((a, b) => a.value >= b.value ? a : b);

    // The page's own wash must not cover the background the user picked: when
    // a photo background is active the whole wash goes transparent and the
    // cards carry the contrast instead.
    final wash = isDark
        ? [NoorColors.bgA, NoorColors.bgC, NoorColors.bgC]
        :  [NoorColors.panel, NoorColors.bg, NoorColors.bg];
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.2,
          // A photo shows through the page, but the title sits straight on it,
          // so the top of the page keeps a band of the page colour behind it.
          colors: noorPhotoActive ? noorTitleBand() : wash,
          stops: noorPhotoActive
              ? const [0.0, 0.13, 0.32]
              : const [0.0, 0.6, 1.0],
        ),
      ),
      child: !_loaded
          ? Center(
              child: CircularProgressIndicator(color: NoorColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 44, 16, 112),
              children: [
                Text('إحصائياتي',
                    style: TextStyle(
                        fontFamily: 'NoorDisplay',
                        fontSize: 30,
                        height: 1.5,
                        color: gold)),
                if (profile != null)
                  Text('${profile.name} · ${profile.governorate.name}',
                      style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: subText)),
                const SizedBox(height: 18),
                _todayCard(gold, subText, cardBg, cardBorder, todayTasbeeh),
                const SizedBox(height: 14),
                _weekChart(gold, subText, cardBg, cardBorder),
                const SizedBox(height: 14),
                // Stat grid
                _statGrid(<Widget>[
                    _statCard(
                        icon: NoorIcon(NoorIcons.tasbih,
                            size: 20, color: NoorColors.primary),
                        label: 'إجمالي التسبيحات',
                        value: arNum(totalTasbeeh),
                        sub: 'اليوم: ${arNum(todayTasbeeh)}',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                    _statCard(
                        icon: Icon(Icons.menu_book,
                            size: 18, color: NoorColors.primary),
                        label: 'ختمات القرآن',
                        value: arNum(_quranCompletions),
                        sub: _quranCompletions == 0 ? 'في الطريق' : 'ماشاء الله',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                    _statCard(
                        icon: Icon(Icons.local_fire_department,
                            size: 18, color: NoorColors.primary),
                        label: 'أيام الأذكار',
                        value: arNum(_azkarStreak),
                        sub: 'يوم متواصل',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                    _statCard(
                        icon: Icon(Icons.star,
                            size: 18, color: NoorColors.primary),
                        label: 'تدبّر القرآن',
                        value: arNum(_tadabburStreak),
                        sub: 'آخر سورة: ${arNum(_lastSurah)}',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                  ]),
                const SizedBox(height: 16),
                if (top != null && top.value > 0)
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                             Icon(Icons.emoji_events,
                                size: 18, color: NoorColors.mutedFg),
                            const SizedBox(width: 8),
                            Text('أكثر تسبيح',
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: gold)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_tasbihLabels[top.key] ?? top.key,
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    color: subText)),
                            Text(arNum(top.value),
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: gold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                if (_totals.values.any((v) => v > 0))
                  _breakdown(gold, subText, cardBg, cardBorder),
                _heatmapCard(gold, subText, cardBg, cardBorder),
                if (totalTasbeeh == 0 && _quranCompletions == 0 && _azkarStreak == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text('ابدأ بالذكر والتسبيح لتظهر إحصائياتك هنا',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Tajawal', fontSize: 14, color: subText)),
                  ),
              ],
            ),
    );
  }

  Widget _todayCard(Color gold, Color subText, Color cardBg, Color cardBorder, int tasbeeh) {
    final sc = _dayScore(_key(DateTime.now()));
    final frac = (sc / 8).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: cardBg,
        // The tint is laid over the card colour rather than replacing it, so
        // the card stays readable when a background photo is behind it.
        gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: context.isDark
                ? [
                    Color.alphaBlend(gold.withValues(alpha: 0.2), cardBg),
                    Color.alphaBlend(gold.withValues(alpha: 0.05), cardBg),
                  ]
                : [
                    Color.alphaBlend(gold.withValues(alpha: 0.08), cardBg),
                    Color.alphaBlend(gold.withValues(alpha: 0.0), cardBg),
                  ]),
        border: Border.all(color: gold.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        SizedBox(
          width: 112,
          height: 112,
          child: CustomPaint(
            painter: _ScoreRing(frac, gold),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (sc > 0)
                  Text(arNum(sc), style: TextStyle(fontFamily: 'NoorDisplay', fontSize: 38, color: gold, height: 1.0)),
                Text('من ${arNum(8)}', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: subText)),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('إنجاز اليوم', style: TextStyle(fontFamily: 'Tajawal', fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
            const SizedBox(height: 4),
            Text(sc >= 8 ? 'ما شاء الله، يوم كامل' : sc >= 5 ? 'مستواك ممتاز، كمّل' : 'ابدأ بصلواتك وأذكارك',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: subText)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _chip('تسبيح ${arNum(tasbeeh)}', gold),
              _chip('أذكار ${arNum(_azkarStreak)} يوم', gold),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _chip(String t, Color gold) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: gold.withValues(alpha: 0.12), border: Border.all(color: gold.withValues(alpha: 0.25))),
        child: Text(t, style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: gold)),
      );

  Widget _weekChart(Color gold, Color subText, Color cardBg, Color cardBorder) {
    final now = DateTime.now();
    // The Arabic week starts on Saturday and reads right to left, so the strip
    // runs سبت .. جمعة with Saturday on the right.
    final today = DateTime(now.year, now.month, now.day);
    final sat = today.subtract(Duration(days: (today.weekday + 1) % 7));
    final days = [for (var i = 0; i < 7; i++) sat.add(Duration(days: i))];
    const names = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(22), border: Border.all(color: cardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('آخر ٧ أيام', style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: !days.any((d) => _dayScore(_key(d)) > 0)
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.insights_rounded,
                      size: 26, color: gold.withValues(alpha: 0.45)),
                  const SizedBox(height: 8),
                  Text('لا يوجد تسبيح مسجل هذا الأسبوع',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'Tajawal', fontSize: 12.5, color: subText)),
                  const SizedBox(height: 10),
                  Row(children: [
                    for (final d in days)
                      Expanded(
                        child: Center(
                            child: Text(names[d.weekday - 1],
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 10.5,
                                    color: subText))),
                      ),
                  ]),
                ])
              : Directionality(
            textDirection: TextDirection.rtl,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final d in days)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Container(
                      height: 6 + 74.0 * (_dayScore(_key(d)) / 8).clamp(0.0, 1.0),
                      margin: const EdgeInsets.symmetric(horizontal: 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [gold.withValues(alpha: 0.35), gold]),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(names[d.weekday - 1], style: TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, color: subText)),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _statGrid(List<Widget> c) {
    return Column(children: [
      IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: c[0]),
        const SizedBox(width: 12),
        Expanded(child: c[1]),
      ])),
      const SizedBox(height: 12),
      IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: c[2]),
        const SizedBox(width: 12),
        Expanded(child: c[3]),
      ])),
    ]);
  }

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _breakdown(Color gold, Color subText, Color cardBg, Color cardBorder) {
    final items = _tasbihLabels.entries
        .where((e) => (_totals[e.key] ?? 0) > 0)
        .toList()
      ..sort((a, b) => (_totals[b.key] ?? 0).compareTo(_totals[a.key] ?? 0));
    final maxCnt = _totals.values.fold(0, (a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('تفاصيل التسبيح',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: gold)),
        const SizedBox(height: 12),
        for (final e in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(e.value,
                    style: TextStyle(
                        fontFamily: 'Tajawal', fontSize: 12, color: subText)),
                Text(arNum(_totals[e.key] ?? 0),
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: gold)),
              ]),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 6,
                  alignment: Alignment.centerLeft,
                  color:  NoorColors.accent.withValues(alpha: 0.12),
                  child: FractionallySizedBox(
                    widthFactor:
                        maxCnt > 0 ? (_totals[e.key]! / maxCnt).clamp(0.0, 1.0) : 0,
                    child: Container(
                        decoration:  BoxDecoration(
                            gradient: LinearGradient(
                                colors: [NoorColors.accent, NoorColors.accentDeep]))),
                  ),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  static const _legend = [
    (0, 'لا شيء'),
    (2, '١-٢'),
    (4, '٣-٥'),
    (6, '٦-٧'),
    (8, 'مثالي'),
  ];

  Widget _heatmapCard(Color gold, Color subText, Color cardBg, Color cardBorder) {
    final today = DateTime.now();
    final today0 = DateTime(today.year, today.month, today.day);
    DateTime gridStart;
    int totalCells;
    if (_showAll) {
      var earliest = today0;
      final keys = _scores.keys.toList()..sort();
      if (keys.isNotEmpty) {
        final e = DateTime.tryParse(keys.first);
        if (e != null && e.isBefore(today0)) earliest = DateTime(e.year, e.month, e.day);
      }
      gridStart = earliest.subtract(Duration(days: earliest.weekday % 7));
      final diff = today0.difference(gridStart).inDays + 7;
      totalCells = ((diff + 6) ~/ 7) * 7;
    } else {
      totalCells = 91 + (6 - (today0.weekday % 7));
      gridStart = today0.subtract(Duration(days: totalCells - 1));
    }
    final weeks = (totalCells + 6) ~/ 7;
    DateTime day(int i) => DateTime(gridStart.year, gridStart.month, gridStart.day + i);
    const monthNames = ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
    final labels = <int, String>{};
    String? last;
    for (var w = 0; w < weeks; w++) {
      final f = day(w * 7);
      if (w == 0 || f.day <= 7) {
        final m = monthNames[f.month - 1];
        if (last != m) {
          labels[w] = m;
          last = m;
        }
      }
    }
    Widget cellBox(int score, bool isToday, bool future) => Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            color: future ? Colors.transparent : _cellColor(score, isToday),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
                color: isToday
                    ?  NoorColors.accent
                    :  NoorColors.accent.withValues(alpha: 0.08),
                width: isToday ? 1.5 : 1),
            boxShadow: score == 8 && !future
                ?  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.7), blurRadius: 5)]
                : null,
          ),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('سجل الأيام',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: gold)),
          GestureDetector(
            onTap: () => setState(() => _showAll = !_showAll),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _showAll ?  NoorColors.accent.withValues(alpha: 0.2) :  NoorColors.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.25)),
              ),
              child: Text(_showAll ? 'آخر ١٣ أسبوع' : 'كل الأيام',
                  style:  TextStyle(
                      fontFamily: 'Tajawal', fontSize: 12, color: NoorColors.accent)),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                for (var w = 0; w < weeks; w++)
                  SizedBox(
                      width: 15,
                      height: 12,
                      child: labels[w] == null
                          ? null
                          : OverflowBox(
                              alignment: Alignment.centerLeft,
                              maxWidth: 40,
                              child: Text(labels[w]!,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 8,
                                      color: subText)))),
                const SizedBox(width: 28),
              ]),
              const SizedBox(height: 4),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var w = 0; w < weeks; w++)
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Column(children: [
                      for (var d = 0; d < 7; d++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: () {
                            final i = w * 7 + d;
                            final dt = day(i);
                            final future = dt.isAfter(today0) || i >= totalCells;
                            return cellBox(future ? -1 : _dayScore(_key(dt)),
                                dt == today0, future);
                          }(),
                        ),
                    ]),
                  ),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Column(children: [
                    for (final d in ['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س'])
                      SizedBox(
                          height: 15,
                          child: Text(d,
                              style: TextStyle(
                                  fontFamily: 'Tajawal', fontSize: 9, color: subText))),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.only(top: 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: cardBorder))),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final (score, label) in _legend)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(children: [
                    cellBox(score, false, false),
                    const SizedBox(height: 4),
                    Text(label,
                        style: TextStyle(
                            fontFamily: 'Tajawal', fontSize: 9, color: subText)),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _statCard({
    required Widget icon,
    required String label,
    required String value,
    String? sub,
    required Color gold,
    required Color subText,
    required Color cardBg,
    required Color cardBorder,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: NoorColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: icon),
          ),
          const SizedBox(height: 8),
          // A lone Arabic-Indic zero reads as a bullet in a big slot, so an
          // empty count leaves the slot blank instead of printing ٠.
          Text(value == '٠' ? '–' : value,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: gold)),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: gold)),
          if (sub != null)
            Text(sub,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal', fontSize: 11, color: subText)),
        ],
      ),
    );
  }

  Widget _ornament(bool isDark) {
    return Opacity(
      opacity: isDark ? 0.4 : 0.55,
      child: SizedBox(
        width: 192,
        height: 18,
        child: CustomPaint(painter: _OrnamentPainter()),
      ),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final color = NoorColors.primary;
    final cy = size.height / 2;
    final line = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(0, cy), Offset(size.width * 0.375, cy), line);
    canvas.drawLine(
        Offset(size.width * 0.625, cy), Offset(size.width, cy), line);
    canvas.drawCircle(Offset(size.width * 0.385, cy), 2,
        Paint()..color = color.withValues(alpha: 0.5));
    canvas.drawCircle(Offset(size.width * 0.615, cy), 2,
        Paint()..color = color.withValues(alpha: 0.5));
    // center star
    final cx = size.width / 2;
    const src = [
      [10, 1], [12, 7], [19, 7], [13.5, 11], [15.5, 18],
      [10, 14], [4.5, 18], [6.5, 11], [1, 7], [8, 7]
    ];
    final path = Path();
    const scale = 0.9;
    for (var i = 0; i < src.length; i++) {
      final x = cx + (src[i][0] - 10) * scale;
      final y = cy + (src[i][1] - 9.5) * scale;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


class _ScoreRing extends CustomPainter {
  final double v;
  final Color c;
  _ScoreRing(this.v, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2 - 7;
    final ctr = s.center(Offset.zero);
    canvas.drawCircle(ctr, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 9..color = c.withValues(alpha: 0.14));
    if (v > 0) {
      canvas.drawArc(Rect.fromCircle(center: ctr, radius: r), -math.pi / 2, 2 * math.pi * v, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 9..strokeCap = StrokeCap.round..color = c);
    }
  }

  @override
  bool shouldRepaint(_ScoreRing o) => o.v != v || o.c != c;
}
