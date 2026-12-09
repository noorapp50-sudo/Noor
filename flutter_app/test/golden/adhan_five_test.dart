import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/pages/adhan_styles.dart';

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

/// style index -> (golden name, prayer, clock)
const _rows = [
  ('01_fajr_nile', 'Fajr', '٥:١٢ ص'),
  ('02_nada', 'Fajr', '٥:١٢ ص'),
  ('03_subh', 'Fajr', '٥:١٢ ص'),
  ('04_dhuhur', 'Dhuhr', '١٢:٠٤ م'),
  ('05_zaytoun', 'Dhuhr', '١٢:٠٤ م'),
  ('06_riwaq', 'Dhuhr', '١٢:٠٤ م'),
  ('07_sootoh', 'Asr', '٣:٢٣ م'),
  ('08_qaws', 'Asr', '٣:٢٣ م'),
  ('09_nakhl', 'Asr', '٣:٣٢ م'),
  ('10_ghuroob', 'Maghrib', '٤:٤٥ م'),
  ('11_riwaq_isha', 'Isha', '٦:٥٣ م'),
  ('12_fanoos', 'Isha', '٦:٥٣ م'),
  ('13_nojoom', 'Isha', '٦:٥٣ م'),
  ('14_matar', 'Isha', '٦:٥٣ م'),
  ('15_manara', 'Isha', '٦:٥٣ م'),
];

void main() {
  setUpAll(_loadFonts);
  for (var d = 0; d < _rows.length; d++) {
    final row = _rows[d];
    testWidgets('style ${row.$1}', (t) async {
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: AdhanStyle(style: d, prayer: row.$2, timeLabel: row.$3),
      ));
      await t.pump();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
      await t.pump(const Duration(milliseconds: 400));
      while (t.takeException() != null) {}
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/p15_${row.$1}.png'));
    });
  }
}
