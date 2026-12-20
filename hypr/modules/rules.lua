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

    -- Every Steam game (class steam_app_<id>, plus native Linux CS2 whose class is just `cs2`) opens on
    -- workspace 1 of the main monitor (1080p 144 Hz),
    -- whichever monitor has focus when it launches. Elsewhere game mode doesn't apply and the cursor
    -- slips off the game. `monitor` makes it open there directly; the workspace alone once left a
    -- fullscreen game at the side monitor's 1440p size.
    hl.window_rule({
        name  = "games-on-main",
        match = { class = "^(steam_app_.*|cs2)$" },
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
