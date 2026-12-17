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


def strands(cv, c, angle, length, droop, width, color, rng, sw=1.1, hi=None):
    """Leaflets along a frond, one stroke each, hanging towards the ground; a
    highlight stroke down the spine if `hi` is given."""
    a = math.radians(angle)
    tip = (c[0] + math.cos(a) * length, c[1] + math.sin(a) * length + droop)
    mid = (c[0] + math.cos(a) * length * 0.55, c[1] + math.sin(a) * length * 0.55 - droop * 0.25)
    for i in range(3, 22):
        t = i / 22
        x, y = bez(c, mid, tip, t)
        xa, ya = bez(c, mid, tip, min(1, t + 0.01))
        dx, dy = xa - x, ya - y
        d = math.hypot(dx, dy) or 1
        nx, ny = -dy / d, dx / d
        ln = width * 2.3 * math.sin(math.pi * min(1, t * 1.1)) * (1 + rng.uniform(-0.2, 0.2))
        for side in (1, -1):
            ex, ey = x + nx * ln * side + dx / d * ln * 0.5, y + ny * ln * side + ln * 0.55
            cv.path(f"M{x:.1f},{y:.1f} Q{x + nx * ln * side * 0.6:.1f},{y + ny * ln * side * 0.6:.1f} {ex:.1f},{ey:.1f}",
                    stroke=color, sw=sw)
    if hi:
        pts = [bez(c, mid, tip, i / 12) for i in range(1, 11)]
        cv.path("M" + " L".join(f"{x:.1f},{y - 0.8:.1f}" for x, y in pts), stroke=hi, sw=0.8)


