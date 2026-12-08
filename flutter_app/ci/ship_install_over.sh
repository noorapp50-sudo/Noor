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

echo "=== the update: install the signed candidate over it ==="
if adb install -r noor-ship-x64.apk; then
  echo "UPDATE ACCEPTED (package + signature match)"
else
  echo "UPDATE REJECTED - would fail on his phone"
  exit 1
fi

echo "=== cold launch the candidate: migration on the original's real data ==="
adb shell am start -n $PKG/com.noor.noor.MainActivity --ez noor_unmigrate true --ez noor_dump_prefs true
for i in $(seq 1 30); do
  adb shell "test -f /sdcard/Android/data/$PKG/files/migration_dump.json" 2>/dev/null && break
  sleep 2
done
sleep 26  # let the staggered dumps settle
adb pull /sdcard/Android/data/$PKG/files/migration_dump.json out/migration_dump.json || { echo "DUMP PULL FAILED"; exit 1; }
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
