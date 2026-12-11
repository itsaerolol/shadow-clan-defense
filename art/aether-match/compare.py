"""compare.py cand.png out.jpg [refA refB]  -> 1920x720: candidate left, two Aether frames stacked right"""
import sys, os
from PIL import Image, ImageDraw
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
FR = os.path.join(ROOT, 'docs', 'aether', 'frames')
cand, out = sys.argv[1], sys.argv[2]
a = sys.argv[3] if len(sys.argv) > 3 else 'v2_0053_place_ghost_menu'
b = sys.argv[4] if len(sys.argv) > 4 else 'v2_0186_hit_numbers'
W, H = 1920, 720
c = Image.new('RGB', (W, H), (20, 20, 20))
im = Image.open(cand).convert('RGB').resize((1280, 720), Image.LANCZOS); c.paste(im, (0, 0))
for i, n in enumerate((a, b)):
    r = Image.open(os.path.join(FR, n + '.jpg')).convert('RGB').resize((640, 360), Image.LANCZOS); c.paste(r, (1280, i * 360))
d = ImageDraw.Draw(c)
d.text((8, 6), 'OURS ' + os.path.basename(cand), fill=(255, 255, 0)); d.text((1288, 6), 'AETHER ' + a, fill=(255, 255, 0)); d.text((1288, 366), 'AETHER ' + b, fill=(255, 255, 0))
c.save(out, quality=88)
