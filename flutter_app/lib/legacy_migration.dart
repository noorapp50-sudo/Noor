import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'azkar_id_order.dart';

/// One-time migration of user data from the original Capacitor app.
///
/// The original kept everything in the WebView localStorage of origin
/// https://localhost, mostly inside one JSON blob (`noor_rtdb_cache_{uid}`).
/// That storage survives the in-place update; the `noor/migrate` channel
/// reads it once through an offscreen WebView, and this class maps the old
/// dot-path tree onto the Flutter SharedPreferences keys. Idempotent: every
/// write is a plain overwrite, so a retry after a partial failure is safe.
class LegacyMigration {
  static const _ch = MethodChannel('noor/migrate');
  static const _flag = 'legacy_migrated_v1';
  static const _attempts = 'legacy_migrate_attempts';

  /// CI-only control channel: the migration test relaunches the app with an
  /// intent that clears the flag and asks the running isolate to re-run the
  /// migration (a warm second launch never re-executes main()). Inert unless
  /// the native side passes the test-only intent extras.
  static const _ctl = MethodChannel('noor/migrate_ctl');
  static bool _ctlRegistered = false;
  static void registerControl() {
    if (_ctlRegistered) return;
    _ctlRegistered = true;
    _ctl.setMethodCallHandler((call) async {
      if (call.method == 'run') {
        await run();
        return true;
      }
      return null;
    });
  }

