import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../state.dart';
import '../character.dart';
import '../character_coach.dart';
import '../theme.dart';
import '../ui_kit.dart';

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

  /// Screenshot helper: a fixed compass heading, so a still shows a settled
  /// reading instead of the "reading the compass" state a phone would.
  final double? demoHeading;
  const QiblaPage({super.key, required this.state, this.demoHeading});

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
    // Opening the dial is the moment the map's calibration line is for.
    CharacterController.instance.show(CharacterState.qiblaCalibrate);
    // Screenshot/demo helper: ?qiblaheading=N fakes a heading.
    final dh = widget.demoHeading ??
        double.tryParse(Uri.base.queryParameters['qiblaheading'] ?? '');
    if (dh != null) {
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

  static double _distanceKm(double lat, double lng) {
    const r = 6371.0, mLat = 21.422487, mLng = 39.826206;
    final dLat = (mLat - lat) * math.pi / 180, dLng = (mLng - lng) * math.pi / 180;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat * math.pi / 180) * math.cos(mLat * math.pi / 180) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble()));
  }

  static String _ar(Object n) =>
      n.toString().replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)]);

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final Governorate gov = state.profile?.governorate ?? kGovernorates.first;
    final coords = _geoCoords ?? (gov.lat, gov.lng);
    final usingProfileCoords = _geoCoords == null;
    final qiblaAngle = calculateQibla(coords.$1, coords.$2);
    final heading = _heading;
    final arrowAngle = ((qiblaAngle - (heading ?? 0)) % 360 + 360) % 360;
    final aligned = heading != null && (arrowAngle < 6 || arrowAngle > 354);
    final km = _distanceKm(coords.$1, coords.$2);

    return Scaffold(
      backgroundColor: noorPhotoBg( NoorColors.bgB),
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: NoorHero(
            title: 'تحديد القبلة',
            subtitle: 'اتجاه الكعبة المشرفة من موقعك',
            icon: Icons.explore_rounded,
            trailing: (_geoError != null || (!_geoLoading && _geoCoords == null))
                ? InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _requestLocation,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(shape: BoxShape.circle, color:  NoorColors.accent.withValues(alpha: 0.12), border: Border.all(color:  NoorColors.accentSoft.withValues(alpha: 0.4))),
                      child:  Icon(Icons.my_location_rounded, size: 20, color: kGold),
                    ))
                : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CharacterLine(title: 'القبلة'),
        ),
        Expanded(
          child: _geoLoading && _geoCoords == null
              ?  Center(child: CircularProgressIndicator(color: kGold))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
                  children: [
                    Center(child: _status(aligned, heading == null, qiblaAngle)),
                    const SizedBox(height: 16),
                    _compass(qiblaAngle, heading, aligned),
                    const SizedBox(height: 20),
                    _infoCard(qiblaAngle, km, coords, usingProfileCoords),
                    const SizedBox(height: 14),
                    _tips(),
                  ],
                ),
        ),
      ]),
    );
  }

  Widget _status(bool aligned, bool searching, double q) {
    final Color c = aligned ?  Color(0xFF4ADE80) : kGold;
    final String t = aligned
        ? 'أنت في اتجاه القبلة'
        : searching
            ? (_compassSupported ? 'جاري قراءة البوصلة...' : 'البوصلة غير مدعومة، اتبع الزاوية أدناه')
            : 'أدر هاتفك حتى تصل الكعبة إلى الأعلى';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      decoration: BoxDecoration(
        color: aligned ? const Color(0x3322C55E) : const Color(0x33120D07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c, width: 1.3),
        boxShadow: aligned ?  [BoxShadow(color: Color(0x6622C55E), blurRadius: 20)] : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(aligned ? Icons.check_circle_rounded : Icons.screen_rotation_alt_rounded, size: 18, color: c),
        const SizedBox(width: 8),
        Text(t, style: TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w800, color: c)),
      ]),
    );
  }

  Widget _compass(double q, double? heading, bool aligned) {
    const size = 330.0;
    final rot = -(heading ?? 0) * math.pi / 180;
    return Center(
      child: SizedBox(
        width: size,
        height: size + 30,
        child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          // glow
          Positioned(
            top: 30,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                BoxShadow(color: (aligned ?  Color(0xFF22C55E) : kGoldDeep).withValues(alpha: 0.35), blurRadius: 60, spreadRadius: 4),
              ]),
            ),
          ),
          Positioned(
            top: 30,
            child: AnimatedRotation(
              turns: rot / (2 * math.pi),
              duration: const Duration(milliseconds: 160),
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(alignment: Alignment.center, children: [
                  CustomPaint(size: const Size(size, size), painter: _DialPainter(aligned)),
                  // qibla marker: the Kaaba sits on the ring at the qibla bearing
                  Transform.rotate(
                    angle: q * math.pi / 180,
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Stack(alignment: Alignment.topCenter, children: [
                        Positioned(
                          top: 28,
                          child: Transform.rotate(
                            angle: -q * math.pi / 180 - rot,
                            child: SizedBox(width: 80, height: 80, child: Image.asset('assets/images/kaaba_cut.webp', fit: BoxFit.contain)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          // centre disc with the bearing
          Positioned(
            top: 30 + size / 2 - 56,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient:  LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: NoorColors.cardGradient),
                border: Border.all(color: kGold, width: 1.6),
                boxShadow:  [BoxShadow(color: Color(0x88000000), blurRadius: 14, offset: Offset(0, 6))],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                goldText('\u202D${_ar(q.round())}°', const TextStyle(fontFamily: 'Amiri', fontSize: 36, fontWeight: FontWeight.bold, height: 1.1)),
                 Text('من الشمال', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: kMuted)),
              ]),
            ),
          ),
          // fixed pointer at the top: the direction you face
          Positioned(
            top: 6,
            child: Icon(Icons.arrow_drop_down_rounded, size: 44, color: aligned ?  Color(0xFF4ADE80) : kGold),
          ),
        ]),
      ),
    );
  }

  Widget _infoCard(double q, double km, (double, double) coords, bool usingProfile) {
    Widget stat(String v, String l, IconData i) => Expanded(
          child: Column(children: [
            Icon(i, size: 20, color: kGoldDeep),
            const SizedBox(height: 6),
            Text(v, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 18, fontWeight: FontWeight.w900, color: kGold)),
            const SizedBox(height: 2),
            Text(l, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: noorCardDeco(),
      child: Column(children: [
        Row(children: [
          stat('${_ar(km.round())}\u00A0 كم', 'المسافة إلى مكة', Icons.route_rounded),
          Container(width: 1, height: 52, color:  NoorColors.accentSoft.withValues(alpha: 0.2)),
          stat('\u202D${_ar(q.round())}°', 'زاوية القبلة', Icons.explore_rounded),
          Container(width: 1, height: 52, color:  NoorColors.accentSoft.withValues(alpha: 0.2)),
          stat(_heading == null ? '--' : '\u202D${_ar(_heading!.round())}°', 'اتجاهك الآن', Icons.navigation_rounded),
        ]),
        const SizedBox(height: 12),
        Container(height: 1, color:  NoorColors.accentSoft.withValues(alpha: 0.13)),
        const SizedBox(height: 10),
        Row(children: [
           Icon(Icons.location_on_rounded, size: 15, color: kGoldDeep),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
                // coordinates stay Latin: Arabic-Indic digits with a degree sign
                // reorder into nonsense inside a right-to-left run
                'موقعك: ${coords.$1.toStringAsFixed(3)}°، ${coords.$2.toStringAsFixed(3)}°${usingProfile ? '  (من الملف الشخصي، اسمح بالموقع للدقة)' : ''}',
                style:  TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: kMuted)),
          ),
        ]),
      ]),
    );
  }

  Widget _tips() {
    Widget tip(IconData i, String t) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18, color: kGoldDeep),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style:  TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.7, color: NoorColors.mutedFg))),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: noorCardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
         Text('لدقة أعلى', style: TextStyle(fontFamily: 'Amiri', fontSize: 19, fontWeight: FontWeight.bold, color: kGold)),
        tip(Icons.gesture_rounded, 'حرّك الهاتف على شكل رقم ٨ في الهواء لمعايرة البوصلة.'),
        tip(Icons.phone_android_rounded, 'ضع الهاتف أفقياً مستوياً أثناء القراءة.'),
        tip(Icons.sensors_off_rounded, 'ابتعد عن المغناطيس والمعادن والأجهزة الكهربائية.'),
      ]),
    );
  }
}

