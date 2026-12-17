#!/usr/bin/env python3
"""Art for the Comic page of the halftone Today card, drawn from scratch:

  comic-top.png   the two slanted comic panels across the top
                  (a pool at night under palms | tall palms and a pool sign)
  comic-cat.png   a cat on a rooftop ledge, under the stars
  net-disc.png    a halftone signal disc for the net panel

Sizes are 2x the card's logical points (the phone runs at scale 2).
Run from anywhere: python3 rice/art/comic.py
"""
import math
import random
from pathlib import Path

from halftone import (Canvas, INK, INK_DEEP, CREAM, CREAM_DIM, RED, RED_DEEP,
                      clamp, smooth, fbm)

OUT = Path(__file__).resolve().parents[2] / "managed/.config/omarchy/plugins/halftone-home/assets"
S = 2                      # px per logical point


# -- palms ---------------------------------------------------------------
def bez(p0, p1, p2, t):
    u = 1 - t
    return (u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
            u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1])


def ribbon(p0, p1, p2, w0, w1, n=24):
    """A tapering band along a quadratic curve, as polygon points."""
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        x, y = bez(p0, p1, p2, t)
        x2, y2 = bez(p0, p1, p2, min(1, t + 1e-3))
        x1_, y1_ = bez(p0, p1, p2, max(0, t - 1e-3))
        dx, dy = x2 - x1_, y2 - y1_
        d = math.hypot(dx, dy) or 1
        nx, ny = -dy / d, dx / d
        w = (w0 + (w1 - w0) * t) / 2
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    return left + right[::-1]


def frond(c, angle, length, droop, width, color, rng):
    """A palm frond: a curved spine with saw-toothed leaflets."""
    a = math.radians(angle)
    tip = (c[0] + math.cos(a) * length, c[1] + math.sin(a) * length + droop)
    mid = (c[0] + math.cos(a) * length * 0.55, c[1] + math.sin(a) * length * 0.55 - droop * 0.25)
    pts_l, pts_r = [], []
    n = 16
    for i in range(n + 1):
        t = i / n
        x, y = bez(c, mid, tip, t)
        xa, ya = bez(c, mid, tip, min(1, t + 0.01))
        xb, yb = bez(c, mid, tip, max(0, t - 0.01))
        dx, dy = xa - xb, ya - yb
        d = math.hypot(dx, dy) or 1
        nx, ny = -dy / d, dx / d
        w = width * math.sin(math.pi * min(1, t * 1.15)) * (1.0 if i % 2 else 0.45)
        w *= 1 + rng.uniform(-0.15, 0.15)
        # leaflets hang a little towards the ground
        pts_l.append((x + nx * w, y + ny * w + w * 0.35))
        pts_r.append((x - nx * w, y - ny * w + w * 0.35))
    return pts_l + pts_r[::-1]


