"""Paints the character proof's classic clothing and face templates (ART-2): Kaen (Fire ninja)
and the gaki oni. Original art, drawn by code: no source image is read.

Writes into this folder:
  kaen_shirt.png, kaen_pants.png, kaen_face.png
  gaki_shirt.png, gaki_pants.png, gaki_face.png
  preview.png  (all six on a checker, for review)

Shirt and pants are Roblox's 585 x 559 classic template. Faces are 256 x 256 decals.
Everything is drawn at 2x and scaled down for smooth edges. Transparent pixels show the body
colour underneath, so the oni's skin keeps its element colour.

Run: python art/characters/paint.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
S = 2  # supersampling
W, H = 585, 559

# Template faces: (x, y, w, h) in template pixels.
TORSO = {
    "up": (231, 8, 128, 64),
    "front": (231, 74, 128, 128),
    "right": (165, 74, 64, 128),
    "left": (361, 74, 64, 128),
    "back": (427, 74, 128, 128),
    "down": (231, 204, 128, 64),
}
# Limbs. On a shirt "R" is the right arm, on pants the right leg. Sides: front, outer, back, inner.
LIMB_R = {"up": (217, 289, 64, 64), "down": (217, 485, 64, 64), "inner": (19, 355, 64, 128), "back": (85, 355, 64, 128), "outer": (151, 355, 64, 128), "front": (217, 355, 64, 128)}
LIMB_L = {"up": (308, 289, 64, 64), "down": (308, 485, 64, 64), "front": (308, 355, 64, 128), "outer": (374, 355, 64, 128), "back": (440, 355, 64, 128), "inner": (506, 355, 64, 128)}
SIDES = ("front", "outer", "back", "inner")

# Palette (shared/Looks).
CLOTH = (38, 40, 48)
TRIM = (70, 74, 88)
FIRE = (226, 98, 42)
EMBER = (255, 170, 80)
SKIN = (232, 186, 150)
BONE = (228, 218, 190)
IRON = (92, 94, 100)
STRAW = (204, 172, 112)
HIDE = (214, 160, 60)
INK = (16, 16, 20)

rng = random.Random(7)


def shade(c, k):
    """k > 0 lightens toward white, k < 0 darkens toward black."""
    if k >= 0:
        return tuple(int(v + (255 - v) * k) for v in c[:3])
    return tuple(int(v * (1 + k)) for v in c[:3])


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


class Blend:
    """ImageDraw calls that composite over what is there. Drawing straight onto an RGBA image
    with a see-through colour replaces its alpha, which left the cloth see-through at the rims."""

    def __init__(self, img):
        self.img = img

    def _do(self, fn, *a, **k):
        tmp = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        getattr(ImageDraw.Draw(tmp), fn)(*a, **k)
        self.img.alpha_composite(tmp)

    def line(self, *a, **k):
        self._do("line", *a, **k)

    def polygon(self, *a, **k):
        self._do("polygon", *a, **k)

    def ellipse(self, *a, **k):
        self._do("ellipse", *a, **k)

    def rectangle(self, *a, **k):
        self._do("rectangle", *a, **k)


class Canvas:
    def __init__(self, w, h):
        self.img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        self.d = Blend(self.img)
        # Soft shading (folds, muscle, sockets) is drawn here and blurred on top at the end.
        self.soft = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        self.sd = Blend(self.soft)

    def box(self, b):
        x, y, w, h = b
        return round(x * S), round(y * S), round((x + w) * S), round((y + h) * S)

    def done(self, w, h):
        out = self.img.copy()
        out.alpha_composite(self.soft.filter(ImageFilter.GaussianBlur(2.2 * S)))
        return out.resize((w, h), Image.LANCZOS)


def fabric(cv, b, base, top=0.10, bottom=-0.22, grain=7, alpha=255):
    """A face of cloth: light from above, darker toward the bottom, woven noise."""
    x0, y0, x1, y1 = cv.box(b)
    w, h = x1 - x0, y1 - y0
    t = np.linspace(0, 1, h)[:, None]
    k = top + (bottom - top) * t
    col = np.array(base[:3], dtype=float)[None, None, :]
    light = np.where(k[..., None] >= 0, col + (255 - col) * k[..., None], col * (1 + k[..., None]))
    light = np.broadcast_to(light, (h, w, 3)).copy()
    noise = np.random.default_rng(rng.randrange(1 << 30)).normal(0, grain, (h, w, 1))
    # a faint weave: thin horizontal and vertical threads
    yy, xx = np.mgrid[0:h, 0:w]
    weave = ((yy // (2 * S)) % 2 == 0) * 2.5 - ((xx // (3 * S)) % 2 == 0) * 2.0
    arr = np.clip(light + noise + weave[..., None], 0, 255).astype(np.uint8)
    a = np.full((h, w, 1), alpha, dtype=np.uint8)
    tile = Image.fromarray(np.concatenate([arr, a], axis=2), "RGBA")
    cv.img.alpha_composite(tile, (x0, y0))


def edges(cv, b, depth=5, strength=0.45):
    """Darkens the rim of a face: the block's own edge reads as a soft crease."""
    x0, y0, x1, y1 = cv.box(b)
    tmp = Image.new("RGBA", cv.img.size, (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    for i in range(depth * S):
        a = int(255 * strength * (1 - i / (depth * S)) ** 2)
        td.rectangle([x0 + i, y0 + i, x1 - 1 - i, y1 - 1 - i], outline=(0, 0, 0, a))
    # Only where something is painted: a bare oni face keeps the body colour at its rim.
    tmp.putalpha(Image.fromarray(np.minimum(np.array(tmp.split()[3]), np.array(cv.img.split()[3]))))
    cv.img.alpha_composite(tmp)


def P(b, u, v):
    """A point at (u, v) in 0..1 inside face b, in canvas pixels."""
    x, y, w, h = b
    return ((x + u * w) * S, (y + v * h) * S)


def line(cv, b, pts, col, width, alpha=255, soft=False):
    d = cv.sd if soft else cv.d
    d.line([P(b, u, v) for u, v in pts], fill=rgba(col, alpha), width=max(1, int(width * S)), joint="curve")


def poly(cv, b, pts, col, alpha=255, outline=None):
    cv.d.polygon([P(b, u, v) for u, v in pts], fill=rgba(col, alpha), outline=outline)


def fold(cv, b, pts, base, width=1.6):
    """A cloth fold: a soft dark crease with a softer light ridge beside it, and a thin core."""
    line(cv, b, pts, shade(base, -0.7), width * 3.2, 170, True)
    line(cv, b, [(u + 0.05, v + 0.015) for u, v in pts], shade(base, 0.45), width * 2.2, 110, True)
    line(cv, b, pts, shade(base, -0.6), width * 0.5, 120)


def stitches(cv, b, a, c, col, n=10, alpha=170):
    for i in range(n):
        t0, t1 = i / n, (i + 0.5) / n
        p0 = (a[0] + (c[0] - a[0]) * t0, a[1] + (c[1] - a[1]) * t0)
        p1 = (a[0] + (c[0] - a[0]) * t1, a[1] + (c[1] - a[1]) * t1)
        line(cv, b, [p0, p1], col, 0.8, alpha)


def band(cv, b, v0, v1, col, light=0.18, dark=-0.35, grain=5):
    """A horizontal cloth band across a face (sash, cuff), shaded top to bottom."""
    x, y, w, h = b
    fabric(cv, (x, y + v0 * h, w, (v1 - v0) * h), col, light, dark, grain)
    line(cv, b, [(0, v0), (1, v0)], shade(col, -0.6), 1.0, 200)
    line(cv, b, [(0, v1), (1, v1)], shade(col, -0.7), 1.2, 220)


def wraps(cv, b, v0, v1, col, n=5):
    """Cloth wrapping round a limb: overlapping diagonal turns."""
    x, y, w, h = b
    fabric(cv, (x, y + v0 * h, w, (v1 - v0) * h), col, 0.12, -0.25, 6)
    step = (v1 - v0) / n
    for i in range(n + 1):
        v = v0 + i * step
        line(cv, b, [(0, v + step * 0.35), (1, v - step * 0.2)], shade(col, -0.6), 1.3, 190)
        line(cv, b, [(0, v + step * 0.45), (1, v - step * 0.1)], shade(col, 0.3), 0.7, 110)


# ── Kaen ───────────────────────────────────────────────────────────────────────────────────
def kaen_shirt():
    cv = Canvas(W, H)
    for name, b in TORSO.items():
        fabric(cv, b, CLOTH, 0.12 if name != "down" else -0.1, -0.2)
    f = TORSO["front"]
    # Cross collar, left over right: an inner layer of grey mesh in a deep V.
    vee = [(0.30, 0), (0.70, 0), (0.5, 0.52)]
    mesh = Canvas(W, H)
    poly(mesh, f, vee, TRIM)
    for i in range(-6, 14):  # chain mesh: a fine diamond grid, kept inside the V
        u = 0.2 + i * 0.045
        line(mesh, f, [(u, 0), (u + 0.3, 0.6)], shade(TRIM, -0.5), 0.6, 160)
        line(mesh, f, [(u + 0.3, 0), (u, 0.6)], shade(TRIM, -0.5), 0.6, 160)
    vmask = Image.new("L", mesh.img.size, 0)
    ImageDraw.Draw(vmask).polygon([P(f, u, v) for u, v in vee], fill=255)
    cv.img.paste(mesh.img, (0, 0), vmask)
    # Collar bands with fire piping.
    for side in (-1, 1):
        a, c = (0.5 + side * 0.22, 0), (0.5, 0.56)
        line(cv, f, [a, c], shade(CLOTH, -0.35), 6.0)
        line(cv, f, [(a[0] + side * 0.035, a[1]), (c[0] + side * 0.03, c[1] - 0.01)], FIRE, 1.4)
        line(cv, f, [(a[0] - side * 0.03, a[1]), (c[0] - side * 0.025, c[1])], shade(CLOTH, 0.25), 0.8, 160)
    # Chest folds, drawn toward the sash.
    for u in (0.16, 0.24, 0.78, 0.86):
        fold(cv, f, [(u, 0.35), (u + (0.05 if u < 0.5 else -0.05), 0.72)], CLOTH)
    # The obi: a fire sash with a knot on the right front and two tie ends.
    for name in ("front", "right", "left", "back"):
        band(cv, TORSO[name], 0.76, 0.98, FIRE)
        fold(cv, TORSO[name], [(0, 0.84), (1, 0.82)], FIRE, 1.0)
        fold(cv, TORSO[name], [(0, 0.92), (1, 0.93)], FIRE, 1.0)
    poly(cv, f, [(0.62, 0.74), (0.80, 0.72), (0.84, 0.99), (0.60, 0.99)], shade(FIRE, -0.1))
    line(cv, f, [(0.70, 0.73), (0.71, 0.99)], shade(FIRE, -0.55), 1.2, 200)
    # Back: an original clan crest (three flame tongues in a ring), faded into the cloth.
    bk = TORSO["back"]
    cx, cy, r = 0.5, 0.36, 0.2
    ring = [(cx + r * math.cos(t), cy + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 40)]
    line(cv, bk, ring, shade(FIRE, -0.25), 2.0, 200)
    for k, dx in enumerate((-0.07, 0, 0.07)):
        hgt = 0.24 if k == 1 else 0.17
        poly(cv, bk, [(cx + dx - 0.04, cy + 0.12), (cx + dx + 0.04, cy + 0.12), (cx + dx + 0.012, cy + 0.12 - hgt * 0.6), (cx + dx, cy + 0.12 - hgt)], shade(FIRE, -0.15), 210)
    fold(cv, bk, [(0.15, 0.62), (0.3, 0.72)], CLOTH)
    fold(cv, bk, [(0.85, 0.62), (0.7, 0.72)], CLOTH)
    stitches(cv, TORSO["up"], (0.05, 0.5), (0.95, 0.5), shade(CLOTH, 0.3), 14)
    for name, b in TORSO.items():
        edges(cv, b)
    # Sleeves: dark to the elbow, grey wraps on the forearm, a fire cuff. Hands stay bare.
    for limb in (LIMB_R, LIMB_L):
        for side in SIDES:
            b = limb[side]
            x, y, w, h = b
            fabric(cv, (x, y, w, h * 0.46), CLOTH, 0.10, -0.25)
            fold(cv, b, [(0.2, 0.08), (0.35, 0.40)], CLOTH, 1.2)
            fold(cv, b, [(0.75, 0.15), (0.62, 0.42)], CLOTH, 1.2)
            wraps(cv, b, 0.46, 0.78, TRIM, 4)
            band(cv, b, 0.78, 0.84, FIRE)
            edges(cv, (x, y, w, h * 0.84), 4, 0.4)
        fabric(cv, limb["up"], CLOTH, 0.15, -0.05)
        edges(cv, limb["up"])
    return cv.done(W, H)


def kaen_pants():
    cv = Canvas(W, H)
    for name, b in TORSO.items():
        fabric(cv, b, CLOTH, 0.05, -0.25)
    for name in ("front", "right", "left", "back"):
        band(cv, TORSO[name], 0.70, 0.98, FIRE)
        fold(cv, TORSO[name], [(0, 0.80), (1, 0.79)], FIRE, 1.0)
    f = TORSO["front"]
    poly(cv, f, [(0.60, 0.68), (0.80, 0.66), (0.86, 1.0), (0.58, 1.0)], shade(FIRE, -0.1))
    for name, b in TORSO.items():
        edges(cv, b)
    for limb in (LIMB_R, LIMB_L):
        for side in SIDES:
            b = limb[side]
            x, y, w, h = b
            # Loose trousers to below the knee.
            fabric(cv, (x, y, w, h * 0.58), CLOTH, 0.06, -0.3)
            fold(cv, b, [(0.25, 0.05), (0.3, 0.5)], CLOTH, 1.3)
            fold(cv, b, [(0.7, 0.1), (0.62, 0.52)], CLOTH, 1.3)
            fold(cv, b, [(0.1, 0.5), (0.9, 0.56)], CLOTH, 1.0)
            # Shin guards: grey wraps tied with fire cord.
            wraps(cv, b, 0.56, 0.86, TRIM, 4)
            line(cv, b, [(0.0, 0.62), (1.0, 0.70)], FIRE, 1.0, 230)
            line(cv, b, [(0.0, 0.76), (1.0, 0.82)], FIRE, 1.0, 230)
            # Split-toe tabi.
            fabric(cv, (x, y + h * 0.86, w, h * 0.14), INK, 0.12, -0.1, 4)
            if side == "front":
                line(cv, b, [(0.38, 0.88), (0.38, 1.0)], shade(INK, 0.3), 1.0, 200)
            edges(cv, b, 4, 0.4)
        fabric(cv, limb["down"], INK, 0.0, -0.1, 4)
        fabric(cv, limb["up"], CLOTH, 0.1, -0.1)
        edges(cv, limb["up"])
    return cv.done(W, H)


def face_base():
    cv = Canvas(256, 256)
    return cv, (0, 0, 256, 256)


def eye(cv, b, cx, side, tint, k=1.5):
    """An almond eye with a hard upper lid, a bright iris and a catch light. k: size."""
    sx = -1 if side == "L" else 1

    def Q(u, v):  # scale about the eye's centre
        return P(b, cx + (u - cx) * k, 0.47 + (v - 0.47) * k)
    pts = [(cx - 0.085, 0.47), (cx - 0.03, 0.43 - 0.012 * sx), (cx + 0.06, 0.44 + 0.006 * sx), (cx + 0.09, 0.475), (cx + 0.02, 0.505), (cx - 0.06, 0.50)]
    if sx > 0:
        pts = [(2 * cx - u, v) for u, v in pts]
    cv.d.polygon([Q(u, v) for u, v in pts], fill=(250, 246, 238, 255))
    cv.d.ellipse([Q(cx - 0.035, 0.435), Q(cx + 0.035, 0.505)], fill=rgba(tint))
    cv.d.ellipse([Q(cx - 0.018, 0.45), Q(cx + 0.018, 0.49)], fill=rgba(INK))
    cv.d.ellipse([Q(cx - 0.012 + 0.012 * sx, 0.445), Q(cx + 0.004 + 0.012 * sx, 0.462)], fill=(255, 255, 255, 235))
    cv.d.line([Q(u, v) for u, v in pts[:4]], fill=rgba(INK), width=int(3.4 * S * k), joint="curve")
    # Brow: thick, angled down toward the nose.
    bx = [(cx - 0.10 * sx, 0.355), (cx + 0.01 * sx, 0.36), (cx + 0.075 * sx, 0.385)]
    cv.d.line([Q(u, v) for u, v in bx], fill=(24, 20, 20, 255), width=int(6.5 * S * k), joint="curve")


def kaen_face():
    cv, b = face_base()
    eye(cv, b, 0.37, "L", (150, 60, 24))
    eye(cv, b, 0.63, "R", (150, 60, 24))
    # The mask: dark cloth from the bridge of the nose down, pulled taut with folds.
    pts = [(0.0, 0.56), (0.28, 0.545), (0.5, 0.53), (0.72, 0.545), (1.0, 0.56), (1.0, 1.0), (0.0, 1.0)]
    poly(cv, b, pts, CLOTH)
    x0, y0, x1, y1 = cv.box((0, 0.53 * 256, 256, 0.47 * 256))
    shadeimg = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadeimg)
    for i in range(y1 - y0):
        sd.line([(0, i), (x1 - x0, i)], fill=(0, 0, 0, int(80 * i / (y1 - y0))))
    mask_alpha = cv.img.crop((x0, y0, x1, y1)).split()[3]
    cv.img.paste(Image.alpha_composite(cv.img.crop((x0, y0, x1, y1)), Image.composite(shadeimg, Image.new("RGBA", shadeimg.size), mask_alpha)), (x0, y0))
    line(cv, b, [(0.0, 0.56), (0.28, 0.545), (0.5, 0.53), (0.72, 0.545), (1.0, 0.56)], shade(CLOTH, 0.35), 1.6, 200)
    for u0, u1 in ((0.30, 0.38), (0.70, 0.62), (0.44, 0.47), (0.56, 0.53)):
        fold(cv, b, [(u0, 0.60), (u1, 0.80)], CLOTH, 1.6)
    line(cv, b, [(0.5, 0.535), (0.5, 0.62)], shade(CLOTH, 0.3), 1.2, 120)  # the nose under the cloth
    return cv.done(256, 256)


# ── Gaki ───────────────────────────────────────────────────────────────────────────────────
def muscle(cv, b, pts, width=2.2, alpha=95):
    """Shading over bare skin: a soft dark crease and a soft light beside it. Any skin colour."""
    line(cv, b, pts, (30, 0, 0), width * 3.4, min(255, int(alpha * 1.5)), True)
    line(cv, b, [(u + 0.06, v + 0.02) for u, v in pts], (255, 240, 220), width * 2.0, 70, True)


def rope(cv, b, a, c, thick=0.07):
    """A twisted straw rope from a to c (face units)."""
    n = 14
    dx, dy = c[0] - a[0], c[1] - a[1]
    ln = math.hypot(dx, dy)
    nx, ny = -dy / ln * thick, dx / ln * thick
    poly(cv, b, [(a[0] + nx, a[1] + ny), (c[0] + nx, c[1] + ny), (c[0] - nx, c[1] - ny), (a[0] - nx, a[1] - ny)], STRAW)
    for i in range(n + 1):
        t = i / n
        p = (a[0] + dx * t, a[1] + dy * t)
        line(cv, b, [(p[0] + nx, p[1] + ny), (p[0] - nx + dx * 0.05, p[1] - ny + dy * 0.05)], shade(STRAW, -0.45), 1.2, 210)
        line(cv, b, [(p[0] + nx * 0.6 + dx * 0.02, p[1] + ny * 0.6 + dy * 0.02), (p[0] - nx * 0.2 + dx * 0.04, p[1] - ny * 0.2 + dy * 0.04)], shade(STRAW, 0.35), 0.8, 150)
    line(cv, b, [(a[0] + nx, a[1] + ny), (c[0] + nx, c[1] + ny)], shade(STRAW, -0.6), 1.0, 220)
    line(cv, b, [(a[0] - nx, a[1] - ny), (c[0] - nx, c[1] - ny)], shade(STRAW, -0.6), 1.0, 220)


def tiger(cv, b, v0, v1, ragged=True):
    """Tiger hide: warm yellow with black wavy stripes and a torn hem."""
    x, y, w, h = b
    fabric(cv, (x, y + v0 * h, w, (v1 - v0) * h), HIDE, 0.12, -0.25, 8)
    for i in range(6):
        u = 0.08 + i * 0.17 + rng.uniform(-0.03, 0.03)
        pts = [(u + 0.04 * math.sin(k * 1.7 + i), v0 + (v1 - v0) * k / 5) for k in range(6)]
        line(cv, b, pts, INK, 3.2 - (i % 2) * 1.0, 235)
    if ragged:
        hem = [(0, v1)]
        for k in range(1, 9):
            hem.append((k / 8 - 0.06, v1 + (0.06 if k % 2 else -0.01)))
        hem.append((1, v1))
        poly(cv, b, hem, shade(HIDE, -0.25))
    line(cv, b, [(0, v0), (1, v0)], shade(HIDE, -0.6), 1.2, 200)


def gaki_shirt():
    cv = Canvas(W, H)
    f, bk = TORSO["front"], TORSO["back"]
    # Bare torso, drawn as shading only: pecs, ribs, abs.
    for side in (-1, 1):
        muscle(cv, f, [(0.5, 0.18), (0.5 + side * 0.18, 0.40), (0.5 + side * 0.40, 0.36)], 2.6)
        muscle(cv, f, [(0.5 + side * 0.36, 0.48), (0.5 + side * 0.28, 0.58)], 1.6, 70)
    muscle(cv, f, [(0.5, 0.42), (0.5, 0.95)], 1.8, 85)
    for v in (0.55, 0.68, 0.81):
        muscle(cv, f, [(0.36, v), (0.64, v - 0.01)], 1.6, 75)
    muscle(cv, bk, [(0.5, 0.05), (0.5, 0.95)], 1.8, 80)
    for side in (-1, 1):
        muscle(cv, bk, [(0.5 + side * 0.1, 0.18), (0.5 + side * 0.36, 0.40), (0.5 + side * 0.30, 0.62)], 2.2, 80)
    for name, b in TORSO.items():
        edges(cv, b, 5, 0.3)
    # A straw rope over the left shoulder to the right hip, round the back.
    rope(cv, f, (0.18, -0.02), (0.84, 1.0), 0.07)
    rope(cv, bk, (0.82, -0.02), (0.16, 1.0), 0.07)
    rope(cv, TORSO["up"], (0.15, 0.0), (0.15, 1.0), 0.09)
    # Arms: bare, with iron bracers studded with rivets; dark claws on the hands.
    for limb in (LIMB_R, LIMB_L):
        for side in SIDES:
            b = limb[side]
            x, y, w, h = b
            muscle(cv, b, [(0.3, 0.12), (0.5, 0.30), (0.4, 0.42)], 1.8, 70)
            fabric(cv, (x, y + h * 0.56, w, h * 0.24), IRON, 0.25, -0.35, 6)
            line(cv, b, [(0, 0.56), (1, 0.56)], shade(IRON, -0.6), 1.2, 230)
            line(cv, b, [(0, 0.80), (1, 0.80)], shade(IRON, -0.7), 1.4, 230)
            for k in range(3):
                u = 0.2 + k * 0.3
                cv.d.ellipse([P(b, u - 0.05, 0.66), P(b, u + 0.05, 0.70)], fill=rgba(shade(IRON, 0.5)))
                cv.d.ellipse([P(b, u - 0.02, 0.675), P(b, u + 0.03, 0.70)], fill=rgba(shade(IRON, -0.5)))
            if side == "front":
                for k in range(4):
                    u = 0.14 + k * 0.24
                    poly(cv, b, [(u - 0.06, 0.94), (u + 0.06, 0.94), (u, 1.0)], shade(BONE, -0.55))
            edges(cv, b, 4, 0.3)
    return cv.done(W, H)


def gaki_pants():
    cv = Canvas(W, H)
    # R15 paints pants under the shirt over the whole torso, and the gaki's shirt is mostly bare
    # skin, so the hide covers only the hips (LowerTorso is about the bottom fifth).
    for name in ("front", "right", "left", "back"):
        tiger(cv, TORSO[name], 0.70, 0.96)
        rope(cv, TORSO[name], (0.0, 0.72), (1.0, 0.72), 0.045)
        edges(cv, (TORSO[name][0], TORSO[name][1] + TORSO[name][3] * 0.70, TORSO[name][2], TORSO[name][3] * 0.30), 4, 0.35)
    fabric(cv, TORSO["down"], HIDE, 0.1, -0.2, 8)
    edges(cv, TORSO["down"], 5, 0.4)
    for limb in (LIMB_R, LIMB_L):
        for side in SIDES:
            b = limb[side]
            tiger(cv, b, 0.0, 0.30)
            muscle(cv, b, [(0.35, 0.45), (0.45, 0.62), (0.4, 0.80)], 1.8, 70)
            rope(cv, b, (0.0, 0.86), (1.0, 0.86), 0.035)
            if side == "front":
                for k in range(3):
                    u = 0.2 + k * 0.3
                    poly(cv, b, [(u - 0.08, 0.95), (u + 0.08, 0.95), (u, 1.0)], shade(BONE, -0.5))
            edges(cv, b, 4, 0.3)
        tiger(cv, limb["up"], 0.0, 1.0, False)
    return cv.done(W, H)


def gaki_face():
    cv, b = face_base()
    # Deep sockets where the glowing eye slits sit (Looks eyes at x +-0.19, y +0.06 of the head).
    for cx in (0.31, 0.69):
        cv.sd.ellipse([P(b, cx - 0.12, 0.39), P(b, cx + 0.12, 0.53)], fill=(30, 0, 0, 170))
    # Heavy brow ridge in a hard V.
    for side in (-1, 1):
        line(cv, b, [(0.5 + side * 0.44, 0.33), (0.5 + side * 0.18, 0.38), (0.5 + side * 0.04, 0.47)], (24, 8, 8), 9.0, 235)
        line(cv, b, [(0.5 + side * 0.42, 0.31), (0.5 + side * 0.18, 0.355)], (255, 230, 210), 2.0, 60)
    # Snarl lines and a flat nose.
    for side in (-1, 1):
        line(cv, b, [(0.5 + side * 0.06, 0.52), (0.5 + side * 0.13, 0.62)], (30, 0, 0), 3.0, 140)
        line(cv, b, [(0.5 + side * 0.24, 0.58), (0.5 + side * 0.30, 0.72)], (30, 0, 0), 2.4, 110)
    cv.d.ellipse([P(b, 0.43, 0.56), P(b, 0.47, 0.60)], fill=(20, 0, 0, 200))
    cv.d.ellipse([P(b, 0.53, 0.56), P(b, 0.57, 0.60)], fill=(20, 0, 0, 200))
    # A wide grimace with two tusks up from the lower jaw and small teeth between.
    mouth = [(0.26, 0.70), (0.40, 0.67), (0.5, 0.68), (0.60, 0.67), (0.74, 0.70), (0.66, 0.80), (0.5, 0.82), (0.34, 0.80)]
    poly(cv, b, mouth, (70, 10, 14))
    for k in range(5):
        u = 0.38 + k * 0.06
        poly(cv, b, [(u - 0.025, 0.685), (u + 0.025, 0.685), (u, 0.72)], BONE)
    for u in (0.33, 0.67):
        poly(cv, b, [(u - 0.04, 0.82), (u + 0.04, 0.82), (u + 0.01, 0.62)], BONE)
        line(cv, b, [(u - 0.04, 0.82), (u + 0.01, 0.62), (u + 0.04, 0.82)], shade(BONE, -0.6), 1.6, 220)
    line(cv, b, mouth + [mouth[0]], (20, 0, 0), 2.4, 230)
    return cv.done(256, 256)


def doll(shirt, pants, face, body, back=False):
    """A flat front (or back) view of the R15 block body wearing the templates, at 1 px = 1 px.
    body: head, torso, arms, legs colours. Pants paint under the shirt, as Roblox does."""
    u = 64  # px per stud-ish unit: torso 2 x 2, limbs 1 x 2, head 1.2
    img = Image.new("RGBA", (u * 4 + 20, int(u * 5.4) + 20), (0, 0, 0, 0))
    ox, oy = 10, 10

    def put(region, tpl_list, colour, at, size):
        tile = Image.new("RGBA", region[2:], colour + (255,))
        for t in tpl_list:
            tile.alpha_composite(t.crop((region[0], region[1], region[0] + region[2], region[1] + region[3])))
        tile = tile.resize(size, Image.NEAREST)
        img.alpha_composite(tile, at)

    side = "back" if back else "front"
    head_y = oy
    hs = int(u * 1.2)
    head = Image.new("RGBA", (hs, hs), body[0] + (255,))
    if not back:
        head.alpha_composite(face.resize((hs, hs), Image.LANCZOS))
    img.alpha_composite(head, (ox + u * 2 - hs // 2, head_y))
    ty = head_y + hs
    put(TORSO[side], [pants, shirt], body[1], (ox + u, ty), (u * 2, u * 2))
    arm_r, arm_l = (LIMB_L, LIMB_R) if back else (LIMB_R, LIMB_L)
    put(arm_r[side], [shirt], body[2], (ox, ty), (u, u * 2))
    put(arm_l[side], [shirt], body[2], (ox + u * 3, ty), (u, u * 2))
    put(arm_r[side], [pants], body[3], (ox + u, ty + u * 2), (u, u * 2))
    put(arm_l[side], [pants], body[3], (ox + u * 2, ty + u * 2), (u, u * 2))
    return img


def preview(images):
    cell = 600
    sheet = Image.new("RGBA", (cell * 3, cell * 2 + 40), (40, 40, 46, 255))
    checker = Image.new("RGBA", (cell, cell))
    cd = ImageDraw.Draw(checker)
    for i in range(0, cell, 20):
        for j in range(0, cell, 20):
            cd.rectangle([i, j, i + 19, j + 19], fill=(200, 200, 200, 255) if (i + j) // 20 % 2 else (170, 170, 170, 255))
    for k, (name, im) in enumerate(images):
        bg = checker.copy()
        fit = im.copy()
        fit.thumbnail((cell - 20, cell - 20))
        bg.alpha_composite(fit, ((cell - fit.width) // 2, (cell - fit.height) // 2))
        sheet.alpha_composite(bg, ((k % 3) * cell, (k // 3) * cell))
        ImageDraw.Draw(sheet).text(((k % 3) * cell + 8, (k // 3) * cell + 6), name, fill=(20, 20, 20, 255))
    return sheet


def main():
    out = [
        ("kaen_shirt", kaen_shirt()),
        ("kaen_pants", kaen_pants()),
        ("kaen_face", kaen_face()),
        ("gaki_shirt", gaki_shirt()),
        ("gaki_pants", gaki_pants()),
        ("gaki_face", gaki_face()),
    ]
    for name, im in out:
        im.save(os.path.join(HERE, name + ".png"))
    preview(out).save(os.path.join(HERE, "preview.png"))
    t = dict(out)
    kaen_body = (SKIN, CLOTH, SKIN, CLOTH)
    oni = (196, 58, 48)  # Fire gaki skin (Looks.OniSkin)
    gaki_body = (oni, oni, oni, shade(oni, -0.35))
    dolls = [
        doll(t["kaen_shirt"], t["kaen_pants"], t["kaen_face"], kaen_body),
        doll(t["kaen_shirt"], t["kaen_pants"], t["kaen_face"], kaen_body, True),
        doll(t["gaki_shirt"], t["gaki_pants"], t["gaki_face"], gaki_body),
        doll(t["gaki_shirt"], t["gaki_pants"], t["gaki_face"], gaki_body, True),
    ]
    sheet = Image.new("RGBA", (sum(d.width for d in dolls) + 50, dolls[0].height + 20), (120, 160, 200, 255))
    x = 10
    for d in dolls:
        sheet.alpha_composite(d, (x, 10))
        x += d.width + 10
    sheet.save(os.path.join(HERE, "dolls.png"))
    print("wrote", ", ".join(n for n, _ in out), "and preview.png")


if __name__ == "__main__":
    main()
