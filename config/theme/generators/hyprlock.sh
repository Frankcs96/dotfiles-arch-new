mkdir -p ~/.config/hypr
LOCK_BG="screenshot"
for ext in png jpg jpeg webp; do
  [ -f "$REPO/wallpapers/default.$ext" ] && { LOCK_BG="$REPO/wallpapers/default.$ext"; break; }
done
render hyprlock \
  LOCK_BG="$LOCK_BG" \
  accent="$accent" \
  accent_dim="$accent_dim" \
  fg="$fg" \
  fg_dim="$fg_dim" \
  font="$font" \
  mono_font="$mono_font" \
  radius="$radius" \
  red="$red" \
  surface="$surface" \
  yellow="$yellow" |
  write ~/.config/hypr/hyprlock.conf
