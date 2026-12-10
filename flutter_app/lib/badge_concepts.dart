import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';

/// Five candidate designs for the revelation-type + ayah-count mark.
/// Each is shown at the size it would ship at, on the dark player art and on
/// a bright dawn sky, so the same mark has to hold on both.
class BadgeConcepts extends StatelessWidget {
  const BadgeConcepts({super.key});

  static const cream = Color(0xFFF3EADA);
  static const gold = Color(0xFFC9A24A);
  static const dim = Color(0xCCF3EADA);

  @override
  Widget build(BuildContext context) {
    final concepts = <_C>[
      _C('الختم', 'seal', (s) => _seal(s)),
      _C('علامة الهامش', 'margin mark', (s) => _margin(s)),
      _C('المحراب', 'mihrab arch', (s) => _mihrab(s)),
      _C('الرقعة', 'calligraphic', (s) => _calli(s)),
      _C('النجمة', 'rosette', (s) => _rosette(s)),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E14),
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/player/night_sky.webp',
              fit: BoxFit.cover, alignment: Alignment.topCenter),
          const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xE00A0E14)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('شكل (مكية · عدد الآيات) — خمس أفكار',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: cream)),
                  const SizedBox(height: 3),
                  Text('كل فكرة على الغامق وعلى السما الفاتحة، بحجمها الحقيقي',
                      style: TextStyle(
                          fontFamily: 'Tajawal', fontSize: 10, color: dim)),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (var i = 0; i < concepts.length; i++)
                          _row(i + 1, concepts[i]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _row(int n, _C c) {
    return Row(children: [
      Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x33C9A24A),
          border: Border.all(color: const Color(0x99C9A24A)),
        ),
        child: Text('$n',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: cream)),
      ),
      const SizedBox(width: 10),
      _tile('assets/images/player/night_sky.webp', 0.62, c.builder),
      const SizedBox(width: 6),
      _tile('assets/images/player/dawn.webp', 0.0, c.builder),
      const SizedBox(width: 8),
      SizedBox(
        width: 92,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.ar,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: cream)),
            Text(c.en,
                maxLines: 2,
                style: TextStyle(
                    fontFamily: 'Tajawal', fontSize: 8.5, color: dim)),
          ],
        ),
      ),
    ]);
  }

  Widget _tile(String art, double scrim, Widget Function(bool bright) build) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 108,
        height: 80,
        child: Stack(fit: StackFit.expand, children: [
          Image.asset(art, fit: BoxFit.cover),
          if (scrim > 0)
            DecoratedBox(
                decoration: BoxDecoration(
                    color: const Color(0xFF0A0E14).withValues(alpha: scrim))),
          Center(child: build(scrim == 0)),
        ]),
      ),
    );
  }

  // 1 — seal: a stamped medallion that carries its own ground
  Widget _seal(bool bright) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xE60A0E14),
        border: Border.all(color: gold.withValues(alpha: 0.75)),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('مكية',
            style: TextStyle(
                fontFamily: 'Tajawal', fontSize: 9, color: dim, height: 1.1)),
        Text('١١٠',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: cream,
                height: 1.15)),
        Text('آية',
            style: TextStyle(
                fontFamily: 'Tajawal', fontSize: 8.5, color: dim, height: 1.1)),
      ]),
    );
  }

  // 2 — margin mark: a printed marginal note on a hairline rule
  Widget _margin(bool bright) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 6, 11, 6),
      decoration: BoxDecoration(
        color: const Color(0xCC0A0E14),
        border: Border(
            right: BorderSide(color: gold.withValues(alpha: 0.9), width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('مكية',
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 9, color: dim, height: 1.2)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('١١٠',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: cream,
                      height: 1.1)),
              const SizedBox(width: 4),
              Text('آية',
                  style: TextStyle(
                      fontFamily: 'Tajawal', fontSize: 8.5, color: dim)),
            ],
          ),
        ],
      ),
    );
  }

  // 3 — mihrab: the arch of the prayer niche holds the count
  Widget _mihrab(bool bright) {
    return Container(
      width: 54,
      height: 72,
      decoration: BoxDecoration(
        color: const Color(0xCC0A0E14),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(27),
          topRight: Radius.circular(27),
          bottomLeft: Radius.circular(4),
          bottomRight: Radius.circular(4),
        ),
        border: Border.all(color: gold.withValues(alpha: 0.8)),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('١١٠',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: cream,
                height: 1.1)),
        Text('آية',
            style: TextStyle(
                fontFamily: 'Tajawal', fontSize: 8, color: dim, height: 1.2)),
        Container(
          margin: const EdgeInsets.only(top: 4),
          height: 1,
          width: 22,
          color: gold.withValues(alpha: 0.6),
        ),
        const SizedBox(height: 3),
        Text('مكية',
            style: TextStyle(
                fontFamily: 'Tajawal', fontSize: 8.5, color: cream)),
      ]),
    );
  }

  // 4 — calligraphic: the type word carries the count on its tail
  Widget _calli(bool bright) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: const Color(0xB30A0E14),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Padding(
          padding: const EdgeInsets.only(top: 13),
          child: Text('مكية',
              style: TextStyle(
                  fontFamily: 'NoorTitle',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: cream,
                  height: 1.35)),
        ),
        Positioned(
          top: 0,
          left: 0,
          child: Text('١١٠ آية',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 9,
                  color: dim,
                  height: 1.2)),
        ),
      ]),
    );
  }

  // 5 — rosette: an eight-point star, the number at its heart
  Widget _rosette(bool bright) {
    return SizedBox(
      width: 76,
      height: 76,
      child: CustomPaint(
        painter: _StarPainter(),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('١١٠',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: cream,
                  height: 1.1)),
          Text('مكية',
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 8.5, color: dim, height: 1.2)),
        ]),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = pi / 8 * i - pi / 2;
      final rr = i.isEven ? r : r * 0.74;
      final p = Offset(c.dx + rr * cos(a), c.dy + rr * sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xE60A0E14));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xCCC9A24A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _C {
  final String ar;
  final String en;
  final Widget Function(bool bright) builder;
  _C(this.ar, this.en, this.builder);
}
