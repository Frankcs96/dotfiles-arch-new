#!/usr/bin/env bash
# Start hyprpaper and apply the generated wallpapers.
#
# hyprpaper 0.8.4 does not read ~/.config/hypr/hyprpaper.conf on this system
# (verbose logging never mentions the file, and every monitor reports
# "has no target"), so each output is set over IPC instead, which works.
# The conf is still generated for forward compatibility.
set -uo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

pgrep -x hyprpaper >/dev/null 2>&1 || { setsid hyprpaper >/dev/null 2>&1 < /dev/null & }

# Wait for hyprpaper's IPC to answer (up to ~5s).
for _ in $(seq 50); do
    hyprctl hyprpaper wallpaper "" >/dev/null 2>&1 && break
    sleep 0.1
done

python3 "$DIR/wallpaper.py" --set
