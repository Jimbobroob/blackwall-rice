# Rice Design Doc

The single source of truth for this rice. Everything built in `~/source/rices/blackwall-rice/` follows these decisions.
Built in `~/source/rices/blackwall-rice/`, symlinked into `~/.config` later.

_Started: 2026-10-30_

---

## 1. System facts (detected, not decided)

| Item | Value |
|---|---|
| OS | Fedora 44 |
| Compositor | Hyprland (Wayland) |
| CPU | Intel i5-12600K |
| GPU | AMD Radeon RX 9060 XT (Navi 44) |
| Hyprland | 0.57.0 (Lua config) |
| Keyboard | US (`us`) |
| RAM | 32 GB |
| Font available | JetBrainsMono Nerd Font |

### Monitors
| Output | Panel | Mode | Connection | Role |
|---|---|---|---|---|
| DP-1 | AOC Q27G4ZDR 27" QD-OLED 2560×1440 | 240 Hz | DisplayPort | **MAIN**: gaming + everything active |
| DP-2 | iiyama PL3270Q 32" 2560×1440 | 60 Hz | HDMI through the KVM | **SIDE**: Discord / Spotify "watcher" screen |

Both monitors go through a KVM switch. The rice must handle monitors disappearing/reappearing when the KVM switches.

---

## 2. Who this is for / usage

- **Avid gamer** (primary use).
- **C#** at work.
- Learning **Rust** and **C++** in free time.
- Side monitor is a passive watcher dashboard: Discord + Spotify run hidden, widgets show them.

## 3. Decisions

### Approach
- **Fresh start.** Configs are written from scratch. Existing configs (`rumda`, the `*.backup.*` dirs from 2026-10-29) are reference only.

### Monitor layout
- Physical layout matches Hyprland: **1440p (DP-2) on the LEFT**, **1440p 240 Hz OLED (DP-1) on the RIGHT**, offset 50px down.

### Aesthetic
- **Darker cyberpunk.** Reference: Cyberpunk: Edgerunners riot scene, but **darker**.
- **Red, Blackwall-style**: near-black base, aggressive red as the signature colour.
- **Secondary accent: magenta/pink**, for small details.

### Palette (approved v1, tweakable)
All components read colours from ONE palette file. Never hardcode hex values elsewhere.

| Role | Hex | Use |
|---|---|---|
| base | `#07070A` | background, almost black with a hint of blue |
| surface | `#111116` | panels, widgets |
| overlay | `#1C1C24` | hover states, borders at rest |
| text | `#E6E1E3` | main text |
| muted | `#6E6A75` | labels, inactive |
| **red** | `#FF0033` | **signature (Blackwall)**: active borders, focus, highlights |
| red_dim | `#7A0019` | glows, inactive accents |
| **magenta** | `#FF2AA0` | small details: now-playing, clock, links |
| warning | `#FFB000` | rare warnings |
- **Glitch/HUD intensity: MEDIUM** (sharp/angled corners, thin red borders, techy monospace labels, quick glitch effects on workspace switches and widget pop-ins, scanlines on some panels).
  - Must be **switchable later** (one setting: subtle / medium / heavy). Try medium first.

### Wallpaper
- **Static, the same on both monitors**, very minimal. The user will supply it at the end.
- Because the wallpaper is minimal, **desktop widgets do the visual work**, especially on the side monitor.

### Shell framework
- **Quickshell** runs the bar, all desktop widgets, notifications and the launcher (one tool, one style, GPU shaders for glitch effects, live monitor hotplug for the KVM).

### Bars
- **Main monitor (DP-1): horizontal bar at the BOTTOM**, **sleeker/slimmer** than the side bar. (Changed from "no bar" in round 3.)
  - Contents (left → right): **workspaces 1–5 | focused window title (centred) | mini now-playing | volume | network | 24h clock**
  - **Hidden completely in game mode.**
- **Side monitor (DP-2): vertical bar on the LEFT edge.**
  - Contents (top → bottom): **launcher button | workspaces 6–10 | [space] | tray | volume | network | notifications bell | power menu**
  - Volume + network intentionally **duplicated** from the main bar.
  - **Extras:** **mic mute toggle** (lights red when muted), **dnf updates count** (click to update in the terminal), **GPU temp** mini readout.
  - Final order (top → bottom): launcher | workspaces 6–10 | [space] | GPU temp | updates | tray | mic | volume | network | bell | power
- **No workspace-switch popup.** The bars are enough.

### Workspaces
- **Main (DP-1): workspaces 1–5** (Super+1…5), locked to that monitor.
- **Side (DP-2): workspaces 6–10** (**Ctrl+Alt+1…5**, move a window: Ctrl+Alt+Shift+1…5; R-ctrlalt, was Super+Alt in R-navbar, Super+6…9/0 before), locked to that monitor.

### Volume OSD
- A **thin** volume bar on the **main monitor, just above the bottom bar**.
- **Very quick** to appear and disappear.
- **Shows in game mode too** (allowed to cover the game).

### Notifications
- Shown on the **side monitor, TOP-RIGHT** corner (next to the main monitor).
- **Always shown**, including in game mode (no do-not-disturb).
- **No sound.**

### Launcher
- **Super+Space** opens a search launcher **in the middle of the main monitor**, styled like the rest (glitch-in).

