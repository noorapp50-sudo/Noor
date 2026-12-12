import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A page of the KFGQPC 1441 mushaf, drawn from the material quran.ws
/// publishes: every word is one glyph run from the page's own font, placed in
/// the box that page's index gives it. Nothing here is measured by hand and
/// nothing is laid out by Flutter: the boxes come from the index, the glyphs
/// from the page font, and the page is the 345 x 550 plate scaled to the
/// screen.
class MushafPlate extends StatefulWidget {
  final int page;
  final String? initialWord;
  final String? initialAyah;
  final void Function(String wordKey)? onWord;
  const MushafPlate({
    super.key,
    required this.page,
    this.initialWord,
    this.initialAyah,
    this.onWord,
  });

  @override
  State<MushafPlate> createState() => _MushafPlateState();
}

class _MushafPlateState extends State<MushafPlate> {
  Map<String, dynamic>? _data;
  double _size = 12;
  String? _word, _ayah;
  final _families = <int, String>{};

  String get _family => 'QCFP${widget.page}';

  @override
  void initState() {
    super.initState();
    _word = widget.initialWord;
    _ayah = widget.initialAyah;
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle
        .loadString('assets/mushaf/${widget.page.toString().padLeft(3, '0')}.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    if (!_families.containsKey(widget.page)) {
      final loader = FontLoader(_family);
      final b = await rootBundle
          .load('assets/fonts/qcf2/p${widget.page}.ttf');
      loader.addFont(Future.value(b));
      await loader.load();
      _families[widget.page] = _family;
    }
    // One size for the whole page, taken from the boxes themselves: each word
    // says how wide it should be, and the page's size is the middle of those.
    final words = (data['words'] as List).cast<Map<String, dynamic>>();
    final ratios = <double>[];
    for (final w in words) {
      final b = (w['b'] as List).cast<num>();
      final tp = TextPainter(
        text: TextSpan(
            text: w['c'] as String,
            style: TextStyle(fontFamily: _family, fontSize: 100, height: 1.0)),
        textDirection: TextDirection.rtl,
      )..layout();
      final inkR = _inkOf(tp);
      if (inkR != null && inkR.width > 0) ratios.add(100 * (b[2] - b[0]) / inkR.width);
    }
    ratios.sort();
    if (!mounted) return;
    setState(() {
      _data = data;
      _size = ratios[ratios.length ~/ 2];
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return ColoredBox(
      color: const Color(0xFFF7F6DE),
      child: data == null
          ? const Center(child: SizedBox(width: 20, height: 20))
          : LayoutBuilder(builder: (ctx, c) {
              final vw = (data['vw'] as num).toDouble();
              final vh = (data['vh'] as num).toDouble();
              final k = c.maxWidth / vw;
              void pick(Offset local) {
                for (final w in (data['words'] as List).cast<Map<String, dynamic>>()) {
                  final b = (w['b'] as List).cast<num>();
                  final r = Rect.fromLTRB(b[0] * k, b[1] * k, b[2] * k, b[3] * k);
                  if (r.contains(local)) {
                    setState(() => _word = w['k'] as String);
                    widget.onWord?.call(w['k'] as String);
                    return;
                  }
                }
                setState(() => _word = null);
              }

              void pickAyah(Offset local) {
                for (final w in (data['words'] as List).cast<Map<String, dynamic>>()) {
                  final b = (w['b'] as List).cast<num>();
                  final r = Rect.fromLTRB(b[0] * k, b[1] * k, b[2] * k, b[3] * k);
                  if (r.contains(local)) {
                    setState(() => _ayah = w['a'] as String);
                    return;
                  }
                }
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => pick(d.localPosition),
                onLongPressStart: (d) => pickAyah(d.localPosition),
                child: CustomPaint(
                  size: Size(c.maxWidth, vh * k),
                  painter: _PlatePainter(
                    data: data,
                    family: _family,
                    size: _size,
                    word: _word,
                    ayah: _ayah,
                    ink: const Color(0xFF1A1208),
                    accent: const Color(0xFFD9A94A),
                  ),
                ),
              );
            }),
    );
  }
}

class _PlatePainter extends CustomPainter {
  final Map<String, dynamic> data;
  final String family;
  final double size;
  final String? word, ayah;
  final Color ink, accent;
  _PlatePainter({
    required this.data,
    required this.family,
    required this.size,
    required this.word,
    required this.ayah,
    required this.ink,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / (data['vw'] as num).toDouble();
    final words = (data['words'] as List).cast<Map<String, dynamic>>();

    // the ayah that is lit, as one block: every word of it plus its marker
    if (ayah != null) {
      final rects = <Rect>[];
      for (final w in words) {
        if (w['a'] != ayah) continue;
        final b = (w['b'] as List).cast<num>();
        rects.add(Rect.fromLTRB(b[0] * k, b[1] * k, b[2] * k, b[3] * k));
      }
      for (final m in (data['markers'] as List).cast<Map<String, dynamic>>()) {
        if (m['a'] != ayah) continue;
        final b = (m['b'] as List).cast<num>();
        final mb = _markerBox(b, k);
        rects.add(mb);
      }
      // one block per line, so an ayah reads as a single lit passage
      final byLine = <double, Rect>{};
      for (final r in rects) {
        final key = r.top.roundToDouble();
        byLine[key] = byLine.containsKey(key) ? byLine[key]!.expandToInclude(r) : r;
      }
      for (final r in byLine.values) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(r.inflate(1.6), const Radius.circular(4)),
          Paint()..color = accent.withValues(alpha: 0.32),
        );
      }
    }

    for (final w in words) {
      final b = (w['b'] as List).cast<num>();
      final tp = TextPainter(
        text: TextSpan(
            text: w['c'] as String,
            style: TextStyle(fontFamily: family, fontSize: size * k, height: 1.0, color: ink)),
        textDirection: TextDirection.rtl,
      )..layout();
      final inkR = _inkOf(tp);
      if (inkR == null) continue;
      tp.paint(canvas, Offset(b[2] * k - inkR.right, b[1] * k - inkR.top));
      if (w['k'] == word) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(b[0] * k, b[1] * k, b[2] * k, b[3] * k).inflate(1.2),
              const Radius.circular(3)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = accent,
        );
      }
    }

