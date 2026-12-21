"""Install all listed files and remember exactly which links we own."""
import argparse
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
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
MONITORS = HOME / ".config/hypr/monitors.lua"


def links():
    for line in (ROOT / "scripts/links.txt").read_text().splitlines():
        if not line or line.startswith("#"):
            continue
        source, dest = line.split()
        if dest.startswith("DATA/"):
            path = DATA / dest[5:]
        else:
            path = HOME / dest
        yield path, ROOT / source


def matches(path, source):
    return path.is_symlink() and path.readlink() == source


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", nargs="?", default="install",
                        choices=["install", "diff", "uninstall"])
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    dry = args.dry_run or args.action == "diff"
    owned = json.loads(STATE.read_text()) if STATE.exists() else {}
    desired = {} if args.action == "uninstall" else dict(links())
    for source in desired.values():
        if not source.exists():
            sys.exit(f"Missing source: {source}")
    conflicts = [path for path, source in desired.items()
                 if os.path.lexists(path) and not matches(path, source)]
    for path in conflicts:
        print("Conflict", path)
    if conflicts and not dry:
        sys.exit("Resolve conflicting paths before installing.")
    created = removed = 0
    for path, source in desired.items():
        if path not in conflicts and not matches(path, source):
            print("Would create" if dry else "Create", path)
            created += 1
            if not dry:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.symlink_to(source)
        owned[str(path)] = str(source)

    for name, source in list(owned.items()):
        path = Path(name)
        if path not in desired:
            # Older ownership records stored [group, source].
            if isinstance(source, list):
                source = source[1]
            if matches(path, Path(source)):
                print("Would remove" if dry else "Remove", path)
                removed += 1
                if not dry:
                    path.unlink()
            del owned[name]
    if not dry:
        STATE.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(mode="w", dir=STATE.parent, delete=False) as tmp:
            json.dump(owned, tmp, indent=2, sort_keys=True)
        os.replace(tmp.name, STATE)
    unchanged = len(desired) - created - len(conflicts)
    label = "Symlinks (preview)" if dry else "Symlinks"
    summary = f"{label}: {unchanged} unchanged, {created} created, {removed} removed"
    if conflicts:
        summary += f", {len(conflicts)} conflicting"
    print(summary, flush=True)
    if args.action == "uninstall":
        return
    if not os.path.lexists(MONITORS):
        print("Seed", MONITORS)
        if not dry:
            shutil.copyfile(ROOT / "config/hypr/monitors.example.lua", MONITORS)
    print("Configure Blueman tray")
    if not dry:
        subprocess.run(["bash", ROOT / "scripts/blueman.sh"], check=True)
    print("Generate all themes", flush=True)
    if not dry:
        subprocess.run(["bash", ROOT / "config/theme/apply.sh"], check=True)


if __name__ == "__main__":
    sys.exit(main())
