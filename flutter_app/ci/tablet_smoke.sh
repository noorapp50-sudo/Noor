#!/bin/bash
# Phone-and-tablet smoke: the four widgets drawn at the phone cell size and at
# tablet cell sizes, plus the app itself on a tablet screen.
set -x
mkdir -p out
adb wait-for-device
adb install -r flutter_app/build/app/outputs/flutter-apk/app-debug.apk || exit 1
PKG=com.noor.noor.flutter

adb shell am start -n $PKG/com.noor.noor.widget.WidgetPreviewActivity
sleep 8
adb exec-out screencap -p > out/tab_phone_cells.png

for spec in "300 300 tab_square" "480 200 tab_strip"; do
  set -- $spec
  adb shell am force-stop $PKG
  adb shell am start -n $PKG/com.noor.noor.widget.WidgetPreviewActivity --ei cellW $1 --ei cellH $2
  sleep 6
  adb exec-out screencap -p > out/$3.png
done

adb shell am force-stop $PKG
adb shell am start -n $PKG/com.noor.noor.MainActivity
sleep 16
adb exec-out screencap -p > out/tab_app_home.png
adb logcat -d -s AndroidRuntime:E > out/tab_log.txt
