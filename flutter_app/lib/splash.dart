import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// New intro: slow-zooming zakhrafa background, a breathing gold light,
/// the logo blooming in with a ring of light, calligraphic title, tagline.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _bg =
      AnimationController(vsync: this, duration: const Duration(seconds: 7))
        ..forward();
  late final AnimationController _logo =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
        ..repeat(reverse: true);
  late final AnimationController _text =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  late final AnimationController _out =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  final List<Timer> _t = [];

  @override
  void initState() {
    super.initState();
    _t.addAll([
      Timer(const Duration(milliseconds: 500), _logo.forward),
      Timer(const Duration(milliseconds: 1700), _text.forward),
      Timer(const Duration(milliseconds: 4300), _out.forward),
      Timer(const Duration(milliseconds: 4900), widget.onDone),
    ]);
  }

  @override
  void dispose() {
    for (final t in _t) {
      t.cancel();
    }
    _bg.dispose();
    _logo.dispose();
    _pulse.dispose();
    _text.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_bg, _logo, _pulse, _text, _out]),
      builder: (context, _) {
        final bgT = Curves.easeOut.transform(_bg.value);
        final logoT = Curves.easeOutBack.transform(_logo.value.clamp(0.0, 1.0));
        final textT = Curves.easeOut.transform(_text.value);
        final p = _pulse.value;
        return Material(
          type: MaterialType.transparency,
          child: Opacity(
          opacity: 1 - _out.value,
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 1.1,
                colors: [Color(0xFF2A1D10), Color(0xFF0A0704)],
              ),
            ),
            child: Stack(fit: StackFit.expand, children: [
              Opacity(
                opacity: 0.55 * bgT,
                child: CustomPaint(painter: _StarPattern(bgT), size: Size.infinite),
              ),
              // vignette
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 1.0,
                    colors: [Color(0x00000000), Color(0xCC0A0704)],
                    stops: [0.35, 1.0],
                  ),
                ),
              ),
              // breathing light behind the logo
              Center(
                child: Opacity(
                  opacity: (0.35 + 0.25 * p) * logoT.clamp(0.0, 1.0),
                  child: Container(
                    width: 360 + 40 * p,
                    height: 360 + 40 * p,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        Color(0x99E8C98A),
                        Color(0x00C19A6B),
                      ]),
                    ),
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Opacity(
                    opacity: logoT.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.6 + 0.4 * logoT,
                      child: Transform.rotate(
                        angle: (1 - logoT) * -0.5,
                        child: Image.asset('assets/images/logo-transparent.png',
                            width: 200, height: 200),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Opacity(
                    opacity: textT,
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - textT)),
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          colors: [Color(0xFFF4DDA8), Color(0xFFC19A6B), Color(0xFFE8C98A)],
                        ).createShader(r),
                        child: const Text('نُــور',
                            style: TextStyle(
                                fontFamily: 'NoorTitle',
                                fontWeight: FontWeight.bold,
                                fontSize: 72,
                                height: 1.2,
                                color: Colors.white)),
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: textT,
                    child: Column(children: [
                      const SizedBox(height: 4),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 48 * textT, height: 1, color: const Color(0x99C19A6B)),
                        const SizedBox(width: 10),
                        const Icon(Icons.star_rounded, size: 12, color: Color(0xFFC19A6B)),
                        const SizedBox(width: 10),
                        Container(width: 48 * textT, height: 1, color: const Color(0x99C19A6B)),
                      ]),
                      const SizedBox(height: 14),
                      const Text('رفيقك اليومي مع القرآن والذكر والصلاة',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 15,
                              letterSpacing: 0.3,
                              color: Color(0xCCF4E6C8))),
                    ]),
                  ),
                ],
              ),
            ]),
          ),
        ));
      },
    );
  }
}

/// Soft gold 8-point star lattice, drawn in code (no baked-in logo).
class _StarPattern extends CustomPainter {
  final double t;
  _StarPattern(this.t);
  @override
  void paint(Canvas c, Size sz) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x33C19A6B);
    const cell = 92.0;
    final cx = sz.width / 2, cy = sz.height / 2;
    final maxR = math.sqrt(cx * cx + cy * cy);
    for (var y = -cell; y < sz.height + cell; y += cell) {
      for (var x = -cell; x < sz.width + cell; x += cell) {
        final px = x + (cy.isNaN ? 0 : 0), py = y;
        final d = math.sqrt(math.pow(px - cx, 2) + math.pow(py - cy, 2)) / maxR;
        if (d > t * 1.2 + 0.1) continue;
        final path = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? cell * 0.42 : cell * 0.2;
          final a = math.pi * i / 8 - math.pi / 2;
          final pt = Offset(px + cell / 2 + r * math.cos(a), py + cell / 2 + r * math.sin(a));
          i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
        }
        path.close();
        c.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StarPattern o) => o.t != t;
}

