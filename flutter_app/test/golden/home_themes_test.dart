// Renders the real home page at phone size. Run:
//   flutter test --update-goldens test/golden/home_page_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/pages/home.dart';
import 'package:noor_flutter/pages/home_tracker.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';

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

  for (final theme in NoorTheme.all) {
    testWidgets('home page, ${theme.id}', (t) async {
      HomePage.testMode = true;
      HomeTracker.testMode = true;
      NoorTheme.current = theme;
      SharedPreferences.setMockInitialValues({'noor_theme': theme.id});
      t.view.physicalSize = const Size(1233, 2673);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);

      final state = AppState();
      state.profile = UserProfile(
          name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
      state.themeId = theme.id;

      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        home: Scaffold(body: AppScope(state: state, child: const HomePage())),
      ));
      await t.pump();
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)));
      await t.pump(const Duration(milliseconds: 400));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await t.pump(const Duration(milliseconds: 200));

      // Bring آية اليوم into view: it sits below the prayer card.
      await t.scrollUntilVisible(find.text('آية اليوم'), 220,
          scrollable: find.byType(Scrollable).first, maxScrolls: 20);
      await t.drag(find.byType(Scrollable).first, const Offset(0, 120));
      await t.pump(const Duration(milliseconds: 200));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)));
      await t.pump(const Duration(milliseconds: 200));

      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/home_themes/${theme.id}.png'));
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
}
