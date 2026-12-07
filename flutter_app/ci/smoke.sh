#!/bin/bash
# On-emulator checks: install, launch, media session, notification, guard service, widget receiver.
set -u
PKG=com.noor.noor.flutter
mkdir -p out
adb wait-for-device
adb install -r noor-smoke.apk || { echo "INSTALL FAILED"; exit 1; }
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
adb shell appops set $PKG SYSTEM_ALERT_WINDOW allow
adb shell am start -n $PKG/com.noor.noor.MainActivity
sleep 30
adb exec-out screencap -p > out/01_launch.png
adb shell input keyevent KEYCODE_HOME
sleep 8
echo "=== media_session ===" | tee out/report.txt
adb shell dumpsys media_session > out/media_session.txt
grep -n -A25 "NoorQuran" out/media_session.txt | head -60 | tee -a out/report.txt
echo "=== notification ===" | tee -a out/report.txt
adb shell dumpsys notification --noredact | grep -n -B2 -A12 "$PKG" | grep -i -E "channel|title|text|actions|MediaStyle|media" | head -30 | tee -a out/report.txt
adb exec-out screencap -p > out/02_home_playing.png
adb shell cmd statusbar expand-notifications
sleep 3
adb exec-out screencap -p > out/03_shade.png
adb shell cmd statusbar collapse
echo "=== pause via media key ===" | tee -a out/report.txt
adb shell cmd media_session dispatch pause
sleep 3
adb shell dumpsys media_session | grep -n -A12 "NoorQuran" | grep -i "state=" | head -3 | tee -a out/report.txt
echo "=== resume via media key ===" | tee -a out/report.txt
adb shell cmd media_session dispatch play
sleep 3
adb shell dumpsys media_session | grep -n -A12 "NoorQuran" | grep -i "state=" | head -3 | tee -a out/report.txt
echo "=== next via media key ===" | tee -a out/report.txt
adb shell cmd media_session dispatch next
sleep 5
adb shell dumpsys media_session | grep -n -A25 "NoorQuran" | grep -i -E "description|title|state=" | head -5 | tee -a out/report.txt
echo "=== widget + guard components ===" | tee -a out/report.txt
adb shell dumpsys package $PKG | grep -E "PrayerWidget|PrayerGuardService|MediaNotifService|BootReceiver" | sort -u | tee -a out/report.txt
echo "=== mushaf ui ===" | tee -a out/report.txt
SZ=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${SZ%x*}; H=${SZ#*x}
echo "screen $W x $H" | tee -a out/report.txt
tap() { adb shell input tap $(( W * $1 / 100 )) $(( H * $2 / 100 )); sleep 3; }
adb shell am start -n $PKG/com.noor.noor.MainActivity; sleep 6
# bottom nav is RTL: quran tab is second from the right
tap 50 80
adb shell input keyevent KEYCODE_BACK; sleep 2
adb shell input keyevent KEYCODE_BACK; sleep 2
adb shell am start -n $PKG/com.noor.noor.MainActivity; sleep 8
adb exec-out screencap -p > out/09_after_disclosure.png
tap 73 91
adb exec-out screencap -p > out/10_quran_tab.png
tap 50 30
adb exec-out screencap -p > out/11_surah_open.png
adb shell input swipe $(( W * 20 / 100 )) $(( H / 2 )) $(( W * 80 / 100 )) $(( H / 2 )) 300; sleep 3
adb exec-out screencap -p > out/12_swipe_prev_or_next.png
adb shell input swipe $(( W * 80 / 100 )) $(( H / 2 )) $(( W * 20 / 100 )) $(( H / 2 )) 300; sleep 3
adb exec-out screencap -p > out/13_swipe_back.png
adb shell input tap $(( W / 2 )) $(( H * 40 / 100 )); sleep 3
adb exec-out screencap -p > out/14_verse_tap.png
adb logcat -d -s AndroidRuntime:E > out/logcat2.txt
grep -c "FATAL EXCEPTION" out/logcat2.txt | tee -a out/report.txt
echo "=== oath overlay preview ===" | tee -a out/report.txt
adb shell am start -n $PKG/com.noor.noor.MainActivity --ez preview_guard true; sleep 12
adb exec-out screencap -p > out/20_oath_overlay.png
tap 79 27; sleep 3; tap 79 27; sleep 3; tap 79 27; sleep 8
adb exec-out screencap -p > out/21_oath_overlay_b.png
sleep 4
adb exec-out screencap -p > out/22_oath_overlay_c.png
adb shell input keyevent KEYCODE_BACK; sleep 1
adb shell settings put secure enabled_accessibility_services $PKG/com.noor.noor.guard.PrayerGuardService
adb shell settings put secure accessibility_enabled 1
sleep 5
adb shell dumpsys accessibility | grep -i -E "PrayerGuard|Bound services" | head -5 | tee -a out/report.txt
adb logcat -d -s AndroidRuntime:E flutter:I > out/logcat.txt
grep -c "FATAL EXCEPTION" out/logcat.txt | tee -a out/report.txt
if grep -q "FATAL EXCEPTION" out/logcat.txt; then echo "CRASH"; fi
exit 0
