# dotfiles

Hyprland + Quickshell desktop on Arch, themed **Phosphor** — a dark palette with
a muted phosphor-green accent. One file drives the colours of everything.

## What's here

| Path | What it is |
|---|---|
| `config/theme/phosphor.conf` | **Single source of truth for all colours** |
| `config/theme/apply.sh` | Generates every app's theme from that palette |
| `config/hypr/hyprland.lua` | Hyprland (Lua config format) |
| `config/hypr/monitors.example.lua` | Template for per-machine display layout |
| `config/quickshell/` | Status bar + application launcher |
| `config/ghostty/config` | Terminal |
| `wallpapers/` | Wallpaper images, applied by `config/theme/set-wallpaper.sh` |
| `home/.zshrc`, `home/.zprofile` | Shell |
| `bin/sysupdate` | Snapshot, update and clean the system in one command |
| `setup-snapshots.sh` | One-time setup for btrfs snapshots in the boot menu |
| `greeter/` | Login screen (greetd + Quickshell), laid out like the lock screen |
| `setup-greeter.sh` | Installs the login screen; `--preview` shows it without installing |
| `install.sh` | Symlinks everything into place |

Your live configs are **symlinks into this repo**. Editing
`~/.config/hypr/hyprland.lua` edits `config/hypr/hyprland.lua` here — there is
no copying step.

Everything in `bin/` is symlinked into `~/.local/bin/`, so those scripts are on
your PATH after `install.sh` runs.

---

## Setting up a new machine

### 1. Install the packages

```bash
sudo pacman -S --needed \
  hyprland hyprlock quickshell ghostty dunst \
  zsh zsh-completions zsh-autosuggestions zsh-syntax-highlighting \
  papirus-icon-theme ttf-jetbrains-mono dolphin git
```

### 2. Clone and install

```bash
git clone https://github.com/Frankcs96/dotfiles-arch-new ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` symlinks every tracked file into place, backs up anything it
replaces to `~/.dotfiles-backup/<timestamp>/`, seeds a machine-specific
`monitors.lua`, and runs the theme generator. It is safe to re-run.

### 3. Make zsh your login shell

```bash
chsh -s /usr/bin/zsh
```

### 4. Set up the displays

`monitors.lua` is **not** tracked — every machine has different outputs. Find
yours and edit the seeded file:

```bash
hyprctl monitors          # look at the output names, e.g. eDP-1, DP-2
$EDITOR ~/.config/hypr/monitors.lua
```

If you skip this, Hyprland auto-detects your displays and everything still
works — you just won't have workspaces pinned to specific monitors.

### 5. Wallpapers

Wallpapers live in `wallpapers/` in this repo, so they come down with the
clone and are identical on every machine. `default.png` is a symlink to the
image actually in use — swapping wallpapers is re-pointing it:

```bash
cp ~/Downloads/whatever.png ~/dotfiles/wallpapers/
ln -sfn whatever.png ~/dotfiles/wallpapers/default.png
~/.config/theme/set-wallpaper.sh
```

`default.<ext>` covers every monitor. To give one output its own image, name
the file after the output instead — `DP-1.png` — which beats `default`. Both
Hyprland startup and `apply.sh` run `set-wallpaper.sh`, so the choice sticks
across reboots and theme re-applies.

These are real image files in git, so keep an eye on repo size: prefer one
wallpaper per resolution you actually use over a whole collection.

### 6. Log out and back in

Needed for the login shell and for `QT_QPA_PLATFORMTHEME` to reach Qt apps.

---

## Pushing changes

Because your configs are symlinks, edit them wherever you normally would, then
commit from the repo:

```bash
cd ~/dotfiles
git status                       # see what you changed
git diff                         # review it
git add -A
git commit -m "Bump gaps to 8, add SUPER+F fullscreen"
git push
```

Remote: <https://github.com/Frankcs96/dotfiles-arch-new> (private).

### On a machine that has never pushed

Authenticate once, then let gh handle git credentials:

```bash
gh auth login                    # GitHub.com -> HTTPS -> web browser
gh auth setup-git                # use gh as the git credential helper
```

After that, `git push` on its own is enough.

