// The features Seif says open a gray screen. Rendered the way the app opens
// them: tap the tile on المزيد and shoot what comes up.
//
//   flutter test --update-goldens --dart-define=CAPTURE_FLOW=true \
//     test/golden/dead_screens_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/more.dart';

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

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)));
  await t.pump(const Duration(milliseconds: 300));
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
      matchesGoldenFile('goldens/dead/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
  });

  for (final label in const [
    'التقويم الهجري',
    'حاسبة الزكاة',
    'قضاء الفوائت',
    'خطة القراءة والختمة',
  ]) {
    testWidgets('opens $label', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final s = AppState();
      s.themeId = 'brown';
      // AppScope above the Navigator, exactly as main.dart now does it: a
      // pushed route is a sibling of home and cannot see a scope inside it.
      await t.pumpWidget(AppScope(
        state: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: noorThemeData(),
          builder: (ctx, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const Scaffold(body: MorePage()),
        ),
      ));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await t.pump(const Duration(milliseconds: 300));
      final f = find.text(label);
      // ignore: avoid_print
      print('TILE $label found=${f.evaluate().length}');
      if (f.evaluate().isNotEmpty) {
        await t.ensureVisible(f.first);
        await t.pump();
        await t.tap(f.first, warnIfMissed: false);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        final ex = t.takeException();
        // ignore: avoid_print
        print('AFTER TAP $label exception=$ex');
        await _shot(t, label.replaceAll(' ', '-'));
      }
      await t.pump(const Duration(seconds: 20));
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
}
