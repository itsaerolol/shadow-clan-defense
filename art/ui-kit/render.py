"""Renders art/ui-kit/svg/*.svg to art/ui-kit/png/ and builds contact-sheet.png.

    python art/ui-kit/paint.py && python art/ui-kit/render.py

Needs: pip install resvg_py pillow
"""
import io
from pathlib import Path

import resvg_py
from PIL import Image, ImageDraw, ImageFont

from paint import ART

HERE = Path(__file__).resolve().parent
SVG, PNG = HERE / "svg", HERE / "png"
FONT = HERE.parent / "aether-match" / "fonts" / "Fredoka-600.ttf"
SHEET = HERE / "contact-sheet.png"

GROUPS = (("icons", "Icons (256)"), ("frames", "Panel frames (512, 9-slice)"), ("headers", "Header plaques (9-slice)"),
          ("tiles", "Rarity tags (512, 9-slice)"), ("patterns", "Patterns (tiling, shown on lacquer)"), ("extras", "Close seal and gloss"))
CELL, LABEL, COLS, PAD = 176, 26, 8, 16


def font(size):
    return ImageFont.truetype(str(FONT), size) if FONT.exists() else ImageFont.load_default()


def render():
    PNG.mkdir(exist_ok=True)
    for name in ART:
        svg = (SVG / f"{name}.svg").read_text(encoding="utf-8")
        (PNG / f"{name}.png").write_bytes(bytes(resvg_py.svg_to_bytes(svg_string=svg)))
    print(f"{len(ART)} PNGs in {PNG}")


def sheet():
    rows = []
    for key, title in GROUPS:
        names = [n for n, a in ART.items() if a.group == key]
        rows.append((title, names))
    height = PAD + sum(44 + ((len(n) + COLS - 1) // COLS) * (CELL + LABEL + PAD) for _, n in rows)
    width = PAD + COLS * (CELL + PAD)
    out = Image.new("RGBA", (width, height), (38, 40, 52, 255))
    draw = ImageDraw.Draw(out)
    y = PAD
    for title, names in rows:
        draw.text((PAD, y + 6), title, font=font(26), fill=(255, 196, 48))
        y += 44
        for i, name in enumerate(names):
            x = PAD + (i % COLS) * (CELL + PAD)
            cy = y + (i // COLS) * (CELL + LABEL + PAD)
            draw.rounded_rectangle((x, cy, x + CELL, cy + CELL), 12, fill=(22, 22, 30, 255))
            im = Image.open(PNG / f"{name}.png").convert("RGBA")
            im.thumbnail((CELL - 12, CELL - 12), Image.LANCZOS)
            out.alpha_composite(im, (x + (CELL - im.width) // 2, cy + (CELL - im.height) // 2))
            draw.text((x + CELL / 2, cy + CELL + 4), name, font=font(15), fill=(220, 220, 230), anchor="ma")
        y += ((len(names) + COLS - 1) // COLS) * (CELL + LABEL + PAD)
    out.convert("RGB").save(SHEET, optimize=True)
    print(f"sheet {out.size} -> {SHEET}")


if __name__ == "__main__":
    render()
    sheet()
