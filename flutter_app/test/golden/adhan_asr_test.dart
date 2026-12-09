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
  const n = 24;
  for (var m = 0; m < 3; m++) {
    testWidgets('asr text motion $m still', (t) async {
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: AdhanStyle(style: 0, prayer: 'Asr', timeLabel: '٥:٢٣ م', progress: 1.0, textMotion: m),
      ));
      await t.pump();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
      await t.pump(const Duration(milliseconds: 400));
      while (t.takeException() != null) {}
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/asr_motion_$m.png'));
    });
    testWidgets('asr text motion $m frames', (t) async {
      t.view.physicalSize = const Size(540, 1170);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      for (var i = 0; i < n; i++) {
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AdhanStyle(style: 0, prayer: 'Asr', timeLabel: '٥:٢٣ م', progress: i / (n - 1), textMotion: m),
        ));
        await t.pump();
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 40));
        while (t.takeException() != null) {}
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/aframes/m${m}_${i.toString().padLeft(2, '0')}.png'));
      }
    });
  }
}
