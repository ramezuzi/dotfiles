-- ╭──────────────────────────────────────────────────────────────────────────╮
-- │                                                                          │
-- │   A U T O S T A R T                                                      │
-- │   processes launched with the session                                    │
-- │                                                                          │
-- │   github.com/andreumassanet/impasto                                      │
-- │                                                                          │
-- ╰──────────────────────────────────────────────────────────────────────────╯

-- https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Quickshell owns org.freedesktop.Notifications, so no separate notification
-- daemon runs: only one process can hold that bus name. `qs -d` loads the
-- shell from ~/.config/quickshell, which install.sh points at the Impasto
-- clone under ~/.local/share/impasto-src.
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -d")        -- · bar, island and notifications (Impasto)
    hl.exec_cmd("awww-daemon")  -- · wallpaper
end)

-- · polkit agent
--
-- The shell is the session's agent and asks on the island; it starts the
-- KDE agent itself if it cannot register, so none is started here.

-- · Ukishima (the previous shell) is still installed at
--   ~/.local/share/quickshell/ukishima. To switch back, replace `qs -d`
--   above with `~/.local/share/quickshell/ukishima/launch.sh`.
