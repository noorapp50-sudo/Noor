// The frames the slim build is judged on, rendered one screen per file so each
// one is genuinely a different screen: the two welcome companions, the
// governorate step with its coach card, and the Quran gate showing a real
// minute estimate. No emulator, no device image.
//
//   flutter test --update-goldens --dart-define=CAPTURE_FLOW=true \
//     test/golden/slim_shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/login.dart';
import 'package:noor_flutter/quran_gate.dart';
import 'package:noor_flutter/state.dart';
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
      matchesGoldenFile('goldens/slim/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
  });

  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
  }

  testWidgets('welcome, boy', (t) async {
    await phone(t);
    CharacterController.instance.setGender('male');
    await t.pumpWidget(_app(LoginScreen(state: AppState())));
    await _shot(t, '01-welcome-boy');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('welcome, girl', (t) async {
    await phone(t);
    CharacterController.instance.setGender('male');
    await t.pumpWidget(_app(LoginScreen(state: AppState())));
    await t.pump(const Duration(milliseconds: 300));
    // Tap the girl chip, the way a person does: sprite and tick move together.
    await t.tap(find.text('بنت'));
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, '02-welcome-girl');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('governorate with its coach card', (t) async {
    await phone(t);
    CharacterController.instance.setGender('male');
    await t.pumpWidget(_app(LoginScreen(state: AppState())));
    await t.enterText(find.byType(TextField).first, 'سيف');
    await t.pump(const Duration(milliseconds: 300));
    final cta = find.text('يلا نبدأ');
    expect(cta, findsOneWidget);
    await t.tap(cta);
    await t.pump(const Duration(milliseconds: 600));
    await _shot(t, '03-governorate-coach');
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('quran gate with a real minute estimate', (t) async {
    await phone(t);
    CharacterController.instance.setGender('male');
    // 20 MB of the 52.9 MB font pack already on disk, at 450 KB/s: the number
    // the gate would show on a slow-ish mobile connection.
    AssetPacks.instance.debugSeed(
        state: PackState.downloading, have: 20000000, speed: 450000);
    await t.pumpWidget(_app(Scaffold(
        body: QuranGate(child: const Center(child: Text('المصحف'))))));
    await _shot(t, '04-quran-gate-minutes');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
