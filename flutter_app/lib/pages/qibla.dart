import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../state.dart';
import '../theme.dart';

/// تحديد القبلة — port of Qibla.tsx.
double calculateQibla(double lat, double lng) {
  const makkahLat = 21.422487, makkahLng = 39.826206;
  final lat1 = lat * math.pi / 180;
  final lat2 = makkahLat * math.pi / 180;
  final dLng = (makkahLng - lng) * math.pi / 180;
  final y = math.sin(dLng) * math.cos(lat2);
  final x = math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

class QiblaPage extends StatefulWidget {
  final AppState state;
  const QiblaPage({super.key, required this.state});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  double? _heading;
  (double, double)? _geoCoords;
  String? _geoError;
  bool _geoLoading = true;
  bool _compassSupported = true;

  @override
  void initState() {
    super.initState();
    // Screenshot/demo helper: ?qiblaheading=N fakes a heading.
    final dh = double.tryParse(Uri.base.queryParameters['qiblaheading'] ?? '');
    if (kIsWeb && dh != null) {
      _heading = dh;
      _geoLoading = false;
    } else {
      FlutterCompass.events?.listen((e) {
        if (mounted) setState(() => _heading = e.heading);
      });
      if (FlutterCompass.events == null) _compassSupported = false;
      _requestLocation();
    }
  }

  Future<void> _requestLocation() async {
    setState(() {
      _geoLoading = true;
      _geoError = null;
    });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() {
          _geoError = 'تم رفض إذن الموقع';
          _geoLoading = false;
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _geoCoords = (pos.latitude, pos.longitude);
          _geoLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _geoError = 'تعذر تحديد الموقع';
          _geoLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final Governorate gov = state.profile?.governorate ?? kGovernorates.first;
    final profileCoords = (gov.lat, gov.lng);
    final coords = _geoCoords ?? profileCoords;
    final usingProfileCoords = _geoCoords == null;

    final qiblaAngle = calculateQibla(coords.$1, coords.$2);
    final heading = _heading;
    final arrowAngle = ((qiblaAngle - (heading ?? 0)) % 360 + 360) % 360;
    final isAligned =
        heading != null && (arrowAngle < 8 || arrowAngle > 352);
    final isSearching = heading == null;

    const gold = Color(0xFFC8991A);
    const goldLight = Color(0xFFE8C060);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: noorPhotoActive
                ? const [Color(0x66121B10), Color(0x800C1309), Color(0x99080E06)]
                : const [Color(0xFF121B10), Color(0xFF0C1309), Color(0xFF080E06)],
            stops: [0, 0.5, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  border: const Border(
                      bottom: BorderSide(color: Color(0x33C8991A))),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: gold.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_forward,
                            size: 18, color: gold),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text('تحديد القبلة',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: goldLight)),
                    ),
                    if (_geoError != null || (!_geoLoading && _geoCoords == null))
                      GestureDetector(
                        onTap: _requestLocation,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: gold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.refresh,
                              size: 18, color: gold),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _compassContent(
                      qiblaAngle, arrowAngle, isAligned, isSearching,
                      coords, usingProfileCoords, gold, goldLight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kaaba(bool isAligned, [double size = 82]) {
    return Image.asset('assets/images/kaaba.webp',
        width: size, height: size, fit: BoxFit.contain);
  }

  Widget _statusPill(bool isAligned, bool isSearching, double qiblaAngle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        gradient: isAligned
            ? const LinearGradient(
                colors: [Color(0xFF16A34A), Color(0xFF15803D)])
            : null,
        color: isAligned ? null : const Color(0x59166534),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isAligned
                ? const Color(0xFF22C55E)
                : const Color(0x6622C55E),
            width: 1.5),
        boxShadow: isAligned
            ? [
                BoxShadow(
                    color: const Color(0xFF4ADE80).withValues(alpha: 0.3),
                    blurRadius: 20)
              ]
            : null,
      ),
      child: isAligned
          ? const Text('أنت في اتجاه القبلة ✓',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white))
          : isSearching
              ? const Text('جاري البحث عن اتجاه القبلة...',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4ADE80)))
              : Column(
                  children: [
                    const Text('وجّه هاتفك نحو الكعبة المشرفة',
                        style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF86EFAC))),
                    const SizedBox(height: 2),
                    Text(
                        'القبلة على بُعد ${qiblaAngle.round()}° من الشمال',
                        style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            color: Color(0xB34ADE80))),
                  ],
                ),
    );
  }

  Widget _compassContent(
      double qiblaAngle,
      double arrowAngle,
      bool isAligned,
      bool isSearching,
      (double, double) coords,
      bool usingProfileCoords,
      Color gold,
      Color goldLight) {
    if (_geoLoading && _geoCoords == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Column(
          children: [
            SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                    color: Color(0xFFC8991A), strokeWidth: 4)),
            SizedBox(height: 24),
            Text('جاري تحديد موقعك...',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFC8991A))),
          ],
        ),
      );
    }

    if (!_compassSupported) {
      return Column(
        children: [
          const SizedBox(height: 40),
          _kaaba(false),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: gold.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                const Text('البوصلة غير مدعومة',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE8C060))),
                const SizedBox(height: 4),
                const Text('اتجاه القبلة من موقعك',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        color: Color(0xFF8B9070))),
                const SizedBox(height: 8),
                Text('${qiblaAngle.round()}°',
                    style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFC8991A))),
                const Text('شمالاً',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        color: Color(0xFF8B9070))),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        const SizedBox(height: 8),
        _statusPill(isAligned, isSearching, qiblaAngle),
        const SizedBox(height: 28),
        SizedBox(
          width: 300,
          height: 340,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 40,
                child: SizedBox(
                  width: 300,
                  height: 300,
                  child: CustomPaint(
                      painter: _CompassFacePainter(isAligned)),
                ),
              ),
              Positioned(top: 0, child: _kaaba(isAligned)),
              Positioned(
                top: 40,
                child: SizedBox(
                  width: 300,
                  height: 300,
                  child: isSearching
                      ? const _SpinningNeedle()
                      : AnimatedRotation(
                          turns: arrowAngle / 360,
                          duration: const Duration(milliseconds: 150),
                          child: Center(
                            child: CustomPaint(
                              size: const Size(80, 220),
                              painter: _NeedlePainter(isAligned),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on,
                size: 12, color: Color(0xFF6B5030)),
            const SizedBox(width: 4),
            Text(
                'موقعك: ${coords.$1.toStringAsFixed(4)}°، ${coords.$2.toStringAsFixed(4)}°',
                style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: Color(0xFF6B5030))),
          ],
        ),
        if (usingProfileCoords)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text('(من إعدادات ملفك — يُنصح بالسماح بالموقع للدقة)',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    color: Color(0x8CC8991A))),
          ),
      ],
    );
  }
}

