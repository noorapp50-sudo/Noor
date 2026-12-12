// Does the page font's COLR colour actually reach the screen? Renders one
// printed line in the v2 face and the same line in the v4 colour face, at the
// print's size, and captures both.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> load(String fam, String path) async {
  final l = FontLoader(fam)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await l.load();
}

void main() {
  setUpAll(() async {
    await load('QCFV2', '/tmp/qfonts/p604-v2.ttf');
    await load('QCFV4', '/tmp/qfonts/p604-v4.ttf');
  });
  testWidgets('colour faces', (t) async {
    t.view.physicalSize = const Size(760, 260);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    const l3 = '\u{FC41}\u{FC42}\u{FC43}\u{FC44}\u{FC45}\u{FC46}\u{FC47}\u{FC48}\u{FC49}\u{FC4A}\u{FC4B}\u{FC4C}\u{FC4D}';
    const l7 = '\u{FC54}\u{FC55}\u{FC56}\u{FC57}\u{FC58}\u{FC59}\u{FC5A}\u{FC5B}\u{FC5C}\u{FC5D}\u{FC5E}\u{FC5F}';
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ColoredBox(
          color: const Color(0xFFF7F6DE),
          child: Column(children: [
            const SizedBox(height: 10),
            Text(l3, style: const TextStyle(fontFamily: 'QCFV2', fontSize: 48.6, height: 1.4, color: Color(0xFF1A1208))),
            Text(l3, style: const TextStyle(fontFamily: 'QCFV4', fontSize: 48.6, height: 1.4, color: Color(0xFF1A1208))),
            Text(l7, style: const TextStyle(fontFamily: 'QCFV4', fontSize: 48.6, height: 1.4, color: Color(0xFF1A1208))),
          ]),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/qcf_colour.png'));
  });
}
