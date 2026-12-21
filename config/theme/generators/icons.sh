# ── Icon theme without tray icons ─────────────────────────────
# Papirus redraws apps' tray icons as its own monochrome glyphs (its */panel
# dirs), which also flattens the state apps show there -- OBS's recording dot
# becomes a tiny "REC". Build a copy of the theme that lists every directory
# except those, so a tray icon lookup falls through to the app's own icon.
# The copy is symlinks, so it follows Papirus updates; only a Papirus release
# that adds directories needs a re-run.
if [ "${app_tray_icons:-no}" = "yes" ]; then
  base=""
  for d in ~/.local/share/icons /usr/local/share/icons /usr/share/icons; do
    [ -f "$d/$icon_theme/index.theme" ] && { base="$d/$icon_theme"; break; }
  done
  if [ -n "$base" ]; then
    derived="$icon_theme-AppTray"
    out=~/.local/share/icons/$derived
    mkdir -p "$out"
    # Drop */panel from the directory lists; name the copy so it is not
    # mistaken for the real theme in pickers.
    sed -E \
      -e '/^(Scaled)?Directories=/{s/[^,=]*\/panel//g; s/,,+/,/g; s/=,/=/; s/,$//}' \
      -e "s/^Name=.*/Name=$derived/" \
      "$base/index.theme" | write "$out/index.theme"
    grep -E '^(Scaled)?Directories=' "$out/index.theme" | cut -d= -f2 | tr ',' '\n' |
      while read -r sub; do
        [ -n "$sub" ] && [ -e "$base/$sub" ] || continue
        mkdir -p "$out/$(dirname "$sub")"
        ln -sfnT "$base/$sub" "$out/$sub"
      done
    # Without a cache GTK and Qt stat thousands of files on every lookup.
    gtk-update-icon-cache -q -f "$out" 2>/dev/null || true
    icon_theme="$derived"
    say "${out/#$HOME/\~}" "ok"
  else
    say "icon theme $icon_theme" "not found, tray icons unchanged"
  fi
fi
