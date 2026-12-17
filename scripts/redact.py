#!/usr/bin/env python3
"""Pixelate regions of a screenshot before it goes into the repo.

  scripts/redact.py in.png out.png X,Y,W,H [X,Y,W,H ...] [--block N]

Each region (in the PNG's own pixels) is replaced by blocks of N pixels
(default 20, taller than the phone's text at 2x) filled with the block's
average colour, so names, addresses and MACs there cannot be read back.
Pure Python: the phone has no PIL or ImageMagick. Reads 8-bit RGB/RGBA,
non-interlaced PNGs (what grim writes); writes RGBA.
"""
import struct
import sys
import zlib


def read_png(path):
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        sys.exit(f"{path}: not a PNG")
    pos, idat, hdr = 8, b"", None
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        pos += 12 + n
        if kind == b"IHDR":
            hdr = struct.unpack(">IIBBBBB", body)
        elif kind == b"IDAT":
            idat += body
        elif kind == b"IEND":
            break
    w, h, depth, ctype, _, _, interlace = hdr
    if depth != 8 or ctype not in (2, 6) or interlace:
        sys.exit(f"{path}: need 8-bit RGB/RGBA, non-interlaced (got depth {depth}, type {ctype})")
    bpp = 3 if ctype == 2 else 4
    raw, stride = zlib.decompress(idat), w * bpp
    rows, prev = [], bytearray(stride)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0
            b = prev[i]
            c = prev[i - bpp] if i >= bpp else 0
            if f == 1:
                line[i] = (line[i] + a) & 255
            elif f == 2:
                line[i] = (line[i] + b) & 255
            elif f == 3:
                line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    if bpp == 3:   # to RGBA
        rows = [bytearray(b for i in range(0, stride, 3) for b in (*r[i:i + 3], 255)) for r in rows]
    return w, h, rows


def write_png(path, w, h, rows):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    raw = b"".join(b"\x00" + bytes(r) for r in rows)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 9)))
        f.write(chunk(b"IEND", b""))


def pixelate(rows, w, h, x0, y0, rw, rh, block):
    x1, y1 = min(w, x0 + rw), min(h, y0 + rh)
    for by in range(max(0, y0), y1, block):
        for bx in range(max(0, x0), x1, block):
            ys, xs = range(by, min(by + block, y1)), range(bx, min(bx + block, x1))
            n, acc = len(ys) * len(xs), [0, 0, 0, 0]
            for y in ys:
                r = rows[y]
                for x in xs:
                    for k in range(4):
                        acc[k] += r[x * 4 + k]
            avg = bytes(v // n for v in acc)
            for y in ys:
                for x in xs:
                    rows[y][x * 4:x * 4 + 4] = avg


def main(argv):
    block = 20
    if "--block" in argv:
        i = argv.index("--block")
        block = int(argv[i + 1])
        del argv[i:i + 2]
    if len(argv) < 3:
        sys.exit(__doc__)
    src, dst, regions = argv[0], argv[1], argv[2:]
    w, h, rows = read_png(src)
    for reg in regions:
        x, y, rw, rh = (int(v) for v in reg.split(","))
        pixelate(rows, w, h, x, y, rw, rh, block)
    write_png(dst, w, h, rows)
    print(f"{dst}: {len(regions)} region(s) pixelated, {block} px blocks")


if __name__ == "__main__":
    main(sys.argv[1:])
