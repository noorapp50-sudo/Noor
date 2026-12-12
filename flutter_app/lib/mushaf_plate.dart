import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A page of the KFGQPC 1441 mushaf, drawn from the material quran.ws
/// publishes: every word is one glyph run from the page's own font, placed in
/// the box that page's index gives it. Nothing here is measured by hand and
/// nothing is laid out by Flutter: the boxes come from the index, the glyphs
/// from the page font, and the page is the 345 x 550 plate scaled to the
/// screen.
class MushafPlate extends StatefulWidget {
  final int page;
  final String? initialAyah;
  final void Function(String ayahKey)? onAyah;
  const MushafPlate({
    super.key,
    required this.page,
    this.initialAyah,
    this.onAyah,
  });

  /// Search resolves a word to its ayah; the page then opens on that ayah.
  /// The per-word index is the search layer, not a tap target.
  static Future<String?> ayahOfWord(int page, String wordKey) async {
    final raw = await rootBundle
        .loadString('assets/mushaf/${page.toString().padLeft(3, '0')}.json');
    final d = jsonDecode(raw) as Map<String, dynamic>;
    for (final w in (d['words'] as List).cast<Map<String, dynamic>>()) {
      if (w['k'] == wordKey) return w['a'] as String;
    }
    return null;
  }

  @override
  State<MushafPlate> createState() => _MushafPlateState();
}

class _MushafPlateState extends State<MushafPlate> {
  Map<String, dynamic>? _data;
  double _size = 12;
  String? _ayah;
  final _families = <int, String>{};

  String get _family => 'QCFP${widget.page}';

  @override
  void initState() {
    super.initState();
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
      color: const Color(0xFFFFFFFF),
      child: data == null
          ? const Center(child: SizedBox(width: 20, height: 20))
          : LayoutBuilder(builder: (ctx, c) {
              final vw = (data['vw'] as num).toDouble();
              final vh = (data['vh'] as num).toDouble();
              final k = c.maxWidth / vw;
              // A tap anywhere on an ayah selects that ayah: the hit test runs
              // on the word boxes because they are what the index gives us,
              // but the thing selected is always the whole ayah.
              void pickAyah(Offset local) {
                for (final w in (data['words'] as List).cast<Map<String, dynamic>>()) {
                  final b = (w['b'] as List).cast<num>();
                  final r = Rect.fromLTRB(b[0] * k, b[1] * k, b[2] * k, b[3] * k);
                  if (r.contains(local)) {
                    setState(() => _ayah = w['a'] as String);
                    widget.onAyah?.call(w['a'] as String);
                    return;
                  }
                }
                setState(() => _ayah = null);
                widget.onAyah?.call('');
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => pickAyah(d.localPosition),
                child: SizedBox(
                  width: c.maxWidth,
                  height: vh * k,
                  child: Stack(children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PlatePainter(
                          data: data,
                          family: _family,
                          size: _size,
                          ayah: _ayah,
                          ink: const Color(0xFF1A1208),
                          accent: const Color(0xFFD9A94A),
                        ),
                      ),
                    ),
                    // The printed rosette: quran.ws's own ornament outline,
                    // filled with the plate's violet crown and gold base, with
                    // the ayah number set inside it.
                    for (final m in (data['markers'] as List).cast<Map<String, dynamic>>())
                      Positioned(
                        left: (m['x'] as num) * k - 13.2 * k / 2,
                        top: (m['y'] as num) * k - 17.0 * k / 2,
                        width: 13.2 * k,
                        height: 17.0 * k,
                        child: IgnorePointer(
                          child: Stack(fit: StackFit.expand, children: [
                            SvgPicture.asset('assets/mushaf/rosette.svg', fit: BoxFit.fill),
                            Center(
                              child: Padding(
                                padding: EdgeInsets.only(top: 2.2 * k),
                                child: Text(
                                  '${m['n']}'.split('').map((c) => String.fromCharCode(0x0660 + int.parse(c))).join(),
                                  style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 6.4 * k,
                                      height: 1.0,
                                      color: const Color(0xFF1A1208)),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                  ]),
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
  final String? ayah;
  final Color ink, accent;
  _PlatePainter({
    required this.data,
    required this.family,
    required this.size,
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
      // One band per line: the ayah's word boxes are unioned, so the selection
      // reads as a passage, never as words with gaps between them. The marker
      // is pulled inside the band it sits on.
      final byLine = <int, Rect>{};
      for (final w in words) {
        if (w['a'] != ayah) continue;
        final b = (w['b'] as List).cast<num>();
        final r = Rect.fromLTRB(b[0] * k, b[1] * k, b[2] * k, b[3] * k);
        final ln = w['l'] as int;
        byLine[ln] = byLine.containsKey(ln) ? byLine[ln]!.expandToInclude(r) : r;
      }
      for (final m in (data['markers'] as List).cast<Map<String, dynamic>>()) {
        if (m['a'] != ayah) continue;
        final mb = _rosetteRect(m, k);
        for (final ln in byLine.keys.toList()) {
          final band = byLine[ln]!;
          if (mb.center.dy > band.top - 8 && mb.center.dy < band.bottom + 8) {
            byLine[ln] = band.expandToInclude(mb);
          }
        }
      }
      for (final r in byLine.values) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(r.inflate(2.0), const Radius.circular(5)),
          Paint()..color = accent.withValues(alpha: 0.34),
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
    }

  }

  /// The printed rosette's own box, centred where the plate puts it.
  Rect _rosetteRect(Map<String, dynamic> m, double k) {
    final w = 13.2 * k, h = 17.0 * k;
    return Rect.fromLTWH((m['x'] as num) * k - w / 2, (m['y'] as num) * k - h / 2, w, h);
  }

  @override
  bool shouldRepaint(_PlatePainter o) =>
      o.ayah != ayah || o.size != size || o.data != data;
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
