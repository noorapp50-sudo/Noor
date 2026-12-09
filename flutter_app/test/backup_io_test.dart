import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/backup_io.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('flat export (this app) restores typed values', () async {
    SharedPreferences.setMockInitialValues({});
    final flat = {
      'noor_theme': 'dark',
      'notif_fajr': true,
      'notif_daily_hour': 14,
      'quran_font_size': 1.9,
      'quran_bookmark': jsonEncode({'surah': 2, 'ayah': 255}),
      'some_list': ['a', 'b'],
    };
    final n = await restoreNoorBackup(jsonEncode(flat));
    expect(n, 6);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('noor_theme'), 'dark');
    expect(p.getBool('notif_fajr'), true);
    expect(p.getInt('notif_daily_hour'), 14);
    expect(p.getDouble('quran_font_size'), 1.9);
    expect(jsonDecode(p.getString('quran_bookmark')!)['ayah'], 255);
    expect(p.getStringList('some_list'), ['a', 'b']);
  });

  test('original app v3 backup restores through the migration mapping',
      () async {
    SharedPreferences.setMockInitialValues({});
    final legacy = {
      '_version': 3,
      '_exportedAt': '2026-12-09T00:00:00.000Z',
      '_uid': 'abc123',
      '_cache': {
        'settings': {
          'theme': 'light',
          'notif_fajr': true,
          'notif_daily_hour': 14,
          'quran_bookmark': {'surah': 18, 'ayah': 1},
          'favorite_surahs': [1, 18],
        },
        'daily_tracker': {
          '2026-12-01': {
            'prayers': {'fajr': true},
            'quranWird': true,
          }
        },
        'tasbih_daily': {'2026-12-01': 250},
        'tasbih_type_idx': 4,
        'last_surah': 18,
      },
      '_localStorage': {
        'noor_uid': 'abc123',
        'noor_autoplay': 'true',
        'noor_hijri_adjust': '-1',
        'noor_hifz_reciter_id': 'afs',
        'app_bg_custom': 'data:image/jpeg;base64,xxxx',
        'noor_pt_2026-12-09': '{"cached":true}',
      },
    };
    final n = await restoreNoorBackup(jsonEncode(legacy));
    expect(n, 2);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('noor_theme'), 'light');
    expect(p.getBool('notif_fajr'), true);
    expect(p.getInt('notif_daily_hour'), 14);
    expect(jsonDecode(p.getString('quran_bookmark')!)['surah'], 18);
    expect(jsonDecode(p.getString('favorite_surahs')!), [1, 18]);
    final tracker =
        jsonDecode(p.getString('noor_tracker_2026-12-01')!);
    expect(tracker['prayers']['fajr'], true);
    expect(p.getInt('noor_tasbih_daily/2026-12-01'), 250);
    expect(p.getInt('noor_tasbih_type_idx'), 4);
    expect(p.getInt('last_surah'), 18);
    // standalone localStorage keys
    expect(p.getBool('noor_autoplay'), true);
    expect(p.getInt('noor_hijri_adjust'), -1);
    expect(p.getString('noor_hifz_reciter_id'), 'afs');
    expect(p.getString('app_bg_custom'), 'data:image/jpeg;base64,xxxx');
    // uid and transient caches must NOT be restored
    expect(p.getString('noor_uid'), isNull);
    expect(p.getString('noor_pt_2026-12-09'), isNull);
  });

  test('original app v2 backup (_extras) restores scalars', () async {
    SharedPreferences.setMockInitialValues({});
    final v2 = {
      '_version': 2,
      '_cache': {'tasbih_type_idx': 2},
      '_extras': {'noor_hijri_adjust': '1'},
    };
    await restoreNoorBackup(jsonEncode(v2));
    final p = await SharedPreferences.getInstance();
    expect(p.getInt('noor_tasbih_type_idx'), 2);
    expect(p.getInt('noor_hijri_adjust'), 1);
  });

  test('rejects files that carry no restorable data', () async {
    SharedPreferences.setMockInitialValues({});
    expect(() => restoreNoorBackup('not json at all'), throwsFormatException);
    expect(() => restoreNoorBackup('{}'), throwsFormatException);
    // any flat map with scalar keys is a valid flat backup by definition
    // a json array is not a backup
    expect(() => restoreNoorBackup('[1,2,3]'), throwsFormatException);
  });
}
