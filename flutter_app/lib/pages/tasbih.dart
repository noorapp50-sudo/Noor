import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../character.dart';
import '../character_coach.dart';
import '../tasbih_types.dart';
import '../theme.dart';
import '../ui_kit.dart';

class _BeadImgs {
  static ui.Image? wood, gold, tassel;
  static bool _started = false;
  static Future<void> load(VoidCallback done) async {
    if (wood != null) return;
    if (_started) return;
    _started = true;
    Future<ui.Image> l(String n) async {
      final d = await rootBundle.load('assets/images/v2/$n.webp');
      return decodeImageFromList(d.buffer.asUint8List());
    }
    wood = await l('bead_wood');
    gold = await l('bead_gold');
    tassel = await l('tassel');
    done();
  }
}


/// Tasbih — port of Tasbih.tsx: beads circle, tap button, type selector, stats.
class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

const double _chipWidth = 96;
const double _chipGap = 8;

class _TasbihPageState extends State<TasbihPage> with WidgetsBindingObserver {
  static const beadCount = 33;
  int _typeIndex = 0;
  Map<String, int> _totals = {};
  Map<String, int> _counts = {};
  bool _showStats = false;
  bool _pressing = false;
  final ScrollController _chipScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _BeadImgs.load(() {
      if (mounted) setState(() {});
    });
    _reload();
    CharacterController.instance.show(CharacterState.tasbihOpen);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chipScroll.dispose();
    super.dispose();
  }

  /// The home-screen tasbih widget writes the same store, so re-read it every
  /// time the page comes back to the foreground. One counter, two surfaces.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _reload();
  }

  Future<void> _reload() async {
    final p = await SharedPreferences.getInstance();
    // The widget writes the same preferences file from outside this isolate,
    // and SharedPreferences serves its own cached copy until it is told to
    // reload. Without this the page shows a stale count after a widget tap.
    await p.reload();
    if (!mounted) return;
    setState(() {
      final i = p.getInt('noor_tasbih_type_idx') ?? 0;
      _typeIndex = (i >= 0 && i < kTasbihTypes.length) ? i : 0;
      _totals = _decode(p.getString('noor_tasbih_totals'));
      _counts = _decode(p.getString('noor_tasbih_counts'));
      _daily = p.getInt(_dayKey()) ?? 0;
      if (kIsWeb && Uri.base.queryParameters['demo'] == '1' && Uri.base.queryParameters['count'] != null) {
        _counts = {kTasbihTypes[_typeIndex].id: int.tryParse(Uri.base.queryParameters['count']!) ?? 0};
      }
    });
  }

  Map<String, int> _decode(String? raw) => raw == null
      ? {}
      : (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as int));

  static const _widgetCh = MethodChannel('noor/widget');

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('noor_tasbih_type_idx', _typeIndex);
    await p.setString('noor_tasbih_totals', jsonEncode(_totals));
    await p.setString('noor_tasbih_counts', jsonEncode(_counts));
    // Push the same numbers onto the home-screen widget.
    if (!kIsWeb) {
      try {
        await _widgetCh.invokeMethod('refresh');
      } catch (_) {}
    }
  }

  void _tap() {
    final id = kTasbihTypes[_typeIndex].id;
    final n = DateTime.now();
    final dayKey = 'noor_tasbih_daily/${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
    setState(() {
      _counts[id] = (_counts[id] ?? 0) + 1;
      _totals[id] = (_totals[id] ?? 0) + 1;
    });
    _save();
    SharedPreferences.getInstance().then((p) =>
        p.setInt(dayKey, (p.getInt(dayKey) ?? 0) + 1));
    // The character counts with you: the two stops the map names.
    final now = _counts[id] ?? 0;
    if (now == 33) CharacterController.instance.show(CharacterState.tasbih33);
    if (now == 100) CharacterController.instance.show(CharacterState.tasbih100);
  }

  void _reset() {
    final id = kTasbihTypes[_typeIndex].id;
    setState(() => _counts[id] = 0);
    _save();
    CharacterController.instance.show(CharacterState.tasbihReset);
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
    final t = kTasbihTypes[_typeIndex];
    final before = (_counts[t.id] ?? 0);
    HapticFeedback.lightImpact();
    _tap();
    _daily++;
    if ((before + 1) % t.limit == 0) {
      HapticFeedback.heavyImpact();
    }
  }

  static Color get _gold => kGold;

  @override
  Widget build(BuildContext context) {
    final t = kTasbihTypes[_typeIndex];
    final count = _counts[t.id] ?? 0;
    final total = _totals[t.id] ?? 0;
    final cur = count % t.limit;
    final rounds = count ~/ t.limit;
    final frac = cur / t.limit;
    final dark = context.isDark;

    // The shell extends the body under the floating nav bar, so the last row
    // of tiles needs room for the bar plus its margins. The band keeps the
    // title readable when a photo background is behind the page.
    return Container(
      decoration: BoxDecoration(
        gradient: noorPhotoActive
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: noorTitleBand(),
                stops: const [0.0, 0.13, 0.32])
            : null,
      ),
      // The original is a flex column on the viewport, not a scrolling page:
      // the dial takes the height that is left over, so the stat tiles always
      // sit above the nav bar instead of behind it. Same arithmetic here; the
      // scroll view only engages when the stats panel is open.
      child: LayoutBuilder(builder: (ctx, lc) {
        return _pageBody(lc, [
        Row(children: [
           Expanded(
            child: Text('السبحة',
                style: TextStyle(fontFamily: 'NoorTitle', fontSize: 32, fontWeight: FontWeight.bold, color: _gold)),
          ),
          _roundBtn(Icons.bar_chart_rounded, _showStats,
              () => setState(() => _showStats = !_showStats),
              secondary: true),
          const SizedBox(width: 10),
          _roundBtn(Icons.refresh_rounded, false, _confirmReset),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: LayoutBuilder(builder: (context, c) {
            // Size the chips from the real viewport so three chips fit exactly
            // and the fourth shows a bare sliver with no glyphs in it. Snapping
            // then always rests on that same geometry.
            const gap = _chipGap;
            const sliver = 10.0;
            final chipW = ((c.maxWidth - 2 * gap - sliver) / 3).clamp(64.0, 160.0);
            final step = chipW + gap;
            return NotificationListener<ScrollEndNotification>(
              onNotification: (n) {
                final p = n.metrics.pixels;
                final snapped = ((p / step).round() * step)
                    .clamp(0.0, n.metrics.maxScrollExtent);
                if ((snapped - p).abs() > 0.5 && _chipScroll.hasClients) {
                  _chipScroll.animateTo(snapped,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut);
                }
                return false;
              },
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Colors.transparent,
                    Colors.black,
                    Colors.black,
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.02, 0.90, 1.0],
                ).createShader(r),
                blendMode: BlendMode.dstIn,
                child: ListView.separated(
                  controller: _chipScroll,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: kTasbihTypes.length,
                  separatorBuilder: (_, __) => const SizedBox(width: gap),
                  itemBuilder: (_, i) {
                    final on = i == _typeIndex;
                    return SizedBox(
                      width: chipW,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _typeIndex = i);
                          _save();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          // The original's pills: the active one is a gold
                          // gradient with white ink, the rest are a 13 percent
                          // gold wash with brown ink, never the card colour.
                          decoration: BoxDecoration(
                            gradient: on
                                ? const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [Color(0xFFC19A6B), Color(0xFFA07A4A)],
                                  )
                                : null,
                            color: on
                                ? null
                                : NoorColors.accent.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                                color: on
                                    ? const Color(0xFFC19A6B)
                                    : NoorColors.accent.withValues(alpha: 0.35),
                                width: 1.5),
                            boxShadow: on
                                ? [
                                    const BoxShadow(
                                        color: Color(0x40C19A6B),
                                        blurRadius: 8,
                                        offset: Offset(0, 2)),
                                  ]
                                : null,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(kTasbihTypes[i].label,
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: on
                                        ? Colors.white
                                        : (NoorTheme.current.dark
                                            ? NoorColors.accent
                                            : const Color(0xFF7A4F1E)))),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ),
        if (_showStats) ...[const SizedBox(height: 14), _statsPanel()],
        const SizedBox(height: 18),
        // dhikr text card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
            border: Border.all(color: context.noorBorder),
          ),
          child: Column(children: [
            Text(t.text,
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Amiri', fontSize: t.text.length > 24 ? 24 : 30, height: 1.9, color:  NoorColors.fg)),
            const SizedBox(height: 6),
            Text('الهدف: ${arNum(t.limit)} في كل دورة',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: context.noorMutedFg)),
          ]),
        ),
        const SizedBox(height: 26),
        // the big counter
        _dialSlot(
          GestureDetector(
            onTapDown: (_) => setState(() => _pressing = true),
            onTapCancel: () => setState(() => _pressing = false),
            onTapUp: (_) => setState(() => _pressing = false),
            onTap: _press,
            child: AnimatedScale(
              scale: _pressing ? 0.95 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: SizedBox(
                width: 340,
                height: 340,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: 340,
                    height: 290,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // The glow is a gold haze; on the light themes it read as
                      // a beige smear on cream, so light gets no glow at all.
                      boxShadow: dark
                          ? [
                              BoxShadow(
                                  color: _gold.withValues(
                                      alpha: _pressing ? 0.45 : 0.22),
                                  blurRadius: _pressing ? 50 : 36)
                            ]
                          : null,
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
                            ?  [NoorColors.border, NoorColors.bg]
                            :  [NoorColors.card, NoorColors.panel],
                      ),
                      border: Border.all(color: _gold.withValues(alpha: 0.5), width: 1.5),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(arNum(cur),
                          style: TextStyle(fontFamily: 'NoorDisplay', fontSize: 64, height: 1.05, color: context.noorFg)),
                      Text('من ${arNum(t.limit)}',
                          style: TextStyle(fontFamily: 'Tajawal', fontSize: 15,
                              color: context.noorMutedFg.withValues(alpha: dark ? 1 : 0.85))),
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
          _statTile('اليوم', arNum(_daily)),
          const SizedBox(width: 10),
          _statTile('الدورات', arNum(rounds)),
          const SizedBox(width: 10),
          _statTile('الإجمالي', arNum(total)),
        ]),
        CharacterLine(title: 'السبحة'),
        // the shell's floating bar: 68 tall plus its 6 and 10 margins, and air
        const SizedBox(height: 96),
        ]);
      }),
    );
  }

  /// The original lays this screen out on the viewport itself, with the dial
  /// taking whatever height is left, so nothing lands under the nav bar. When
  /// the stats panel is open the page is taller than the screen, so it scrolls
  /// and the dial keeps its natural size instead of being squeezed to nothing.
  Widget _pageBody(BoxConstraints c, List<Widget> kids) {
    final col = Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
    );
    if (_showStats) return SingleChildScrollView(child: col);
    return ConstrainedBox(
        constraints: BoxConstraints(minHeight: c.maxHeight), child: col);
  }

  Widget _dialSlot(Widget dial) {
    final box = Center(
        child: FittedBox(fit: BoxFit.contain, child: dial));
    return _showStats ? SizedBox(height: 340, child: box) : Expanded(child: box);
  }

  Widget _device(int cur, int limit, int rounds, bool dark) {
    // Photoreal AI-generated device (assets/images/v2/tally_brown.webp, 784x935).
    const W = 300.0;
    const k = W / 784;
    const H = 935 * k;
    final lcdInk = NoorColors.secondary;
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
              child: Image.asset('assets/images/v2/tally_brown.webp', fit: BoxFit.fill, filterQuality: FilterQuality.high),
            ),
          ),
        ),
        // live LCD content over the empty panel
        at(130, 190, 405, 150,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10 * k),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('x$rounds', style:  TextStyle(fontFamily: 'NoorDisplay', fontSize: 10, color: lcdInk)),
                Text('/ $limit', style:  TextStyle(fontFamily: 'NoorDisplay', fontSize: 10, color: lcdInk)),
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
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: context.noorCard.withValues(alpha: NoorColors.cardOpacity),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: NoorColors.accent.withValues(alpha: 0.18)),
          ),
          child: Column(children: [
            // Blank rather than a lone ٠: at 24pt an Arabic-Indic zero reads
            // as a bullet, not a count.
            Text(v == '٠' ? '–' : v, style:  TextStyle(fontFamily: 'NoorDisplay', fontSize: 24, color: NoorColors.accent)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: context.noorMutedFg)),
          ]),
        ),
      );

  Widget _roundBtn(IconData icon, bool active, VoidCallback onTap,
      {bool secondary = false}) {
    // The original draws these as flat circles with no ring: the stats toggle
    // on the secondary fill, the reset on a 12 percent gold wash.
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: active
              ? NoorColors.accent
              : (secondary
                  ? NoorColors.secondary
                  : NoorColors.accent.withValues(alpha: 0.12)),
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 22,
            color: active ? NoorColors.onAccent : NoorColors.accent),
      ),
    );
  }

  Widget _statsPanel() {
    final withTotals =
        kTasbihTypes.where((t) => (_totals[t.id] ?? 0) > 0).toList();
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
                      child: Text(arNum(_totals[t.id] ?? 0),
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
    // Light themes need a much stronger track and tick: the same alphas that
    // read as a soft gold ring on a dark page vanish into cream.
    c.drawCircle(ctr, r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = gold.withValues(alpha: dark ? 0.14 : 0.30));
    // tick marks
    final ticks = limit <= 40 ? limit : 40;
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / ticks;
      final done = (i / ticks) < v;
      final p1 = ctr + Offset(math.cos(a), math.sin(a)) * (r - 14);
      final p2 = ctr + Offset(math.cos(a), math.sin(a)) * (r - 20);
      c.drawLine(
          p1,
          p2,
          Paint()
            ..strokeWidth = 1.5
            ..color = gold.withValues(
                alpha: done ? 1.0 : (dark ? 0.25 : 0.45)));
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
