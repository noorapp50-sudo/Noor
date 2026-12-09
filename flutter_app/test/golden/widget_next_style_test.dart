import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A mockup of the Android home-screen "next prayer" widget
/// (android/app/src/main/res/layout/widget_next.xml), redrawn in the style the
/// widget is being moved to: the background of the prayer it counts down to,
/// with the ink that background needs.
///
/// This is a mockup, not a screenshot of a running launcher: it reproduces the
/// XML's sizes, colours and fonts at 3x so the style can be judged before the
/// RemoteViews layout is touched.

Future<void> _loadFonts() async {
  const map = {
    'NoorTitle': [
      'assets/fonts/ArefRuqaa-Regular.ttf',
      'assets/fonts/ArefRuqaa-Bold.ttf',
    ],
  };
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

class _Ink {
  final String bg;
  final Color ink;
  final Color muted;
  final Color rule; // divider above the cells
  final Color hair; // divider between cells
  final List<Color> scrim;
  const _Ink(this.bg, this.ink, this.muted, this.rule, this.hair, this.scrim);
}

/// One entry per prayer: the background chosen for it, and the ink that
/// background needs.
const _ink = <String, _Ink>{
  'Fajr': _Ink('assets/images/adhan/p15_02.png', Color(0xFF1E1710),
      Color(0xFF6F6350), Color(0x4D1E1710), Color(0x291E1710),
      [Color(0x40FBF6EA), Color(0x66FBF6EA), Color(0x33EFE7D6)]),
  'Dhuhr': _Ink('assets/images/adhan/p15_05.png', Color(0xFF1E1710),
      Color(0xFF4E5834), Color(0x4D1E1710), Color(0x291E1710),
      [Color(0x40FBF6EA), Color(0x66FBF6EA), Color(0x33EFE7D6)]),
  'Asr': _Ink('assets/images/adhan/p15_07.png', Color(0xFFFBF6EA),
      Color(0xFFE4D5BC), Color(0x66FBF6EA), Color(0x3DFBF6EA),
      [Color(0x33000000), Color(0x59000000), Color(0x4D000000)]),
  'Maghrib': _Ink('assets/images/adhan/p15_10.png', Color(0xFFFBF6EA),
      Color(0xFFE4D5BC), Color(0x66FBF6EA), Color(0x3DFBF6EA),
      [Color(0x33000000), Color(0x59000000), Color(0x4D000000)]),
  'Isha': _Ink('assets/images/adhan/p15_13.png', Color(0xFFFBF6EA),
      Color(0xFFE4D5BC), Color(0x66FBF6EA), Color(0x3DFBF6EA),
      [Color(0x33000000), Color(0x59000000), Color(0x4D000000)]),
};

/// The widget at 2x2 cells, drawn at the launcher's real 155dp and placed on a
/// phone-width canvas so it is judged at the size it will be seen.
const _widgetDp = 155.0;
const _phoneDp = 411.0;

Widget _widget(String prayer, String name, String h, String m, String s,
    String at, _Ink spec) {
  final unit = TextStyle(
      fontFamily: 'Tajawal', fontSize: 7, height: 1.1, color: spec.muted);
  Widget cell(String v, String u) => Expanded(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(v,
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                  height: 1.05,
                  color: spec.ink)),
          const SizedBox(height: 1),
          Text(u, style: unit),
        ]),
      );
  Widget hair() => Container(width: 1, height: 30, color: spec.hair);

  return Container(
    width: _widgetDp,
    height: _widgetDp,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: spec.rule, width: 1),
      boxShadow: const [
        BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 5))
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(fit: StackFit.expand, children: [
      Image.asset(spec.bg, fit: BoxFit.cover, alignment: Alignment.topCenter),
      DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: spec.scrim,
                  stops: const [0.0, 0.45, 1.0]))),
      Padding(
        padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('الصلاة القادمة',
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w700,
                      fontSize: 8,
                      letterSpacing: 0.96,
                      color: spec.muted)),
              Text(name,
                  style: TextStyle(
                      fontFamily: 'NoorTitle',
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                      height: 1.15,
                      color: spec.ink)),
              const SizedBox(height: 3),
              Container(height: 1, color: spec.rule),
              Row(children: [
                cell(h, 'ساعة'),
                hair(),
                cell(m, 'دقيقة'),
                hair(),
                cell(s, 'ثانية'),
              ]),
              Container(height: 1, color: spec.rule),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Container(height: 1, color: spec.hair)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(at,
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.w700,
                          fontSize: 8,
                          letterSpacing: 0.48,
                          color: spec.muted)),
                ),
                Expanded(child: Container(height: 1, color: spec.hair)),
              ]),
            ]),
      ),
    ]),
  );
}

/// (golden name, prayer, name shown, h, m, s, adhan line)
const _rows = [
  ('next_fajr', 'Fajr', 'الفجر', '٠٦', '٥٦', '٠٣', 'الأذان ٥:١٢ ص'),
  ('next_dhuhr', 'Dhuhr', 'الظهر', '٠٢', '١٤', '٤٠', 'الأذان ١٢:٠٤ م'),
  ('next_asr', 'Asr', 'العصر', '٠١', '٠٧', '١٢', 'الأذان ٣:٢٣ م'),
  ('next_maghrib', 'Maghrib', 'المغرب', '٠٠', '٤٢', '٥٥', 'الأذان ٤:٤٥ م'),
  ('next_isha', 'Isha', 'العشاء', '٠٣', '١٨', '٠٩', 'الأذان ٦:٥٣ م'),
];

void main() {
  setUpAll(_loadFonts);

  for (final r in _rows) {
    testWidgets('widget style ${r.$1}', (t) async {
      t.view.physicalSize = const Size(660, 660);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final spec = _ink[r.$2]!;
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ColoredBox(
            color: const Color(0xFF2A2118),
            child: Center(
                child: _widget(r.$2, r.$3, r.$4, r.$5, r.$6, r.$7, spec)),
          ),
        ),
      ));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
      await t.pump(const Duration(milliseconds: 200));
      while (t.takeException() != null) {}
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/${r.$1}.png'));
    });
  }
}
