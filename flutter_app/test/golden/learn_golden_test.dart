// Real render of the wudu screen, drawn by Flutter offscreen (no device).
// Run: flutter test --update-goldens test/golden/learn_prayer_golden_test.dart
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/pages/learn_prayer.dart';
import 'package:noor_flutter/theme.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Regular.ttf', 'assets/fonts/ArefRuqaa-Bold.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'AmiriQuran': ['assets/fonts/AmiriQuran.ttf'],
    'Scheherazade New': ['assets/fonts/ScheherazadeNew-Regular.ttf'],
  };
  final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}'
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

Widget _app(Widget child, {bool dark = true}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark
          ? noorThemeData()
          : noorThemeData().copyWith(
              colorScheme: noorThemeData().colorScheme.copyWith(
                  brightness: Brightness.light),
              brightness: Brightness.light),
      home: child,
    );

void main() {
  setUp(() {
    PlatformDispatcher.instance.onError = (e, st) => e is MissingPluginException;
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is MissingPluginException) return;
      prev?.call(d);
    };
  });

  setUpAll(() async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('prayer steps screen, phone', (t) async {
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const LearnPrayerPage()));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/learn_phone.png'));
  });

  testWidgets('prayer steps screen, phone, light', (t) async {
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const LearnPrayerPage(), dark: false));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 400));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/learn_light.png'));
  });

  testWidgets('prayer steps, tall capture', (t) async {
    t.view.physicalSize = const Size(1233, 7200);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const LearnPrayerPage()));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump(const Duration(milliseconds: 400));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/learn_tall.png'));
  });

  testWidgets('prayer step detail, phone', (t) async {
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const LearnPrayerPage()));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('النية').first);
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump(const Duration(milliseconds: 400));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/learn_detail.png'));
  });
}