### What NOT to commit

Generated files are gitignored on purpose — they're rebuilt from
`phosphor.conf`, so tracking them would let the palette drift out of sync with
what it produces:

```
config/quickshell/Theme.qml      config/gtk-3.0/    config/kdeglobals
config/hypr/colors.lua           config/gtk-4.0/    ~/.config/zsh/colors.zsh
config/ghostty/themes/           config/hypr/monitors.lua   (machine-specific)
~/.local/share/nvim/site/        (palette + symlinks to config/theme/nvim/)
config/dunst/dunstrc             config/hypr/hyprlock.conf
~/.local/share/phosphor/brave-theme/
```

If `git status` ever shows one of these, something is wrong with `.gitignore` —
don't force-add it.

---

## Pulling changes onto another machine

```bash
cd ~/dotfiles
git pull
```

Then, depending on what changed:

| What changed | What to run |
|---|---|
| An existing tracked file | Nothing — the symlink already points at it |
| **New** files were added | `~/dotfiles/install.sh` (to link them) |
| `phosphor.conf` (colours) | `~/.config/theme/apply.sh` |
| `hyprland.lua` | `hyprctl reload` |
| Quickshell `.qml` | Nothing — it hot-reloads |
| `icon_theme` in the palette | `apply.sh`, then restart Quickshell: `pkill -x qs; setsid qs &` |
| `.zshrc` | Open a new terminal, or `exec zsh` |
| `greeter/`, wallpaper, palette, monitors | `sudo ~/dotfiles/setup-greeter.sh` (login screen only) |

When in doubt, `~/dotfiles/install.sh` is idempotent — re-running it links
anything new and regenerates the theme.

---

## Updating and maintaining the system

`sysupdate` takes a btrfs snapshot, updates everything, then cleans up. If an
update goes wrong you can boot the snapshot straight from the limine menu.

```bash
sudo sysupdate          # interactive: asks before removing orphans
sudo sysupdate -y       # unattended
sudo sysupdate --help   # all options
```

It runs, in order: pre-flight checks (network, free space on `/` and the ESP,
no pacman lock) → a `Pre-update` snapshot of `/` → `pacman -Syu` → AUR via yay →
flatpaks and firmware if present → a `Post-update` snapshot → cleanup (package
cache trimmed to 2 versions, orphans, journal capped, snapper pruned, fstrim) →
regenerated limine boot entries. It finishes with a report of `.pacnew` files,
failed units, btrfs usage and the exact rollback command.

If `pacman -Syu` fails it stops immediately without cleaning up, and prints the
snapshot number to roll back to.

### One-time setup

This only works once the bootloader knows about snapshots. On a fresh machine:

```bash
sudo ./setup-snapshots.sh
```

That installs `pacman-contrib`, `reflector`, `snap-pac` and the AUR packages
`limine-mkinitcpio-hook` and `limine-snapper-sync`, tunes snapper retention,
enables the timers, and generates the boot entries. **Reboot and confirm the
limine menu shows a Snapshots section before relying on it.**

Requirements: btrfs root with snapper configured, limine, and yay. The script
checks all of this before changing anything.

Each snapshot entry costs a kernel image on the ESP. `MAX_SNAPSHOT_ENTRIES` in
`/etc/default/limine` caps how many appear — the setup script sets 5, or 3 if
the ESP is tight.

---

## Login screen

The login screen is a Quickshell greeter for greetd, laid out like the hyprlock
lock screen — same clock, blurred wallpaper and password field — so logging in
and unlocking look the same. It runs inside a bare Hyprland as the `greeter`
user, with your `monitors.lua`, and replaces cosmic-greeter.

```bash
./setup-greeter.sh --preview       # look at it now; Escape quits, passwords always fail
sudo ./setup-greeter.sh            # install it and make greetd the display manager
sudo ./setup-greeter.sh --revert   # go back to cosmic-greeter
```

The `greeter` user cannot read your home, so setup copies the QML, `Theme.qml`,
`colors.lua`, `monitors.lua` and the wallpaper into `/etc/greetd/phosphor`
instead of symlinking. Re-run `sudo ./setup-greeter.sh` after changing the
palette, wallpaper or monitors; `apply.sh` says when the copy is stale.

