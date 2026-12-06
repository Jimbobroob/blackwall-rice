# Progress

Status: ⬜ not started · 🟡 in progress · ✅ done
Claude updates this file during every phase. If a phase stops partway, the note says exactly where to resume.

| Phase | Status | Notes |
|---|---|---|
| 0. Design (grilling) | ✅ | Finished 2026-10-30 |
| 1. Foundation | ✅ | Finished 2026-10-30. User visual check passed. |
| 2. Main monitor UI | ✅ | Finished 2026-10-30. Awaiting user visual check. |
| 3. Side monitor dashboard | ✅ | Finished 2026-10-30. Awaiting user visual check. |
| 4. Spotify + Discord widgets | ✅ | Finished 2026-10-30. User confirmed working (voice panel, mute/deafen, Spotify, snip). Discord grid capped at 20. |
| 5. App theming + lock | ✅ | Finished 2026-10-30. Lock tested by user; Vesktop, Spotify (Spicetify) and Firefox confirmed. |
| 6. Polish | ✅ | Finished 2026-10-30. Awaiting user visual check of glitch effects. |

## Step log
_(Claude ticks steps here as they are done, e.g. `- [x] P1.2 install.sh + rollback.sh`)_
- [x] P1.1 git init + .gitignore
- [x] P1.2 install.sh + rollback.sh (rollback tested on dummy targets: home restored byte-identical; multi-install + --last tested)
- [x] P1.3 theme/palette.json + tools/generate.py -> generated/ (lua, kitty, css, qml, fish, starship)
- [x] P1.4 settings.json
- [x] P1.5 Hyprland Lua config (monitors by desc, ws 1-5/6-10, look, binds, Spotify/Discord specials, autostart)
- [x] P1.6 game mode (hypr/modules/gamemode.lua): tested, main-only, writes $XDG_RUNTIME_DIR/rice/gamemode
- [x] P1.7 kitty
- [x] P1.8 fish + starship (starship installed via COPR, login shell is fish)
- [x] P1.9 Rajdhani (tools/install-fonts.sh)
- [x] P1.10 install + verify (hypr/kitty/fish/starship linked, no config errors; S/D toggles tested via rice.toggle_app: open/close on DP-2, windows in special workspaces). User visual check passed.
- [x] P2.1 Quickshell skeleton (quickshell/, Theme + Settings singletons, per-monitor scopes keyed by role, KVM-safe)
- [x] P2.2 bottom bar (workspaces, title, now-playing, volume, network, 24h clock); hides in game mode (tested)
- [x] P2.3 launcher (Super+Space via qs ipc)
- [x] P2.4 volume OSD
- [x] P2.5 notification server (side top-right, history in Notifs.history for the phase 3 bell)
- [x] P2.6 main widgets: digital clock + weather (Open-Meteo), placed from settings.json
- [x] P2.7 autostart: `qs` added, rumda bar no longer runs; no waybar/dunst/rofi autostarts exist (rofi only for clipboard picker)
- [x] P3.1 side bar (launcher | ws 6-10 | GPU temp | updates | tray | mic | volume | network | bell | power)
- [x] P3.2 power menu (lock, log out, suspend, reboot, shut down; checked visually, actions not fired)
- [x] P3.3 notification history panel (bell)
- [x] P3.4 widgets: analog clock + date, calendar, weather, system stats, network speed (checked live)
- [x] P3.4b cava visualiser (Fedora's cava has no pipewire input, so it uses `pulse`; tested with sounds)
- [x] P3.5 layout driven by settings.json widgets.side (spotify/discord entries kept for phase 4)
- [x] P4.1 Spotify widget (MPRIS: art, title, artist, progress, prev/play-pause/next); WidgetHost masks only non-interactive widgets (Card.interactive). Rendered on DP-2; no track was playing, so live art/progress still to confirm.
- [x] P4.2 Discord feasibility check: local RPC ruled out (Vesktop's arRPC has no voice events, rpc.voice.read needs approval). User chose **option B: Vencord plugin** (recorded in design.md).
- [x] P4.3 Plugin source `vencord/riceVoice/` (index.ts renderer: voice members, speaking, mute/deaf, 250ms publish; native.ts: Unix socket `$XDG_RUNTIME_DIR/rice/discord.sock`, commands mute/deafen). **Not built or run yet.**
- [x] P4.4 Quickshell `services/DiscordVoice.qml` + `widgets/DiscordWidget.qml`; layout slot `discord` live. Tested against a fake socket server (members, speaking ring, mute icon, offline state, reconnect). Mute/deafen button clicks not tested.
- [x] P4.5 Vencord built with the plugin via `tools/build-vencord.sh` (pnpm installed in ~/.local; plugin is copied into the Vencord tree because a symlink breaks its path aliases).
- [x] P4.6 Vesktop pointed at `~/.local/share/vencord-src/dist` (state.json `vencordDir`), RiceVoice enabled, flatpak overrides for that dir (ro) and `xdg-run/rice`, Vesktop restarted. Socket live; widget shows 'not in a call'. (Backups of the old Vesktop state/settings are in the session scratchpad.)
- [x] P4.7 Live test: user confirmed everything works (voice panel in a real call, Spotify, snip bind).
- [x] P4.8 (user request) `Super + Shift + S` snip bind (`hypr/scripts/snip.sh`: drag a region or click a window, then swappy). Registered, not yet fired interactively.
- [x] P4.9 Discord widget member grid (square-ish, cap 20, speakers first, +N more).
- [x] P4.10 Spotify widget volume knob (drag around it or scroll; Spotify's own volume over MPRIS).
- [x] P5.1 `tools/gen_apps.py` (called by generate.py): GTK css/settings.ini, qt5ct/qt6ct conf + colour scheme, btop, yazi, cava, fastfetch, hyprlock, hypridle, Firefox chrome + user.js, Spicetify theme, Vesktop theme, all from the palette
- [x] P5.2 install.sh run for the new links (backup `~/rice-old-backup/20261030-204452`); `tools/apply-gsettings.sh` (dark scheme, adw-gtk3-dark, Papirus-Dark, font, cursor; old values saved, `--restore` undoes)
- [x] P5.3 Checked live: btop, yazi, Nautilus (GTK4) and qt6ct render in the palette. Cursor theme is Adwaita for now (`settings.json` look.cursor)
- [x] P5.4 Vesktop: `tools/install-vesktop-theme.sh` copied + enabled blackwall.theme.css (needs a Vesktop restart to show)
- [x] P5.5 hyprlock.conf (Rajdhani clock/date, weather via `hypr/scripts/lock_weather.py`, input field; main + side monitors by desc) and hypridle.conf (lock after `lock.idle_minutes` = 60); Hyprland rule `idle_inhibit = fullscreen`; hypridle + cursor set in autostart. **Not yet tested: hypridle not installed, hyprlock not fired.**
- [x] P5.6a hypridle, hyprlock, fastfetch installed; fastfetch renders with the themed config; hypridle running. Lock tested by the user: works.
- [x] P5.7a Spicetify binary installed, Blackwall theme present (current_theme=Blackwall), cursor set to Bibata-Modern-Classic in settings.json.
- [x] P5.7b Spotify dir chmod done by user; Spicetify applied after copying jsHelper + css-map.json from the v2.46.4 release next to the binary; header tint pinned to red
- [x] P5.8 Firefox themed (seen); Vesktop theme overrides Discord's current brand variables (checked live: no blue left on Friends); user confirmed. `Super + B` opens Firefox.

- [x] P6.1 Glitch shaders (`quickshell/fx`: pop-in, scanlines, workspace tear), levels subtle/medium/heavy in settings.json; pop-in on widgets, launcher, power menu; scanlines on cards/launcher/power menu. Tear checked live; pop-in loads without errors, not caught mid-animation. Heavy/subtle not visually compared.
- [x] P6.2 Wallpapers (user chose different per monitor): hyprpaper from settings.json, autostart; widgets moved to Bottom layer. Checked on both screens.
- [x] P6.3 Review: no Hyprland config errors, both monitors/modes/positions right, qs/hypridle/hyprpaper running, links in place, fonts installed. Not re-tested this phase: lock, game mode, KVM unplug.
- [x] P6.4 README.md
- [x] P6.5 (user request) Liquid-glass bars: GlassPanel + blur layer rules; bar_opacity/bar_tint in settings.json.
- [x] P6.6 (user request) main bar back to solid (glass only on side bar); tray shows the Discord icon for Vesktop; widgets recoloured black + red.
- [x] P6.7 (user request) glitches re-roll seed, strength and length on every play (pop-in and workspace tear).
- [x] P6.8 (user request) main clock: no seconds; weather moved down (margin y 212) so the two no longer overlap.
- [x] P6.9 (user request) main bar auto-hide (bar.main_autohide). Tested: hidden by default, appears at the bottom edge, hides after leaving.
- [x] P6.10 (user request) side widgets re-placed around the new wallpaper; cava 560px wide. Checked in a screenshot.
- [x] P6.11 (user request) Discord widget moved under the weather card (top-left [754,310]).
- [x] P6.12 (user request) network widget moved to Discord's old slot (bottom-right [48,232], above cava).
- [x] P6.13 (user request) side clock is backgroundless (Card.bare).
- [x] P6.14 (user requests) Spotify moved to top middle (top-left [1020,48]); side clock now digital 24h (clock.side_style = digital) with a tightened layout.
- [x] P6.15 (user request) system stats moved above network (bottom-right [48,492]).
- [x] P6.16 (user request) calendar and weather moved to bottom-left (where system stats was): calendar [92,48], weather [426,48].
- [x] P6.17 (user request) system + network nudged up 80px (margins 572 / 312).
- [x] P6.18 (user request) top row is now clock | Discord [420,48] | Spotify [788,48].
- [x] P6.19 (user request) widget cards are liquid glass (Card uses GlassPanel, card_opacity 0.5, blur layer rule); card titles brightened to red.
- [x] P6.20 (user request) widget cards: liquid glass replaced by plain translucent (card_opacity 0.65, no blur).
- [x] P6.21 (user request) side clock has its background back; both bars now use the same plain translucent style as the cards (Settings.panelAlpha); GlassPanel and the bar blur rule removed.
- [x] P6.22 (user request) side-bar tray icons (Spotify, Steam, Discord) forced into the palette: light grey, red on hover (MultiEffect colorization).
- [x] P6.23 (user request) side bar: groups separated by red_dim dividers (status | tray apps | controls | bell+power); GPU temp bigger (12px, white, red icon); labels use text colour.
- [x] P6.24 (user request) system + network moved right (margin 16, flush with the notification toasts).
- [x] P6.25 (user request) Neovim colourscheme `blackwall` generated from the palette, linked into ~/.config/nvim/colors, init.lua switched to it (backup: ~/rice-old-backup/nvim-init.lua.pre-blackwall). Checked in kitty on a C++ file; diagnostics/LSP colours not seen live.
- [x] P6.26 (user request) terminals: liquid glass replaced by plain translucent (terminal_opacity 0.7, no_blur rule, tint 0, global blur back to 4/2).
- [x] P6.27 (user request) terminal_opacity 0.7 -> 0.82.
- [x] R1 (user request) clipboard history fixed: the watcher was not running (and nothing restarted it); now supervised text+image watchers (clipwatch.sh), picker script + palette-generated rofi theme. Tested: copy -> list -> pick -> paste. Not tested: image entries, a fresh login.
- [x] R2 (user request) side-bar tray: middle-click on the Spotify icon quits it (`flatpak kill com.spotify.Client`); its tray menu has no Quit. Reload clean; click not tested.
- [x] R3 (user request) Super+Q quits Spotify/Vesktop outright (they hid to tray on close). Reload clean; not tested on the apps.
- [x] R4 (user request) side bar docked instead of floating (no margins/rounded corners). Checked in a screenshot: flush at x0, 44x1440, windows still tile beside it.
- [x] R5 (user request) no gap between the side bar and windows (gaps_out left 0). Config clean; Vesktop now at x46 (bar 44 + 2px border).
- [x] R6 (user request) widget drawer: side widgets slide out/in (Super+W, `qs ipc call side widgets`, button under the launcher). Checked: closed = only main widgets exist, open = all in their old spots (screenshot), closes again. Slide animation itself not watched; no auto-close.
- [x] R7 (user request) widget drawer reworked: clock + cava stay on the wallpaper, rest in tabs (System / Media / Date) that drop down when hovering the top of the side monitor (quickshell/widgets/TopDrawer.qml, settings widgets.tabs). Checked live: opens on hover, tab switch on hover, closes after leaving. Slide animation not watched.
- [x] R8 (user request) Spotify widget shows on the side wallpaper while playing, Discord widget while in a call (widgets.side `when`, 8s linger). Tested: play -> shown, pause -> gone after ~8s; layout checked in a screenshot. Not tested: an actual Discord call.
- [x] R9 (user request) drawer tabs + widgets wrapped in one box hanging from the top edge. Checked in a screenshot (System tab). Media/Date tabs not seen (cursor-move hover doesn't switch tabs); they fit the 1040px window by size.
- [x] R10 (user request) System tab: sysstats + network side by side (260px wide, equal height), VRAM/disk/uptime rows, new ProcsWidget (top 8 apps, btop-style segmented CPU meter). Checked in screenshots; processes refresh every 2s. Media/Date tabs untouched but not re-seen.
- [x] R11 (user request) processes feed always on (services/Procs.qml) instead of starting with the card: list is filled 0.5s after opening (screenshot). top uses ~6 MB RSS, ~1% CPU.
- [x] R12 (user request) system card bars go upwards (5 vertical bars, same card size). Checked in a screenshot.
- [x] R13 (user request) clicking a drawer tab pins the drawer on that tab; pinned tab shows a pin glyph. Glyph checked in a screenshot (pinned via IPC); the click itself not tested (no input tool).
- [x] R14 (user request) Media tab: any-player media card (Players service, switch button), seekable progress bar, per-app volume mixer, synced lyrics (lrclib). Checked in screenshots: Spotify picked over a paused Firefox, mixer shows output + Spotify, lyrics shows 'no lyrics found' for an instrumental track (lrclib has none). Spotify MPRIS seek confirmed with playerctl. Not seen: synced lyrics scrolling live, clicks on seek/mixer/switch (no input tool).
- [x] R15 (user request) Discord no longer overflows the Media tab in big calls: drawer window 1040 -> 1500px. Checked: layer 1500x800 centred, panel unchanged. Not seen: a real 5+ person call.
- [x] R16 (user request) Media tab re-laid: discord + stretched mixer on top (920px), media card centred below; lyrics removed; mixer output row has a device list (click to switch default sink). Checked in screenshots (layout; list open shows all 6 sinks with the current one marked). Not tested: clicking a device (no input tool).
- [x] R17 (user request) Media tab: Discord full width at the bottom, grows only downward (6 per row); mixer stretches beside the media card and matches its height; wallpaper Discord capped at 3 per row. Checked with 14 fake members in a screenshot (3 rows, width unchanged), fake removed. Wallpaper version not seen in a call.
- [x] R18 (user request) Date tab: forecast (12 h + 5 days), sun card, timer + stopwatch, reminders (launcher `remind ...`, IPC, saved to state). Also fixed the drawer picking the wrong tab column (matched by index now). Checked in screenshots; reminders tested via IPC: saved, listed, invalid time rejected, one fired as a toast. Not tested: typing `remind` in the launcher, timer end sound, button clicks (no input tool).
- [x] R19 (user request) rice moved from ~/rice to ~/source/rices/blackwall-rice (same disk, plain rename); all 21 symlinks in ~ repointed, path updated in docs/comments/rice skills, regenerated. Checked: no broken links, hyprctl configerrors clean, Quickshell loads clean with all layers, clipboard watcher still running.
- [x] R20 (user request) Super+Shift+arrows swaps the focused window with its neighbour (hl.dsp.window.swap). Reload clean; tested down/up swap on workspace 1 via eval and swapped back. Cross-monitor swap not tried.
- [x] R21 (user request) Super+Shift+arrows flips the split (togglesplit) when there's no window that way, then makes sure the window lands on the pressed side. Tested via eval on two stacked windows: right/down/left/down all correct, layout restored. Real key presses and the alone-on-workspace cross-monitor swap not tried.
- [x] R22 (user request) Alt+Tab window switcher (quickshell/switcher/Switcher.qml + services/SwitcherState.qml, rice.focus_window in special.lua): live-preview tiles of every window, MRU order, release Alt to switch (non-consuming release bind so Alt still reaches games). Reload clean; opened via IPC and screenshotted (5 windows, live previews incl. hidden Spotify/Discord, previous window preselected). Not tested: real Alt+Tab key presses, switching into a hidden Spotify/Discord window.
- [x] R23 (user request) launcher rows show the app's existing bind on the far right (`appBinds` in Launcher.qml; Super+D goes on Vesktop, not the Discord flatpak). Checked in a screenshot from a scratch launcher-only instance filtered to the bound apps: all four labels right-aligned, desktop entry ids match, no load errors. Not seen: typing a search in the real launcher, the red label on a selected row (no input tool).
- [x] R24 (user request) launcher: Alt+1..8 launches a row (label on the far right, after any bind label); 8th row no longer clipped (window height 400 -> 416, spacer removed so the column fits exactly); drawer `'pad' of null` warning fixed (binding keeps its own card reference). Checked with scratch instances: screenshots of the full list, a selected bound row (red labels) and a reminder row (no Alt label); drawer on the Date tab opened/closed 3 times gave 9 warnings on the old code and 0 on the new. Not tested: real Alt+digit presses (no input tool), the Media tab's Discord card in the warning test.
- [x] R25 (user request) Discord card removed from the side wallpaper (`widgets.side` entry deleted, regenerated); it stays in the Media tab. Checked live: `rice-widget-discord` layer gone, clock + cava still there, configerrors clean, Quickshell still connected to the Vesktop voice socket. Not seen: the Discord card in the Media tab after the change (no way to switch tab without input).
- [x] R26 (user request) Spotify special workspace removed: normal window, no autostart, Super+S opens it or jumps to its window. Also fixed Spotify quitting silently on launch: stale SingletonLock from an old DHCP hostname (locks deleted, nothing in the repo). Checked: Spotify starts and gets a window; after reload it stays on workspace 7 and special:spotify is gone; configerrors clean. Not tested: pressing Super+S (a game was focused), opening Spotify from scratch under the new rules, a fresh login.
- [x] R27 (user request) Super+S only launches Spotify, the jump to an open window is gone. Checked: reload clean, live bind is a plain exec_cmd, configerrors clean. Not tested: pressing Super+S, including what Spotify itself does when launched while already open.
- [x] R28 (user request) Super+S removed (bind, launcher label, keybind notes); Spotify now runs from the terminal. Added a generated `blackwall` theme for spotify_player (`gen_spotify_player`, linked through links.txt). Checked: reload clean, configerrors clean, live binds have no Super+S, theme parses as TOML, no other generated file changed. Not tested: how the theme looks in spotify_player, and the launcher label update.
- [x] R29 (user request) Audio bars moved into spotify_player and the side `cava` widget removed. Checked: with Soloist paused, a test tone on the speakers left `soloist_sink.monitor` at 0 while the speakers' monitor saw it; a test run of spotify_player in a private pty drew bars in the theme colours with its cava child, which exits with the app; the side widget's cava process is gone. Not tested: the bars in the user's own window (needs a restart of the running app), and hiding after silence.
- [x] R30 (user request) Soloist services, `soloist-update` and spotify_player's `app.toml` moved into the rice through links.txt; the API key stays outside it. spotify_player colours pushed towards Blackwall, with the progress bar as a thin line. Checked: both services still enabled and active after the move, `soloist-update` runs through its link, a throwaway window showed the new colours and the bars. Not tested: a fresh install (install.sh links the services but doesn't enable them), or a reboot.
- [x] R31 (user request) Media card volume knob stuck at 100 with spotify_player: MPRIS always reported 1.0 because spotify_player never published its volume. Patched the local fork to publish it (0 while muted) and to round incoming knob values; rebuilt and installed. No QML change. Checked with a private test instance over D-Bus: MPRIS went 1.0 -> 0.46 within 2s, matching PipeWire's 46%, and setting 0.46 gave Volume(46); 49 tests pass. Not tested: the knob on screen (needs spotify_player restarted), knob clicks or drags (no input tool), mute, rounding of a value like 0.29, `cargo fmt` and `clippy` (not installed).
- [x] R-navbar (user request) side bar looks as before (docked strip; pill, window title and clock dropped); wheel over it steps workspaces 6-10; side workspaces on Super+Alt+1…5 (move: Super+Alt+Shift+1…5).
- [x] R-pickers (user request) Charms, Clip and Cal pickers from glyph-rice in the current style (Super+., Super+Shift+V, click the side clock); side bar window title and clock back.
- [x] R-prefs (user request) settings panel (Super+I) with look / bar / clock / lock sections, saving through tools/set.py.
- [x] R-polish (user request) panel style setting: new 'polished' look (solid cards, big radius, quiet borders, no scanlines/ticks) is the default; 'classic' restores the old look in one setting.
- [x] R-popups (user request) Wi-Fi/Bluetooth popup (side bar network + Bluetooth buttons) and bottom deck (hover bottom edge / Super+Shift+W) on the side monitor.
- [x] R-quick (user request) Quick panel (Super+A) on the main monitor; main monitor bar removed (bar.main_enabled=false).
- [x] R-ws10 (user request) side bar lists workspaces 1-10 in two groups, marks the active workspace on both monitors.
- [x] R-calendar (user request) full local calendar: day/week/month views, events with repeats and alerts, editor, saved to ~/.local/state/rice/calendar.json. Recurrence/layout/alert logic tested with node (tools/test-calendar.js).
- [x] R-holidays (user request) calendar: UK public holidays (rules + weekly gov.uk list for one-off days, `calendar.holidays`), a work-day status per day (office / home / off; Mon–Fri office by default, `calendar.work_days`), events can set "my day" and all-day events can span several days; editor shortcuts birthday / time off. Off (PTO) beats home beats office; your events beat holidays. Tested with node (rules match gov.uk dates 2019–2028 for all three regions except one-off days; status cases), screenshots of month + week view and the editor with test events (removed after), the editor's save path run once (time off preset, 3 days). Not tested: real clicks/typing in the editor (no input tool), the gov.uk refetch after 7 days, offline start without the cached list.
- [x] R-ctrlalt (user request) side workspaces on Ctrl+Alt+1…5, move a window with Ctrl+Alt+Shift+1…5 (Super+Alt versions removed). Reload clean, configerrors clean, live binds checked with `hyprctl binds`. Not tested: real key presses.
- [x] R-snip (user request) Quickshell snip toolbar like glyph-rice's (freeze, region/window/screen/record, timer, loupe + colour, thumbnail card, built-in editor) replaces slurp + swappy; REC button in the side bar while recording. Reload + configerrors clean, no QML warnings. Checked via IPC + sent keys: toolbar and loupe (screenshots), Enter with no selection saves a 1920x1080 png to ~/Pictures/Screenshots and puts image/png on the clipboard, thumbnail card (screenshot), editor opened on a test image (screenshot), record mode via Tab x3 + Enter makes a 1920x1080 mp4 and stops via the snip key and `qs ipc call snip stop` (test clips deleted), REC button seen in the side bar. Not tested: dragging a region, clicking a window, clicking the card, drawing in the editor and saving, timer captures, region recording (no mouse input tool).
- [x] R-snip-audio (user request) snip recordings include desktop audio (`pactl get-default-sink`.monitor), toggle chip + `A` in record mode. Tested: 3s clip has an opus audio track with real signal (mean -24.5 dB), clip deleted; toolbar chip seen in a screenshot. Not tested: clicking the chip, switching the output device mid-recording (stays on the old one).
- [x] R-capslock (user request) side workspaces via a Caps Lock toggle (a held-Caps xkb Mod3 modifier was tried first and dropped): with it on, Super+1…5 / Super+Shift+1…5 act on 6-10. Ctrl+Alt binds removed. Reload clean, configerrors clean, binds on SUPER and SUPER+CAPS, `caps_lock` read from `hl.get_devices()` works (0 keyboards on). Not tested: real key presses with Caps Lock on.
- [x] R-notes (user request) Planify on `Super + R` (hidden side-monitor workspace like Discord, autostarted) and a quick notes popup on `Super + N` (Quickshell, saved to ~/.local/state/rice/notes.json). Fixed the shared show/hide: a cold first press now shows the app once its window opens. Reload + configerrors clean, no QML errors. Checked: notes grid screenshot with test notes, Enter + typed keys (send_shortcut) edit and save to disk, Ctrl+N then Esc drops the empty note, Delete shows the confirm (screenshot) and Enter removes, Esc closes, notes survive a Quickshell reload (test notes cleared after); Planify cold start via `rice.toggle_app` shows it on the side monitor focused, warm hide/show/hide correct. Not tested: physical key presses for Super+R/N, mouse clicks on cards, long notes scrolling, Planify autostart at a fresh login, the launcher's Super+R label.
- [x] R-steam (user request) Steam (Flatpak, class `steam`) joins `rice.apps`: autostarts hidden in special:steam, `Super + S` shows/hides it on the side monitor, `Super + Q` quits it with `-shutdown`, launcher label `Super+S`. Games (`steam_app_*`) are untouched. Reload + configerrors clean; the running Steam window was parked on reload; `rice.toggle_app("steam")` showed it on DP-2 focused, and hid it again. Not tested: physical key presses, Super+Q quitting Steam, a cold start from the toggle, autostart at a fresh login.
- [x] R-steam-main (user request) Steam shows on the main monitor: apps in `rice.apps` can set `screen` (default side); Steam uses `main`.
- [x] R-iotas (user request) Quick notes popup replaced by Iotas (flathub `org.gnome.World.Iotas`, system install): `rice.apps.notes` on the main monitor, `Super + N` toggles it, autostarted hidden, launcher label. Notes.qml / QuickNotes.qml removed (notes.json was empty, left in place). Iotas and Planify get read-only flatpak access to the generated gtk.css. Reload + configerrors clean, fresh Quickshell load has no errors; Iotas parked in special:notes, toggle showed it on HDMI-A-1 focused (screenshot: rice backgrounds/font) and hid it. Not tested: physical keys, Super+Q on Iotas, the red accent on a selected note (no notes made), Planify's new colours (needs a Planify restart), autostart at login.
- [x] R-games-ws1 (user request) Super+Tab skips windows in a `rice.apps` special workspace (moving them broke the toggle). One `games-on-main` rule (`^steam_app_.*$` -> main monitor, workspace 1) replaces the THE FINALS / Overwatch rules (Overwatch's gamescope launch option is gone, user removed it). Reload + configerrors clean; guard checked on the live Steam window (special:steam -> blocked), all hidden apps still parked. Not tested: a real Super+Tab press, launching a game.
