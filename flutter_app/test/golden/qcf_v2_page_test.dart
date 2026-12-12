// Page 604 exactly as quran.com's own material gives it: their v2 page font,
// their line grouping from the API, their glyph codes. Nothing measured, no
// spacing rules, no drawn marker, no colour work.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _lines = <String>[
        '',
        '',
        '\u{FC41}\u{FC42}\u{FC43}\u{FC44}\u{FC45}\u{FC46}\u{FC47}\u{FC48}\u{FC49}\u{FC4A}\u{FC4B}\u{FC4C}\u{FC4D}',
        '\u{FC4E}\u{FC4F}\u{FC50}\u{FC51}\u{FC52}\u{FC53}',
        '',
        '',
        '\u{FC54}\u{FC55}\u{FC56}\u{FC57}\u{FC58}\u{FC59}\u{FC5A}\u{FC5B}\u{FC5C}\u{FC5D}\u{FC5E}\u{FC5F}',
        '\u{FC60}\u{FC61}\u{FC62}\u{FC63}\u{FC64}\u{FC65}\u{FC66}\u{FC67}\u{FC68}\u{FC69}',
        '\u{FC6A}\u{FC6B}\u{FC6C}\u{FC6D}\u{FC6E}\u{FC6F}',
        '',
        '',
        '\u{FC70}\u{FC71}\u{FC72}\u{FC73}\u{FC74}\u{FC75}\u{FC76}\u{FC77}\u{FC78}',
        '\u{FC79}\u{FC7A}\u{FC7B}\u{FC7C}\u{FC7D}\u{FC7E}\u{FC7F}\u{FC80}',
        '\u{FC81}\u{FC82}\u{FC83}\u{FC84}\u{FC85}',
        '\u{FC86}\u{FC87}\u{FC88}\u{FC89}',
];

void main() {
  // The size that makes line 3 exactly the print's own ink width (666 px).
  const size = 44.25;
  testWidgets('quran.com v2 page 604, one line at a time', (t) async {
    final l = FontLoader('QCFV2')
      ..addFont(Future.value(ByteData.sublistView(File('/tmp/qfonts/p604-v2.ttf').readAsBytesSync())));
    await l.load();
    t.view.physicalSize = const Size(1000, 1449);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    for (var i = 0; i < _lines.length; i++) {
      if (_lines[i].isEmpty) continue;
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ColoredBox(
            color: Colors.white,
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(_lines[i],
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontFamily: 'QCFV2', fontSize: size, height: 1.0, color: Color(0xFF1A1208))),
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 50));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/qcf_v2_lines/line${i + 1}.png'));
    }
    // the whole page at the same size, for the side-by-side
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ColoredBox(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in _lines)
                  SizedBox(
                    height: size * 1.35,
                    child: s.isEmpty
                        ? const SizedBox()
                        : Text(s,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(fontFamily: 'QCFV2', fontSize: size, height: 1.0, color: Color(0xFF1A1208))),
                  ),
              ],
            ),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/qcf_v2_page604_666.png'));
  });
}