The keyboard layout is set on its own in `greeter/hyprland.lua` — keep it in
step with the `input` block in `hyprland.lua`, or the password you type at login
is not the one you think.

If the login screen ever fails to come up, Ctrl+Alt+F2 gives a text console:
log in there and run `sudo ~/dotfiles/setup-greeter.sh --revert`. Logs are in
`/var/lib/phosphor-greeter/`.

---

## Changing the theme

```bash
$EDITOR ~/.config/theme/phosphor.conf   # change a hex value
~/.config/theme/apply.sh                # regenerate everything
```

That one palette drives the Quickshell bar and launcher, Hyprland border
colours and focus glow, the ghostty theme, the Neovim colorscheme, dunst
notifications, the hyprlock lock screen, the login screen (via
`setup-greeter.sh`, see [Login screen](#login-screen)), a Brave Origin theme, GTK 3/4
stylesheets, and the KDE colour scheme. Its `radius` and `gap` metrics are
shared too: window rounding and gaps, bar panels, notifications and the lock
screen all read them, so they stay in step.

The Brave theme is generated as an unpacked extension. Load it once: open
`brave://extensions`, turn on **Developer mode**, **Load unpacked**, and pick
`~/.local/share/phosphor/brave-theme`. After a palette change, press the
theme's reload icon on that page.

The Neovim `phosphor` colorscheme (plus a matching lualine theme) is tracked
Lua in `config/theme/nvim/`; `apply.sh` only generates its palette and links
it all into `~/.local/share/nvim/site/`. The nvim config (a separate repo)
selects it with a fallback, so it still works on machines without these
dotfiles. To tweak which colour a highlight group gets, edit
`config/theme/nvim/lua/phosphor/init.lua`.

Already-running apps keep their old colours: new terminal windows pick it up,
Quickshell hot-reloads, `:colorscheme phosphor` reloads a running Neovim,
`hyprctl reload` picks up new `radius`/`gap` values, dunst restarts on its own,
and GTK/Qt apps need restarting.

---

## Keybinds

Modifier is **SUPER**.

| Key | Action |
|---|---|
| `SUPER + Space` / `SUPER + R` | App launcher |
| `SUPER + Q` | Terminal |
| `SUPER + E` | File manager |
| `SUPER + C` | Close window |
| `SUPER + Escape` | Lock screen |
| `SUPER + V` | Toggle floating |
| `SUPER + T` | Toggle split direction |
| `SUPER + h/j/k/l` | Move focus |
| `SUPER + SHIFT + h/j/k/l` | Move window |
| `SUPER + CTRL + h/j/k/l` | Resize window (40px, key-repeats) |
| `SUPER + 1-7` | Switch workspace |
| `SUPER + SHIFT + 1-7` | Send window to workspace |
| `SUPER + S` / `SUPER + SHIFT + S` | Scratchpad / send to scratchpad |
| `SUPER + LMB / RMB` drag | Move / resize window |

Arrow keys mirror all the `hjkl` rows.

---

## Notes and gotchas

- **Hyprland uses the Lua config format.** `hyprctl dispatch` from the CLI
  therefore expects Lua, not the classic dispatcher names:

  ```bash
  hyprctl dispatch 'hl.dsp.window.close()'      # correct
  hyprctl dispatch killactive                   # fails to parse
  ```

- **Ghostty runs a windowless daemon** started at login
  (`ghostty --initial-window=false`) so the first terminal opens in ~0.10s
  instead of ~0.55s. `quit-after-last-window-closed = false` keeps it warm after
  you close your last window.

- **Qt apps are themed via `QT_QPA_PLATFORMTHEME=gtk3`** (the `libqgtk3`
  plugin), which makes them follow the GTK palette. No qt6ct or
  plasma-integration needed. A partial `kdeglobals` does nothing on its own —
  Qt falls back to its light defaults for any key you omit.

- **Restoring from a backup:** `install.sh` moves replaced files to
  `~/.dotfiles-backup/<timestamp>/`, mirroring their paths under `$HOME`.
