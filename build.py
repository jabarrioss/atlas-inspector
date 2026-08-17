#!/usr/bin/env python3
"""build.py -- package the project as a .love file (and an .exe on Windows).

Cross-platform: works on Windows, macOS, and Linux. Uses only the Python
standard library (zipfile, pathlib, shutil).

Output:
    Windows:    build/<Name>-<Version>.love
                +  <Name>-<Version>.exe (fused with love.exe)
                +  LÖVE runtime DLLs and license.txt copied from the local
                   LÖVE install so the .exe runs on a machine without
                   LÖVE installed
    macOS/Linux: build/<Name>-<Version>.love
                 (users install LÖVE separately; see docs/DEPLOYMENT.md)

Excludes dev/runtime artifacts: .git/, storage/, tests/, docs/, build/,
the build script itself, and any *.love / *.exe / love_*.log files.

Run:
    python build.py            # build with whatever's available
    python build.py --help     # show options
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import sys
import zipfile
from pathlib import Path

GAME_DIR = Path(__file__).resolve().parent
BUILD_DIR = GAME_DIR / "build"

GAME_NAME = "1BitGridTactics"

# Top-level entries to skip. Everything inside these dirs is also skipped.
EXCLUDE_DIRS = {".git", "storage", "tests", "docs", "build"}
# File-name glob patterns to skip (matched against basename).
EXCLUDE_FILE_PATTERNS = ("*.love", "*.exe", "love_*.log")
# Files at the project root that don't belong in a shipped game.
EXCLUDE_ROOT_FILES = {"build.py", ".gitignore"}

# Runtime files that must ship alongside the fused .exe so it runs on a
# machine without LÖVE installed. Source: love2d.org/wiki/Game_Distribution.
# The 32-bit and 64-bit OpenAL32.dll share a name but have different
# contents; we always copy from the same directory as love.exe, where the
# matching DLL lives in a standard LÖVE install. license.txt is required
# by LÖVE's zlib license terms.
RUNTIME_FILES = (
    "SDL2.dll",
    "OpenAL32.dll",
    "love.dll",
    "lua51.dll",
    "mpg123.dll",
    "msvcp120.dll",
    "msvcr120.dll",
    "license.txt",
)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def log(msg: str) -> None:
    print(f"[build.py] {msg}", flush=True)


def fail(msg: str) -> None:
    print(f"[build.py] ERROR: {msg}", file=sys.stderr, flush=True)
    sys.exit(1)


def parse_version() -> str:
    """Read `version = "X.Y.Z"` out of config/game.lua so we don't duplicate it."""
    cfg = GAME_DIR / "config" / "game.lua"
    if not cfg.is_file():
        return "0.0.0"
    # Lua syntax:    version = "0.1.0",
    # The trailing comma and the surrounding comment lines mean a naive
    # split-on-`=` keeps the comma. A regex pulls just the quoted string.
    for line in cfg.read_text(encoding="utf-8").splitlines():
        m = re.search(r'version\s*=\s*["\']([^"\']+)["\']', line)
        if m:
            return m.group(1)
    return "0.0.0"


def find_love_dir() -> Path | None:
    """Locate the LÖVE install directory on Windows.

    Returns the directory containing love.exe, or None on other platforms
    or if no install is found in standard locations.
    """
    if sys.platform != "win32":
        return None
    candidates = [
        Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "LOVE",
        Path(os.environ.get("ProgramW6432", r"C:\Program Files")) / "LOVE",
        Path(os.environ.get("LocalAppData", "")) / "Programs" / "LOVE",
    ]
    for c in candidates:
        if c.is_dir() and (c / "love.exe").is_file():
            return c
    return None


def find_love_exe() -> Path | None:
    """Locate love.exe on Windows. Returns None on other platforms or if not found."""
    d = find_love_dir()
    return d / "love.exe" if d else None


