-- Machine-specific display layout.
-- Copy to monitors.lua and edit for each machine; monitors.lua is gitignored.
--
-- Find your outputs with:  hyprctl monitors

-- Sane fallback: let Hyprland auto-detect anything not listed below.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-- Example: a single 1080p display with workspaces 1-5 pinned to it.
-- hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
--
-- for i = 1, 5 do
--     hl.workspace_rule({
--         workspace  = tostring(i),
--         monitor    = "eDP-1",
--         default    = (i == 1),
--         persistent = true,
--     })
-- end
