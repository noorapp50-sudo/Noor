import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    final f = File('assets/fonts/IBMPlexSansArabic-Bold.ttf');
    if (f.existsSync()) {
      final l = FontLoader('Tajawal')
        ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await l.load();
    }
  });
  testWidgets('glyph reference', (t) async {
    t.view.physicalSize = const Size(900, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    Widget pair(String arabic, String latin) => Column(children: [
          Text(arabic, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 90, color: Colors.white)),
          Text(latin, style: const TextStyle(fontSize: 22, color: Colors.amber)),
        ]);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              pair('٢٣', 'twenty three (2 then 3)'),
              pair('٣٢', 'thirty two (3 then 2)'),
              pair('٢', 'two'),
              pair('٣', 'three'),
            ]),
          ),
        ),
      ),
    ));
    await t.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/glyph_ref.png'));
  });
}
