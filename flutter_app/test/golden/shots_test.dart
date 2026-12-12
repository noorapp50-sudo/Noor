// Renders every screen of the app offscreen at phone size and saves the frame
// as a PNG, so light/dark/green can be looked at without a device.
//   SHOT_THEME=beige flutter test --update-goldens test/golden/shots_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/audio_service.dart';
import 'package:noor_flutter/downloads.dart';
import 'package:noor_flutter/asset_packs.dart';

import 'package:noor_flutter/pages/home.dart';
import 'package:noor_flutter/pages/home_tracker.dart';
import 'package:noor_flutter/pages/quran.dart';
import 'package:noor_flutter/pages/azkar.dart';
import 'package:noor_flutter/pages/tasbih.dart';
import 'package:noor_flutter/tasbih_types.dart';
import 'package:noor_flutter/pages/rankings.dart';
import 'package:noor_flutter/pages/more.dart';
import 'package:noor_flutter/pages/settings.dart';
import 'package:noor_flutter/pages/notif_settings.dart';
import 'package:noor_flutter/pages/qibla.dart';
import 'package:noor_flutter/pages/asma.dart';
import 'package:noor_flutter/pages/hadith.dart';
import 'package:noor_flutter/pages/sunnah.dart';
import 'package:noor_flutter/pages/hijri_calendar.dart';
import 'package:noor_flutter/pages/worship_tools.dart';
import 'package:noor_flutter/pages/mushaf.dart';
import 'package:noor_flutter/pages/reciters.dart';
import 'package:noor_flutter/pages/speed_reader.dart';
import 'package:noor_flutter/pages/hifz_test.dart';
import 'package:noor_flutter/pages/quizzes.dart';
import 'package:noor_flutter/pages/islamic_history.dart';
import 'package:noor_flutter/pages/prophet_stories.dart';
import 'package:noor_flutter/pages/learn_prayer.dart';
import 'package:noor_flutter/pages/wudu.dart';
import 'package:noor_flutter/pages/radio.dart';
import 'package:noor_flutter/pages/tv.dart';
import 'package:noor_flutter/pages/adhan.dart';
import 'package:noor_flutter/now_playing.dart';
import 'package:noor_flutter/shell.dart';
import 'package:noor_flutter/login.dart';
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

