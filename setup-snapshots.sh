#!/usr/bin/env bash
#
# arch-snapshot-boot-setup.sh — one-time setup so snapper snapshots appear as
# bootable entries in the limine boot menu, and so `sysupdate` has the tools it
# expects.
#
# Installs:
#   pacman-contrib   paccache, pacdiff  (cache trimming, .pacnew review)
#   reflector        mirrorlist refresh
#   rsync, inotify-tools, libnotify     (optional deps of limine-snapper-sync)
#   snap-pac         automatic pre/post snapshots for ANY pacman transaction
#   limine-mkinitcpio-hook  (AUR)  installs kernels/UKIs into the ESP for limine
#   limine-snapper-sync     (AUR)  writes a snapshot entry per snapper snapshot
#
# Run once, from the dotfiles repo:  sudo ./setup-snapshots.sh

set -uo pipefail

BOLD=$'\e[1m'; RED=$'\e[31m'; GRN=$'\e[32m'; YLW=$'\e[33m'; BLU=$'\e[34m'; RST=$'\e[0m'
[[ -t 1 ]] || { BOLD=; RED=; GRN=; YLW=; BLU=; RST=; }
step() { printf '\n%s==>%s %s%s%s\n' "$BLU" "$RST" "$BOLD" "$*" "$RST"; }
info() { printf '  %s\n' "$*"; }
ok()   { printf '  %s✓%s %s\n' "$GRN" "$RST" "$*"; }
warn() { printf '  %s!%s %s\n' "$YLW" "$RST" "$*"; }
die()  { printf '\n%serror:%s %s\n' "$RED" "$RST" "$*" >&2; exit 1; }

(( EUID == 0 )) || die "run as root:  sudo $0"
REAL_USER="${SUDO_USER:-}"
[[ -n $REAL_USER && $REAL_USER != root ]] || \
    die "run via sudo from your normal user account (AUR packages cannot be built as root)"

MAX_SNAPSHOT_ENTRIES=5   # how many snapshots get a boot entry; each costs ESP space

# ------------------------------------------------------------ preconditions --
step "Verifying this system matches what the script expects"

[[ $(findmnt -no FSTYPE /) == btrfs ]] || die "/ is not btrfs — snapper snapshots are not possible"
ok "/ is btrfs on $(findmnt -no SOURCE /)"

mountpoint -q /boot || die "/boot is not a mounted ESP"
ok "ESP mounted at /boot ($(df -h --output=avail /boot | tail -1 | tr -d ' ') free)"

command -v limine  >/dev/null || die "limine is not installed"
command -v snapper >/dev/null || die "snapper is not installed"
sudo -u "$REAL_USER" bash -lc "command -v yay" >/dev/null 2>&1 || die "yay is not on $REAL_USER's PATH"
ok "limine, snapper and yay present"

esp_free_mb=$(df -BM --output=avail /boot | tail -1 | tr -dc '0-9')
if (( esp_free_mb < 400 )); then
    MAX_SNAPSHOT_ENTRIES=3
    warn "only ${esp_free_mb} MiB free on the ESP — limiting boot entries to ${MAX_SNAPSHOT_ENTRIES}"
fi

# ------------------------------------------------------------- repo packages --
step "Installing tools from the official repositories"
REPO_PKGS=(pacman-contrib reflector rsync inotify-tools libnotify snap-pac)
MISSING=()
for p in "${REPO_PKGS[@]}"; do
    pacman -Qq "$p" &>/dev/null || MISSING+=("$p")
