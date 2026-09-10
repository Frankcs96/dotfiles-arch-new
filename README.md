# dotfiles

Hyprland + Quickshell desktop on Arch, themed **Phosphor** — an elegant dark
palette with a muted phosphor-green accent.

![palette](https://img.shields.io/badge/accent-%235ef2a0-5ef2a0?style=flat-square)

## What's here

| Path | What it is |
|---|---|
| `config/theme/phosphor.conf` | **Single source of truth for all colours** |
| `config/theme/apply.sh` | Generates every app's theme from that palette |
| `config/hypr/hyprland.lua` | Hyprland (Lua config format) |
| `config/quickshell/` | Status bar + application launcher |
| `config/ghostty/config` | Terminal |
| `home/.zshrc` | Shell |

## Install

```bash
git clone https://github.com/<you>/dotfiles ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` symlinks everything into place (backing up anything it replaces to
`~/.dotfiles-backup/<timestamp>/`), seeds a machine-specific `monitors.lua`, and
runs the theme generator. It is safe to re-run.

## Theming

One file drives the colours of the bar, launcher, window borders, terminal, GTK
apps and Qt apps:

```bash
vim ~/.config/theme/phosphor.conf   # change a hex value
~/.config/theme/apply.sh            # regenerate everything
```

Generated files are **not** tracked in git — they are rebuilt from the palette.
That means `Theme.qml`, `hypr/colors.lua`, `ghostty/themes/phosphor`, the
`gtk-3.0`/`gtk-4.0` stylesheets and `kdeglobals`.

After changing the palette:

- **kitty/ghostty** — new windows pick it up; existing ones need a restart
- **Quickshell** — hot-reloads, but restart `qs` if you changed `icon_theme`
  (Qt resolves the icon theme once at startup)
- **Qt/GTK apps** — restart the app

## Keybinds

Modifier is **SUPER**.

| Key | Action |
|---|---|
| `SUPER + Space` / `SUPER + R` | App launcher |
| `SUPER + Q` | Terminal |
| `SUPER + E` | File manager |
| `SUPER + C` | Close window |
| `SUPER + V` | Toggle floating |
| `SUPER + T` | Toggle split direction |
| `SUPER + h/j/k/l` | Move focus |
| `SUPER + SHIFT + h/j/k/l` | Move window |
| `SUPER + CTRL + h/j/k/l` | Resize window (40px, repeats) |
| `SUPER + 1-7` | Switch workspace |
| `SUPER + SHIFT + 1-7` | Send window to workspace |
| `SUPER + S` | Scratchpad |

Arrow keys mirror all the `hjkl` rows.

## Per-machine bits

`config/hypr/monitors.lua` is **gitignored** — displays and workspace pinning
differ per machine. `install.sh` seeds it from `monitors.example.lua`; edit it
using `hyprctl monitors` to find your outputs. Hyprland falls back to
auto-detecting displays if the file is missing.

## Notes

- The Hyprland config uses the **Lua** format. `hyprctl dispatch` from the CLI
  therefore expects Lua syntax:
  `hyprctl dispatch 'hl.dsp.window.close()'`, not `hyprctl dispatch killactive`.
- Ghostty runs a windowless daemon started at login so the first terminal opens
  in ~0.10s instead of ~0.55s.
- Qt apps are themed via `QT_QPA_PLATFORMTHEME=gtk3` (the `libqgtk3` plugin),
  which makes them follow the GTK palette. No qt6ct needed.
