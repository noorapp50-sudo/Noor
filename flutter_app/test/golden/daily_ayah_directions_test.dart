// Two directions for the آية اليوم card on the home screen, rendered for a
// decision rather than shipped: the card is being rebuilt, not restyled.
//
//   flutter test --update-goldens test/golden/daily_ayah_directions_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/daily_ayahs_data.dart';
import 'package:noor_flutter/theme.dart';

Future<void> _loadFonts() async {
  const map = {
    'Tajawal': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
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

const _ayah = DailyAyah(
  'الشرح',
  5,
  'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
);

/// A. The verse as a passage on the page: no panel, no toolbar. A hairline
/// above, the ayah set large and centred, one quiet reference line under it,
/// and the two actions as icons at the end of that line.
class DirectionA extends StatelessWidget {
  const DirectionA({super.key});
  @override
  Widget build(BuildContext context) {
    final line = NoorColors.accent.withValues(alpha: 0.45);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(height: 1, color: line),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.auto_awesome, size: 13,
              color: NoorColors.accent.withValues(alpha: 0.8)),
          const SizedBox(width: 6),
          Text('آية اليوم',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 11.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                  color: NoorColors.accent.withValues(alpha: 0.9))),
        ]),
        const SizedBox(height: 12),
        Text(_ayah.text,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontSize: 27,
                height: 1.9,
                color: NoorColors.fg)),
        const SizedBox(height: 14),
        Row(children: [
          const SizedBox(width: 4),
          Text('سورة ${_ayah.surah} · الآية ${_ayah.ayah}',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 11.5,
                  color: NoorColors.mutedFg)),
          const Spacer(),
          Icon(Icons.copy_rounded, size: 17, color: NoorColors.mutedFg),
          const SizedBox(width: 18),
          Icon(Icons.ios_share_rounded, size: 17, color: NoorColors.mutedFg),
          const SizedBox(width: 4),
        ]),
        const SizedBox(height: 16),
        Container(height: 1, color: line),
      ]),
    );
  }
}

/// B. The verse in a margin panel: a cream plate with a double gold rule, the
/// ayah centred inside it, an ornament between the text and its reference,
/// and the two actions as small round buttons in the panel's corner.
class DirectionB extends StatelessWidget {
  const DirectionB({super.key});
  @override
  Widget build(BuildContext context) {
    final gold = NoorColors.accent;
    return Container(
      decoration: BoxDecoration(
        color: NoorColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gold.withValues(alpha: 0.55), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: gold.withValues(alpha: 0.30)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(children: [
          Row(children: [
            Text('آية اليوم',
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: gold)),
            const Spacer(),
            _round(Icons.copy_rounded, gold),
            const SizedBox(width: 8),
            _round(Icons.ios_share_rounded, gold),
          ]),
          const SizedBox(height: 10),
          Text(_ayah.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Scheherazade New',
                  fontSize: 25,
                  height: 1.95,
                  color: NoorColors.fg)),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 34, height: 1, color: gold.withValues(alpha: 0.4)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.brightness_1, size: 5, color: gold),
            ),
            Container(width: 34, height: 1, color: gold.withValues(alpha: 0.4)),
          ]),
          const SizedBox(height: 8),
          Text('سورة ${_ayah.surah} · الآية ${_ayah.ayah}',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 11.5,
                  color: NoorColors.mutedFg)),
        ]),
      ),
    );
  }

  Widget _round(IconData icon, Color gold) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: gold.withValues(alpha: 0.12),
          border: Border.all(color: gold.withValues(alpha: 0.35)),
        ),
        child: Icon(icon, size: 14, color: gold),
      );
}

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
  });

  for (final entry in const {
    'A': DirectionA(),
    'B': DirectionB(),
  }.entries) {
    testWidgets('direction ${entry.key}', (t) async {
      t.view.physicalSize = const Size(1080, 1000);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: noorThemeData(),
        builder: (ctx, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          backgroundColor: NoorColors.bg,
          body: Padding(
            padding: const EdgeInsets.all(18),
            child: Align(alignment: Alignment.topCenter, child: entry.value),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/ayah/day-${entry.key}.png'));
    });
  }
}