done
if (( ${#MISSING[@]} )); then
    info "installing: ${MISSING[*]}"
    pacman -S --needed --noconfirm "${MISSING[@]}" || die "package installation failed"
    ok "installed ${#MISSING[@]} packages"
else
    ok "all already installed"
fi

# --------------------------------------------------------------- AUR packages --
step "Installing limine ↔ snapper integration from the AUR"
info "these build with gradle; the first build takes a few minutes"
AUR_PKGS=()
pacman -Qq limine-mkinitcpio-hook &>/dev/null || AUR_PKGS+=(limine-mkinitcpio-hook)
pacman -Qq limine-snapper-sync    &>/dev/null || AUR_PKGS+=(limine-snapper-sync)

if (( ${#AUR_PKGS[@]} )); then
    sudo -u "$REAL_USER" yay -S --needed --noconfirm --removemake "${AUR_PKGS[@]}" \
        || die "AUR build failed — rerun manually: yay -S ${AUR_PKGS[*]}"
    ok "installed: ${AUR_PKGS[*]}"
else
    ok "both already installed"
fi

# ------------------------------------------------ retire the hand-made hook --
# limine-mkinitcpio-hook ships its own pacman hooks that deploy the limine EFI
# binaries. The hand-written one does the same job and would run twice.
step "Retiring the hand-written limine pacman hook"
OLD_HOOK=/etc/pacman.d/hooks/99-limine.hook
if [[ -f $OLD_HOOK ]] && ! pacman -Qo "$OLD_HOOK" &>/dev/null; then
    mv -v "$OLD_HOOK" "${OLD_HOOK}.superseded.$(date +%F)"
    ok "moved aside (the AUR hooks now handle EFI deployment)"
    info "if booting breaks, restore it: mv ${OLD_HOOK}.superseded.* $OLD_HOOK"
else
    ok "nothing to retire"
fi

# --------------------------------------------------------------- limine conf --
step "Configuring /etc/default/limine"
LIMINE_DEFAULTS=/etc/default/limine
if [[ -f $LIMINE_DEFAULTS ]]; then
    cp -a "$LIMINE_DEFAULTS" "${LIMINE_DEFAULTS}.bak.$(date +%F)"
    if grep -qE '^\s*#?\s*MAX_SNAPSHOT_ENTRIES=' "$LIMINE_DEFAULTS"; then
        sed -i -E "s|^\s*#?\s*MAX_SNAPSHOT_ENTRIES=.*|MAX_SNAPSHOT_ENTRIES=${MAX_SNAPSHOT_ENTRIES}|" \
            "$LIMINE_DEFAULTS"
        ok "MAX_SNAPSHOT_ENTRIES=${MAX_SNAPSHOT_ENTRIES} (backup saved alongside)"
    else
        warn "no MAX_SNAPSHOT_ENTRIES key found — leaving the file as shipped"
    fi
    info "review the rest of $LIMINE_DEFAULTS yourself; it is well commented"
else
    warn "$LIMINE_DEFAULTS does not exist — the AUR package may use a different path"
fi

# ------------------------------------------------------------ snapper tuning --
step "Tuning snapper retention"
for cfg in root home; do
    [[ -f /etc/snapper/configs/$cfg ]] || continue
    snapper -c "$cfg" set-config \
        NUMBER_CLEANUP=yes NUMBER_LIMIT=20 NUMBER_LIMIT_IMPORTANT=8 \
        TIMELINE_LIMIT_HOURLY=5 TIMELINE_LIMIT_DAILY=7 TIMELINE_LIMIT_WEEKLY=4 \
        TIMELINE_LIMIT_MONTHLY=2 TIMELINE_LIMIT_YEARLY=0 \
        && ok "$cfg: keeping 20 numbered (8 important) + a 5h/7d/4w/2m timeline"
done

# /home does not change during a system update; timeline snapshots of it are
# still useful, but pre/post pairs from snap-pac are not.
if [[ -f /etc/snapper/configs/home ]]; then
    ok "snap-pac will snapshot / only (its default is the 'root' config)"
fi

step "Enabling services and timers"
for unit in snapper-timeline.timer snapper-cleanup.timer \
            limine-snapper-sync.service fstrim.timer; do
    if systemctl list-unit-files "$unit" &>/dev/null && \
       [[ -n $(systemctl list-unit-files --no-legend "$unit" 2>/dev/null) ]]; then
        systemctl enable --now "$unit" &>/dev/null && ok "enabled $unit" \
            || warn "could not enable $unit"
    else
        warn "$unit not found — skipped"
    fi
done

# ------------------------------------------------- generate the boot entries --
step "Generating kernel and snapshot boot entries"

if command -v limine-mkinitcpio >/dev/null; then
    limine-mkinitcpio && ok "kernel entries written to the ESP" \
        || warn "limine-mkinitcpio reported an error"
else
    warn "limine-mkinitcpio not on PATH — regenerating the initramfs instead"
    mkinitcpio -P
fi

if command -v limine-snapper-sync >/dev/null; then
    limine-snapper-sync && ok "snapshot entries written" \
        || warn "limine-snapper-sync reported an error"
fi

# ------------------------------------------------------------------ install --
step "Installing sysupdate to /usr/local/bin"
REPO_DIR="$(dirname "$(readlink -f "$0")")"
SRC="$REPO_DIR/bin/sysupdate"
[[ -f $SRC ]] || SRC="$REPO_DIR/sysupdate"
if [[ -f $SRC ]]; then
    install -Dm755 "$SRC" /usr/local/bin/sysupdate && ok "/usr/local/bin/sysupdate"
else
    warn "sysupdate not found next to this script — copy it to /usr/local/bin yourself"
fi

# ------------------------------------------------------------------- verify --
step "Verification"
info "limine config entries:"
grep -iE '^\s*(/|//|comment|protocol)' /boot/limine.conf 2>/dev/null | head -20 | sed 's/^/      /' \
    || warn "could not read /boot/limine.conf"
echo
info "ESP usage now: $(df -h --output=used,avail /boot | tail -1)"
info "snapshots:"
snapper -c root list --columns number,date,description 2>/dev/null | tail -5 | sed 's/^/      /'

printf '\n%s==>%s %sSetup complete.%s\n\n' "$GRN" "$RST" "$BOLD" "$RST"
cat <<'NEXT'
  Next:
    1. Reboot and confirm the limine menu shows a "Snapshots" section.
       Do this BEFORE relying on it — verify the fallback works while you
       still remember what changed.
    2. From then on:   sudo sysupdate
       Unattended:     sudo sysupdate -y

  If limine does not boot after the reboot, boot an Arch ISO, mount the ESP and
  restore /etc/pacman.d/hooks/99-limine.hook.superseded.* to its old name.
NEXT
