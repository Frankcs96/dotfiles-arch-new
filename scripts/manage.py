"""Install explicitly selected files and remember exactly which links we own."""
import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
HOME = Path.home()
STATE = HOME / ".local/state/dotfiles/links.json"
BACKUP = HOME / ".dotfiles-backup" / datetime.now().strftime("%Y%m%d-%H%M%S-%f")
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
MONITORS = HOME / ".config/hypr/monitors.lua"
THEMES = {
    "hypr": ["hyprland", "hyprlock"], "home": ["zsh"], "bin": [],
    "quickshell": ["quickshell"], "ghostty": ["ghostty"], "nvim": ["nvim"],
    "theme": [],
}


def settings(selected):
    outputs = {
        "hypr": ["hypr/colors.lua", "hypr/hyprlock.conf", "hypr/monitors.lua"],
        "quickshell": ["quickshell/Theme.qml"],
        "home": ["zsh/colors.zsh"],
        "ghostty": ["ghostty/themes/phosphor"],
        "theme": ["fastfetch/config.jsonc", "kdeglobals", "gtk-3.0/settings.ini",
                  "gtk-4.0/settings.ini", "gtk-3.0/gtk.css", "gtk-4.0/gtk.css"],
    }
    for group in selected:
        for name in outputs.get(group, []):
            yield HOME / ".config" / name
    if "theme" in selected:
        yield DATA / "phosphor/brave-theme/manifest.json"
        yield HOME / ".local/share/color-schemes/Phosphor.colors"
    if "nvim" in selected:
        yield DATA / "nvim/site/lua/phosphor/palette.lua"


def links():
    for line in (ROOT / "scripts/links.txt").read_text().splitlines():
        if not line or line.startswith("#"):
            continue
        group, source, dest = line.split()
        if dest.startswith("DATA/"):
            path = DATA / dest[5:]
        else:
            path = HOME / dest
        yield group, ROOT / source, path


def backup(path, *, copy=False):
    relative = path.relative_to(HOME) if path.is_relative_to(HOME) else Path("data") / path.relative_to(DATA)
    dest = BACKUP / relative
    dest.parent.mkdir(parents=True, exist_ok=True)
    if copy:
        if path.is_dir():
            shutil.copytree(path, dest, symlinks=True)
        else:
            shutil.copy2(path, dest)
    else:
        shutil.move(path, dest)
    print("Saved", dest)


def matches(path, source):
    return path.is_symlink() and path.readlink() == source


def doctor(selected):
    problems = []
    for group, source, path in links():
        if group in selected and (not matches(path, source) or not path.exists()):
            problems.append(f"Check link {path} -> {source}")
    for manifest in ("official", "aur"):
        packages = (ROOT / f"packages/{manifest}.txt").read_text().split()
        result = subprocess.run(["pacman", "-T", *packages], capture_output=True, text=True)
        if result.returncode:
            problems.append(result.stderr.strip() or "Missing packages: " + " ".join(result.stdout.split()))
    for path in settings(selected):
        if not path.is_file():
            problems.append(f"Missing {path}")
    if "theme" in selected and shutil.which("fc-match"):
        fonts = subprocess.check_output(
            ["bash", "-c", 'source "$1"; echo "$mono_font"; echo "$font"',
             "doctor", ROOT / "config/theme/phosphor.conf"], text=True)
        for family in fonts.splitlines():
            match = subprocess.check_output(["fc-match", "-f", "%{family}", family], text=True)
            if family not in match:
                problems.append(f"Font {family} resolves to {match}")
    if "quickshell" in selected and shutil.which("pgrep"):
        if subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "dunst|mako"], stdout=subprocess.DEVNULL).returncode == 0:
            problems.append("Another notification daemon is running alongside the configured Quickshell service")
    for problem in problems:
        print(problem)
    print(f"{len(problems)} issue(s)")
    return bool(problems)


def main():
    manifest = list(links())
    groups = set(THEMES) | {group for group, _, _ in manifest}
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", nargs="?", default="install",
                        choices=["install", "diff", "doctor", "backup", "uninstall"])
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--only", choices=sorted(groups))
    parser.add_argument("--links-only", action="store_true", help="skip theme and desktop settings")
    args = parser.parse_args()
    selected = {args.only} if args.only else groups
    if args.action == "doctor":
        return doctor(selected)
    dry = args.dry_run or args.action == "diff"
    owned = json.loads(STATE.read_text()) if STATE.exists() else {}
    desired = {path: (group, source) for group, source, path in manifest if group in selected}
    if args.action == "backup":
        for path in [*desired, *settings(selected)]:
            if path.exists():
                print("Copy", path)
                if not dry:
                    backup(path, copy=True)
        return
    if not args.only:
        # Clean up owned links even after the last row for a group is removed.
        selected.update(group for group, _ in owned.values())
    if args.action == "uninstall":
        desired.clear()
    for group, source in desired.values():
        if not source.exists():
            sys.exit(f"Missing source: {source}")
    for path, (group, source) in desired.items():
        if not matches(path, source):
            if path.exists() or path.is_symlink():
                print("Back up", path)
                if not dry:
                    backup(path)
            print("Link", path, "->", source)
            if not dry:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.symlink_to(source)
        owned[str(path)] = [group, str(source)]

    for name, (group, source) in list(owned.items()):
        path = Path(name)
        if group in selected and path not in desired:
            if matches(path, Path(source)):
                print("Unlink", path)
                if not dry:
                    path.unlink()
            del owned[name]
    if not dry:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(mode="w", dir=STATE.parent, delete=False) as tmp:
            json.dump(owned, tmp, indent=2, sort_keys=True)
        os.replace(tmp.name, STATE)
    if args.action == "uninstall":
        return
    if "hypr" in selected and not os.path.lexists(MONITORS):
        print("Seed", MONITORS)
        if not dry:
            shutil.copyfile(ROOT / "config/hypr/monitors.example.lua", MONITORS)
    if args.links_only:
        return
    if "quickshell" in selected:
        print("Configure Blueman tray")
        if not dry:
            subprocess.run(["bash", ROOT / "scripts/blueman.sh"], check=True)
    if args.only in (None, "theme") or THEMES.get(args.only):
        targets = THEMES.get(args.only, [])
        print("Generate theme", *targets or ["all"], flush=True)
        if not dry:
            subprocess.run(["bash", ROOT / "config/theme/apply.sh", *targets], check=True)


if __name__ == "__main__":
    sys.exit(main())
