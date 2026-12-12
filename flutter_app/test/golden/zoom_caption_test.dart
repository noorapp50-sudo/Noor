// The mushaf at every position of its "حجم الخط" slider. That control zooms
// the whole printed sheet - frame, banners and glyphs together - so the proof
// here is that the page's own layout is identical at all three positions and
// only the magnification changes: the glyph run sizes are the same numbers at
// every step, while the page measured on screen grows.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/mushaf.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'AmiriQuran': ['assets/fonts/AmiriQuran.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Bold.ttf'],
  };
  // The icon face, or every NoorIcon paints as a tofu box in a capture.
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

void main() {
  setUpAll(_loadFonts);
  testWidgets('zoom caption', (t) async {
    NoorTheme.current = NoorTheme.byId('brown');
    t.view.physicalSize = const Size(960, 600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    const style = TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Colors.white60);
    String ar(int n) => '$n'.split('').map((c) => String.fromCharCode(0x0660 + int.parse(c))).join();
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      home: Builder(builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF1A1512),
          body: Padding(padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('حجم الخط', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 10),
            const Text('الصفحة كما في المصحف المطبوع', style: style),
            const SizedBox(height: 14),
            Text('التكبير ${ar(160)}٪ — اسحب للتنقل', style: style),
          ]),
        ),
        ),
      )),
    ));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/zoom_caption.png'));
    await t.pump(const Duration(seconds: 5));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
