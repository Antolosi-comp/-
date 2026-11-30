#!/usr/bin/env python3
"""Package an exact committed Godot project snapshot, excluding generated state."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
EXCLUDED = {".git", ".godot", ".import", "builds", "releases", "__pycache__"}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage", required=True, type=int, choices=range(1, 8))
    args = parser.parse_args()
    changes = subprocess.check_output(
        ["git", "status", "--porcelain", "--untracked-files=all"], cwd=ROOT
    )
    if changes:
        parser.exit(1, "Commit project changes before packaging.\n")
    dest = ROOT / "releases" / f"gta6_godot_stage_{args.stage}.zip"
    dest.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as directory:
        snapshot = Path(directory) / "snapshot.zip"
        output = Path(directory) / "output.zip"
        subprocess.run(["git", "archive", "--format=zip", "-o", str(snapshot), "HEAD"], cwd=ROOT, check=True)
        with zipfile.ZipFile(snapshot) as src, zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as dst:
            for item in src.infolist():
                if not item.is_dir() and not EXCLUDED.intersection(Path(item.filename).parts):
                    dst.writestr(item.filename, src.read(item))
        with zipfile.ZipFile(output) as archive:
            if "project.godot" not in archive.namelist() or archive.testzip() is not None:
                parser.exit(1, "Archive validation failed.\n")
        os.replace(output, dest)
    print(dest)


if __name__ == "__main__":
    main()
