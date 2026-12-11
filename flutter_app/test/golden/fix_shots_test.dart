// The screens this round of fixes touches, one file each: the two onboarding
// steps without a skip, the new setup download step in its states, and every
// place the audio pack is offered.
//
//   flutter test --update-goldens --dart-define=CAPTURE_FLOW=true \
//     test/golden/fix_shots_test.dart
import 'dart:io';

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/login.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/asma.dart';
import 'package:noor_flutter/pages/azkar.dart';
import 'package:noor_flutter/pages/islamic_history.dart';
import 'package:noor_flutter/pages/setup_download.dart';
import 'package:noor_flutter/pages/story_viewer.dart';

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

Widget _app(Widget page) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: noorThemeData(),
      builder: (ctx, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: page,
    );

Widget _scoped(Widget page, AppState s) => _app(
    Scaffold(body: AppScope(state: s, child: page)));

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
      matchesGoldenFile('goldens/fix/$name.png'));
}

AppState _state() {
  final s = AppState();
  s.themeId = 'brown';
  return s;
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
    StoryViewerPage.audioEnabled = false;
    // A pack root with the fonts already unpacked, and no audio: the state a
    // phone is in right after the mandatory download.
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
  });

  tearDown(() {
    AssetPacks.debugRoot = null;
    AssetPacks.instance.debugReset();
  });

  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
  }

  Future<void> settle(WidgetTester t, {int ticks = 8}) async {
    for (var i = 0; i < ticks; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('welcome has no skip', (t) async {
    await phone(t);
    await t.pumpWidget(_app(LoginScreen(state: _state())));
    await _shot(t, '01-welcome');
    expect(find.text('تخطي'), findsNothing);
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('governorate has no skip', (t) async {
    await phone(t);
    await t.pumpWidget(_app(LoginScreen(state: _state())));
    await t.enterText(find.byType(TextField).first, 'سيف');
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('يلا نبدأ'));
    await t.pump(const Duration(milliseconds: 600));
    await _shot(t, '02-governorate');
    expect(find.text('تخطي'), findsNothing);
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('setup download, nothing on the phone yet', (t) async {
    await phone(t);
    AssetPacks.instance.debugReset();
    await t.pumpWidget(_app(SetupDownloadScreen(onDone: () {})));
    await _shot(t, '03-setup-empty');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('setup download, fonts coming down', (t) async {
    await phone(t);
    AssetPacks.instance.debugReset();
    AssetPacks.instance
        .debugSeed(state: PackState.downloading, have: 32000000, speed: 520000);
    await t.pumpWidget(_app(SetupDownloadScreen(onDone: () {})));
    await _shot(t, '04-setup-downloading');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('azkar offers the audio pack', (t) async {
    await phone(t);
    await t.pumpWidget(_scoped(const AzkarPage(), _state()));
    await settle(t);
    await _shot(t, '05-azkar-list');
    // Into a chapter, and open one dua: that is where the clip sits.
    final chapter = find.text('أذكار الصباح');
    if (chapter.evaluate().isNotEmpty) {
      await t.tap(chapter.first);
      await settle(t, ticks: 12);
      final row = find.byType(GestureDetector);
      if (row.evaluate().length > 2) {
        await t.tap(row.at(1));
        await settle(t, ticks: 8);
      }
      await _shot(t, '05b-azkar-dua');
    }
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('asma offers the audio pack', (t) async {
    await phone(t);
    await t.pumpWidget(_scoped(const AsmaPage(), _state()));
    await settle(t);
    await _shot(t, '06-asma-list');
    // The name's own screen, where the clip lives.
    final card = find.text('الرحمن');
    if (card.evaluate().isNotEmpty) {
      await t.tap(card.first);
      await settle(t, ticks: 10);
      await _shot(t, '06b-asma-name');
    }
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('islamic history offers the audio pack', (t) async {
    await phone(t);
    await t.pumpWidget(_scoped(const IslamicHistoryPage(), _state()));
    await settle(t);
    await _shot(t, '07-history-audio');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('a story offers its narration', (t) async {
    await phone(t);
    // The real story body, loaded from the same asset the app ships. A fixture
    // here once read "نص تجريبي" and it looked like the app's own copy.
    final raw = await rootBundle.loadString('assets/data/prophet-shuayb.json');
    final events = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    await t.pumpWidget(_scoped(
        StoryViewerPage(
          prophetId: 'shuayb',
          prophetName: 'شعيب',
          events: events,
          start: 0,
          audioDir: 'audio/prophets',
          audioKey: (e) => 'audio/prophets/shuayb_02.ogg',
          imageKey: (_) => 'adam_02',
          readPrefix: 'noor_story_read_shuayb',
        ),
        _state()));
    await settle(t);
    await _shot(t, '08-story-audio');
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
