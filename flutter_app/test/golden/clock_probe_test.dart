import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _fonts() async {
  final f = File('assets/fonts/IBMPlexSansArabic-Bold.ttf');
  if (f.existsSync()) {
    final l = FontLoader('Tajawal')
      ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_fonts);
  testWidgets('clock variants', (t) async {
    t.view.physicalSize = const Size(900, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    const s = '٥:٢٣ م';
    Widget label(String txt) => Text(txt,
        style: const TextStyle(
            fontFamily: 'Tajawal', fontSize: 44, color: Colors.white),
        textAlign: TextAlign.center);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              label('A $s'),
              Directionality(textDirection: TextDirection.ltr, child: label('B $s')),
              Directionality(textDirection: TextDirection.ltr, child: label('C \u2066$s\u2069')),
              Text(s, textDirection: TextDirection.ltr, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 44, color: Colors.white)),
              Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: const [
                Text('٥', style: TextStyle(fontFamily: 'Tajawal', fontSize: 44, color: Colors.white)),
                Text(':', style: TextStyle(fontFamily: 'Tajawal', fontSize: 44, color: Colors.white)),
                Text('٢٣', style: TextStyle(fontFamily: 'Tajawal', fontSize: 44, color: Colors.white)),
                SizedBox(width: 8),
                Text('م', style: TextStyle(fontFamily: 'Tajawal', fontSize: 44, color: Colors.white)),
              ]),
            ]),
          ),
        ),
      ),
    ));
    await t.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/clock_probe.png'));
  });
}