def palm(cv, base, top, lean, trunk_w, color, rng, fronds=8, size=1.0, rings=None, hi=None):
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
        droop = rng.uniform(14, 30) * size
        # a slimmer solid frond, with leaflet strands for its texture
        cv.polygon(frond(top, ang, length, droop, 3.2 * size, color, rng), color)
        strands(cv, top, ang, length, droop, 3.6 * size, color, rng, sw=1.0 * size + 0.3,
                hi=hi if k % 2 == 0 else None)
    # the crown: a knot of short stubs and the coconuts
    for k in range(7):
        a = math.radians(rng.uniform(0, 360))
        cv.path(f"M{top[0]:.1f},{top[1]:.1f} l{math.cos(a) * 9 * size:.1f},{math.sin(a) * 6 * size:.1f}", stroke=color, sw=2.4 * size)
    cv.circle(top[0], top[1], 4.5 * size, color)
    for dx, dy in ((-3, 4), (3, 5), (0, 7)):
        cv.circle(top[0] + dx * size, top[1] + dy * size, 2.6 * size, color)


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
    palm(cv, (40, 330), (110, 70), 45, 9, INK_DEEP, rng, fronds=9, size=1.0, rings="#2a2723")
    palm(cv, (150, 330), (230, 110), 30, 8, INK_DEEP, rng, fronds=8, size=0.85, rings="#2a2723")
    # deck (cream, dot-shaded), pool (dark), ladder, umbrella, loungers
    deck = [(0, 330), (320, 318), (330, H), (0, H)]
    cv.polygon(deck, CREAM)
    cv.halftone(lambda x, y: 0.35 + 0.3 * smooth(330, H, y), CREAM_DIM, cell=4.5, angle=45, max_r=0.45, bounds=(0, 318, 330, H))
    # the pool, in perspective: a cream coping with tile joints, the far wall's
    # face with a waterline of tiles, then the water, darker at the far end,
    # with rippling highlights and the moon's broken reflection
    pool = [(70, 362), (300, 350), (318, 470), (110, 480)]
    coping = [(58, 354), (310, 341), (332, 480), (98, 492)]
    cv.polygon(coping, CREAM, extra=f'stroke="{INK}" stroke-width="1.5"')
    def lerp(a, b, t): return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
    for k in range(1, 12):                                    # joints along the far and near coping
        t = k / 12
        a, b = lerp(coping[0], coping[1], t), lerp(pool[0], pool[1], t)
        cv.path(f"M{a[0]:.1f},{a[1]:.1f} L{b[0]:.1f},{b[1]:.1f}", stroke=CREAM_DIM, sw=1)
        a, b = lerp(coping[3], coping[2], t), lerp(pool[3], pool[2], t)
        cv.path(f"M{a[0]:.1f},{a[1]:.1f} L{b[0]:.1f},{b[1]:.1f}", stroke=CREAM_DIM, sw=1)
    cv.polygon(pool, INK)
    cv.raw('<g ' + cv.clip("pool", f'<polygon points="{pts(pool)}"/>') + '>')
    # the far wall's face and its waterline tiles
    cv.polygon([(70, 362), (300, 350), (302, 362), (72, 375)], "#2a2723")
    for k in range(18):
        t = (k + 0.5) / 18
        x, y = lerp((71, 368), (301, 356), t)
        cv.rect(x - 3.5, y - 2.2, 7, 4.4, CREAM_DIM if k % 2 else "#5a544a")
    # water: lighter towards us, in a fine dot screen
    cv.halftone(lambda x, y: 0.10 + 0.45 * smooth(372, 480, y) + 0.08 * fbm(x / 30, y / 10, 4),
                CREAM_DIM, cell=3.4, angle=15, max_r=0.5, bounds=(60, 360, 330, 482))
    # ripples: broken wavy highlights across the water, closer together far off
    rr = random.Random(17)
    y = 384
    while y < 476:
        t0 = (y - 362) / (480 - 362)
        xl = 70 + (110 - 70) * t0; xr = 300 + (318 - 300) * t0
        d = f"M{xl:.1f},{y:.1f}"
        x = xl
        while x < xr:
            x2 = min(xr, x + rr.uniform(10, 18))
            d += f" Q{(x + x2) / 2:.1f},{y - 2.2:.1f} {x2:.1f},{y:.1f}"
            x = x2
        gap = 6 + 10 * t0
        cv.path(d, stroke=CREAM, sw=0.9 + 0.9 * t0, extra=f'stroke-dasharray="{gap:.0f} {gap * 0.8:.0f}" opacity="0.8"')
        y += 7 + 8 * t0
    # the moon, broken up on the water below where it hangs
    for k in range(7):
        yy = 392 + k * 11
        w = 10 - k * 0.8 + rr.uniform(-1, 1)
        cv.rect(236 - w / 2 + rr.uniform(-3, 3), yy, w, 2.4, CREAM)
    cv.raw('</g>')
    cv.path(f"M70,362 L300,350 L318,470 L110,480 Z", stroke=INK, sw=2)
    # the ladder: two chrome rails over the far coping and down into the water
    for x0 in (196, 214):
        cv.path(f"M{x0},{336} Q{x0},{324} {x0 + 7},{324} Q{x0 + 12},{324} {x0 + 12},{334} L{x0 + 12},{376}",
                stroke=INK, sw=3.2)
        cv.path(f"M{x0 + 0.8},{334} Q{x0 + 0.8},{325.5} {x0 + 7},{325.5}", stroke=CREAM, sw=0.9)
    for y0 in range(358, 380, 8):
        cv.path(f"M208,{y0} L226,{y0}", stroke=INK, sw=2.4)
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
    palm(cv, (360, H + 10), (420, 40), -40, 14, INK_DEEP, rng2, fronds=10, size=1.35, rings=CREAM_DIM, hi=CREAM_DIM)
    palm(cv, (560, H + 10), (600, 70), 30, 12, INK_DEEP, rng2, fronds=10, size=1.2, rings=CREAM_DIM, hi=CREAM_DIM)
    palm(cv, (470, H + 10), (500, 190), -10, 9, INK_DEEP, rng2, fronds=8, size=0.8, rings="#2a2723")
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
    # mounting: two posts with brackets, down to the wall below
    for px in (sx + 40, sx + sw_ - 40):
        cv.rect(px - 2, sy - 30, 4, 30, INK_DEEP, stroke=CREAM_DIM, sw=1)
        cv.path(f"M{px - 7},{sy - 30} L{px + 7},{sy - 30}", stroke=CREAM_DIM, sw=2)
    # marquee bulbs round the frame, every other one lit
    n_top = 14
    for i in range(n_top + 1):
        for yy in (sy - 0.5, sy + sh + 0.5):
            bx = sx + i * sw_ / n_top
            cv.circle(bx, yy, 2.6, CREAM if i % 2 == 0 else "#5a544a")
    for j in range(1, 6):
        for xx in (sx - 0.5, sx + sw_ + 0.5):
            by = sy + j * sh / 6
            cv.circle(xx, by, 2.6, CREAM if j % 2 == 0 else "#5a544a")
    # a plate hung under it on two chains: OPEN 24H
    py, pw, ph = sy + sh + 16, 96, 22
    pxl = sx + sw_ - pw - 10
    for cx_ in (pxl + 12, pxl + pw - 12):
        cv.path(f"M{cx_},{sy + sh + 3} L{cx_},{py}", stroke=CREAM_DIM, sw=1.2, extra='stroke-dasharray="2 2"')
    cv.rect(pxl, py, pw, ph, CREAM, stroke=INK_DEEP, sw=2)
    cv.raw(f'<text x="{pxl + pw / 2}" y="{py + 16}" text-anchor="middle" font-family="Adwaita Sans" '
           f'font-weight="900" font-size="13" letter-spacing="1.5" fill="{INK_DEEP}">OPEN 24H</text>')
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
    """A cat on a window sill at night, seen from behind, looking out at a far
    city: a sky that brightens towards the horizon, a glow of tiny lights
    for the city, the window's frame down the left, the sill along the
    bottom. Redrawn here, after the reference's composition."""
    W, H = 112 * S, 190 * S
    cv = Canvas(W, H, background=INK_DEEP)
    base = H * 0.83                                    # the sill the cat sits on
    hz = base - 6                                      # the far horizon, just above it
    # sky: dark at the top, a halftone glow rising from the city below
    sky = lambda x, y: 0.04 + 0.62 * smooth(H * 0.05, hz, y) ** 1.6 + 0.04 * fbm(x / 40, y / 40, 1)
    cv.halftone(sky, CREAM_DIM, cell=3.2, angle=45, max_r=0.55, bounds=(0, 0, W, hz))
    cv.stars(120, CREAM, bounds=(0, 0, W, hz * 0.6), seed=5, rmax=0.9,
             density=lambda x, y: 1.1 - y / hz)
    # the far city: a row of distant towers in soft charcoal against the glow,
    # taller ones with antennas and a red light, rows of tiny lit windows
    rng = random.Random(21)
    x = -2
    while x < W:
        w = rng.uniform(7, 15)
        tall = rng.random() < 0.28
        h = rng.uniform(14, 30) if tall else rng.uniform(5, 14)
        top = hz - h
        shade = "#1d1b18" if rng.random() < 0.5 else "#262420"
        cv.rect(x, top, w, h + 8, shade)
        if tall and rng.random() < 0.6:                          # a stepped crown
            cv.rect(x + w * 0.25, top - 4, w * 0.5, 4.5, shade)
        if tall and rng.random() < 0.5:                          # an antenna and its light
            ax = x + w / 2
            cv.rect(ax - 0.4, top - 12, 0.8, 9, shade)
            cv.circle(ax, top - 12, 1.0, RED)
        for wy in range(int(top) + 2, int(hz) + 4, 3):           # windows: tiny lit dots in rows
            for wx in range(int(x) + 2, int(x + w) - 1, 3):
                if rng.random() < 0.32:
                    cv.rect(wx, wy, 1.1, 1.3, CREAM if rng.random() < 0.6 else CREAM_DIM)
        x += w + rng.uniform(0.5, 3)
    # the sill: a ledge with halftone shading, its front edge lit
    cv.rect(0, base, W, H - base, INK)
    cv.halftone(lambda x, y: 0.30 + 0.35 * smooth(base, H, y), CREAM_DIM, cell=3.0, angle=0, max_r=0.45,
                bounds=(0, base + 3, W, H))
    cv.rect(0, base, W, 2.2, CREAM_DIM)
    cv.rect(0, base + 12, W, 1, "#3a3631")
    # the window frame down the left: a shaded post with a lit edge
    cv.rect(0, 0, 16, base, INK)
    cv.halftone(lambda x, y: 0.45, CREAM_DIM, cell=3.0, angle=45, max_r=0.45, bounds=(0, 0, 14, base))
    cv.rect(14, 0, 2, base, CREAM_DIM)

    # the cat, from behind: a round head on a short neck, shoulders sloping
    # out in one smooth line to round haunches, ears up, the tail curling up
    # close at its side. Solid black.
    cx = W * 0.54
    # slim: the haunches only about a third wider than the head
    body = (f"M{cx - 20},{base} "
            f"C{cx - 24},{base - 18} {cx - 21},{base - 44} {cx - 16},{base - 60} "
            f"C{cx - 13},{base - 70} {cx - 10},{base - 76} {cx - 9},{base - 82} "
            f"L{cx + 9},{base - 82} "
            f"C{cx + 10},{base - 76} {cx + 13},{base - 70} {cx + 16},{base - 60} "
            f"C{cx + 21},{base - 44} {cx + 24},{base - 18} {cx + 20},{base} Z")
    cv.path(body, fill=INK_DEEP)
    hy = base - 94
    cv.raw(f'<ellipse cx="{cx}" cy="{hy}" rx="15" ry="14" fill="{INK_DEEP}"/>')
    cv.polygon([(cx - 14, hy - 3), (cx - 11, hy - 24), (cx - 3, hy - 12)], INK_DEEP)
    cv.polygon([(cx + 14, hy - 3), (cx + 11, hy - 24), (cx + 3, hy - 12)], INK_DEEP)
    # the tail: out along the sill, then curling up by its side
    # (thicker, and curling up high, against the bright sky, so it reads)
    cv.path(f"M{cx + 14},{base - 2} C{cx + 34},{base + 1} {cx + 41},{base - 16} {cx + 37},{base - 32} "
            f"C{cx + 34},{base - 42} {cx + 27},{base - 44} {cx + 26},{base - 37}", stroke=INK_DEEP, sw=8.5)
    cv.circle(cx + 26.5, base - 37, 4.3, INK_DEEP)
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
