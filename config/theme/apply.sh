#!/usr/bin/env bash
# Regenerate every app's colours from phosphor.conf.
set -euo pipefail
DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
REPO="$(cd "$DIR/../.." && pwd)"
source "$DIR/phosphor.conf"

write() { python3 "$DIR/output.py" write "$1"; }
merge() { python3 "$DIR/output.py" ini "$1"; }
css() { python3 "$DIR/output.py" css "$1"; }
render() { python3 "$DIR/output.py" render "$DIR/templates/$1" "${@:2}"; }

say() { printf '  %-42s %s\n' "$1" "$2"; }

# "5ef2a0" -> "94,242,160". Needed by the fastfetch, Qt and Brave sections.
r() { printf '%d' "0x${1:0:2}"; }
g() { printf '%d' "0x${1:2:2}"; }
b() { printf '%d' "0x${1:4:2}"; }
rgb() { echo "$(r "$1"),$(g "$1"),$(b "$1")"; }
# Same channels, semicolon-joined: what an SGR truecolor escape expects.
ansi() { echo "$(r "$1");$(g "$1");$(b "$1")"; }

targets=(icons quickshell hyprland zsh ghostty nvim fastfetch hyprlock gtk kde brave desktop)
if (( $# == 0 )); then
  set -- "${targets[@]}"
elif [[ " $* " == *" gtk "* || " $* " == *" kde "* || " $* " == *" desktop "* ]]; then
  set -- icons "$@"
fi
for target in "$@"; do
  [[ "$target" =~ ^[a-z]+$ && " ${targets[*]} " == *" $target "* ]] || {
    echo "Unknown theme target: $target" >&2
    exit 2
  }
  source "$DIR/generators/$target.sh"
done
echo "Palette: $name"
