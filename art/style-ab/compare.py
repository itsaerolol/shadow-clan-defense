from PIL import Image, ImageDraw, ImageFont
import os
H = os.path.dirname(os.path.abspath(__file__))
a = Image.open(os.path.join(H, 'A_chibi.png')).convert('RGB'); b = Image.open(os.path.join(H, 'B_anime.png')).convert('RGB')
gap, bar = 24, 84
W = a.width + b.width + gap
im = Image.new('RGB', (W, a.height + bar), (16, 14, 24))
im.paste(a, (0, bar)); im.paste(b, (a.width + gap, bar))
d = ImageDraw.Draw(im)
f = None
for p in ('C:/Windows/Fonts/segoeuib.ttf', 'C:/Windows/Fonts/arialbd.ttf'):
    if os.path.exists(p): f = ImageFont.truetype(p, 44); break
for x, t in ((0, 'A  Chibi low-poly'), (a.width + gap, 'B  Cel-shaded anime')):
    d.text((x + 28, bar // 2), t, font=f, fill=(240, 236, 250), anchor='lm')
im.save(os.path.join(H, 'AB_side_by_side.png'))
print(im.size)
