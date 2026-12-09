// Real renders of the actual screens, drawn by Flutter offscreen (no device).
// Run: flutter test --update-goldens test/golden/adhan_golden_test.dart
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/pages/adhan.dart';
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
  // Material icons, so the close and play buttons are not tofu boxes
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

void _mockPlugins() {
  // audioplayers: no audio in a test, just answer the channel.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (c) async {
    if (c.method == 'create') return 1;
    if (c.method == 'getDuration') return 1000;
    return null;
  });
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (c) async => null);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('dexterous.com/flutter/local_notifications'), (c) async => null);
}

Widget _app(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      home: child,
    );

void main() {
  setUp(() {
    // the audio plugin has no host in a render test; its absence is expected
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

  testWidgets('adhan screen, phone', (t) async {
    _mockPlugins();
    AdhanPage.audioEnabled = false;
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const AdhanPage(prayer: 'Maghrib', autoPlay: false, timeLabel: '٥:٢٣ م')));
    // the background photo decodes asynchronously; give it a real chance
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    // the audio plugin has no host here; that is expected in a render test
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/adhan_phone.png'));
  });

  testWidgets('adhan screen, tablet', (t) async {
    _mockPlugins();
    AdhanPage.audioEnabled = false;
    t.view.physicalSize = const Size(2400, 3300);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const AdhanPage(prayer: 'Fajr', autoPlay: false, timeLabel: '٥:٠٤ ص')));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    // the audio plugin has no host here; that is expected in a render test
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/adhan_tablet.png'));
  });
}
