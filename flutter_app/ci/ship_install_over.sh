#!/bin/bash
# Real install-over test with the two signed APKs:
#   1. install the exact original v3.3 release APK (what is on Seif's phone)
#   2. launch it so it initialises its own localStorage (its first-run data)
#   3. adb install -r the signed Flutter candidate (com.noor.noor) — Android
#      only accepts this if package + signature match the original
#   4. cold-launch the candidate: the migration bridge must read the real
#      original storage and set the flag
set -u
PKG=com.noor.noor
mkdir -p out
adb wait-for-device

echo "=== install the original v3.3 (the app on his phone) ==="
adb install noor-v3.3.apk || { echo "ORIGINAL INSTALL FAILED"; exit 1; }

echo "=== launch the original, let it initialise its storage ==="
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 30
adb shell ls /data/user/0/$PKG 2>/dev/null || true
# Android kills the app during a real update; do the same so the original's
# WebView/GPU processes are gone before the candidate renders (the emulator
# froze ~5s into the candidate's first frames with both alive).
adb shell am force-stop $PKG
sleep 2

echo "=== the update: install the signed candidate over it ==="
if adb install -r noor-ship-x64.apk; then
  echo "UPDATE ACCEPTED (package + signature match)"
else
  echo "UPDATE REJECTED - would fail on his phone"
  exit 1
fi

echo "=== cold launch the candidate: migration on the original's real data ==="
adb logcat -b all -d > out/logcat_before.txt 2>/dev/null || true
( adb logcat > out/logcat_live.txt 2>/dev/null ) &
LOGCAT_PID=$!
adb shell am start -n $PKG/com.noor.noor.MainActivity --ez noor_unmigrate true --ez noor_dump_prefs true
# The emulator freezes ~5-7s into continuous first-run rendering (both GPU
# modes, original force-stopped or not). Dart main() and initState fire in
# the first seconds, so once they have, background the app: rendering stops,
# the isolate and the native dump handlers keep running, migration finishes.
sleep 3
adb shell input keyevent KEYCODE_HOME
T0=$SECONDS
FOUND=""
for i in $(seq 1 45); do
  EL=$((SECONDS - T0))
  DEV=$(timeout 8 adb shell "echo up" 2>&1 | tr -d '\r' | head -1)
  PID=$(timeout 8 adb shell pidof $PKG 2>/dev/null | tr -d '\r')
  DUMP=$(timeout 8 adb shell "ls /sdcard/Android/data/$PKG/files/" 2>/dev/null | tr -d '\r' | tr '\n' ' ')
  echo "t=${EL}s dev=[$DEV] pid=[$PID] files=[$DUMP]"
  echo "$DUMP" | grep -q migration_dump.json && { FOUND=1; break; }
  [ "$DEV" = "up" ] || break
  sleep 2
done
if [ -z "$FOUND" ]; then
  echo "DUMP NEVER APPEARED - pulling whatever diagnostics exist"
  kill $LOGCAT_PID 2>/dev/null || true
  timeout 20 adb pull /sdcard/Android/data/$PKG/files/hooks_seen.txt out/hooks_seen.txt 2>&1 || true
  timeout 20 adb pull /sdcard/Android/data/$PKG/files/dump_error.txt out/dump_error.txt 2>&1 || true
  timeout 20 adb logcat -b all -d > out/logcat_dead.txt 2>/dev/null || true
  echo "DUMP PULL FAILED"; exit 1
fi
adb pull /sdcard/Android/data/$PKG/files/migration_dump.json out/migration_dump.json || {
  echo "first pull failed, reconnecting"
  adb reconnect 2>/dev/null || true
  adb wait-for-device
  adb pull /sdcard/Android/data/$PKG/files/migration_dump.json out/migration_dump.json || { echo "DUMP PULL FAILED"; exit 1; }
}
adb pull /sdcard/Android/data/$PKG/files/hooks_seen.txt out/hooks_seen.txt 2>/dev/null || true
kill $LOGCAT_PID 2>/dev/null || true
echo "=== dump ==="
cat out/migration_dump.json
echo

python3 - <<'EOF'
import json, sys
d = json.load(open('out/migration_dump.json'))
ok = d.get('legacy_migrated_v1') is True
keys = [k for k in d if not k.startswith('noor_name') and not k.startswith('noor_gov') and not k.startswith('noor_gender')]
print('dumped pref keys:', len(keys))
print('INSTALL-OVER TEST', 'PASSED' if ok else 'FAILED: migration flag missing')
sys.exit(0 if ok else 1)
EOF