/// Rotating dial: ring, ticks, N/E/S/W.
class _DialPainter extends CustomPainter {
  final bool aligned;
  _DialPainter(this.aligned);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final R = size.width / 2;
    final ring = Paint()
      ..shader =  SweepGradient(colors: [NoorColors.accentSoft, NoorColors.accentDeep, NoorColors.accentSoft, NoorColors.accentDeep, NoorColors.accentSoft])
          .createShader(Rect.fromCircle(center: c, radius: R))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final face = Paint()
      ..shader =  RadialGradient(colors: NoorColors.surfaceGradient, stops: [0.5, 1])
          .createShader(Rect.fromCircle(center: c, radius: R));
    canvas.drawCircle(c, R - 2, face);
    canvas.drawCircle(c, R - 2, ring);
    canvas.drawCircle(c, R - 62, Paint()..color = const Color(0x00000000));
    canvas.drawCircle(c, R - 62, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color =  NoorColors.accentSoft.withValues(alpha: 0.33));
    for (var i = 0; i < 72; i++) {
      final a = i * 5 * math.pi / 180;
      final major = i % 18 == 0, mid = i % 6 == 0;
      final len = major ? 16.0 : mid ? 11.0 : 6.0;
      final p = Paint()
        ..strokeWidth = major ? 2.4 : 1.2
        ..color = major ?  NoorColors.accentSoft :  NoorColors.accent.withValues(alpha: 0.53);
      final o = Offset(c.dx + (R - 8) * math.sin(a), c.dy - (R - 8) * math.cos(a));
      final n = Offset(c.dx + (R - 8 - len) * math.sin(a), c.dy - (R - 8 - len) * math.cos(a));
      canvas.drawLine(o, n, p);
    }
    const labels = {0: 'ش', 90: 'ق', 180: 'ج', 270: 'غ'};
    labels.forEach((deg, t) {
      final a = deg * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontFamily: 'Tajawal', fontSize: 15, fontWeight: FontWeight.w900, color: deg == 0 ? NoorColors.border : kGold)),
        textDirection: TextDirection.rtl,
      )..layout();
      canvas.save();
      final pos = Offset(c.dx + (R - 44) * math.sin(a), c.dy - (R - 44) * math.cos(a));
      canvas.translate(pos.dx, pos.dy);
      // Labels stay upright: the dial is fixed, so a rotated letter reads wrong.
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) => old.aligned != aligned;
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
    final gold = NoorColors.accent2;

    // Background
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.16),
        radius: 0.65,
        colors:  [
          NoorColors.card,
          NoorColors.bg,
          NoorColors.bgC
        ],
        stops: const [0, 0.6, 1],
      ).createShader(Rect.fromCircle(center: c, radius: outerR * s));
    canvas.drawCircle(c, outerR * s, bgPaint);

    // Outer rings
    canvas.drawCircle(
        c,
        outerR * s,
        Paint()
          ..color =  NoorColors.accent2.withValues(alpha: 0.22)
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
          ..color =  NoorColors.mutedFg.withValues(alpha: 0.35)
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
            Paint()..color =  NoorColors.border.withValues(alpha: 0.7));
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
                ?  NoorColors.accent2
                : isMed
                    ?  NoorColors.accentDeep.withValues(alpha: 0.75)
                    :  NoorColors.border.withValues(alpha: 0.4)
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
        colors:  [NoorColors.card, NoorColors.bg],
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
          ..color =  NoorColors.mutedFg.withValues(alpha: 0.2)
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

    star(88, 24, 4, 0,  NoorColors.border,
         NoorColors.border, 1, 0.95);
    star(62, 20, 4, 45,  NoorColors.secondary,
         NoorColors.border, 0.8, 0.85);
    star(44, 15, 8, 22.5,  NoorColors.card,
         NoorColors.border, 0.6, 0.7);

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
        isAligned ?  Color(0xFF4ADE80) :  NoorColors.mutedFg, 11, 1);
    label('ق', 68, 0, gold, 9);
    label('ج', 0, 68, gold, 9);
    label('غ', -68, 0, gold, 9);

    // Center hub
    canvas.drawCircle(
        c,
        25 * s,
        Paint()
          ..color =  NoorColors.bg.withValues(alpha: 0.8));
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
          ..color =  NoorColors.bgB.withValues(alpha: 0.7));
    canvas.drawPath(
        _starPath(cx * s, cy * s, 15 * s, 7 * s, 8),
        Paint()..color =  NoorColors.card.withValues(alpha: 0.6));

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
               NoorColors.border.withValues(alpha: 0.4),
            ],
          ).createShader(Rect.fromLTWH(0, 110 * sy, size.width, 106 * sy)));
    // North half
    canvas.drawPath(
        poly([(40, 4), (58, 106), (40, 112), (22, 106)]),
        Paint()
          ..shader =  LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NoorColors.accentSoft, Color(0xF24ADE80), Color(0x9922C55E)],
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
        Paint()..color =  NoorColors.bgB.withValues(alpha: 0.9));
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
