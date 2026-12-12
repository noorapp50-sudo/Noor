// Page 604 rendered at the print's own scale, for the overlay against the
// scan. The surface is the print's frame width (840 px) plus the reader's
// 8 px side padding, at device pixel ratio 1, so one render pixel is one
// print pixel and the two can be laid on top of each other.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/mushaf.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'AmiriQuran': ['assets/fonts/AmiriQuran.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Bold.ttf'],
  };
  final icons = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await l.load();
  }
  for (final e in map.entries) {
    final loader = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (!f.existsSync()) continue;
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }
}

void main() {
  const page = int.fromEnvironment('PAGE', defaultValue: 604);
  setUpAll(_loadFonts);
  testWidgets('page $page at the print scale', (t) async {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown', 'mushaf_zoom': 1.0});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    MushafReader.testMode = true;
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
    addTearDown(() {
      AssetPacks.debugRoot = null;
      AssetPacks.instance.debugReset();
    });
    t.view.physicalSize = const Size(856, 1400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      builder: (c, ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
      home: MushafReader(initialPage: page, onBack: () {}, demoBarsHidden: true),
    ));
    for (var i = 0; i < 30 && !QcfFonts.isReady(page); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await t.pump(const Duration(milliseconds: 120));
    }
    while (t.takeException() != null) {}
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await t.pump(const Duration(milliseconds: 400));
    for (var pass = 0; pass < 3; pass++) {
      await t.runAsync(() async {
        for (final el in find.byType(Image).evaluate().toList()) {
          final w = el.widget as Image;
          try {
            await precacheImage(w.image, el);
          } catch (_) {}
        }
      });
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(t.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_print/p$page.png'));
    await t.pump(const Duration(seconds: 20));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
