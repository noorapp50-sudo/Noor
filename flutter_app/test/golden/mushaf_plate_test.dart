// Route A, page 3: one glyph run per word at the index's own box, with a word
// selected and an ayah lit.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noor_flutter/mushaf_plate.dart';

Future<void> _fonts() async {
  for (final e in {
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'Tajawal': ['assets/fonts/IBMPlexSansArabic-Regular.ttf'],
  }.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (f.existsSync()) l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  setUpAll(_fonts);
  testWidgets('plate page 3', (t) async {
    t.view.physicalSize = const Size(1000, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MushafPlate(page: const int.fromEnvironment('PAGE', defaultValue: 3), initialAyah: const String.fromEnvironment('AYAH', defaultValue: '2:7')),
      ),
    ));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_plate/p${const int.fromEnvironment('PAGE', defaultValue: 3)}.png'));
  });
}
