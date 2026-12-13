import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marker glyphs', (t) async {
    for (final p in [3, 118, 604]) {
      final f = File('/tmp/packroot/qcf/p$p.ttf');
      final l = FontLoader('QCF$p')
        ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await l.load();
    }
    // page 3 marker for 2:6, page 118, page 604
    const codes = {3: 0xFC4C, 118: 0xFC4E, 604: 0xFC45};
    await t.pumpWidget(MaterialApp(
      home: Container(
        color: const Color(0xFFFFFDF7),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          for (final p in [3, 118, 604])
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final c in [
                codes[p]! == 0 ? 0 : codes[p]!,
              ])
                Text(String.fromCharCode(c),
                    style: TextStyle(fontFamily: 'QCF$p', fontSize: 120, color: const Color(0xFF241B13))),
            ]),
        ]),
      ),
    ));
    await t.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('/tmp/glyph_probe.png'));
  });
}
