"""Draws the Hex app icon: a red rounded hexagon with a white mic on graphite.

Writes App/Assets.xcassets/AppIcon.appiconset/AppIcon.png (1024x1024, RGB, no alpha).
Needs Pillow:  python -m pip install pillow
Run from the repo root:  python scripts/make_app_icon.py
"""

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 4  # supersample, then downscale for clean edges
GRAPHITE = (27, 27, 30)  # HexPalette.surface (dark)
RED = (217, 45, 32)  # HexPalette.record (light)
WHITE = (255, 255, 255)

OUT = Path("App/Assets.xcassets/AppIcon.appiconset/AppIcon.png")


def rounded_hexagon(cx, cy, radius, corner_fraction):
    """Pointy-top hexagon with arc corners, as a polygon point list."""
    corner = radius * corner_fraction
    inset = corner / math.sin(math.radians(60))  # vertex to corner-circle center
    points = []
    for i in range(6):
        vertex_angle = math.radians(i * 60 - 90)
        ccx = cx + (radius - inset) * math.cos(vertex_angle)
        ccy = cy + (radius - inset) * math.sin(vertex_angle)
        for step in range(25):
            a = vertex_angle + math.radians(-30 + 60 * step / 24)
            points.append((ccx + corner * math.cos(a), ccy + corner * math.sin(a)))
    return points


def main():
    s = SIZE * SCALE
    img = Image.new("RGB", (s, s), GRAPHITE)
    draw = ImageDraw.Draw(img)

    c = s / 2
    hex_radius = s * 0.34
    draw.polygon(rounded_hexagon(c, c, hex_radius, 0.16), fill=RED)

    # Mic: capsule body, cradle arc, stem, base. Proportions follow SF "mic.fill".
    body_w, body_h = s * 0.105, s * 0.20
    body_top = c - s * 0.155
    draw.rounded_rectangle(
        (c - body_w / 2, body_top, c + body_w / 2, body_top + body_h),
        radius=body_w / 2,
        fill=WHITE,
    )
    stroke = int(s * 0.026)
    cradle_r = s * 0.095
    cradle_cy = body_top + body_h - body_w / 2
    draw.arc(
        (c - cradle_r, cradle_cy - cradle_r, c + cradle_r, cradle_cy + cradle_r),
        start=0,
        end=180,
        fill=WHITE,
        width=stroke,
    )
    stem_top = cradle_cy + cradle_r - stroke / 2
    stem_bottom = stem_top + s * 0.06
    draw.rectangle((c - stroke / 2, stem_top, c + stroke / 2, stem_bottom), fill=WHITE)
    base_w = s * 0.12
    draw.rounded_rectangle(
        (c - base_w / 2, stem_bottom - stroke / 2, c + base_w / 2, stem_bottom + stroke / 2),
        radius=stroke / 2,
        fill=WHITE,
    )

    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT, "PNG", optimize=True)
    print(f"wrote {OUT} {img.size} {img.mode}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
