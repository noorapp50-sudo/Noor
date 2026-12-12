// Route A, page 3: one glyph run per word at the index's own box, with a word
// selected and an ayah lit.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noor_flutter/mushaf_plate.dart';

void main() {
  testWidgets('plate page 3', (t) async {
    t.view.physicalSize = const Size(1000, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MushafPlate(page: 3, initialWord: '2:7:4', initialAyah: '2:7'),
      ),
    ));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_plate/p3.png'));
  });
}
