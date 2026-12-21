#!/usr/bin/env bash
set -euo pipefail
# The bar draws its own Bluetooth indicator, so blueman-applet should keep
# running -- it owns the pairing agent, auto-connect and profile switching --
# without also publishing a tray icon that duplicates it. Appends to the plugin
# list rather than replacing it, so any other disabled plugin survives.
if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas 2>/dev/null | grep -qx org.blueman.general; then
  cur="$(gsettings get org.blueman.general plugin-list 2>/dev/null || echo '@as []')"
  case "$cur" in
    *"'!StatusNotifierItem'"*)
      echo "  = blueman tray icon already off" ;;
    "@as []"|"[]")
      gsettings set org.blueman.general plugin-list "['!StatusNotifierItem']"
      echo "  + blueman tray icon off (the bar has its own indicator)" ;;
    *)
      gsettings set org.blueman.general plugin-list "${cur%]}, '!StatusNotifierItem']"
      echo "  + blueman tray icon off (the bar has its own indicator)" ;;
  esac
fi
