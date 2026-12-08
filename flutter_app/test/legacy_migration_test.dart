import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/legacy_migration.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const ch = MethodChannel('noor/migrate');

  void mockBridge(String? payload) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (call) async => payload);
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, null);
  });

  test('maps the original localStorage blob onto Flutter prefs', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = {
      'settings': {
        'app_bg_preset': 'bg9',
        'app_bg_type': 'preset',
        'app_card_opacity': 0.85,
        'app_font_scale': 1.2,
        'quran_font_size': 1.9,
        'theme': 'light',
        'notif_fajr': true,
        'notif_isha': false,
        'notif_daily': true,
        'notif_daily_hour': 14,
        'tadabbur_last_date': '2026-11-30',
        'quran_bookmark': {'surah': 2, 'ayah': 255},
        'favorite_surahs': [1, 18, 36],
        'favorite_reciters': ['afs', 'basit'],
      },
      'daily_tracker': {
        '2026-12-01': {
          'prayers': {'fajr': true, 'dhuhr': true},
          'quranWird': true,
        }
      },
      'azkar': {
        '2026-12-01': {
          '27': {'2001': 3, '2003': 1}, // orig ids -> indices 0 and 2
          '9001': {'3002': 3},
        }
      },
      'tasbih_daily': {'2026-12-01': 250},
      'tasbih_totals': {'subhan': 500},
      'tasbih_counts': {'subhan': 12},
      'tasbih_type_idx': 4,
      'hifz_results': {'2_0': 'excellent'},
      'last_surah': 18,
      'quran_completions': 2,
      'tadabbur_streak': 5,
    };
    mockBridge(jsonEncode({
      'cache': jsonEncode(cache),
      'autoplay': 'true',
      'bgCustom': 'data:image/png;base64,AAAA',
    }));

    await LegacyMigration.run();

    final p = await SharedPreferences.getInstance();
    expect(p.getBool('legacy_migrated_v1'), isTrue);
    expect(p.getString('app_bg_preset'), 'bg9');
    expect(p.getString('app_bg_type'), 'preset');
    expect(p.getDouble('app_card_opacity'), 0.85);
    expect(p.getDouble('app_font_scale'), 1.2);
    expect(p.getDouble('quran_font_size'), 1.9);
    expect(p.getString('noor_theme'), 'light');
    expect(p.getBool('notif_fajr'), isTrue);
    expect(p.getBool('notif_isha'), isFalse);
    expect(p.getBool('notif_daily'), isTrue);
    expect(p.getInt('notif_daily_hour'), 14);
    expect(p.getString('tadabbur_last_date'), '2026-11-30');
    expect(jsonDecode(p.getString('quran_bookmark')!),
        {'surah': 2, 'ayah': 255});
    expect(jsonDecode(p.getString('favorite_surahs')!), [1, 18, 36]);
    expect(jsonDecode(p.getString('favorite_reciters')!), ['afs', 'basit']);

    final tracker =
        jsonDecode(p.getString('noor_tracker_2026-12-01')!) as Map;
    expect(tracker['prayers'], {'fajr': true, 'dhuhr': true});
    expect(tracker['quranWird'], isTrue);
    expect(tracker['extra'], isEmpty);

    final azkar =
        jsonDecode(p.getString('noor_azkar_2026-12-01')!) as Map;
    expect(azkar['27/0'], 3);
    expect(azkar['27/2'], 1);
    expect(azkar['9001/1'], 3);
    expect(azkar.length, 3);

    expect(p.getInt('noor_tasbih_daily/2026-12-01'), 250);
    expect(jsonDecode(p.getString('noor_tasbih_totals')!), {'subhan': 500});
    expect(jsonDecode(p.getString('noor_tasbih_counts')!), {'subhan': 12});
    expect(p.getInt('noor_tasbih_type_idx'), 4);
    expect(p.getString('hifz_results_2_0'), 'excellent');
    expect(p.getInt('last_surah'), 18);
    expect(p.getInt('quran_completions'), 2);
    expect(p.getInt('tadabbur_streak'), 5);
    expect(p.getBool('noor_autoplay'), isTrue);
    expect(p.getString('app_bg_custom'), 'data:image/png;base64,AAAA');
  });

  test('no legacy data marks the flag and writes nothing', () async {
    SharedPreferences.setMockInitialValues({});
    mockBridge(jsonEncode({'cache': null, 'autoplay': null, 'bgCustom': null}));
    await LegacyMigration.run();
    final p = await SharedPreferences.getInstance();
    expect(p.getBool('legacy_migrated_v1'), isTrue);
    expect(p.getString('app_bg_preset'), isNull);
  });

  test('bridge failure retries then gives up after 3 attempts', () async {
    SharedPreferences.setMockInitialValues({});
    mockBridge(null);
    await LegacyMigration.run();
    var p = await SharedPreferences.getInstance();
    expect(p.getBool('legacy_migrated_v1'), isNull);
    expect(p.getInt('legacy_migrate_attempts'), 1);
    await LegacyMigration.run();
    await LegacyMigration.run();
    p = await SharedPreferences.getInstance();
    expect(p.getBool('legacy_migrated_v1'), isTrue);
  });

  test('runs only once', () async {
    SharedPreferences.setMockInitialValues({'legacy_migrated_v1': true});
    var called = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (call) async {
      called = true;
      return null;
    });
    await LegacyMigration.run();
    expect(called, isFalse);
  });
}
