import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/pages/adhan.dart';

/// Renders the real AdhanPage, the one the app opens at prayer time, so the
/// screenshot proves the wiring (prayer -> chosen background) and not just the
/// style widget on its own.

Future<void> _loadFonts() async {
  const map = {
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'Lalezar': ['assets/fonts/Lalezar-Regular.ttf'],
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

/// (golden name, prayer, clock)
const _rows = [
  ('fajr', 'Fajr', '٥:١٢ ص'),
  ('dhuhr', 'Dhuhr', '١٢:٠٤ م'),
  ('asr', 'Asr', '٣:٢٣ م'),
  ('maghrib', 'Maghrib', '٤:٤٥ م'),
  ('isha', 'Isha', '٦:٥٣ م'),
];

void main() {
  setUpAll(_loadFonts);
  AdhanPage.audioEnabled = false;

  for (final r in _rows) {
    testWidgets('wired ${r.$1}', (t) async {
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: AdhanPage(prayer: r.$2, timeLabel: r.$3),
      ));
      await t.pump();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
      await t.pump(const Duration(milliseconds: 400));
      while (t.takeException() != null) {}
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/wired_${r.$1}.png'));
    });
  }
}
