-- Status bar (Quickshell) -- config at ~/.config/quickshell/shell.qml
hl.on("hyprland.start", function()
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("qs")
	-- Warm ghostty daemon (no window). Makes the first terminal open in
	-- ~0.10s instead of ~0.55s; `ghostty +new-window` still works if this
	-- is not running, it just pays the cold start.
	hl.exec_cmd("ghostty --initial-window=false")
	-- Bluetooth tray applet. Quickshell hosts the StatusNotifier tray;
	-- the bar supplies its own indicator.
	hl.exec_cmd("blueman-applet")
end)
