#!/bin/bash
mkdir -p out
adb wait-for-device
adb install -r flutter_app/build/app/outputs/flutter-apk/app-debug.apk || exit 1
adb shell am start -n com.noor.noor.flutter/com.noor.noor.widget.WidgetPreviewActivity
sleep 8
adb exec-out screencap -p > out/widgets.png
adb shell am force-stop com.noor.noor.flutter; sleep 2
adb shell am start -n com.noor.noor.flutter/com.noor.noor.widget.WidgetPreviewActivity --ez guard true
sleep 6
adb exec-out screencap -p > out/guard.png
adb logcat -d -s AndroidRuntime:E > out/log.txt
# 1796718326
# 1796733890
