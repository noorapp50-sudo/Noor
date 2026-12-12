import 'dart:convert';
import 'dart:ui' as ui;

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
  Map<String, dynamic>? _mindex;
  final _markerImages = <String, ui.Image>{};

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
    Map<String, dynamic>? mi;
    try {
      mi = jsonDecode(await rootBundle.loadString('assets/mushaf/markers/index.json'))
          as Map<String, dynamic>;
    } catch (_) {}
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
    // The page size is the one that makes the page's total word ink match the
    // print's total word ink. The median word alone leaves long words short,
    // and the slack shows up in the spaces between words. One size for the
    // whole page, no per-word stretching.
    var sumBox = 0.0, sumInk = 0.0;
    for (final w in words) {
      final b = (w['b'] as List).cast<num>();
      final tp = TextPainter(
        text: TextSpan(
            text: w['c'] as String,
            style: TextStyle(fontFamily: _family, fontSize: 100, height: 1.0)),
        textDirection: TextDirection.rtl,
      )..layout();
      final r = _inkOf(tp);
      if (r == null || r.width <= 0) continue;
      sumBox += (b[2] - b[0]);
      sumInk += r.width;
    }
    final bySum = sumInk > 0 ? 100 * sumBox / sumInk : ratios[ratios.length ~/ 2];
    if (!mounted) return;
    setState(() {
      _data = data;
      _mindex = mi;
      _size = bySum;
    });
  }

  /// The print's own medallion, lifted as a crop with its numeral in it: the
  /// size is the print's size, and the paper inside the crop is the same white
  /// the plate paints, so the crop has no edge.
  Widget _medallion(Map<String, dynamic> m, double k) {
    final n = '${m['n']}';
    final e = (_mindex?[n] as Map?)?.cast<String, dynamic>();
    if (e == null) return const SizedBox.shrink();
    final w = (e['w'] as num).toDouble() * k;
    final h = (e['h'] as num).toDouble() * k;
    final cx = ((m['x'] as num).toDouble() + (e['dx'] as num).toDouble()) * k;
    final cy = ((m['y'] as num).toDouble() + (e['dy'] as num).toDouble()) * k;
    return Positioned(
      left: cx - w / 2,
      top: cy - h / 2,
      width: w,
      height: h,
      child: IgnorePointer(
        child: Image.asset('assets/mushaf/markers/$n.webp', fit: BoxFit.fill),
      ),
    );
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
                          images: _markerImages,
                          mindex: _mindex,
                          ink: const Color(0xFF1A1208),
                          accent: const Color(0xFFD9A94A),
                        ),
                      ),
                    ),
                    // The print's own medallion, lifted whole with its numeral.
                    for (final m in (data['markers'] as List).cast<Map<String, dynamic>>())
                      _medallion(m, k),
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
  final Map<String, ui.Image> images;
  final Map<String, dynamic>? mindex;
  final Color ink, accent;
  _PlatePainter({
    required this.data,
    required this.family,
    required this.size,
    required this.ayah,
    required this.images,
    required this.mindex,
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

    // One baseline per line. Every word on a line shares it: a word is placed
    // by its own advance from the index's x, and only its vertical position is
    // taken from the line, never from its own ink box. Aligning each word's ink
    // top to its box instead makes words with tall letters ride up and words
    // with only low letters sink, which is what the print does not do.
    final lines = <int, List<Map<String, dynamic>>>{};
    for (final w in words) {
      lines.putIfAbsent(w['l'] as int, () => []).add(w);
    }
    for (final entry in lines.entries) {
      final laid = <Map<String, dynamic>>[];
      for (final w in entry.value) {
        final b = (w['b'] as List).cast<num>();
        final general = const String.fromEnvironment('GENERAL');
        final tp = TextPainter(
          text: TextSpan(
              text: general.isNotEmpty
                  ? (w['t'] as String? ?? w['c'] as String)
                  : w['c'] as String,
              style: TextStyle(
                  fontFamily: general.isNotEmpty ? 'Amiri' : family,
                  fontSize: size * k,
                  height: 1.0,
                  color: ink)),
          textDirection: TextDirection.rtl,
        )..layout();
        final inkR = _inkOf(tp);
        if (inkR == null) continue;
        final ascent = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
        // Where the baseline would sit if this word's ink bottom met its box
        // bottom. The line's baseline is the middle of those estimates.
        // Horizontal fit: the print's ink fills its index box (measured pad
        // right 0.1 px, pad left 8 px), so the word is drawn at the box's own
        // width. Vertical is untouched: one scale, one baseline per line.
        // Horizontal fit only, and only where the run is short of its box:
        // the print fills the box (measured pad right 0.1 px), our font's
        // advances come out a couple of percent tight on long words and the
        // slack otherwise lands in the space between words. Clamped, so a bad
        // box can never blow a word up.
        final sx = 1.0;
        laid.add({
          'tp': tp,
          'inkR': inkR,
          'sx': sx,
          'x': b[2] * k - sx * inkR.right,
          'ascent': ascent,
          'est': b[3] * k - inkR.bottom + ascent,
        });
      }
      if (laid.isEmpty) continue;
      final ests = laid.map((e) => e['est'] as double).toList()..sort();
      final baseline = ests[ests.length ~/ 2];
      for (final e in laid) {
        final sx = e['sx'] as double;
        final tp = e['tp'] as TextPainter;
        final y = baseline - (e['ascent'] as double);
        if ((sx - 1.0).abs() < 0.005) {
          tp.paint(canvas, Offset(e['x'] as double, y));
          continue;
        }
        canvas.save();
        canvas.translate(e['x'] as double, y);
        canvas.scale(sx, 1.0);
        tp.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
    if (!const bool.fromEnvironment('NOMARK')) _drawMedallions(canvas, k);

  }

  /// The print's own medallion, at the print's own size, where the print puts
  /// it. The crop carries its paper, which is the same white the plate paints.
  void _drawMedallions(Canvas canvas, double k) {
    for (final m in (data['markers'] as List).cast<Map<String, dynamic>>()) {
      final code = m['c'] as String?;
      if (code == null) continue;
      final ms = (data['ms'] as num?)?.toDouble() ?? 1.0;
      final tp = TextPainter(
        text: TextSpan(
            text: code,
            style: TextStyle(
                fontFamily: family, fontSize: size * k * ms, height: 1.0, color: ink)),
        textDirection: TextDirection.rtl,
      )..layout();
      final r = _inkOf(tp);
      if (r == null) continue;
      // The print's medallion sits 29.5 px higher and 20 px further right than
      // the glyph's own placement on the line, measured on page 3.
      final cx = (m['x'] as num).toDouble() * k;
      final cy = (m['y'] as num).toDouble() * k;
      tp.paint(canvas, Offset(cx - (r.left + r.right) / 2, cy - (r.top + r.bottom) / 2));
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
