#!/bin/bash
# Widget preview + behaviour proof on an emulator.
#  - widgets_1/2.png: the next-prayer countdown, 5s apart (Arabic digits, ticking)
#  - tasbih_*.png: the tasbih card after taps on the widget itself
#  - prefs_*.xml: the app's own shared_preferences file, showing the count the
#    widget wrote landing in the app's store
set -x
mkdir -p out
adb wait-for-device
# The emulator's launcher likes to throw an ANR dialog over the harness; clear it
# before every shot so the artifact is the widget, not a system dialog.
dismiss_anr() { adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1; sleep 1; }
adb install -r flutter_app/build/app/outputs/flutter-apk/app-debug.apk || exit 1
PKG=com.noor.noor.flutter

adb shell am start -n $PKG/com.noor.noor.widget.WidgetPreviewActivity
sleep 8
dismiss_anr; adb exec-out screencap -p > out/widgets_1.png
sleep 5
dismiss_anr; adb exec-out screencap -p > out/widgets_2.png

# Drive the tasbih card the way its buttons do: each button is a PendingIntent
# broadcast to the widget's receiver, so sending that broadcast is the same code
# path a real tap takes - and it does not depend on screen coordinates.
PKGR=com.noor.noor.flutter
adb shell run-as $PKGR cat shared_prefs/FlutterSharedPreferences.xml > out/prefs_before.xml

adb shell am broadcast -a com.noor.noor.widget.TASBIH_ADD -n $PKGR/com.noor.noor.widget.TasbihWidget
sleep 2
dismiss_anr; adb exec-out screencap -p > out/tasbih_after1.png
adb shell am broadcast -a com.noor.noor.widget.TASBIH_ADD -n $PKGR/com.noor.noor.widget.TasbihWidget
sleep 2
dismiss_anr; adb exec-out screencap -p > out/tasbih_after2.png
adb shell run-as $PKGR cat shared_prefs/FlutterSharedPreferences.xml > out/prefs_after_taps.xml

# the forward cycle square
adb shell am broadcast -a com.noor.noor.widget.TASBIH_NEXT -n $PKGR/com.noor.noor.widget.TasbihWidget
sleep 2
dismiss_anr; adb exec-out screencap -p > out/tasbih_next.png
adb shell run-as $PKGR cat shared_prefs/FlutterSharedPreferences.xml > out/prefs_after_next.xml

# The same widgets at tablet cell sizes. A Pixel Tablet 2x2 card is about
# 300dp and a 4x2 strip about 480dp wide, so these two shots show what the
# size-aware type does on a tablet grid.
for spec in "300 300 tablet_cells" "480 200 tablet_wide"; do
  set -- $spec
  adb shell am force-stop $PKGR
  adb shell am start -n $PKGR/com.noor.noor.widget.WidgetPreviewActivity --ei cellW $1 --ei cellH $2
  sleep 6
  dismiss_anr; adb exec-out screencap -p > out/$3.png
done

# the app itself, reading the same store
adb shell am force-stop $PKG; sleep 2
adb shell am start -n $PKG/com.noor.noor.MainActivity
sleep 14
dismiss_anr; adb exec-out screencap -p > out/app_home.png

adb logcat -d -s AndroidRuntime:E > out/log.txt
adb shell am force-stop $PKG; sleep 1
adb shell am start -n $PKG/com.noor.noor.widget.WidgetPreviewActivity --ez guard true
sleep 6
dismiss_anr; adb exec-out screencap -p > out/guard.png
