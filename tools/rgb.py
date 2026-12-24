#!/usr/bin/env python3
"""Keyboard (Rainy 75) and mouse (Logitech G203) lighting. Used by the settings panel (quickshell/services/Rgb.qml).

  rgb.py get                                  state of both as JSON (null = not connected / no access)
  rgb.py kbd effect=6 brightness=9 speed=2 h=0.97 s=1     applied at once, forgotten on power-off
  rgb.py kbd save                             keep the keyboard's current lighting in its own memory
  rgb.py mouse mode=on h=0.97 s=1 brightness=255          mode: off|on|cycle|breathing; always kept

effect 0-18 (0 = off), brightness 0-9, speed 0-4 for the keyboard; h and s are 0-1. The keyboard speaks the VIA
protocol over hidraw; access comes from /etc/udev/rules.d/60-rainy75.rules. The mouse goes through ratbagd.
"""
import colorsys, json, os, re, select, subprocess, sys
from pathlib import Path

KBD_ID = "0000320F:00005055"
VIA_USAGE = bytes.fromhex("0660ff0961")  # only this interface takes VIA commands
SET, GET, SAVE, LIGHTING = 7, 8, 9, 3
IDS = {"brightness": 1, "effect": 2, "speed": 3}
LIMITS = {"brightness": 9, "effect": 18, "speed": 4}
COLOR = 4


class Keyboard:
    def __init__(self):
        for h in Path("/sys/class/hidraw").iterdir():
            dev = h / "device"
            if KBD_ID in (dev / "uevent").read_text() and (dev / "report_descriptor").read_bytes().startswith(VIA_USAGE):
                self.fd = os.open(f"/dev/{h.name}", os.O_RDWR | os.O_NONBLOCK)
                return
        raise OSError("keyboard not found")

    def ask(self, *msg):
        os.write(self.fd, bytes([0, *msg]).ljust(33, b"\0"))
        while select.select([self.fd], [], [], 1)[0]:
            r = os.read(self.fd, 64)
            if r[:min(3, len(msg))] == bytes(msg[:3]):
                return r
            if r[0] == 0xFF:
                raise OSError("keyboard refused the command")
        raise OSError("keyboard did not answer")

    def state(self):
        s = {k: self.ask(GET, LIGHTING, i)[3] for k, i in IDS.items()}
        c = self.ask(GET, LIGHTING, COLOR)
        return {**s, "h": c[3] / 255, "s": c[4] / 255}

    def apply(self, v):
        for k, i in IDS.items():
            if k in v:
                self.ask(SET, LIGHTING, i, max(0, min(LIMITS[k], int(v[k]))))
        if "h" in v and "s" in v:
            self.ask(SET, LIGHTING, COLOR, *(round(max(0, min(1, float(v[k]))) * 255) for k in "hs"))


def ratbag(*args):
    return subprocess.run(["ratbagctl", *args], capture_output=True, text=True, timeout=10, check=True).stdout


def mouse_name():
    for line in ratbag("list").splitlines():
        if "G203" in line or "G102" in line:
            return line.split(":")[0].strip()
    raise OSError("mouse not found")


def mouse_state():
    out = ratbag(mouse_name(), "led", "0", "get")
    s = {"mode": re.search(r"mode: (\w+)", out)[1]}
    if m := re.search(r"color: (?:0x)?([0-9a-fA-F]{6})", out):
        s["h"], s["s"], _ = colorsys.rgb_to_hsv(*(b / 255 for b in bytes.fromhex(m[1])))
    if m := re.search(r"brightness: (\d+)", out):
        s["brightness"] = int(m[1])
    return s


def mouse_apply(v):
    mode = v["mode"]
    args = ["mode", mode]
    if mode in ("on", "breathing"):
        args += ["color", "".join(f"{round(x * 255):02x}" for x in colorsys.hsv_to_rgb(float(v["h"]), float(v["s"]), 1))]
    if mode in ("cycle", "breathing"):
        # the panel has no speed control for the mouse: one cycle or breath every 6 seconds
        args += ["duration", "6000", "brightness", str(max(0, min(255, int(float(v["brightness"])))))]
    ratbag(mouse_name(), "led", "0", "set", *args)


def attempt(f):
    try:
        return f()
    except (OSError, subprocess.SubprocessError, TypeError) as e:
        print(e, file=sys.stderr)
        return None


def main():
    what, *args = sys.argv[1:] or ["help"]
    values = dict(a.split("=", 1) for a in args if "=" in a)
    if what == "get":
        print(json.dumps({"kbd": attempt(lambda: Keyboard().state()), "mouse": attempt(mouse_state)}))
    elif what == "kbd":
        kb = Keyboard()
        kb.apply(values)
        if "save" in args:
            kb.ask(SAVE, LIGHTING)
    elif what == "mouse":
        mouse_apply(values)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.SubprocessError) as e:
        sys.exit(f"{e} {getattr(e, 'stderr', None) or ''}".strip())
