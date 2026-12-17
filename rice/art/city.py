#!/usr/bin/env python3
"""City page art: a halftone skyline with lit windows, one per weather
(clear by day and by night, cloudy, storm, fog), and a halftone close-up of
an eye. Drawn here by script.

    python3 city.py      -> assets/city-sky-<weather>.png, assets/city-eye.png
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


def sky_field(kind, W, H):
    """The sky behind the buildings, as a halftone density field, per weather."""
    clouds = [(80, 30, 46), (140, 18, 40), (560, 40, 54), (620, 20, 44), (360, 150, 36), (420, 140, 30)]
    storm = clouds + [(250, 10, 60), (330, 40, 50), (470, 15, 58), (20, 70, 40), (650, 90, 40), (200, 110, 34)]
    if kind == "clear-night":
        return lambda x, y: 0.10 + 0.24 * smooth(0, H * 0.95, y) + 0.04 * fbm(x / 60, y / 60, 3)
    if kind == "clear-day":
        return lambda x, y: 0.62 + 0.22 * smooth(0, H, y) + 0.05 * fbm(x / 60, y / 60, 3)
    if kind == "storm":
        return lambda x, y: (0.10 + 0.20 * smooth(0, H * 0.9, y) + 0.08 * fbm(x / 50, y / 50, 5)
                             + 0.40 * max(0.0, cloud_field(x, y, storm)))
    # cloudy and fog
    return lambda x, y: (0.18 + 0.30 * smooth(0, H * 0.9, y) + 0.08 * fbm(x / 60, y / 60, 3)
                         + 0.45 * max(0.0, cloud_field(x, y, clouds)))


def sky(kind):
    """One skyline per weather: clear-day, clear-night, cloudy, storm, fog.
    The buildings are the same in each (same seed); the weather that moves
    (rain, snow, wind, lightning) is drawn live by CityWeather.qml."""
    # the whole screen's width, and the page's top as well: the horizontal home
    # screen runs it edge to edge and up under the (hidden) bar
    W, H = 375 * S, 270 * S
    kx, ky = W / 658, H / 450                  # the layout was made for 658 x 450
    rng = random.Random(14)
    day = kind == "clear-day"
    cv = Canvas(W, H, background=INK_DEEP)
    cv.halftone(sky_field(kind, W, H), CREAM_DIM, cell=5.0, angle=45, max_r=0.55)

    if kind == "clear-night":
        # stars, and a crescent moon cut from the sky colour
        srng = random.Random(5)
        for _ in range(46):
            sx, sy = srng.uniform(0, W), srng.uniform(0, H * 0.55)
            cv.circle(sx, sy, srng.choice((0.9, 1.2, 1.2, 1.8)), CREAM if srng.random() < 0.5 else CREAM_DIM)
        cv.circle(452 * kx, 74 * ky + 40, 22, CREAM)
        cv.circle(463 * kx, 66 * ky + 40, 20, INK_DEEP)
    if day:
        # the sun: a halftone glow round a solid disc
        sx, sy = 450 * kx, 80 * ky + 40
        cv.halftone(lambda x, y: max(0.0, 1 - math.hypot(x - sx, y - sy) / 90) * 0.9, CREAM,
                    cell=4.0, angle=45, max_r=0.55, bounds=(sx - 100, 0, sx + 100, sy + 100))
        cv.circle(sx, sy, 30, CREAM)
    lit = 0.35 if day else 1.0                       # fewer lit windows by day

    base = H                                         # the buildings run off the bottom
    # far row: low halftone blocks with sparse windows
    x = 0
    while x < W:
        w = rng.uniform(40, 80); h = rng.uniform(120, 220) * ky
        cv.rect(x, base - h, w, h, "#2a2723")
        windows(cv, x + 6, base - h + 10, w - 12, h - 14, int(w // 10), int(h // 14), rng, lit=0.25 * lit,
                color=CREAM_DIM, ww=3, wh=4)
        x += w + rng.uniform(-6, 4)

    # mid row: halftone-shaded towers with lit grids and antennas
    mids = [(150, 70, 300), (240, 54, 250), (300, 64, 330), (420, 56, 270), (520, 60, 230)]
    mids = [(bx * kx, bw * kx, bh * ky) for bx, bw, bh in mids]
    for bx, bw, bh in mids:
        top = base - bh
        cv.rect(bx, top, bw, bh, INK)
        cv.halftone(lambda px, py, t=top: 0.25 + 0.35 * smooth(t, base, py), CREAM_DIM, cell=3.2,
                    angle=45, max_r=0.45, bounds=(bx, top, bx + bw, base))
        windows(cv, bx + 5, top + 8, bw - 10, bh - 10, int(bw // 9), int(bh // 11), rng, lit=0.6 * lit,
                ww=4, wh=5)
        if rng.random() < 0.7:
            ax = bx + bw * rng.uniform(0.3, 0.7)
            cv.rect(ax, top - rng.uniform(30, 70), 2.4, 70, INK)
            cv.circle(ax + 1.2, top - 60, 2.4, RED)

    # front left: a tall dark tower in solid black, a ladder of cream windows
    lx, lw, lh = 0, 128, 420 * ky
    cv.rect(lx, base - lh, lw, lh, INK_DEEP)
    for j in range(int(lh // 20)):
        for i in range(5):
            on = rng.random() < (0.85 if not day else 0.45)
            cv.rect(lx + 10 + i * 24, base - lh + 14 + j * 20, 10, 12, CREAM if on else "#3a3631")
    # its crown: a dotted rim
    for i in range(16):
        cv.rect(lx + 4 + i * 8, base - lh - 10, 4, 6, CREAM)

    # front right: a wide tower with a dense window mesh
    rx, rw, rh = W - 160, 160, 330 * ky
    cv.rect(rx, base - rh, rw, rh, INK)
    for j in range(int(rh // 12)):
        for i in range(int(rw // 9)):
            if rng.random() < 0.7 * (0.6 if day else 1.0):
                cv.rect(rx + 4 + i * 9, base - rh + 6 + j * 12, 5, 6, CREAM_DIM if rng.random() < 0.6 else CREAM)
    cv.rect(rx, base - rh, 3, rh, CREAM_DIM)

    if kind == "fog":
        # low fog: halftone banks across the lower towers, thickest near the ground
        cv.halftone(lambda x, y: clamp(0.15 + 0.75 * smooth(H * 0.35, H, y) * (0.7 + 0.3 * fbm(x / 70, y / 30, 9))),
                    CREAM_DIM, cell=4.0, angle=0, max_r=0.6, bounds=(0, H * 0.3, W, H))

    cv.save(OUT / f"city-sky-{kind}.png")


def eye():
    """A comic close-up of an eye, like a panel cut from a page: fine halftone
    skin, a heavy brow, a lock of hair top right, the whole almond with a big
    iris, long outer lashes. Drawn in points (scaled by S); the bottom edge is
    kept quiet, since the box is slanted there. No frame: the box rules it."""
    Wp, Hp = 150, 140
    cv = Canvas(Wp * S, Hp * S, background=CREAM)
    cv.raw(f'<g transform="scale({S})">')
    cx, cy = 74, 76                       # the iris
    L, R = (10, 80), (140, 72)            # the corners of the eye
    up_c, lo_c = (66, 34), (80, 110)      # lid curves' control points

    def lid(t, c):                        # a point on a lid at t in 0..1
        return ((1 - t) ** 2 * L[0] + 2 * (1 - t) * t * c[0] + t * t * R[0],
                (1 - t) ** 2 * L[1] + 2 * (1 - t) * t * c[1] + t * t * R[1])

    # skin: fine dots, darker in the socket under the brow and to the top right
    def skin(x, y):
        socket = smooth(48, 10, math.hypot((x - cx) / 1.7, (y - cy + 18) / 1.1))
        corner = smooth(70, 150, x) * smooth(60, 0, y)
        cheek = smooth(110, 140, y) * 0.25
        return 0.10 + 0.42 * socket + 0.35 * corner + cheek
    cv.halftone(skin, INK, cell=2.3, angle=45, max_r=0.58, bounds=(0, 0, Wp, Hp), min_r=0.18)

    # brow: thick and tapered, a hair texture of short strokes along it
    cv.path("M6,46 Q58,8 134,26 Q120,34 70,36 Q30,40 6,46 Z", fill=INK_DEEP)
    for k in range(26):
        t = k / 25
        x = 12 + t * 116
        y = 42 - 22 * math.sin(math.pi * (0.15 + 0.7 * t)) + 2
        cv.path(f"M{x:.1f},{y:.1f} l{3 + 2 * t:.1f},{-4:.1f}", stroke=INK_DEEP, sw=0.9)

    # the crease above the lid
    cv.path("M22,60 Q66,30 128,52", stroke=INK_DEEP, sw=1.3)

    upper = f"M{L[0]},{L[1]} Q{up_c[0]},{up_c[1]} {R[0]},{R[1]}"
    lower = f"Q{lo_c[0]},{lo_c[1]} {L[0]},{L[1]} Z"
    cv.path(upper + " " + lower, fill=CREAM)
    clip = cv.clip("eyeclip", f'<path d="{upper} {lower}"/>')
    cv.raw(f'<g {clip}>')
    # the white: shaded under the lid and into the corners
    cv.halftone(lambda x, y: 0.55 * smooth(cy - 6, cy - 34, y) + 0.4 * smooth(40, 8, abs(x - 75) - 30) * 0.0
                + 0.45 * smooth(cx - 40, cx - 66, x) + 0.35 * smooth(cx + 44, cx + 66, x),
                INK, cell=2.0, angle=30, max_r=0.55, bounds=(L[0], 30, R[0], 112), min_r=0.15)
    # iris: dark, radial streaks, a rim, the pupil and two highlights
    cv.circle(cx, cy, 25, INK)
    cv.halftone(lambda x, y: 0.15 + 0.55 * smooth(6, 24, math.hypot(x - cx, y - cy)) * 0.0
                + 0.5 * smooth(24, 10, math.hypot(x - cx, y - cy)) * smooth(10, 14, math.hypot(x - cx, y - cy)),
                CREAM_DIM, cell=1.8, angle=15, max_r=0.5, bounds=(cx - 25, cy - 25, cx + 25, cy + 25), min_r=0.15)
    for k in range(28):
        a = k / 28 * 2 * math.pi
        r0, r1 = 12, 22 + (k % 3)
        cv.path(f"M{cx + r0 * math.cos(a):.1f},{cy + r0 * math.sin(a):.1f} "
                f"L{cx + r1 * math.cos(a):.1f},{cy + r1 * math.sin(a):.1f}", stroke=INK_DEEP, sw=0.7)
    cv.circle(cx, cy, 25, "none", extra=f'stroke="{INK_DEEP}" stroke-width="2"')
    cv.circle(cx, cy, 11, INK_DEEP)
    # the lid's shadow over the top of the iris
    cv.path(f"M{L[0]},{L[1]} Q{up_c[0]},{up_c[1] + 10} {R[0]},{R[1]} L{R[0]},0 L{L[0]},0 Z",
            fill=INK_DEEP, extra='opacity="0.35"')
    # glisten: a big soft catchlight with a hard core, a window-shaped
    # reflection, a small second light, a wet sheen round the iris's lower
    # rim, and a glint on the lower lid's waterline
    cv.halftone(lambda x, y: 0.9 * smooth(15, 4, math.hypot(x - (cx - 9), y - (cy - 5))),
                CREAM, cell=1.4, angle=0, max_r=0.55, bounds=(cx - 24, cy - 25, cx + 6, cy + 5), min_r=0.12)
    cv.circle(cx - 9, cy - 5, 7.5, CREAM)
    cv.circle(cx - 11, cy - 7, 2.6, "#fbf6ea")
    cv.path(f"M{cx + 5},{cy - 9} l5,-1 l1,5 l-5,1 Z", fill=CREAM, extra='opacity="0.9"')
    cv.circle(cx + 10, cy + 8, 2.4, CREAM)
    cv.circle(cx + 3, cy + 13, 1.1, CREAM)
    cv.path(f"M{cx - 19},{cy + 9} Q{cx},{cy + 24} {cx + 19},{cy + 9}", stroke=CREAM_DIM, sw=1.2, extra='opacity="0.85"')
    cv.path(f"M{cx - 14},{cy + 12} Q{cx},{cy + 20} {cx + 14},{cy + 12}", stroke=CREAM, sw=0.6)
    cv.raw('</g>')

    # lid lines: the upper heavy and tapering, the lower light
    cv.path(f"{upper} Q{up_c[0] + 4},{up_c[1] + 13} {L[0]},{L[1]} Z", fill=INK_DEEP)
    cv.path(f"M{R[0]},{R[1]} Q{lo_c[0]},{lo_c[1]} {L[0]},{L[1]}", stroke=INK_DEEP, sw=1.4)
    # upper lashes: from the middle out, longer and curling towards the outer corner
    for i in range(16):
        t = 0.30 + i * 0.045
        x, y = lid(t, up_c)
        ln = 6 + 15 * (t - 0.3) / 0.7
        cv.path(f"M{x:.1f},{y:.1f} q{ln * 0.35:.1f},{-ln * 0.75:.1f} {ln * 0.95:.1f},{-ln * 0.75:.1f}",
                stroke=INK_DEEP, sw=1.6 - 0.6 * (t - 0.3))
    # lower lashes: short and sparse
    for i in range(10):
        t = 0.45 + i * 0.05
        x = (1 - t) ** 2 * R[0] + 2 * (1 - t) * t * lo_c[0] + t * t * L[0]
        y = (1 - t) ** 2 * R[1] + 2 * (1 - t) * t * lo_c[1] + t * t * L[1]
        cv.path(f"M{x:.1f},{y:.1f} l{-1.5:.1f},{3 + (i % 2):.1f}", stroke=INK_DEEP, sw=0.8)
    # the waterline: a thin wet highlight just above the lower lid
    cv.path(f"M{R[0] - 14},{R[1] + 6} Q{lo_c[0]},{lo_c[1] - 6} {L[0] + 14},{L[1] + 2}", stroke=CREAM, sw=0.8, extra='opacity="0.9"')
    # a tiny star of light on the white, near the inner corner
    for dx, dy in ((4, 0), (0, 4)):
        cv.path(f"M{30 - dx},{78 - dy} L{30 + dx},{78 + dy}", stroke=CREAM, sw=0.9)
    # the tear duct
    cv.path(f"M{L[0] + 2},{L[1]} q5,-3 9,1", stroke=INK_DEEP, sw=1)
    cv.raw('</g>')
    cv.save(OUT / "city-eye.png")


if __name__ == "__main__":
    import sys
    if sys.argv[1:] != ["eye"]:
        for k in ("clear-day", "clear-night", "cloudy", "storm", "fog"):
            sky(k)
    eye()