def palm(cv, base, top, lean, trunk_w, color, rng, fronds=8, size=1.0, rings=None):
    ctrl = ((base[0] + top[0]) / 2 + lean, (base[1] + top[1]) / 2)
    cv.polygon(ribbon(base, ctrl, top, trunk_w, trunk_w * 0.55), color)
    if rings:                                     # trunk bands, in the paper colour
        for i in range(3, 24, 3):
            t = i / 26
            x, y = bez(base, ctrl, top, t)
            w = trunk_w * (1 - 0.45 * t) * 0.5
            cv.path(f"M{x - w:.1f},{y:.1f} L{x + w:.1f},{y + 1.2:.1f}", stroke=rings, sw=1.1)
    for k in range(fronds):
        ang = -180 + k * (360 / fronds) * 0.5 + rng.uniform(-12, 12)   # a fan over the top
        if k >= fronds // 2:
            ang = -90 + (k - fronds // 2 + 0.5) * (180 / (fronds - fronds // 2)) * 1.1 - 90 + rng.uniform(-10, 10)
        length = rng.uniform(52, 70) * size
        cv.polygon(frond(top, ang, length, rng.uniform(14, 30) * size, 5.5 * size, color, rng), color)
    cv.circle(top[0], top[1], 4 * size, color)


# -- the top spread --------------------------------------------------------
def top():
    W, H = 329 * S, 240 * S
    cv = Canvas(W, H, background=INK)
    g = 14                                         # gutter: a slash across the spread
    left = [(0, 0), (276, 0), (322, H), (0, H)]    # narrower at the top, as in a comic page
    right = [(276 + g, 0), (W, 0), (W, H), (322 + g, H)]
    pts = lambda p: " ".join(f"{x},{y}" for x, y in p)
    clipL = cv.clip("L", f'<polygon points="{pts(left)}"/>')
    clipR = cv.clip("R", f'<polygon points="{pts(right)}"/>')
    rng = random.Random(3)

    # left: a pool at night
    cv.group(clipL)
    cv.rect(0, 0, 320, H, INK_DEEP)
    sky = lambda x, y: 0.15 + 0.55 * smooth(0, 300, y) + 0.08 * fbm(x / 60, y / 60, 2)
    cv.halftone(sky, CREAM_DIM, cell=5.0, angle=45, max_r=0.5, bounds=(0, 0, 320, 300))
    cv.stars(40, CREAM, bounds=(0, 0, 300, 160), seed=11, rmax=1.1)
    # the sea and a far headland
    cv.polygon([(0, 286), (90, 270), (170, 276), (320, 262), (320, 300), (0, 300)], INK)
    cv.halftone(lambda x, y: 0.55, CREAM_DIM, cell=4.0, angle=0, max_r=0.38, bounds=(0, 296, 320, 318))
    cv.rect(0, 296, 320, 2, CREAM)
    # palms behind the deck
    palm(cv, (40, 330), (110, 70), 45, 9, INK_DEEP, rng, fronds=9, size=1.0)
    palm(cv, (150, 330), (230, 110), 30, 8, INK_DEEP, rng, fronds=8, size=0.85)
    # deck (cream, dot-shaded), pool (dark), ladder, umbrella, loungers
    deck = [(0, 330), (320, 318), (330, H), (0, H)]
    cv.polygon(deck, CREAM)
    cv.halftone(lambda x, y: 0.35 + 0.3 * smooth(330, H, y), CREAM_DIM, cell=4.5, angle=45, max_r=0.45, bounds=(0, 318, 330, H))
    pool = [(70, 360), (300, 348), (318, 470), (110, 480)]
    cv.polygon(pool, INK)
    cv.raw('<g ' + cv.clip("pool", f'<polygon points="{pts(pool)}"/>') + '>')
    cv.halftone(lambda x, y: 0.25 + 0.35 * fbm(x / 40, y / 14, 1), CREAM_DIM, cell=5.0, angle=15, max_r=0.42, bounds=(60, 340, 330, 480))
    cv.raw('</g>')
    cv.path(f"M70,360 L300,348 L318,470 L110,480 Z", stroke=CREAM, sw=2.5)
    for x0 in (196, 214):                           # ladder rails
        cv.path(f"M{x0},{336} Q{x0},{322} {x0 + 8},{322} L{x0 + 8},{372}", stroke=INK, sw=3)
    for y0 in range(340, 372, 9):
        cv.path(f"M196,{y0} L214,{y0}", stroke=INK, sw=2.5)
    ux = 140                                                          # umbrella, clear of the panel edge
    cv.path(f"M{ux},336 L{ux},258", stroke=INK, sw=2.5)
    cv.path(f"M{ux - 48},274 Q{ux},228 {ux + 48},274 Z", fill=CREAM, stroke=INK, sw=2)
    for k in (-24, 0, 24):                                            # its ribs
        cv.path(f"M{ux},240 Q{ux + k * 0.6},252 {ux + k * 1.6},272", stroke=INK, sw=1.2)
    cv.path(f"M{ux - 48},274 Q{ux},262 {ux + 48},274", stroke=INK, sw=1.5)
    for lx in (24, 226):                                              # loungers
        cv.path(f"M{lx},336 L{lx + 46},333 L{lx + 58},322", stroke=INK, sw=3)
        cv.path(f"M{lx + 6},336 L{lx + 6},344 M{lx + 42},334 L{lx + 42},342", stroke=INK, sw=2)
    # a red towel stripe on the deck, the only colour in the panel
    cv.polygon([(0, 420), (60, 480), (34, 480), (0, 446)], RED)
    cv.end()

    # right: tall palms, a wall and a sign
    cv.group(clipR)
    cv.rect(282, 0, W - 282, H, INK)
    glow = lambda x, y: 0.12 + 0.6 * smooth(40, H, y) * (0.6 + 0.4 * smooth(300, W, x))
    cv.halftone(glow, CREAM_DIM, cell=5.0, angle=45, max_r=0.55, bounds=(276, 0, W, H))
    wall = [(470, 250), (W, 230), (W, H), (470, H)]
    cv.polygon(wall, CREAM)
    cv.halftone(lambda x, y: 0.2 + 0.5 * smooth(250, H, y), CREAM_DIM, cell=4.5, angle=45, max_r=0.5, bounds=(470, 230, W, H))
    cv.rect(470, 250, 4, H - 250, INK)
    rng2 = random.Random(8)
    palm(cv, (360, H + 10), (420, 40), -40, 14, INK_DEEP, rng2, fronds=10, size=1.35)
    palm(cv, (560, H + 10), (600, 70), 30, 12, INK_DEEP, rng2, fronds=10, size=1.2)
    palm(cv, (470, H + 10), (500, 190), -10, 9, INK_DEEP, rng2, fronds=8, size=0.8)
    # the sign: a neon "SENK0I" in a box, original lettering. Neon = a red
    # tube (stroked letters) with a blurred red glow and a pale hot core.
    sx, sy, sw_, sh = 444, 118, 196, 92
    cv.defs.append('<filter id="glow" x="-30%" y="-60%" width="160%" height="220%">'
                   '<feGaussianBlur stdDeviation="5"/></filter>')
    cv.rect(sx + 7, sy + 7, sw_, sh, INK_DEEP)                         # drop shadow
    cv.rect(sx, sy, sw_, sh, INK, stroke=CREAM, sw=3)
    cv.rect(sx + 7, sy + 7, sw_ - 14, sh - 14, "none", stroke=CREAM_DIM, sw=1)
    text = (f'<text x="{sx + sw_ / 2}" y="{sy + 60}" text-anchor="middle" '
            f'font-family="JetBrainsMono Nerd Font" font-weight="800" font-style="italic" '
            f'font-size="40" letter-spacing="2"')
    cv.raw(text + f' fill="none" stroke="{RED}" stroke-width="7" opacity="0.85" filter="url(#glow)">SENK0I</text>')
    cv.raw(text + f' fill="none" stroke="{RED}" stroke-width="3.2">SENK0I</text>')
    cv.raw(text + f' fill="none" stroke="#f3c9bf" stroke-width="1.1">SENK0I</text>')
    # the tube's mounting wire and a little underline flourish
    cv.path(f"M{sx + 34},{sy + 72} Q{sx + sw_ / 2},{sy + 80} {sx + sw_ - 34},{sy + 72}", stroke=RED, sw=2.4)
    cv.path(f"M{sx + 34},{sy + 72} Q{sx + sw_ / 2},{sy + 80} {sx + sw_ - 34},{sy + 72}", stroke="#f3c9bf", sw=0.8)
    cv.path(f"M{sx + 40},{sy} L{sx + 40},{sy - 26} M{sx + sw_ - 40},{sy} L{sx + sw_ - 40},{sy - 26}", stroke=CREAM_DIM, sw=1.5)
    cv.end()

    # panel frames
    for p in (left, right):
        cv.polygon(p, "none", extra=f'stroke="{CREAM}" stroke-width="3"')
    cv.save(OUT / "comic-top.png")


# -- the cat --------------------------------------------------------------
# Big and medium twinkles are drawn live by CatPanel.qml at these spots, in the
# panel's logical points: [x, y, half-length]. Kept here so art and card agree.
CAT_SPARKLES = [
    (30, 26, 8), (80, 50, 7), (56, 66, 6.5),          # large
    (88, 14, 4), (14, 62, 4), (96, 86, 3.5), (12, 104, 3.5), (100, 116, 3),   # medium
]


def cat():
    W, H = 112 * S, 190 * S
    cv = Canvas(W, H, background=INK_DEEP)
    base = H * 0.86                                    # the ridge the cat sits on
    # a dark halftone sky, a little lighter towards the rooftops
    sky = lambda x, y: 0.06 + 0.42 * smooth(H * 0.15, base, y) + 0.05 * fbm(x / 40, y / 40, 1)
    cv.halftone(sky, CREAM_DIM, cell=3.6, angle=45, max_r=0.5, bounds=(0, 0, W, base))
    # lots of small dot stars, more towards the top
    cv.stars(150, CREAM, bounds=(0, 0, W, base - 30), seed=5, rmax=1.0,
             density=lambda x, y: 1.1 - y / base)
    for x, y, r in ((40, 160, 1.6), (180, 120, 1.5), (140, 30, 1.4), (200, 200, 1.3)):
        cv.circle(x, y, r, CREAM)                      # a few brighter points

    # a low city along the bottom: flat roofs, a water tower, an antenna, lit windows
    rng = random.Random(21)
    x = -4
    while x < W:
        w = rng.randint(16, 34); h = rng.randint(8, 34)
        cv.rect(x, base - h, w, h + 4, INK)
        for wy in range(int(base - h) + 4, int(base) - 2, 6):
            for wx in range(int(x) + 3, int(x + w) - 3, 6):
                if rng.random() < 0.18:
                    cv.rect(wx, wy, 2.2, 2.6, RED if rng.random() < 0.15 else CREAM_DIM)
        x += w + rng.randint(0, 2)
    tx = W * 0.82                                      # a water tower on one roof
    cv.rect(tx - 9, base - 52, 18, 14, INK)
    cv.polygon([(tx - 11, base - 52), (tx, base - 60), (tx + 11, base - 52)], INK)
    cv.path(f"M{tx - 7},{base - 38} L{tx - 9},{base - 24} M{tx + 7},{base - 38} L{tx + 9},{base - 24}", stroke=INK, sw=2)
    cv.path(f"M{W * 0.18},{base - 30} L{W * 0.18},{base - 54} M{W * 0.18 - 5},{base - 46} L{W * 0.18 + 5},{base - 46}",
            stroke=INK, sw=1.6)

    # the roof the cat sits on, nearest of all
    cv.rect(0, base, W, H - base, INK)
    cv.halftone(lambda x, y: 0.40 + 0.25 * smooth(base, H, y), CREAM_DIM, cell=3.2, angle=0, max_r=0.42,
                bounds=(0, base + 4, W, H))
    cv.rect(0, base, W, 2.5, CREAM)

    # the cat, from behind, sitting upright: solid black. The slim body of
    # the first drawing; the tail thick enough to read at a glance, curled
    # round the base and up at the tip.
    cx = W * 0.52
    cv.path(f"M{cx - 28},{base} C{cx - 34},{base - 40} {cx - 22},{base - 70} {cx},{base - 72} "
            f"C{cx + 22},{base - 70} {cx + 34},{base - 40} {cx + 28},{base} Z", fill=INK_DEEP)
    hy = base - 84
    cv.circle(cx, hy, 17, INK_DEEP)
    cv.polygon([(cx - 16, hy - 4), (cx - 13, hy - 27), (cx - 2, hy - 13)], INK_DEEP)
    cv.polygon([(cx + 16, hy - 4), (cx + 13, hy - 27), (cx + 2, hy - 13)], INK_DEEP)
    cv.path(f"M{cx + 20},{base - 5} C{cx + 46},{base + 1} {cx + 60},{base - 18} {cx + 52},{base - 36} "
            f"C{cx + 48},{base - 44} {cx + 38},{base - 42} {cx + 38},{base - 34}",
            stroke=INK_DEEP, sw=11)
    cv.circle(cx + 38.5, base - 33.5, 5.5, INK_DEEP)
    cv.rect(1.5, 1.5, W - 3, H - 3, "none", stroke=CREAM, sw=3)
    cv.save(OUT / "comic-cat.png")


# -- the net disc -------------------------------------------------------------
def disc():
    D = 96 * S
    cv = Canvas(D, D, background=INK)
    c = D / 2
    cv.circle(c, c, c - 6, CREAM)
    rings = lambda x, y: 0.55 + 0.45 * math.cos(math.hypot(x - c, y - c) / 5.2)
    cv.raw('<g ' + cv.clip("disc", f'<circle cx="{c}" cy="{c}" r="{c - 8}"/>') + '>')
    cv.halftone(lambda x, y: rings(x, y) * 0.6, CREAM_DIM, cell=3.4, angle=30, max_r=0.5, bounds=(0, 0, D, D))
    cv.raw('</g>')
    for r in (c * 0.32, c * 0.52, c * 0.72):        # signal rings
        cv.circle(c, c, r, "none", extra=f'stroke="{INK}" stroke-width="2.2"')
    cv.circle(c, c, c * 0.2, RED)
    cv.circle(c, c, 3, INK)
    cv.save(OUT / "net-disc.png")


if __name__ == "__main__":
    top()
    cat()
    disc()
    for f in ("comic-top.png", "comic-cat.png", "net-disc.png"):
        print(OUT / f)
