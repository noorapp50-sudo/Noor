import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../icons.dart';
import '../app_scope.dart';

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
  Set<String> _trackerDays = {};
  Set<String> _azkarDays = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final totals = p.getString('noor_tasbih_totals');
    final daily = <String, int>{};
    final trackerDays = <String>{};
    final azkarDays = <String>{};
    for (final k in p.getKeys()) {
      if (k.startsWith('noor_tasbih_daily/')) {
        daily[k.substring('noor_tasbih_daily/'.length)] = p.getInt(k) ?? 0;
      } else if (k.startsWith('noor_tracker_')) {
        trackerDays.add(k.substring('noor_tracker_'.length));
      } else if (k.startsWith('noor_azkar_')) {
        azkarDays.add(k.substring('noor_azkar_'.length));
      }
    }
    if (mounted) {
      setState(() {
        _totals = totals == null
            ? {}
            : (jsonDecode(totals) as Map<String, dynamic>)
                .map((k, v) => MapEntry(k, v as int));
        _daily = daily;
        _trackerDays = trackerDays;
        _azkarDays = azkarDays;
        _loaded = true;
      });
    }
  }

  int _dayScore(String dateKey) {
    var score = 0;
    if (_trackerDays.contains(dateKey)) score += 1;
    if (_azkarDays.contains(dateKey)) score += 2; // morning+evening approx
    if ((_daily[dateKey] ?? 0) >= 500) score += 1;
    return score;
  }

  Color _cellColor(int score, bool isToday) {
    if (isToday && score == 0) return const Color(0x24C5A059);
    if (score == 0) return const Color(0x0FC5A059);
    if (score <= 2) return const Color(0xFF6B4A20);
    if (score <= 4) return const Color(0xFFA0702E);
    if (score <= 6) return const Color(0xFFC5922A);
    return const Color(0xFFC5A059);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final gold = isDark ? const Color(0xFFE8C98A) : const Color(0xFF7A4F1E);
    final subText =
        isDark ? const Color(0x8CE8D9B8) : const Color(0xFF8B5E3C);
    final cardBg = NoorColors.primary.withValues(alpha: isDark ? 0.06 : 0.08);
    final cardBorder =
        NoorColors.primary.withValues(alpha: isDark ? 0.2 : 0.3);
    final profile = AppScope.of(context).profile;

    final totalTasbeeh = _totals.values.fold(0, (a, b) => a + b);
    final todayKey = _key(DateTime.now());
    final todayTasbeeh = _daily[todayKey] ?? 0;
    final top = _totals.entries.isEmpty
        ? null
        : _totals.entries.reduce((a, b) => a.value >= b.value ? a : b);

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.2,
          colors: isDark
              ? const [Color(0xFF1A1208), Color(0xFF0D0A05), Color(0xFF080603)]
              : const [Color(0xFFFAF4EA), Color(0xFFF0E4CF), Color(0xFFE6D5B5)],
          stops: const [0.0, 0.6, 1.0],
        ),
      ),
      child: !_loaded
          ? const Center(
              child: CircularProgressIndicator(color: NoorColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 112),
              children: [
                _ornament(isDark),
                const SizedBox(height: 12),
                Text('إحصائياتك الشخصية',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: gold)),
                if (profile != null)
                  Text(
                    '${profile.name} · 📍 ${profile.governorate.name}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Tajawal', fontSize: 14, color: subText),
                  ),
                const SizedBox(height: 12),
                _ornament(isDark),
                const SizedBox(height: 20),
                // Stat grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                  children: [
                    _statCard(
                        icon: NoorIcon(NoorIcons.tasbih,
                            size: 20, color: NoorColors.primary),
                        label: 'إجمالي التسبيحات',
                        value: '$totalTasbeeh',
                        sub: 'اليوم: $todayTasbeeh',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                    _statCard(
                        icon: const Icon(Icons.menu_book,
                            size: 18, color: NoorColors.primary),
                        label: 'ختمات القرآن',
                        value: '0',
                        sub: 'في الطريق',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                    _statCard(
                        icon: const Icon(Icons.local_fire_department,
                            size: 18, color: NoorColors.primary),
                        label: 'أيام الأذكار',
                        value: '${_azkarDays.length}',
                        sub: 'يوم مسجّل',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                    _statCard(
                        icon: const Icon(Icons.star,
                            size: 18, color: NoorColors.primary),
                        label: 'تدبّر القرآن',
                        value: '0',
                        sub: 'آخر سورة: 1',
                        gold: gold,
                        subText: subText,
                        cardBg: cardBg,
                        cardBorder: cardBorder),
                  ],
                ),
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
                            const Icon(Icons.emoji_events,
                                size: 18, color: Color(0xFFFFD700)),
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
                            Text('${top.value}',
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
                // Heatmap (last 13 weeks)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نشاطك اليومي',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: gold)),
                      const SizedBox(height: 12),
                      _heatmap(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _heatmap() {
    final today = DateTime.now();
    final today0 = DateTime(today.year, today.month, today.day);
    final totalCells = 91 + (6 - (today0.weekday % 7));
    final gridStart = today0.subtract(Duration(days: totalCells - 1));
    final weeks = totalCells ~/ 7;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        child: Row(
          children: [
            for (var w = 0; w < weeks; w++)
              Column(
                children: [
                  for (var d = 0; d < 7; d++)
                    _cell(gridStart.add(Duration(days: w * 7 + d)), today0),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(DateTime date, DateTime today0) {
    final isFuture = date.isAfter(today0);
    final isToday = date == today0;
    final score = isFuture ? -1 : _dayScore(_key(date));
    return Container(
      width: 11,
      height: 11,
      margin: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: isFuture ? Colors.transparent : _cellColor(score, isToday),
        borderRadius: BorderRadius.circular(2.5),
        border: isToday ? Border.all(color: NoorColors.primary, width: 1) : null,
      ),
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
          Text(value,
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
    const color = NoorColors.primary;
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
