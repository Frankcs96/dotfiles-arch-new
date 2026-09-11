-- Compositor for the Phosphor greeter. greetd runs start.sh, which starts
-- Hyprland with this file as the `greeter` user. Its only client is the
-- Quickshell login screen; once that has handed greetd your session and
-- exited, Hyprland exits too and your own Hyprland takes the seat.
--
-- Installed to /etc/greetd/phosphor by setup-greeter.sh, next to copies of
-- colors.lua and monitors.lua from ~/.config/hypr.

local colors = require("colors")

-- Same displays as the desktop. Falls back to auto-detect.
local ok = pcall(require, "monitors")
if not ok then
	hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
end

hl.on("hyprland.start", function()
	hl.exec_cmd("qs -p /etc/greetd/phosphor/quickshell >\"$HOME/quickshell.log\" 2>&1; hyprctl dispatch 'hl.dsp.exit()'")
end)

hl.config({
	misc = {
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		force_default_wallpaper = 0,
		-- shown for the moment before the login screen maps
		background_color = "rgb(" .. colors.bg_alt .. ")",
	},

	-- Keep in step with the input block in ~/.config/hypr/hyprland.lua, or the
	-- password typed here is not the one you think you typed.
	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
	},

	cursor = {
		hide_on_key_press = true, -- hyprlock's hide_cursor, until the mouse moves
	},

	ecosystem = {
		no_update_news = true,
		no_donation_nag = true,
	},

	-- The login screen fades itself in and out.
	animations = {
		enabled = false,
	},
})
