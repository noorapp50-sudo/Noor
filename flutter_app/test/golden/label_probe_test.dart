import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFonts() async {
  const map = {
    'NoorTitle': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'NoorModern': ['assets/fonts/ElMessiri.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'Lalezar': ['assets/fonts/Lalezar-Regular.ttf'],
    'Tajawal': ['assets/fonts/IBMPlexSansArabic-Medium.ttf'],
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

const label = 'حَانَ وَقْتُ الصَّلَاة';

Widget row(String family, double track, String caption) => Expanded(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(caption,
            style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 9,
                color: Color(0xFF8C7A66),
                letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                fontFamily: family,
                fontSize: 13,
                letterSpacing: track,
                fontWeight: FontWeight.w500,
                color: const Color(0xFFF2E8DA),
                shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 6)])),
      ]),
    );

void main() {
  setUpAll(_loadFonts);
  testWidgets('label probe', (t) async {
    t.view.physicalSize = const Size(1233, 1600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ColoredBox(
        color: const Color(0xFF14100C),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(children: [
            row('NoorTitle', 7, 'AREF RUQAA  +7'),
            row('NoorTitle', 0, 'AREF RUQAA  +0'),
            row('NoorTitle', 1.5, 'AREF RUQAA  +1.5'),
            row('Amiri', 1.5, 'AMIRI  +1.5'),
            row('NoorModern', 1.5, 'EL MESSIRI  +1.5'),
            row('Tajawal', 1.5, 'IBM PLEX ARABIC  +1.5'),
          ]),
        ),
      ),
    ));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pump(const Duration(milliseconds: 200));
    while (t.takeException() != null) {}
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/label_probe.png'));
  });
}
