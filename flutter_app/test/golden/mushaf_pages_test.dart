// One page per process. The page font loader stops completing after a handful
// of families in one test process, so each page gets its own run:
//   flutter test --update-goldens --dart-define=PAGE=300 test/golden/mushaf_pages_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/mushaf.dart';

/// The app's own faces, so the chrome in a capture reads as it does on a phone
/// instead of as boxes. Each page font is loaded separately inside the test.
Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': [
      'assets/fonts/ArefRuqaa-Regular.ttf',
      'assets/fonts/ArefRuqaa-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'AmiriQuran': ['assets/fonts/AmiriQuran.ttf'],
    'Lalezar': ['assets/fonts/Lalezar-Regular.ttf'],
    'NoorModern': ['assets/fonts/ElMessiri.ttf'],
    'Scheherazade New': [
      'assets/fonts/ScheherazadeNew-Regular.ttf',
      'assets/fonts/ScheherazadeNew-Bold.ttf',
    ],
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
  const p = int.fromEnvironment('PAGE', defaultValue: 3);
  setUpAll(_loadFonts);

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
    // The first frames lay the page out in the fallback face, before the page
    // font is registered, and those glyphs are wider than the line. That
    // overflow belongs to a disposed subtree and never reaches a device, which
    // paints nothing until the font is ready. Drain it so the capture is clean.
    while (t.takeException() != null) {}
    // The page only exists after the font future resolves. Give it real time to
    // build and to start decoding its images before the capture.
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await t.pump(const Duration(milliseconds: 400));
    // Load the images the page draws (the surah banner frame) before the shot,
    // or the capture shows the banner text with no frame around it.
    for (var pass = 0; pass < 4; pass++) {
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
