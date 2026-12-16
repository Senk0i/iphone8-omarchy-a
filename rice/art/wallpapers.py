#!/usr/bin/env python3
"""More wallpapers for the halftone theme (750x1334, iPhone 8), drawn here:
  2-halftone-rain-city   a rainy night city under a big red moon
  3-halftone-sun-waves   a red sun going down into halftone waves
  4-halftone-koi         a koi pond from above, ripples spreading

    python3 wallpapers.py   -> managed/.config/omarchy/themes/halftone/backgrounds/
"""
import math
import random
from pathlib import Path

from halftone import (Canvas, INK, INK_DEEP, CREAM, CREAM_DIM, RED, RED_DEEP, RED_DARK,
                      smooth, clamp, fbm)

OUT = Path(__file__).resolve().parents[2] / "managed/.config/omarchy/themes/halftone/backgrounds"
W, H = 750, 1334


def rain_city():
    rng = random.Random(21)
    c = Canvas(W, H, INK_DEEP)
    # sky lifting to a hazy horizon
    c.halftone(lambda x, y: 0.10 + 0.35 * smooth(200, 1000, y) + 0.06 * fbm(x / 90, y / 90, 4),
               CREAM_DIM, cell=7, angle=45, max_r=0.5)
    # the moon: red disc, its lower half in halftone
    mx, my, mr = 470, 430, 210
    c.circle(mx, my, mr, RED_DARK)
    c.halftone(lambda x, y: (math.hypot(x - mx, y - my) < mr) * (0.35 + 0.6 * smooth(my + mr, my - mr, y)),
               RED, cell=6, angle=30, max_r=0.62, bounds=(mx - mr, my - mr, mx + mr, my + mr))
    # skyline: three rows, darker and taller to the front
    for row, (lo, hi, col, lit) in enumerate([(440, 640, "#2a2723", 0.22), (520, 780, INK, 0.45), (300, 560, INK_DEEP, 0.7)]):
        x = -20
        while x < W:
            w = rng.uniform(70, 150); h = rng.uniform(lo, hi)
            top = H - h
            c.rect(x, top, w, h, col)
            ww, wh = (5, 7) if row < 2 else (10, 14)
            gx, gy = ww * 2.2, wh * 1.8
            for i in range(int((w - 12) // gx)):
                for j in range(int((h - 20) // gy)):
                    if rng.random() < lit * (0.5 + 0.5 * (j % 7 != 0)):
                        c.rect(x + 8 + i * gx, top + 12 + j * gy, ww, wh, CREAM if rng.random() < 0.7 else CREAM_DIM)
            if row == 1 and rng.random() < 0.5:
                ax = x + w / 2
                c.rect(ax - 1.5, top - 60, 3, 60, INK)
                c.circle(ax, top - 60, 3.5, RED)
            x += w + rng.uniform(-10, 8)
    # rain over everything
    for _ in range(700):
        x0, y0 = rng.uniform(0, W + 60), rng.uniform(0, H)
        ln = rng.uniform(18, 46)
        c.path(f"M{x0:.0f},{y0:.0f} l{-ln * 0.25:.1f},{ln:.1f}", stroke=CREAM if rng.random() < 0.3 else CREAM_DIM,
               sw=1.4, extra='opacity="0.55"')
    c.save(OUT / "2-halftone-rain-city.png")


def sun_waves():
    rng = random.Random(8)
    c = Canvas(W, H, INK)
    c.stars(180, CREAM_DIM, bounds=(0, 0, W, 560), seed=3, rmax=1.2, density=lambda x, y: 1 - y / 560)
    # sun, banded like an old print, sitting on the horizon
    sx, sy, sr, hz = 375, 700, 250, 760
    c.circle(sx, sy, sr, RED)
    for k in range(7):
        y = sy + 40 + k * 26
        c.rect(sx - sr, y, 2 * sr, 6 + k * 2.2, INK)
    c.rect(0, hz, W, H - hz, INK_DEEP)
    # waves: rows of crests, halftone in their troughs, larger toward us
    for r in range(13):
        y0 = hz + 12 + r * r * 3.6 + r * 14
        amp = 6 + r * 2.4
        lam = 60 + r * 16
        ph = rng.uniform(0, 6.28)
        pts = " ".join(f"L{x},{y0 + amp * math.sin(x / lam * 6.28 + ph):.1f}" for x in range(0, W + 10, 10))
        c.path(f"M0,{y0 + amp * math.sin(ph):.1f} {pts} L{W},{H} L0,{H} Z", fill=INK_DEEP)
        c.path(f"M0,{y0 + amp * math.sin(ph):.1f} {pts}", stroke=CREAM if r % 3 else CREAM_DIM, sw=1.6 + r * 0.18)
        c.halftone(lambda x, y, y0=y0, a=amp, l=lam, p=ph: 0.5 * smooth(y0 + a * math.sin(x / l * 6.28 + p) + 4,
                                                                         y0 + a * math.sin(x / l * 6.28 + p) + 30 + r * 3, y)
                   * (y > y0 + a * math.sin(x / l * 6.28 + p) + 3), CREAM_DIM, cell=4 + r * 0.35, angle=45, max_r=0.45,
                   bounds=(0, y0 - amp, W, min(H, y0 + amp + 34 + r * 3)))
    # the sun's path on the water
    for k in range(26):
        y = hz + 8 + k * 9 + k * k * 0.5
        w = 60 + k * 5 * rng.uniform(0.6, 1.1)
        c.rect(sx - w / 2 + rng.uniform(-20, 20), y, w, 2.5 + k * 0.12, RED_DEEP if k % 2 else RED)
    c.save(OUT / "3-halftone-sun-waves.png")


def koi_pond():
    rng = random.Random(5)
    c = Canvas(W, H, INK_DEEP)
    # deep water, lighter in patches
    c.halftone(lambda x, y: 0.12 + 0.22 * fbm(x / 160, y / 160, 9), CREAM_DIM, cell=7, angle=45, max_r=0.5)
    # ripple rings
    for cx, cy, n in ((210, 380, 6), (560, 900, 7), (320, 1180, 4)):
        for k in range(n):
            c.circle(cx, cy, 22 + k * 30, "none", extra=f'stroke="{CREAM_DIM}" stroke-width="{2.2 - k * 0.25:.2f}" opacity="{1 - k / n:.2f}"')

    def koi(x, y, ang, s, spots):
        g = f'<g transform="translate({x},{y}) rotate({ang}) scale({s})">'
        body = "M0,-90 C34,-70 36,10 14,70 C8,88 4,100 0,104 C-4,100 -8,88 -14,70 C-36,10 -34,-70 0,-90 Z"
        tail = "M0,98 C20,118 34,150 22,170 C10,150 4,130 0,120 C-4,130 -10,150 -22,170 C-34,150 -20,118 0,98 Z"
        fins = "M24,-30 C60,-20 64,4 40,0 Z M-24,-30 C-60,-20 -64,4 -40,0 Z"
        c.raw(g + f'<path d="{tail}" fill="{CREAM}" opacity="0.9"/><path d="{fins}" fill="{CREAM}" opacity="0.85"/>'
              f'<path d="{body}" fill="{CREAM}"/>')
        for sx, sy, sr in spots:
            c.raw(f'<ellipse cx="{sx}" cy="{sy}" rx="{sr}" ry="{sr * 1.3}" fill="{RED}"/>')
        c.raw(f'<circle cx="9" cy="-68" r="3" fill="{INK_DEEP}"/><circle cx="-9" cy="-68" r="3" fill="{INK_DEEP}"/></g>')

    koi(250, 560, 160, 1.5, [(0, -55, 16), (10, 0, 14), (-8, 40, 10)])
    koi(520, 760, -25, 1.25, [(-4, -30, 18), (8, 30, 12)])
    koi(180, 1020, 70, 0.9, [(0, -50, 14), (0, 20, 16)])
    # lily pads, notched, with a halftone shade
    for px, py, pr in ((610, 300, 92), (90, 760, 70), (640, 1180, 110), (420, 1260, 60)):
        notch = rng.uniform(0, 360)
        a0, a1 = math.radians(notch + 12), math.radians(notch - 12)
        d = (f"M{px},{py} L{px + pr * math.cos(a0):.1f},{py + pr * math.sin(a0):.1f} "
             f"A{pr},{pr} 0 1 1 {px + pr * math.cos(a1):.1f},{py + pr * math.sin(a1):.1f} Z")
        c.path(d, fill="#55603f")
        c.halftone(lambda x, y, px=px, py=py, pr=pr: (math.hypot(x - px, y - py) < pr - 3) * 0.5 * smooth(py - pr, py + pr, y),
                   INK_DEEP, cell=5, angle=45, max_r=0.5, bounds=(px - pr, py - pr, px + pr, py + pr))
        c.path(d, stroke=INK_DEEP, sw=2)
    c.save(OUT / "4-halftone-koi.png")


if __name__ == "__main__":
    rain_city()
    sun_waves()
    koi_pond()
