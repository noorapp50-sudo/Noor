// Real render of the wudu screen, drawn by Flutter offscreen (no device).
// Run: flutter test --update-goldens test/golden/wudu_golden_test.dart
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/pages/wudu.dart';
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

  testWidgets('wudu screen, phone', (t) async {
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const WuduPage()));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/wudu_phone.png'));
  });

  testWidgets('wudu screen, phone, light', (t) async {
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const WuduPage(), dark: false));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 400));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/wudu_phone_light.png'));
  });
}
