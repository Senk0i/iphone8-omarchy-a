#!/usr/bin/env python3
"""Pixel-art koi (3 tail frames, 2 colourways), a lily pad and the pond's
halftone water, for the Main page. Sprites are tiny on purpose: QML scales
them up with smooth: false, so the pixels stay crisp.

Usage: koi.py <assets dir>
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from halftone import Canvas, clamp, fbm

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "assets")

# Top-down koi facing right, 24x11. Tail on the left, three swing frames.
# . empty  w cream body  r red patch  o orange patch  f fin (pale)  e eye
# k dark outline/shadow
BODY = [
    "........................",
    "..........ff............",
    "......kkkkkkkkkkk.......",
    "....kkwwwwwrrrrwwkk.....",
    "..kkwwwrrrrrrwwwwwwkk...",
    "kkwwwwwrrrrwwwwwoowwwek.",
    "..kkwwwwwwwwwwoooowwwk..",
    "....kkwwwwwrrrwwwwwkk...",
    "......kkkkkkkkkkkkk.....",
    "..........ff............",
    "........................",
]
TAILS = [  # three frames, drawn over columns 0..5
    ["......", "......", "......", "kk....", "ffk...", "ffk...", "ffk...", "kk....", "......", "......", "......"],
    ["......", "......", "fk....", "ffk...", "ffk...", ".fk...", "......", "......", "......", "......", "......"],
    ["......", "......", "......", "......", "......", ".fk...", "ffk...", "ffk...", "fk....", "......", "......"],
]
PALETTES = {
    "a": {"w": "#efe6d1", "r": "#c4473a", "o": "#d98a4e", "f": "#d8cdb2", "e": "#161513", "k": "#3a332c"},
    "b": {"w": "#c4473a", "r": "#efe6d1", "o": "#e0a08f", "f": "#e0a08f", "e": "#161513", "k": "#4a1b16"},
}


def sprite(grid, colors):
    h, w = len(grid), len(grid[0])
    c = Canvas(w, h, background=None)
    for y, row in enumerate(grid):
        for x, ch in enumerate(row):
            if ch in colors:
                c.rect(x, y, 1, 1, colors[ch], extra='shape-rendering="crispEdges"')
    return c


def koi_frame(tail):
    grid = [list(r) for r in BODY]
    # Clear the old tail area and paint this frame's tail.
    for y in range(len(grid)):
        for x in range(6):
            if grid[y][x] in "kf" and x < 2:
                grid[y][x] = "."
            if tail[y][x] != ".":
                grid[y][x] = tail[y][x]
    return ["".join(r) for r in grid]


for name, pal in PALETTES.items():
    for i, tail in enumerate(TAILS):
        sprite(koi_frame(tail), pal).save(OUT / f"koi-{name}-{i}.png")

# Lily pad, 16x16: a disc with a notch and a vein, plus a cream bud.
lily = Canvas(16, 16, background=None)
for y in range(16):
    for x in range(16):
        dx, dy = x - 7.5, y - 7.5
        r = math.hypot(dx, dy)
        ang = math.degrees(math.atan2(dy, dx))
        if r <= 7.6 and not (-4 < ang < 9 and r > 0.8):        # a thin notch, as real pads have
            col = "#8fa06a" if r < 6.4 else "#6b7d4f"
            if abs(dy - dx * 0.35) < 0.6 and r < 6.5:           # a vein
                col = "#6b7d4f"
            lily.rect(x, y, 1, 1, col, extra='shape-rendering="crispEdges"')
for (x, y, col) in [(4, 5, "#efe6d1"), (5, 5, "#efe6d1"), (4, 4, "#e0a08f"), (5, 6, "#efe6d1")]:
    lily.rect(x, y, 1, 1, col, extra='shape-rendering="crispEdges"')
lily.save(OUT / "lily.png")

# Pond water: charcoal with a faint halftone shimmer, at 2x the card size
# (the card is ~340 points wide; the screen is scale 2).
W, H = 680, 320
pond = Canvas(W, H, "#121110")


def shimmer(x, y):
    n = fbm(x / 70, y / 30, seed=9)
    band = 0.5 + 0.5 * math.sin(y / 9 + n * 6)
    return clamp((band - 0.55) * 1.4) * 0.5


pond.halftone(shimmer, "#26231f", cell=7, angle=0, max_r=0.55)
pond.save(OUT / "pond.png")
print("koi sprites, lily pad and pond written to", OUT)
