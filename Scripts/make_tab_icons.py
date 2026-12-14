#!/usr/bin/env python3
"""Rasterises the Passport tab icons (outline and filled with cut-outs) into Assets.xcassets imagesets.

Geometry is the approved 28x28 line icon (stroke 1.7, round caps/joins), drawn at 25 pt in the tab bar.
Standard library only: shapes are distance fields, anti-aliased by supersampling, written as template PNGs.
Run by Scripts/generate_project.py; safe to run alone.
"""
import json, math, struct, zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / 'Trailstamp/Resources/Assets.xcassets'
STROKE = 1.7
CUT = 1.5  # width of the cut-out lines in the filled variant


def cubic(p0, p1, p2, p3, n=24):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append((u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
                    u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]))
    return pts


def circle(cx, cy, r, n=48):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n + 1)]


# Inner details as polylines (spine, globe, globe lines, bottom line).
DETAILS = [
    [(9.6, 3), (9.6, 25)],
    circle(16.4, 11.2, 3.7),
    [(12.7, 11.2), (20.1, 11.2)],
    cubic((16.4, 7.5), (14.7, 9.4), (14.7, 13.0), (16.4, 14.9)),
    cubic((16.4, 7.5), (18.1, 9.4), (18.1, 13.0), (16.4, 14.9)),
    [(13, 20), (19.8, 20)],
]
RX, RY, RW, RH, RR = 6.0, 3.0, 17.0, 22.0, 2.6


def seg_dist(px, py, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    l2 = dx * dx + dy * dy
    t = 0 if l2 == 0 else max(0, min(1, ((px - a[0]) * dx + (py - a[1]) * dy) / l2))
    return math.hypot(px - (a[0] + t * dx), py - (a[1] + t * dy))


def poly_dist(px, py, pts):
    return min(seg_dist(px, py, pts[i], pts[i + 1]) for i in range(len(pts) - 1))


def rrect_sdf(px, py):
    cx, cy = RX + RW / 2, RY + RH / 2
    qx = abs(px - cx) - (RW / 2 - RR)
    qy = abs(py - cy) - (RH / 2 - RR)
    return math.hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - RR


def covered(px, py, filled):
    if filled:
        if rrect_sdf(px, py) > 0:
            return False
        return all(poly_dist(px, py, p) > CUT / 2 for p in DETAILS)
    if abs(rrect_sdf(px, py)) <= STROKE / 2:
        return True
    return any(poly_dist(px, py, p) <= STROKE / 2 for p in DETAILS)


def render(scale, filled, ss=4):
    size = 25 * scale
    unit = 28 / size  # viewBox units per pixel
    rows = []
    for y in range(size):
        row = bytearray()
        for x in range(size):
            hits = 0
            for sy in range(ss):
                for sx in range(ss):
                    px = (x + (sx + 0.5) / ss) * unit
                    py = (y + (sy + 0.5) / ss) * unit
                    if (RX - 2 <= px <= RX + RW + 2 and RY - 2 <= py <= RY + RH + 2) and covered(px, py, filled):
                        hits += 1
            row += bytes((0, 0, 0, round(255 * hits / (ss * ss))))
        rows.append(bytes(row))
    return size, rows


def png(size, rows):
    raw = b''.join(b'\x00' + r for r in rows)
    def chunk(tag, data):
        c = struct.pack('>I', len(data)) + tag + data
        return c + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def write_all(force=False):
    for name, filled in (('TabPassport', False), ('TabPassportSelected', True)):
        folder = ASSETS / f'{name}.imageset'
        files = [f'{name}.png', f'{name}@2x.png', f'{name}@3x.png']
        if not force and all((folder / f).exists() for f in files) and (folder / 'Contents.json').exists():
            continue
        folder.mkdir(parents=True, exist_ok=True)
        for scale, filename in zip((1, 2, 3), files):
            (folder / filename).write_bytes(png(*render(scale, filled)))
        images = [{'idiom': 'universal', 'filename': f, 'scale': f'{s}x'} for s, f in zip((1, 2, 3), files)]
        (folder / 'Contents.json').write_text(json.dumps({
            'images': images, 'info': {'author': 'xcode', 'version': 1},
            'properties': {'template-rendering-intent': 'template'}}, indent=2))


if __name__ == '__main__':
    write_all(force=True)
