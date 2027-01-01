--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
	-- Ignore maximize requests from all apps. You'll probably like this.
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
	-- Fix some dragging issues with XWayland
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- The bar floats off the screen edge with a translucent background, so it
-- needs the same frosted treatment the panels get -- otherwise it is the one
-- surface showing the raw wallpaper through it.
hl.layer_rule({
	name = "blur-bar",
	match = { namespace = "^quickshell:bar$" },

	blur = true,
	ignore_alpha = 0.1,
})

-- Blur the Quickshell launcher's backdrop, and the quick panels' (Wi-Fi,
-- Bluetooth, audio).
hl.layer_rule({
	name = "blur-launcher",
	match = { namespace = "^quickshell:launcher$" },

	blur = true,
	ignore_alpha = 0.1,
})
hl.layer_rule({
	name = "blur-quick-panels",
	match = { namespace = "^quickshell:(wifi|bluetooth|audio|battery)-panel$" },

	blur = true,
	ignore_alpha = 0.1,
})

-- Hyprland-run windowrule
hl.window_rule({
	name = "move-hyprland-run",
	match = { class = "hyprland-run" },

	move = "20 monitor_h-120",
	float = true,
})
