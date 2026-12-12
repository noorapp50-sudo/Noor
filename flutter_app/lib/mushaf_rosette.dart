import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The printed ayah rosette, in one place.
///
/// This file is the only definition of the marker's shape. Every number below
/// is a fraction of the font size, measured off the print scan of page 604:
/// the ring's outer radius 0.481 and inner 0.392, the wings 0.885 wide and
/// 0.42 tall centred 0.36 above and below, the numeral 0.56, the whole rosette
/// centred 0.51 em from the word's left edge. The page fonts carry a different
/// marker (a plain circle with a small crown), so this shape is drawn and the
/// font's own marker is covered with the paper first.
///
/// When the print's rosette arrives at higher resolution, replace the shapes in
/// [_RosettePainter.paint] with its outlines and leave the rest of the app
/// alone: this is the only file that knows what a marker looks like.
/// The print's ayah rosette, in the print's two inks, drawn once from the
/// print's own measurements. The page font's marker is not this shape - it
/// draws a plain circle with a small crown - so the print's rosette is traced
/// here as a vector at the glyph's own advance: gold wings above and below, a
/// green ring, the numeral inside. The font's circle is covered by the paper
/// first, so only one rosette is ever visible.
class MushafRosette extends StatelessWidget {
  final int number;
  final double size;
  final Color gold, green, ink, paper;
  final String fontFamily;
  const MushafRosette({
    required this.number,
    required this.size,
    required this.gold,
    required this.green,
    required this.ink,
    required this.paper,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _RosettePainter(
          number: number,
          size: size,
          gold: gold,
          green: green,
          ink: ink,
          paper: paper,
          fontFamily: fontFamily,
        ),
      );
}

class _RosettePainter extends CustomPainter {
  final int number;
  final double size;
  final Color gold, green, ink, paper;
  final String fontFamily;
  _RosettePainter({
    required this.number,
    required this.size,
    required this.gold,
    required this.green,
    required this.ink,
    required this.paper,
    required this.fontFamily,
  });

  @override
  void paint(Canvas canvas, Size s) {
    // Every number below is a fraction of the font size, read off the print:
    // the ring's outer radius 0.481 and inner 0.370, the wings 0.885 wide and
    // 0.370 tall centred 0.379 above and below, the whole rosette centred
    // 0.51 em from the word's left edge.
    final c = Offset(size * 0.51, s.height * 0.5);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    double e(double v) => v * size;

    // The font's own marker sits under this and must not show.
    canvas.drawRect(
        Rect.fromLTRB(-e(0.53), -e(0.70), e(0.53), e(0.70)),
        Paint()..color = paper);

    // the green ring
    final ring = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: e(0.481))),
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: e(0.392))),
    );
    canvas.drawPath(ring, Paint()..color = green);

    // the two gold wings, mirrored about the ring's centre
    Path wing(double dir) => Path()
      ..moveTo(0, dir * -e(0.210))
      ..cubicTo(e(0.12), dir * -e(0.190), e(0.22), dir * -e(0.130), e(0.443), dir * -e(0.075))
      ..cubicTo(e(0.30), dir * -e(0.055), e(0.18), dir * -e(0.030), 0, dir * -e(0.030))
      ..cubicTo(-e(0.18), dir * -e(0.030), -e(0.30), dir * -e(0.055), -e(0.443), dir * -e(0.075))
      ..cubicTo(-e(0.22), dir * -e(0.130), -e(0.12), dir * -e(0.190), 0, dir * -e(0.210))
      ..close();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, e(0.026))
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    for (final dir in [1.0, -1.0]) {
      canvas.save();
      canvas.translate(0, dir * -e(0.360));
      canvas.scale(1, dir);
      final w = wing(1.0);
      canvas.drawPath(w, Paint()..color = gold);
      canvas.drawPath(w, edge);
      // the small dark bead and its two strokes
      canvas.drawCircle(Offset(0, -e(0.095)), e(0.028), Paint()..color = ink);
      canvas.drawLine(Offset(-e(0.19), -e(0.095)), Offset(-e(0.07), -e(0.095)),
          Paint()..strokeWidth = math.max(0.6, e(0.018))..color = ink);
      canvas.drawLine(Offset(e(0.07), -e(0.095)), Offset(e(0.19), -e(0.095)),
          Paint()..strokeWidth = math.max(0.6, e(0.018))..color = ink);
      canvas.restore();
    }

    // the numeral, in the page font's own digits
    final num = number.toString().split('').map((d) => String.fromCharCode(0x0660 + int.parse(d))).join();
    final tp = TextPainter(
      text: TextSpan(
          text: num,
          style: TextStyle(fontFamily: 'Amiri', fontSize: e(0.56), color: ink, height: 1.0)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RosettePainter o) =>
      o.size != size || o.number != number || o.gold != gold || o.green != green || o.ink != ink;
}
