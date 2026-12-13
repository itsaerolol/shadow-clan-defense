"""Paints the UI kit as SVG into art/ui-kit/svg/ ("Ink and Seal", ui-v2 sections 7 and 9).

Original art: ink outline, lacquer gradient, a soft light top left and core shade bottom right,
brass accents. Edit a drawing here, then run render.py. Standard library only.
"""
import math
import random
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE / "svg"

INK = "#0c0c10"
PAPER = "#f4ecdc"
BRASS = "#d6ac60"
BRASS_D = "#8f6a2a"
SEAL = "#d63026"
SEAL_D = "#8e1b16"

# name -> (group, width, height, svg body, defs)
ART = {}


class Art:
    def __init__(self, name, group, w=256, h=256):
        self.name, self.group, self.w, self.h = name, group, w, h
        self.defs, self.parts, self.n = [], [], 0

    def uid(self):
        self.n += 1
        return f"{self.name}{self.n}"

    def grad(self, top, bottom, x2=0, y2=1):
        i = self.uid()
        self.defs.append(f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>')
        return f"url(#{i})"

    def raw(self, s):
        self.parts.append(s)

    def body(self, d, top, bottom, line=18, light=True):
        """A painted solid: ink outline, gradient, shade bottom right, light top left."""
        fill = self.grad(top, bottom)
        clip = self.uid()
        self.defs.append(f'<clipPath id="{clip}"><path d="{d}"/></clipPath>')
        if line:
            self.raw(f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{line}" stroke-linejoin="round"/>')
        self.raw(f'<path d="{d}" fill="{fill}"/>')
        if light:
            w, h = self.w, self.h
            self.raw(f'<g clip-path="url(#{clip})">'
                     f'<path d="M{w} 0 V{h} H0 C{w*0.55} {h*0.86} {w*0.82} {h*0.55} {w} 0 Z" fill="#000" opacity="0.20"/>'
                     f'<ellipse cx="{w*0.30}" cy="{h*0.22}" rx="{w*0.30}" ry="{h*0.18}" fill="#fff" opacity="0.22" transform="rotate(-28 {w*0.30} {h*0.22})"/></g>')

    def ribbon(self, d, color, width, ink=16):
        """A thick painted stroke with its own outline and a thin light along it."""
        for c, sw, op in ((INK, width + ink, 1), (color, width, 1), ("#fff", max(2, width * 0.22), 0.45)):
            self.raw(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>')

    def flat(self, d, fill, line=0, op=1):
        stroke = f' stroke="{INK}" stroke-width="{line}" stroke-linejoin="round"' if line else ""
        self.raw(f'<path d="{d}" fill="{fill}" opacity="{op}"{stroke}/>')

    def line(self, d, color, width, op=1, cap="round"):
        self.raw(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="{cap}" stroke-linejoin="round" opacity="{op}"/>')

    def glint(self, x, y, r=12, op=0.95):
        k = r * 0.22
        self.flat(f"M{x} {y-r} Q{x+k} {y-k} {x+r} {y} Q{x+k} {y+k} {x} {y+r} Q{x-k} {y+k} {x-r} {y} Q{x-k} {y-k} {x} {y-r} Z", "#fff", op=op)

    def save(self):
        ART[self.name] = self


def circle(cx, cy, r):
    return f"M{cx-r} {cy} a{r} {r} 0 1 0 {2*r} 0 a{r} {r} 0 1 0 {-2*r} 0 Z"


def ellipse(cx, cy, rx, ry):
    return f"M{cx-rx} {cy} a{rx} {ry} 0 1 0 {2*rx} 0 a{rx} {ry} 0 1 0 {-2*rx} 0 Z"


def box(x, y, w, h, r):
    return (f"M{x+r} {y} H{x+w-r} Q{x+w} {y} {x+w} {y+r} V{y+h-r} Q{x+w} {y+h} {x+w-r} {y+h} "
            f"H{x+r} Q{x} {y+h} {x} {y+h-r} V{y+r} Q{x} {y} {x+r} {y} Z")


def poly(*pts):
    return "M" + " L".join(f"{x} {y}" for x, y in pts) + " Z"


def star(cx, cy, outer, inner, points, turn=0):
    pts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = math.radians(turn + i * 180 / points - 90)
        pts.append((round(cx + r * math.cos(a), 1), round(cy + r * math.sin(a), 1)))
    return poly(*pts)


FIRE = ("#ffb23c", "#d8361a")
WIND = ("#7ff0cc", "#12806c")
EARTH = ("#f0c257", "#8a5a14")
WATER = ("#8cc4ff", "#1c4ebe")
GOLD = ("#ffe588", "#d98a10")
STEEL = ("#dfe6f2", "#636c86")
WOOD = ("#b9824c", "#6b4020")


# ── elements ────────────────────────────────────────────────────────────
a = Art("element_fire", "icons")
a.body("M128 18 C150 70 210 94 210 156 C210 206 173 238 128 238 C83 238 46 206 46 156 C46 118 72 104 80 70 C96 88 104 102 106 118 C120 94 122 56 128 18 Z", *FIRE)
a.body("M132 112 C148 144 174 156 174 186 C174 212 154 226 128 226 C102 226 84 210 84 186 C84 162 102 154 110 134 C118 146 122 150 124 160 C132 148 134 130 132 112 Z", "#fff6b0", "#ff9a1e", line=0, light=False)
a.glint(84, 150, 14)
a.save()

a = Art("element_wind", "icons")
a.ribbon("M32 100 H148 C186 100 192 56 164 46 C142 40 126 56 132 72", "#3cd6aa", 24)
a.ribbon("M26 146 H190 C232 146 236 204 198 208 C178 210 166 196 170 182", "#2bb894", 24)
a.ribbon("M56 190 H108 C136 192 138 228 114 232 C102 234 94 228 92 220", "#7ff0cc", 18)
a.glint(208, 82, 16)
a.save()

a = Art("element_earth", "icons")
a.body(poly((30, 214), (50, 124), (92, 76), (128, 40), (176, 78), (214, 130), (228, 214)), *EARTH)
a.flat(poly((128, 40), (92, 76), (108, 150), (146, 112)), "#ffe9a8", op=0.55)
a.flat(poly((146, 112), (176, 78), (214, 130), (170, 214), (108, 150)), "#5c3a08", op=0.35)
a.line("M108 150 L146 112 L176 78 M108 150 L170 214 M108 150 L62 214", INK, 6, op=0.6)
a.body("M22 214 C40 188 58 196 70 206 C84 186 108 190 112 214 Z", "#a6d65a", "#43701e", line=12, light=False)
a.save()

a = Art("element_water", "icons")
a.body("M128 18 C162 80 210 116 210 162 C210 208 174 238 128 238 C82 238 46 208 46 162 C46 116 94 80 128 18 Z", *WATER)
a.line("M62 176 C82 154 102 154 120 174 C138 194 160 196 194 170", "#eaf5ff", 14, op=0.9)
a.line("M76 208 C94 194 108 196 122 208 C136 218 152 218 176 204", "#eaf5ff", 10, op=0.6)
a.glint(92, 118, 16)
a.save()

# ── currency and rewards ────────────────────────────────────────────────
a = Art("coin", "icons")
a.body(circle(128, 128, 102), *GOLD)
a.line(circle(128, 128, 74), BRASS_D, 10)
a.line(circle(128, 128, 74), "#fff3b8", 3, op=0.8)
a.body(star(128, 128, 48, 18, 4), "#fff3b8", "#e79a14", line=10, light=False)
a.glint(76, 74, 18)
a.save()

a = Art("koban", "icons")
a.body(ellipse(128, 128, 80, 112), *GOLD)
a.line(ellipse(128, 128, 62, 92), BRASS_D, 7)
for y in range(56, 210, 16):
    if not 96 < y < 160:
        a.line(f"M82 {y} Q128 {y+7} 174 {y}", BRASS_D, 4, op=0.55)
a.flat(box(104, 104, 48, 48, 8), INK)
a.line(box(96, 96, 64, 64, 12), "#fff3b8", 6, op=0.85)
a.glint(88, 62, 18)
a.save()

a = Art("jade", "icons")
a.body("M150 30 C204 36 230 86 220 134 C206 204 140 240 56 224 C110 212 134 188 134 162 C92 170 58 138 62 100 C66 58 104 26 150 30 Z", "#a8f7c8", "#148a5a")
a.flat(circle(130, 86, 20), INK)
a.line(circle(130, 86, 27), "#d8ffe8", 6, op=0.7)
a.line("M182 76 C204 112 196 160 156 190", "#e8fff2", 10, op=0.65)
a.glint(92, 68, 15)
a.save()

a = Art("xp_scroll", "icons")
a.body(box(56, 52, 144, 152, 8), "#fff7e4", "#d8c59a")
for y in (90, 112, 164):
    a.line(f"M82 {y} H174", "#8a7650", 8, op=0.75)
a.body(box(36, 30, 184, 36, 18), *WOOD)
a.body(box(36, 190, 184, 36, 18), *WOOD)
for x in (26, 214):
    a.body(box(x, 36, 16, 24, 6), *GOLD, line=10, light=False)
    a.body(box(x, 196, 16, 24, 6), *GOLD, line=10, light=False)
a.body(star(128, 140, 32, 14, 5), "#8fe85a", "#2f8a14", line=10, light=False)
a.save()

a = Art("oni", "icons")
a.body("M72 88 C48 66 40 40 46 14 C68 32 92 44 108 68 Z", "#fff4d8", "#b79a62")
a.body("M184 88 C208 66 216 40 210 14 C188 32 164 44 148 68 Z", "#fff4d8", "#b79a62")
a.body("M128 54 C188 54 218 98 214 150 C210 204 170 238 128 238 C86 238 46 204 42 150 C38 98 68 54 128 54 Z", "#ff6a52", "#a5141c")
a.body("M58 112 L116 134 L112 148 C92 158 70 148 58 112 Z", "#ffe25a", "#f09a12", line=10, light=False)
a.body("M198 112 L140 134 L144 148 C164 158 186 148 198 112 Z", "#ffe25a", "#f09a12", line=10, light=False)
a.flat(circle(94, 138, 7), INK)
a.flat(circle(162, 138, 7), INK)
a.line("M50 98 L118 126 M206 98 L138 126", INK, 14)
a.body("M84 180 C104 172 152 172 172 180 C164 214 92 214 84 180 Z", "#5a0a10", "#2a0408", line=10, light=False)
for tri in (((92, 178), (106, 176), (100, 202)), ((150, 176), (164, 178), (156, 202))):
    a.flat(poly(*tri), "#fff9ea", line=6)
a.save()

a = Art("gate", "icons")
a.body(box(62, 78, 28, 158, 6), "#ff6a4c", "#a81e18")
a.body(box(166, 78, 28, 158, 6), "#ff6a4c", "#a81e18")
a.body(box(40, 104, 176, 24, 6), "#ff6a4c", "#a81e18")
a.body("M14 36 C60 58 196 58 242 36 L236 72 C190 88 66 88 20 72 Z", "#ff7a58", "#b3221a")
a.body("M14 36 C60 58 196 58 242 36 L240 50 C190 70 66 70 16 50 Z", "#4a4a56", "#17171d", line=8, light=False)
a.body(box(112, 80, 32, 26, 4), *GOLD, line=8, light=False)
a.body(box(54, 222, 44, 20, 4), *STEEL, line=10, light=False)
a.body(box(158, 222, 44, 20, 4), *STEEL, line=10, light=False)
a.save()

# ── belt tiles ──────────────────────────────────────────────────────────
a = Art("belt_ninjas", "icons")
a.body("M128 14 C140 70 160 98 242 128 C160 158 140 186 128 242 C116 186 96 158 14 128 C96 98 116 70 128 14 Z", *STEEL)
a.flat("M128 14 C132 60 134 90 128 128 L14 128 C96 98 116 70 128 14 Z", "#fff", op=0.28)
a.body(circle(128, 128, 34), "#ff5a48", "#a01814", line=10)
a.flat(circle(128, 128, 14), INK)
a.save()

a = Art("belt_recruit", "icons")
a.ribbon("M42 34 L104 92", "#b9824c", 16)
a.ribbon("M214 34 L152 92", "#b9824c", 16)
a.body(circle(40, 32, 18), PAPER, "#c8b88e", line=12)
a.body(circle(216, 32, 18), PAPER, "#c8b88e", line=12)
a.body("M46 108 C46 84 210 84 210 108 C236 140 236 190 210 218 C210 246 46 246 46 218 C20 190 20 140 46 108 Z", "#ee4a3a", "#8e1512")
a.body(ellipse(128, 108, 82, 26), "#fbf0d8", "#d3bc8c", line=14)
for x in range(52, 206, 25):
    a.flat(circle(x, 137 + round(10 * math.sin(math.pi * (x - 52) / 150)), 6), BRASS, line=4)
    a.flat(circle(x, 208 + round(12 * math.sin(math.pi * (x - 52) / 150)), 6), BRASS, line=4)
a.body(circle(128, 176, 30), *GOLD, line=10, light=False)
a.line("M128 162 C146 166 144 188 128 186 C118 184 118 174 128 174", SEAL_D, 7)
a.save()

a = Art("belt_forge", "icons")
a.body("M34 128 H190 C190 128 214 128 236 118 C228 154 196 166 164 168 L156 190 L188 214 V232 H68 V214 L100 190 L92 168 C64 164 40 150 34 128 Z", "#9aa3b8", "#343a4c")
a.line("M48 138 H196", "#eef2fa", 8, op=0.8)
a.ribbon("M96 112 L188 40", "#b9824c", 18)
a.body(poly((160, 8), (228, 66), (200, 100), (132, 42)), "#c4ccdc", "#565e74")
for x, y, r in ((62, 96, 16), (96, 62, 10), (34, 60, 8)):
    a.body(star(x, y, r, r * 0.35, 4), "#fff3a0", "#ff8a1e", line=8, light=False)
a.save()

a = Art("belt_orders", "icons")
a.body(box(48, 40, 160, 180, 10), "#fff7e4", "#d5c093")
for y in (78, 102, 126):
    a.line(f"M76 {y} H180", "#8a7650", 9, op=0.75)
a.body(box(30, 24, 196, 30, 15), *WOOD)
a.body(box(30, 206, 196, 30, 15), *WOOD)
a.ribbon("M48 156 C90 172 166 172 208 156", SEAL, 16, ink=10)
a.body(circle(128, 168, 34), "#ff5a48", "#981814", line=12)
a.line("M112 170 L124 182 L146 156", PAPER, 11)
a.save()

a = Art("belt_clan", "icons")
a.ribbon("M58 26 V232", "#b9824c", 14)
a.body("M58 34 H206 V174 L182 194 L158 174 L132 196 L106 176 L82 196 L58 176 Z", "#7a78f0", "#2c2a8c")
a.line("M74 50 H190", BRASS, 8)
a.body(circle(132, 112, 44), PAPER, "#cbbb92", line=10, light=False)
for x, y in ((132, 90), (112, 124), (152, 124)):
    a.flat(poly((x, y - 18), (x + 17, y), (x, y + 18), (x - 17, y)), "#2c2a8c")
a.body(circle(58, 26, 14), *GOLD, line=10)
a.body(box(30, 220, 58, 22, 8), *STEEL, line=10, light=False)
a.save()

a = Art("belt_market", "icons")
a.line("M128 6 V34", INK, 16)
a.line("M128 6 V34", BRASS, 6)
a.body("M128 46 C196 46 222 92 222 134 C222 178 196 214 128 214 C60 214 34 178 34 134 C34 92 60 46 128 46 Z", "#ffcf52", "#e0661a")
for dx, op in ((-58, 0.5), (-22, 0.55), (22, 0.55), (58, 0.5)):
    a.line(f"M{128+dx*0.45} 50 Q{128+dx*1.7} 132 {128+dx*0.45} 210", "#8a3a08", 6, op=op)
a.body(box(82, 30, 92, 26, 8), "#3c3c48", "#121218")
a.body(box(82, 204, 92, 26, 8), "#3c3c48", "#121218")
a.body(circle(128, 130, 34), *GOLD, line=12, light=False)
a.flat(box(116, 118, 24, 24, 4), INK)
a.line(circle(128, 130, 24), BRASS_D, 5)
a.line("M116 232 V248 M140 232 V248", SEAL, 10)
a.save()

# ── stats and traits ────────────────────────────────────────────────────
a = Art("stat_damage", "icons")
a.ribbon("M92 164 L56 200", "#5a4a66", 22)
a.line("M84 160 L100 176 M70 174 L86 190", SEAL, 10)
a.line(circle(42, 214, 22), INK, 30)
a.line(circle(42, 214, 22), "#c4ccdc", 14)
a.body("M232 24 C222 82 190 132 138 158 L120 162 L94 136 L98 118 C124 66 174 34 232 24 Z", *STEEL)
a.line("M222 34 L112 144", "#fff", 7, op=0.85)
a.body(poly((82, 130), (126, 174), (112, 188), (68, 144)), *GOLD, line=12, light=False)
a.save()

a = Art("stat_range", "icons")
for r, top, bottom in ((104, "#ff6a52", "#a5141c"), (74, "#fbf0d8", "#d3bc8c"), (46, "#ff6a52", "#a5141c")):
    a.body(circle(128, 128, r), top, bottom, line=14, light=False)
a.body(circle(128, 128, 20), *GOLD, line=8, light=False)
a.ribbon("M128 128 L214 42", "#b9824c", 10, ink=12)
for p in (((214, 42), (210, 12), (238, 18)), ((214, 42), (244, 46), (238, 18))):
    a.flat(poly(*p), "#3cd6aa", line=8)
a.save()

a = Art("stat_speed", "icons")
a.body("M66 44 H190 C190 90 152 108 144 128 C152 148 190 166 190 212 H66 C66 166 104 148 112 128 C104 108 66 90 66 44 Z", "#e8f6ff", "#7fa8d8")
a.flat("M86 76 H170 C160 100 140 108 128 122 C116 108 96 100 86 76 Z", "#ffc430")
a.flat("M84 208 C92 180 114 170 128 162 C142 170 164 180 172 208 Z", "#ffc430")
a.line("M128 122 V168", "#ffc430", 7)
a.body(box(46, 18, 164, 30, 10), *WOOD)
a.body(box(46, 208, 164, 30, 10), *WOOD)
a.save()

a = Art("trait_splash", "icons")
a.body(star(128, 128, 112, 60, 9), "#ffc04a", "#e0421a")
a.body(star(128, 128, 66, 34, 9, 20), "#fff6b0", "#ffa01e", line=8, light=False)
a.body(circle(128, 128, 20), "#ffffff", "#ffe58a", line=0, light=False)
a.save()

a = Art("trait_burn", "icons")
for dx, s in ((-70, 0.7), (70, 0.7), (0, 1.0)):
    cx, b = 128 + dx, 212
    a.body(f"M{cx} {b-168*s} C{cx+14*s} {b-118*s} {cx+52*s} {b-100*s} {cx+52*s} {b-56*s} C{cx+52*s} {b-20*s} {cx+28*s} {b} {cx} {b} C{cx-28*s} {b} {cx-52*s} {b-20*s} {cx-52*s} {b-56*s} C{cx-52*s} {b-92*s} {cx-22*s} {b-108*s} {cx} {b-168*s} Z", *FIRE)
    a.flat(ellipse(cx, b - 36 * s, 20 * s, 30 * s), "#ffe56a")
a.ribbon("M30 228 H226", "#7a4a2a", 14, ink=12)
a.save()

a = Art("trait_slow", "icons")
for k in range(6):
    a.raw(f'<g transform="rotate({k*60} 128 128)">')
    a.ribbon("M128 128 V26 M128 60 L102 38 M128 60 L154 38", "#9fd4ff", 16, ink=14)
    a.raw("</g>")
for k in range(6):
    a.raw(f'<g transform="rotate({k*60} 128 128)">')
    a.line("M128 128 V26 M128 60 L102 38 M128 60 L154 38", "#dcf0ff", 14)
    a.raw("</g>")
a.body(circle(128, 128, 26), "#ffffff", "#7ab8f0", line=12, light=False)
a.save()

a = Art("trait_stun", "icons")
a.ribbon("M128 146 C150 146 150 176 128 178 C92 180 80 140 108 122 C148 98 196 130 188 172 C178 222 100 236 62 200", "#b9a0ff", 16, ink=14)
for x, y, r in ((70, 74, 46), (176, 56, 38), (216, 130, 26)):
    a.body(star(x, y, r, r * 0.45, 5, -8), "#fff3a0", "#f0a012", line=12, light=False)
a.save()

a = Art("trait_chain", "icons")
def link(a, cx, cy, turn):
    a.raw(f'<g transform="rotate({turn} {cx} {cy})">')
    a.line(box(cx - 62, cy - 34, 124, 68, 34), INK, 40)
    a.line(box(cx - 62, cy - 34, 124, 68, 34), "#8b95ac", 22)
    a.line(box(cx - 62, cy - 34, 124, 68, 34), "#eef2fa", 6, op=0.7)
    a.raw("</g>")
link(a, 92, 164, -45)
link(a, 164, 92, -45)
a.glint(206, 46, 20)
a.glint(52, 92, 12)
a.save()

# ── forge materials ─────────────────────────────────────────────────────
a = Art("mat_iron_sand", "icons")
a.body("M20 216 C56 190 82 112 128 92 C170 108 196 186 236 216 C190 238 66 238 20 216 Z", "#8b95ac", "#262a38")
rnd = random.Random(7)
for _ in range(70):
    y = rnd.randint(130, 218)
    half = (y - 90) * 0.72
    x = int(128 + rnd.uniform(-half, half))
    a.flat(circle(x, y, rnd.choice((2.5, 3, 4))), rnd.choice(("#c4ccdc", "#14161e", "#e8eefc", "#5a627a")))
a.glint(116, 120, 18)
a.glint(168, 174, 12)
a.glint(82, 190, 9)
a.save()

a = Art("mat_pine_cord", "icons")
ROPE, ROPE_D, ROPE_L = "#c9a05c", "#7c5320", "#f4d89a"


def strands(a, cx, cy, rx, ry, width, n, t0=0.0, t1=math.tau):
    """Twist lines across a rope ring, dark groove with a light edge beside it."""
    half = width / 2
    for k in range(n):
        t = t0 + (t1 - t0) * k / n
        o = (cx + (rx + half) * math.cos(t), cy + (ry + half) * math.sin(t))
        i = (cx + (rx - half) * math.cos(t + 0.24), cy + (ry - half) * math.sin(t + 0.24))
        m = (cx + rx * math.cos(t + 0.20), cy + ry * math.sin(t + 0.20))
        d = f"M{o[0]:.1f} {o[1]:.1f} Q{m[0]:.1f} {m[1]:.1f} {i[0]:.1f} {i[1]:.1f}"
        a.line(d, ROPE_D, 4.5, op=0.9)
        a.line(f"M{o[0]+5:.1f} {o[1]:.1f} Q{m[0]+5:.1f} {m[1]:.1f} {i[0]+5:.1f} {i[1]:.1f}", ROPE_L, 3, op=0.75)


loops = ((196, 82), (172, 88), (146, 86), (120, 76))
for n, (cy, rx) in enumerate(loops):
    ry, w = 30, 26
    if n == len(loops) - 1:
        a.flat(ellipse(128, cy, rx - 14, ry - 8), "#3a2710")
    ring = ellipse(128, cy, rx, ry)
    a.line(ring, INK, w + 14)
    a.line(ring, ROPE if n % 2 == 0 else "#d4ac66", w)
    a.line(ellipse(128, cy + 6, rx + 2, ry), "#000", 8, op=0.18)
    strands(a, 128, cy, rx, ry, w - 3, 30, t0=n * 0.11, t1=math.tau + n * 0.11)
    a.line(f"M{128-rx+6} {cy-10} Q128 {cy-ry-12} {128+rx-6} {cy-10}", "#fff", 3, op=0.35)

# cord binding that wraps the front of the coil
for x in (96, 112):
    a.line(f"M{x} 140 C{x-8} 168 {x-6} 196 {x+4} 222", INK, 17)
    a.line(f"M{x} 140 C{x-8} 168 {x-6} 196 {x+4} 222", SEAL, 8)
    a.line(f"M{x-2} 146 C{x-8} 168 {x-7} 192 {x} 212", "#ff8a7a", 2.5, op=0.8)

# loose end with a knot and frayed fibres
tail = "M190 118 C222 96 196 66 214 46"
a.line(tail, INK, 32)
a.line(tail, ROPE, 18)
for y, x in ((104, 206), (88, 207), (72, 206), (58, 210)):
    a.line(f"M{x-10} {y+4} Q{x} {y} {x+9} {y-9}", ROPE_D, 4, op=0.9)
a.line(tail, "#fff", 3, op=0.35)
a.body(ellipse(214, 46, 17, 14), "#dcb574", "#8a5e24", line=10)
a.line("M204 40 L224 52 M205 52 L223 40", ROPE_D, 4)
for dx, dy in ((-14, -24), (-2, -30), (10, -28), (20, -18), (4, -20)):
    a.line(f"M214 36 L{214+dx} {36+dy}", INK, 11)
    a.line(f"M214 36 L{214+dx} {36+dy}", ROPE_L, 4.5)

# pine sprig and cone
for i in range(11):
    ang = math.radians(132 + i * 13)
    r = 52 if i % 2 == 0 else 40
    d = f"M66 90 L{66+r*math.cos(ang):.0f} {90+r*math.sin(ang):.0f}"
    a.line(d, INK, 13)
    a.line(d, "#3f9a46" if i % 2 else "#58bd55", 6)
a.body(ellipse(66, 92, 15, 21), "#a86c36", "#4f2c12", line=10, light=False)
for y in (80, 90, 100):
    a.line(f"M55 {y} Q61 {y+8} 66 {y} Q71 {y+8} 77 {y}", "#e0a868", 3, op=0.9)
a.save()

a = Art("mat_marsh_reed", "icons")


def reed(a, x, head_y, base_y, stem, head_top, head_bottom):
    a.ribbon(f"M{x} {base_y} V{head_y+50}", stem, 18, ink=11)
    a.line(f"M{x-8} {head_y+80} H{x+8} M{x-8} {base_y-34} H{x+8}", "#5f6a22", 4, op=0.85)
    a.line(f"M{x} {head_y+8} V{head_y-12}", INK, 11)
    a.line(f"M{x} {head_y+8} V{head_y-12}", "#d8c474", 4)
    a.body(box(x - 13, head_y, 26, 58, 13), head_top, head_bottom, line=10, light=False)
    a.line(f"M{x-6} {head_y+11} V{head_y+44}", "#fff", 4, op=0.35)
    for i in range(9):
        a.flat(circle(x + (-5, 4, 7)[i % 3], head_y + 9 + i * 5, 1.8), "#3f220c", op=0.8)
    # the cut end at the bottom: what makes the bundle read as a cylinder
    a.flat(ellipse(x, base_y, 9, 5), "#e7dc92", line=6)
    a.flat(ellipse(x, base_y, 3.5, 2), "#8c8a3a")


# back row, then front row: every stem upright and parallel
for x, y in ((90, 34), (120, 22), (150, 30), (176, 40)):
    reed(a, x, y, 220, "#8a9a3e", "#9c6a38", "#4e2c16")
for x, y in ((76, 66), (106, 52), (136, 60), (164, 70)):
    reed(a, x, y, 236, "#b3c25c", "#c48a50", "#6b4020")
# two cords wrapping the bundle, curved like the side of a cylinder
for y in (138, 194):
    band = f"M58 {y} Q124 {y+18} 194 {y} V{y+18} Q124 {y+36} 58 {y+18} Z"
    a.body(band, "#4a4a58", "#14141a", line=11, light=False)
    a.line(f"M62 {y+9} Q124 {y+27} 190 {y+9}", SEAL, 6)
    for i in range(1, 9):
        x = 58 + i * 15
        lift = 18 * (1 - ((x - 126) / 68) ** 2) / 2 * 2
        a.line(f"M{x} {y+lift*0.5+1:.0f} l6 14", "#6a6a7c", 2.5, op=0.8)
a.body(circle(126, 212, 11), "#ffe588", "#b8760c", line=8, light=False)
a.save()

a = Art("mat_ember_coal", "icons")
for pts in (
    ((24, 196), (50, 130), (104, 118), (134, 170), (112, 228), (52, 232)),
    ((116, 182), (142, 122), (200, 128), (236, 184), (206, 232), (140, 230)),
    ((70, 122), (96, 58), (158, 46), (190, 98), (160, 156), (102, 160)),
):
    a.body(poly(*pts), "#6c647c", "#1c1a24")
a.line("M96 90 L124 108 L116 134 L142 146 M124 108 L156 84", "#ff7a1e", 11)
a.line("M96 90 L124 108 L116 134 L142 146 M124 108 L156 84", "#ffe28a", 4)
a.line("M54 172 L78 186 L72 208 M166 164 L188 184 L214 182", "#ff7a1e", 10)
a.line("M54 172 L78 186 L72 208 M166 164 L188 184 L214 182", "#ffe28a", 3)
for x, y in ((196, 66), (52, 82), (216, 98)):
    a.body(circle(x, y, 8), "#ffe28a", "#ff6a12", line=8, light=False)
a.save()


HORN = "M54 228 C34 146 78 70 220 22 C188 68 174 108 170 150 C166 196 140 228 98 238 Z"


def band(a, colors, mark):
    """The shared collar so the four horns read as one family."""
    a.body("M44 188 C82 212 136 216 172 188 L164 232 C132 250 82 250 52 234 Z", "#e9c174", "#86601f", line=14)
    a.line("M50 200 C86 222 136 224 166 200", colors[1], 9)
    a.line("M52 232 C86 244 132 242 160 228", "#fff0c4", 3, op=0.6)
    for x, y in ((60, 214), (150, 214)):
        a.body(circle(x, y, 6), "#fff0c4", "#a87a26", line=5, light=False)
    a.body(circle(108, 222, 20), PAPER, "#cbbb92", line=9, light=False)
    a.flat(mark, colors[1])


def clipped(a, d, inner):
    i = a.uid()
    a.defs.append(f'<clipPath id="{i}"><path d="{d}"/></clipPath>')
    a.raw(f'<g clip-path="url(#{i})">')
    inner()
    a.raw("</g>")


# Fire: charred horn, glowing cracks, a flame off the tip.
a = Art("mat_horn_fire", "icons")
a.body("M180 100 C146 90 142 52 164 30 C166 46 176 52 182 46 C176 26 188 10 208 6 C204 20 212 28 220 24 C228 12 240 10 248 14 C236 24 236 38 244 48 C258 72 242 108 214 112 C200 114 186 108 180 100 Z", *FIRE, line=13, light=False)
a.flat("M192 88 C172 76 174 52 186 42 C186 56 196 62 202 56 C200 44 206 34 218 30 C214 46 232 54 232 74 C230 96 208 100 192 88 Z", "#ffd85a")
a.body(HORN, "#6a3a30", "#190b0c")


def lava():
    for d in ("M70 196 L96 170 L90 146 L118 128 L112 104 L140 92 L150 70 L184 52",
              "M96 170 L126 178 L140 160 L162 160", "M118 128 L144 138 L160 120", "M90 146 L70 130 L72 108"):
        a.line(d, "#ff5a10", 13, op=0.55)
        a.line(d, "#ff8a1e", 8)
        a.line(d, "#ffe78a", 3)
    a.line("M62 170 C62 120 110 76 170 48", "#ffb27a", 5, op=0.45)


clipped(a, HORN, lava)
a.body("M200 52 C188 40 192 20 208 12 C206 24 214 28 220 20 C232 28 238 42 230 54 C222 66 208 62 200 52 Z", *FIRE, line=10, light=False)
a.flat("M208 48 C202 40 204 30 212 26 C212 34 218 36 222 32 C228 40 228 50 220 54 C216 56 211 53 208 48 Z", "#ffe78a")
band(a, FIRE, "M108 208 C112 216 121 219 121 228 C121 234 115 237 108 237 C101 237 95 234 95 228 C95 220 104 218 108 208 Z")
for x, y, r in ((40, 92, 8), (62, 52, 6), (206, 138, 7), (226, 168, 5)):
    a.body(circle(x, y, r), "#ffe28a", "#ff5a10", line=7, light=False)
a.save()

# Wind: pale spiralled horn with air curling around it.
a = Art("mat_horn_wind", "icons")
a.ribbon("M36 120 C20 92 46 70 68 78 C84 86 78 104 64 100", "#3cd6aa", 15, ink=13)
a.ribbon("M150 156 C206 152 236 120 222 92 C212 74 190 84 196 100", "#2bb894", 15, ink=13)
a.body(HORN, "#f2fff9", "#4fae92")


def twist():
    for y in range(58, 210, 28):
        a.line(f"M20 {y+52} C80 {y+44} 140 {y+4} 214 {y-46}", "#1f8a70", 9, op=0.8)
        a.line(f"M20 {y+62} C80 {y+54} 140 {y+14} 214 {y-36}", "#ffffff", 5, op=0.75)


clipped(a, HORN, twist)
a.ribbon("M26 170 C78 196 170 162 204 128", "#7ff0cc", 13, ink=12)
a.ribbon("M46 140 C92 150 140 120 160 104", "#cbffee", 7, ink=10)
band(a, WIND, "M97 213 H115 C121 213 121 204 114 205 L113 210 C116 209 117 209 115 209 H97 Z M95 219 H121 V224 H95 Z M99 230 H116 C124 230 123 240 115 238 L116 234 C120 235 119 234 116 235 H99 Z")
a.glint(196, 46, 16)
a.glint(206, 186, 11)
a.glint(52, 52, 12)
a.save()

# Earth: faceted stone horn in layers, with crystals and moss.
a = Art("mat_horn_earth", "icons")
ROCK = poly((54, 228), (44, 168), (58, 160), (60, 122), (84, 104), (98, 74), (130, 70), (156, 46), (222, 22), (194, 60), (198, 74), (178, 102), (180, 122), (170, 146), (174, 164), (162, 196), (132, 224), (98, 238))
for pts in (((160, 150), (206, 116), (214, 156), (176, 178)), ((172, 112), (196, 74), (214, 100), (192, 126))):
    a.body(poly(*pts), "#ffe9a6", "#c4780e", line=11, light=False)
    a.line(f"M{pts[0][0]+8} {pts[0][1]-2} L{pts[1][0]-4} {pts[1][1]+10}", "#fff", 4, op=0.8)
a.body(ROCK, "#dcb878", "#5e3f18")
for pts, col, op in (
    (((60, 122), (98, 74), (130, 70), (96, 118)), "#fff1c8", 0.55),
    (((130, 70), (156, 46), (222, 22), (160, 76)), "#fff1c8", 0.45),
    (((96, 118), (160, 76), (178, 102), (126, 128)), "#3a2408", 0.30),
    (((44, 168), (58, 160), (96, 118), (80, 182)), "#3a2408", 0.22),
    (((126, 128), (178, 102), (170, 146), (120, 176)), "#fff1c8", 0.30),
    (((80, 182), (120, 176), (162, 196), (98, 214)), "#3a2408", 0.38),
):
    a.flat(poly(*pts), col, op=op)
for d in ("M60 122 L96 118 L160 76 L198 74", "M58 160 L80 182 L126 128 L180 122", "M96 118 L126 128 L120 176 L174 164", "M80 182 L98 214 L162 196"):
    a.line(d, "#3f2a0c", 6, op=0.85, cap="round")
a.line("M62 118 L98 78 L128 74 L158 50 L204 30", "#fff6da", 4, op=0.7)
a.body("M46 180 C56 164 70 176 78 172 C90 168 96 186 86 194 C76 204 56 202 46 180 Z", "#9ad652", "#3d6a18", line=8, light=False)
a.body(poly((42, 156), (24, 112), (46, 100), (62, 134)), "#ffe9a6", "#c4780e", line=11, light=False)
a.line("M36 112 L50 136", "#fff", 4, op=0.8)
band(a, EARTH, poly((108, 209), (122, 234), (94, 234)))
a.glint(208, 136, 11)
a.glint(34, 104, 10)
a.save()

# Water: glassy horn full of waves, with drops around it.
a = Art("mat_horn_water", "icons")
for x, y, s in ((212, 122, 1.2), (44, 100, 1.0), (206, 184, 0.7)):
    a.body(f"M{x} {y-24*s:.0f} C{x+8*s:.0f} {y-8*s:.0f} {x+16*s:.0f} {y} {x+16*s:.0f} {y+8*s:.0f} C{x+16*s:.0f} {y+30*s:.0f} {x-16*s:.0f} {y+30*s:.0f} {x-16*s:.0f} {y+8*s:.0f} C{x-16*s:.0f} {y} {x-8*s:.0f} {y-8*s:.0f} {x} {y-24*s:.0f} Z", *WATER, line=11)
a.body(HORN, "#d6f0ff", "#1746ac")


def waves():
    for y, col in ((96, "#bfe4ff"), (132, "#8cc4ff"), (168, "#4f8ee8")):
        d = f"M20 {y+14} C52 {y-20} 80 {y+30} 112 {y} C142 {y-28} 160 {y+10} 200 {y-24} V{y+4} C164 {y+38} 140 {y-2} 112 {y+24} C80 {y+54} 50 {y+6} 20 {y+40} Z"
        a.flat(d, col, op=0.75)
        a.line(f"M20 {y+14} C52 {y-20} 80 {y+30} 112 {y} C142 {y-28} 160 {y+10} 200 {y-24}", "#ffffff", 5, op=0.9)
    for x, y, r in ((92, 160, 6), (112, 146, 3.5), (140, 108, 5), (78, 188, 4), (158, 78, 3)):
        a.flat(circle(x, y, r), "#eaf7ff", op=0.9)


clipped(a, HORN, waves)
a.line("M64 184 C54 130 100 76 190 40", "#ffffff", 7, op=0.6)
band(a, WATER, "M108 208 C115 219 121 223 121 229 C121 236 115 239 108 239 C101 239 95 236 95 229 C95 223 101 219 108 208 Z")
a.glint(192, 46, 17)
a.glint(60, 60, 10)
a.save()


# ── 9-slice panel frames (512, SliceCenter 96..416) ─────────────────────
def corners(a, color, w, h, inset):
    for sx, sy, x, y in ((1, 1, inset, inset), (-1, 1, w - inset, inset), (1, -1, inset, h - inset), (-1, -1, w - inset, h - inset)):
        a.line(f"M{x} {y+sy*46} V{y+sy*14} Q{x} {y} {x+sx*14} {y} H{x+sx*46}", color, 9)
        a.flat(circle(x + sx * 18, y + sy * 18, 6), color)


def panel(name, top, bottom, edge, rim, corner):
    a = Art(name, "frames", 512, 512)
    a.flat(box(4, 4, 504, 504, 52), INK)
    a.flat(box(10, 10, 492, 492, 46), edge)
    a.flat(box(18, 18, 476, 476, 40), a.grad(top, bottom))
    a.line(box(30, 30, 452, 452, 30), rim, 4, op=0.75)
    corners(a, corner, 512, 512, 30)
    a.save()


panel("panel_lacquer", "#20212e", "#09090c", "#46465a", BRASS, BRASS)
panel("panel_paper", "#fbf4e2", "#e4d3ac", "#8f6a2a", "#8f6a2a", SEAL)
panel("panel_reward", "#3a2a14", "#120c06", "#ffc430", "#ffe588", "#ffe588")


# ── header plaques (512 x 160, SliceCenter 64,56 to 448,104) ────────────
def header(name, top, bottom):
    a = Art(name, "headers", 512, 160)
    d = box(8, 10, 496, 138, 26)
    a.flat(d, INK)
    a.flat(box(16, 18, 480, 122, 20), a.grad(top, bottom))
    a.flat("M36 18 H476 Q496 18 496 38 V66 C360 80 160 80 16 66 V38 Q16 18 36 18 Z", "#fff", op=0.18)
    a.line(box(26, 28, 460, 102, 14), BRASS, 4, op=0.85)
    for x in (44, 468):
        for y in (44, 114):
            a.flat(circle(x, y, 7), BRASS, line=4)
    a.save()


for n, t, b in (("header_slate", "#5c627c", "#282b3a"), ("header_ninjas", "#b048c4", "#581e6c"), ("header_recruit", "#3aaac8", "#145470"),
                ("header_forge", "#f08230", "#843a10"), ("header_market", "#e8b230", "#825408"), ("header_mission", "#d63c30", "#701618")):
    header(n, t, b)


# ── rarity tag frames (512, cut corners, SliceCenter 128..384) ──────────
def tag_path(x, c):
    lo, hi = x, 512 - x
    return poly((lo + c, lo), (hi - c, lo), (hi, lo + c), (hi, hi - c), (hi - c, hi), (lo + c, hi), (lo, hi - c), (lo, lo + c))


for name, top, bottom in (("tile_common", "#e8e8ee", "#7c7c88"), ("tile_rare", "#8cc4ff", "#1c4ebe"),
                          ("tile_epic", "#d9a0ff", "#6a1eb4"), ("tile_legendary", "#ffe588", "#d97a10")):
    a = Art(name, "tiles", 512, 512)
    a.flat(tag_path(4, 78), INK)
    a.flat(tag_path(14, 72), a.grad(top, bottom))
    a.line(tag_path(24, 68), "#fff", 5, op=0.55)
    a.flat(tag_path(40, 62), INK)
    a.flat(tag_path(48, 58), a.grad("#14141c", bottom))
    a.line(tag_path(64, 50), top, 4, op=0.6)
    for x, y in ((92, 92), (420, 92), (92, 420), (420, 420)):
        a.flat(poly((x, y - 14), (x + 14, y), (x, y + 14), (x - 14, y)), top, line=5)
    a.save()

# ── patterns (tileable, white on clear; tint and fade in Studio) ────────
a = Art("pattern_seigaiha", "patterns", 256, 256)
rings = []
for row in range(-3, 12):
    cy = row * 32
    for col in range(-2, 5):
        cx = col * 128 + (64 if row % 2 else 0)
        rings.append(f'<circle cx="{cx}" cy="{cy}" r="62" fill="#000"/>')
        rings += [f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#fff" stroke-width="5"/>' for r in (60, 44, 28, 12)]
a.defs.append(f'<mask id="waves" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256">{"".join(rings)}</mask>')
a.raw('<rect width="256" height="256" fill="#fff" mask="url(#waves)"/>')
a.save()

a = Art("pattern_asanoha", "patterns", 256, 222)
side = 128.0
high = side * math.sqrt(3) / 2
edges = []
for row in range(-1, 3):
    y0, y1 = row * high, (row + 1) * high
    off = side / 2 if row % 2 else 0
    for col in range(-2, 4):
        x = col * side + off
        for tri in (((x, y0), (x + side, y0), (x + side / 2, y1)), ((x + side / 2, y1), (x + side * 1.5, y1), (x + side, y0))):
            cx, cy = sum(p[0] for p in tri) / 3, sum(p[1] for p in tri) / 3
            edges.append("M" + " L".join(f"{p[0]:.1f} {p[1]:.1f}" for p in tri) + " Z")
            edges += [f"M{cx:.1f} {cy:.1f} L{p[0]:.1f} {p[1]:.1f}" for p in tri]
a.line(" ".join(edges), "#fff", 4)
a.save()

# ── close seal and gloss ────────────────────────────────────────────────
a = Art("close_seal", "extras")
a.raw('<g transform="rotate(-5 128 128)">')
a.body(box(30, 30, 196, 196, 36), "#f2503e", SEAL_D)
a.line(box(48, 48, 160, 160, 24), PAPER, 8, op=0.8)
a.ribbon("M88 88 L168 168", "#14141a", 24, ink=8)
a.ribbon("M168 88 L88 168", "#14141a", 24, ink=8)
rnd = random.Random(3)
for _ in range(55):
    a.flat(circle(rnd.randint(40, 216), rnd.randint(40, 216), rnd.choice((1.5, 2, 3))), "#ffd9d0", op=0.3)
a.raw("</g>")
a.save()

a = Art("gloss_band", "extras", 256, 128)
g = a.uid()
a.defs.append(f'<linearGradient id="{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.75"/><stop offset="1" stop-color="#fff" stop-opacity="0.12"/></linearGradient>')
a.flat("M36 8 H220 Q248 8 248 36 V56 C170 70 86 70 8 56 V36 Q8 8 36 8 Z", f"url(#{g})")
a.save()


def main():
    OUT.mkdir(exist_ok=True)
    for name, art in ART.items():
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{art.w}" height="{art.h}" viewBox="0 0 {art.w} {art.h}">\n'
               f'<defs>{"".join(art.defs)}</defs>\n' + "\n".join(art.parts) + "\n</svg>\n")
        (OUT / f"{name}.svg").write_text(svg, encoding="utf-8", newline="\n")
    print(f"{len(ART)} SVGs in {OUT}")


if __name__ == "__main__":
    main()
