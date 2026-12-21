#!/usr/bin/env bash
# Regenerate every app's colours from phosphor.conf.
set -euo pipefail
DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
REPO="$(cd "$DIR/.." && pwd)"
source "$DIR/phosphor.conf"

# Stage output beside its destination so replacement is atomic.
write() (
  local path=$1 label=$1 tmp
  if [[ -L $path ]]; then
    echo "Refusing to replace symlink: $path" >&2
    exit 1
  fi
  if [[ $path == "$HOME/"* ]]; then label="~/${path#"$HOME/"}"; fi
  mkdir -p -- "${path%/*}"
  tmp=$(mktemp -- "${path%/*}/.theme.XXXXXXXX")
  trap 'rm -f -- "$tmp"' EXIT
  cat > "$tmp"
  if [[ -e $path ]]; then
    if cmp -s -- "$tmp" "$path"; then
      say "$label" unchanged
      exit 0
    elif (( $? > 1 )); then
      echo "Cannot compare $path" >&2
      exit 1
    fi
    chmod --reference="$path" -- "$tmp"
  elif [[ ! -s $tmp ]]; then
    say "$label" unchanged
    exit 0
  fi
  mv -fT -- "$tmp" "$path"
  say "$label" updated
)

say() { printf '  %-54s %s\n' "$1" "$2"; }

# "5ef2a0" -> "94,242,160". Needed by the fastfetch, Qt and Brave sections.
r() { printf '%d' "0x${1:0:2}"; }
g() { printf '%d' "0x${1:2:2}"; }
b() { printf '%d' "0x${1:4:2}"; }
rgb() { echo "$(r "$1"),$(g "$1"),$(b "$1")"; }
# Same channels, semicolon-joined: what an SGR truecolor escape expects.
ansi() { echo "$(r "$1");$(g "$1");$(b "$1")"; }

if (( $# )); then
  echo "Usage: $0" >&2
  exit 2
fi

# Resolve icon_theme before desktop, GTK and KDE read it.
source "$DIR/generators/icons.sh"

# Run the remaining generators once in Bash glob order.
for generator in "$DIR"/generators/*.sh; do
  [[ $generator == "$DIR/generators/icons.sh" ]] && continue
  source "$generator"
done
echo "Palette: $name"
