from PIL import Image, ImageDraw, ImageFont
import os
H = os.path.dirname(os.path.abspath(__file__))
items = [('A_chibi', 'A  Chibi low-poly'), ('B_anime', 'B  Cel-shaded anime'), ('C_roblox_neon', 'C  Roblox Native Neon'), ('D_ink_steel', 'D  Ink and Steel'),
         ('E_chibi_neon', 'E  Chibi Neon'), ('F_hidef', 'F  High-def stylized'), ('G_lacquer', 'G  Lacquer hybrid')]
tw, th = 720, 1280; bar = 64; gap = 16
cols = 4; rows = 2
W = cols * tw + (cols + 1) * gap; Hh = rows * (th + bar) + (rows + 1) * gap
im = Image.new('RGB', (W, Hh), (16, 14, 24)); d = ImageDraw.Draw(im)
f = None
for p in ('C:/Windows/Fonts/segoeuib.ttf', 'C:/Windows/Fonts/arialbd.ttf'):
    if os.path.exists(p): f = ImageFont.truetype(p, 36); break
for i, (fn, label) in enumerate(items):
    r, c = divmod(i, cols)
    x = gap + c * (tw + gap); y = gap + r * (th + bar + gap)
    d.text((x + 8, y + bar // 2), label, font=f, fill=(240, 236, 250), anchor='lm')
    im.paste(Image.open(os.path.join(H, fn + '.png')).convert('RGB').resize((tw, th), Image.LANCZOS), (x, y + bar))
im.save(os.path.join(H, 'ALL_A_to_G.png')); print(im.size)
