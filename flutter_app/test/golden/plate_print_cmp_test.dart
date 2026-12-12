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
    const w = int.fromEnvironment('W', defaultValue: 2691);
    const h = int.fromEnvironment('H', defaultValue: 4290);
    t.view.physicalSize = Size(w.toDouble(), h.toDouble());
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
    // Loading a print-line page measures each line's ink from a real render,
    // which needs real async; give it time and a frame after each slice.
    for (var i = 0; i < 20; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 16));
    }
    Object? ex;
    while ((ex = t.takeException()) != null) {
      // ignore: avoid_print
      print('DBG exception: $ex');
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_plate/print-$page.png'));
  });
}