class _SpinningNeedle extends StatefulWidget {
  const _SpinningNeedle();

  @override
  State<_SpinningNeedle> createState() => _SpinningNeedleState();
}

class _SpinningNeedleState extends State<_SpinningNeedle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _c,
      child: Center(
        child: CustomPaint(
            size: const Size(80, 220), painter: _NeedlePainter(false)),
      ),
    );
  }
}

List<Offset> _starPts(
    double cx, double cy, double r1, double r2, int n,
    [double offsetDeg = 0]) {
  return List.generate(n * 2, (i) {
    final r = i.isEven ? r1 : r2;
    final ang = i * math.pi / n + offsetDeg * math.pi / 180 - math.pi / 2;
    return Offset(cx + r * math.cos(ang), cy + r * math.sin(ang));
  });
}

Path _starPath(double cx, double cy, double r1, double r2, int n,
    [double offsetDeg = 0]) {
  final pts = _starPts(cx, cy, r1, r2, n, offsetDeg);
  final p = Path()..moveTo(pts[0].dx, pts[0].dy);
  for (var i = 1; i < pts.length; i++) {
    p.lineTo(pts[i].dx, pts[i].dy);
  }
  return p..close();
}

/// Premium compass face — port of PremiumCompassFace SVG.
class _CompassFacePainter extends CustomPainter {
  final bool isAligned;
  _CompassFacePainter(this.isAligned);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 300;
    const cx = 150.0, cy = 150.0;
    const outerR = 144.0, decorBandR = 132.0, tickOuterR = 124.0, labelR = 110.0;
    Offset c = Offset(cx * s, cy * s);
    const gold = Color(0xFFC8991A);

