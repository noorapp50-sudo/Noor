import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/pages/adhan_directions.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': ['assets/fonts/IBMPlexSansArabic-Regular.ttf', 'assets/fonts/IBMPlexSansArabic-Bold.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Bold.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
  };
  for (final e in map.entries) {
    final loader = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (f.existsSync()) loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);
  const frames = 20;
  for (final d in [0, 1, 2]) {
    final n = ['night', 'arches', 'dunes'][d];
    testWidgets('motion $n', (t) async {
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      for (var i = 0; i < frames; i++) {
        final p = i / (frames - 1);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AdhanDirection(dir: d, prayer: 'Maghrib', timeLabel: '٥:٢٣ م', progress: p),
        ));
        await t.pump();
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
        await t.pump(const Duration(milliseconds: 60));
        while (t.takeException() != null) {}
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/frames/${n}_${i.toString().padLeft(2, '0')}.png'));
      }
    });
  }
}
