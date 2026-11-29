#!/usr/bin/env bash
# Copy one cliphist entry (the full "id<TAB>preview" line, argument 1) and paste it into the focused window.
# Used by the Quickshell clipboard picker; clippick.sh is the old rofi version.
sel="$1"
[ -n "$sel" ] || exit 0
printf '%s' "$sel" | cliphist decode | wl-copy
sleep 0.15
# Terminals paste with Ctrl+Shift+V, everything else with Ctrl+V.
class=$(hyprctl activewindow -j | grep -oP '"class":\s*"\K[^"]*')
case "${class,,}" in
    *kitty*|*alacritty*|*foot*|*wezterm*|*ghostty*|*konsole*|*terminal*) mods="CTRL SHIFT" ;;
    *) mods="CTRL" ;;
esac
hyprctl dispatch "hl.dsp.send_shortcut({ mods = \"$mods\", key = \"V\" })" >/dev/null
