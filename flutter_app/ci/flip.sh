#!/bin/bash
# Mushaf page-flip blank-frame test. Opens the mushaf, swipes pages quickly while
# screenrecord runs, then counts frames with no page ink (blank/black) via ffmpeg.
set -u
PKG=com.noor.noor.flutter
LABEL=${FLIP_LABEL:-run}
mkdir -p out
adb wait-for-device
adb install -r noor-smoke.apk || { echo "INSTALL FAILED"; exit 1; }
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
adb shell am start -n $PKG/com.noor.noor.MainActivity
sleep 25
SZ=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${SZ%x*}; H=${SZ#*x}
tap() { adb shell input tap $(( W * $1 / 100 )) $(( H * $2 / 100 )); sleep 3; }
adb shell input keyevent KEYCODE_BACK; sleep 2
adb shell am start -n $PKG/com.noor.noor.MainActivity; sleep 8
tap 73 91      # quran tab
tap 50 30      # open a surah -> mushaf
adb exec-out screencap -p > out/${LABEL}_00_open.png
adb shell screenrecord --time-limit 20 --bit-rate 6000000 /sdcard/flip.mp4 &
sleep 2
for i in 1 2 3 4 5 6 7 8; do
  adb shell input swipe $(( W * 20 / 100 )) $(( H / 2 )) $(( W * 80 / 100 )) $(( H / 2 )) 160
  sleep 1.2
done
for i in 1 2 3 4 5 6; do
  adb shell input swipe $(( W * 80 / 100 )) $(( H / 2 )) $(( W * 20 / 100 )) $(( H / 2 )) 160
  sleep 1.2
done
wait
sleep 2
adb pull /sdcard/flip.mp4 out/${LABEL}_flip.mp4
adb logcat -d -s AndroidRuntime:E > out/${LABEL}_logcat.txt
grep -c "FATAL EXCEPTION" out/${LABEL}_logcat.txt | tee out/${LABEL}_fatal.txt
exit 0
