# Keybinds

Every keybind in the rice. **Update this file whenever a bind is added, changed or removed.**
`Super` = Windows key.

## Apps
| Keys | Action |
|---|---|
| `Super + Space` | Open terminal (kitty) |
| `Super + B` | Open Firefox |
| `Super + Enter` | App launcher (Quickshell, centre of main monitor). Esc closes, ↑↓ + Enter. Apps with a bind in this table show it on the far right of their row (`appBinds` in `quickshell/launcher/Launcher.qml`: change it there too if one of these binds changes) |
| `Alt + 1…8` (launcher open) | Launch that row of the launcher; each row shows its number on the far right, and the numbers follow the current search results |
| `Super + D` | Show/hide Discord window (always on side monitor) |
| `Super + R` | Show/hide Planify (to-dos, always on side monitor; starts it if it isn't running) |
| `Super + S` | Show/hide Steam (always on main monitor; starts it if it isn't running). Games still open normally |

## Windows
| Keys | Action |
|---|---|
| `Super + W` | Pin the top widget drawer open/closed (also the button under the launcher in the side bar); hovering the top-centre of the side monitor opens it too; clicking a tab pins it on that tab (click the pinned tab again to unpin) |
| `Super + Shift + W` | Pin the bottom deck open/closed (clock, weather, CPU/GPU/RAM, network, now playing; side monitor). Hovering the bottom-centre of the side monitor opens it too |
| `Super + Q` | Close window (Spotify / Vesktop / Steam: quit the app, they otherwise stay in the tray; Steam shuts down cleanly with `-shutdown`) |
| `Super + F` | Fullscreen |
| `Super + V` | Toggle floating |
| `Super + ← ↑ → ↓` | Move focus |
| `Super + Shift + ← ↑ → ↓` | Move the focused window that way: swaps with the window there (they trade places and sizes). If there's none on the workspace that way, the split flips instead (e.g. two stacked + `→` = side by side, this one on the right). Alone on a workspace: swaps with the other monitor's window |
| `Super + Ctrl + ← → ↑ ↓` | Swap the workspace's two halves, whole: `←`/`→` swap left and right, `↑`/`↓` swap top and bottom, whichever window has focus. Each half keeps its windows, their layout and its width (e.g. one tall window on the left + two stacked on the right → the stacked pair goes left, the tall one right). Two stacks side by side swap window by window. Does nothing if the halves can't be told apart (e.g. three different-looking stacks) or there's only one window. Also `hyprctl eval 'rice.flip("left")'` |
| `Super + Tab` | Throw focused window to the other monitor (does nothing on Discord, Steam, Planify or Iotas: they stay in their hidden workspace) |
| ``Super + ` `` (key above Tab) | Focus the other monitor (even if it's empty); the pointer goes with it. Press again to come back. Works in game mode too |
| `Alt + Tab` | Window switcher: live previews of every open window on both monitors (hidden Discord too), most recent first. Hold Alt and tap Tab to step (`Alt + Shift + Tab` goes back), let go of Alt to switch. While open: arrows / mouse move, Enter or click picks, Esc cancels |
| `Super + Left-drag` | Move window |
| `Super + Right-drag` | Resize window |

> **Game mode** (a window fullscreen on the main monitor): focus stops following the mouse. Click a window to focus it; hovering does nothing until you leave fullscreen.

## Workspaces
| Keys | Action |
|---|---|
| `Super + 1…5` | Go to workspace 1–5 (main monitor). With Caps Lock **on**, the same keys go to workspace 6–10 (side monitor): `Super + 1` = 6 … `Super + 5` = 10 |
| `Super + Shift + 1…5` | Move focused window to workspace 1–5 (Caps Lock on: 6–10) |

## System
| Keys | Action |
|---|---|
| `Super + L` | Lock screen |
| `Super + O` | Turn the side monitor off / on (standby only: its windows and workspaces stay put). If it had focus, focus and the pointer go to the main monitor. Does nothing if the main monitor is off or missing. Works in game mode too. Waking the screens after an idle or lock-screen screen-off turns both on again |
| `Super + Shift + O` | Same for the main monitor (OLED): off / on, focus goes to the side monitor. Does nothing if the side monitor is off or missing |
| `Super + A` | Quick panel (bottom-right of the main monitor): clock, Wi-Fi / Bluetooth pills with lists, volume and mic sliders, mini player, settings and lock buttons. Esc or a click outside closes |
| `Print` / `Super + Shift + S` | Snip toolbar on the focused monitor (screen freezes). Modes: region / window / screen / record, plus a timer (off / 3s / 10s). Drag = region (captures on release), `Space` = window mode (click a window), `Tab` / `Shift+Tab` = next / previous mode, `T` = timer, `A` = sound on/off in record mode (desktop audio, on by default), `Enter` = capture (whole screen if nothing selected), `Esc` = cancel. Shots go to `~/Pictures/Screenshots` and the clipboard; click the corner card to edit. While recording, the same keys (or the red REC button in the side bar) stop it; videos go to `~/Videos` |
| Snip editor (inside it) | `P` pen, `A` arrow, `R` rect, `B` blur, `T` text, `1…4` ink (red / white / black / yellow), `[` `]` stroke size, `Ctrl+Z` undo, `Enter` / `Ctrl+S` save over the shot + copy, `Esc` close. Open the last shot from a terminal: `qs ipc call snip edit ""` |
| `Super + Ctrl + V` | Clipboard history (Quickshell, centre of main monitor): list on the left, full entry on the right. Type to search, Tab cycles all / text / links / images, ↑↓ move, Enter pastes it into the window you came from, Delete removes the entry, Esc cancels. Old rofi picker: `hypr/scripts/clippick.sh` (unused) |
| `Super + .` | Emoji / kaomoji / symbols picker (centre of main monitor). Type to search, Tab changes section, arrows move, Enter copies (paste with Ctrl+V), Esc closes |
| `Super + I` | Settings panel (centre of main monitor): look (glitch level, card/terminal opacity, corner radius, Neovim transparency), bar + clock (auto-hide, font size, 24h/12h), screen + lock (OLED brightness, screen-off and lock timers), keyboard and mouse lighting (effect, brightness, speed, colour). ↑↓ change section, click or drag to change a value, Esc closes. Writes `settings.json` through `tools/set.py` (rebuilds generated files + reloads Hyprland about half a second after the last change); brightness, keyboard and mouse talk straight to the hardware instead |
| `Super + N` | Show/hide Iotas notes (always on main monitor; starts it if it isn't running). Inside Iotas its own keys apply (`Ctrl + N` new note, `Ctrl + F` search) |

## Media keys
| Keys | Action |
|---|---|
| `Volume Up / Down` | Volume ±5% (max 100%) |
| `Mute` | Mute speakers |
| `Mic Mute` | Mute microphone |
| `Play/Pause`, `Next`, `Prev` | Control the current player (Spotify) |

## Audio (no media keys needed)
| Keys | Action |
|---|---|
| `Super + =` / `Super + -` | Volume ±5% (max 100%), hold to repeat |
| `Super + M` | Mute microphone |
| `Super + Shift + M` | Mute speakers |
| `Super + P` | Play/pause the current player (Spotify) |
| `Super + ]` / `Super + [` | Next / previous track |

## Changelog
- 2026-10-30: initial set agreed during design.
- 2026-10-30: added `Super + S` (Spotify), `Super + D` (Discord), `Super + Tab` (window to other monitor).
- 2026-10-30 (phase 1): added `Super + Left/Right-drag` (move/resize), media keys. `Super + Space` and `Super + Shift + V` use rofi until phase 2. Keyboard layout is now UK only, so `Super + Space` no longer switches layout.
- 2026-10-30 (phase 2): `Super + Space` is now the Quickshell launcher (`qs ipc call launcher toggle`). Clipboard history stays on rofi.
- 2026-10-30 (phase 4): added `Super + Shift + S` snip (region or window, via `hypr/scripts/snip.sh`).
- 2026-10-30 (phase 5): added `Super + B` (Firefox).
- 2026-10-30 (refine): `Super + Shift + V` clipboard history fixed (recording was not running) and themed from the palette.
- 2026-10-31 (refine): `Super + Q` quits Spotify/Vesktop (flatpak kill) instead of only closing their window.
- 2026-10-31 (refine): added `Super + W` (widget drawer).
- 2026-10-31 (refine): clicking a drawer tab pins the drawer (mouse, not a key).
- 2026-10-31 (refine): added `Super + Shift + arrows` (swap window with its neighbour).
- 2026-10-31 (refine): `Super + Shift + arrows` also flips the split (stacked <-> side by side) when there's no window that way.
- 2026-10-31 (refine): added `Alt + Tab` / `Alt + Shift + Tab` window switcher (Quickshell, `quickshell/switcher`).
- 2026-11-01: added Super audio binds for keyboards without media keys: `Super + =` / `-` (volume), `Super + M` (mic mute), `Super + Shift + M` (speaker mute), `Super + P` (play/pause), `Super + ]` / `[` (next/previous).
- 2026-11-01 (refine): the `Super + Space` launcher shows each app's existing bind on the far right of its row (labels only, no binds changed).
- 2026-11-01 (refine): added `Alt + 1…8` inside the launcher to launch that row.
- 2026-11-02: swapped `Super + Enter` and `Super + Space`: `Super + Space` now opens the terminal (kitty), `Super + Enter` now opens the launcher.
- 2026-11-02 (refine): `Super + S` opens Spotify or jumps to its window instead of showing/hiding a special workspace.
- 2026-11-02 (refine): `Super + S` only launches Spotify, it no longer looks for an open window to jump to.
- 2026-11-04: removed `Super + S`. Spotify now runs from the terminal (`spotify_player` + Soloist); the desktop app still opens from the launcher.
- 2026-11-05: in game mode (fullscreen on main) focus is click-only (`follow_mouse = 2`) so the cursor slipping onto the side monitor can't steal keys from a game. No binds changed.
- 2026-11-07: window rule `finals-on-main` sends THE FINALS (`steam_app_2073850`) to workspace 1 on the main monitor, wherever it launches. No binds changed.
- 2026-11-07: game mode (fullscreen on main) also parks the side monitor at -6000x0 so the cursor cannot leave the game; it returns to 0x0 afterwards. No binds changed.
- 2026-11-29 (refine): side-monitor workspaces moved from `Super + 6…9`/`0` to `Super + Alt + 1…5`; moving a window there is `Super + Alt + Shift + 1…5`. `Super + Shift + 6…0` removed.
- 2026-11-29 (refine): side-monitor workspace binds use `Super + Alt` instead of `Super + Ctrl` (`Super + Alt + 1…5` go, `Super + Alt + Shift + 1…5` move).
- 2026-11-29 (refine): added `Super + .` (emoji / kaomoji / symbols picker). `Super + Shift + V` now opens the Quickshell clipboard picker instead of rofi. The side bar clock opens a calendar + timer panel on click (mouse only).
- 2026-11-29 (refine): added `Super + I` (settings panel).
- 2026-11-29 (refine): added `Super + Shift + W` (bottom deck on the side monitor). The side bar's network and new Bluetooth buttons open the Wi-Fi / Bluetooth popup (mouse only).
- 2026-11-29 (refine): added `Super + A` (quick panel on the main monitor). The main monitor's bottom bar is switched off (`bar.main_enabled`), so nothing there shows workspaces or the clock any more.
- 2026-11-29 (refine): the calendar panel (click the side bar clock) has its own keys while open: `←/→` previous/next, `T` today, `D`/`W`/`M` day/week/month view, `N` new event, `Space` timer start/pause, `Esc` closes (cancels the editor first). No Hyprland binds changed.
- 2026-11-29 (refine): side-monitor workspace binds moved from `Super + Alt` to `Ctrl + Alt` (`Ctrl + Alt + 1…5` go, `Ctrl + Alt + Shift + 1…5` move). The `Super + Alt` versions are gone.
- 2026-11-29 (refine): `Print` and `Super + Shift + S` now both open the Quickshell snip toolbar (freeze, modes, timer, recording, built-in editor). The old slurp + swappy snip (`hypr/scripts/snip.sh`) is gone.
- 2026-11-29 (refine): snip toolbar: `A` toggles desktop audio for recordings (record mode only, on by default).
- 2026-11-30 (refine): side-monitor workspace binds moved from `Ctrl + Alt` to a Caps Lock toggle: with Caps Lock on, `Super + 1…5` goes to workspace 6–10 and `Super + Shift + 1…5` moves a window there. The `Ctrl + Alt` versions are gone.
- 2026-11-30: keyboard layout is US (`us`) instead of UK. No binds changed, but `Shift + digit` symbols follow the US layout.
- 2026-11-30: window rule `overwatch-on-main` sends Overwatch (`steam_app_2357570`) to workspace 1 on the main monitor. No binds changed.
- 2026-12-04 (refine): added `Super + R` (show/hide Planify on the side monitor, like `Super + D`) and `Super + N` (quick notes popup). The launcher shows `Super+R` on Planify's row.
- 2026-12-06 (refine): added `Super + S` (show/hide Steam on the side monitor, like `Super + D`); Steam autostarts hidden. `Super + Q` on a Steam window quits Steam (`-shutdown`). The launcher shows `Super+S` on Steam's row.
- 2026-12-06 (refine): `Super + S` now shows Steam on the main monitor instead of the side one.
- 2026-12-06 (refine): `Super + N` now shows/hides Iotas (Flatpak notes app) on the main monitor, like `Super + S`. The Quickshell quick notes popup is gone. The launcher shows `Super+N` on Iotas's row.
- 2026-12-06 (refine): `Super + Tab` no longer moves the hidden apps (Discord, Steam, Planify, Iotas). Window rule `games-on-main` sends every Steam game (`steam_app_*`) to workspace 1 on the main monitor, replacing the THE FINALS and Overwatch rules.
- 2026-12-11 (refine): added `Super + Ctrl + ← → ↑ ↓` (swap the workspace's two halves, whole; dwindle `swapsplit` with the split ratio mirrored so each half keeps its width).
- 2026-12-20 (refine): clipboard history moved from `Super + Shift + V` to `Super + Ctrl + V`; the old key is unbound.
- 2026-12-23 (refine): added ``Super + ` `` (focus the other monitor).
- 2026-12-24 (refine): added `Super + O` (side monitor off / on).
