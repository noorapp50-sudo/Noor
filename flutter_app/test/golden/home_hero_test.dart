// Renders the real countdown card, the one the home screen shows, once per
// prayer, so the scene wiring can be seen rather than assumed. Run:
//   flutter test --update-goldens test/golden/home_hero_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/widgets/home_hero.dart';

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

const _rows = [
  ('fajr', 'الفجر', '٥:١٢ ص', '٠٦:٥٦:٠٣'),
  ('dhuhr', 'الظهر', '١٢:٠٤ م', '٠٢:١٤:٤٠'),
  ('asr', 'العصر', '٣:٢٣ م', '٠١:٠٧:١٢'),
  ('maghrib', 'المغرب', '٤:٤٥ م', '٠٠:٤٢:٥٥'),
  ('isha', 'العشاء', '٦:٥٣ م', '٠٣:١٨:٠٩'),
];

void main() {
  setUpAll(_loadFonts);

  for (final r in _rows) {
    testWidgets('hero ${r.$1}', (t) async {
      t.view.physicalSize = const Size(1233, 1400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final scene = heroSceneFor(r.$2);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeHero(
              hijriLabel: '٢٠ جمادى الآخرة ١٤٤٨ هـ',
              gregorianLabel: 'الأربعاء، ٩ ديسمبر ٢٠٢٦',
              hijriAdjustLabel: 'تعديل الهجري',
              onAdjustMinus: () {},
              onAdjustPlus: () {},
              onPrevDay: () {},
              onNextDay: () {},
              showReturnToday: false,
              onReturnToday: () {},
              offsetLabel: 'مواقيت بعد يوم',
              sceneAsset: scene.asset,
              sceneGradient: scene.gradient,
              nextName: r.$2,
              nextTimeLabel: r.$3,
              countdown: r.$4,
              progress: 0.42,
            ),
          ),
        ),
      ));
      await t.pump();
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 700)));
      await t.pump(const Duration(milliseconds: 400));
      while (t.takeException() != null) {}
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/home_hero_${r.$1}.png'));
    });
  }
}
