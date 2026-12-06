-- Window rules.
return function(rice)
    -- Snip overlay shows a frozen frame: it must appear and vanish instantly (no fade into a recording).
    hl.layer_rule({ name = "snip-no-anim", match = { namespace = "rice-snip.*" }, no_anim = true })

    hl.window_rule({
        name  = "suppress-maximize",
        match = { class = ".*" },
        suppress_event = "maximize",
    })

    hl.window_rule({
        name  = "fix-xwayland-drags",
        match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
        no_focus = true,
    })

    -- Games and fullscreen video block the idle auto-lock (hypridle honours this).
    hl.window_rule({
        name  = "idle-inhibit-fullscreen",
        match = { class = ".*" },
        idle_inhibit = "fullscreen",
    })

    -- THE FINALS (Steam app 2073850) always opens on the main monitor (1080p 144 Hz), whichever
    -- monitor has focus when it launches. Otherwise it lands on the side monitor, where game mode
    -- doesn't apply and the cursor slips off the game window.
    hl.window_rule({
        name  = "finals-on-main",
        match = { class = "^steam_app_2073850$" },
        workspace = tostring(rice.settings.monitors.main.workspaces[1]),
    })

    -- Overwatch (Steam app 2357570): always open on the main monitor. It runs in gamescope (Steam
    -- launch option, 1920x1080@144) and the window keeps the steam_app class. `monitor` makes it open
    -- there directly; the workspace rule alone left it fullscreen at the side monitor's 1440p size.
    hl.window_rule({
        name  = "overwatch-on-main",
        match = { class = "^steam_app_2357570$" },
        monitor = "desc:" .. rice.settings.monitors.main.desc,
        workspace = tostring(rice.settings.monitors.main.workspaces[1]),
    })

    -- Terminals are plain translucent: kitty's background_opacity (look.glass.terminal_opacity),
    -- no blur behind them, normal borders.
    hl.window_rule({
        name  = "translucent-kitty",
        match = { class = "^kitty$" },
        no_blur = true,
        no_shadow = true,
    })

    -- Discord, Planify, Steam and Iotas always open hidden in their special workspaces.
    for name, app in pairs(rice.apps) do
        hl.window_rule({
            name  = "hide-" .. name,
            match = { class = "(?i)^(" .. table.concat(app.classes, "|"):gsub("%.", "\\.") .. ")$" },
            workspace = "special:" .. name .. " silent",
        })
    end
end
