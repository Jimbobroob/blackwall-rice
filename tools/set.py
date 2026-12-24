#!/usr/bin/env python3
"""Change settings.json values and rebuild: set.py look.glass.card_opacity=0.7 glitch_level='"heavy"' ...
Each argument is dotted.path=JSON value. Used by the Quickshell settings panel (quickshell/pickers/Prefs.qml).
Runs generate.py afterwards and reloads Hyprland, so everything picks the change up. hypridle only reads its config
at start, so it is restarted when a lock.* value changes."""
import json, subprocess, sys, time
from pathlib import Path

RICE = Path(__file__).resolve().parent.parent
path = RICE / "settings.json"
data = json.loads(path.read_text())

for arg in sys.argv[1:]:
    key, _, raw = arg.partition("=")
    node = data
    *parents, last = key.split(".")
    for p in parents:
        node = node[p]
    if last not in node:
        sys.exit(f"unknown setting: {key}")
    node[last] = json.loads(raw)

path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
subprocess.run([sys.executable, str(RICE / "tools" / "generate.py")], check=True, stdout=subprocess.DEVNULL)
subprocess.run(["hyprctl", "reload"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

if any(a.startswith("lock.") for a in sys.argv[1:]):
    subprocess.run(["pkill", "-x", "hypridle"])
    for _ in range(20):  # wait for the old one to go, up to 2 s
        if subprocess.run(["pidof", "hypridle"], stdout=subprocess.DEVNULL).returncode:
            break
        time.sleep(0.1)
    subprocess.run(["hyprctl", "eval", 'hl.exec_cmd("hypridle")'], stdout=subprocess.DEVNULL)
