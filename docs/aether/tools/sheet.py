import sys, glob, os
from PIL import Image, ImageDraw, ImageFont
src, out, cols, rows, step, w = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), float(sys.argv[5]), int(sys.argv[6])
t0 = float(sys.argv[7]) if len(sys.argv) > 7 else 0.0
files = sorted(glob.glob(os.path.join(src, '*.jpg')))
os.makedirs(out, exist_ok=True)
try: font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 26)
except: font = ImageFont.load_default()
per = cols*rows
for si in range(0, len(files), per):
    chunk = files[si:si+per]
    im0 = Image.open(chunk[0]); fw = w; fh = int(im0.height * w / im0.width)
    sheet = Image.new('RGB', (cols*fw + (cols-1)*4, rows*fh + (rows-1)*4), (255,0,255))
    for i, f in enumerate(chunk):
        im = Image.open(f).resize((fw, fh))
        d = ImageDraw.Draw(im)
        t = t0 + (si+i)*step
        label = f"{int(t//60)}:{t%60:05.2f}"
        d.rectangle([0,0,150,34], fill=(0,0,0)); d.text((4,3), label, fill=(255,255,0), font=font)
        sheet.paste(im, ((i%cols)*(fw+4), (i//cols)*(fh+4)))
    sheet.save(os.path.join(out, f"s_{si//per:03d}.jpg"), quality=85)
print('done', (len(files)+per-1)//per)
