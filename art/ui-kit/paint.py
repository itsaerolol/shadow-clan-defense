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
for dy, rx in ((60, 82), (28, 88), (-4, 82), (-36, 68)):
    a.line(ellipse(128, 138 + dy, rx, 28), INK, 40)
    a.line(ellipse(128, 138 + dy, rx, 28), "#c9a05c", 24)
    for k in range(18):
        t = math.pi * 2 * k / 18
        x, y = 128 + rx * math.cos(t), 138 + dy + 28 * math.sin(t)
        a.line(f"M{x-5:.0f} {y-9:.0f} L{x+5:.0f} {y+9:.0f}", "#7a5420", 5, op=0.8)
a.ribbon("M178 98 C206 70 196 40 220 26", "#c9a05c", 14, ink=12)
for i in range(7):
    ang = math.radians(150 + i * 17)
    a.line(f"M62 72 L{62+52*math.cos(ang):.0f} {72+52*math.sin(ang):.0f}", INK, 14)
    a.line(f"M62 72 L{62+52*math.cos(ang):.0f} {72+52*math.sin(ang):.0f}", "#4fae4a", 6)
a.save()

a = Art("mat_marsh_reed", "icons")
for x, top, lean in ((86, 36, -26), (110, 20, -10), (136, 26, 6), (160, 44, 24), (124, 58, 16)):
    a.ribbon(f"M{128+(x-128)*0.35:.0f} 232 Q{x} 150 {x+lean} {top}", "#a8b456", 16, ink=14)
    a.body(ellipse(x + lean, top + 24, 13, 30), "#b9824c", "#6b4020", line=10, light=False)
a.body(box(80, 160, 96, 30, 12), "#3c3c48", "#121218")
a.line("M84 175 H172", SEAL, 8)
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


def horn(name, colors, mark):
    a = Art(name, "icons")
    a.body("M52 226 C36 140 76 66 218 24 C188 70 176 108 172 148 C168 194 140 228 96 236 Z", "#fdf0d0", "#a8884e")
    a.body("M218 24 C188 42 156 62 134 82 C152 90 170 100 180 110 C190 76 202 50 218 24 Z", *colors, line=10, light=False)
    a.line("M66 176 C96 192 140 190 168 174 M80 138 C106 150 146 148 176 130", "#7a5a28", 7, op=0.7)
    a.body("M46 190 C82 212 136 216 170 190 L162 232 C130 248 82 248 54 234 Z", *colors)
    a.body(circle(108, 222, 17), PAPER, "#cbbb92", line=8, light=False)
    a.flat(mark, colors[1])
    a.save()


horn("mat_horn_earth", EARTH, poly((108, 210), (120, 232), (96, 232)))
horn("mat_horn_fire", FIRE, "M108 208 C112 216 120 218 120 226 C120 232 115 235 108 235 C101 235 96 232 96 226 C96 220 104 218 108 208 Z")
horn("mat_horn_wind", WIND, "M98 214 H118 V219 H98 Z M102 222 H122 V227 H102 Z M96 230 H112 V235 H96 Z")
horn("mat_horn_water", WATER, "M108 208 C114 218 119 222 119 227 C119 233 114 236 108 236 C102 236 97 233 97 227 C97 222 102 218 108 208 Z")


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
