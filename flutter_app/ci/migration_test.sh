#!/bin/bash
# Update-path test: seed legacy (Capacitor-style) WebView localStorage, then
# simulate the in-place update and verify the one-time migration maps it into
# Flutter SharedPreferences.
set -u
PKG=com.noor.noor.flutter
mkdir -p out
adb wait-for-device
adb install -r noor-smoke.apk || { echo "INSTALL FAILED"; exit 1; }

echo "=== launch 1: seed legacy localStorage (stands in for the original app) ==="
adb shell am start -n $PKG/com.noor.noor.MainActivity --ez noor_seed_legacy true
for i in $(seq 1 20); do
  adb shell "test -f /sdcard/Android/data/$PKG/files/seed_done.txt" 2>/dev/null && break
  sleep 2
done
adb shell "test -f /sdcard/Android/data/$PKG/files/seed_done.txt" 2>/dev/null || { echo "SEED FAILED"; exit 1; }
adb shell cat /sdcard/Android/data/$PKG/files/seed_done.txt
adb shell rm -f /sdcard/Android/data/$PKG/files/migration_dump.json
adb shell rm -f /sdcard/Android/data/$PKG/files/hooks_seen.txt

echo "=== reboot: stands in for the update install — data persists, all processes die ==="
adb reboot
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do sleep 3; done
sleep 5
adb shell settings put global window_animation_scale 0.0
adb shell settings put global transition_animation_scale 0.0
adb shell settings put global animator_duration_scale 0.0

echo "=== launch 2 (cold, the real update path): clear flag, run migration, dump prefs ==="
adb shell am start -n $PKG/com.noor.noor.MainActivity --ez noor_unmigrate true --ez noor_run_migration true --ez noor_dump_prefs true
for i in $(seq 1 30); do
  adb shell "test -f /sdcard/Android/data/$PKG/files/migration_dump.json" 2>/dev/null && break
  sleep 2
done
sleep 28  # let the staggered dumps (15..40s) settle to the final state
echo "=== diagnostics ==="
adb shell ls -la /sdcard/Android/data/$PKG/files/ 2>&1
adb pull /sdcard/Android/data/$PKG/files/hooks_seen.txt out/hooks_seen.txt 2>/dev/null && cat out/hooks_seen.txt
echo "=== resumed activity ==="
adb shell "dumpsys activity activities | grep -i mResumedActivity"
echo "=== processes ==="
adb shell "ps -A | grep -i noor"
echo "=== logcat NoorMig ==="
adb logcat -d > out/logcat_full.txt 2>&1; grep -i "NoorMig\|AndroidRuntime\|FATAL" out/logcat_full.txt | tail -40
adb pull /sdcard/Android/data/$PKG/files/dump_error.txt out/dump_error.txt 2>/dev/null && cat out/dump_error.txt
adb logcat -d -t 300 2>/dev/null | grep -i "NoorMig\|AndroidRuntime\|FATAL" | tail -30
adb pull /sdcard/Android/data/$PKG/files/migration_dump.json out/migration_dump.json || { echo "DUMP PULL FAILED"; exit 1; }
echo "=== dump ==="
cat out/migration_dump.json
echo

python3 - <<'EOF'
import json, sys
d = json.load(open('out/migration_dump.json'))
fails = []
def chk(cond, msg):
    if not cond: fails.append(msg)
def num(v):
    try: return float(v)
    except (TypeError, ValueError): return None

chk(d.get('legacy_migrated_v1') == True, 'migration flag not set')
chk(d.get('app_bg_preset') == 'bg9', f"app_bg_preset={d.get('app_bg_preset')}")
chk(d.get('app_bg_type') == 'preset', f"app_bg_type={d.get('app_bg_type')}")
chk(abs((num(d.get('app_card_opacity')) or 0) - 0.85) < 1e-6, f"app_card_opacity={d.get('app_card_opacity')}")
chk(abs((num(d.get('app_font_scale')) or 0) - 1.2) < 1e-6, f"app_font_scale={d.get('app_font_scale')}")
chk(abs((num(d.get('quran_font_size')) or 0) - 1.9) < 1e-6, f"quran_font_size={d.get('quran_font_size')}")
chk(d.get('noor_theme') == 'light', f"noor_theme={d.get('noor_theme')}")
chk(d.get('notif_fajr') == True, 'notif_fajr')
chk(d.get('notif_isha') == False, 'notif_isha')
chk(d.get('notif_daily') == True, 'notif_daily')
chk(d.get('notif_daily_hour') == 14, f"notif_daily_hour={d.get('notif_daily_hour')}")
chk(d.get('tadabbur_last_date') == '2026-11-30', 'tadabbur_last_date')

bm = json.loads(d.get('quran_bookmark', '{}'))
chk(bm.get('surah') == 2 and bm.get('ayah') == 255, f"quran_bookmark={bm}")
chk(json.loads(d.get('favorite_surahs', '[]')) == [1, 18, 36], 'favorite_surahs')
chk(json.loads(d.get('favorite_reciters', '[]')) == ['afs', 'basit'], 'favorite_reciters')

t = json.loads(d.get('noor_tracker_2026-12-01', '{}'))
chk(t.get('prayers', {}).get('fajr') == True and t.get('quranWird') == True, f"tracker={t}")

a = json.loads(d.get('noor_azkar_2026-12-01', '{}'))
chk(a.get('27/0') == 3 and a.get('27/2') == 1 and a.get('9001/1') == 3, f"azkar={a}")

chk(d.get('noor_tasbih_daily/2026-12-01') == 250, f"tasbih_daily={d.get('noor_tasbih_daily/2026-12-01')}")
chk(json.loads(d.get('noor_tasbih_totals', '{}')) == {'subhan': 500}, 'tasbih_totals')
chk(json.loads(d.get('noor_tasbih_counts', '{}')) == {'subhan': 12}, 'tasbih_counts')
chk(d.get('noor_tasbih_type_idx') == 4, 'tasbih_type_idx')
chk(d.get('hifz_results_2_0') == 'excellent', 'hifz_results')
chk(d.get('last_surah') == 18, 'last_surah')
chk(d.get('quran_completions') == 2, 'quran_completions')
chk(d.get('tadabbur_streak') == 5, 'tadabbur_streak')
chk(d.get('noor_autoplay') == True, 'noor_autoplay')

if fails:
    print('MIGRATION TEST FAILED:', fails)
    sys.exit(1)
print('MIGRATION TEST PASSED')
EOF
