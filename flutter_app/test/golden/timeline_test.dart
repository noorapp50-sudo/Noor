import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/ui_kit.dart';

Future<void> _loadFonts() async {
  final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await l.load();
  }
  final l = FontLoader('Tajawal')
    ..addFont(Future.value(ByteData.sublistView(
        File('assets/fonts/IBMPlexSansArabic-Regular.ttf').readAsBytesSync())))
    ..addFont(Future.value(ByteData.sublistView(
        File('assets/fonts/IBMPlexSansArabic-Bold.ttf').readAsBytesSync())));
  await l.load();
}

void main() {
  for (final th in ['beige', 'brown']) {
    testWidgets('timeline $th', (t) async {
      await _loadFonts();
      SharedPreferences.setMockInitialValues({'noor_theme': th});
      NoorTheme.current = NoorTheme.byId(th);
      t.view.physicalSize = const Size(1233, 1400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: noorThemeData(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: NoorColors.bg,
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (var i = 0; i < 4; i++)
                  TimelineRow(
                    first: i == 0,
                    last: i == 3,
                    badge: timelineDot('${i + 1}'),
                    child: Container(
                      height: 84,
                      decoration: noorCardDeco(radius: 18),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text('حدث رقم ${i + 1}',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 14,
                              color: kCream)),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ));
      await t.pump();
      await expectLater(find.byType(Scaffold),
          matchesGoldenFile('goldens/player/timeline_$th.png'));
    });
  }
}
