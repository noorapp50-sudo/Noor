// The tasbih type chips: tapping one must switch the dhikr, not count.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/app_scope.dart';
import 'package:noor_flutter/character.dart';
import 'package:noor_flutter/state.dart';
import 'package:noor_flutter/theme.dart';
import 'package:noor_flutter/tasbih_types.dart';
import 'package:noor_flutter/pages/tasbih.dart';

void main() {
  testWidgets('a type chip switches the dhikr', (t) async {
    SharedPreferences.setMockInitialValues({'noor_theme': 'brown'});
    NoorTheme.current = NoorTheme.byId('brown');
    CharacterController.instance.rest();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final s = AppState();
    s.themeId = 'brown';
    await t.pumpWidget(AppScope(
      state: s,
      child: MaterialApp(
        theme: noorThemeData(),
        builder: (c, ch) =>
            Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: const Scaffold(body: TasbihPage()),
      ),
    ));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump(const Duration(milliseconds: 200));

    String current() {
      for (final e in find.byType(Text).evaluate()) {
        final d = (e.widget as Text).data;
        if (d != null && kTasbihTypes.any((x) => x.text == d)) return d;
      }
      return '<none>';
    }

    // ignore: avoid_print
    print('BEFORE ${current()}');
    final chip = find.text(kTasbihTypes[1].label);
    // ignore: avoid_print
    print('CHIP found=${chip.evaluate().length}');
    if (chip.evaluate().isNotEmpty) {
      await t.ensureVisible(chip.first);
      await t.pump();
      await t.tap(chip.first, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
    }
    // ignore: avoid_print
    print('AFTER ${current()}');
    expect(current(), kTasbihTypes[1].text,
        reason: 'the chip should switch the dhikr to ${kTasbihTypes[1].label}');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });
}
