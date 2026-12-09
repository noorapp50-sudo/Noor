#!/bin/bash
# Widget preview + behaviour proof on an emulator.
#  - widgets_1/2.png: the next-prayer countdown, 5s apart (Arabic digits, ticking)
#  - tasbih_*.png: the tasbih card after taps on the widget itself
#  - prefs_*.xml: the app's own shared_preferences file, showing the count the
#    widget wrote landing in the app's store
set -x
mkdir -p out
adb wait-for-device
adb install -r flutter_app/build/app/outputs/flutter-apk/app-debug.apk || exit 1
PKG=com.noor.noor.flutter

adb shell am start -n $PKG/com.noor.noor.widget.WidgetPreviewActivity
sleep 8
adb exec-out screencap -p > out/widgets_1.png
sleep 5
adb exec-out screencap -p > out/widgets_2.png

# tap a widget element by its text, using the accessibility tree
tap_text() {
  local want="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb shell cat /sdcard/ui.xml > out/ui_last.xml
  local xy
  xy=$(python3 - "$want" <<'PY'
import re, sys
want = sys.argv[1]
xml = open('out/ui_last.xml', encoding='utf-8', errors='replace').read()
for m in re.finditer(r'<node[^>]*>', xml):
    tag = m.group(0)
    t = re.search(r'text="([^"]*)"', tag)
    b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
    if t and b and t.group(1).strip() == want:
        x1, y1, x2, y2 = map(int, b.groups())
        print((x1 + x2) // 2, (y1 + y2) // 2)
        break
PY
)
  if [ -z "$xy" ]; then echo "NOT FOUND: $want"; return 1; fi
  echo "tap $want at $xy"
  adb shell input tap $xy
}

adb shell run-as $PKG cat shared_prefs/FlutterSharedPreferences.xml > out/prefs_before.xml

tap_text "سبّح"; sleep 3
adb exec-out screencap -p > out/tasbih_after1.png
tap_text "سبّح"; sleep 3
adb exec-out screencap -p > out/tasbih_after2.png
adb shell run-as $PKG cat shared_prefs/FlutterSharedPreferences.xml > out/prefs_after_taps.xml

# switch dhikr from the widget (tap the dhikr heading)
tap_text "سُبْحَانَ اللَّهِ"; sleep 3
adb exec-out screencap -p > out/tasbih_next.png
adb shell run-as $PKG cat shared_prefs/FlutterSharedPreferences.xml > out/prefs_after_next.xml

# the app itself, reading the same store
adb shell am force-stop $PKG; sleep 2
adb shell am start -n $PKG/com.noor.noor.MainActivity
sleep 14
adb exec-out screencap -p > out/app_home.png

adb logcat -d -s AndroidRuntime:E > out/log.txt
adb shell am force-stop $PKG; sleep 1
adb shell am start -n $PKG/com.noor.noor.widget.WidgetPreviewActivity --ez guard true
sleep 6
adb exec-out screencap -p > out/guard.png
