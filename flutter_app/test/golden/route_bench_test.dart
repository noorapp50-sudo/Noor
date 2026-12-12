// Route A against route B, measured on the same machine, same page.
//
// A: draw each word from the per-page colour font at its index box.
// B: render the quran.ws word SVG for the page.
//
// Times are wall clock around build+layout+paint of the first frame; memory is
// the process RSS delta across the whole thing, after a settle.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const page = int.fromEnvironment('PAGE', defaultValue: 604);

Future<Map<String, String>> _codes() async {
  final d = jsonDecode(File('/tmp/q$page.json').readAsStringSync()) as Map<String, dynamic>;
  final m = <String, String>{};
  for (final v in d['verses'] as List) {
    for (final w in (v as Map)['words'] as List) {
      final c = w['code_v2'] as String?;
      if (c != null && w['char_type_name'] == 'word') {
        m['${v['verse_key']}:${w['position']}'] = c;
      }
    }
  }
  return m;
}

void main() {
  testWidgets('benchmark page $page', (t) async {
    t.view.physicalSize = const Size(1200, 1900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    final idx = jsonDecode(File('/tmp/qws/quran-svg-elements-hafs-kfgqpc/index/by-page/${page.toString().padLeft(3, '0')}.json')
        .readAsStringSync()) as Map<String, dynamic>;
    final words = (idx['words'] as List).cast<Map<String, dynamic>>();
    final codes = await _codes();
    final svg = File('/tmp/qws/quran-svg-elements-hafs-kfgqpc/pages/${page.toString().padLeft(3, '0')}.svg').readAsStringSync();

    // ---- route A: one glyph run per word, placed by its box
    final t0 = DateTime.now();
    final l = FontLoader('QCFP604')
      ..addFont(Future.value(ByteData.sublistView(File('/tmp/qws/v4-${page == 3 ? '3' : '604'}.ttf').readAsBytesSync())));
    await l.load();
    final fontMs = DateTime.now().difference(t0).inMilliseconds;

    final rss0 = ProcessInfo.currentRss;
    final t1 = DateTime.now();
    await t.pumpWidget(MaterialApp(
      home: ColoredBox(
        color: const Color(0xFFF7F6DE),
        child: CustomPaint(painter: _WordPainter(words, codes, 345, 550)),
      ),
    ));
    await t.pump(const Duration(milliseconds: 1));
    final aMs = DateTime.now().difference(t1).inMilliseconds;
    final rssA = ProcessInfo.currentRss - rss0;
    while (t.takeException() != null) {}

    // ---- route B: the page SVG
    final t2 = DateTime.now();
    await t.pumpWidget(MaterialApp(
      home: ColoredBox(
        color: const Color(0xFFF7F6DE),
        child: SvgPicture.string(svg, fit: BoxFit.contain),
      ),
    ));
    var bMs = 0;
    for (var i = 0; i < 200; i++) {
      await t.pump(const Duration(milliseconds: 10));
      if (DateTime.now().difference(t2).inMilliseconds > 60000) break;
      if (i > 2 && !t.binding.hasScheduledFrame) break;
    }
    bMs = DateTime.now().difference(t2).inMilliseconds;
    final rssB = ProcessInfo.currentRss - rss0;

    // ignore: avoid_print
    print('PROBE font=${fontMs}ms A=${aMs}ms A_rss=${rssA ~/ 1024}KB B=${bMs}ms B_rss=${rssB ~/ 1024}KB svgKB=${svg.length ~/ 1024} words=${words.length}');
    expect(t.takeException(), isNull);
  });
}

class _WordPainter extends CustomPainter {
  final List<Map<String, dynamic>> words;
  final Map<String, String> codes;
  final double vw, vh;
  _WordPainter(this.words, this.codes, this.vw, this.vh);

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / vw;
    final tp = <TextPainter>[];
    for (final w in words) {
      final code = codes[w['word_key']];
      if (code == null) continue;
      final b = (w['box'] as List).cast<num>();
      final p = TextPainter(
        text: TextSpan(
            text: code,
            style: TextStyle(
                fontFamily: 'QCFP604',
                fontSize: (b[3] - b[1]) * k * 0.95,
                height: 1.0,
                color: const Color(0xFF1A1208))),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.add(p);
      p.paint(canvas, Offset(b[2] * k - p.width, b[1] * k));
    }
  }

  @override
  bool shouldRepaint(_WordPainter o) => false;
}
