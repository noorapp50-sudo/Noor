import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _font(String family, String path) async {
  final b = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(b.buffer)));
  await l.load();
}

void main() {
  testWidgets('surah glyph sheet', (t) async {
    await _font('QCFSura', '/tmp/packroot/qcf/sura_names.ttf');
    await _font('L', '/tmp/packroot/qcf/p1.ttf');
    final rows = <Widget>[];
    for (var n = 1; n <= 12; n++) {
      final cp = 0xE000 + ((n ~/ 10 % 10) << 4) + (n % 10);
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$n',
              style: const TextStyle(fontFamily: 'L', fontSize: 26, color: Colors.black)),
          const SizedBox(width: 18),
          Text(String.fromCharCode(cp),
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'QCFSura', fontSize: 34, color: Colors.black)),
          const SizedBox(width: 18),
          Text('0x${cp.toRadixString(16).toUpperCase()}',
              style: const TextStyle(fontFamily: 'L', fontSize: 14, color: Colors.grey)),
        ]),
      ));
    }
    await t.pumpWidget(Directionality(
        textDirection: TextDirection.rtl,
        child: Container(color: Colors.white, child: Column(children: rows))));
    await t.pumpAndSettle();
    await expectLater(find.byType(Column), matchesGoldenFile('goldens/glyph_sheet.png'));
  });
}
