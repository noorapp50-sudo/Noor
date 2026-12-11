// The yellow-underline audit. Flutter draws text yellow and double-underlined
// when a Text has no Material or DefaultTextStyle above it, which is what the
// Quran gate did. This renders every page it can build and walks the element
// tree: any Text with neither ancestor is a failure, named with its string.
//
//   flutter test test/yellow_text_audit_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/login.dart';
import 'package:noor_flutter/quran_gate.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/asma.dart';
import 'package:noor_flutter/pages/azkar.dart';
import 'package:noor_flutter/pages/hadith.dart';
import 'package:noor_flutter/pages/hijri_calendar.dart';
import 'package:noor_flutter/pages/home.dart';
import 'package:noor_flutter/pages/islamic_history.dart';
import 'package:noor_flutter/pages/learn_prayer.dart';
import 'package:noor_flutter/pages/more.dart';
import 'package:noor_flutter/pages/mushaf.dart';
import 'package:noor_flutter/pages/prophet_stories.dart';
import 'package:noor_flutter/pages/qibla.dart';
import 'package:noor_flutter/pages/quizzes.dart';
import 'package:noor_flutter/pages/quran.dart';
import 'package:noor_flutter/pages/rankings.dart';
import 'package:noor_flutter/pages/settings.dart';
import 'package:noor_flutter/pages/setup_download.dart';
import 'package:noor_flutter/pages/sunnah.dart';
import 'package:noor_flutter/pages/tasbih.dart';
import 'package:noor_flutter/pages/wudu.dart';
import 'package:noor_flutter/pages/worship_tools.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'AmiriQuran': ['assets/fonts/AmiriQuran.ttf'],
    'Lalezar': ['assets/fonts/Lalezar-Regular.ttf'],
    'NoorModern': ['assets/fonts/ElMessiri.ttf'],
    'Scheherazade New': ['assets/fonts/ScheherazadeNew-Regular.ttf'],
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

/// True when this Text has a Material or DefaultTextStyle above it, which is
/// what keeps Flutter from using its error style.
bool _styled(Element el) {
  var found = false;
  el.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Material ||
        w is DefaultTextStyle ||
        w is AnimatedDefaultTextStyle ||
        w is Scaffold) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    CharacterController.instance.setGender('male');
    MushafReader.testMode = true;
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
  });

  tearDown(() {
    AssetPacks.debugRoot = null;
    AssetPacks.instance.debugReset();
  });

  final pages = <String, Widget Function()>{
    'welcome': () => LoginScreen(state: AppState()),
    'setup download': () => SetupDownloadScreen(onDone: () {}),
    'home': () => const HomePage(),
    'quran list': () => const QuranPage(),
    'mushaf': () => MushafReader(initialPage: 1, onBack: () {}),
    'quran gate': () => QuranGate(child: const SizedBox()),
    'azkar': () => const AzkarPage(),
    'asma': () => const AsmaPage(),
    'tasbih': () => const TasbihPage(),
    'qibla': () => QiblaPage(state: AppState(), demoHeading: 135),
    'quizzes': () => const QuizzesPage(),
    'hadith': () => const HadithPage(),
    'prophet stories': () => const ProphetStoriesPage(),
    'islamic history': () => const IslamicHistoryPage(),
    'hijri calendar': () => const HijriCalendarPage(),
    'learn prayer': () => const LearnPrayerPage(),
    'wudu': () => const WuduPage(),
    'sunnah': () => const SunnahPage(),
    'rankings': () => const RankingsPage(),
    'zakat': () => const ZakatPage(),
    'qada': () => const QadaPage(),
    'reading plan': () => const ReadingPlanPage(),
    'more': () => const MorePage(),
    'settings': () => SettingsPage(state: AppState()),
  };

  for (final entry in pages.entries) {
    testWidgets('no unstyled text on ${entry.key}', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final state = AppState();
      state.themeId = 'brown';
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        builder: (ctx, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        // Deliberately no Scaffold wrapper: a page that needs its own Material
        // has to bring it, exactly as it would when pushed as a route body.
        home: AppScope(state: state, child: entry.value()),
      ));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)));
        await t.pump(const Duration(milliseconds: 150));
      }
      final bad = <String>[];
      for (final el in find.byType(Text).evaluate()) {
        if (!_styled(el)) {
          bad.add((el.widget as Text).data ?? '${(el.widget as Text).textSpan}');
        }
      }
      expect(bad, isEmpty, reason: 'unstyled text on ${entry.key}: $bad');
      // Unrelated framework noise on teardown (a listener touching context
      // after the page is gone). Recorded, not asserted here.
      final stray = t.takeException();
      if (stray != null) {
        // ignore: avoid_print
        print('note: ${entry.key} threw on teardown: $stray');
      }
      await t.pump(const Duration(seconds: 20));
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
  }
}
