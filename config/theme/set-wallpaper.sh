#!/usr/bin/env bash
# Start hyprpaper and apply the wallpapers tracked in this repo.
#
# hyprpaper 0.8.4 ignores the `wallpaper =` lines in
# ~/.config/hypr/hyprpaper.conf on this system (every monitor reports "has no
# target"), so each output is set over IPC instead, which works. It does read
# that file for `splash` and `ipc` though, so do not delete it -- without
# `splash = false` a Hyprland splash quote is drawn over the wallpaper.
#
# Images live in <repo>/wallpapers/ so they travel with the dotfiles. Name one
# default.<ext> to cover every monitor, or after an output (DP-1.png) to give
# that display its own; a per-output image beats default. Outputs with no
# image are left alone. Set PHOSPHOR_WALLPAPER_DIR to look somewhere else.
set -uo pipefail

# Resolve through the ~/.config/theme symlink back to the repo.
SELF="$(readlink -f "${BASH_SOURCE[0]}")"
WALLPAPER_DIR="${PHOSPHOR_WALLPAPER_DIR:-$(cd "$(dirname "$SELF")/../.." && pwd)/wallpapers}"

pgrep -x hyprpaper >/dev/null 2>&1 || { setsid hyprpaper >/dev/null 2>&1 < /dev/null & }

# Wait for hyprpaper's IPC to answer (up to ~5s).
for _ in $(seq 50); do
    hyprctl hyprpaper wallpaper "" >/dev/null 2>&1 && break
    sleep 0.1
done

# First existing "$WALLPAPER_DIR/$1.<ext>", if any.
wallpaper_for() {
    local ext
    for ext in png jpg jpeg webp; do
        if [ -f "$WALLPAPER_DIR/$1.$ext" ]; then
            printf '%s\n' "$WALLPAPER_DIR/$1.$ext"
            return 0
        fi
    done
    return 1
}

mapfile -t outputs < <(hyprctl monitors -j 2>/dev/null |
    python3 -c 'import json,sys; [print(m["name"]) for m in json.load(sys.stdin)]' 2>/dev/null)

default_wp="$(wallpaper_for default)" || default_wp=""
missing=()

for out in "${outputs[@]}"; do
    wp="$(wallpaper_for "$out")" || wp="$default_wp"
    if [ -z "$wp" ]; then
        missing+=("$out")
        continue
    fi
    hyprctl hyprpaper preload "$wp" >/dev/null 2>&1
    hyprctl hyprpaper wallpaper "$out,$wp" >/dev/null 2>&1
done

if [ "${#missing[@]}" -gt 0 ]; then
    printf 'set-wallpaper: no image for %s -- add %s/default.png\n' \
        "${missing[*]}" "$WALLPAPER_DIR" >&2
fi
