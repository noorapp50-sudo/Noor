import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';

class _TasbihType {
  final String id, label, text;
  final int limit;
  const _TasbihType(this.id, this.label, this.text, this.limit);
}

const _types = <_TasbihType>[
  _TasbihType('subhan', 'التسبيح', 'سُبْحَانَ اللَّهِ', 33),
  _TasbihType('hamd', 'الحمد', 'الْحَمْدُ لِلَّهِ', 33),
  _TasbihType('akbar', 'التكبير', 'اللَّهُ أَكْبَرُ', 33),
  _TasbihType('laila', 'التهليل', 'لَا إِلَهَ إِلَّا اللَّهُ', 100),
  _TasbihType('istghfar', 'الاستغفار', 'أَسْتَغْفِرُ اللَّهَ', 100),
  _TasbihType('hawl', 'الحوقلة', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', 33),
  _TasbihType('subhanw', 'سبحانه وبحمده', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 100),
  _TasbihType('subhang', 'سبحانه العظيم', 'سُبْحَانَ اللَّهِ الْعَظِيمِ', 100),
  _TasbihType('salah', 'الصلاة على النبي', 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ', 100),
  _TasbihType('hasbi', 'حسبي الله', 'حَسْبِيَ اللَّهُ وَنِعْمَ الْوَكِيلُ', 40),
  _TasbihType('laila2', 'لا إله إلا الله',
      'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ لَهُ الْمُلْكُ', 10),
  _TasbihType('bism', 'البسملة', 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', 100),
];

/// Tasbih — port of Tasbih.tsx: beads circle, tap button, type selector, stats.
class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  static const beadCount = 33;
  int _typeIndex = 0;
  Map<String, int> _totals = {};
  Map<String, int> _counts = {};
  bool _showStats = false;
  bool _pressing = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _typeIndex = p.getInt('noor_tasbih_type_idx') ?? 0;
        _totals = _decode(p.getString('noor_tasbih_totals'));
        _counts = _decode(p.getString('noor_tasbih_counts'));
      });
    });
  }

  Map<String, int> _decode(String? raw) => raw == null
      ? {}
      : (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as int));

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('noor_tasbih_type_idx', _typeIndex);
    await p.setString('noor_tasbih_totals', jsonEncode(_totals));
    await p.setString('noor_tasbih_counts', jsonEncode(_counts));
  }

  void _tap() {
    final id = _types[_typeIndex].id;
    final n = DateTime.now();
    final dayKey = 'noor_tasbih_daily/${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
    setState(() {
      _counts[id] = (_counts[id] ?? 0) + 1;
      _totals[id] = (_totals[id] ?? 0) + 1;
    });
    _save();
    SharedPreferences.getInstance().then((p) =>
        p.setInt(dayKey, (p.getInt(dayKey) ?? 0) + 1));
  }

  void _reset() {
    final id = _types[_typeIndex].id;
    setState(() => _counts[id] = 0);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final t = _types[_typeIndex];
    final count = _counts[t.id] ?? 0;
    final total = _totals[t.id] ?? 0;
    final dark = context.isDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('السبحة الإلكترونية',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              Row(
                children: [
                  _roundBtn(
                      Icon(Icons.bar_chart,
                          size: 20, color: NoorColors.primary),
                      Theme.of(context).colorScheme.secondary,
                      () => setState(() => _showStats = !_showStats)),
                  const SizedBox(width: 8),
                  _roundBtn(
                      Icon(Icons.rotate_left,
                          size: 20, color: NoorColors.primary),
                      const Color(0x1FC19A6B),
                      _confirmReset),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_showStats) _statsPanel(),
          // Type selector
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _types.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final active = i == _typeIndex;
                return GestureDetector(
                  onTap: () => setState(() => _typeIndex = i),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: active
                          ? const LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0xFFC19A6B), Color(0xFFA07A4A)])
                          : null,
                      color: active ? null : const Color(0x21C19A6B),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active
                            ? NoorColors.primary
                            : const Color(0x59C19A6B),
                        width: 1.5,
                      ),
                      boxShadow: active
                          ? const [
                              BoxShadow(
                                  color: Color(0x40C19A6B),
                                  blurRadius: 8,
                                  offset: Offset(0, 2))
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(_types[i].label,
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: active
                                ? Colors.white
                                : dark
                                    ? NoorColors.primary
                                    : const Color(0xFF7A4F1E),
                          )),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // Current dhikr
          Text(t.text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 20,
                  height: 2,
                  color: NoorColors.primary)),
          Text.rich(TextSpan(children: [
            const TextSpan(text: 'المجموع الكلي: '),
            TextSpan(
                text: '$total',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: NoorColors.primary)),
          ]),
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: context.noorMutedFg)),
          // Beads + counter
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(256, 256),
                  painter: _BeadsPainter(
                    count: count,
                    limit: t.limit,
                    border: context.noorBorder,
                    card: context.noorCard,
                    primary: NoorColors.primary,
                    mutedFg: context.noorMutedFg,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${count % t.limit == 0 ? (count > 0 ? t.limit : 0) : count % t.limit}',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 60,
                            fontWeight: FontWeight.bold,
                            color: context.noorFg),
                      ),
                      Text('${t.limit} في الجولة',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              color: context.noorMutedFg)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Tap button
          Padding(
            padding: const EdgeInsets.only(bottom: 96),
            child: GestureDetector(
              onTapDown: (_) => setState(() => _pressing = true),
              onTapUp: (_) {
                setState(() => _pressing = false);
                _tap();
              },
              onTapCancel: () => setState(() => _pressing = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      NoorColors.primary,
                      NoorColors.primary.withValues(alpha: 0.7)
                    ],
                  ),
                  boxShadow: _pressing
                      ? const [
                          BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 12,
                              offset: Offset(2, 2))
                        ]
                      : [
                          BoxShadow(
                              color:
                                  NoorColors.primary.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(6, 6)),
                        ],
                ),
                child: const Center(
                  child: Text('سبّح',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(Widget icon, Color bg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: icon,
      ),
    );
  }

  Widget _statsPanel() {
    final withTotals =
        _types.where((t) => (_totals[t.id] ?? 0) > 0).toList();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.noorBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('المجموع الكلي لكل تسبيح',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: NoorColors.primary)),
          const SizedBox(height: 12),
          if (withTotals.isEmpty)
            Center(
              child: Text('لا يوجد إحصائيات بعد',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      color: context.noorMutedFg)),
            )
          else
            for (final t in withTotals)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(t.text,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14,
                              color: context.noorFg.withValues(alpha: 0.8))),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: NoorColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('${_totals[t.id]}',
                          style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: NoorColors.primary)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  void _confirmReset() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.noorCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('تصفير العداد',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        content: Text('هل تريد تصفير عداد هذا التسبيح؟',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 14,
                color: context.noorMutedFg)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    color: context.noorMutedFg)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _reset();
            },
            child: const Text('تصفير',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    color: NoorColors.primary)),
          ),
        ],
      ),
    );
  }
}

