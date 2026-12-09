import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/pages/adhan_styles.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': ['assets/fonts/IBMPlexSansArabic-Regular.ttf','assets/fonts/IBMPlexSansArabic-Bold.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
  };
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
  setUpAll(_loadFonts);
  const n = 36; // 36 frames over 3.0 s at 12 fps
  for (var m = 0; m < 1; m++) {
    testWidgets('light $m still', (t) async {
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: AdhanStyle(style: 0, prayer: 'Asr', timeLabel: '٥:٢٣ م', textMotion: m),
      ));
      await t.pump();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
      await t.pump(const Duration(milliseconds: 400));
      while (t.takeException() != null) {}
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/asr_light_$m.png'));
    });
    testWidgets('light $m frames', (t) async {
      t.view.physicalSize = const Size(540, 1170);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      for (var i = 0; i < n; i++) {
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AdhanStyle(
              style: 0, prayer: 'Asr', timeLabel: '٥:٢٣ م',
              textMotion: m, elapsedMs: i / (n - 1) * 3000),
        ));
        await t.pump();
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 90)));
        await t.pump(const Duration(milliseconds: 30));
        while (t.takeException() != null) {}
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/lframes/m${m}_${i.toString().padLeft(2, '0')}.png'));
      }
    });
  }
}
