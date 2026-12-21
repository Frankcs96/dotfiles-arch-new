# Phosphor dotfiles

Arch Linux desktop with Hyprland, Quickshell and a shared colour palette.

## First install

Start with Git, Make, Python and an AUR helper such as yay. Run these commands
as your regular user. The package script uses sudo for pacman.

```bash
git clone https://github.com/Frankcs96/dotfiles-arch-new ~/dotfiles
cd ~/dotfiles
make packages
make diff
make install
```

The checkout can live anywhere. Keep it in place after installation because
your live configuration links to it. Run `make install` again after moving it
or pulling changes that add, move or remove files.

- `packages/official.txt` lists pacman dependencies. `packages/aur.txt` includes
  Brave, the cursor theme and the Zsh vi plugin. Set `AUR_HELPER=paru` to use paru.
- `make optional` installs the extra tools listed in `packages/optional.txt`.
  Bootloader and snapshot setup is separate, as described below.
- Use `chsh -s /usr/bin/zsh` for the login shell and
  `sudo systemctl enable --now bluetooth` if you want Bluetooth.
- Use `hyprctl monitors` to identify outputs, then edit
  `~/.config/hypr/monitors.lua`. The installer seeds this file once.
- Quickshell provides notifications. Disable any other running notification
  service to avoid conflicts. Log out and back in after first setup.

## Daily commands

| Command | Effect |
|---|---|
| `make diff` | Preview link changes and list planned theme and desktop actions |
| `make theme` | Regenerate all themes |
| `make reload` | Reload Hyprland and restart the default Quickshell instance |
| `./install.sh uninstall --dry-run` | Preview removal |
| `make uninstall` | Remove recorded symlinks that still point at the installed sources |

The equivalent of `make diff`
is `./install.sh --dry-run`. Previews do not render file contents.

## Where to edit

| Path | Purpose |
|---|---|
| `scripts/links.txt` | Repository source and destination for each link |
| `config/hypr/hyprland.lua` | Main settings and module loading |
| `config/hypr/{bindings,animations,autostart,rules}.lua` | Shortcuts, motion, startup and window rules |
| `config/quickshell/` | Bar, widgets, panels, services and reusable components |
| `config/theme/phosphor.conf` | Colours, fonts, icons, radius and spacing |
| `config/theme/generators/` | One Bash generator per target |
| `config/ghostty/config` | Terminal preferences, independent of theme generation |
| `home/` and `bin/` | Login files, screenshot helper and system updater |
| `wallpapers/default.png` | Hyprpaper and lock screen background |

To add a file, add a row in `scripts/links.txt`, run `make diff` and
`make install`, then commit the source and manifest together. Quickshell
sources are grouped in the repo and linked into a single directory under
`~/.config/quickshell` so QML types can reference each other directly.
Run `qs` against the installed configuration.

Replace `wallpapers/default.png` with a PNG or a relative symlink to one in
the same folder. Restart Hyprpaper or log in again to see the new image.

## Theme generator order

Add `config/theme/generators/<app>.sh` and run `make theme`. Both
`make theme` and `make install` discover generators automatically.

1. `apply.sh` loads the palette from `phosphor.conf`.
2. `icons.sh` runs first so desktop, GTK and KDE all see the same
   `icon_theme`, including the AppTray variant when available.
3. Bash sources the remaining `*.sh` files in filename order according
   to the current locale. Each runs once in the same shell.

Keep generators independent of filename order. If a new generator needs
shared setup, make that dependency explicit in `apply.sh` before the loop.

## Installation conflicts and removal

Run `make diff` to see conflicting paths. Installation stops before linking
if an existing file, directory or symlink occupies a required destination.
Move conflicting paths aside before retrying. Theme generation replaces
generated files directly.

The installer records ownership in `~/.local/state/dotfiles/links.json`.
It leaves replacement files, personal monitor settings, generated themes,
desktop preferences and packages in place on uninstall.

**Both `make install` and `make theme` overwrite the entire contents** of GTK 3
and GTK 4 `settings.ini` and `gtk.css`, `~/.config/kdeglobals` and
`~/.local/share/icons/default/index.theme` when the cursor theme is installed.
Keep custom settings in the corresponding generators under `config/theme/generators/`.

## Editing Fastfetch and Hyprlock

Run `make install` to link `config/hypr/hyprlock.conf` and generate
`~/.config/hypr/hyprlock-theme.conf`. If upgrading from the old generated
layout, move the existing `~/.config/hypr/hyprlock.conf` aside first.
Edit the linked layout directly. Hyprlock reads it on the next launch.
After editing `config/theme/phosphor.conf`, run `make theme`.

Fastfetch embeds exact RGB colours in its JSONC. Edit
`config/theme/generators/fastfetch.sh` and run `make theme` to
regenerate `~/.config/fastfetch/config.jsonc`.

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

greetd with its bundled text greeter, `agreety`: a plain username and password
prompt on tty1 that starts Hyprland. `/etc/greetd/config.toml`:

```toml
[terminal]
vt = 1

[default_session]
command = "agreety --cmd start-hyprland"
user = "greeter"
```

---

## Changing the theme

From the repository root, edit the palette and regenerate the theme.

```bash
$EDITOR config/theme/phosphor.conf   # change a hex value
make theme                           # regenerate everything
```

That one palette drives the Quickshell bar and launcher, Hyprland border
colours and focus glow, the ghostty theme, the Neovim colorscheme, Quickshell
notifications, the hyprlock lock screen, a Brave Origin theme, GTK 3/4
stylesheets, the KDE colour scheme, and the fastfetch readout.

### Text roles

Three roles carry text, in descending emphasis: `fg` (primary), `fg_dim`
(secondary) and `fg_faint` (hints, placeholders, captions). `overlay` is
**not** one of them — at 1.98:1 against `bg` it is unreadable as text, and
exists only for borders and hairlines. If something looks washed out, check
whether it reached for `overlay` when it wanted `fg_faint`. Its `radius` and `gap` metrics are
shared too: window rounding and gaps, bar panels, notifications and the lock
screen all read them, so they stay in step.

The Brave theme is generated as an unpacked extension. Load it once: open
`brave://extensions`, turn on **Developer mode**, **Load unpacked**, and pick
`~/.local/share/phosphor/brave-theme`. After a palette change, press the
theme's reload icon on that page.

The Neovim `phosphor` colorscheme (plus a matching lualine theme) is tracked
Lua in `config/theme/nvim/`. The installer links
it into `~/.local/share/nvim/site/`. The generator writes the palette. The nvim config (a separate repo)
selects it with a fallback, so it still works on machines without these
dotfiles. To tweak which colour a highlight group gets, edit
`config/theme/nvim/lua/phosphor/init.lua`.

Already-running apps keep their old colours: new terminal windows pick it up,
Quickshell hot-reloads, `:colorscheme phosphor` reloads a running Neovim,
`hyprctl reload` picks up new `radius`/`gap` values,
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
| `Print` | Select a region, annotate it in satty |
| `SHIFT + Print` | Focused monitor, annotate in satty |
| `CTRL + Print` | Focused window, annotate in satty |
| `ALT + Print` | Select a region, straight to the clipboard |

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

- **satty's own notifications are switched off** in `bin/screenshot`. satty
  writes its notification icon to a temp file and passes the path, then
  `--early-exit` kills it and GLib deletes that file — so by the time
  Quickshell loads the icon it is gone, and the popup shows a missing-image
  checkerboard. The script posts its own notification with a stable icon path
  instead. Anything else that annotates with satty will hit the same thing.
