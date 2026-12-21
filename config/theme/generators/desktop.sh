if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme "$icon_theme" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-theme "$cursor_theme" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-size "$cursor_size" 2>/dev/null || true
  say "gsettings color-scheme/icon/cursor" "ok"
fi

# ── cursor ────────────────────────────────────────────────────
# XWayland and anything that ignores XCURSOR_THEME fall back to the "default"
# icon theme, so point that at ours too. Applied live when Hyprland runs.
cursor_found=""
for d in ~/.local/share/icons ~/.icons /usr/share/icons; do
  [ -d "$d/$cursor_theme/cursors" ] && { cursor_found=1; break; }
done
if [ -n "$cursor_found" ]; then
  mkdir -p ~/.local/share/icons/default
  printf '[Icon Theme]\nInherits=%s\n' "$cursor_theme" | merge ~/.local/share/icons/default/index.theme
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl setcursor "$cursor_theme" "$cursor_size" >/dev/null 2>&1 || true
  fi
  say "cursor $cursor_theme" "ok"
else
  say "cursor $cursor_theme" "not installed (yay -S bibata-cursor-theme-bin)"
fi
