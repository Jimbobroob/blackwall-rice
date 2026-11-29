pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../theme"

// Live view of ~/source/rices/blackwall-rice/settings.json (via theme/settings.json). Edits apply without a restart.
Singleton {
    id: root

    property var data: ({
        glitch_level: "medium",
        glitch_levels: { medium: { pop_ms: 260, strength: 0.045, scan_alpha: 0.10, scan_pitch: 3, ws_ms: 200, ws_intensity: 0.8 } },
        clock: { format: "24h", main_style: "digital", side_style: "analog" },
        weather: { latitude: 51.5, longitude: -0.13, temperature_unit: "C", wind_unit: "mph", refresh_minutes: 15 },
        calendar: { holidays: "england-and-wales", work_days: [0, 1, 2, 3, 4] },
        monitors: { main: { desc: "", output: "HDMI-A-1", workspaces: [1, 2, 3, 4, 5] },
                    side: { desc: "", output: "DP-2", workspaces: [6, 7, 8, 9, 10] } },
        bar: { main_height: 28, font_size: 12 },
        launcher: { width: 640, max_results: 8 },
        notifications: { timeout_ms: 6000, width: 380 },
        osd: { timeout_ms: 1100 },
        look: { radius: 12 },
        widgets: { main: [], side: [] }
    })

    readonly property var clock: data.clock
    readonly property var monitors: data.monitors
    readonly property var bar: data.bar
    // active glitch profile (settings.json -> glitch_level picks one of glitch_levels)
    readonly property var glitch: (data.glitch_levels && data.glitch_levels[data.glitch_level]) || ({ pop_ms: 0, strength: 0, scan_alpha: 0, scan_pitch: 3, ws_ms: 0, ws_intensity: 0 })
    // Panel style (settings.json -> look.style picks one of look.styles: "classic" = the original look, "polished" =
    // near-solid cards, big radius, quiet borders, no scanlines). Anything a style leaves out falls back to the
    // plain look.* values, so "classic" is also what you get with no styles at all.
    readonly property string styleName: data.look && data.look.style ? data.look.style : "classic"
    readonly property var st: (data.look && data.look.styles && data.look.styles[styleName]) || ({})
    readonly property bool polished: styleName === "polished"
    // fill opacity shared by widget cards and both bars (style card_opacity, else look.glass.card_opacity)
    readonly property real panelAlpha: st.card_opacity !== undefined ? st.card_opacity : (data.look && data.look.glass && data.look.glass.card_opacity !== undefined ? data.look.glass.card_opacity : 0.65)
    // panel corner radius (style radius, else look.radius; Hyprland window rounding always uses look.radius); small = chips, buttons, bars
    readonly property int radius: st.radius !== undefined ? st.radius : (data.look ? data.look.radius : 12)
    readonly property int radiusSmall: st.radius_small !== undefined ? st.radius_small : Math.round(radius / 2)
    readonly property int pad: st.pad !== undefined ? st.pad : 18          // inner padding of cards
    readonly property bool tick: st.tick !== undefined ? st.tick : true     // small red tick on panel edges
    readonly property bool scanlines: st.scanlines !== undefined ? st.scanlines : true
    readonly property color borderColor: st.border === "overlay" ? Theme.overlay : Theme.red_dim   // resting panel border
    readonly property color popBorder: st.border === "overlay" ? Theme.overlay : Theme.red         // border of popups (launcher, pickers)
    readonly property color titleColor: st.title === "muted" ? Theme.muted : Theme.red             // small card titles
    // side widgets that exist so far
    readonly property var sideWidgetIds: ["clock", "calendar", "weather", "spotify", "discord", "sysstats", "network", "cava"]

    FileView {
        path: Quickshell.shellPath("theme/settings.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.data = JSON.parse(text()) } catch (e) { console.warn("settings.json:", e) }
        }
    }

    // Monitors are matched by description (survives the KVM renaming ports), output name as fallback.
    function roleOf(screen) {
        const mon = Hyprland.monitorFor(screen)
        const desc = mon && mon.lastIpcObject ? (mon.lastIpcObject.description || "") : ""
        for (const role of ["main", "side"]) {
            const m = data.monitors[role]
            if (desc && m.desc && desc.startsWith(m.desc)) return role
        }
        for (const role of ["main", "side"])
            if (screen.name === data.monitors[role].output) return role
        return ""
    }

    function hasRole(role) {
        for (const s of Quickshell.screens)
            if (roleOf(s) === role) return true
        return false
    }
}
