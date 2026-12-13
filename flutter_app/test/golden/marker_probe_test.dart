import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/asset_packs.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/pages/mushaf.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': ['assets/fonts/IBMPlexSansArabic-Regular.ttf'],
    'NoorDisplay': ['assets/fonts/ReemKufi.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'NoorTitle': ['assets/fonts/ArefRuqaa-Regular.ttf'],
  };
  for (final e in map.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      final f = File(p);
      if (f.existsSync()) l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
  }
  final icons = File('/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting('ar');
    AssetPacks.debugRoot = Directory('/tmp/packroot');
    AssetPacks.instance.debugReset();
    AssetPacks.instance.debugSeed(state: PackState.ready);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    void mute(String n) => messenger.setMockMethodCallHandler(MethodChannel(n), (c) async => null);
    mute('xyz.luan/audioplayers.global/events');
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (c) async => null);
  });

  for (final p in [3, 118]) {
    testWidgets('probe page $p', (t) async {
      MushafReader.testMode = true;
      CharacterController.instance.rest();
      SharedPreferences.setMockInitialValues({'noor_theme': 'beige', 'mushaf_paper': 0});
      NoorTheme.current = NoorTheme.byId('beige');
      final state = AppState()..themeId = 'beige'..loaded = true;
      state.profile = UserProfile(name: 'سيف', gender: 'male', governorate: kGovernorates[21]);
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        builder: (c, ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: Scaffold(body: AppScope(state: state, child: MushafReader(initialPage: p, onBack: () {}, demoBarsHidden: true))),
      ));
      await t.pump();
      await t.runAsync(() async {
        await QcfFonts.ensure(p);
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await t.pump(const Duration(milliseconds: 200));
      await t.pump(const Duration(milliseconds: 400));
      for (var i = 0; i < 3; i++) {
        await t.runAsync(() async {
          for (final el in find.byType(Image).evaluate().toList()) {
            final w = el.widget as Image;
            try { await precacheImage(w.image, el); } catch (_) {}
          }
        });
        await t.pump(const Duration(milliseconds: 200));
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/probe/p$p.png'));
      await t.pumpWidget(const SizedBox());
      CharacterController.instance.rest();
      for (var i = 0; i < 4; i++) { await t.pump(const Duration(seconds: 3)); }
    });
  }
}
