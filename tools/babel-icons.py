"""
Builds the speech bubble texture of the babel_feedback addon.

The bubble is white on a transparent background, so drawIcon3D can tint it
with any color. The language abbreviation is drawn over it at runtime.

Needs Pillow (pip install pillow) and HEMTT (PNG -> PAA).

Usage, from the repository root:
    python tools/babel-icons.py
"""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 256          # final texture size, power of two
SCALE = 4           # supersampling for smooth edges

# shape in final pixels
BODY = (8, 16, 248, 192)        # left, top, right, bottom
BODY_RADIUS = 56
TAIL = [(84, 186), (140, 186), (64, 246)]

OUTPUT = Path("addons/babel_feedback/data/bubble_ca.paa")


def scaled(values):
    return [v * SCALE for v in values]


def draw_bubble():
    big = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (255, 255, 255, 0))
    draw = ImageDraw.Draw(big)
    white = (255, 255, 255, 255)

    draw.rounded_rectangle(scaled(BODY), radius=BODY_RADIUS * SCALE, fill=white)
    draw.polygon([tuple(scaled(point)) for point in TAIL], fill=white)

    return big.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    if not Path(".hemtt/project.toml").exists():
        sys.exit("Run this from the repository root.")

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmp:
        png = Path(tmp) / "bubble_ca.png"
        draw_bubble().save(png)
        subprocess.run(["hemtt", "utils", "paa", "convert", str(png), str(OUTPUT)], check=True)

    print(f"Created {OUTPUT}")


if __name__ == "__main__":
    main()
