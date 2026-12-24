-- Keybinds. Every bind here is listed in ~/source/rices/blackwall-rice/docs/keybinds.md: keep them in sync.
return function(rice)
    local mod = "SUPER"
    local function key(k) return mod .. " + " .. k end

    -- Apps
    hl.bind(key("Space"), hl.dsp.exec_cmd("kitty"))
    hl.bind(key("B"), hl.dsp.exec_cmd("firefox"))
    hl.bind(key("Return"), hl.dsp.exec_cmd("qs ipc call launcher toggle"))
    hl.bind(key("W"), hl.dsp.exec_cmd("qs ipc call side widgets"))
    hl.bind(key("SHIFT + W"), hl.dsp.exec_cmd("qs ipc call side deck"))
    hl.bind(key("D"), function() rice.toggle_app("discord") end)
    hl.bind(key("R"), function() rice.toggle_app("planify") end)
    hl.bind(key("S"), function() rice.toggle_app("steam") end)
    hl.bind(key("N"), function() rice.toggle_app("notes") end)

    -- Windows
    -- Spotify and Vesktop keep running in the tray after their window closes: quit the app instead.
    -- Spotify is a flatpak (flatpak kill); Vesktop is the native AppImage (pkill).
    -- Steam is asked to shut down cleanly (it closes its own games and syncs saves).
    local quit_apps = { spotify = "flatpak kill com.spotify.Client", vesktop = "pkill -f vesktop.bin", discord = "pkill -f vesktop.bin",
        steam = "flatpak run com.valvesoftware.Steam -shutdown" }
    hl.bind(key("Q"), function()
        local win = hl.get_active_window()
        local app = win and quit_apps[(win.class or ""):lower()]
        if app then hl.dispatch(hl.dsp.exec_cmd(app))
        else hl.dispatch(hl.dsp.window.close()) end
    end)
    hl.bind(key("F"), hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }))
    hl.bind(key("V"), hl.dsp.window.float({ action = "toggle" }))
    -- Tiled window on this workspace lying in `dir` from `win` (overlapping it on the other axis).
    local function neighbour(win, dir)
        local ax, ay, aw, ah = win.at.x, win.at.y, win.size.x, win.size.y
        for _, o in ipairs(hl.get_workspace_windows(win.workspace.id)) do
            if o.address ~= win.address and not o.floating then
                local ox, oy, ow, oh = o.at.x, o.at.y, o.size.x, o.size.y
                local acrossY = oy < ay + ah and oy + oh > ay
                local acrossX = ox < ax + aw and ox + ow > ax
                if (dir == "right" and ox >= ax + aw and acrossY) or (dir == "left" and ox + ow <= ax and acrossY)
                    or (dir == "down" and oy >= ay + ah and acrossX) or (dir == "up" and oy + oh <= ay and acrossX) then
                    return o
                end
            end
        end
    end
    -- Super+Shift+arrow: swap with the window that way (they trade places and sizes). If there is none
    -- on this workspace but there are other tiles (e.g. two stacked, press right), flip the split so this
    -- window ends up on that side. Alone on the workspace: swap with the other monitor's window.
    local function shift(dir)
        local win = hl.get_active_window()
        if not win or win.floating or not win.workspace then return end
        local others = 0
        for _, o in ipairs(hl.get_workspace_windows(win.workspace.id)) do
            if o.address ~= win.address and not o.floating then others = others + 1 end
        end
        if neighbour(win, dir) or others == 0 then
            return hl.dispatch(hl.dsp.window.swap({ direction = dir }))
        end
        hl.dispatch(hl.dsp.layout("togglesplit"))
        -- the split flipped; if this window landed on the far side, swap it over
        win = hl.get_active_window()
        if win and neighbour(win, dir) then hl.dispatch(hl.dsp.window.swap({ direction = dir })) end
    end
    -- Super+Ctrl+arrow: the workspace's two halves trade places, whole (left/right for ←→, top/bottom
    -- for ↑↓), each keeping its windows and layout. Dwindle can only swap a whole branch with swapsplit,
    -- run from a window that is that branch on its own; so pick the biggest window spanning the full
    -- height (or width). With no such window (e.g. two stacks side by side) the halves are mirrored by
    -- swapping matching windows pairwise.
    local function flip(dir)
        local win = hl.get_active_window()
        if not win or win.floating or not win.workspace then return end
        local horiz = dir == "left" or dir == "right"
        -- p = position along the swap axis, s = size along it; q/t = the same across it
        local function box(w)
            if horiz then return w.at.x, w.size.x, w.at.y, w.size.y end
            return w.at.y, w.size.y, w.at.x, w.size.x
        end
        local tiles = {}
        for _, o in ipairs(hl.get_workspace_windows(win.workspace.id)) do
            if not o.floating then tiles[#tiles + 1] = o end
        end
        if #tiles < 2 then return end
        local tol, lo, hi = 8, math.huge, -math.huge
        for _, o in ipairs(tiles) do
            local _, _, q, t = box(o)
            lo, hi = math.min(lo, q), math.max(hi, q + t)
        end
        local function back() hl.dispatch(hl.dsp.focus({ window = "address:" .. win.address })) end

        local first, last = math.huge, -math.huge
        for _, o in ipairs(tiles) do
            local p, s = box(o)
            first, last = math.min(first, p), math.max(last, p + s)
        end
        local best -- spans the full height (width) and sits at the left/right (top/bottom) edge
        for _, o in ipairs(tiles) do
            local p, s, q, t = box(o)
            if q <= lo + tol and q + t >= hi - tol and (p <= first + tol or p + s >= last - tol)
                and (not best or s > select(2, box(best))) then best = o end
        end
        if best then
            -- swapsplit keeps the split line where it was, so move the ratio (first half's share x2)
            -- to the mirror of the old one: each half keeps its own size. Measured before the swap.
            local bp, was = box(best)
            local a, b = math.huge, -math.huge
            for _, o in ipairs(tiles) do
                if o.address ~= best.address then
                    local p, s = box(o)
                    a, b = math.min(a, p), math.max(b, p + s)
                end
            end
            local before = bp < a and was or (b - a) -- size of the half that comes first now
            local after = was + (b - a) - before   -- ...and of the one that will come first
            -- the split's box = both halves + the gap between them + the outer border on each side
            local g = math.max(a, bp) - math.min(b, bp + was)
            local border = tonumber(hl.get_config("general.border_size")) or 2
            local delta = 2 * (after - before) / (was + (b - a) + g + 2 * border)
            hl.dispatch(hl.dsp.focus({ window = "address:" .. best.address }))
            hl.dispatch(hl.dsp.layout("swapsplit"))
            if math.abs(delta) > 0.01 then hl.dispatch(hl.dsp.layout(string.format("splitratio %.5f", delta))) end
            return back()
        end

        -- No full-span window: find a line no window crosses, then swap mirrored pairs across it.
        local cut
        for _, o in ipairs(tiles) do
            local p = box(o)
            local a, b = 0, 0
            for _, w in ipairs(tiles) do
                local wp, ws = box(w)
                if wp + ws <= p + tol then a = a + 1 elseif wp >= p - tol then b = b + 1 end
            end
            if a > 0 and a + b == #tiles then cut = p break end
        end
        if not cut then return end
        local pairs_, used = {}, {}
        for _, o in ipairs(tiles) do
            local op, _, oq, ot = box(o)
            if op < cut - tol then
                local match
                for _, w in ipairs(tiles) do
                    local wp, _, wq, wt = box(w)
                    if not used[w.address] and wp >= cut - tol and math.abs(wq - oq) <= tol and math.abs(wt - ot) <= tol then
                        match = w break
                    end
                end
                if not match then return end -- halves differ inside: leave it alone
                used[match.address] = true
                pairs_[#pairs_ + 1] = { o, match }
            end
        end
        if #pairs_ * 2 ~= #tiles then return end
        for _, pr in ipairs(pairs_) do
            hl.dispatch(hl.dsp.focus({ window = "address:" .. pr[1].address }))
            hl.dispatch(hl.dsp.window.swap({ target = "address:" .. pr[2].address }))
        end
        back()
    end
    rice.flip = flip -- also reachable from `hyprctl eval 'rice.flip("left")'`
    for _, dir in ipairs({ "left", "right", "up", "down" }) do
        hl.bind(key(dir), hl.dsp.focus({ direction = dir }))
        hl.bind(key("SHIFT + " .. dir), function() shift(dir) end)
        hl.bind(key("CTRL + " .. dir), function() flip(dir) end)
    end
    hl.bind(key("mouse:272"), hl.dsp.window.drag(),   { mouse = true })
    hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })

    -- Throw the focused window to the other monitor's current workspace.
    -- Hidden apps (Discord, Planify, Steam, Iotas) stay put: moving them out of their special workspace breaks the toggle.
    hl.bind(key("Tab"), function()
        local win = hl.get_active_window()
        if not win or not win.monitor then return end
        local ws = win.workspace and win.workspace.name or ""
        if rice.apps[(ws:gsub("^special:", ""))] then return end
        for _, mon in ipairs(hl.get_monitors()) do
            if mon.name ~= win.monitor.name then
                hl.dispatch(hl.dsp.window.move({ monitor = mon.name, follow = true }))
                return
            end
        end
    end)

    -- Focus the other monitor (Super+`), even if it is empty. Also works in game mode.
    local function other_monitor()
        for _, mon in ipairs(hl.get_monitors()) do
            if not mon.focused then
                hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
                return
            end
        end
    end
    rice.other_monitor = other_monitor -- also reachable from `hyprctl eval 'rice.other_monitor()'`
    hl.bind(key("grave"), other_monitor)

    -- One monitor off/on: Super+O = side, Super+Shift+O = main (OLED). Only the signal is cut (DPMS):
    -- windows and workspaces stay put. Refuses to turn a screen off when the other one is missing
    -- (KVM) or already off, or no screen would be left.
    local function toggle_screen(role, other_role)
        local mon, other = rice.monitor(role), rice.monitor(other_role)
        if not mon then return end
        if mon.dpms_status then
            if not other or not other.dpms_status then return end
            if mon.focused then hl.dispatch(hl.dsp.focus({ monitor = other.name })) end
            hl.dispatch(hl.dsp.dpms({ action = "off", monitor = mon.name }))
        else
            hl.dispatch(hl.dsp.dpms({ action = "on", monitor = mon.name }))
        end
    end
    -- also reachable from `hyprctl eval 'rice.toggle_side()'` / `'rice.toggle_main()'`
    function rice.toggle_side() toggle_screen("side", "main") end
    function rice.toggle_main() toggle_screen("main", "side") end
    hl.bind(key("O"), rice.toggle_side)
    hl.bind(key("SHIFT + O"), rice.toggle_main)

    -- Alt+Tab window switcher (quickshell/switcher). Hold Alt, tap Tab (Shift+Tab goes back),
    -- let go of Alt to switch. The Alt release only pings Quickshell after an Alt+Tab, and
    -- never swallows the key, so Alt still works normally in games and apps.
    local switching = false
    local function switch(dir)
        switching = true
        hl.dispatch(hl.dsp.exec_cmd("qs ipc call switcher " .. dir))
    end
    hl.bind("ALT + Tab", function() switch("next") end, { repeating = true })
    hl.bind("ALT + SHIFT + Tab", function() switch("prev") end, { repeating = true })
    hl.bind("Alt_L", function()
        if not switching then return end
        switching = false
        hl.dispatch(hl.dsp.exec_cmd("qs ipc call switcher commit"))
    end, { release = true, ignore_mods = true, non_consuming = true, transparent = true })

    -- Workspaces: Super+1..5 = 1-5 (main). With Caps Lock on, the same keys = 6-10 (side).
    -- Shift moves the window instead. Monitor locking is in monitors.lua.
    local function caps_on()
        for _, d in ipairs(hl.get_devices()) do
            if d.type == "keyboard" and d.caps_lock then return true end
        end
        return false
    end
    for i = 1, 5 do
        local k = tostring(i)
        local function ws() return caps_on() and i + 5 or i end
        local function go()   hl.dispatch(hl.dsp.focus({ workspace = ws() })) end
        local function move() hl.dispatch(hl.dsp.window.move({ workspace = ws() })) end
        -- The CAPS versions catch the press in case the lock counts as a held modifier.
        hl.bind(key(k), go)
        hl.bind(key("CAPS + " .. k), go)
        hl.bind(key("SHIFT + " .. k), move)
        hl.bind(key("CAPS + SHIFT + " .. k), move)
    end

    -- Quick panel on the right of the main monitor (quickshell/menus/QuickPanel.qml)
    hl.bind(key("A"), hl.dsp.exec_cmd("qs ipc call picker quick"))

    -- Emoji / kaomoji / symbols picker (quickshell/pickers/Charms.qml)
    hl.bind(key("period"), hl.dsp.exec_cmd("qs ipc call picker charms"))

    -- Settings panel (quickshell/pickers/Prefs.qml)
    hl.bind(key("I"), hl.dsp.exec_cmd("qs ipc call picker prefs"))

    -- System
    hl.bind(key("L"), hl.dsp.exec_cmd("hyprlock"))
    -- Snip toolbar (quickshell/snip/Snip.qml); while recording, the same keys stop the recording.
    hl.bind("Print", hl.dsp.exec_cmd("qs ipc call snip open"))
    hl.bind(key("SHIFT + S"), hl.dsp.exec_cmd("qs ipc call snip open"))
    -- Clipboard history picker (quickshell/pickers/Clip.qml).
    hl.bind(key("CTRL + V"), hl.dsp.exec_cmd("qs ipc call picker clip"))

    -- Media keys
    local media = { locked = true, repeating = true }
    hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), media)
    hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), media)
    hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
    hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
    hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
    hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

    -- Same controls for keyboards without media keys.
    hl.bind(key("equal"), hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), media)
    hl.bind(key("minus"), hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), media)
    hl.bind(key("M"),         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
    hl.bind(key("SHIFT + M"), hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
    hl.bind(key("P"),            hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind(key("bracketright"), hl.dsp.exec_cmd("playerctl next"),       { locked = true })
    hl.bind(key("bracketleft"),  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
end
