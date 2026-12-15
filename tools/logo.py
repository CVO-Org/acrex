"""Draws the mod's logo, a radio display, and writes every version of it.

    python tools/logo.py

Needs Pillow, and hemtt on the PATH for the .paa files.

img/acrex_logo_ca.paa        128x128    main menu, backlight off
img/acrex_logo_over_ca.paa   128x128    main menu with the mouse over it, backlight on
img/acrex_logo_small_ca.paa  64x64      next to the mod's items
img/acrex_logo_large_ca.paa  512x512    overview picture
img/acrex_banner_co.paa      2048x1024  expansions menu
.steam/preview.png           512x512    Workshop page
.steam/dev/preview.png       512x512    Workshop page of the dev build, amber
"""
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SS = 4  # drawn this much larger, then scaled down
# 5x7 pixel font, only the letters used
G = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "N": ["10001", "11001", "10101", "10101", "10011", "10001", "10001"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
}
# screen top, screen bottom, lit pixel
OFF = ((126, 138, 98), (104, 116, 80), (30, 36, 24))
ON = ((206, 236, 110), (164, 204, 70), (22, 32, 14))
DEV = ((255, 196, 84), (236, 148, 36), (44, 24, 8))


def put(px, word, x, y, sx=1, sy=1):
    for ch in word:
        for r, line in enumerate(G[ch]):
            for c, v in enumerate(line):
                if v == "1":
                    for i in range(sx):
                        for j in range(sy):
                            px.add((x + c * sx + i, y + r * sy + j))
        x += 6 * sx


def width(word, sx=1):
    return (len(word) * 6 - 1) * sx


def status(px, cols, y):
    """Signal bars on the left, battery on the right, 7 rows high."""
    x0 = 4
    for i, h in enumerate((1, 3, 5, 7)):
        for r in range(h):
            px.update({(x0 + i * 3, y + 6 - r), (x0 + i * 3 + 1, y + 6 - r)})
    bx = cols - 4 - 12
    for x in range(11):
        px.update({(bx + x, y + 1), (bx + x, y + 6)})
    for r in range(1, 7):
        px.update({(bx, y + r), (bx + 10, y + r)})
    px.update({(bx + 11, y + 3), (bx + 11, y + 4)})
    for x in (2, 3, 5, 6):
        for r in (3, 4):
            px.add((bx + x, y + r))


def device(w, h, pad, bezel, cell, cols, rows, px, state, radius=56, gap=0.10):
    """Radio front: housing, recessed bezel, LCD with cols x rows pixels."""
    top, bot, ink = state
    W, H = w * SS, h * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    S = lambda v: int(round(v * SS))
    sw, sh = cols * cell, rows * cell
    sx, sy = (w - sw) / 2, (h - sh) / 2
    d.rounded_rectangle([S(pad), S(pad), S(w - pad) - 1, S(h - pad) - 1], radius=S(radius), fill=(72, 78, 64, 255))
    e = max(3, pad * 0.6)
    d.rounded_rectangle([S(pad + e), S(pad + e), S(w - pad - e) - 1, S(h - pad - e) - 1], radius=S(radius - e), fill=(44, 48, 40, 255))
    d.rounded_rectangle([S(sx - bezel), S(sy - bezel), S(sx + sw + bezel), S(sy + sh + bezel)], radius=S(bezel * 1.6), fill=(18, 20, 16, 255))
    # LCD: gradient, faint unlit pixels, lit pixels with a soft shadow
    lcd = Image.new("RGBA", (S(sw), S(sh)))
    ld = ImageDraw.Draw(lcd)
    for y in range(S(sh)):
        t = y / S(sh)
        ld.line([(0, y), (S(sw), y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bot)) + (255,))
    ghost = Image.new("RGBA", lcd.size, (0, 0, 0, 0))
    lit = Image.new("RGBA", lcd.size, (0, 0, 0, 0))
    gd, td = ImageDraw.Draw(ghost), ImageDraw.Draw(lit)
    g = cell * gap
    for c in range(cols):
        for r in range(rows):
            box = [S(c * cell + g), S(r * cell + g), S((c + 1) * cell - g) - 1, S((r + 1) * cell - g) - 1]
            if (c, r) in px:
                td.rectangle(box, fill=ink + (255,))
            else:
                gd.rectangle(box, fill=ink + (14,))
    lcd.alpha_composite(ghost)
    shadow = Image.new("RGBA", lcd.size, (0, 0, 0, 0))
    shadow.paste(Image.new("RGBA", lcd.size, ink + (70,)), (S(cell * 0.3), S(cell * 0.3)), lit.getchannel("A").point(lambda a: 70 if a else 0))
    lcd.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(S(cell * 0.12))))
    lcd.alpha_composite(lit)
    mask = Image.new("L", lcd.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, lcd.size[0] - 1, lcd.size[1] - 1], radius=S(min(10, cell)), fill=255)
    if state is not OFF:  # backlight spills onto the bezel
        glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(glow).rounded_rectangle([S(sx), S(sy), S(sx + sw), S(sy + sh)], radius=S(10), fill=top + (170,))
        im.alpha_composite(Image.composite(glow.filter(ImageFilter.GaussianBlur(S(9))), Image.new("RGBA", im.size), im.getchannel("A")))
    im.paste(lcd, (S(sx), S(sy)), mask)
    return im.resize((w, h), Image.LANCZOS)


def main_logo(state):
    cols, rows, px = 55, 52, set()
    status(px, cols, 4)
    if state is DEV:
        put(px, "DEV", 19, 4)
    put(px, "ACRE", (cols - width("ACRE", 2)) // 2, 16, 2, 3)
    put(px, "EXTENDED", (cols - width("EXTENDED")) // 2, 41)
    return device(512, 512, 12, 14, 7, cols, rows, px, state)


def small_logo(state):
    px = set()
    put(px, "AX", 1, 2)
    return device(512, 512, 8, 12, 32, 13, 11, px, state, radius=72, gap=0.04)


def banner(state):
    cols, rows, px = 154, 64, set()
    status(px, cols, 3)
    put(px, "ACRE", (cols - width("ACRE", 4)) // 2, 13, 4, 4)
    put(px, "EXTENDED", (cols - width("EXTENDED", 2)) // 2, 46, 2, 2)
    return device(2048, 1024, 28, 32, 12, cols, rows, px, state, radius=112)


def flat(im):
    """On a solid background: for pictures shown without transparency."""
    bg = Image.new("RGBA", im.size, (18, 20, 16, 255))
    bg.alpha_composite(im)
    return bg.convert("RGB")


def paa(im, name):
    with tempfile.TemporaryDirectory() as tmp:
        png = Path(tmp) / "logo.png"
        im.save(png)
        dest = ROOT / "img" / f"{name}.paa"
        dest.unlink(missing_ok=True)
        subprocess.run(["hemtt", "utils", "paa", "convert", str(png), str(dest)], check=True)


def main():
    off, on = main_logo(OFF), main_logo(ON)
    paa(off.resize((128, 128), Image.LANCZOS), "acrex_logo_ca")
    paa(on.resize((128, 128), Image.LANCZOS), "acrex_logo_over_ca")
    paa(small_logo(ON).resize((64, 64), Image.LANCZOS), "acrex_logo_small_ca")
    paa(on, "acrex_logo_large_ca")
    paa(flat(banner(ON)), "acrex_banner_co")
    flat(on).save(ROOT / ".steam" / "preview.png", optimize=True)
    flat(main_logo(DEV)).save(ROOT / ".steam" / "dev" / "preview.png", optimize=True)


if __name__ == "__main__":
    main()
