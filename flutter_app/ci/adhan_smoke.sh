#!/bin/bash
# Proves the adhan foreground service on a real Android, with the screen locked.
set -x
mkdir -p out
adb wait-for-device
adb install -r flutter_app/build/app/outputs/flutter-apk/app-debug.apk || exit 1
adb shell pm grant com.noor.noor.flutter android.permission.POST_NOTIFICATIONS || true
# Normal launch first: the app writes prayer times, which arms the exact alarm.
adb shell am start -n com.noor.noor.flutter/.MainActivity
sleep 12
adb shell dumpsys alarm > out/adhan_alarms.txt
adb shell dumpsys alarm | grep -i -B2 -A6 "AdhanAlarmReceiver" > out/adhan_alarm_armed.txt || true
adb shell am force-stop com.noor.noor.flutter
sleep 2
# Launch with the CI hook: this starts AdhanService through the same path the
# app's test button uses.
adb shell am start -n com.noor.noor.flutter/.MainActivity --ez noor_adhan_test true --es noor_adhan_voice qatami
sleep 8
adb logcat -d -s NoorAdhan:* > out/adhan_log.txt
adb shell dumpsys audio > out/adhan_audio.txt
adb shell dumpsys notification --noredact | grep -i -A6 "noor_adhan_ch" > out/adhan_notification.txt || true
# lock the screen, wake it to the keyguard, and prove it is still playing
adb shell input keyevent 26
sleep 3
adb shell input keyevent 224
sleep 2
adb exec-out screencap -p > out/adhan_locked.png
adb shell dumpsys audio > out/adhan_audio_locked.txt
adb logcat -d -s NoorAdhan:* > out/adhan_log_locked.txt
# stop path: the same broadcast the notification's stop button sends
adb shell am broadcast -a com.noor.noor.ADHAN_STOP -p com.noor.noor.flutter
sleep 3
adb logcat -d -s NoorAdhan:* > out/adhan_log_after_stop.txt
adb shell dumpsys notification --noredact | grep -ci "noor_adhan_ch" > out/adhan_notif_after_stop.txt || true
ls -la out
