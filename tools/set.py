#!/usr/bin/env python3
"""Change settings.json values and rebuild: set.py look.glass.card_opacity=0.7 glitch_level='"heavy"' ...
Each argument is dotted.path=JSON value. Used by the Quickshell settings panel (quickshell/pickers/Prefs.qml).
Runs generate.py afterwards and reloads Hyprland, so everything picks the change up."""
import json, subprocess, sys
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
