#!/usr/bin/env python3
"""Walk the welcome and governorate flow on the emulator and photograph it.

Taps come from the accessibility tree: the node is found by its Arabic label and
the tap goes to the middle of its bounds. Fixed coordinates are only the last
resort, for a node the tree does not expose.
"""
import hashlib
import os
import re
import subprocess
import sys
import time

SHOTS = "shots"
os.makedirs(SHOTS, exist_ok=True)


def adb(*args, binary=False):
    return subprocess.run(["adb", *args], capture_output=True,
                          text=not binary, timeout=120)


def dump_tree(tries=8):
    """The accessibility tree, once it actually carries text."""
    for _ in range(tries):
        adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
        xml = adb("shell", "cat", "/sdcard/ui.xml").stdout or ""
        if len(xml) > 200 and 'text="' in xml:
            return xml
        time.sleep(1.5)
    return ""


def nodes(xml):
    out = []
    for tag in re.findall(r"<node[^>]*>", xml):
        t = re.search(r'text="([^"]*)"', tag)
        b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
        if t and b and t.group(1).strip():
            x1, y1, x2, y2 = map(int, b.groups())
            out.append((t.group(1), (x1 + x2) // 2, (y1 + y2) // 2))
    return out


def labels(xml):
    return [n[0] for n in nodes(xml)]


def tap_label(xml, wanted, fallback=None):
    for label in wanted:
        for text, x, y in nodes(xml):
            if label in text:
                adb("shell", "input", "tap", str(x), str(y))
                print(f"tap '{label}' via '{text}' at {x},{y}")
                return True
    if fallback:
        adb("shell", "input", "tap", str(fallback[0]), str(fallback[1]))
        print(f"tap fallback at {fallback}")
        return True
    print(f"NOT FOUND: {wanted}")
    return False


def keyboard_up():
    out = adb("shell", "dumpsys", "input_method").stdout or ""
    return "mInputShown=true" in out


def hide_keyboard():
    if keyboard_up():
        adb("shell", "input", "keyevent", "4")
        time.sleep(1)


def shot(name):
    for _ in range(3):
        p = adb("exec-out", "screencap", "-p", binary=True)
        data = p.stdout or b""
        if len(data) > 10000:
            path = os.path.join(SHOTS, name + ".png")
            with open(path, "wb") as f:
                f.write(data)
            print(f"{path} {len(data)} bytes {hashlib.sha256(data).hexdigest()[:12]}")
            return hashlib.sha256(data).hexdigest()
        time.sleep(2)
    print(f"SCREENCAP FAILED for {name}")
    return ""


def wait_for(text, tries=8):
    for _ in range(tries):
        xml = dump_tree(tries=1)
        if text in xml:
            return xml
        time.sleep(1.5)
    return dump_tree(tries=1)


def main():
    adb("wait-for-device")
    for k in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
        adb("shell", "settings", "put", "global", k, "0")

    adb("install", "-r", "app.apk")
    adb("shell", "am", "force-stop", "com.noor.noor.flutter")
    time.sleep(2)
    adb("shell", "am", "start", "-n",
        "com.noor.noor.flutter/com.noor.noor.MainActivity")
    time.sleep(10)

    xml = wait_for("نور")
    h1 = shot("01-welcome-boy")

    # the girl, found by her label rather than by a guessed coordinate
    tap_label(xml, ["بنت"], fallback=(290, 1627))
    time.sleep(3)
    xml = dump_tree()
    h2 = shot("02-welcome-girl")
    if h1 and h1 == h2:
        print("WARNING: the girl tap changed nothing, 01 and 02 are identical")

    # the name field raises the coach card
    tap_label(xml, ["اكتب اسمك"], fallback=(540, 1283))
    time.sleep(3)
    xml = dump_tree()
    shot("03-coach-name")

    adb("shell", "input", "text", "Seif")
    time.sleep(2)
    hide_keyboard()
    xml = dump_tree()

    # the start button, now that a name exists
    tap_label(xml, ["يلا نبدأ"], fallback=(540, 1834))
    time.sleep(5)
    xml = wait_for("اختار محافظتك")
    shot("04-after-start")
    shot("05-governorate")

    adb("shell", "input", "swipe", "540", "1700", "540", "800", "300")
    time.sleep(3)
    shot("06-governorate-scrolled")

    xml = dump_tree()
    picked = False
    for want in ("الإسكندرية", "الجيزة", "القاهرة", "الدقهلية"):
        if want in labels(xml):
            picked = tap_label(xml, [want])
            break
    if not picked:
        adb("shell", "input", "tap", "540", "900")
    time.sleep(3)
    shot("07-governorate-picked")

    print("FINAL LABELS:", labels(dump_tree())[:40])


if __name__ == "__main__":
    sys.exit(main())
