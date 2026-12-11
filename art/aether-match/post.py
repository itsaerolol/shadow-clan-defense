"""Post: bloom, soft haze toward the horizon, mild contrast/saturation grade, vignette. usage: post.py in out"""
import sys, numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter
import json, os
P = dict(soften=0.0, bloom=0.35, bloom_thr=0.82, haze=0.18, sat=1.0, contrast=1.0, vig=0.12)
if os.path.exists(os.path.join(os.path.dirname(__file__), 'post_params.json')):
    P.update(json.load(open(os.path.join(os.path.dirname(__file__), 'post_params.json'))))
im = Image.open(sys.argv[1]).convert('RGB')
if im.size != (1920, 1080): im = im.resize((1920, 1080), Image.LANCZOS)
a = np.asarray(im, np.float32) / 255
if P['soften'] > 0: a = gaussian_filter(a, (P['soften'], P['soften'], 0))
lum = a.max(-1)
bright = np.clip((lum - P['bloom_thr']) / (1 - P['bloom_thr']), 0, 1)[..., None] * a
bl = sum(gaussian_filter(bright, (s, s, 0)) * w for s, w in ((6, .5), (18, .35), (46, .25)))
a = a + bl * P['bloom']
H, W = a.shape[:2]
y = np.linspace(0, 1, H)[:, None, None]
haze_col = np.array([0.72, 0.84, 0.97], np.float32)
hz = np.clip(1 - y / 0.5, 0, 1) ** 1.5 * P['haze']
a = a * (1 - hz) + haze_col * hz
g = a.mean(-1, keepdims=True); a = g + (a - g) * P['sat']
a = (a - 0.5) * P['contrast'] + 0.5
yy, xx = np.mgrid[0:H, 0:W]; r = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2))
a *= 1 - P['vig'] * np.clip(r - 0.5, 0, 1)[..., None]
Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(sys.argv[2])