class _BeadsPainter extends CustomPainter {
  final int count, limit;
  final Color border, card, primary, mutedFg;
  _BeadsPainter({
    required this.count,
    required this.limit,
    required this.border,
    required this.card,
    required this.primary,
    required this.mutedFg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const beadCount = 33;
    final beadsToShow = math.min(beadCount, limit);
    final filled = count % beadsToShow;
    final rounds = count ~/ beadsToShow;
    final cx = size.width / 2, cy = size.height / 2;
    final rx = size.width * 0.42, ry = size.height * 0.42;

    // Ring
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = border,
    );

    for (var i = 0; i < beadsToShow; i++) {
      final angle = (i / beadsToShow) * 2 * math.pi - math.pi / 2;
      final x = cx + rx * math.cos(angle);
      final y = cy + ry * math.sin(angle);
      final isFilled = i < filled || (filled == 0 && count > 0 && rounds > 0);
      final r = i % 10 == 0 ? 8.0 : 6.0;
      canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = isFilled ? primary : card);
      canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = isFilled ? primary : border);
      if (i % 10 == 0) {
        canvas.drawCircle(
            Offset(x, y),
            3,
            Paint()
              ..color =
                  (isFilled ? Colors.white : mutedFg).withValues(alpha: 0.5));
      }
    }

    // Top marker
    final markerR = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, cy - ry - 12), width: 4, height: 18),
        const Radius.circular(2));
    canvas.drawRRect(markerR, Paint()..color = primary);
    canvas.drawCircle(Offset(cx, cy - ry - 14), 5, Paint()..color = primary);

    if (rounds > 0) {
      canvas.drawCircle(Offset(cx, cy), 22,
          Paint()..color = primary.withValues(alpha: 0.15));
      final tp = TextPainter(
        text: TextSpan(
          text: '×$rounds',
          style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: primary),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _BeadsPainter old) =>
      old.count != count || old.limit != limit;
}
