// The first-run screens, rendered on the runner itself: registration with each
// companion, the name coach card, the governorate screen (top, scrolled,
// picked) and its coach card. Real widgets, real fonts, real sprites; no
// emulator and no device image anywhere.
//
//   flutter test --update-goldens --dart-define=CAPTURE_FLOW=true \
//     test/golden/first_run_test.dart
//
// The walk lives in lib/login.dart behind CAPTURE_FLOW, compiled out of every
// published build; the pumps below land on the moments it steps through.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/login.dart';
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

/// The walk's own clock. Every pump goes through here, because the pumps that
/// let images decode also advance the walk: without counting them the frames
/// drift a step behind their moment.
class _WalkClock {
  Duration now = Duration.zero;

  Future<void> pump(WidgetTester t, Duration d) async {
    if (d > Duration.zero) await t.pump(d);
    now += d;
  }
}

/// Advance to a moment of the walk, decode whatever images are now on screen,
/// and take the frame.
Future<void> _shot(
    WidgetTester t, _WalkClock clock, String name, Duration at) async {
  await clock.pump(t, at - clock.now);
  await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)));
  await clock.pump(t, const Duration(milliseconds: 300));
  for (var pass = 0; pass < 2; pass++) {
    await t.runAsync(() async {
      for (final el in find.byType(Image).evaluate().toList()) {
        final w = el.widget as Image;
        try {
          await precacheImage(w.image, el);
        } catch (_) {}
      }
    });
    await clock.pump(t, const Duration(milliseconds: 200));
  }
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/firstrun/$name.png'));
}

Future<void> _walk(WidgetTester t, String size) async {
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: noorThemeData(),
    // main.dart lays the whole app out right-to-left; the harness has to do the
    // same or every render comes out mirrored.
    builder: (ctx, child) =>
        Directionality(textDirection: TextDirection.rtl, child: child!),
    home: LoginScreen(state: AppState()),
  ));
  final clock = _WalkClock();
  // The walk's moments: 4s companion, 8s name coach, 11s name typed,
  // 14s governorate, 17s scroll, 20s picked, 23s coach again.
  await _shot(t, clock, '$size-01-welcome-boy', const Duration(seconds: 1));
  await _shot(t, clock, '$size-02-welcome-girl', const Duration(seconds: 5));
  await _shot(t, clock, '$size-03-coach-name', const Duration(seconds: 9));
  await _shot(t, clock, '$size-04-name-typed', const Duration(seconds: 12));
  await _shot(t, clock, '$size-05-governorate-coach', const Duration(seconds: 15));
  await _shot(
      t, clock, '$size-06-governorate-scrolled', const Duration(seconds: 18));
  await _shot(
      t, clock, '$size-07-governorate-picked', const Duration(seconds: 21));
  await _shot(t, clock, '$size-08-governorate-coach-again',
      const Duration(seconds: 24));
  // Drain the character's two-second revert timers.
  await t.pump(const Duration(seconds: 30));
  await t.pumpWidget(const SizedBox());
  await t.pump();
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
  });

  testWidgets('first run, phone 360x800', (t) async {
    expect(const bool.fromEnvironment('CAPTURE_FLOW'), isTrue,
        reason: 'run with --dart-define=CAPTURE_FLOW=true');
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await _walk(t, 'phone');
  });

  testWidgets('first run, tablet 800x1280', (t) async {
    expect(const bool.fromEnvironment('CAPTURE_FLOW'), isTrue,
        reason: 'run with --dart-define=CAPTURE_FLOW=true');
    t.view.physicalSize = const Size(1600, 2560);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    await _walk(t, 'tablet');
  });
}
