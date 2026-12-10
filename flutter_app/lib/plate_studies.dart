import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';
import 'ui_kit.dart';

/// Three candidate treatments for the player's cover plate. Nothing here is
/// wired into the app yet: these are studies to choose from.
class PlateStudy extends StatelessWidget {
  final int variant; // 1 ornament, 2 type, 3 image
  final String surahName;
  final int surahNumber;
  const PlateStudy(
      {super.key,
      required this.variant,
      this.surahName = 'الكهف',
      this.surahNumber = 18});

  static const _ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  static String ar(Object v) => '$v'.split('').map((c) {
        final i = int.tryParse(c);
        return i == null ? c : _ar[i];
      }).join();

  @override
  Widget build(BuildContext context) {
    final dark = NoorTheme.current.dark;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: NoorColors.bg,
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 300,
            height: 300,
            child: variant == 1
                ? _ornament(dark)
                : variant == 2
                    ? _type(dark)
                    : _image(dark),
          ),
          const SizedBox(height: 22),
          Text('سورة $surahName',
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 26,
                  height: 1.4,
                  fontWeight: FontWeight.bold,
                  color: NoorColors.fg)),
          const SizedBox(height: 4),
          Text('مشاري راشد العفاسي',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 13,
                  color: NoorColors.mutedFg)),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------- 1 ornament
  Widget _ornament(bool dark) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            NoorColors.accentSoft.withValues(alpha: dark ? 0.16 : 0.30),
            NoorColors.card,
          ],
        ),
        border: Border.all(color: NoorColors.accent.withValues(alpha: 0.35)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _GirihPainter())),
          Center(
            child: Container(
              width: 132,
              height: 132,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: NoorColors.bg.withValues(alpha: 0.55),
                border: Border.all(
                    color: NoorColors.accent.withValues(alpha: 0.65),
                    width: 1.4),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(ar(surahNumber),
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 40,
                        height: 1.35,
                        fontWeight: FontWeight.bold,
                        color: kGold)),
                Text('سورة',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10,
                        letterSpacing: 3,
                        color: NoorColors.mutedFg)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  // -------------------------------------------------------------------- 2 type
  Widget _type(bool dark) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: NoorColors.card,
        border: Border.all(color: NoorColors.accent.withValues(alpha: 0.22)),
      ),
      child: Stack(children: [
        Positioned.fill(
            child: Padding(
          padding: const EdgeInsets.all(14),
          child: CustomPaint(painter: _CornerTicksPainter()),
        )),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('سورة',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    letterSpacing: 6,
                    color: NoorColors.mutedFg)),
            const SizedBox(height: 6),
            Text(surahName,
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 62,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                    color: kGold)),
            const SizedBox(height: 6),
            Container(width: 46, height: 1, color: NoorColors.accent.withValues(alpha: 0.5)),
            const SizedBox(height: 8),
            Text('الجزء ${ar(15)}',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    color: NoorColors.mutedFg)),
          ]),
        ),
        Positioned(
          left: 16,
          bottom: 16,
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: NoorColors.accent.withValues(alpha: 0.5)),
            ),
            child: Text(ar(surahNumber),
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: NoorColors.accent)),
          ),
        ),
      ]),
    );
  }

  // ------------------------------------------------------------------- 3 image
  Widget _image(bool dark) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
              color: NoorColors.accent.withValues(alpha: 0.18),
              blurRadius: 30,
              offset: const Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/bg/bg1.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  NoorColors.bg.withValues(alpha: dark ? 0.30 : 0.05),
                  NoorColors.bg.withValues(alpha: dark ? 0.88 : 0.55),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                    color: NoorColors.accent.withValues(alpha: 0.45)),
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.55),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: NoorColors.bg.withValues(alpha: 0.55),
                  border: Border.all(
                      color: NoorColors.accent.withValues(alpha: 0.55)),
                ),
                child: Text('سورة ${surahName}',
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: NoorColors.fg)),
              ),
              const SizedBox(height: 10),
              Text('${ar(surahNumber)} • مكية',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 11.5,
                      letterSpacing: 1,
                      color: NoorColors.fg.withValues(alpha: 0.85))),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Eight-fold girih: two squares, an octagon ring, and interlaced stars.
class _GirihPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    final gold = NoorColors.accent;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = gold.withValues(alpha: 0.30);
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = gold.withValues(alpha: 0.16);

    // octagon ring
    Path poly(int n, double rad, double rot) {
      final p = Path();
      for (var i = 0; i < n; i++) {
        final a = rot + i * 2 * pi / n;
        final o = Offset(cos(a), sin(a)) * rad + c;
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p..close();
    }

    canvas.drawPath(poly(8, r * 0.94, pi / 8), line);
    canvas.drawPath(poly(8, r * 0.70, pi / 8), faint);

    // two squares, rotated 45 degrees apart: the classic eight-point star
    canvas.drawPath(poly(4, r * 0.78, 0), line);
    canvas.drawPath(poly(4, r * 0.78, pi / 4), line);

    // interlaced small stars at the diagonals
    for (var i = 0; i < 8; i++) {
      final a = pi / 8 + i * pi / 4;
      final o = Offset(cos(a), sin(a)) * (r * 0.86) + c;
      canvas.drawPath(
          poly(4, r * 0.085, a).shift(Offset.zero)..addOval(
              Rect.fromCircle(center: o, radius: r * 0.085)),
          faint);
    }

    // radial spokes
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      canvas.drawLine(
          Offset(cos(a), sin(a)) * (r * 0.30) + c,
          Offset(cos(a), sin(a)) * (r * 0.66) + c,
          faint);
    }
  }

  @override
  bool shouldRepaint(_GirihPainter o) => false;
}

/// Hairline frame with four corner ticks, for the type-led plate.
class _CornerTicksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = NoorColors.accent.withValues(alpha: 0.35);
    final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, s.width, s.height), const Radius.circular(16));
    canvas.drawRRect(r, p);
    const t = 14.0;
    final w = s.width, h = s.height;
    final corners = [
      [Offset(0, t), Offset(0, 0), Offset(t, 0)],
      [Offset(w - t, 0), Offset(w, 0), Offset(w, t)],
      [Offset(0, h - t), Offset(0, h), Offset(t, h)],
      [Offset(w - t, h), Offset(w, h), Offset(w, h - t)],
    ];
    for (final c in corners) {
      final path = Path()
        ..moveTo(c[0].dx, c[0].dy)
        ..lineTo(c[1].dx, c[1].dy)
        ..lineTo(c[2].dx, c[2].dy);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_CornerTicksPainter o) => false;
}
