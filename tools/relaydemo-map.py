"""Draws the signal map of an unattended relay demo run (tools\\relaydemo.ps1) from the game's RPT.

Reads the [relaydemo] lines (meta, tx, relay, h = terrain heights every 100 m, cell = one map square) and writes
one PNG with three panels - direct, with relays, gain by the relays - over a shaded relief, plus a summary.

    python tools/relaydemo-map.py <rpt> <out.png>
"""

import re
import sys

from PIL import Image, ImageDraw, ImageFont

PX = 1000  # panel size in pixels
LINE = re.compile(r"\[(?:relaydemo|coverage)\](\w+)\|(.*)$")


def read(rpt):
    data = {"relays": [], "h": {}, "cells": [], "done": False}
    with open(rpt, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = LINE.search(line.rstrip())
            if not m:
                continue
            kind, rest = m.group(1), m.group(2).split("|")
            if kind == "meta":
                data["world"], data["size"], data["cell"], data["radius"] = rest[0], float(rest[1]), float(rest[2]), float(rest[3])
            elif kind == "tx":
                data["tx"] = tuple(float(v) for v in rest)
            elif kind == "relay":
                data["relays"].append((int(rest[0]), rest[1], float(rest[2]), float(rest[3]), float(rest[4]), float(rest[5])))
            elif kind == "h":
                data["h"][int(rest[0])] = [float(v) for v in rest[1].split(",")]
            elif kind == "cell":
                data["cells"].append((float(rest[0]), float(rest[1]), float(rest[2]), float(rest[3]), int(rest[4])))
            elif kind == "done":
                data["done"] = True
    return data


def font(size=22):
    try:
        return ImageFont.truetype("arial.ttf", size)
    except OSError:
        return ImageFont.load_default(size=size)


def quality_color(px):
    if px < 0:  # ACRE2 gave no answer
        return (115, 115, 115)
    if px < 0.01:
        return (200, 40, 40)
    if px < 0.2:
        return (235, 140, 30)
    if px < 0.5:
        return (235, 215, 40)
    return (40, 170, 60)


def gain_color(gain):
    if gain < 0.02:
        return None
    return (20, 40, 200) if gain >= 0.25 else (100, 160, 240)


def relief(data):
    """Grey shaded relief, sea in light blue."""
    rows = data["h"]
    n = len(rows)
    img = Image.new("RGB", (n, n))
    pix = img.load()
    for j in range(n):
        for i in range(n):
            z = rows[j][i]
            if z <= 0:
                pix[i, n - 1 - j] = (190, 215, 235)
                continue
            # light from the north-west
            zw = rows[j][max(i - 1, 0)]
            zn = rows[min(j + 1, n - 1)][i]
            shade = max(0.0, min(1.0, 0.65 + ((z - zw) - (z - zn)) * 0.02))
            base = 170 + min(z, 400) / 400 * 60
            v = int(base * shade)
            pix[i, n - 1 - j] = (v, v, int(v * 0.95))
    return img.resize((PX, PX), Image.BILINEAR)


def panel(data, background, title, color_of):
    img = background.copy()
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    scale = PX / data["size"]
    half = data["cell"] / 2
    for x, y, direct, relay, via in data["cells"]:
        color = color_of(direct, relay)
        if color is None:
            continue
        draw.rectangle([(x - half) * scale, PX - (y + half) * scale, (x + half) * scale, PX - (y - half) * scale], fill=color + (120,))
    img = Image.alpha_composite(img.convert("RGBA"), overlay)
    draw = ImageDraw.Draw(img)
    fnt = font()
    for index, kind, x, y, z, mw in data["relays"]:
        cx, cy = x * scale, PX - y * scale
        draw.polygon([(cx, cy - 12), (cx - 9, cy + 8), (cx + 9, cy + 8)], fill=(0, 0, 0))
        draw.text((cx + 12, cy - 12), f"R{index} {'groß' if 'large' in kind else 'mittel'}", fill=(0, 0, 0), font=fnt)
    tx, ty = data["tx"][0] * scale, PX - data["tx"][1] * scale
    draw.ellipse([tx - 9, ty - 9, tx + 9, ty + 9], fill=(255, 255, 255), outline=(0, 0, 0), width=3)
    draw.text((tx + 12, ty - 12), "Sender", fill=(0, 0, 0), font=fnt)
    draw.rectangle([0, 0, PX, 40], fill=(255, 255, 255, 220))
    draw.text((10, 8), title, fill=(0, 0, 0), font=fnt)
    return img


def main(rpt, out):
    data = read(rpt)
    if not data["done"] or not data["cells"]:
        print("no complete measurement in the RPT (missing [relaydemo]done or cells)")
        return 1
    background = relief(data)
    panels = [
        panel(data, background, "Direkt (ohne Relais)", lambda d, r: quality_color(d)),
        panel(data, background, "Mit Relais (bester Weg)", lambda d, r: quality_color(r)),
        panel(data, background, "Gewinn durch Relais (blau)", lambda d, r: quality_color(-1) if min(d, r) < 0 else gain_color(r - d)),
    ]
    sheet = Image.new("RGB", (PX * 3 + 20, PX + 60), (255, 255, 255))
    for k, p in enumerate(panels):
        sheet.paste(p.convert("RGB"), (k * (PX + 10), 0))
    legend = ImageDraw.Draw(sheet)
    fnt = font()
    legend.text((10, PX + 15), "Qualität: grün >= 50 %  |  gelb 20-50 %  |  orange 1-20 %  |  rot kein Empfang      Gewinn: dunkelblau >= 25 Punkte, hellblau 2-25", fill=(0, 0, 0), font=fnt)
    sheet.save(out)

    cells = [c for c in data["cells"] if c[2] >= 0 and c[3] >= 0]
    unknown = len(data["cells"]) - len(cells)
    total = max(1, len(cells))
    def share(values, limit):
        return 100 * sum(1 for v in values if v >= limit) / total
    direct = [c[2] for c in cells]
    relay = [c[3] for c in cells]
    print(f"{data['world']}: {total} land squares of {data['cell']:.0f} m, transmitter at {data['tx'][0]:.0f}/{data['tx'][1]:.0f}")
    if unknown:
        print(f"  {unknown} more squares unknown: ACRE2 gave no answer")
    for limit in (0.01, 0.2, 0.5):
        print(f"  quality >= {int(limit * 100):>2} %: direct {share(direct, limit):5.1f} %  |  with relays {share(relay, limit):5.1f} %")
    for index, kind, x, y, z, mw in data["relays"]:
        used = sum(1 for c in cells if c[4] == index)
        print(f"  R{index} {kind} at {x:.0f}/{y:.0f}, antenna {z:.0f} m ASL, {mw:.0f} mW: best path for {used} squares ({100 * used / total:.1f} %)")
    print(f"picture: {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
