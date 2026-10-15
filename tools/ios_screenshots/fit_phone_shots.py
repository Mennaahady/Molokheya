"""Turn real iPhone screenshots into the size App Store Connect accepts.

Phone screenshots come out at the phone's own pixel size (1170x2532 or
1179x2556 on most recent iPhones), and App Store Connect rejects those with
"size is incorrect". The 6.9-inch slot takes 1290x2796, and every smaller
phone is scaled from it, so one set covers the lot.

The shapes are almost identical (0.4621 and 0.4613 against 0.4614), so this
scales the image to fill 1290x2796 and trims the one or two pixel rows that
overhang. Nothing is stretched visibly. Transparency is removed, because
Apple rejects images with an alpha channel.

    python fit_phone_shots.py IN_DIR [OUT_DIR] [--size WIDTHxHEIGHT]

IN_DIR holds the originals as they came off the phone. OUT_DIR defaults to
IN_DIR/ready for the default size and IN_DIR/ready-WIDTHxHEIGHT for any
other. Originals are never modified. Pillow is the only dependency.

App Store Connect has a separate slot per display size, and each accepts
only its own pixel sizes (checked 2026-10-15):

    6.9"        1290x2796  (default)  or  1320x2868
    6.1"/6.3"   1179x2556             or  1206x2622
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

DEFAULT_TARGET = (1290, 2796)
EXTENSIONS = {".png", ".jpg", ".jpeg", ".heic"}

try:  # iPhone photos are HEIC by default when sent as a file
    from pillow_heif import register_heif_opener  # type: ignore

    register_heif_opener()
except Exception:  # pragma: no cover - optional
    pass


def fit(image: Image.Image, target: tuple[int, int] = DEFAULT_TARGET) -> Image.Image:
    """Scale to cover target, then centre-crop the overhang."""
    if image.mode in ("RGBA", "LA") or (image.mode == "P" and "transparency" in image.info):
        flat = Image.new("RGB", image.size, (255, 255, 255))
        flat.paste(image.convert("RGBA"), mask=image.convert("RGBA").getchannel("A"))
        image = flat
    else:
        image = image.convert("RGB")

    w, h = image.size
    scale = max(target[0] / w, target[1] / h)
    scaled = image.resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    left = (scaled.width - target[0]) // 2
    top = (scaled.height - target[1]) // 2
    return scaled.crop((left, top, left + target[0], top + target[1]))


def parse_size(text: str) -> tuple[int, int]:
    w, h = text.lower().split("x")
    return int(w), int(h)


def main(argv: list[str]) -> int:
    target = DEFAULT_TARGET
    if "--size" in argv:
        i = argv.index("--size")
        target = parse_size(argv[i + 1])
        del argv[i : i + 2]
    if not argv:
        print(__doc__)
        return 2
    src = Path(argv[0])
    suffix = "ready" if target == DEFAULT_TARGET else f"ready-{target[0]}x{target[1]}"
    out = Path(argv[1]) if len(argv) > 1 else src / suffix
    if not src.is_dir():
        print(f"Not a folder: {src}")
        return 1
    out.mkdir(parents=True, exist_ok=True)

    files = sorted(p for p in src.iterdir() if p.suffix.lower() in EXTENSIONS)
    if not files:
        print(f"No images found in {src}")
        return 1

    for path in files:
        with Image.open(path) as im:
            before = im.size
            if im.height < im.width:
                print(f"  {path.name:30} skipped: landscape ({before[0]}x{before[1]})")
                continue
            result = fit(im, target)
        destination = out / f"{path.stem}.png"
        result.save(destination, "PNG", optimize=True)
        shape = before[0] / before[1]
        note = "" if abs(shape - target[0] / target[1]) < 0.01 else "  (unusual shape, check it)"
        print(f"  {path.name:30} {before[0]}x{before[1]} -> {target[0]}x{target[1]}{note}")
    print(f"\nWritten to {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
