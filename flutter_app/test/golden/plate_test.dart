// Renders the three cover-plate studies, each in the three themes.
//   flutter test test/golden/plate_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noor_flutter/plate_studies.dart';
import 'package:noor_flutter/theme.dart';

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
  };
  for (final e in map.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      l.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('plate studies', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    for (final theme in ['beige', 'green', 'brown']) {
      for (final v in [1, 2, 3]) {
        NoorTheme.current = NoorTheme.byId(theme);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: noorThemeData(),
          home: Scaffold(body: PlateStudy(variant: v)),
        ));
        await t.pump();
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 700)));
        await t.pump(const Duration(milliseconds: 300));
        await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
                'goldens/plates/plate${v}_${theme}.png'));
      }
    }
  });
}
