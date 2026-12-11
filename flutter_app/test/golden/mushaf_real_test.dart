// The Mushaf page as it must look: the real page data, the real QCF page font
// taken from the pack the way the app takes it, and the surah banner carrying
// the surah's name. Also the gate, to prove its text has a Material ancestor.
//
//   flutter test --update-goldens --dart-define=CAPTURE_FLOW=true \
//     test/golden/mushaf_real_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/quran_gate.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/mushaf.dart';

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

Widget _app(Widget page) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      builder: (ctx, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: page,
    );

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1200)));
  await t.pump(const Duration(milliseconds: 400));
  for (var pass = 0; pass < 2; pass++) {
    await t.runAsync(() async {
      for (final el in find.byType(Image).evaluate().toList()) {
        final w = el.widget as Image;
        try {
          await precacheImage(w.image, el);
        } catch (_) {}
      }
    });
    await t.pump(const Duration(milliseconds: 200));
  }
  await expectLater(find.byType(MaterialApp),
      matchesGoldenFile('goldens/mushaf/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
    MushafReader.testMode = true;
    // The pack root the app itself uses: qcf/p1.ttf, unpacked from the
    // published zip. This exercises the real path lookup, not a stub.
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
  });

  tearDown(() {
    AssetPacks.debugRoot = null;
    AssetPacks.instance.debugReset();
  });

  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
  }

  testWidgets('mushaf page 1, al-Fatiha', (t) async {
    await phone(t);
    await t.pumpWidget(_app(MushafReader(initialPage: 1, onBack: () {})));
    await _shot(t, '01-page-1');
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('mushaf page 2, al-Baqarah opening', (t) async {
    await phone(t);
    await t.pumpWidget(_app(MushafReader(initialPage: 2, onBack: () {})));
    await _shot(t, '02-page-2');
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // Pages 1 and 2 are the two-line-grid pages; everything else is fifteen
  // lines. 604 is the last page, where the short surahs and the closing lines
  // sit, so a layout bug shows there first.
  // Pages 300 and 604 need their own process (see mushaf_pages_test.dart):
  // one test process stops loading page fonts after a handful of families.
  for (final p in const [3, 4]) {
    testWidgets('mushaf page $p', (t) async {
      await phone(t);
      await t.pumpWidget(_app(MushafReader(initialPage: p, onBack: () {})));
      // The page paints only once its QCF font is registered. Loading it takes
      // a couple of seconds here, so wait for it instead of shooting a blank.
      for (var i = 0; i < 25 && !QcfFonts.isReady(p); i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 400)));
        await t.pump(const Duration(milliseconds: 120));
      }
      await _shot(t, 'p$p');
      await t.pump(const Duration(seconds: 30));
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }

  testWidgets('the gate has a Material ancestor', (t) async {
    await phone(t);
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(
        state: PackState.downloading, have: 20000000, speed: 450000);
    await t.pumpWidget(_app(Scaffold(
        body: QuranGate(child: const Center(child: Text('المصحف'))))));
    await _shot(t, '03-gate');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
