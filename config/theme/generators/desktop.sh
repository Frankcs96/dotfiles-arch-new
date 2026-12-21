apply_interface_setting() {
  local schema=org.gnome.desktop.interface key=$1 expected=$2 current status=failed
  if current=$(gsettings get "$schema" "$key"); then
    if [[ $current == "$expected" ]]; then
      status=unchanged
    elif gsettings set "$schema" "$key" "$expected" &&
         current=$(gsettings get "$schema" "$key") && [[ $current == "$expected" ]]; then
      status=updated
    fi
  fi
  say "gsettings $key" "$status"
}

if command -v gsettings >/dev/null 2>&1; then
  # GSettings prints strings as quoted GVariants and integers as bare numbers.
  apply_interface_setting color-scheme "'prefer-dark'"
  apply_interface_setting icon-theme "'$icon_theme'"
  apply_interface_setting cursor-theme "'$cursor_theme'"
  apply_interface_setting cursor-size "$cursor_size"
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
  printf '[Icon Theme]\nInherits=%s\n' "$cursor_theme" | write ~/.local/share/icons/default/index.theme
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl setcursor "$cursor_theme" "$cursor_size" >/dev/null 2>&1 || true
  fi
else
  say "cursor $cursor_theme" "not installed (yay -S bibata-cursor-theme-bin)"
fi
