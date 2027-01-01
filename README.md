# Phosphor dotfiles

Arch Linux desktop with Hyprland, Quickshell and a shared colour palette.

## First install

Start with Git, Make, Bash and an AUR helper such as yay. Run these commands
as your regular user. The package script uses sudo for pacman.

```bash
git clone https://github.com/Frankcs96/dotfiles-arch-new ~/dotfiles
cd ~/dotfiles
make packages
make diff
make install
```

The Bash installer creates absolute symlinks to the checkout. Edits to linked
files take effect when the application reloads them. Run `make install` after
pulling changes that add links. If you move the checkout, run `make uninstall`
**before moving it**, then `make install` from the new location.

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

## Laptop battery menu

Click the battery indicator to select a TLP power mode or drag the maximum
charge slider. Releasing the slider runs `tlp setcharge 0 <percent> BAT0`.
Once BAT0 reports the selected limit, Quickshell updates the stop threshold
in `/etc/tlp.d/99-quickshell.conf` directly. Enable TLP to restore the saved
limit at boot. Charging while powered off depends on the laptop firmware.

On hardware that supports a zero start threshold, create the root-owned file
with these two lines, choosing the initial stop percentage for your laptop.

```ini
START_CHARGE_THRESH_BAT0=0
STOP_CHARGE_THRESH_BAT0=60
```

Check `tlp-stat -c` for conflicting overrides in `/etc/tlp.conf`. The widget
uses `sudo -n`. Add the following rules with `visudo`, replacing `USERNAME`
with the desktop user. The edit permission matches the exact GNU sed command
and restricts the saved limit to 1–100 percent.

```sudoers
USERNAME ALL=(root) NOPASSWD: /usr/bin/tlp performance, /usr/bin/tlp balanced, /usr/bin/tlp power-saver, /usr/bin/tlp ^setcharge 0 ([1-9]|[1-9][0-9]|100) BAT0$
USERNAME ALL=(root) NOPASSWD: /usr/bin/sed ^--sandbox -i /STOP_CHARGE_THRESH_BAT0=/cSTOP_CHARGE_THRESH_BAT0=([1-9]|[1-9][0-9]|100) /etc/tlp[.]d/99-quickshell[.]conf$
```

## Daily commands

| Command | Effect |
|---|---|
| `make diff` | Preview new links, conflicts, monitor setup and the theme generation step |
| `make theme` | Regenerate all themes |
| `make reload` | Reload Hyprland and restart the default Quickshell instance |
| `./install.sh uninstall --dry-run` | Preview removal |
| `make uninstall` | Remove matching symlinks that still point at the expected sources |

`make diff` and `./install.sh --dry-run` are equivalent. Neither runs the theme
generators or previews individual theme files and desktop settings.

## Where to edit

| Path | Purpose |
|---|---|
| `home/` | Files to link at the same paths under `$HOME` |
| `home/.config/hypr/hyprland.lua` | Main settings and module loading |
| `home/.config/hypr/{bindings,animations,autostart,rules}.lua` | Shortcuts, motion, startup and window rules |
| `home/.config/quickshell/` | Bar, widgets, panels, services and reusable components |
| `theme/phosphor.conf` | Colours, fonts, icons, radius and spacing |
| `theme/generators/` | One Bash generator per target |
| `home/.config/ghostty/config` | Terminal preferences, independent of theme generation |
| `home/` and `home/.local/bin/` | Login files, screenshot helper and system updater |
| `wallpapers/default.png` | Hyprpaper and lock screen background |

To add a program, put its configuration in the matching path under `home/`.
For example, `home/.config/kitty/kitty.conf` links to `~/.config/kitty/kitty.conf`.
Run `make diff`, then `make install`. Add the package to the appropriate list
under `packages/` if you want it installed by the package scripts.

The installer uses Git to discover tracked files and new, non-ignored files
under `home/`. It links individual files, leaving other files in the same
directory alone. It never imports files from your live configuration.
Keep personal files outside the checkout. Files under `home/.local/share/`
go to `$XDG_DATA_HOME`, which defaults to `~/.local/share`.

If upgrading from the old manifest layout, run `make uninstall` from the old
checkout before switching versions. Then run `make diff` and `make install`.
If you already switched, check each conflict and move aside only the old
links, including the former Quickshell `assets` directory link.

Replace `wallpapers/default.png` with a PNG or a relative symlink to one in
the same folder. Restart Hyprpaper or log in again to see the new image.

## Theme generator order

Add `theme/generators/<app>.sh` and run `make theme`. Both
`make theme` and `make install` discover generators automatically.

1. `apply.sh` loads the palette from `phosphor.conf`.
2. `icons.sh` runs first so desktop, GTK and KDE all see the same
   `icon_theme`, including the AppTray variant when available.
3. Bash sources the remaining `*.sh` files in filename order according
   to the current locale. Each runs once in the same shell.

Keep generators independent of filename order. If a new generator needs
shared setup, make that dependency explicit in `apply.sh` before the loop.

