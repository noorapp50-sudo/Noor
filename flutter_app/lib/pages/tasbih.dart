import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';

class _BeadImgs {
  static ui.Image? wood, gold, tassel;
  static bool _started = false;
  static Future<void> load(VoidCallback done) async {
    if (wood != null) return;
    if (_started) return;
    _started = true;
    Future<ui.Image> l(String n) async {
      final d = await rootBundle.load('assets/images/v2/$n.png');
      return decodeImageFromList(d.buffer.asUint8List());
    }
    wood = await l('bead_wood');
    gold = await l('bead_gold');
    tassel = await l('tassel');
    done();
  }
}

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
  _TasbihType('rabbi', 'اغفر لي', 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ', 100),
  _TasbihType('sayyid', 'سيد الاستغفار', 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ', 100),
  _TasbihType('yunus', 'دعاء ذي النون', 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ', 40),
  _TasbihType('hayy', 'يا حي يا قيوم', 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ', 100),
  _TasbihType('kanz', 'كنز الجنة', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ', 100),
  _TasbihType('bakiyat', 'الباقيات الصالحات', 'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ', 100),
  _TasbihType('ibrahim', 'الصلاة الإبراهيمية', 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ', 100),
  _TasbihType('ridha', 'الرضا', 'رَضِيتُ بِاللَّهِ رَبًّا وَبِالإِسْلَامِ دِينًا وَبِمُحَمَّدٍ نَبِيًّا', 33),
  _TasbihType('afw', 'دعاء العفو', 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', 100),
  _TasbihType('thabit', 'تثبيت القلب', 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ', 100),
  _TasbihType('hasbuna', 'حسبنا الله', 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ', 100),
  _TasbihType('tawakkal', 'التوكل', 'تَوَكَّلْتُ عَلَى اللَّهِ', 100),
  _TasbihType('subbuh', 'سبوح قدوس', 'سُبُّوحٌ قُدُّوسٌ رَبُّ الْمَلَائِكَةِ وَالرُّوحِ', 33),
  _TasbihType('alhamd2', 'الحمد حمدا كثيرا', 'الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ', 33),
  _TasbihType('astaghfir2', 'استغفار الصباح', 'أَسْتَغْفِرُ اللَّهَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيَّ الْقَيُّومَ', 100),
  _TasbihType('shukr', 'الشكر', 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ', 33),
  _TasbihType('rahma', 'الرحمة', 'يَا أَرْحَمَ الرَّاحِمِينَ ارْحَمْنِي', 100),
  _TasbihType('noor', 'نور الصلاة', 'اللَّهُمَّ اجْعَلْ فِي قَلْبِي نُورًا', 33),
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
    _BeadImgs.load(() {
      if (mounted) setState(() {});
    });
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _typeIndex = p.getInt('noor_tasbih_type_idx') ?? 0;
        _totals = _decode(p.getString('noor_tasbih_totals'));
        _counts = _decode(p.getString('noor_tasbih_counts'));
        if (kIsWeb && Uri.base.queryParameters['demo'] == '1' && Uri.base.queryParameters['count'] != null) {
          _counts = {_types[_typeIndex].id: int.tryParse(Uri.base.queryParameters['count']!) ?? 0};
        }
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

  int _daily = 0;

  String _dayKey() {
    final n = DateTime.now();
    return 'noor_tasbih_daily/${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _daily = p.getInt(_dayKey()) ?? 0);
    });
  }

  void _press() {
    final t = _types[_typeIndex];
    final before = (_counts[t.id] ?? 0);
    HapticFeedback.lightImpact();
    _tap();
    _daily++;
    if ((before + 1) % t.limit == 0) {
      HapticFeedback.heavyImpact();
    }
  }

  static const _gold = Color(0xFFE8C98A);

  @override
  Widget build(BuildContext context) {
    final t = _types[_typeIndex];
    final count = _counts[t.id] ?? 0;
    final total = _totals[t.id] ?? 0;
    final cur = count % t.limit;
    final rounds = count ~/ t.limit;
    final frac = cur / t.limit;
    final dark = context.isDark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        Row(children: [
          const Expanded(
            child: Text('السبحة',
                style: TextStyle(fontFamily: 'NoorTitle', fontSize: 32, fontWeight: FontWeight.bold, color: _gold)),
          ),
          _roundBtn(Icon(Icons.bar_chart_rounded, size: 22, color: _showStats ? tg(0xFF163A2A) : _gold),
              _showStats ? _gold : _gold.withValues(alpha: 0.12), () => setState(() => _showStats = !_showStats)),
          const SizedBox(width: 10),
          _roundBtn(const Icon(Icons.refresh_rounded, size: 22, color: _gold), _gold.withValues(alpha: 0.12), _confirmReset),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _types.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final on = i == _typeIndex;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _typeIndex = i);
                  _save();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? _gold : _gold.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: on ? _gold : _gold.withValues(alpha: 0.2)),
                  ),
                  child: Text(_types[i].label,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: on ? tg(0xFF163A2A) : context.noorFg.withValues(alpha: 0.8))),
                ),
              );
            },
          ),
        ),
        if (_showStats) ...[const SizedBox(height: 14), _statsPanel()],
        const SizedBox(height: 18),
        // dhikr text card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xEE2E2418), Color(0xEE1A140C)]),
            border: Border.all(color: _gold.withValues(alpha: 0.4)),
          ),
          child: Column(children: [
            Text(t.text,
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'AmiriQuran', fontSize: t.text.length > 24 ? 24 : 32, height: 1.7, color: const Color(0xFFF3E6C8))),
            const SizedBox(height: 6),
            Text('الهدف: ${t.limit} في كل دورة',
                style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: Color(0xFFD9C8A4))),
          ]),
        ),
        const SizedBox(height: 26),
        // the big counter
        Center(
          child: GestureDetector(
            onTapDown: (_) => setState(() => _pressing = true),
            onTapCancel: () => setState(() => _pressing = false),
            onTapUp: (_) => setState(() => _pressing = false),
            onTap: _press,
            child: AnimatedScale(
              scale: _pressing ? 0.95 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: SizedBox(
                width: 290,
                height: 290,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: 290,
                    height: 290,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: _gold.withValues(alpha: _pressing ? 0.45 : 0.22), blurRadius: _pressing ? 50 : 36)],
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: frac),
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOut,
                    builder: (_, v, __) => CustomPaint(size: const Size(290, 290), painter: _TasbihRing(v, t.limit, _gold, dark)),
                  ),
                  Container(
                    width: 236,
                    height: 236,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: dark
                            ? const [Color(0xFF3A2D1E), Color(0xFF1E1610)]
                            : const [Color(0xFFFFF8E6), Color(0xFFF0DDB0)],
                      ),
                      border: Border.all(color: _gold.withValues(alpha: 0.5), width: 1.5),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('$cur',
                          style: TextStyle(fontFamily: 'NoorDisplay', fontSize: 92, height: 1.05, color: context.noorFg)),
                      Text('من ${t.limit}',
                          style: TextStyle(fontFamily: 'Tajawal', fontSize: 15, color: context.noorMutedFg)),
                      const SizedBox(height: 4),
                      Icon(Icons.touch_app_rounded, size: 22, color: _gold.withValues(alpha: 0.7)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Row(children: [
          _statTile('اليوم', '$_daily'),
          const SizedBox(width: 10),
          _statTile('الدورات', '$rounds'),
          const SizedBox(width: 10),
          _statTile('الإجمالي', '$total'),
        ]),
      ],
    );
  }

  Widget _device(int cur, int limit, int rounds, bool dark) {
    // Photoreal AI-generated device (assets/images/v2/tally_brown.png, 784x935).
    const W = 300.0;
    const k = W / 784;
    const H = 935 * k;
    const lcdInk = Color(0xFF2B2F2A);
    Widget at(double x, double y, double w, double h, Widget c) =>
        Positioned(left: x * k, top: y * k, width: w * k, height: h * k, child: c);
    return SizedBox(
      width: W,
      height: H,
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedScale(
            scale: _pressing ? 0.985 : 1,
            duration: const Duration(milliseconds: 80),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(60),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 34, offset: const Offset(0, 18))],
              ),
              child: Image.asset('assets/images/v2/tally_brown.png', fit: BoxFit.fill, filterQuality: FilterQuality.high),
            ),
          ),
        ),
        // live LCD content over the empty panel
        at(130, 190, 405, 150,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10 * k),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('x$rounds', style: const TextStyle(fontFamily: 'NoorDisplay', fontSize: 10, color: lcdInk)),
                Text('/ $limit', style: const TextStyle(fontFamily: 'NoorDisplay', fontSize: 10, color: lcdInk)),
              ]),
              Expanded(child: CustomPaint(size: Size.infinite, painter: _SevenSeg(cur, 4, lcdInk))),
            ]),
          )),
        // COUNT button
        at(160, 535, 210, 210,
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressing = true),
            onTapCancel: () => setState(() => _pressing = false),
            onTapUp: (_) => setState(() => _pressing = false),
            onTap: _press,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: _pressing ? 0.22 : 0)),
            ),
          )),
        // RESET button
        at(437, 505, 100, 100,
          GestureDetector(behavior: HitTestBehavior.opaque, onTap: _confirmReset, child: const SizedBox.expand())),
      ]),
    );
  }


  Widget _statTile(String label, String v) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: context.noorCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withValues(alpha: 0.16)),
          ),
          child: Column(children: [
            Text(v, style: const TextStyle(fontFamily: 'NoorDisplay', fontSize: 24, color: _gold)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
          ]),
        ),
      );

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
          Text('المجموع الكلي لكل تسبيح',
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
                          style: TextStyle(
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
            child: Text('تصفير',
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

class _TasbihRing extends CustomPainter {
  final double v;
  final int limit;
  final Color gold;
  final bool dark;
  _TasbihRing(this.v, this.limit, this.gold, this.dark);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.width / 2 - 8;
    final rect = Rect.fromCircle(center: ctr, radius: r);
    c.drawCircle(ctr, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 8..color = gold.withValues(alpha: 0.14));
    // tick marks
    final ticks = limit <= 40 ? limit : 40;
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / ticks;
      final done = (i / ticks) < v;
      final p1 = ctr + Offset(math.cos(a), math.sin(a)) * (r - 14);
      final p2 = ctr + Offset(math.cos(a), math.sin(a)) * (r - 20);
      c.drawLine(p1, p2, Paint()..strokeWidth = 1.5..color = gold.withValues(alpha: done ? 0.9 : 0.25));
    }
    if (v > 0) {
      c.drawArc(rect, -math.pi / 2, 2 * math.pi * v, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 8..strokeCap = StrokeCap.round..color = gold);
    }
  }

  @override
  bool shouldRepaint(_TasbihRing o) => o.v != v;
}


class _SevenSeg extends CustomPainter {
  final int value, digits;
  final Color on;
  _SevenSeg(this.value, this.digits, this.on);
  // segments: a b c d e f g
  static const _m = {
    0: [1, 1, 1, 1, 1, 1, 0], 1: [0, 1, 1, 0, 0, 0, 0], 2: [1, 1, 0, 1, 1, 0, 1], 3: [1, 1, 1, 1, 0, 0, 1],
    4: [0, 1, 1, 0, 0, 1, 1], 5: [1, 0, 1, 1, 0, 1, 1], 6: [1, 0, 1, 1, 1, 1, 1], 7: [1, 1, 1, 0, 0, 0, 0],
    8: [1, 1, 1, 1, 1, 1, 1], 9: [1, 1, 1, 1, 0, 1, 1],
  };
  @override
  void paint(Canvas c, Size s) {
    final str = value.toString().padLeft(digits, '0');
    final gap = 10.0;
    final dw = (s.width - gap * (digits - 1)) / digits;
    final dh = s.height - 6;
    final th = (dw * 0.2 < dh * 0.11 ? dw * 0.2 : dh * 0.11);
    for (var i = 0; i < digits; i++) {
      final x = i * (dw + gap);
      final lead = i < digits - value.toString().length;
      final seg = _m[int.parse(str[i])]!;
      _digit(c, Offset(x, 3), dw, dh, th, seg, lead);
    }
  }

  void _digit(Canvas c, Offset o, double w, double h, double t, List<int> seg, bool lead) {
    Path hor(double y) => Path()
      ..moveTo(o.dx + t * 0.6, y)
      ..lineTo(o.dx + t * 1.1, y - t / 2)
      ..lineTo(o.dx + w - t * 1.1, y - t / 2)
      ..lineTo(o.dx + w - t * 0.6, y)
      ..lineTo(o.dx + w - t * 1.1, y + t / 2)
      ..lineTo(o.dx + t * 1.1, y + t / 2)
      ..close();
    Path ver(double x, double y0, double y1) => Path()
      ..moveTo(x, y0 + t * 0.6)
      ..lineTo(x + t / 2, y0 + t * 1.1)
      ..lineTo(x + t / 2, y1 - t * 1.1)
      ..lineTo(x, y1 - t * 0.6)
      ..lineTo(x - t / 2, y1 - t * 1.1)
      ..lineTo(x - t / 2, y0 + t * 1.1)
      ..close();
    final mid = o.dy + h / 2;
    final paths = [
      hor(o.dy + t / 2),
      ver(o.dx + w - t / 2, o.dy, mid),
      ver(o.dx + w - t / 2, mid, o.dy + h),
      hor(o.dy + h - t / 2),
      ver(o.dx + t / 2, mid, o.dy + h),
      ver(o.dx + t / 2, o.dy, mid),
      hor(mid),
    ];
    for (var i = 0; i < 7; i++) {
      c.drawPath(paths[i], Paint()..color = on.withValues(alpha: 0.07));
      if (seg[i] == 1 && !lead) {
        c.drawPath(paths[i].shift(const Offset(1.2, 1.2)), Paint()..color = Colors.black.withValues(alpha: 0.12));
        c.drawPath(paths[i], Paint()..color = on);
      }
    }
  }

  @override
  bool shouldRepaint(_SevenSeg o) => o.value != value;
}