    // Background
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.16),
        radius: 0.65,
        colors: const [
          Color(0xFF1D2E1A),
          Color(0xFF111C0F),
          Color(0xFF080E07)
        ],
        stops: const [0, 0.6, 1],
      ).createShader(Rect.fromCircle(center: c, radius: outerR * s));
    canvas.drawCircle(c, outerR * s, bgPaint);

    // Outer rings
    canvas.drawCircle(
        c,
        outerR * s,
        Paint()
          ..color = const Color(0xFFB8860B).withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24 * s);
    canvas.drawCircle(
        c,
        outerR * s,
        Paint()
          ..color = gold.withValues(alpha: 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 * s);
    canvas.drawCircle(
        c,
        (outerR - 24) * s,
        Paint()
          ..color = gold.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * s);
    canvas.drawCircle(
        c,
        decorBandR * s,
        Paint()
          ..color = const Color(0xFFE8C060).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6 * s);

    // Decor band diamonds/dots
    for (var i = 0; i < 24; i++) {
      final ang = i * 15 * math.pi / 180;
      final x = cx + decorBandR * math.sin(ang);
      final y = cy - decorBandR * math.cos(ang);
      if (i.isEven) {
        canvas.save();
        canvas.translate(x * s, y * s);
        canvas.rotate((i * 15 + 45) * math.pi / 180);
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: 8 * s, height: 8 * s),
            Paint()..color = gold.withValues(alpha: 0.85));
        canvas.restore();
      } else {
        canvas.drawCircle(Offset(x * s, y * s), 2.8 * s,
            Paint()..color = const Color(0xFF8B6010).withValues(alpha: 0.7));
      }
    }
    for (var i = 0; i < 24; i++) {
      final ang = (i * 15 + 7.5) * math.pi / 180;
      final r = outerR - 6;
      canvas.drawCircle(
          Offset((cx + r * math.sin(ang)) * s,
              (cy - r * math.cos(ang)) * s),
          1.4 * s,
          Paint()..color = gold.withValues(alpha: 0.5));
    }

    // Ticks
    for (var i = 0; i < 72; i++) {
      final angle = i * 5.0;
      final isMajor = angle % 30 == 0;
      final isMed = angle % 10 == 0 && !isMajor;
      final innerR = isMajor ? 112.0 : isMed ? 116.0 : 120.0;
      final rad = angle * math.pi / 180;
      canvas.drawLine(
          Offset((cx + tickOuterR * math.sin(rad)) * s,
              (cy - tickOuterR * math.cos(rad)) * s),
          Offset((cx + innerR * math.sin(rad)) * s,
              (cy - innerR * math.cos(rad)) * s),
          Paint()
            ..color = isMajor
                ? const Color(0xFFD4A820)
                : isMed
                    ? const Color(0xFF9A7828).withValues(alpha: 0.75)
                    : const Color(0xFF5A4010).withValues(alpha: 0.4)
            ..strokeWidth =
                (isMajor ? 2.4 : isMed ? 1.3 : 0.7) * s);
    }

    // Degree labels
    for (var deg = 0; deg < 360; deg += 30) {
      final rad = deg * math.pi / 180;
      final x = (cx + labelR * math.sin(rad)) * s;
      final y = (cy - labelR * math.cos(rad)) * s;
      final tp = TextPainter(
        text: TextSpan(
            text: '$deg',
            style: TextStyle(
                color: gold.withValues(alpha: 0.95),
                fontSize: 8.5 * s,
                fontFamily: 'monospace')),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(deg * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Inner circle
    final innerPaint = Paint()
      ..shader = RadialGradient(
        colors: const [Color(0xFF1E2E1B), Color(0xFF0E1A0C)],
      ).createShader(Rect.fromCircle(center: c, radius: 98 * s));
    canvas.drawCircle(c, 98 * s, innerPaint);
    canvas.drawCircle(
        c,
        98 * s,
        Paint()
          ..color = gold.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3 * s);
    canvas.drawCircle(
        c,
        96 * s,
        Paint()
          ..color = const Color(0xFFE8C060).withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.4 * s);

    // Stars
    void star(double r1, double r2, int n, double off, Color fill,
        Color stroke, double sw, double op) {
      final path = _starPath(cx * s, cy * s, r1 * s, r2 * s, n, off);
      canvas.drawPath(path, Paint()..color = fill.withValues(alpha: op));
      canvas.drawPath(
          path,
          Paint()
            ..color = stroke.withValues(alpha: op)
            ..style = PaintingStyle.stroke
            ..strokeWidth = sw * s);
    }

    star(88, 24, 4, 0, const Color(0xFF2B4228),
        const Color(0xFF9A7820), 1, 0.95);
    star(62, 20, 4, 45, const Color(0xFF223520),
        const Color(0xFF7A5810), 0.8, 0.85);
    star(44, 15, 8, 22.5, const Color(0xFF1B2A18),
        const Color(0xFF5A4010), 0.6, 0.7);

    // Cardinal labels ش ق ج غ
    void label(String t, double dx, double dy, Color color, double fs,
        [double op = 0.9]) {
      final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(
                fontFamily: 'Tajawal',
                color: color.withValues(alpha: op),
                fontSize: fs * s,
                fontWeight: FontWeight.bold)),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas,
          Offset((cx + dx) * s - tp.width / 2, (cy + dy) * s - tp.height / 2));
    }

    label('ش', 0, -68,
        isAligned ? const Color(0xFF4ADE80) : const Color(0xFFE8C060), 11, 1);
    label('ق', 68, 0, gold, 9);
    label('ج', 0, 68, gold, 9);
    label('غ', -68, 0, gold, 9);

    // Center hub
    canvas.drawCircle(
        c,
        25 * s,
        Paint()
          ..color = const Color(0xFF141E12).withValues(alpha: 0.8));
    canvas.drawCircle(
        c,
        25 * s,
        Paint()
          ..color = gold.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9 * s);
    canvas.drawCircle(
        c,
        19 * s,
        Paint()
          ..color = const Color(0xFF0E160C).withValues(alpha: 0.7));
    canvas.drawPath(
        _starPath(cx * s, cy * s, 15 * s, 7 * s, 8),
        Paint()..color = const Color(0xFF1D2E1A).withValues(alpha: 0.6));

    // Aligned glow rings
    if (isAligned) {
      canvas.drawCircle(
          c,
          outerR * s,
          Paint()
            ..color = const Color(0xFF4ADE80).withValues(alpha: 0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5 * s
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawCircle(
          c,
          98 * s,
          Paint()
            ..color = const Color(0xFF4ADE80).withValues(alpha: 0.2)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * s
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
  }

  @override
  bool shouldRepaint(covariant _CompassFacePainter old) =>
      old.isAligned != isAligned;
}

/// Compass needle — port of CompassNeedle SVG.
class _NeedlePainter extends CustomPainter {
  final bool isAligned;
  _NeedlePainter(this.isAligned);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 80, sy = size.height / 220;
    Offset o(double x, double y) => Offset(x * sx, y * sy);
    const northColor = Color(0xFF4ADE80);

    Path poly(List<(double, double)> pts) {
      final p = Path()..moveTo(pts[0].$1 * sx, pts[0].$2 * sy);
      for (var i = 1; i < pts.length; i++) {
        p.lineTo(pts[i].$1 * sx, pts[i].$2 * sy);
      }
      return p..close();
    }

    // South half
    canvas.drawPath(
        poly([(40, 110), (58, 114), (40, 216), (22, 114)]),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF22C55E).withValues(alpha: 0.5),
              const Color(0xFF166534).withValues(alpha: 0.4),
            ],
          ).createShader(Rect.fromLTWH(0, 110 * sy, size.width, 106 * sy)));
    // North half
    canvas.drawPath(
        poly([(40, 4), (58, 106), (40, 112), (22, 106)]),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFA7F3D0), Color(0xF24ADE80), Color(0x9922C55E)],
            stops: [0, 0.4, 1],
          ).createShader(Rect.fromLTWH(0, 0, size.width, 112 * sy))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    // Shine
    canvas.drawPath(poly([(40, 6), (30, 70), (40, 112), (22, 106)]),
        Paint()..color = Colors.white.withValues(alpha: 0.25));
    // Side fins
    canvas.drawPath(poly([(56, 106), (76, 110), (56, 114)]),
        Paint()..color = northColor.withValues(alpha: 0.55));
    canvas.drawPath(poly([(24, 106), (4, 110), (24, 114)]),
        Paint()..color = northColor.withValues(alpha: 0.55));
    // Hub
    canvas.drawCircle(o(40, 110), 6 * sx,
        Paint()..color = const Color(0xFF0D150D).withValues(alpha: 0.9));
    canvas.drawCircle(
        o(40, 110),
        6 * sx,
        Paint()
          ..color = northColor.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * sx);
    canvas.drawCircle(o(40, 110), 3 * sx,
        Paint()..color = northColor.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(covariant _NeedlePainter old) =>
      old.isAligned != isAligned;
}