final Map<String, Widget Function(AppState)> screens = {
  '01_home': (s) => const Shell(initialIndex: 0),
  '02_quran': (s) => const Shell(initialIndex: 1),
  '03_azkar': (s) => const Shell(initialIndex: 2),
  '04_tasbih': (s) => const Shell(initialIndex: 3),
  '05_rankings': (s) => const Shell(initialIndex: 4),
  '06_more': (s) => const Shell(initialIndex: 5),
  // settings is a shell route in the original, so it keeps the bar
  '07_settings': (s) => ShellChild(page: SettingsPage(state: s)),
  '08_notif_settings': (s) =>
      ShellChild(page: NotifSettingsPage(state: s)),
  '09_qibla': (s) => QiblaPage(state: s, demoHeading: 120),
  '10_asma': (s) => const AsmaPage(),
  '11_hadith': (s) => const HadithPage(),
  '12_sunnah': (s) => const SunnahPage(),
  '13_hijri': (s) => const ShellChild(page: HijriCalendarPage()),
  '14_zakat': (s) => const ShellChild(page: ZakatPage()),
  '15_qada': (s) => const QadaPage(),
  '16_reading_plan': (s) => const ReadingPlanPage(),
  '17_reciters': (s) => const RecitersPage(),
  '18_speed_reader': (s) => const SpeedReaderPage(),
  '19_hifz': (s) => const HifzTestPage(),
  '20_quizzes': (s) => const QuizzesPage(),
  '21_history': (s) => const IslamicHistoryPage(),
  '22_prophet_stories': (s) => const ProphetStoriesPage(),
  '23_learn_prayer': (s) => const LearnPrayerPage(),
  '24_wudu': (s) => const WuduPage(),
  '25_radio': (s) => const RadioPage(),
  '26_tv': (s) => const TvPage(),
  '27_adhan': (s) => const AdhanPage(prayer: 'Maghrib'),
  '28_now_playing': (s) => const NowPlayingPage(),
  '29_hifz_question': (s) =>
      const HifzTestPage(demoScreen: 'question', demoSurah: 1, demoTest: 0),
  '30_hifz_results': (s) =>
      const HifzTestPage(demoScreen: 'results', demoSurah: 1, demoTest: 0),
  '31_reciters_favs': (s) => const RecitersPage(demoTab: 0),
  '32_reciters_dl': (s) => const RecitersPage(demoTab: 1),
  '33_reciters_surahs': (s) => const RecitersPage(demoPhase: 'surahs'),
  '40_mushaf': (s) => MushafReader(initialPage: 2, onBack: () {}),
  '41_mushaf_full': (s) => MushafReader(initialPage: 3, onBack: () {}),
  '42_mushaf_surah': (s) => MushafReader(initialPage: 50, onBack: () {}),
  '43_mushaf_p3_bars_hidden': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true),
  '44_mushaf_p50_bars_hidden': (s) => MushafReader(initialPage: 50, onBack: () {}, demoBarsHidden: true),
  '45_mushaf_118': (s) => MushafReader(initialPage: 118, onBack: () {}, demoBarsHidden: true),
  // TEMP pages for the per-page frame check (removed after the batch).
  '46_mushaf_10': (s) => MushafReader(initialPage: 10, onBack: () {}, demoBarsHidden: true),
  '47_mushaf_1': (s) => MushafReader(initialPage: 1, onBack: () {}, demoBarsHidden: true),
  '48_mushaf_2': (s) => MushafReader(initialPage: 2, onBack: () {}, demoBarsHidden: true),
  '49_mushaf_282': (s) => MushafReader(initialPage: 282, onBack: () {}, demoBarsHidden: true),
  '50_mushaf_549': (s) => MushafReader(initialPage: 549, onBack: () {}, demoBarsHidden: true),
  '51_mushaf_582': (s) => MushafReader(initialPage: 582, onBack: () {}, demoBarsHidden: true),
  '52_mushaf_604': (s) => MushafReader(initialPage: 604, onBack: () {}, demoBarsHidden: true),
  '53_mushaf_500': (s) => MushafReader(initialPage: 500, onBack: () {}, demoBarsHidden: true),
  '50_reciters_list': (s) => const RecitersPage(demoTab: 2),
  // The tasbih page inside the real shell, so the nav bar and the mini player
  // sit where they actually sit and an overlap can be seen instead of argued.
  '00_login': (s) => LoginScreen(state: s),
  '34_story_viewer': (s) => StoryViewerPage(
        prophetId: 'nuh',
        prophetName: 'نوح عليه السلام',
        events: const [
          {
            'id': 1,
            'prophet': 'nuh',
            'title': 'بداية الدعوة',
            'text':
                'أرسل الله نوحًا إلى قومه يدعوهم إلى عبادة الله وحده.\n\nلبث فيهم ألف سنة إلا خمسين عامًا، يدعوهم ليلًا ونهارًا، سرًّا وجهارًا.',
          }
        ],
        start: 0,
        audioDir: 'audio/prophets',
        audioKey: (e) => 'audio/prophets/nuh_01.ogg',
        imageKey: (e) => 'nuh_02',
        readPrefix: 'noor_story_read_nuh',
      ),
  '35_setup_download': (s) => SetupDownloadScreen(onDone: () {}),
  '70_home_ayah': (s) => const Shell(initialIndex: 0),
  '71_more_about': (s) => const Shell(initialIndex: 5),
  '72_share_logos': (s) => const ShareChooserSheet(),
  '80_fill_a': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoFill: 'a'),
  '81_fill_b': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoFill: 'b'),
  '82_fill_c': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoFill: 'c'),
  '88_tafsir': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoTafsir: (2, 7)),
  '89_sel_teal': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoSelect: (2, 7), demoSheet: false, demoSelColor: const Color(0xFF2E7D6B)),
  '90_sel_amber': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoSelect: (2, 7), demoSheet: false, demoSelColor: const Color(0xFFB8860B)),
  '91_sel_blue': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoSelect: (2, 7), demoSheet: false, demoSelColor: const Color(0xFF4A6FA5)),
  '86_sel': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoSelect: (2, 7)),
  '87_search': (s) => const QuranPage(demoTab: 3, demoSearch: 'الرحمن'),
  '83_zoom2': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true, demoZoom: 2.0),
  '84_reader_bar': (s) => MushafReader(initialPage: 3, onBack: () {}),
  '85_readmode': (s) => MushafReader(initialPage: 3, onBack: () {}, demoBarsHidden: true),
  '73_wudu': (s) => const Shell(initialIndex: 5),
  '74_hijri': (s) => const Shell(initialIndex: 5),
  '60_shell_tasbih': (s) => const Shell(initialIndex: 3),
};

