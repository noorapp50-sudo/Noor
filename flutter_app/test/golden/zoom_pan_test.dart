// The zoom button has to do what the printed page cannot: magnify the sheet
// and then let the reader move down it. This proves the second half - that a
// drag on a magnified page actually scrolls it, and that the page starts at
// its first line rather than in the middle.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/asset_packs.dart';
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
      if (f.existsSync()) {
        loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    await _loadFonts();
  });

  testWidgets('a magnified page starts at its top line and scrolls down', (t) async {
    MushafReader.testMode = true;
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
    SharedPreferences.setMockInitialValues({});
    await t.binding.setSurfaceSize(const Size(1233, 2673));
    await t.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoZoom: 2.0),
      ),
    ));
    await t.pump();
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));

    // Two scroll views: the outer one moves down the page, the inner one
    // across it. Both start where the reader expects: top of the sheet.
    final vs = t.state<ScrollableState>(
        find.descendant(of: find.byKey(const ValueKey('mushaf_zoom_v')), matching: find.byType(Scrollable)).first);
    final hs = t.state<ScrollableState>(
        find.descendant(of: find.byKey(const ValueKey('mushaf_zoom_h')), matching: find.byType(Scrollable)));
    expect(vs.position.pixels, 0,
        reason: 'the enlarged page must open at its first line');
    expect(hs.position.pixels, 0,
        reason: 'a magnified page opens at the start of its lines, which in RTL is offset zero');
    expect(hs.position.maxScrollExtent, greaterThan(0),
        reason: 'the magnified sheet is wider than the screen');
    expect(vs.position.maxScrollExtent, greaterThan(0),
        reason: 'the magnified sheet is taller than the screen');

    // Drag the page upwards, the way a reader moves down the sheet.
    await t.drag(find.byKey(const ValueKey('mushaf_zoom_v')), const Offset(0, -300));
    await t.pump(const Duration(milliseconds: 200));
    expect(vs.position.pixels, greaterThan(100),
        reason: 'dragging up must scroll down the enlarged page');

    // And back up again, all the way to the top.
    await t.drag(find.byKey(const ValueKey('mushaf_zoom_v')), const Offset(0, 900));
    await t.pump(const Duration(milliseconds: 200));
    expect(vs.position.pixels, 0,
        reason: 'scrolling back must return to the top of the page');
  });
}