### Windows
- ~~Sharp corners (0px rounding).~~ **Superseded by Afterthoughts: everything is rounded.**
- **2px borders**: red (`#FF0033`) when focused, dark grey when not.
- **6px gaps** between windows.
- **Super+Tab** throws the focused window to the other monitor (onto that monitor's current workspace).

### Keybinds
- Full list lives in **`docs/keybinds.md`**. It must be updated whenever a bind is added or changed.

### Startup
- On login, auto-launch **Spotify** and **Vesktop (Discord)** **hidden** (special workspaces), ready to toggle instantly. Nothing else.

### Login screen
- **Leave GDM as-is.** Theming it is a possible later bonus.

### Install / safety
- Everything is built in **`~/source/rices/blackwall-rice/`**, a **local git repo** (no GitHub for now).
- Install = back up the current `~/.config` entries to **`~/rice-old-backup/`**, then **symlink** `~/source/rices/blackwall-rice/*` into `~/.config`.
- **Rollback = one command: `~/source/rices/blackwall-rice/rollback.sh`.** It removes the symlinks and restores everything from `~/rice-old-backup/`.

### App theming (all use the palette)
- GTK + Qt apps
- Spotify via **Spicetify**
- Vesktop via a **Vencord theme**
- **Firefox** (the user's browser)
- Cursor theme
- btop, yazi, cava, fastfetch

### Lock screen (hyprlock)
- Shows a **big clock (Rajdhani) + weather**.
- **Super+L** locks manually.
- **Auto-lock after 1 hour idle**, EXCEPT while a game or video is playing (idle inhibit).

### Power menu
- Opened from the side-bar button: **lock, log out, suspend, reboot, shut down**.
- Glitch-style overlay but **compact, not too big** (not full-screen).

### Fonts
- **JetBrainsMono Nerd Font**: terminal, code, small UI text.
- **Rajdhani**: display font for clocks, headings and big HUD text.

### Weather
- Location: set in `~/.config/blackwall-rice/private.json`, kept out of the repo (`settings.json` holds a placeholder). Units: **°C, mph**.

### Desktop widgets
- **Side monitor (DP-2)**, the dashboard:
  - Spotify (now playing + controls)
  - Discord voice panel
  - **Analog clock** ("an actual clock") + date
  - System stats: CPU/GPU usage + temps, RAM
  - Audio visualiser (cava)
  - Weather
  - Calendar
  - Network speed
- **Side monitor = pure dashboard.** The **Spotify and Discord windows stay HIDDEN** (Hyprland special workspaces). They are launched at login so they are already running and open **instantly** when toggled. The Spotify widget and the Discord voice widget are the main way to see them.
  - **Super+S** shows/hides the Spotify window. **Super+D** shows/hides the Discord window.
  - Toggled windows **always appear on the SIDE monitor** (over the widgets), never on main, even if main is focused. The same key hides them again.
  - ⚠️ **The Discord voice widget is critical** now that Discord is hidden. Check feasibility first at build time (Discord local RPC with the user's own registered app, or a Vencord plugin exposing voice state).
- **Main monitor (DP-1)**: **only time + weather**, styled **differently** from the side monitor.
  - Time is **digital, 24h**.
- **Everything configurable**: clock style (analog/digital), 12h/24h, which widgets appear on which monitor, and their positions must be settings, not hardcoded. The user expects to change these later.

### Game mode
- **Automatic** when a game is fullscreen on the **main monitor (DP-1) only**: blur, animations and borders off. **Notifications are NOT muted** (they show on the side monitor).
- The **side monitor (DP-2) stays unchanged** during game mode (widgets keep running).

### Apps
- **Spotify desktop app** (widget reads now-playing info).
- **Discord via Vesktop/Vencord** (themed to match).
- **Discord widget = voice-channel panel**: who's in the call, who's speaking, mute/deafen buttons. Feasibility to be checked before building.
- **Editor: Neovim** (the user is learning it), themed, set up for **Rust + C++** (and C# is a bonus).
  - Config **from totally blank** (no kickstart, no LazyVim).
  - **Deferred**: not part of this rice build. It will be done later as a separate, step-by-step learning session.

### Terminal & shell
- **Terminal: kitty** (chosen for its image protocol, maturity and r/unixporn examples).
- **Shell: fish** (replacing bash as the default).
- **Prompt: starship**, themed with the palette, in a **"bubbles" layout** (after oh-my-posh's bubblesextra, the user's old prompt): dark rounded pills with coloured Nerd Font icons; everything left-aligned: path, git, languages and time on line 1; duration, exit status and `user ❯` on line 2. `ls` uses eza with icons. (Changed 2026-10-30: the plain version was too barren.)
- **Terminal greeting: NONE for now.** Terminal opens straight to the prompt. (A fastfetch image like Johnny's gun can be added later. kitty supports real images.)

### Motion
- **Smooth and quick.** Snappy animations, never floaty or slow.

### Phase 1 build decisions (2026-10-30)
- **Hyprland 0.57 reads Lua only** (`hyprland.lua`), so the Hyprland config is written in Lua.
- **Keyboard: UK layout only (`gb`).** The old `us,ara` + Super+Space toggle is dropped (Super+Space = launcher).
- **Game mode affects the main monitor only**: blur/animations/borders are switched off per-window (window rules) for windows on DP-1, because Hyprland's global blur/animation switches would also hit the side monitor.
- **starship installed via COPR** (`atim/starship`). Spotify and Vesktop installed as Flatpaks.
- **Monitors are matched by description** (`desc:`), not port name, so they survive the KVM renaming ports.
- **Main is the XWayland primary output** (R-xprimary), so Proton games call it "Display 1" and open on it at 240 Hz. Set at login and whenever a monitor comes back (`rice.xwayland_primary()` in monitors.lua).
- Until phase 2's Quickshell launcher exists, `Super+Space` and clipboard history temporarily use rofi.

#### Details Claude chose during phase 1 (not discussed in grilling, all changeable)
**Palette / settings**
- `palette.json` gained an **`ansi` block** (green, blue, cyan + bright variants, bright black), because terminal programs need all 16 ANSI colours. Only terminal colours use them.
- `tools/generate.py` builds every colour/settings format into `~/source/rices/blackwall-rice/generated/` (Hyprland Lua, kitty, fish, starship, CSS, QML). Edit the JSON, never `generated/`.
- `settings.json` also holds the **monitor descriptions, modes, positions and workspace lists**, the weather location/units, and a **first-draft widget layout** (anchors + margins per monitor) for phases 2–3 to refine.

**Hyprland**
- **Inactive border colour = `overlay`** (`#1C1C24`), the palette's "borders at rest".
- **Blur stays on** normally (size 4, 2 passes). **Shadows off.** Resize by dragging borders is on.
- Animations: short ease-out curve, windows pop in at 90%, **workspaces slide vertically**, special workspaces slide+fade.
- **Workspaces 1–10 are persistent** (always exist, so the bars can always show them).
- **Special workspaces don't hide on a workspace switch**: Spotify/Discord stay up until you press their key again.
- Mouse sensitivity **0.2** (carried over from the old config).
- **Super+F = real fullscreen** (not maximise). **Super+Tab follows the window** to the other monitor.
- Extra binds not in the original list: **Super+Left/Right-drag** move/resize, and **media keys** (volume ±5% capped at 100%, mute, mic mute, play/pause/next/prev).

**Spotify / Discord toggles**
- Showing an app **focuses its window**. Hiding it **returns focus to the monitor you came from**, and switching straight from one app to the other keeps that return point.
- If the app isn't running, the key launches it first.
- Vesktop's Flatpak reports the class `dev.vencord.Vesktop`, so both that and `vesktop` are matched.
- The toggle can be called from scripts/widgets: `hyprctl eval 'rice.toggle_app("spotify")'` (or `"discord"`).
- On a config reload, any Spotify/Discord window that ended up elsewhere is moved back to its hidden workspace.

**KVM**
- When a monitor comes back, its workspaces (1–5 or 6–10) are moved back to it automatically.
- Any unknown monitor plugged in gets its preferred mode, placed automatically.

**Game mode**
- Triggers on **any real fullscreen window** on main (a fullscreen video counts too, Hyprland can't tell games apart). Maximised windows don't trigger it.
- Also turns off **shadows** for main-monitor windows.
- Writes `1`/`0` to **`$XDG_RUNTIME_DIR/rice/gamemode`** for the Quickshell bar to read.

**Startup**
- "Nothing else" means no other *apps*. Session plumbing also starts at login: **polkit agent** (hyprpolkitagent), the **clipboard history watcher** (`wl-paste --watch cliphist store`) and the D-Bus environment update.
- The old rumda Quickshell bar is no longer started; there is **no bar until phase 2**. The hyprlock config moved to the backup, so **Super+L uses hyprlock's default look until phase 5**.

**Terminal / shell**
- kitty: JetBrainsMono Nerd Font **11.5pt**, **96% background opacity**, 10px padding, no title bar, **red non-blinking block cursor**, no bell, copy-on-select, tabs at the bottom.
- fish: fresh minimal config (none of the old abbreviations were carried over), `~/.local/bin` and `~/.cargo/bin` on PATH, **`ls`/`ll`/`la`/`lt` via eza with icons**, **`cd` via zoxide**.
- Rajdhani is installed per-user (`~/.local/share/fonts`) by `tools/install-fonts.sh`.

**Install**
- What gets linked is listed in **`links.txt`**. `install.sh` **moves** (not copies) the old files into `~/rice-old-backup/<timestamp>/` with a manifest. `rollback.sh` undoes every install newest first (or `--last` for just the latest), and leaves alone anything you changed by hand since.
- Phase 1 links: `~/.config/hypr` (whole folder), `~/.config/kitty` (whole folder), `~/.config/fish/config.fish` (just the file, so fish's own state stays put), `~/.config/starship.toml`.

---

### Phase 2 build decisions (2026-10-30)
- Quickshell config lives in `~/source/rices/blackwall-rice/quickshell`, linked to `~/.config/quickshell`. `quickshell/theme` is a symlink to `generated/` (palette singleton is **`Theme`**, because `Palette` clashes with a Qt type).
- Windows are keyed by monitor **role** (matched by description), so a KVM switch just recreates that monitor's windows. If the side monitor is away, notifications show on main.
- Workspace clicks use `hyprctl eval` (Lua config). Weather is Open-Meteo (no key); lat/long are in `settings.json`.
- Widget `margin` is `[horizontal, vertical]`. Main widgets: clock top-right, weather below it.
- Clipboard history (Super+Shift+V) is still rofi; it wasn't in the phase 2 scope.

### Phase 3 build decisions (2026-10-30)
- Side bar is 44px wide. Bell shows the history count; the power and history popups open next to the bar, bottom-left. Both also work via `qs ipc call side power|history|close`.
- Updates count uses `dnf check-update` every 30 min; clicking it opens kitty running `sudo dnf upgrade`.
- Side widgets are cards (surface fill, thin border, red tick). Clock style (analog/digital) follows `clock.side_style`.
- Stats come from `quickshell/scripts/stats.sh` (1 s samples); GPU is read from the amdgpu hwmon/`gpu_busy_percent`.

### Phase 4 build decisions (2026-10-30)
- **Discord voice widget uses a custom Vencord plugin** (option B). Discord's local RPC is out: Vesktop's arRPC has no voice/speaking events and `rpc.voice.read` needs Discord approval. The plugin reads voice state from Discord's stores inside Vesktop and talks to Quickshell over a Unix socket in `$XDG_RUNTIME_DIR`; mute/deafen go back over the same socket. Needs a locally built Vencord that Vesktop is pointed at.
- Spotify widget is interactive: `Card.interactive` makes `WidgetHost` accept mouse input (other widgets stay click-through).

---

### Phase 5 build decisions (2026-10-30)
- App themes are all generated by `tools/gen_apps.py` from the palette into `generated/`, then linked (see `links.txt`). Qt uses qt6ct + Fusion with a generated colour scheme (no Kvantum). GTK uses adw-gtk3-dark with libadwaita colour overrides, Papirus-Dark icons.
- Cursor theme is `settings.json` → `look.cursor` (Adwaita for now). Lock timeout is `lock.idle_minutes` (60).
- hyprlock: main monitor gets clock + date + weather + password field; the side monitor shows only a quiet clock. hypridle locks via `loginctl lock-session`; fullscreen windows (games, video) inhibit it via a Hyprland window rule, and browsers' video inhibitors count too.
- Vesktop's theme is *copied* (not linked) because the Flatpak sandbox can't see `~/source/rices/blackwall-rice`: run `tools/install-vesktop-theme.sh`.

### Phase 6 build decisions (2026-10-30)
- **Wallpaper differs per monitor** (user choice, overrides "same on both"): main = kimono (2560x1440, true-black copy, see R-trueblack), side = dark red cyberpunk (2560x1440). Files in `~/Pictures/Wallpapers`, paths in `settings.json` → `wallpaper`; drawn by hyprpaper from `generated/hyprpaper.conf`. Desktop widgets moved to the Bottom layer so they sit above it.
- Glitch effects are Quickshell shaders (`quickshell/fx/`, built by `tools/build-shaders.sh`): widget/launcher/power-menu pop-in (slice shift + RGB split), scanlines on cards, and a red/magenta tear overlay on workspace change (skipped in game mode on main). Levels come from `settings.json` → `glitch_levels`.
- **Widgets are black + red** (user request): cards are near-black (`base` at 90%) with `red_dim` borders, and magenta is dropped from the desktop widgets (the bars keep it for small details). The side tray shows Discord's own icon instead of Vesktop's.
- **Main bar auto-hides** (user request): it slides away and returns when the pointer touches the bottom edge of the main monitor (hides ~0.45s after it leaves); windows use the full screen height. `settings.json` → `bar.main_autohide` (false = always visible, reserves space). The side bar is unchanged.
- **Side widget layout re-planned around the wallpaper** (user request): top strip = clock, Discord, Spotify (above the head); bottom-left = system stats + Spotify (dark floor); bottom-right = network above cava (cava narrowed to 560px); Discord sits under the weather card (grows downward during a call). Left-middle and the figure stay clear. It's all `settings.json` → `widgets.side`, so a new wallpaper means re-placing here.
- **Cards and both bars share one plain translucent style** (user request; liquid glass tried and dropped): `base` at `look.glass.card_opacity` (0.65) with a thin `red_dim` border, no blur or sheen. The side clock has its background back. (Auto-hide for the main bar is unchanged.)
- **Neovim matches the rice** (user request): a palette-generated `blackwall` colourscheme (`tools/gen_apps.py` → `generated/nvim/colors/blackwall.lua`, linked to `~/.config/nvim/colors`) covering core, treesitter, LSP/diagnostics, gitsigns, mini.nvim and blink.cmp, with a transparent background so the terminal's glass shows through (`settings.json` → `look.nvim_transparent`). The user's own existing `init.lua` (C++/C# setup) is untouched apart from its colorscheme line (catppuccin stays installed; `:colorscheme catppuccin` switches back). The from-blank Neovim learning sessions remain separate.
- **Clipboard history is supervised and themed** (user request, used a lot): `hypr/scripts/clipwatch.sh` keeps one text and one image `wl-paste --watch cliphist store` running (restarted if they exit; started at login), and `Super+Shift+V` opens `hypr/scripts/clippick.sh`, a rofi picker themed from the palette (`generated/rofi/blackwall.rasi`, passed with `-theme` so the user's own rofi config is untouched). A Quickshell-native picker is still a possible later upgrade.

## Afterthoughts (2026-10-30, after phase 3)
Changes the user decided after seeing the rice running. These **override** earlier sections where they conflict.
- **Everything is rounded** (replaces "sharp corners / sharp or angled corners"). One setting, `settings.json` → `look.radius` (default **12px**); chips, buttons and small items use half of it. Applies to:
  - Hyprland windows (rounding with a slightly squircle curve),
  - both bars (now **floating pills** with a 6px gap to the screen edge, not flush),
  - all Quickshell widgets/cards, the launcher, notification toasts, the volume OSD, the power menu and the history panel.
- ~~**Terminals are "liquid glass"**~~ **Superseded: terminals are plain translucent** (opacity `look.glass.terminal_opacity` 0.82, no blur, no red tint, normal borders). Original: **Terminals are "liquid glass"**: kitty is translucent (`look.glass.terminal_opacity`, default **0.16**) over a stronger background blur (`look.glass.blur_size` 10, `blur_passes` 3, vibrancy up), with a **red tint** (`look.glass.tint`, default 0.06: the base colour blended toward the signature red) and a soft translucent red edge. Other windows keep their normal look. Opacity is generated into kitty's `colors.conf`, so edit `settings.json` and run `tools/generate.py`.
- The "sharp/angled corners" part of the glitch/HUD description no longer applies. Thin red borders, monospace labels, scanlines and glitch effects (phase 6) still do.

## 4. Build plan
Built in 6 phases. Details, steps and done-checks are in **`docs/phases.md`**. Progress is tracked in **`docs/progress.md`**.
Each phase is started with its slash command in Claude Code: `/rice-phase-1` … `/rice-phase-6`. `/rice-status` shows where things stand.

## 5. Later / out of scope (do NOT build unless asked)
- Neovim config from blank (separate learning sessions)
- Terminal image (e.g. Johnny's gun) via fastfetch
- Login screen (GDM) theming
- Wallpaper: the user supplies it in phase 6
- Pushing the repo to GitHub
- Side bar is docked (flush to the screen edge, full height, no rounding, red_dim line on the inner edge only), not floating. Main bar unchanged. (R4)
- Tiled windows sit flush against the docked side bar: gaps_out left = 0 (applies to both monitors). (R5)
- Side monitor: clock and cava (audio) always on the wallpaper; everything else lives in a top drawer (Caelestia-style) that slides down when the cursor hits the top-centre of the monitor, with tabs System (sysstats, network) / Media (discord, spotify) / Date (calendar, weather); hover or click a tab to switch, `Super + W` / side-bar button pins it open. Groups come from `settings.json` -> `widgets.tabs`. Main-monitor clock/weather stay always on. (R6, R7; replaces the R6 slide-from-side version)
- Spotify also comes out onto the side wallpaper on its own (bottom-left) while a player is playing, and goes away ~8s after. Set by the `when` field (`playing` / `call`) on a `widgets.side` entry; it stays in the Media tab too. (R8) The Discord card no longer does this (user request): it only lives in the Media tab. `when: "call"` still works if an entry is added back. (R25)
- The drawer is one box (user request): tabs and widgets sit inside a single translucent panel that hangs from the top edge (top corners off-screen), instead of floating chips and separate cards. (R9)
- Clicking a drawer tab pins the drawer on it (pin glyph on the tab); clicking the pinned tab again unpins. Hover still switches tabs. (R13)
- Date tab (user request): [calendar | forecast] / [weather | sun] / [timer | reminders], 990 wide, right-hand cards stretch. Forecast = next 12 h (time, icon with night variants, temp, rain %) + 5 days (icon, rain %, low-high bar on a shared scale), from the same Open-Meteo call (hourly + daily + timezone=auto). Sun = sunrise/sunset, daylight bar with the sun's position, countdown to the next one. Timer = countdown (5/15/25 presets, -1/+1, scroll the time) + stopwatch, state in services/Timers.qml so they run with the drawer closed; done = critical notification + freedesktop alarm sound. Reminders = services/Reminders.qml, saved to ~/.local/state/rice/reminders.json, added from the launcher (`remind 18:30 raid`, `remind 20m tea`, `remind in 1h30m x`; a past clock time means tomorrow) or `qs ipc call reminders add|list|clear`; missed ones fire on start, marked missed. (R18)
- Media tab (user request): [media card | mixer] over a full-width Discord card; tab `width` 990, `fill` mixer + discord, cards in a line share the tallest one's height. Discord wraps its members to the width (6 per row) so a call only makes it taller, never wider. Lyrics removed (R16). The media card follows any MPRIS player (services/Players.qml: picked by hand > playing > last played > Spotify > first), has a click/drag seek bar and a player switch button under the volume knob when more than one player is loaded. Mixer = output device (button opens the list of output devices; click one to switch) + one slider per app playing audio (streams grouped by application.name; click icon to mute, drag/scroll bar). The wallpaper `when: "playing"` rule means any player. (R14, R16, R17)
- Drawer window is 1500px wide (transparent, input only on the panel) so a full Discord call (20 members, ~790px) beside lyrics still fits; the panel itself shrinks to its contents. (R15)
- System tab (user request): system and network are narrow tall cards side by side, with a btop-style processes card under them (top 8 apps by CPU, same-name processes summed, CPU per core like top; `top` runs all the time in the Procs service (~6 MB, ~1% of a core) so the card is filled on open). The system card shows CPU / GPU / RAM / VRAM / disk (/) as upward bars (percent on top, temp or GB under it) with uptime below. A drawer tab in `column` layout can now put several ids on one line (`[["sysstats", "network"], "procs"]`). (R10)
- Launcher rows show the rice bind that opens that app on the far right (user request): labels only, for kitty, Firefox, Spotify and Vesktop. The plain Discord flatpak stays blank because Super+D opens Vesktop. (R23)
- Launcher quick keys (user request): every app row also shows `Alt+1` to `Alt+8` at the far right, after any bind label, and pressing it launches that row. Alt because plain digits type into the search and Super+digit switches workspace. The reminder row has none. (R24)
- Spotify has no special workspace any more (user request): it is a normal window that opens on the current workspace and does not start at login. It has no bind any more and opens from the launcher (R28). Discord stays hidden and autostarted as before. The widget, Media tab and media keys are unchanged. Overrides the Spotify parts of Startup, Desktop widgets and the Spotify / Discord toggles. (R26)
- Audio visualiser moved off the side wallpaper (user request): the `cava` side widget is gone and the bars now live in `spotify_player`'s playback window, in the theme's `visualization` colours. They listen only to Soloist, through its private PipeWire output `soloist_sink`, so other audio never moves them. This relies on a local patched `spotify_player` (`~/source/repos/spotify-player`, branch `soloist-cava-visualization`) and the user services `soloist-sink` and `soloist`, kept in `systemd/` and linked through `links.txt` with `spotify-player/app.toml` and `bin/soloist-update` (R30). The API key stays out of the repo in `~/.config/soloist/env`. `CavaWidget.qml` stays available in `widgets.side` if it's wanted back. Overrides "clock and cava" in the side monitor bullet above. (R29)
- spotify_player colours pushed further towards Blackwall (user request): red-tinted text, `red_dim` borders matching the cards, a thin red progress line, and no solid backgrounds. Magenta is only used for the playing row, as a small accent. (R30)
- The media card's volume knob now shows `spotify_player`'s real volume (user request): the local patched `spotify_player` publishes it over MPRIS, 0 while muted. The fix lives in `~/source/repos/spotify-player` (`media_control.rs`), not the rice. (R31)
- Side bar look is back to the original docked strip (user request, R-navbar): the floating pill, vertical window title and clock were tried and dropped. Only additions kept: mouse wheel over the bar steps through workspaces 6-10, and side workspaces are `Super+Alt+1…5` (move a window: `Super+Alt+Shift+1…5`).
- Pickers taken from glyph-rice (user request, R-pickers), in the current style (surface card, red border, glitch pop-in, JetBrainsMono): Charms (`Super+.`, emoji/kaomoji/symbols, data in `quickshell/pickers/charms.js`), Clip (`Super+Ctrl+V`, replaces the rofi picker, same cliphist history, still auto-pastes via `hypr/scripts/clippaste.sh`), Cal (click the side bar clock: month grid + the shared `Timers` timer, on the side monitor). All in `quickshell/pickers/` on `PickerPanel.qml`, opened via `qs ipc call picker charms|clip|prefs|cal` (`services/PickerState.qml`). The side bar's vertical window title and hour/minute clock are back.
- Settings panel (Prefs, `Super+I`, user request): a small version of glyph-rice's, not a port of its demonshot rules. It edits `settings.json` only (look, bar, clock, lock sections) through `tools/set.py`, which runs `generate.py` and `hyprctl reload`. Not in it: wallpaper, monitors, widget layout, palette (edit those in the files).
- Panel style (user request, R-polish; the glyph-rice look without its colours/fonts): `look.style` in `settings.json` picks `classic` (the original: translucent 0.65 cards, radius 12, red_dim borders, red ticks, scanlines) or `polished` (current: near-solid 0.92 cards, radius 28 / small 16, padding 24, quiet `overlay` borders, muted card titles, no ticks, no scanlines, bigger key figures in the system card). Values live in `look.styles`; `services/Settings.qml` exposes them (`Settings.radius`, `pad`, `borderColor`, `popBorder`, `tick`, `scanlines`, `titleColor`) and all panels use those. Red is kept for live/active things. Glitch pop-ins and workspace tears stay. Overrides "plain translucent … thin red_dim border" in Current look while `polished` is on. Revert: `Super+I` -> look -> panel style -> classic, or `python3 tools/set.py look.style='"classic"'`.
- Two more glyph-rice ideas (user request, R-popups), in the current style: (1) Wi-Fi / Bluetooth popup (`menus/NetMenu.qml`) next to the side bar, opened by the bar's network button and a new Bluetooth button above it: radio toggle pills, unfoldable lists (connect/disconnect, password row for new secured networks, pair, right-click forgets), scanning only while a list is open; uses Quickshell's Networking/Bluetooth modules. The network button's icon still comes from `nmcli`. (2) Bottom deck (`widgets/BottomDeck.qml`) on the side monitor: hover the bottom-centre strip (or `Super+Shift+W`) to slide up one row of clock, weather, CPU/GPU/RAM, network and now playing. Both follow the panel style setting.
- Main monitor has no bar any more (user request, R-quick): `bar.main_enabled` is false in `settings.json` (set it true, or Super+I -> bar -> main monitor bar, to bring the old bottom bar back; its other settings are kept). The volume OSD then sits 16px above the bottom edge. Overrides the main-monitor bar in the Bars section. Replaced by the Quick panel (`menus/QuickPanel.qml`, `Super+A`, bottom-right of the main monitor, taken from glyph-rice's Quick panel: clock, Wi-Fi/Bluetooth, volume + mic sliders, mini player; no hover-to-open, since the right edge is where the mouse lands while gaming). The Wi-Fi/Bluetooth part is shared with the side bar popup (`menus/NetPanel.qml`).
- Side bar shows all ten workspaces (user request, R-ws10): 1-5 (main monitor), a divider, 6-10 (side monitor), as numbered squares. Solid red = active on the monitor with focus, red outline = active on the other monitor, `red_dim` outline = has windows. The wheel steps through the group under the pointer; elsewhere on the bar it still steps 6-10. Needed because the main monitor has no bar any more.
- Calendar (user request, R-calendar, local only): the Cal panel (click the side bar clock, `qs ipc call picker cal`) is now a full calendar like Google Calendar's. Left: month overview with event dots, the shared timer, a "coming up" list. Right: Day / Week / Month views with an hour timeline (drag on empty space or press N to add, click an event to edit; overlapping events sit side by side; red now-line). Events: title, date, start/end or all day, colour, notes, alert (none, at start, 5/10/30 min, 1 h, 1 day) and repeat (daily / weekly on chosen days / monthly / yearly, every N, optional end date). Editing or deleting a repeating event asks "this event / all events". Saved to `~/.local/state/rice/calendar.json` (not in the repo, no sync); alerts are notifications + sound (a missed one within 6 h fires when the shell starts). Logic (recurrence, layout, alerts) is in `quickshell/services/calendar-logic.js` and tested by `node tools/test-calendar.js`; state in `services/Calendar.qml`. Not included: Google sync, task checkboxes, "the second Tuesday of every month"-style rules, moving events by dragging.
- Public holidays + work days (user request, R-holidays): UK bank holidays (settings.json `calendar.holidays`: england-and-wales (default) / scotland / northern-ireland / none) show as green all-day items that can't be edited. Dates come from rules in calendar-logic.js (Easter, first/last Mondays, weekend substitutes), replaced by the gov.uk list (https://www.gov.uk/bank-holidays.json, fetched weekly, cached in ~/.local/state/rice/bank-holidays.json) for the years it covers, so one-off days (coronation, jubilee) are right. Every day has a status shown as a dot + word in the week/day header and month grid, and a tint in the mini month: office (red) / home (cyan) / off (green). Default: `calendar.work_days` (Mon–Fri) are office unless a public holiday. Events have "my day" (no change / off / office / home), and all-day events a "to" date (stored as `span`). Order: off from your events (PTO) > home > office from your events > public holiday > work week. A birthday is "no change", so it never changes a work day. Editor shortcuts: birthday (yearly, all day, no change) and time off (all day, off).
- Snipping tool (user request, R-snip): replaces slurp + swappy. `quickshell/snip/Snip.qml`, adapted from glyph-rice's Shot and restyled to blackwall (red frame with corner brackets, translucent `surface` toolbars with the `red_dim` border and red tick, red selected chip). `Print` and `Super+Shift+S` -> `qs ipc call snip open`, on the focused monitor. The screen freezes (grim ppm under the overlay), modes region / window / screen / record, timer 0/3/10s, loupe with pixel colour. Region captures on mouse release; window/screen on click; Enter captures (the whole screen if nothing is selected). Shots: `~/Pictures/Screenshots/shot-<date>.png` + clipboard (cropped from the frozen frame with `magick`; with a timer, grim grabs the live screen). The corner card opens `snip/SnipEditor.qml` (pen, arrow, rect, blur, text; saves over the shot and copies it). Recording uses `wf-recorder` with desktop audio (monitor of the default output when recording starts; toolbar chip / `A` turns it off, no mic) to `~/Videos/rec-<date>.mp4`; `services/SnipState.qml` owns the recorder, the snip key or the side bar REC button stops it. Layer rule `rice-snip.*` has no animation so the frozen frame appears and goes instantly.
- Side workspaces via Caps Lock (user request, R-capslock): Caps Lock is a normal toggle; while it is on, `Super+1…5` go to 6-10 and `Super+Shift+1…5` move a window there, so one hand does both monitors. `hypr/modules/binds.lua` reads `caps_lock` from `hl.get_devices()` on each press (also bound as `SUPER+CAPS+N` in case the lock counts as a modifier). A held-Caps xkb Mod3 modifier was tried first and dropped. Overrides the Super+Alt / Ctrl+Alt side-workspace binds above. Side effect: Caps Lock on also types capitals.
- Keyboard is US (`us`, user change), overriding "UK layout only" above. Discord (Vesktop) runs from `~/Applications/Vesktop.AppImage` instead of the Flatpak (`rice.apps.discord.cmd` in `hypr/modules/special.lua`); `tools/install-vesktop-theme.sh` still copies into the Flatpak's folder.
- Planify + quick notes (user request, R-notes): Planify (flatpak `io.github.alainm23.planify`) is a hidden special-workspace app like Discord (`rice.apps.planify` in `hypr/modules/special.lua`): autostarted at login so its reminders fire, `Super + R` shows/hides it on the side monitor. This is glyph-rice's "todo" workspace on the same key. Fix in the shared toggle: an app that isn't running yet is now shown once its window opens (before, the first press launched it hidden). Quick notes (`Super + N`, `quickshell/pickers/Notes.qml` on `PickerPanel`, `qs ipc call picker notes`) is a popup for scratch notes, not a sticky window: plain text, no colours or formatting, grid of cards newest edit first, saved as you type to `~/.local/state/rice/notes.json` by `services/QuickNotes.qml` (`qs ipc call notes add|list|clear`). Not included: pinning notes on screen, search, sync with Planify.
- **Steam is a hidden side-monitor app** like Discord/Planify (2026-12-06): autostarted hidden, `Super + S` toggles it on the **main** monitor (`screen = "main"` in `rice.apps`; other apps default to side), `Super + Q` fully quits it. Only the client's `steam` windows are hidden; game windows are not.
- **Notes = Iotas** (2026-12-06, user request), replacing the Quickshell quick notes popup from R-notes: Flatpak `org.gnome.World.Iotas` as `rice.apps.notes` (`screen = "main"`, `Super + N`). Colours come from the generated `gtk.css`; Flatpak apps need read access to it, set outside the repo with `flatpak override --user --filesystem=xdg-config/gtk-4.0:ro --filesystem=~/source/rices/blackwall-rice/generated/gtk:ro <app>` (done for Iotas and Planify).
- **Games and hidden apps** (2026-12-06): every Steam game (`steam_app_*`) opens on workspace 1 of the main monitor (`games-on-main` in `rules.lua`). `Super + Tab` ignores the hidden apps in `rice.apps`; they only move with their own toggle.
- **Swap halves** (2026-12-11, user request, R-flip): `Super + Ctrl + arrows` swaps the workspace's two halves whole (`rice.flip` in `binds.lua`). Dwindle can only swap a branch with `swapsplit` from a window that is that branch alone, so it uses the biggest window that spans the full height (width) and touches an edge, then moves the split ratio by the mirror amount (split box = both halves + the gap + 2 × border) so each half keeps its width (no drift over repeated swaps). With no such window (two stacks side by side) it swaps mirrored window pairs; if the halves don't match it does nothing. Limit: with three or more windows in one row the tree can't be read from positions, so it may swap only an end pair. Layout stays dwindle; master / scrolling / monocle were shown to the user but not chosen yet.
- **Updates widget greys out when up to date** (2026-12-16, user request, R-updated): the side bar's updates button checks again whenever the rpm database (`/usr/lib/sysimage/rpm`) changes, watched with `inotifywait` and run 5 s after the last write. This covers both a click on the button and `sudo dnf upgrade` typed in any terminal. Closing the kitty update window also starts a check. With nothing pending, the button keeps its icon and turns grey (`Theme.muted`); if the last check failed (e.g. no network), it stays the normal text colour. Overrides the "every 30 min" line in the Phase 3 decisions, which stays as the fallback timer.
- **Native CS2 counts as a game** (2026-12-20, user request, R-cs2): CS2 runs as a Linux app with window class `cs2` (not `steam_app_730`), so `games-on-main` matches `^(steam_app_.*|cs2)$`. It then opens on main workspace 1, game mode fires when it is fullscreen, and the side monitor is parked so the cursor can't fly onto it. CS2's display mode must be Fullscreen (game mode ignores windowed). Fallback if the cursor still escapes: Steam launch option `SDL_VIDEO_DRIVER=wayland %command%` (not set; Valve turned Wayland off by default after issues).
- **Main monitor is now an OLED** (2026-12-23, user request, R-oled): AOC Q27G4ZDR replaces the MSI G241 (2560x1440@240 at 2560x50; the user sees it sitting ~50px lower than the iiyama). Burn-in care: both screens turn off after `lock.screen_off_minutes` (5) idle minutes, separate from the 60-minute lock; fullscreen windows still inhibit it. `hyprctl dispatch` takes Lua here, so hypridle uses `hl.dsp.dpms({ action = "on" })`. The kimono wallpaper was still 1920x1080 here; replaced by R-trueblack.
- **True-black kimono wallpaper** (2026-12-23, user request, R-trueblack): `kimono-2560x1440.png` is made from the untouched `kimono-1920x1080.png` with ImageMagick: levels shifted so its flat `#101012` background is `#000000`, then a Lanczos resize and light sharpening. Reason: the terminal (`base` at 0.82) darkened the old grey background; over true black it is about `#060608`, very slightly lighter than the wallpaper. `base` and `terminal_opacity` are unchanged.
- **Side monitor off switch** (2026-12-24, user request, R-sideoff): `Super + O` toggles DPMS on the side monitor only (`rice.toggle_side` in `binds.lua`). DPMS rather than disabling the output, so windows, workspaces 6-10 and the Quickshell windows stay where they are; the pointer can still reach the dark screen outside game mode. It won't turn the side monitor off if main is missing (KVM). hypridle's resume turns both screens on.
- **More OLED care** (2026-12-24, user request, R-oledcare): (1) `lock.screen_off_max_minutes` (60) turns the screens off even when a fullscreen window blocks the 5-minute one; 60 rather than 20 so films aren't cut off early, and controller input may not count as activity. (2) `lock.screen_off_locked_seconds` (30) turns them off quickly while hyprlock runs; both its commands do nothing while unlocked. (3) Main-monitor widgets step together every 3 minutes within about 24px and are at 70% opacity (`WidgetHost.qml`). (4) `Super + Shift + O` toggles the main monitor (`rice.toggle_main`); neither monitor key turns a screen off if the other is off or missing.
- **Keyboard and mouse lighting** (2026-12-24, user request, R-rgb): two sections in the `Super + I` panel instead of VIA / Piper / OpenRGB. `tools/rgb.py` talks to the Rainy 75 with VIA protocol commands over hidraw (ranges from Wobkey's RGB USB JSON: 18 effects, brightness 0-9, speed 0-4; `Fn + Enter` only moves the hue by 1/255, so it hardly shows) and to the G203 through `ratbagctl`; `services/Rgb.qml` sits between it and the panel. The devices hold the state, not `settings.json`. "Rice red" sends pure red, because `#FF0033` looks pink on the keyboard's LEDs. The keyboard's memory is written only 1.5 s after the last change. Needs `udev/60-rainy75.rules` in `/etc/udev/rules.d/` (installed by hand with root, not by `install.sh`). Wired keyboard only; the mouse counts as one light; the Fifine mic has no known software control.
- **OLED brightness slider** (2026-12-24, user request, R-bright): in the `screen + lock` section of the `Super + I` panel, sets the main monitor's own brightness over DDC/CI (`services/Display.qml`, `ddcutil` from Fedora, whose package also gives the user access to the i2c devices). The monitor holds the value. Found by the model at the end of `monitors.main.desc`. The iiyama doesn't answer DDC/CI, so there is no side slider.
