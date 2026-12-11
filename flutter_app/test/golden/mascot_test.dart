// The mascot on the screens that did not have it: the tasbih at its two
// stops, a finished azkar chapter, the qibla dial on open, and the reader's
// first-open line. Rendered on the runner, no emulator.
//
//   flutter test --update-goldens --dart-define=CAPTURE_FLOW=true \
//     test/golden/mascot_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/azkar.dart';
import 'package:noor_flutter/pages/tasbih.dart';
import 'package:noor_flutter/pages/qibla.dart';
import 'package:noor_flutter/pages/mushaf.dart';
import 'package:noor_flutter/pages/quran.dart';
import 'package:noor_flutter/pages/quizzes.dart';
import 'package:noor_flutter/pages/adhan_styles.dart';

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
    'AmiriQuran': [
      'assets/fonts/AmiriQuran.ttf',
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ],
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


Widget _wrap(AppState s, Widget page) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      builder: (ctx, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: Scaffold(body: AppScope(state: s, child: page)),
    );

/// The dhikr text is set in AmiriQuran, which the FontLoader alone did not put
/// on the canvas: register the file under its family name directly.
Future<void> _forceQuranFace() async {
  final f = File('assets/fonts/AmiriQuran.ttf');
  if (!f.existsSync()) return;
  await ui.loadFontFromList(f.readAsBytesSync(), fontFamily: 'AmiriQuran');
}

/// Lets the page settle: the quiz reads its questions from an asset, so its
/// first frames are a skeleton.
Future<void> _settle(WidgetTester t, {int ticks = 12}) async {
  for (var i = 0; i < ticks; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)));
  await t.pump(const Duration(milliseconds: 300));
  for (var pass = 0; pass < 2; pass++) {
    await t.runAsync(() async {
      for (final el in find.byType(Image).evaluate().toList()) {
        final w = el.widget as Image;
        try {
          await precacheImage(w.image, el);
        } catch (_) {}
      }
    });
    await t.pump(const Duration(milliseconds: 200));
  }
  await expectLater(find.byType(MaterialApp),
      matchesGoldenFile('goldens/mascot/$name.png'));
}

AppState _state() {
  final s = AppState();
  s.themeId = 'brown';
  s.loaded = true;
  s.profile = UserProfile(
      name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
  return s;
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await _forceQuranFace();
    await initializeDateFormatting('ar');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    // The reader's audio side is a plugin; nothing here needs it.
    MushafReader.testMode = true;
  });

  testWidgets('tasbih, the thirty-three stop', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), const TasbihPage()));
    await t.pump(const Duration(milliseconds: 400));
    CharacterController.instance.show(CharacterState.tasbih33);
    await _shot(t, 'tasbih-33');
    // drain the character's two-second revert timer
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('azkar, a chapter closed', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), const AzkarPage()));
    await t.pump(const Duration(milliseconds: 400));
    CharacterController.instance.show(CharacterState.azkarDone);
    await _shot(t, 'azkar-done');
    // drain the character's two-second revert timer
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('qibla, the calibration line', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), QiblaPage(state: _state(), demoHeading: 120)));
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, 'qibla-calibrate');
    // drain the character's two-second revert timer
    await t.pump(const Duration(seconds: 5));
  });

  /// Taps the first card on a quiz screen: the cards are GestureDetectors
  /// around a title and a small subtitle.
  Future<void> tapFirstCard(WidgetTester t) async {
    final sub = find.textContaining('موضوع');
    final target = sub.evaluate().isNotEmpty
        ? find.ancestor(of: sub.first, matching: find.byType(GestureDetector)).first
        : find.byType(GestureDetector).first;
    await t.tap(target);
    await t.pump(const Duration(milliseconds: 500));
  }

  testWidgets('quiz, the encouraging face', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), const QuizzesPage()));
    await _settle(t);
    final cat = find.text('العقيدة');
    if (cat.evaluate().isNotEmpty) {
      await t.tap(cat.first);
      await _settle(t, ticks: 6);
    }
    final topic = find.textContaining('مستويات');
    if (topic.evaluate().isNotEmpty) {
      await t.tap(topic.first);
      await _settle(t, ticks: 6);
    }
    final lvl = find.text('المستوى الأول');
    if (lvl.evaluate().isNotEmpty) {
      await t.tap(lvl.first);
      await _settle(t, ticks: 6);
    }
    CharacterController.instance.show(CharacterState.quizWrongAgain);
    await _shot(t, 'quiz-encouraging');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('quiz, the verdict', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), const QuizzesPage()));
    await _settle(t);
    // Walk the real screens: category, topic, level.
    final cat = find.text('العقيدة');
    if (cat.evaluate().isNotEmpty) {
      await t.tap(cat.first);
      await t.pump(const Duration(milliseconds: 500));
    }
    await _settle(t, ticks: 6);
    final topic = find.textContaining('مستويات');
    if (topic.evaluate().isNotEmpty) {
      await t.tap(topic.first);
      await t.pump(const Duration(milliseconds: 500));
    }
    await _settle(t, ticks: 6);
    final lvl = find.text('المستوى الأول');
    if (lvl.evaluate().isNotEmpty) {
      await t.tap(lvl.first);
      await t.pump(const Duration(milliseconds: 700));
    }
    // Answer every question the way a person would, then read the verdict.
    for (var i = 0; i < 30; i++) {
      final done = find.text('عرض النتيجة');
      if (done.evaluate().isNotEmpty) {
        await t.tap(done.first);
        await t.pump(const Duration(milliseconds: 500));
        break;
      }
      final opt = find.text('أ');
      if (opt.evaluate().isEmpty) break;
      await t.tap(opt.first);
      await t.pump(const Duration(milliseconds: 200));
      final next = find.text('السؤال التالي');
      if (next.evaluate().isNotEmpty) {
        await t.tap(next.first);
        await t.pump(const Duration(milliseconds: 200));
      }
    }
    await _shot(t, 'quiz-verdict');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('adhan, the face in the corner', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(
        _state(),
        AdhanStyle(
          style: AdhanStyle.styleForPrayer('Fajr'),
          prayer: 'Fajr',
          timeLabel: '٥:٢٣ ص',
          onClose: () {},
        )));
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, 'adhan-corner-face');
  });

  testWidgets('quran tab, the first line', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), const QuranPage()));
    await t.pump(const Duration(milliseconds: 600));
    await _shot(t, 'quran-first-line');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('mushaf, the first open', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(_state(), MushafReader(initialPage: 2, onBack: () {})));
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, 'mushaf-first-open');
    // drain the character's two-second revert timer
    await t.pump(const Duration(seconds: 5));
  });
}
