import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/audio_service.dart';
import 'package:noor_flutter/player_studies.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'NoorTitle': [
      'assets/fonts/ArefRuqaa-Regular.ttf',
      'assets/fonts/ArefRuqaa-Bold.ttf',
    ],
  };
  final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await l.load();
  }
  for (final e in map.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting('ar');
  });
  testWidgets('final player longname', (t) async {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    NoorAudio.instance.seedDemo();
    NoorAudio.instance.surahNum = 3;
    NoorAudio.instance.surahName = 'آل عمران';
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      home: const PlayerStudy(style: 6),
    ));
    await t.pump();
    await t.runAsync(() async => Future.delayed(const Duration(milliseconds: 60)));
    await t.pump();
    await expectLater(find.byType(PlayerStudy),
        matchesGoldenFile('goldens/player/final_longname.png'));
  });

  for (final th in ['beige', 'green', 'brown']) {
    testWidgets('final player $th', (t) async {
      SharedPreferences.setMockInitialValues({'noor_theme': th});
      NoorTheme.current = NoorTheme.byId(th);
      NoorAudio.instance.seedDemo();
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        home: const PlayerStudy(style: 6),
      ));
      await t.pump();
      await t.runAsync(() async => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump();
      await expectLater(find.byType(PlayerStudy),
          matchesGoldenFile('goldens/player/final_$th.png'));
    });
  }
}
