#!/usr/bin/env python3
"""Capture App Store screenshots at Apple's exact pixel sizes, from Windows.

There is no iOS simulator here, so these come from the Flutter web build
rendered in headless Chrome at an iPhone's logical size with a 3x device
pixel ratio. Flutter draws the same scene through the same engine on both, so
the result is representative rather than a mock-up.

Read README.md in this folder before using the output. There is a real
question about whether web captures should be what you ship to the App Store,
and it is answered there rather than hidden in a docstring.

Usage
-----
    python capture.py --setup        sign in once, in a visible browser
    python capture.py --list         show the configured shots
    python capture.py --all          capture everything
    python capture.py --only planner

The sign-in problem is solved by keeping a dedicated Chrome profile beside
this script. Molokheya gates everything behind an account, and Firebase keeps
its session in IndexedDB, which lives in that profile. Sign in once with
--setup and every later headless run is already signed in.
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Pillow is required:  python -m pip install pillow")

HERE = Path(__file__).resolve().parent
PROFILE = HERE / ".chrome-profile"
OUT = HERE / "out"

# The live web build. Point --url at http://localhost:8766 to shoot an
# unreleased local build instead.
DEFAULT_URL = "https://molokheyaapp.web.app"

CHROME_CANDIDATES = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    os.path.expandvars(r"%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe"),
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
]

# Apple currently requires the 6.9 inch iPhone set and scales it down for
# every smaller phone, so one set covers the whole range. 1290x2796 is the
# iPhone 15/16 Pro Max: 430x932 logical points at 3x. App Store Connect also
# accepts 1320x2868; either is fine, but every image in an upload must be the
# same size as the others.
DEVICE = {"name": "iphone-6.9", "css": (430, 932), "scale": 3, "px": (1290, 2796)}

# Order matters: this is the order they appear on the product page, and the
# first two are what most people ever see. Leading on cost per serving is
# deliberate; it is what makes Molokheya different from a recipe app.
SHOTS = [
    ("planner", "/#/planner", "Weekly plan with the cost per serving visible"),
    ("recipe", "/#/meal/koshari", "A recipe: ingredients, nutrition and cost"),
    ("shopping", "/#/shopping-list", "The shopping list generated from the plan"),
    ("nutrition", "/#/nutrition", "The Molokheya+ nutrition dashboard"),
    ("home-ar", "/#/home", "Home in Arabic, right to left"),
]


def find_chrome() -> str:
    for candidate in CHROME_CANDIDATES:
        if Path(candidate).exists():
            return candidate
    sys.exit("No Chrome or Edge found. Install Chrome, or edit CHROME_CANDIDATES.")


def base_flags(chrome: str) -> list[str]:
    return [
        chrome,
        f"--user-data-dir={PROFILE}",
        # Flutter web renders to a canvas via WebGL. Headless Chrome without
        # a GPU falls back to SwiftShader, which is slower but pixel-correct;
        # without these flags the canvas can come out blank.
        "--use-gl=angle",
        "--use-angle=swiftshader",
        "--enable-unsafe-swiftshader",
        "--hide-scrollbars",
        "--no-first-run",
        "--no-default-browser-check",
        "--disable-features=Translate,MediaRouter",
    ]


def setup(url: str) -> None:
    """Open a visible browser so a human can sign in once."""
    chrome = find_chrome()
    PROFILE.mkdir(exist_ok=True)
    print(f"Opening {url} in a visible window using the capture profile.")
    print()
    print("  1. Sign in with the account you want the screenshots to show.")
    print("  2. Give it a real weekly plan and a nutrition profile. Empty")
    print("     screens make a bad product page and a bad App Review.")
    print("  3. Redeem MOLOKHEYA-TEST so the Molokheya+ screens are reachable.")
    print("  4. Close the window when you are done.")
    print()
    subprocess.run(base_flags(chrome) + [f"--window-size={DEVICE['css'][0]},{DEVICE['css'][1]}", url])
    print("Profile saved. `--all` will now run signed in.")


def capture(chrome: str, url: str, name: str, settle: float) -> Path:
    OUT.mkdir(exist_ok=True)
    raw = OUT / f"{name}.raw.png"
    if raw.exists():
        raw.unlink()

    css_w, css_h = DEVICE["css"]
    cmd = base_flags(chrome) + [
        "--headless=new",
        f"--force-device-scale-factor={DEVICE['scale']}",
        f"--window-size={css_w},{css_h}",
        f"--virtual-time-budget={int(settle * 1000)}",
        f"--screenshot={raw}",
        url,
    ]
    subprocess.run(cmd, capture_output=True, timeout=180)
    if not raw.exists():
        raise RuntimeError(f"Chrome produced no image for {name} at {url}")
    return raw


def normalise(raw: Path, name: str, note: str) -> Path:
    """Force the capture to Apple's exact pixel size.

    App Store Connect rejects an upload whose dimensions are off by even one
    pixel, and Chrome's window sizing includes chrome-dependent rounding. A
    capture that is close is cropped from the top left; one that is short is
    padded with the brand green so the seam is invisible rather than white.
    """
    target_w, target_h = DEVICE["px"]
    img = Image.open(raw).convert("RGB")

    if img.size != (target_w, target_h):
        canvas = Image.new("RGB", (target_w, target_h), (30, 132, 73))  # #1E8449
        canvas.paste(img.crop((0, 0, min(img.width, target_w), min(img.height, target_h))), (0, 0))
        note_size = f"{img.size} -> {canvas.size}"
        img = canvas
    else:
        note_size = f"{img.size}"

    final = OUT / f"{DEVICE['name']}-{name}.png"
    img.save(final, "PNG")
    raw.unlink()
    print(f"  {final.name:34} {note_size:26} {note}")
    return final


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--url", default=DEFAULT_URL, help=f"app origin (default {DEFAULT_URL})")
    ap.add_argument("--setup", action="store_true", help="sign in once, visibly")
    ap.add_argument("--all", action="store_true", help="capture every configured shot")
    ap.add_argument("--only", metavar="NAME", help="capture one shot by name")
    ap.add_argument("--list", action="store_true", help="list configured shots")
    ap.add_argument("--settle", type=float, default=8.0,
                    help="seconds to let the app render before the shot (default 8)")
    args = ap.parse_args()

    if args.list:
        for name, route, note in SHOTS:
            print(f"{name:12} {route:22} {note}")
        return

    if args.setup:
        setup(args.url)
        return

    if not (args.all or args.only):
        ap.error("pass --setup, --all, --only NAME, or --list")

    if not PROFILE.exists():
        sys.exit("No capture profile yet. Run `python capture.py --setup` first, "
                 "or every shot will be of the sign-in screen.")

    wanted = [s for s in SHOTS if args.all or s[0] == args.only]
    if not wanted:
        sys.exit(f"No shot named {args.only!r}. Try --list.")

    chrome = find_chrome()
    print(f"Chrome:  {chrome}")
    print(f"Target:  {DEVICE['name']} at {DEVICE['px'][0]}x{DEVICE['px'][1]}")
    print(f"Origin:  {args.url}")
    print()

    failures = []
    for name, route, note in wanted:
        try:
            raw = capture(chrome, args.url.rstrip("/") + route, name, args.settle)
            normalise(raw, name, note)
        except Exception as exc:  # noqa: BLE001 - report and keep going
            failures.append((name, exc))
            print(f"  {name:34} FAILED: {exc}")

    print()
    if failures:
        print(f"{len(failures)} of {len(wanted)} failed.")
        sys.exit(1)
    print(f"{len(wanted)} written to {OUT}")
    print("Open every one before uploading. A blank canvas is the usual failure "
          "and it is silent.")


if __name__ == "__main__":
    main()
