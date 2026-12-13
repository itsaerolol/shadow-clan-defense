"""The cliff and rock stone: original, painted by code, tiles both ways.

    python art/v1/scenery/make_stone.py

Writes stone_color.png, stone_normal.png, stone_rough.png (1024 px) beside this file. They are the
maps of shared/SceneryStone (a MaterialVariant). The colour map is light and nearly grey, so each
map's own rock colour tints it.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
HERE = Path(__file__).parent
rng = np.random.default_rng(12)

yy, xx = np.mgrid[0:N, 0:N] / N  # 0..1, wraps


def noise(cells_x, cells_y):
    """Tileable value noise, 0..1."""
    g = rng.random((cells_y, cells_x))
    x, y = xx * cells_x, yy * cells_y
    x0, y0 = x.astype(int), y.astype(int)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    x0, y0 = x0 % cells_x, y0 % cells_y
    x1, y1 = (x0 + 1) % cells_x, (y0 + 1) % cells_y
    top = g[y0, x0] * (1 - fx) + g[y0, x1] * fx
    bot = g[y1, x0] * (1 - fx) + g[y1, x1] * fx
    return top * (1 - fy) + bot * fy


def fractal(cells, octaves, gain=0.55):
    out, amp, total = 0.0, 1.0, 0.0
    for o in range(octaves):
        out = out + noise(cells * 2 ** o, cells * 2 ** o) * amp
        total += amp
        amp *= gain
    return out / total


def voronoi(cols, rows, x, y, jitter=0.9, tall=1.0):
    """Toroidal cells: nearest id and distance to the nearest edge (roughly, in tile units)."""
    pts_x = (np.arange(cols)[None, :] + 0.5 + (rng.random((rows, cols)) - 0.5) * jitter) / cols
    pts_y = (np.arange(rows)[:, None] + 0.5 + (rng.random((rows, cols)) - 0.5) * jitter) / rows
    cx = np.floor(x * cols).astype(int)
    cy = np.floor(y * rows).astype(int)
    best = np.full((N, N), 9.0)
    second = np.full((N, N), 9.0)
    ident = np.zeros((N, N), int)
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            ix, iy = (cx + dx) % cols, (cy + dy) % rows
            ox = x - pts_x[iy, ix]
            oy = y - pts_y[iy, ix]
            ox -= np.round(ox)
            oy -= np.round(oy)
            d = np.hypot(ox, oy * tall)
            nearer = d < best
            second = np.where(nearer, best, np.minimum(second, d))
            ident = np.where(nearer, iy * cols + ix, ident)
            best = np.where(nearer, d, best)
    return ident, second - best


# Bent coordinates, so no seam runs straight.
wx = (xx + (fractal(5, 4) - 0.5) * 0.055) % 1
wy = (yy + (fractal(5, 4) - 0.5) * 0.055) % 1

# Big broken blocks, much wider than tall, then a few chips inside them.
big, big_edge = voronoi(4, 6, wx, wy, 0.95, 1.8)
small, small_edge = voronoi(8, 12, (wx + 0.013) % 1, (wy + 0.007) % 1, 0.95, 1.6)


# Every block is a little lighter or darker than the next.
big_tone = rng.random(4 * 6)[big]
small_tone = rng.random(8 * 12)[small]

# Strata: layers of uneven thickness, bent a little, each standing proud of the one below.
cuts = np.sort(np.concatenate([[0.0], (np.arange(1, 7) + (rng.random(6) - 0.5) * 0.7) / 7, [1.0]]))
sy_bent = (yy + (fractal(3, 3) - 0.5) * 0.09) % 1
layer = np.searchsorted(cuts, sy_bent, side="right") - 1
layer = np.clip(layer, 0, len(cuts) - 2)
into = (sy_bent - cuts[layer]) / (cuts[layer + 1] - cuts[layer])  # 0 top of a layer, 1 its foot
layer_tone = rng.random(len(cuts) - 1)[layer]
under = np.clip(1 - into * (cuts[layer + 1] - cuts[layer]) / 0.014, 0, 1)  # the shade under a shelf
lip_y = np.clip(1 - (1 - into) * (cuts[layer + 1] - cuts[layer]) / 0.010, 0, 1)  # its lit front edge
shelf = np.clip(fractal(5, 3) * 2.6 - 0.7, 0, 1)  # shelves fade in and out along their length

# Seams: only some open, and they thin out along their length.
open_big = np.clip((fractal(5, 3) - 0.50) * 5, 0, 1)
open_small = np.clip((fractal(9, 3) - 0.62) * 5, 0, 1)
crack_big = np.clip(1 - big_edge / 0.008, 0, 1) * open_big
crack_small = np.clip(1 - small_edge / 0.005, 0, 1) * open_small

grain = fractal(64, 3)
mottle = fractal(4, 5, 0.6)

# Relief is only the shelves, a soft unevenness and the open cracks. Blocks get no tilt of their own:
# any step or bevel along a block edge lights up as a pale line.
height = (into ** 2 * shelf * 0.009
          + (mottle - 0.5) * 0.05 + (grain - 0.5) * 0.006
          - crack_big * 0.006 - crack_small * 0.002)

# Colour: flat faces a little apart in tone, soft lichen-like patches, dark seams and the shade under
# each shelf. No pale edge lines: they read as marble veins on a lit face.
tone = (0.875
        + (big_tone - 0.5) * 0.055
        + (small_tone - 0.5) * 0.025
        + (layer_tone - 0.5) * 0.10
        + (mottle - 0.5) * 0.08
        + (grain - 0.5) * 0.10)
tone = tone - under * shelf * 0.24 + lip_y * shelf * 0.035
pale = np.clip((fractal(11, 4) - 0.60) * 6, 0, 1)
dim = np.clip((fractal(8, 4) - 0.62) * 6, 0, 1)
tone = tone + pale * 0.045 - dim * 0.055
tone = tone * (1 - crack_big * 0.27) * (1 - crack_small * 0.13)
tone = np.clip(tone, 0.40, 1.0)

warm = (fractal(3, 3) - 0.5) * 0.06
rgb = np.stack([tone + warm * 0.5, tone, tone - warm * 0.7], axis=-1)
Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(HERE / "stone_color.png", optimize=True)

# Normal map, OpenGL (+Y up the image).
strength = N * 0.22
dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5 * strength
dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5 * strength
dx, dy = np.clip(dx, -1.6, 1.6), np.clip(dy, -1.6, 1.6)
normal = np.stack([-dx, dy, np.ones_like(dx)], axis=-1)
normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
Image.fromarray(((normal * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(HERE / "stone_normal.png", optimize=True)

rough = np.clip(0.97 + (grain - 0.5) * 0.06, 0, 1)
Image.fromarray((rough * 255 + 0.5).astype(np.uint8), "L").resize((256, 256)).save(HERE / "stone_rough.png", optimize=True)
print("mean tone", round(float(tone.mean()), 3))
