import sys, numpy as np
from scipy.io import wavfile
from scipy.signal import stft
from PIL import Image, ImageDraw, ImageFont
sr, x = wavfile.read(sys.argv[1]); x = x.astype(np.float32)/32768
t0, t1, out = float(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
seg = x[int(t0*sr):int(t1*sr)]
f, t, Z = stft(seg, sr, nperseg=1024, noverlap=1024-220)
M = 20*np.log10(np.abs(Z)+1e-6)
fmax = 8000; M = M[f<=fmax][::-1]
M = np.clip((M+90)/70, 0, 1)
img = Image.fromarray((M*255).astype(np.uint8)).resize((1600, 500))
img = img.convert('RGB'); d = ImageDraw.Draw(img)
font = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 16)
for s in np.arange(np.ceil(t0), t1, 1.0):
    xp = int((s-t0)/(t1-t0)*1600); d.line([(xp,0),(xp,500)], fill=(255,0,0)); d.text((xp+2,2), f"{s:.0f}", fill=(255,255,0), font=font)
for hz in (1000,2000,4000,6000):
    yp = int(500 - hz/fmax*500); d.line([(0,yp),(20,yp)], fill=(0,255,0)); d.text((22,yp-8), f"{hz}", fill=(0,255,0), font=font)
img.save(out)
