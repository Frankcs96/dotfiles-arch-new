mkdir -p ~/.config/hypr
LOCK_BG="screenshot"
for ext in png jpg jpeg webp; do
  [ -f "$REPO/wallpapers/default.$ext" ] && { LOCK_BG="$REPO/wallpapers/default.$ext"; break; }
done

write ~/.config/hypr/hyprlock-theme.conf <<EOF
# Generated from config/theme/phosphor.conf
\$lock_wallpaper = ${LOCK_BG}
\$lock_mono = ${mono_font}
\$lock_font = ${font}
\$lock_radius = ${radius}
\$lock_text = rgb(${fg})
\$lock_muted = rgb(${fg_dim})
\$lock_user = rgb(${accent})
\$lock_inner = rgba(${surface}cc)
\$lock_outer = rgba(${accent_dim}ee)
\$lock_check = rgba(${accent}ee)
\$lock_fail = rgba(${red}ee)
\$lock_caps = rgba(${yellow}ee)
\$lock_hint = ${fg_dim}
EOF
