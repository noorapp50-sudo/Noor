#!/usr/bin/env bash
# Screenshots of the real app on a real emulator, for review only.
set -x
mkdir -p shots
adb wait-for-device
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true
adb shell wm size || true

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

# The keyboard covers the lower half and eats every tap that follows it.
hide_keyboard() {
  # Only press back when a keyboard is actually up: with none, back closes the
  # app, which is what killed the previous run at the first screen.
  if adb shell dumpsys input_method | grep -q "mInputShown=true"; then
    adb shell input keyevent 4 || true
    sleep 1
  fi
}

shot() { adb exec-out screencap -p > "shots/$1.png"; }

adb install -r app.apk || adb install app.apk
sleep 5
dismiss_anr
adb shell am force-stop com.noor.noor.flutter || true
sleep 2
adb shell am start -n com.noor.noor.flutter/com.noor.noor.MainActivity
sleep 12
dismiss_anr
shot 01-welcome-boy

# The girl card first, and nothing near the name field until the end.
adb shell input tap 290 1627
sleep 3
shot 02-welcome-girl
hide_keyboard

# The start button, which opens the governorate step.
adb shell input tap 540 1834
sleep 5
shot 03-governorate
shot 04-governorate-coach

adb shell input swipe 540 1700 540 800 300
sleep 3
shot 05-governorate-scrolled
hide_keyboard

# Pick a governorate, which closes the coach.
adb shell input tap 540 900
sleep 3
shot 06-governorate-picked

# Back to the name field, last, so the keyboard cannot spoil anything before it.
adb shell input tap 540 1283
sleep 3
shot 07-coach-name
adb shell input text "Seif"
sleep 2
shot 08-name-typed

adb shell wm size || true
adb shell wm density || true
ls -l shots
