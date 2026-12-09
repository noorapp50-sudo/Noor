import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/pages/adhan_styles.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': ['assets/fonts/IBMPlexSansArabic-Regular.ttf','assets/fonts/IBMPlexSansArabic-Bold.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'Scheherazade New': ['assets/fonts/ScheherazadeNew-Regular.ttf'],
  };
  final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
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

void main() {
  setUpAll(_loadFonts);
  const prayers = ['Asr', 'Fajr', 'Isha'];
  const names = ['mashrabiya', 'midad', 'sukoon'];
  const n = 20;
  for (var d = 0; d < 3; d++) {
    testWidgets('motion ${names[d]}', (t) async {
      t.view.physicalSize = const Size(540, 1170);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      for (var i = 0; i < n; i++) {
        final p = i / (n - 1);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AdhanStyle(style: d, prayer: prayers[d], timeLabel: '٥:٢٣ م', progress: p),
        ));
        await t.pump();
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
        await t.pump(const Duration(milliseconds: 40));
        while (t.takeException() != null) {}
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/sframes/${names[d]}_${i.toString().padLeft(2, '0')}.png'));
      }
    });
  }
}
