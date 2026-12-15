"""
Builds the speech bubble and the Zeus tag texture of the babel_feedback addon.

Both are white on a transparent background, so drawIcon3D can tint it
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

# Zeus tag: a plate without a tail. Its middle is a little above the middle of the texture, where the text of the
# speech bubble sits too, so both use the same text size and offset. Opaque frame, slightly transparent fill
TAG_SIZE = (256, 256)
TAG_BODY = (9, 44, 247, 190)
TAG_RADIUS = 24
TAG_FRAME = 10
TAG_FILL_ALPHA = 200

OUTPUT_DIR = Path("addons/babel_feedback/data")


def scaled(values):
    return [v * SCALE for v in values]


def draw_bubble():
    big = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (255, 255, 255, 0))
    draw = ImageDraw.Draw(big)
    white = (255, 255, 255, 255)

    draw.rounded_rectangle(scaled(BODY), radius=BODY_RADIUS * SCALE, fill=white)
    draw.polygon([tuple(scaled(point)) for point in TAIL], fill=white)

    return big.resize((SIZE, SIZE), Image.LANCZOS)


def draw_tag():
    big = Image.new("RGBA", tuple(scaled(TAG_SIZE)), (255, 255, 255, 0))
    draw = ImageDraw.Draw(big)
    draw.rounded_rectangle(
        scaled(TAG_BODY), radius=TAG_RADIUS * SCALE, fill=(255, 255, 255, TAG_FILL_ALPHA),
        outline=(255, 255, 255, 255), width=TAG_FRAME * SCALE)

    return big.resize(TAG_SIZE, Image.LANCZOS)


def main():
    if not Path(".hemtt/project.toml").exists():
        sys.exit("Run this from the repository root.")

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmp:
        for name, image in [("bubble_ca", draw_bubble()), ("tag_ca", draw_tag())]:
            png = Path(tmp) / f"{name}.png"
            output = OUTPUT_DIR / f"{name}.paa"
            image.save(png)
            # HEMTT does not overwrite
            output.unlink(missing_ok=True)
            subprocess.run(["hemtt", "utils", "paa", "convert", str(png), str(output)], check=True)
            print(f"Created {output}")


if __name__ == "__main__":
    main()