const _afs = 'https://server8.mp3quran.net/afs/';

/// Favourite + downloaded data for the reciter screens, so the three tabs and
/// the per-surah download control render with content instead of an empty state.
void _seedReciterDemo() {
  SharedPreferences.setMockInitialValues({});
  NoorDownloads.instance.progress[NoorDownloads.keyFor('7', _afs, 2)] = 0.42;
  NoorDownloads.instance.seed([
    NoorDownload(
        key: NoorDownloads.keyFor('7', _afs, 1),
        reciterId: '7',
        reciterName: 'مشاري راشد العفاسي',
        serverUrl: _afs,
        surahName: 'الفاتحة',
        path: '/tmp/نور/1.mp3',
        surahNum: 1,
        bytes: 1480000,
        addedAt: 4),
    NoorDownload(
        key: NoorDownloads.keyFor('7', _afs, 18),
        reciterId: '7',
        reciterName: 'مشاري راشد العفاسي',
        serverUrl: _afs,
        surahName: 'الكهف',
        path: '/tmp/نور/18.mp3',
        surahNum: 18,
        bytes: 15400000,
        addedAt: 3),
    NoorDownload(
        key: NoorDownloads.keyFor('7', _afs, 36),
        reciterId: '7',
        reciterName: 'مشاري راشد العفاسي',
        serverUrl: _afs,
        surahName: 'يس',
        path: '/tmp/نور/36.mp3',
        surahNum: 36,
        bytes: 8700000,
        addedAt: 2),
    NoorDownload(
        key: NoorDownloads.keyFor('3', 'https://server11.mp3quran.net/sds/', 55),
        reciterId: '3',
        reciterName: 'عبدالرحمن السديس',
        serverUrl: 'https://server11.mp3quran.net/sds/',
        surahName: 'الرحمن',
        path: '/tmp/نور/55.mp3',
        surahNum: 55,
        bytes: 6100000,
        addedAt: 1),
  ]);
}

const _demoFavReciters = '{"7-0":{"key":"7-0","reciterId":"7","name":"مشاري راشد العفاسي","server":"$_afs","moshafName":"حفص عن عاصم - مرتل","country":"الكويت"},'
    '"10-0":{"key":"10-0","reciterId":"10","name":"محمود خليل الحصري","server":"https://server13.mp3quran.net/husr/","moshafName":"حفص عن عاصم - مرتل","country":"مصر"}}';

const _demoFavSurahs = '{"18":{"surahNum":18,"surahName":"الكهف","reciterId":"7","reciterName":"مشاري راشد العفاسي","serverUrl":"$_afs"},'
    '"36":{"surahNum":36,"surahName":"يس","reciterId":"7","reciterName":"مشاري راشد العفاسي","serverUrl":"$_afs"}}';

