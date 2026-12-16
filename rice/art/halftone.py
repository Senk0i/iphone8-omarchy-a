"""Tiny halftone/pixel-art toolkit: builds SVG, rasterized with rsvg-convert.

Pure Python (the phone has no PIL or numpy). Everything is deterministic:
the same script always produces the same PNG, so the art can be regenerated
from the repo instead of being stored as opaque binaries only.
"""
import math
import random
import subprocess
from pathlib import Path

# The halftone palette, mirroring themes/halftone/colors.toml.
INK = "#161513"        # charcoal paper
INK_DEEP = "#0a0a09"
CREAM = "#e6dcc4"
CREAM_DIM = "#b9af98"
RED = "#c4473a"
RED_DEEP = "#7e2a22"
RED_DARK = "#4a1b16"


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def smooth(edge0, edge1, x):
    t = clamp((x - edge0) / (edge1 - edge0))
    return t * t * (3 - 2 * t)


class Canvas:
    def __init__(self, width, height, background=INK):
        self.w, self.h = width, height
        self.parts = []
        self.defs = []
        if background:
            self.rect(0, 0, width, height, background)

    # -- primitives --------------------------------------------------------
    def rect(self, x, y, w, h, fill, stroke=None, sw=0, extra=""):
        s = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        self.parts.append(f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" fill="{fill}"{s} {extra}/>')

    def circle(self, cx, cy, r, fill, extra=""):
        self.parts.append(f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{r:.2f}" fill="{fill}" {extra}/>')

    def path(self, d, fill="none", stroke=None, sw=1, extra=""):
        s = f' stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"' if stroke else ""
        self.parts.append(f'<path d="{d}" fill="{fill}"{s} {extra}/>')

    def polygon(self, pts, fill, extra=""):
        p = " ".join(f"{x:.2f},{y:.2f}" for x, y in pts)
        self.parts.append(f'<polygon points="{p}" fill="{fill}" {extra}/>')

    def raw(self, svg):
        self.parts.append(svg)

    def clip(self, cid, inner_svg):
        """Register a clipPath; returns the attribute to use it."""
        self.defs.append(f'<clipPath id="{cid}">{inner_svg}</clipPath>')
        return f'clip-path="url(#{cid})"'

    def group(self, attrs=""):
        """Context manager-ish: returns (open, close) markers."""
        self.parts.append(f"<g {attrs}>")
        return self

    def end(self):
        self.parts.append("</g>")

    # -- halftone ------------------------------------------------------------
    def halftone(self, field, color, cell=6.0, angle=45.0, max_r=0.62,
                 bounds=None, min_r=0.35):
        """Dots on a rotated grid; field(x, y) -> darkness 0..1 picks the size.

        Area-correct: radius grows with sqrt(darkness) so tone reads evenly.
        """
        x0, y0, x1, y1 = bounds or (0, 0, self.w, self.h)
        a = math.radians(angle)
        ca, sa = math.cos(a), math.sin(a)
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        span = math.hypot(x1 - x0, y1 - y0) / 2 + cell
        n = int(span / cell) + 1
        out = []
        for i in range(-n, n + 1):
            for j in range(-n, n + 1):
                u, v = i * cell, j * cell
                x = cx + u * ca - v * sa
                y = cy + u * sa + v * ca
                if x < x0 - cell or x > x1 + cell or y < y0 - cell or y > y1 + cell:
                    continue
                d = field(x, y)
                if d <= 0:
                    continue
                r = cell * max_r * math.sqrt(clamp(d))
                if r >= min_r:
                    out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.2f}"/>')
        self.parts.append(f'<g fill="{color}">' + "".join(out) + "</g>")

    def stars(self, count, color, bounds=None, seed=7, rmax=1.4, density=None):
        rng = random.Random(seed)
        x0, y0, x1, y1 = bounds or (0, 0, self.w, self.h)
        for _ in range(count):
            x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
            if density and rng.random() > density(x, y):
                continue
            r = rng.uniform(0.4, rmax)
            self.circle(x, y, r, color)

    def sparkle(self, x, y, size, color, sw=1.6):
        """A four-point twinkle, as in comic night skies."""
        s = size
        self.path(f"M{x},{y-s} Q{x+s*0.12},{y-s*0.12} {x+s},{y} Q{x+s*0.12},{y+s*0.12} {x},{y+s} "
                  f"Q{x-s*0.12},{y+s*0.12} {x-s},{y} Q{x-s*0.12},{y-s*0.12} {x},{y-s} Z", fill=color)

    # -- output -------------------------------------------------------------
    def svg(self):
        defs = f"<defs>{''.join(self.defs)}</defs>" if self.defs else ""
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}">{defs}{"".join(self.parts)}</svg>')

    def save(self, png_path, keep_svg=False):
        png_path = Path(png_path)
        png_path.parent.mkdir(parents=True, exist_ok=True)
        svg_path = png_path.with_suffix(".svg")
        svg_path.write_text(self.svg())
        subprocess.run(["rsvg-convert", "-o", str(png_path), str(svg_path)], check=True)
        if not keep_svg:
            svg_path.unlink()
        return png_path


# -- shape helpers (signed-distance style, negative = inside) ---------------
def d_circle(x, y, cx, cy, r):
    return math.hypot(x - cx, y - cy) - r


def cloud_field(x, y, puffs):
    """Union of soft puffs -> 0..1 'inside-ness' with a shaded underside."""
    best = -1e9
    for (cx, cy, r) in puffs:
        best = max(best, 1 - math.hypot(x - cx, y - cy) / r)
    return best


def fbm(x, y, seed=0, octaves=3):
    """Cheap value noise for texture (paper grain, cloud edges)."""
    def h(ix, iy):
        n = ix * 374761393 + iy * 668265263 + seed * 2147483647
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xFFFF) / 0xFFFF

    def vnoise(x, y):
        ix, iy = math.floor(x), math.floor(y)
        fx, fy = x - ix, y - iy
        sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a, b = h(ix, iy), h(ix + 1, iy)
        c, d = h(ix, iy + 1), h(ix + 1, iy + 1)
        return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy

    total, amp, freq, norm = 0.0, 1.0, 1.0, 0.0
    for _ in range(octaves):
        total += vnoise(x * freq, y * freq) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.0
    return total / norm
