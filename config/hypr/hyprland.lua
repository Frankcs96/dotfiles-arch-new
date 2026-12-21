-- Explicit --config paths can resolve through the repository symlink.
package.path = os.getenv("HOME") .. "/.config/hypr/?.lua;" .. package.path

-- Colours come from ~/.config/theme/phosphor.conf via apply.sh
local colors = require("colors")

------------------
---- MONITORS ----
------------------

-- Displays and workspace pinning live in monitors.lua, which is
-- machine-specific and not tracked in git. Falls back to auto-detect.
local ok = pcall(require, "monitors")
if not ok then
	hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
end

require("autostart")

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_THEME", colors.cursor_theme)
hl.env("XCURSOR_SIZE", colors.cursor_size)
hl.env("HYPRCURSOR_THEME", colors.cursor_theme)
hl.env("HYPRCURSOR_SIZE", colors.cursor_size)

-- Route Qt apps through the GTK platform theme (libqgtk3.so, already
-- installed) so they follow the Phosphor GTK palette. Without this Qt
-- falls back to its built-in light Fusion palette and ignores kdeglobals.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")

-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")

-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
--
hl.config({
	general = {
		-- one gap everywhere: gaps_in is per side, so two neighbours sit
		-- `gap` apart, the same distance as from the screen edge
		gaps_in = math.floor(colors.gap / 2),
		gaps_out = colors.gap,

		border_size = 2,

		col = {
			active_border = {
				colors = {
					"rgba(" .. colors.accent .. "ff)",
					"rgba(" .. colors.accent_dim .. "ff)",
				},
				angle = 45,
			},
			inactive_border = "rgba(" .. colors.overlay .. "80)",
		},

		-- Set to true to enable resizing windows by clicking and dragging on borders and gaps
		resize_on_border = false,

		-- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
		allow_tearing = false,

		layout = "dwindle",
	},

	decoration = {
		rounding = colors.radius, -- shared with the bar, notifications and lock screen
		rounding_power = 2,

		-- Change transparency of focused and unfocused windows
		active_opacity = 1.0,
		inactive_opacity = 1.0,

		-- Phosphor glow: the focused window gives off a faint green haze,
		-- the rest keep a plain dark shadow.
		shadow = {
			enabled = true,
			range = 18,
			render_power = 3,
			color = "rgba(" .. colors.accent .. "40)",
			color_inactive = "rgba(00000088)",
		},

		-- Heavy enough that the wallpaper reads as frosted glass behind
		-- translucent windows, and a little darker so text on top keeps its
		-- contrast.
		blur = {
			enabled = true,
			size = 8,
			passes = 3,
			noise = 0.02,
			brightness = 0.8,
			vibrancy = 0.1696,
		},
	},

	animations = {
		enabled = true,
	},
	render = {
		cm_auto_hdr = 0,
	},
})

require("animations")

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
	dwindle = {
		preserve_split = true, -- You probably want this
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
	master = {
		new_status = "master",
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
	scrolling = {
		fullscreen_on_one_column = true,
	},
})

----------------
----  MISC  ----
----------------

hl.config({
	misc = {
		force_default_wallpaper = 0, -- we set our own via hyprpaper
		disable_hyprland_logo = true,
		-- If hyprlock ever crashes, a fresh one can take the lock back over
		-- instead of leaving the session stuck (relaunch it from a TTY).
		allow_session_lock_restore = true,
	},
})

---------------
---- INPUT ----
---------------

hl.config({
	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",

		follow_mouse = 1,

		sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

		touchpad = {
			natural_scroll = false,
		},
	},
})

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

hl.config({
	cursor = {
		no_warps = true, -- don't move the cursor to the newly focused window
	},
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
	name = "epic-mouse-v1",
	sensitivity = -0.5,
})

require("bindings")
require("rules")
