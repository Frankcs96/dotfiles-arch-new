#!/usr/bin/env bash
# Symlink these dotfiles into place, then generate the theme.
# Safe to re-run. Existing real files are backed up, not clobbered.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.dotfiles-backup/$STAMP"

link() { # $1=source in repo  $2=destination
  local src="$1" dst="$2"
  if [ -L "$dst" ]; then
    [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ] && { printf '  = %s\n' "${dst/#$HOME/\~}"; return; }
    rm "$dst"
  elif [ -e "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "${dst#$HOME/}")"
    mv "$dst" "$BACKUP/${dst#$HOME/}"
    printf '  ~ %s (backed up)\n' "${dst/#$HOME/\~}"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  printf '  + %s\n' "${dst/#$HOME/\~}"
}

echo "Linking config..."
for d in "$DIR"/config/*/; do
  name="$(basename "$d")"
  for f in "$d"*; do
    [ -e "$f" ] || continue
    link "$f" "$HOME/.config/$name/$(basename "$f")"
  done
done

echo "Linking home files..."
for f in "$DIR"/home/.*; do
  b="$(basename "$f")"
  [ "$b" = "." ] || [ "$b" = ".." ] && continue
  [ -f "$f" ] || continue
  link "$f" "$HOME/$b"
done

echo "Linking executables..."
for f in "$DIR"/bin/*; do
  [ -f "$f" ] || continue
  link "$f" "$HOME/.local/bin/$(basename "$f")"
done

# monitors.lua is machine-specific and gitignored; seed it once.
if [ ! -e "$HOME/.config/hypr/monitors.lua" ]; then
  cp "$DIR/config/hypr/monitors.example.lua" "$HOME/.config/hypr/monitors.lua"
  echo "  + ~/.config/hypr/monitors.lua (from example - EDIT THIS)"
fi

echo
echo "Generating theme..."
bash "$HOME/.config/theme/apply.sh"

echo
[ -d "$BACKUP" ] && echo "Replaced files backed up to: ${BACKUP/#$HOME/\~}"
cat <<'NOTE'

Remaining manual steps:
  1. Install packages (Arch):
       sudo pacman -S --needed hyprland hyprlock quickshell ghostty dunst zsh \
                               zsh-completions zsh-autosuggestions \
                               zsh-syntax-highlighting papirus-icon-theme \
                               ttf-jetbrains-mono-nerd fastfetch dolphin
  2. Make zsh your login shell:
       chsh -s /usr/bin/zsh
  3. Edit ~/.config/hypr/monitors.lua for this machine (hyprctl monitors)
  4. Make sure ~/.local/bin is on your PATH (home/.zshrc already does this).
  5. Log out and back in.
NOTE
