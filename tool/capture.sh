#!/usr/bin/env bash
# Screenshots of the real app on a real emulator, for review only.
set -x
mkdir -p shots
adb wait-for-device
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true

# A 230 MB install can leave the launcher showing an "isn't responding" dialog
# over the app. If one is there, press its Wait button and carry on.
dismiss_anr() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || return 0
  adb shell cat /sdcard/ui.xml > /tmp/ui.xml 2>/dev/null || return 0
  if grep -qi "responding" /tmp/ui.xml; then
    adb shell input tap 540 1400 || true
    sleep 2
  fi
}

adb install -r app.apk || adb install app.apk
sleep 5
dismiss_anr
adb shell am force-stop com.noor.noor.flutter || true
sleep 2
adb shell am start -n com.noor.noor.flutter/com.noor.noor.MainActivity
sleep 12
dismiss_anr
adb exec-out screencap -p > shots/01-welcome-boy.png

# the two companion cards sit above the button; the girl is the left card
adb shell input tap 289 1545
sleep 3
adb exec-out screencap -p > shots/02-welcome-girl.png

# the name field raises the coach card
adb shell input tap 725 1262
sleep 3
adb exec-out screencap -p > shots/03-coach-name.png

adb shell input text "Seif"
sleep 2
adb exec-out screencap -p > shots/04-name-typed.png
adb shell input keyevent 111
sleep 2

# the start button
adb shell input tap 725 1786
sleep 4
adb exec-out screencap -p > shots/05-governorate.png

adb shell input swipe 540 1500 540 700 300
sleep 3
adb exec-out screencap -p > shots/06-governorate-scrolled.png

adb shell input tap 540 900
sleep 3
adb exec-out screencap -p > shots/07-governorate-picked.png

adb shell wm size
adb shell wm density
ls -l shots
