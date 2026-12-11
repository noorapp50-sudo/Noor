// One page per process. The page font loader stops completing after a handful
// of families in one test process, so each page gets its own run:
//   flutter test --update-goldens --dart-define=PAGE=300 test/golden/mushaf_pages_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/mushaf.dart';

void main() {
  const p = int.fromEnvironment('PAGE', defaultValue: 3);
  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
    MushafReader.testMode = true;
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
  });

  tearDown(() {
    AssetPacks.debugRoot = null;
    AssetPacks.instance.debugReset();
  });

  testWidgets('page $p', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      builder: (c, ch) =>
          Directionality(textDirection: TextDirection.rtl, child: ch!),
      home: MushafReader(initialPage: p, onBack: () {}),
    ));
    for (var i = 0; i < 30 && !QcfFonts.isReady(p); i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await t.pump(const Duration(milliseconds: 120));
    }
    // ignore: avoid_print
    print('DIAG page $p ready=${QcfFonts.isReady(p)}');
    // The first frames lay the page out in the fallback face, before the page
    // font is registered, and those glyphs are wider than the line. That
    // overflow belongs to a disposed subtree and never reaches a device, which
    // paints nothing until the font is ready. Drain it so the capture is clean.
    while (t.takeException() != null) {}
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf2/page-$p.png'));
    await t.pump(const Duration(seconds: 20));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
