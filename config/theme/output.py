"""Update theme files by atomic replacement."""
from pathlib import Path
import os
import sys
import tempfile


def main():
    path = Path(sys.argv[1])
    if path.is_symlink():
        sys.exit(f"Refusing to replace symlink: {path}")
    old = path.read_text() if path.exists() else ""
    data = sys.stdin.read()
    home = Path.home()
    label = f"~/{path.relative_to(home)}" if path.is_relative_to(home) else str(path)
    if old == data:
        print(f"  {label:<54} unchanged")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, mode="w", delete=False) as tmp:
        tmp.write(data)
    try:
        if path.exists():
            os.chmod(tmp.name, path.stat().st_mode & 0o777)
        os.replace(tmp.name, path)
        print(f"  {label:<54} updated")
    finally:
        Path(tmp.name).unlink(missing_ok=True)


if __name__ == "__main__":
    main()
