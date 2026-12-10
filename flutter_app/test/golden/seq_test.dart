import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/audio_service.dart';
import 'package:noor_flutter/downloads.dart';
import 'package:noor_flutter/pages/home.dart';
import 'package:noor_flutter/pages/home_tracker.dart';
import 'package:noor_flutter/pages/mushaf.dart';
import 'package:noor_flutter/pages/notif_settings.dart';
import 'package:noor_flutter/pages/reciters.dart';
import 'package:noor_flutter/pages/tasbih.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/tasbih_types.dart';
import 'package:noor_flutter/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Frame sequences for the promo video: one PNG per frame at 1080x2400,
/// numbered, ready for ffmpeg. Every frame is the app's own widget tree at that
/// moment, pumped through its real animation, not an edited still.
const _afs = 'https://server8.mp3quran.net/afs/';

Future<void> _loadFonts() async {
  const map = <String, List<String>>{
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
  };
  // Icons come from the framework's own font file, which the test binding does
  // not register on its own: without this every Icon renders as a square.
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
      home: Scaffold(body: page),
    );

void _boot(WidgetTester t, Map<String, Object> prefs) {
  // The audio plugin has no implementation under flutter_test; the pages call
  // it on mount. Answer the channels so a missing plugin does not abort a
  // render that never plays anything.
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in const [
    'xyz.luan/audioplayers',
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers.global/events',
    'com.ryanheise.just_audio.methods',
    'com.ryanheise.just_audio.events',
    'com.ryanheise.just_audio.events.flutter',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(name), (c) async => null);
  }
  SharedPreferences.setMockInitialValues(prefs);
  NoorTheme.current = NoorTheme.byId('beige');
  MushafReader.testMode = true;
  NoorAudio.instance.autoPlay = false;
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3.0;
}

AppState _state() {
  final s = AppState()
    ..themeId = 'beige'
    ..loaded = true;
  s.profile = UserProfile(
      name: 'سيف', gender: 'male', governorate: kGovernorates[0]);
  return s;
}

bool _precached = false;

Future<void> _shot(WidgetTester t, String path) async {
  // precache is skipped for the mushaf: its page carries far more images than
  // any other screen and decoding them here stalls the capture.
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(path));
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting('ar');
  });

  // 4. tasbih ٣٢ -> ٣٣, the bead ring moving. Deterministic: the tap starts the
  // app's own animation and each frame is 1/30 s further into it.
  testWidgets('seq_tasbih', (t) async {
    const out = 'goldens/seq/tasbih';
    _boot(t, {
      'noor_theme': 'beige',
      'noor_tasbih_type_idx': 2,
      'noor_tasbih_counts': '{"${kTasbihTypes[2].id}": 32}',
    });
    final state = _state();
    await t.pumpWidget(_app(AppScope(state: state, child: const TasbihPage())));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await t.pump();

    await _shot(t, '$out/000.png');
    // the counter is the big round control in the middle of the dial
    // the dial is a painted circle, so tap its centre rather than a Text node
    await t.tapAt(const Offset(180, 470));
    for (var i = 1; i <= 59; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${i.toString().padLeft(3, '0')}.png');
    }
  });

  // 2. mushaf page turn: a real swipe on the real PageView, sampled at 30fps.
  testWidgets('seq_mushaf', (t) async {
    const out = 'goldens/seq/mushaf';
    _boot(t, {'noor_theme': 'beige'});
    final state = _state();
    await t.pumpWidget(_app(
        AppScope(
            state: state,
            child: MushafReader(
                initialPage: 50, onBack: () {}, demoBarsHidden: true))));
    print('DBG pumped widget');
    await t.pump();
    print('DBG first pump done');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
    print('DBG runAsync done');
    await t.pump(const Duration(milliseconds: 400));
    print('DBG second pump done');

    await _shot(t, '$out/000.png');
    print('DBG frame 000 written');
    final pv = find.byType(PageView);
    expect(pv, findsWidgets, reason: 'the mushaf is a page view');
    final box = t.getSize(pv.first);
    final g = await t.startGesture(t.getCenter(pv.first));
    for (var i = 1; i <= 20; i++) {
      await g.moveBy(Offset(-box.width / 20, 0));
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${i.toString().padLeft(3, '0')}.png');
    }
    await g.up();
    for (var i = 21; i <= 40; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${i.toString().padLeft(3, '0')}.png');
    }
  });

  // 1. prayer countdown ticking in real seconds. The ticker is off in testMode,
  // so it runs live here and each frame is one real second apart.
  testWidgets('seq_countdown', (t) async {
    const out = 'goldens/seq/countdown';
    _boot(t, {'noor_theme': 'beige'});
    HomePage.testMode = false;
    NotifSettingsPage.testMode = true;
    HomeTracker.testMode = true;
    final state = _state();
    await t.pumpWidget(_app(AppScope(state: state, child: const HomePage())));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    // The page reads its own clock, so drive that clock from the frame index:
    // 33ms of video per frame, and the one-second tick lands every 30 frames.
    final base = DateTime(2026, 12, 10, 13, 18, 1);
    HomePage.clockOverride = () => base;
    for (var i = 0; i < 120; i++) {
      HomePage.clockOverride = () => base.add(Duration(milliseconds: 33 * i));
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${i.toString().padLeft(3, '0')}.png');
    }
    HomePage.clockOverride = null;
    HomePage.testMode = true;
  });

  // 5. a surah being saved: the row's ring fills, the row turns into a tick,
  // and the saved list shows the file with its size. The progress map and the
  // index are the app's own, driven the way the downloader drives them, so the
  // frames are the real screens and not a mock-up.
  testWidgets('seq_download', (t) async {
    const out = 'goldens/seq/download';
    _boot(t, {'noor_theme': 'beige'});
    HomePage.testMode = true;
    NotifSettingsPage.testMode = true;
    HomeTracker.testMode = true;
    NoorDownloads.dirOverride = Directory.systemTemp.createTempSync('noor_seq_');
    final dl = NoorDownloads.instance..resetForTest();
    const server = 'https://server8.mp3quran.net/afs/';
    const surah = 2;
    final key = NoorDownloads.keyFor('7', server, surah);
    final state = _state();
    await t.pumpWidget(_app(AppScope(
        state: state, child: const RecitersPage(demoPhase: 'surahs'))));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    var n = 0;
    for (var i = 0; i <= 60; i++) {
      dl.setProgressForTest(key, i / 60);
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${n.toString().padLeft(3, '0')}.png');
      n++;
    }
    dl.setProgressForTest(key, null);
    dl.seed([
      NoorDownload(
        key: key,
        reciterId: '7',
        reciterName: 'مشاري راشد العفاسي',
        serverUrl: server,
        surahName: 'البقرة',
        path: '/tmp/نور/2.mp3',
        surahNum: surah,
        bytes: 24100000,
        addedAt: DateTime.now().millisecondsSinceEpoch,
      )
    ]);
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${n.toString().padLeft(3, '0')}.png');
      n++;
    }
    // A new key, or the same State is reused and the tab never changes.
    await t.pumpWidget(_app(AppScope(
        state: state,
        child: const RecitersPage(key: ValueKey('saved'), demoTab: 1))));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 33));
      await _shot(t, '$out/${n.toString().padLeft(3, '0')}.png');
      n++;
    }
    NoorDownloads.dirOverride = null;
    dl.resetForTest();
  });
}