def collect_files() -> list[Path]:
    """Return every project file we want to include, as paths relative to GAME_DIR.

    Walks the project top-down, pruning EXCLUDE_DIRS as we go so the walker
    doesn't waste time on storage/, tests/, etc.
    """
    out: list[Path] = []
    # Top-level first, then recurse. We sort at every level for deterministic
    # ZIP ordering (helps reproducibility and diffs).
    for entry in sorted(GAME_DIR.iterdir()):
        if entry.name in EXCLUDE_DIRS:
            continue
        if entry.is_file():
            if entry.name in EXCLUDE_ROOT_FILES:
                continue
            if any(entry.match(pat) for pat in EXCLUDE_FILE_PATTERNS):
                continue
            out.append(entry)
        elif entry.is_dir():
            for root, dirs, files in os.walk(entry):
                # Prune excluded subdirs in-place so os.walk skips them.
                dirs[:] = sorted(d for d in dirs if d not in EXCLUDE_DIRS)
                for name in sorted(files):
                    p = Path(root) / name
                    if any(p.match(pat) for pat in EXCLUDE_FILE_PATTERNS):
                        continue
                    out.append(p)
    return out


def build_love(love_path: Path) -> int:
    """Zip the project into a .love (a standard ZIP with main.lua at the root)."""
    files = collect_files()
    if not files:
        fail("No files matched the include filter; refusing to build an empty .love.")

    BUILD_DIR.mkdir(exist_ok=True)
    log(f"Writing {love_path.name} ({len(files)} files)...")
    with zipfile.ZipFile(love_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for f in files:
            # Use forward slashes inside the ZIP. LÖVE on every platform
            # accepts them, and it makes the archive portable.
            arcname = f.relative_to(GAME_DIR).as_posix()
            zf.write(f, arcname)
    size = love_path.stat().st_size
    log(f"  done. {size:,} bytes.")
    return len(files)


def fuse_exe(love_path: Path, exe_path: Path, love_exe: Path) -> None:
    """Concatenate love.exe + .love into a single self-contained .exe.

    LÖVE's loader scans the binary for the appended ZIP signature at
    startup, so the result runs without a separate LÖVE install.
    """
    log(f"Fusing with {love_exe}...")
    with open(love_exe, "rb") as src, open(love_path, "rb") as mid, open(exe_path, "wb") as dst:
        shutil.copyfileobj(src, dst)
        shutil.copyfileobj(mid, dst)
    log(f"  done. {exe_path.stat().st_size:,} bytes.")


def copy_runtime_files(love_dir: Path, build_dir: Path) -> int:
    """Copy the LÖVE runtime DLLs and license.txt into the build directory.

    Returns the number of files copied. Missing files are reported but
    don't fail the build — the .love / .exe is still produced.
    """
    copied = 0
    for name in RUNTIME_FILES:
        src = love_dir / name
        dst = build_dir / name
        if not src.is_file():
            log(f"  skip (not found in LÖVE install): {name}")
            continue
        shutil.copy2(src, dst)
        log(f"  copied: {name}")
        copied += 1
    return copied


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--love-only", action="store_true",
                        help="Skip the Windows fuse step; only produce the .love.")
    parser.add_argument("--fuse-only", action="store_true",
                        help="Skip the .love step; expect an existing .love and just fuse it.")
    args = parser.parse_args()

    version = parse_version()
    log(f"{GAME_NAME} v{version}")
    log(f"Project: {GAME_DIR}")
    log(f"Output:  {BUILD_DIR}")

    love_path = BUILD_DIR / f"{GAME_NAME}-{version}.love"
    exe_path  = BUILD_DIR / f"{GAME_NAME}-{version}.exe"

    if not args.fuse_only:
        build_love(love_path)
    elif not love_path.is_file():
        fail(f"--fuse-only requested but {love_path} doesn't exist yet. Build the .love first.")

    love_exe = find_love_exe()
    if args.love_only:
        log("--love-only set; skipping fuse step.")
    elif sys.platform == "win32":
        if love_exe:
            fuse_exe(love_path, exe_path, love_exe)
            log("Copying LÖVE runtime files (DLLs + license.txt)...")
            n = copy_runtime_files(love_exe.parent, BUILD_DIR)
            if n == 0:
                log("  WARNING: no runtime files found; the fused .exe will")
                log("  likely fail to run on a machine without LÖVE installed.")
            log(f"Done. Test it with: \"{exe_path}\"")
        else:
            log("love.exe not found in standard locations; skipped fuse step.")
            log("Install Love2D 11.x from https://love2d.org/ to produce a .exe.")
            log(f"Test the .love with: love \"{love_path}\"")
    else:
        log(f"Done. Test it with: love {love_path}")
        log("(Fuse step is Windows-only; on macOS/Linux, users install love separately.)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
