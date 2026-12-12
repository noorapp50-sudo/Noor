// The plate rendered at exactly the print's plate box, for the overlay.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noor_flutter/mushaf_plate.dart';

Future<void> _fonts() async {
  for (final e in {
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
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
  const page = int.fromEnvironment('PAGE', defaultValue: 3);
  setUpAll(_fonts);
  testWidgets('plate $page at print scale', (t) async {
    t.view.physicalSize = const Size(2691, 4290);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MushafPlate(page: page),
      ),
    ));
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_plate/print-$page.png'));
  });
}
