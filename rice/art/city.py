#!/usr/bin/env python3
"""City page art: a rainy halftone skyline with lit windows, and a halftone
close-up of an eye. Original drawings, generated here; the rain itself is
drawn (and moved) by the plugin, over city-sky.png.

    python3 city.py      -> assets/city-sky.png, assets/city-eye.png
"""
import math
import random
from pathlib import Path

from halftone import (Canvas, INK, INK_DEEP, CREAM, CREAM_DIM, RED,
                      smooth, cloud_field, fbm, clamp)

OUT = Path(__file__).resolve().parents[2] / "managed/.config/omarchy/plugins/halftone-home/assets"
S = 2                                   # pixels per point


def windows(cv, x, y, w, h, cols, rows, rng, lit=0.55, color=CREAM, ww=None, wh=None):
    """A grid of windows in a facade, some lit (cream), the rest dark."""
    gx, gy = w / cols, h / rows
    ww = ww or gx * 0.5
    wh = wh or gy * 0.55
    for i in range(cols):
        for j in range(rows):
            if rng.random() < lit:
                cv.rect(x + i * gx + (gx - ww) / 2, y + j * gy + (gy - wh) / 2, ww, wh, color)


def sky():
    W, H = 329 * S, 225 * S
    rng = random.Random(14)
    cv = Canvas(W, H, background=INK_DEEP)
    # the sky: dark, lifting towards a hazy horizon, with heavy cloud puffs
    puffs = [(80, 30, 46), (140, 18, 40), (560, 40, 54), (620, 20, 44), (360, 150, 36), (420, 140, 30)]
    def sky_f(x, y):
        c = max(0.0, cloud_field(x, y, puffs))
        return 0.18 + 0.30 * smooth(0, H * 0.9, y) + 0.08 * fbm(x / 60, y / 60, 3) + 0.45 * c
    cv.halftone(sky_f, CREAM_DIM, cell=5.0, angle=45, max_r=0.55)

    base = H                                         # the buildings run off the bottom
    # far row: low halftone blocks with sparse windows
    x = 0
    while x < W:
        w = rng.uniform(40, 80); h = rng.uniform(120, 220)
        cv.rect(x, base - h, w, h, "#2a2723")
        windows(cv, x + 6, base - h + 10, w - 12, h - 14, int(w // 10), int(h // 14), rng, lit=0.25,
                color=CREAM_DIM, ww=3, wh=4)
        x += w + rng.uniform(-6, 4)

    # mid row: halftone-shaded towers with lit grids and antennas
    mids = [(150, 70, 300), (240, 54, 250), (300, 64, 330), (420, 56, 270), (520, 60, 230)]
    for bx, bw, bh in mids:
        top = base - bh
        cv.rect(bx, top, bw, bh, INK)
        cv.halftone(lambda px, py, t=top: 0.25 + 0.35 * smooth(t, base, py), CREAM_DIM, cell=3.2,
                    angle=45, max_r=0.45, bounds=(bx, top, bx + bw, base))
        windows(cv, bx + 5, top + 8, bw - 10, bh - 10, int(bw // 9), int(bh // 11), rng, lit=0.6,
                ww=4, wh=5)
        if rng.random() < 0.7:
            ax = bx + bw * rng.uniform(0.3, 0.7)
            cv.rect(ax, top - rng.uniform(30, 70), 2.4, 70, INK)
            cv.circle(ax + 1.2, top - 60, 2.4, RED)

    # front left: a tall dark tower in solid black, a ladder of cream windows
    lx, lw, lh = 0, 128, 420
    cv.rect(lx, base - lh, lw, lh, INK_DEEP)
    for j in range(int(lh // 20)):
        for i in range(5):
            cv.rect(lx + 10 + i * 24, base - lh + 14 + j * 20, 10, 12, CREAM if rng.random() < 0.85 else "#3a3631")
    # its crown: a dotted rim
    for i in range(16):
        cv.rect(lx + 4 + i * 8, base - lh - 10, 4, 6, CREAM)

    # front right: a wide tower with a dense window mesh
    rx, rw, rh = W - 150, 150, 330
    cv.rect(rx, base - rh, rw, rh, INK)
    for j in range(int(rh // 12)):
        for i in range(int(rw // 9)):
            if rng.random() < 0.7:
                cv.rect(rx + 4 + i * 9, base - rh + 6 + j * 12, 5, 6, CREAM_DIM if rng.random() < 0.6 else CREAM)
    cv.rect(rx, base - rh, 3, rh, CREAM_DIM)

    # a thin streaked haze of static rain, under the moving rain the plugin draws
    for _ in range(160):
        x0 = rng.uniform(0, W); y0 = rng.uniform(0, H)
        cv.path(f"M{x0:.0f},{y0:.0f} l-4,14", stroke="#5a554d", sw=1)

    cv.save(OUT / "city-sky.png")


def eye():
    W, H = 150 * S, 140 * S
    cv = Canvas(W, H, background=CREAM)
    cx, cy = W * 0.47, H * 0.62
    # skin: halftone shading, darker round the eye socket and towards the top right
    def skin(x, y):
        d = math.hypot((x - cx) / 1.6, (y - cy))
        return 0.18 + 0.40 * smooth(120, 30, d) * 0.6 + 0.22 * smooth(W * 0.4, W, x) * smooth(H, 0, y)
    cv.halftone(skin, INK, cell=4.2, angle=45, max_r=0.55)

    # hair: a fall of wavy strands in the top right corner
    for k in range(18):
        x0 = W * 0.62 + k * 7
        d = f"M{x0},-4 "
        for t in range(1, 8):
            d += f"Q{x0 + 6 * math.sin(t + k):.1f},{t * 12 - 6} {x0 + 4 * math.sin(t * 1.3 + k) + t * 2:.1f},{t * 12}"
            d += " "
        cv.path(d, stroke=INK_DEEP, sw=2.4)

    # everything from the brow down, a third larger: the eye fills the panel
    cv.raw(f'<g transform="translate({cx},{cy}) scale(1.36) translate({-cx},{-cy})">')
    # brow: a thick, tapered arc
    cv.path(f"M{cx - 110},{cy - 62} Q{cx - 10},{cy - 112} {cx + 110},{cy - 70} "
            f"Q{cx + 10},{cy - 98} {cx - 110},{cy - 62} Z", fill=INK_DEEP)

    # the eye: almond white, upper lid line heavy, lower light
    upper = f"M{cx - 100},{cy} Q{cx - 10},{cy - 72} {cx + 100},{cy - 8}"
    lower = f"Q{cx + 10},{cy + 52} {cx - 100},{cy} Z"
    cv.path(upper + " " + lower, fill=CREAM)
    clip = cv.clip("eyeclip", f'<path d="{upper} {lower}"/>')
    cv.raw(f'<g {clip}>')
    # a shadow of the lid across the top of the white
    cv.halftone(lambda x, y: 0.5 * smooth(cy - 10, cy - 50, y), INK, cell=3.2, angle=30, max_r=0.5,
                bounds=(cx - 100, cy - 70, cx + 100, cy + 50))
    # iris: halftone rings, dark pupil, two highlights
    cv.circle(cx + 6, cy - 4, 36, INK)
    cv.halftone(lambda x, y: 0.35 + 0.4 * smooth(0, 36, math.hypot(x - cx - 6, y - cy + 4)), CREAM_DIM,
                cell=2.6, angle=15, max_r=0.5, bounds=(cx - 30, cy - 40, cx + 42, cy + 32))
    cv.circle(cx + 6, cy - 4, 15, INK_DEEP)
    cv.circle(cx - 6, cy - 16, 7, CREAM)
    cv.circle(cx + 20, cy + 8, 3, CREAM)
    cv.raw('</g>')
    cv.path(upper, stroke=INK_DEEP, sw=7)
    cv.path(f"M{cx + 100},{cy - 8} Q{cx + 10},{cy + 52} {cx - 100},{cy}", stroke=INK_DEEP, sw=2.4)
    # lashes: strokes off the upper lid, longer towards the outer corner
    for i in range(11):
        t = 0.35 + i * 0.06
        px = (1 - t) ** 2 * (cx - 100) + 2 * (1 - t) * t * (cx - 10) + t * t * (cx + 100)
        py = (1 - t) ** 2 * cy + 2 * (1 - t) * t * (cy - 72) + t * t * (cy - 8)
        ln = 10 + 16 * t
        cv.path(f"M{px:.1f},{py:.1f} q{ln * 0.5:.1f},{-ln * 0.6:.1f} {ln:.1f},{-ln * 0.5:.1f}", stroke=INK_DEEP, sw=2.2)
    # a crease line above the lid
    cv.path(f"M{cx - 70},{cy - 34} Q{cx},{cy - 76} {cx + 90},{cy - 30}", stroke=INK_DEEP, sw=2)
    cv.raw('</g>')
    cv.rect(1.5, 1.5, W - 3, H - 3, "none", stroke=CREAM, sw=3)
    cv.save(OUT / "city-eye.png")


def rain():
    """One tile of falling rain, transparent, seamless top to bottom: the plugin
    stacks two and steps them down (a moved image, no redrawn geometry)."""
    W, H = 329 * S, 225 * S
    rng = random.Random(3)
    cv = Canvas(W, H, background=None)
    for _ in range(140):
        x0 = rng.uniform(0, W + 40); y0 = rng.uniform(0, H)
        ln = rng.uniform(14, 30)
        col = CREAM if rng.random() < 0.35 else CREAM_DIM
        for dy in (0, -H, H):                      # wrap, so the tile repeats cleanly
            cv.path(f"M{x0:.1f},{y0 + dy:.1f} l{-ln * 0.28:.1f},{ln:.1f}", stroke=col, sw=1.6,
                    extra='opacity="0.7"')
    cv.save(OUT / "city-rain.png")


if __name__ == "__main__":
    sky()
    eye()
    rain()
