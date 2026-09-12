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

# Links this repo made whose source has since been deleted. Deliberately narrow:
# only symlinks, only ones that no longer resolve, and only ones pointing back
# inside the repo -- so an unrelated dangling link (Brave keeps a couple by
# design) is never touched.
prune() { # $1=directory to sweep
  local dir="$1" dst target
  [ -d "$dir" ] || return 0
  for dst in "$dir"/* "$dir"/.*; do
    [ -L "$dst" ] || continue
    [ -e "$dst" ] && continue
    target="$(readlink "$dst")"
    case "$target" in "$DIR"/*) ;; *) continue ;; esac
    rm "$dst"
    printf '  - %s (source gone)\n' "${dst/#$HOME/\~}"
  done
}

echo "Linking config..."
for d in "$DIR"/config/*/; do
  name="$(basename "$d")"
  for f in "$d"*; do
    [ -e "$f" ] || continue
    link "$f" "$HOME/.config/$name/$(basename "$f")"
  done
  prune "$HOME/.config/$name"
done

echo "Linking home files..."
for f in "$DIR"/home/.*; do
  b="$(basename "$f")"
  [ "$b" = "." ] || [ "$b" = ".." ] && continue
  [ -f "$f" ] || continue
  link "$f" "$HOME/$b"
done
prune "$HOME"

echo "Linking executables..."
for f in "$DIR"/bin/*; do
  [ -f "$f" ] || continue
  link "$f" "$HOME/.local/bin/$(basename "$f")"
done
prune "$HOME/.local/bin"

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
