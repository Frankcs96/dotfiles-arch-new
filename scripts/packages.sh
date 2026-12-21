#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../packages"
case ${1:-all} in
  all)
    sudo pacman -S --needed - < official.txt
    mapfile -t packages < aur.txt
    "${AUR_HELPER:-yay}" -S --needed "${packages[@]}"
    ;;
  optional) sudo pacman -S --needed - < optional.txt ;;
  *) exit 2 ;;
esac
