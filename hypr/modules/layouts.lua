-- Window styles per workspace: each workspace can use its own layout (dwindle / master / scrolling / monocle).
-- Super+Ctrl+Space cycles the focused workspace's style (binds.lua); the choice is saved to
-- ~/.local/state/rice/layouts so it survives `hyprctl reload` and a new login.
return function(rice)
    rice.layouts = { "dwindle", "master", "scrolling", "monocle" }
    local state_dir  = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/rice"
    local state_file = state_dir .. "/layouts"
    local chosen = {} -- workspace name -> layout; missing = the default (general.layout, dwindle)

    local f = io.open(state_file, "r")
    if f then
        for line in f:lines() do
            local ws, name = line:match("^(%S+)%s+(%S+)$")
            if ws then chosen[ws] = name end
        end
        f:close()
    end
    for ws, name in pairs(chosen) do hl.workspace_rule({ workspace = ws, layout = name }) end

    local function save()
        os.execute("mkdir -p '" .. state_dir .. "'")
        local out = io.open(state_file, "w")
        if not out then return end
        for ws, name in pairs(chosen) do out:write(ws, " ", name, "\n") end
        out:close()
    end

    -- The workspace the keys act on: the focused window's, else the focused monitor's.
    function rice.current_ws()
        local win = hl.get_active_window()
        local ws = win and win.workspace or hl.get_active_workspace()
        return ws and ws.name
    end

    function rice.layout_of(ws) return chosen[ws or rice.current_ws()] or rice.layouts[1] end

    -- step = 1 next, -1 previous. Shows the new name on that workspace's monitor (quickshell/osd/LayoutOsd.qml).
    function rice.cycle_layout(step)
        local ws = rice.current_ws()
        if not ws or ws:match("^special:") then return end
        local i = 1
        for n, name in ipairs(rice.layouts) do if name == rice.layout_of(ws) then i = n end end
        local name = rice.layouts[(i - 1 + (step or 1)) % #rice.layouts + 1]
        chosen[ws] = name ~= rice.layouts[1] and name or nil
        hl.workspace_rule({ workspace = ws, layout = name })
        save()
        local mon = hl.get_workspace(ws)
        mon = mon and mon.monitor and mon.monitor.name or ""
        hl.dispatch(hl.dsp.exec_cmd("qs ipc call layout pop " .. name .. " '" .. mon .. "'"))
    end
end
