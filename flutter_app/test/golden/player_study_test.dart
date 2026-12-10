import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/state.dart';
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
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': [
      'assets/fonts/ArefRuqaa-Regular.ttf',
      'assets/fonts/ArefRuqaa-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'AmiriQuran': ['assets/fonts/AmiriQuran.ttf'],
    'Lalezar': ['assets/fonts/Lalezar-Regular.ttf'],
    'NoorModern': ['assets/fonts/ElMessiri.ttf'],
    'Scheherazade New': [
      'assets/fonts/ScheherazadeNew-Regular.ttf',
      'assets/fonts/ScheherazadeNew-Bold.ttf',
    ],
  };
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
  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting('ar');
  });

  // long / two-word surah names must not overflow or collide
  for (final style in [4, 5]) {
    testWidgets('long name style $style', (t) async {
      NoorTheme.current = NoorTheme.byId('beige');
      final state = AppState();
      state.themeId = 'beige';
      state.loaded = true;
      noorPhotoActive = false;
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final a = NoorAudio.instance
        ..reciterId = '7'
        ..reciterName = 'مشاري راشد العفاسي'
        ..surahNum = 102
        ..surahName = 'التكاثر'
        ..isPlaying = true
        ..position = const Duration(minutes: 3, seconds: 42)
        ..duration = const Duration(minutes: 33, seconds: 10);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        home: AppScope(state: state, child: PlayerStudy(style: style)),
      ));
      await t.pump();
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 700)));
      await t.pump(const Duration(milliseconds: 300));
      await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/player/long${style}_beige.png'));
    });
  }

  for (final themeId in ['beige', 'brown']) {
    for (final style in [1, 2, 3, 4, 5]) {
      testWidgets('player study $style $themeId', (t) async {
        SharedPreferences.setMockInitialValues({'noor_theme': themeId});
        NoorTheme.current = NoorTheme.byId(themeId);
        final state = AppState();
        state.themeId = themeId;
        state.loaded = true;
        noorPhotoActive = false;
        t.view.physicalSize = const Size(1233, 2673);
        t.view.devicePixelRatio = 3.0;
        addTearDown(t.view.reset);
        NoorAudio.instance
          ..reciterId = '7'
          ..reciterName = 'مشاري راشد العفاسي'
          ..surahNum = 18
          ..surahName = 'الكهف'
          ..isPlaying = true
          ..position = const Duration(minutes: 3, seconds: 42)
          ..duration = const Duration(minutes: 33, seconds: 10);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: noorThemeData(),
          home: AppScope(state: state, child: PlayerStudy(style: style)),
        ));
        await t.pump();
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 900)));
        await t.pump(const Duration(milliseconds: 400));
        await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
                'goldens/player/study${style}_$themeId.png'));
      });
    }
  }
}