void main() {
  final themeId = Platform.environment['SHOT_THEME'] ?? 'beige';
  // Promo set: 1080x2400 at density 3, i.e. a 360x800dp phone screen, written
  // to its own folder so the golden baselines keep their own size.
  final promo = Platform.environment['SHOT_PROMO'] == '1';
  final bg = Platform.environment['SHOT_BG'];
  final only = Platform.environment['SHOT_ONLY'];

  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting('ar');
    // The mushaf page fonts live in the downloaded pack, not in the APK, so the
    // bundle has no qcf/*.ttf and the reader throws "Unable to load asset". Point
    // the pack at the extracted copy the mushaf tests use.
    if (Directory('/tmp/packroot/qcf').existsSync()) {
      AssetPacks.debugRoot = Directory('/tmp/packroot');
      AssetPacks.instance.debugReset();
      AssetPacks.instance.debugSeed(state: PackState.ready);
    }
    // audioplayers has no implementation under flutter_test; the shell builds a
    // player for the mini player, so the channels are stubbed out here rather
    // than letting the plugin's missing host fail the whole sweep.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    void mute(String name) =>
        messenger.setMockMethodCallHandler(MethodChannel(name), (c) async => null);
    // Event channels: the plugin opens one stream per player (name carries the
    // player id) plus a global one. Their `listen` call is a normal method call
    // on that channel, so answering it with null keeps the stream quiet instead
    // of throwing MissingPluginException into the test.
    mute('xyz.luan/audioplayers.global/events');
    mute('xyz.luan/audioplayers.global');
    messenger.setMockMethodCallHandler(
        const MethodChannel('xyz.luan/audioplayers'), (call) async {
      final a = call.arguments;
      final id = a is String
          ? a
          : (a is Map ? (a['playerId']?.toString()) : null);
      if (id != null && id.isNotEmpty) {
        mute('xyz.luan/audioplayers/events/$id');
      }
      if (call.method == 'create') return null;
      if (call.method == 'getDuration') return 1000;
      return null;
    });
    messenger.setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'),
        (call) async => null);
  });

  testWidgets('screens in $themeId', (t) async {
    final failed = <String>[];
    for (final e in screens.entries) {
      if (only != null && only.isNotEmpty && !only.split(',').any((o) => e.key.contains(o.trim()))) continue;
      HomePage.testMode = true;
      NotifSettingsPage.testMode = true;
      HomeTracker.testMode = true;
      final cnt = int.tryParse(Platform.environment['SHOT_COUNT'] ?? '');
      final reciterDemo =
          e.key.contains('reciters') || e.key.contains('now_playing');
      if (reciterDemo) _seedReciterDemo();
      SharedPreferences.setMockInitialValues({
        'noor_theme': themeId,
        if (e.key.contains('mushaf')) 'mushaf_paper': 0,
        if (cnt != null) 'noor_tasbih_type_idx': 2,
        if (cnt != null)
          'noor_tasbih_counts': '{"${kTasbihTypes[2].id}": $cnt}',
        if (reciterDemo) 'favorite_reciters': _demoFavReciters,
        if (reciterDemo) 'favorite_surahs': _demoFavSurahs,
      });
      NoorTheme.current = NoorTheme.byId(themeId);
      // Screens before the mushaf (the download setup in particular) can move
      // the pack's state, and then every mushaf page renders with an empty
      // panel. Put the pack back to ready before each screen is pumped.
      if (Directory('/tmp/packroot/qcf').existsSync()) {
        AssetPacks.debugRoot = Directory('/tmp/packroot');
        AssetPacks.instance.debugReset();
        AssetPacks.instance.debugSeed(state: PackState.ready);
      }
      final state = AppState();
      state.themeId = themeId;
      state.loaded = true;
      if (bg != null && bg.isNotEmpty) {
        state.bgType = 'preset';
        state.bgPreset = bg;
        noorPhotoActive = true;
      } else {
        noorPhotoActive = false;
      }
      state.profile = UserProfile(
          name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
      final wEnv = int.tryParse(Platform.environment['SHOT_W'] ?? '');
      final hEnv = int.tryParse(Platform.environment['SHOT_H'] ?? '');
      t.view.physicalSize = (wEnv != null && hEnv != null)
          ? Size(wEnv.toDouble(), hEnv.toDouble())
          : (promo ? const Size(1080, 2400) : const Size(1233, 2673));
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      try {
        if (e.key.contains('now_playing')) {
          NoorAudio.instance.seedDemo();
          // the promo shot is the offline one: same surah, played from the file
          if (reciterDemo) NoorAudio.instance.playingLocal = true;
        }
        Widget page = AppScope(state: state, child: e.value(state));
        if (bg != null && bg.isNotEmpty) {
          // Same stack main.dart puts under the whole app: photo, scrim, page.
          page = Stack(children: [
            Positioned.fill(
                child: Image.asset('assets/images/bg/$bg.webp',
                    fit: BoxFit.cover)),
            Positioned.fill(
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: noorBgScrimColors())))),
            Positioned.fill(child: page),
          ]);
        }
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: noorThemeData(transparentScaffold: bg != null),
          // main.dart wraps the whole app in RTL; without this the harness
          // lays every screen out left-to-right and the renders are mirrored.
          // A phone screen has a status bar. flutter_test reports zero padding,
          // so a header that sits below the status bar on a device sat flush at
          // the top edge here and its title looked clipped. Give every frame the
          // padding a real device reports.
          // main.dart puts AppScope above the Navigator so pushed routes can
          // read it; the harness has to do the same or a section opened from
          // المزيد throws 'AppScope missing'.
          builder: (ctx, child) => AppScope(
              state: state,
              child: MediaQuery(
                  data: MediaQuery.of(ctx).copyWith(
                      padding: const EdgeInsets.only(top: 24, bottom: 12),
                      viewPadding:
                          const EdgeInsets.only(top: 24, bottom: 12)),
                  child: Directionality(
                      textDirection: TextDirection.rtl, child: child!))),
          home: Scaffold(body: page),
        ));
        await t.pump();
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 900)));
        await t.pump(const Duration(milliseconds: 400));
        // Asset images decode asynchronously; without this the frame can be
        // captured with empty picture boxes. Decode what is on screen, twice
        // over so lazily built list items are covered too.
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
        // Some fixes live below the fold: the ايه اليوم card on the home list
        // and the About card at the end of المزيد. Scroll to the thing the
        // render is meant to prove instead of capturing the top of the screen.
        if (e.key.contains('home_ayah') || e.key.contains('more_about')) {
          final target = e.key.contains('home_ayah')
              ? find.text('آية اليوم')
              : find.textContaining('Noor App');
          final sc = e.key.contains('home_ayah')
              ? find.byType(Scrollable).last
              : find.byType(Scrollable).first;
          try {
            await t.scrollUntilVisible(target, 300,
                scrollable: sc, maxScrolls: 60);
            // scrollUntilVisible parks the target on the frame edge; pull the
            // list back a little so the whole card sits in the frame.
            await t.drag(sc, const Offset(0, 130));
            await t.pump(const Duration(milliseconds: 400));
          } catch (err) {
            // ignore: avoid_print
            print('SCROLL FAILED ${e.key}: $err');
          }
        }
        // The gray-screen fix is about navigation: tap the المزيد row and let
        // the render prove the section opens on a real page, not the fallback.
        const taps = {'73_wudu': 'الوضوء', '74_hijri': 'التقويم الهجري'};
        final tapLabel = taps[e.key];
        if (tapLabel != null) {
          final sc = find.byType(Scrollable).first;
          final target = find.text(tapLabel).first;
          try {
            await t.scrollUntilVisible(target, 240,
                scrollable: sc, maxScrolls: 60);
            await t.pump(const Duration(milliseconds: 300));
            await t.tap(target, warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 400));
            await t.runAsync(() =>
                Future<void>.delayed(const Duration(milliseconds: 500)));
            await t.pump(const Duration(milliseconds: 600));
          } catch (err) {
            // ignore: avoid_print
            print('TAP FAILED ${e.key}: $err');
          }
        }
        // Scrolling builds cards that were not in the tree for the precache
        // pass above (the About logo), so decode again now that they exist.
        for (var pass = 0; pass < 2; pass++) {
          await t.runAsync(() async {
            for (final el in find.byType(Image).evaluate().toList()) {
              final w = el.widget as Image;
              try {
                await precacheImage(w.image, el);
              } catch (_) {}
            }
          });
          await t.pump(const Duration(milliseconds: 250));
        }
        await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(promo
                ? 'goldens/promo/${themeId}_${e.key}.png'
                : 'goldens/shots/${themeId}${bg == null ? '' : '_bg'}_${e.key}.png'));
      } catch (err) {
        failed.add('${e.key}: $err');
      }
      await t.pumpWidget(const SizedBox());
      await t.pump();
      // The mascot schedules a two second revert timer when a screen makes it
      // react; left pending it fails the sweep on flutter_test's "a timer is
      // still pending" check even though the frame was captured fine.
      CharacterController.instance.rest();
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 3));
      }
    }
    if (failed.isNotEmpty) {
      // ignore: avoid_print
      print('SCREENS THAT DID NOT RENDER:');
      for (final f in failed) {
        // ignore: avoid_print
        print(' - $f');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 12)));
}
