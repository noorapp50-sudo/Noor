// The coach floating over a page, with its تخطي.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/character_coach.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/home.dart';
import 'package:noor_flutter/pages/home_tracker.dart';
import 'package:noor_flutter/shell.dart';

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
  setUpAll(_loadFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
  });

  testWidgets('the coach floats over the home screen', (t) async {
    HomePage.testMode = true;
    HomeTracker.testMode = true;
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await initializeDateFormatting('ar');
    final s = AppState();
    s.themeId = 'brown';
    s.loaded = true;
    s.profile = UserProfile(
        name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
    CharacterController.instance.show(CharacterState.tasbihOpen);
    // The real app's shape, from lib/main.dart: AppScope above the Navigator,
    // the coach stacked over the Navigator's child in the builder.
    await t.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, ch) => Directionality(
          textDirection: TextDirection.rtl,
          child: Stack(children: [
            Positioned.fill(child: ch ?? const SizedBox.shrink()),
            const Positioned(
                left: 0, right: 0, bottom: 0, child: FloatingCoach()),
          ]),
        ),
        home: const Shell(initialIndex: 0),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/coach/floating.png'));
    await t.pumpWidget(const SizedBox());
    // The shell's other tabs arm their own timers; let them run out so the
    // test ends with none pending.
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('تخطي puts the coach away and gives the page its room back', (t) async {
    HomePage.testMode = true;
    HomeTracker.testMode = true;
    t.view.physicalSize = const Size(1233, 2673);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await initializeDateFormatting('ar');
    final s = AppState();
    s.themeId = 'brown';
    s.loaded = true;
    s.profile = UserProfile(
        name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
    CharacterController.instance.show(CharacterState.tasbihOpen);
    await t.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, ch) => Directionality(
          textDirection: TextDirection.rtl,
          child: Stack(children: [
            Positioned.fill(child: ch ?? const SizedBox.shrink()),
            const Positioned(
                left: 0, right: 0, bottom: 0, child: FloatingCoach()),
          ]),
        ),
        home: const Shell(initialIndex: 0),
      ),
    ));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('تخطي'), findsOneWidget);
    await t.tap(find.text('تخطي'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('تخطي'), findsNothing);
    expect(CharacterController.instance.message, isNull);
    await t.pumpWidget(const SizedBox());
    // The shell's other tabs arm their own timers; let them run out so the
    // test ends with none pending.
    await t.pump(const Duration(seconds: 6));
  });
}
