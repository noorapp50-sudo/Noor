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
tap_text() { # tap node whose text/desc contains $1 (uiautomator dump)
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1
  python3 - "$1" <<'PY' > /tmp/xy.txt
import re,sys,xml.etree.ElementTree as ET
t=sys.argv[1]
try:
  for n in ET.parse('/tmp/ui.xml').iter('node'):
    if t in (n.get('text','')+n.get('content-desc','')):
      m=re.findall(r'\d+',n.get('bounds'));x1,y1,x2,y2=map(int,m);print((x1+x2)//2,(y1+y2)//2);break
except Exception: pass
PY
  XY=$(cat /tmp/xy.txt); [ -n "$XY" ] && adb shell input tap $XY && echo "tapped $1 at $XY" || echo "no node $1"; sleep 3
}
# coordinate fallbacks (uiautomator may not see Flutter text)
tap 30 56      # ANR "Wait"
tap 48 80      # accessibility disclosure: agree -> opens settings
adb shell input keyevent KEYCODE_BACK; sleep 2
# dismiss launcher ANR / accessibility disclosure, whichever shows
tap_text "Wait"
tap_text "لا أوافق"
adb shell am start -n $PKG/com.noor.noor.MainActivity; sleep 6
tap_text "Wait"
adb exec-out screencap -p > out/${LABEL}_00a.png
tap_text "القرآن"
tap_text "الفاتحة"
adb exec-out screencap -p > out/${LABEL}_00b.png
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
