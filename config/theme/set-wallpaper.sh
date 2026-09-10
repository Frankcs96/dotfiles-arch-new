#!/usr/bin/env bash
# Start hyprpaper and apply wallpapers.
#
# hyprpaper 0.8.4 does not read ~/.config/hypr/hyprpaper.conf on this system
# (verbose logging never mentions the file, and every monitor reports
# "has no target"), so each output is set over IPC instead, which works.
# The conf is still generated for forward compatibility.
#
# Custom wallpapers win over the generated Phosphor ones. Drop an image in
# ~/.local/share/wallpapers/custom/ named either after an output (DP-1.png)
# to set just that monitor, or default.png to set every monitor. Outputs with
# no custom image fall back to the generated wallpaper, so a half-filled
# directory still works.
set -uo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CUSTOM_DIR="${PHOSPHOR_WALLPAPER_DIR:-$HOME/.local/share/wallpapers/custom}"

pgrep -x hyprpaper >/dev/null 2>&1 || { setsid hyprpaper >/dev/null 2>&1 < /dev/null & }

# Wait for hyprpaper's IPC to answer (up to ~5s).
for _ in $(seq 50); do
    hyprctl hyprpaper wallpaper "" >/dev/null 2>&1 && break
    sleep 0.1
done

# First existing "$CUSTOM_DIR/$1.<ext>", if any.
custom_for() {
    local ext
    for ext in png jpg jpeg webp; do
        if [ -f "$CUSTOM_DIR/$1.$ext" ]; then
            printf '%s\n' "$CUSTOM_DIR/$1.$ext"
            return 0
        fi
    done
    return 1
}

mapfile -t outputs < <(hyprctl monitors -j 2>/dev/null |
    python3 -c 'import json,sys; [print(m["name"]) for m in json.load(sys.stdin)]' 2>/dev/null)

default_wp="$(custom_for default)" || default_wp=""

declare -A custom_wp=()
uncovered=0
for out in "${outputs[@]}"; do
    wp="$(custom_for "$out")" || wp="$default_wp"
    if [ -n "$wp" ]; then
        custom_wp["$out"]="$wp"
    else
        uncovered=1
    fi
done

# Generated wallpapers first, so any output without a custom image is covered.
if [ "${#outputs[@]}" -eq 0 ] || [ "$uncovered" -eq 1 ]; then
    python3 "$DIR/wallpaper.py" --set
fi

for out in "${!custom_wp[@]}"; do
    wp="${custom_wp[$out]}"
    hyprctl hyprpaper preload "$wp" >/dev/null 2>&1
    hyprctl hyprpaper wallpaper "$out,$wp" >/dev/null 2>&1
done
