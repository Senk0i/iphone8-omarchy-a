#!/usr/bin/env python3
"""Wallpaper for the halftone theme: a red halftone planet rising behind
cream comic clouds, a diagonal band and a few twinkles. 750x1334 (iPhone 8)."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from halftone import (CREAM, CREAM_DIM, INK, INK_DEEP, RED, RED_DARK, RED_DEEP,
                      Canvas, clamp, cloud_field, fbm, smooth)

W, H = 750, 1334
c = Canvas(W, H, INK)

# Night sky: sparse dust, denser toward the top.
c.stars(260, CREAM_DIM, bounds=(0, 0, W, 760), seed=11, rmax=1.3,
        density=lambda x, y: 1 - y / 760)
for (x, y, s) in [(92, 118, 9), (612, 84, 7), (676, 300, 5), (210, 412, 6), (448, 196, 4)]:
    c.sparkle(x, y, s, CREAM)

# The planet, lit from the upper right; its dark limb dissolves into dots.
PX, PY, PR = 560, 1010, 380
c.circle(PX, PY, PR, RED_DARK)
lx, ly, lz = 0.55, -0.62, 0.56


def planet(x, y):
    dx, dy = (x - PX) / PR, (y - PY) / PR
    rr = dx * dx + dy * dy
    if rr >= 1:
        return 0
    nz = math.sqrt(1 - rr)
    lit = clamp(dx * lx + dy * ly + nz * lz)
    grain = fbm(x / 38, y / 38, seed=3) - 0.5           # surface mottling
    return clamp(0.12 + 0.95 * lit + 0.35 * grain)


c.halftone(planet, RED, cell=7.0, angle=15, bounds=(PX - PR, PY - PR, W, H))
# Craters: soft darker blots in the lit half.
for (cx, cy, r) in [(640, 760, 34), (520, 860, 22), (690, 900, 18), (600, 690, 14)]:
    c.halftone(lambda x, y, cx=cx, cy=cy, r=r: 0.55 * smooth(r, 0, math.hypot(x - cx, y - cy)),
               RED_DEEP, cell=5.0, angle=15, bounds=(cx - r, cy - r, cx + r, cy + r))

# A diagonal band, red with a cream pinstripe, sweeping in from the left.
c.polygon([(0, 800), (0, 870), (470, 1334), (400, 1334)], RED)
c.polygon([(0, 884), (0, 898), (452, 1334), (437, 1334)], CREAM)

# Clouds: solid cream bodies with halftone shadows on their undersides.
puffs = [(-20, 1180, 170), (120, 1110, 120), (220, 1215, 125), (60, 1290, 150),
         (330, 1300, 110), (-10, 990, 95), (170, 1000, 70), (430, 1330, 90)]


def cloud_inside(x, y):
    edge = fbm(x / 22, y / 22, seed=5) * 0.18                 # ragged edges
    return cloud_field(x, y, puffs) - edge


# Body: fine dense dots read as solid cream at a distance, paper at the edge.
c.halftone(lambda x, y: smooth(0.0, 0.18, cloud_inside(x, y)), CREAM, cell=4.0,
           angle=45, max_r=0.75, bounds=(0, 900, 560, H))
# Shadow: charcoal dots gathering toward each puff's lower-left.


def shadow(x, y):
    inside = cloud_inside(x, y)
    if inside <= 0.05:
        return 0
    s = 0
    for (cx, cy, r) in puffs:
        t = 1 - math.hypot(x - cx, y - cy) / r
        if t > 0:
            s = max(s, smooth(-0.1, 0.9, (y - cy) / r + (cx - x) / (2.2 * r)) * t)
    return clamp(0.85 * s)


c.halftone(shadow, INK_DEEP, cell=6.0, angle=45, max_r=0.6, bounds=(0, 900, 560, H))

out = Path(sys.argv[1] if len(sys.argv) > 1 else "wallpaper.png")
c.save(out)
print(out)
