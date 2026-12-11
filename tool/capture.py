#!/usr/bin/env python3
"""Photograph the capture build's own scripted walk.

The capture build drives itself on a timer (CAPTURE_FLOW), because adb input
never reaches the Flutter window on this emulator. This only launches the app
and takes a frame at each known moment of that walk.
"""
import hashlib
import os
import subprocess
import time

SHOTS = "shots"
os.makedirs(SHOTS, exist_ok=True)

# (second after launch, file name) matching the walk in lib/login.dart
SCHEDULE = [
    (2, "01-welcome-boy"),
    (6, "02-welcome-girl"),
    (10, "03-coach-name"),
    (13, "04-name-typed"),
    (16, "05-governorate-coach"),
    (19, "06-governorate-scrolled"),
    (22, "07-governorate-picked"),
    (25, "08-governorate-coach-again"),
]


def adb(*args, binary=False):
    return subprocess.run(["adb", *args], capture_output=True, text=not binary, timeout=120)


def shot(name):
    for _ in range(3):
        p = adb("exec-out", "screencap", "-p", binary=True)
        data = p.stdout or b""
        if len(data) > 10000:
            path = os.path.join(SHOTS, name + ".png")
            with open(path, "wb") as f:
                f.write(data)
            print(f"{path} {len(data)} bytes {hashlib.sha256(data).hexdigest()[:12]}", flush=True)
            return
        time.sleep(2)
    print(f"SCREENCAP FAILED for {name}", flush=True)


def main():
    adb("wait-for-device")
    for k in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
        adb("shell", "settings", "put", "global", k, "0")

    adb("install", "-r", "app.apk")
    adb("shell", "am", "force-stop", "com.noor.noor.flutter")
    time.sleep(2)
    adb("shell", "am", "start", "-n", "com.noor.noor.flutter/com.noor.noor.MainActivity")

    started = time.time()
    for at, name in SCHEDULE:
        wait = at - (time.time() - started)
        if wait > 0:
            time.sleep(wait)
        shot(name)
    print("done", flush=True)


if __name__ == "__main__":
    main()