  static Future<void> run() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_flag) == true) return;

    String? raw;
    try {
      raw = await _ch
          .invokeMethod<String>('readLegacy')
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      raw = null;
    }
    if (raw == null || raw.isEmpty) {
      // Bridge unavailable or failed: retry on a later launch, but not forever.
      final n = (p.getInt(_attempts) ?? 0) + 1;
      await p.setInt(_attempts, n);
      if (n >= 3) await p.setBool(_flag, true);
      return;
    }

    try {
      final payload = jsonDecode(raw) as Map<String, dynamic>;
      final cacheRaw = payload['cache'] as String?;
      if (cacheRaw != null && cacheRaw.isNotEmpty) {
        final cache = jsonDecode(cacheRaw) as Map<String, dynamic>;
        await applyCache(p, cache);
      }
      await applyLegacyScalars(p, {
        'noor_autoplay': payload['autoplay'],
        'app_bg_custom': payload['bgCustom'],
        'noor_hijri_adjust': payload['hijriAdjust'],
        'noor_hifz_reciter_id': payload['hifzReciter'],
      });
      await p.setBool(_flag, true);
    } catch (_) {
      // Leave the flag unset so a later launch retries; application is
      // idempotent so a partial apply followed by a retry is harmless.
    }
  }

  /// Standalone noor_* localStorage keys of the original app (the rtdb cache
  /// tree does not carry them). All values arrive as strings (localStorage),
  /// or null when absent. Only known user settings are carried; caches,
  /// tutorial flags and the uid are skipped on purpose.
  static Future<void> applyLegacyScalars(
      SharedPreferences p, Map<String, dynamic> ls) async {
    final autoplay = ls['noor_autoplay'];
    if (autoplay != null) {
      await p.setBool('noor_autoplay', '$autoplay' == 'true');
    }
    final bgCustom = ls['app_bg_custom'];
    if (bgCustom is String && bgCustom.isNotEmpty) {
      await p.setString('app_bg_custom', bgCustom);
    }
    final hijri = ls['noor_hijri_adjust'];
    if (hijri != null) {
      final v = hijri is num ? hijri.toInt() : int.tryParse('$hijri');
      if (v != null) await p.setInt('noor_hijri_adjust', v);
    }
    final hifzReciter = ls['noor_hifz_reciter_id'];
    if (hifzReciter is String && hifzReciter.isNotEmpty) {
      await p.setString('noor_hifz_reciter_id', hifzReciter);
    }
  }

  /// Maps the original app's rtdb cache tree onto Flutter SharedPreferences.
  /// Public: backup restore reuses the same mapping for original-app backup
  /// files. Idempotent: every write is a plain overwrite.
  static Future<void> applyCache(
      SharedPreferences p, Map<String, dynamic> cache) async {
    // settings/{key}
    final settings = cache['settings'];
    if (settings is Map) {
      for (final e in settings.entries) {
        final k = '${e.key}';
        final v = e.value;
        switch (k) {
          case 'app_bg_preset':
          case 'app_bg_type':
          case 'tadabbur_last_date':
            if (v is String) await p.setString(k, v);
            break;
          case 'theme':
            if (v is String) await p.setString('noor_theme', v);
            break;
          case 'app_card_opacity':
          case 'app_font_scale':
          case 'quran_font_size':
            if (v is num) await p.setDouble(k, v.toDouble());
            break;
          case 'notif_fajr':
          case 'notif_dhuhr':
          case 'notif_asr':
          case 'notif_maghrib':
          case 'notif_isha':
          case 'notif_daily':
            if (v is bool) await p.setBool(k, v);
            break;
          case 'notif_daily_hour':
            if (v is num) await p.setInt(k, v.toInt());
            break;
          case 'quran_bookmark':
          case 'favorite_reciters':
          case 'favorite_surahs':
            if (v != null) await p.setString(k, jsonEncode(v));
            break;
        }
      }
    }

    // daily_tracker/{date} -> noor_tracker_{date}
    final tracker = cache['daily_tracker'];
    if (tracker is Map) {
      for (final e in tracker.entries) {
        final date = '${e.key}';
        final st = e.value;
        if (st is Map) {
          await p.setString(
              'noor_tracker_$date',
              jsonEncode({
                'prayers': st['prayers'] ?? const {},
                'quranWird': st['quranWird'] == true,
                'extra': st['extra'] ?? const {},
              }));
        }
      }
    }

    // azkar/{date}/{catId} (keyed by original item id) -> noor_azkar_{date}
    // (keyed by '$catId/$index').
    final azkar = cache['azkar'];
    if (azkar is Map) {
      for (final dayEntry in azkar.entries) {
        final date = '${dayEntry.key}';
        final byCat = dayEntry.value;
        if (byCat is! Map) continue;
        final out = <String, int>{};
        for (final catEntry in byCat.entries) {
          final catId = int.tryParse('${catEntry.key}');
          final prog = catEntry.value;
          if (catId == null || prog is! Map) continue;
          final order = kAzkarIdOrder[catId];
          if (order == null) continue;
          final idxOf = {for (var i = 0; i < order.length; i++) order[i]: i};
          prog.forEach((k, v) {
            final origId = int.tryParse('$k');
            final idx = origId == null ? null : idxOf[origId];
            if (idx != null && v is num) out['$catId/$idx'] = v.toInt();
          });
        }
        if (out.isNotEmpty) {
          // Merge with anything already stored (kept value = max).
          final existingRaw = p.getString('noor_azkar_$date');
          if (existingRaw != null) {
            try {
              final existing =
                  (jsonDecode(existingRaw) as Map<String, dynamic>)
                      .map((k, v) => MapEntry(k, (v as num).toInt()));
              existing.forEach((k, v) {
                out[k] = (out[k] ?? 0) > v ? out[k]! : v;
              });
            } catch (_) {}
          }
          await p.setString('noor_azkar_$date', jsonEncode(out));
        }
      }
    }

    // tasbih
    final tasbihDaily = cache['tasbih_daily'];
    if (tasbihDaily is Map) {
      for (final e in tasbihDaily.entries) {
        if (e.value is num) {
          await p.setInt('noor_tasbih_daily/${e.key}', (e.value as num).toInt());
        }
      }
    }
    final totals = cache['tasbih_totals'];
    if (totals is Map) await p.setString('noor_tasbih_totals', jsonEncode(totals));
    final counts = cache['tasbih_counts'];
    if (counts is Map) await p.setString('noor_tasbih_counts', jsonEncode(counts));
    final typeIdx = cache['tasbih_type_idx'];
    if (typeIdx is num) await p.setInt('noor_tasbih_type_idx', typeIdx.toInt());

    // Top-level counters used by the rankings page.
    for (final k in ['last_surah', 'quran_completions', 'tadabbur_streak']) {
      final v = cache[k];
      if (v is num) await p.setInt(k, v.toInt());
    }

    // hifz_results/{surah}_{test} -> hifz_results_{surah}_{test}
    final hifz = cache['hifz_results'];
    if (hifz is Map) {
      for (final e in hifz.entries) {
        if (e.value is String) {
          await p.setString('hifz_results_${e.key}', e.value as String);
        }
      }
    }
  }
}
