// The mushaf at every position of its font slider. The page must keep its
// fifteen lines inside the frame at all three: no overflow, no clipped line,
// no line running past the printed border.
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
  // The icon face, or every NoorIcon paints as a tofu box in a capture.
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
  for (final adj in [0.85, 1.0, 1.15]) {
    testWidgets('page $page at font $adj', (t) async {
      SharedPreferences.setMockInitialValues(
          {'noor_theme': 'brown', 'mushaf_font': adj});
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
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        builder: (c, ch) =>
            Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: MushafReader(initialPage: page, onBack: () {}),
      ));
      for (var i = 0; i < 30 && !QcfFonts.isReady(page); i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 300)));
        await t.pump(const Duration(milliseconds: 120));
      }
      while (t.takeException() != null) {}
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)));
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
      // What the page really paints at, not what the slider asked for.
      final sizes = <double>[];
      for (final el in find.byType(Text).evaluate()) {
        final st = (el.widget as Text).style;
        final fs = st?.fontSize;
        if (fs != null && st?.fontFamily != null && st!.fontFamily!.startsWith('QCF')) {
          sizes.add(fs);
        }
      }
      sizes.sort();
      // ignore: avoid_print
      print('PROBE adj=$adj wordSizes=${sizes.isEmpty ? 'none' : '${sizes.first.toStringAsFixed(2)}..${sizes.last.toStringAsFixed(2)} n=${sizes.length}'}');
      // Nothing may overflow once the page font is in.
      expect(t.takeException(), isNull);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/mushaf_sizes/$page-${(adj * 100).round()}.png'));
      await t.pump(const Duration(seconds: 20));
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
}