## Installation conflicts and removal

Run `make diff` before installing. A symlink pointing to the expected source
counts as `unchanged`. Any other file, directory or symlink at that destination
counts as a conflict. Resolve all conflicts before retrying. The installer
checks the entire link list before creating any links.

The installer keeps no history. **Only uninstall removes links.** It checks
the files currently under `home/` and removes only symlinks pointing to their
expected sources. If you rename or delete a file, remove its old symlink
manually. Uninstall leaves personal monitor settings, replacement files,
generated themes, desktop preferences and packages in place.

### Generated files

**Back up custom settings before running `make install` or `make theme`.**
Both commands regenerate GTK 3 and GTK 4 `settings.ini` and `gtk.css`, plus
`~/.config/kdeglobals`. If the cursor theme is installed, they also regenerate
`~/.local/share/icons/default/index.theme`. Put lasting customisations in
`theme/generators/`.

The Bash `write` function in `theme/apply.sh` skips identical content
and atomically replaces changed files, preserving existing permissions.
It refuses to overwrite a symlink. This check happens during theme generation,
so an error can leave earlier links and theme updates in place.

## Editing Fastfetch and Hyprlock

Run `make install` to link `home/.config/hypr/hyprlock.conf` and generate
`~/.config/hypr/hyprlock-theme.conf`. If upgrading from the old generated
layout, move the existing `~/.config/hypr/hyprlock.conf` aside first.
Edit the linked layout directly. Hyprlock reads it on the next launch.
After editing `theme/phosphor.conf`, run `make theme`.

Fastfetch embeds exact RGB colours in its JSONC. Edit
`theme/generators/fastfetch.sh` and run `make theme` to
regenerate `~/.config/fastfetch/config.jsonc`.

## Pushing changes

Because your configs are symlinks, edit them wherever you normally would, then
commit from the repo. For generated files, edit the palette or generator first.

```bash
cd ~/dotfiles
git status                       # see what you changed
git diff                         # review it
git add -A
git commit -m "Bump gaps to 8, add SUPER+F fullscreen"
git push
```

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
sudo ~/.local/bin/sysupdate          # interactive: asks before removing orphans
sudo ~/.local/bin/sysupdate -y       # also removes orphans without asking
sudo ~/.local/bin/sysupdate --help   # all options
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

The setup script requires a Btrfs root with Snapper configured, Limine, an ESP
mounted at `/boot` and yay. If `/etc/default/limine` contains
`MAX_SNAPSHOT_ENTRIES`, the script sets it to 5, or 3 when ESP space is low.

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
$EDITOR theme/phosphor.conf   # change a hex value
make theme                           # regenerate everything
```

That one palette drives the Quickshell bar and launcher, Hyprland border
colours and focus glow, the ghostty theme, the Neovim colorscheme, Quickshell
notifications, the hyprlock lock screen, a Brave Origin theme, GTK 3/4
stylesheets, the KDE colour scheme, Zsh colours and the Fastfetch readout.

### Text roles

Use `fg` for primary text, `fg_dim` for secondary text and `fg_faint` for
hints, placeholders and captions. Reserve `overlay` for borders and hairlines.

The palette also defines `radius` and `gap`. Hyprland, bar panels, notifications
and the lock screen share these settings.

The Brave theme is generated as an unpacked extension. Load it once: open
`brave://extensions`, turn on **Developer mode**, **Load unpacked**, and pick
`~/.local/share/phosphor/brave-theme`. After a palette change, press the
theme's reload icon on that page.

The Neovim `phosphor` colorscheme (plus a matching lualine theme) is tracked
Lua in `home/.local/share/nvim/site/`. The installer links
it into `~/.local/share/nvim/site/`. The generator writes the palette. The nvim config (a separate repo)
selects it with a fallback, so it still works on machines without these
dotfiles. To tweak which colour a highlight group gets, edit
`home/.local/share/nvim/site/lua/phosphor/init.lua`.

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
| `SUPER + E` | Open Dolphin |
| `SUPER + B` | Open Brave |
| `SUPER + M` | Exit the Hyprland session |
| `SUPER + C` | Close window |
| `SUPER + Escape` | Lock screen |
| `SUPER + V` | Toggle floating |
| `SUPER + P` | Toggle pseudotiling |
| `SUPER + T` | Toggle split direction |
| `SUPER + h/j/k/l` | Move focus |
| `SUPER + SHIFT + h/j/k/l` | Move window |
| `SUPER + CTRL + h/j/k/l` | Resize window (40px, key-repeats) |
| `SUPER + scroll` | Cycle through existing workspaces |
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

- **satty's own notifications are switched off** in `home/.local/bin/screenshot`. satty
  writes its notification icon to a temp file and passes the path, then
  `--early-exit` kills it and GLib deletes that file — so by the time
  Quickshell loads the icon it is gone, and the popup shows a missing-image
  checkerboard. The script posts its own notification with a stable icon path
  instead. Anything else that annotates with satty will hit the same thing.
