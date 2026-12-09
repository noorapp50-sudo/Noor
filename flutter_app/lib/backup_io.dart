import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'legacy_migration.dart';

/// Backup restore shared by the settings screen and tests.
///
/// Two file shapes are accepted:
///  1. Our own export: a flat map of SharedPreferences keys to typed values.
///  2. The ORIGINAL app's backup (rtdb.ts exportAllData):
///     {_version, _exportedAt, _uid, _cache: {...}, _localStorage: {noor_*}}
///     (v2 used _extras instead of _localStorage). The _cache tree is mapped
///     through the exact same code path as the install-over migration, and
///     the standalone noor_* keys through LegacyMigration.applyLegacyScalars.
///
/// Returns the number of top-level sections/keys restored. Throws
/// FormatException when the file is not a recognisable Noor backup, so the
/// UI can say "ملف غير صالح" instead of silently reporting success on a file
/// that carried nothing (the original failure mode this fixes).
Future<int> restoreNoorBackup(String text) async {
  final decoded = jsonDecode(text);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('not a json object');
  }
  final p = await SharedPreferences.getInstance();

  final cache = decoded['_cache'];
  final ls = decoded['_localStorage'] is Map
      ? decoded['_localStorage'] as Map
      : decoded['_extras'];
  if (cache is Map || ls is Map) {
    var restored = 0;
    if (cache is Map) {
      await LegacyMigration.applyCache(
          p, cache.map((k, v) => MapEntry('$k', v)));
      restored++;
    }
    if (ls is Map) {
      await LegacyMigration.applyLegacyScalars(
          p, ls.map((k, v) => MapEntry('$k', v)));
      restored++;
    }
    if (restored == 0) throw const FormatException('empty legacy backup');
    return restored;
  }

  // Flat export of this app: restore typed scalars, skip anything else.
  var restored = 0;
  for (final e in decoded.entries) {
    final v = e.value;
    if (v is bool) {
      await p.setBool(e.key, v);
    } else if (v is int) {
      await p.setInt(e.key, v);
    } else if (v is double) {
      await p.setDouble(e.key, v);
    } else if (v is String) {
      await p.setString(e.key, v);
    } else if (v is List) {
      await p.setStringList(e.key, v.map((x) => '$x').toList());
    } else {
      continue;
    }
    restored++;
  }
  if (restored == 0) throw const FormatException('no restorable keys');
  return restored;
}
