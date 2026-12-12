// The mushaf must never paint a page it cannot set.
//
// The page data is Arabic presentation-form codepoints, one glyph per entry.
// With the QCF page font those are the print's joined glyphs; with the
// platform fallback each codepoint draws as its isolated form, which is what
// a broken mushaf looked like on the phone: correct frame, disconnected
// letters. So a page whose font is missing must not paint at all, and a load
// that failed before the pack arrived must be able to succeed afterwards.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
  for (final e in map.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await l.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  test('a page font that failed before the pack arrived loads once it has', () async {
    // No pack on this device yet.
    AssetPacks.debugRoot = null;
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.absent);
    QcfFonts.debugReset();

    await expectLater(QcfFonts.ensure(3), throwsA(isA<StateError>()));
    expect(QcfFonts.isReady(3), isFalse,
        reason: 'a page whose font is missing must not be marked ready');

    // The pack lands.
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugSeed(state: PackState.ready);

    await QcfFonts.ensure(3);
    expect(QcfFonts.isReady(3), isTrue,
        reason: 'the earlier failure must not be cached: the same family has to load now');
  });
}