    // the ayah markers: the page font's own glyph, in the print's two inks
    for (final m in (data['markers'] as List).cast<Map<String, dynamic>>()) {
      final b = (m['b'] as List).cast<num>();
      final mb = _markerBox(b, k);
      final tp = TextPainter(
        text: TextSpan(
            text: m['c'] as String,
            style: TextStyle(fontFamily: family, fontSize: mb.width * 0.95, height: 1.0, color: accent)),
        textDirection: TextDirection.rtl,
      )..layout();
      final inkR = _inkOf(tp);
      if (inkR == null) continue;
      tp.paint(canvas, Offset(mb.right - inkR.right, mb.center.dy - inkR.height / 2 - inkR.top));
    }
  }

  /// Where an ayah marker sits: in the gap to the left of the ayah's last word
  /// (the line runs right to left), one word-height square.
  Rect _markerBox(List<num> b, double k) {
    final h = (b[3] - b[1]) * k;
    final left = b[0] * k - h * 1.05;
    return Rect.fromLTWH(left, b[1] * k, h, h);
  }

  @override
  bool shouldRepaint(_PlatePainter o) =>
      o.word != word || o.ayah != ayah || o.size != size || o.data != data;
}

/// The glyphs' own ink inside a laid-out run: what the index's box measures.
Rect? _inkOf(TextPainter tp) {
  final text = tp.text?.toPlainText() ?? '';
  if (text.isEmpty) return null;
  final boxes =
      tp.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: text.length));
  if (boxes.isEmpty) return null;
  var r = boxes.first.toRect();
  for (final b in boxes.skip(1)) {
    r = r.expandToInclude(b.toRect());
  }
  return r;
}
