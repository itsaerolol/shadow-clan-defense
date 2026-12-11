"""Score a candidate image against the Aether gameplay reference set.
usage: python gap.py candidate.png [--json]"""
import sys, os, json, glob
import numpy as np
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
FR = os.path.join(ROOT, 'docs', 'aether', 'frames')
REFS = ['v2_0046_vote_start_hud','v2_0053_place_ghost_menu','v2_0075_upgrade_panel','v2_0186_hit_numbers',
        'v2_0226_explosion_vfx','v1b_0940_wave5_enemies_hp','v1b_0950_unit_panel_upgrade']
AXES = ['lum_mean','lum_std','sat_mean','hue_chi2','sky_frac','grass_frac','edge_density','dark_share','bright_clip']
W, H = 960, 540

def load(p):
    im = Image.open(p).convert('RGB').resize((W, H), Image.LANCZOS)
    return np.asarray(im, dtype=np.float32) / 255.0

def hsv(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx = a.max(-1); mn = a.min(-1); d = mx - mn
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    h = np.zeros_like(mx)
    m = d > 1e-6
    rc = np.where(m, (mx - r) / np.maximum(d, 1e-6), 0); gc = np.where(m, (mx - g) / np.maximum(d, 1e-6), 0); bc = np.where(m, (mx - b) / np.maximum(d, 1e-6), 0)
    h = np.where(r == mx, bc - gc, np.where(g == mx, 2 + rc - bc, 4 + gc - rc))
    h = (h / 6.0) % 1.0
    h = np.where(m, h, 0)
    return h, s, mx

def hue_hist(a):
    h, s, v = hsv(a)
    m = (s > 0.15) & (v > 0.12)   # chromatic pixels only
    hist, _ = np.histogram(h[m], bins=18, range=(0, 1))
    return hist / max(hist.sum(), 1)

def metrics(a):
    lum = 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]
    h, s, v = hsv(a)
    top = slice(0, int(H * 0.25))
    ht, st, vt = h[top], s[top], v[top]
    blue = (ht > 0.5) & (ht < 0.70) & (st > 0.25) & (vt > 0.25)
    grass = (h > 0.19) & (h < 0.42) & (s > 0.35) & (v > 0.25)
    gy, gx = np.gradient(lum)
    mag = np.hypot(gx, gy)
    return {
        'lum_mean': float(lum.mean()), 'lum_std': float(lum.std()), 'sat_mean': float(s.mean()),
        'sky_frac': float(blue.mean()), 'grass_frac': float(grass.mean()),
        'edge_density': float((mag > 0.06).mean()),
        'dark_share': float((lum < 0.15).mean()),
        'bright_clip': float((a.max(-1) > 0.97).mean()),
    }, hue_hist(a)

def chi2(p, q): return float(0.5 * np.sum((p - q) ** 2 / (p + q + 1e-6)))

def ref_stats(refs=None):
    ms, hs = [], []
    for n in (refs or REFS):
        m, hh = metrics(load(os.path.join(FR, n + '.jpg'))); ms.append(m); hs.append(hh)
    avg = np.mean(hs, 0)
    for m, hh in zip(ms, hs): m['hue_chi2'] = chi2(hh, avg)
    band = {k: (min(m[k] for m in ms), max(m[k] for m in ms)) for k in AXES}
    return band, avg, ms

STRICT = [n for n in REFS if not n.startswith('v1b')]   # grass maps only (drops the underwater frames)
def score(path, quiet=False):
    band, avg, _ = ref_stats()
    sband, savg, _ = ref_stats(STRICT)
    m, hh = metrics(load(path)); m['hue_chi2'] = chi2(hh, avg)
    rows, npass = [], 0
    for k in AXES:
        lo, hi = band[k]; sp = hi - lo
        tol = 0.10 * max(sp, 1e-6)   # within 10% of the band edge (of band width)
        ok = lo - tol <= m[k] <= hi + tol
        npass += ok
        slo, shi = sband[k]; stol = 0.10 * max(shi - slo, 1e-6)
        sok = slo - stol <= m[k] <= shi + stol
        rows.append((k, m[k], lo, hi, ok, slo, shi, sok))
    if not quiet:
        print(f"{'axis':<14}{'candidate':>10}{'ref min':>10}{'ref max':>10}  pass | grass-only band (5 frames)")
        for k, v, lo, hi, ok, slo, shi, sok in rows:
            print(f"{k:<14}{v:>10.3f}{lo:>10.3f}{hi:>10.3f}  {'PASS' if ok else 'FAIL'} | {slo:.3f}..{shi:.3f} {'PASS' if sok else 'FAIL'}")
        print(f"{npass}/{len(AXES)} axes pass (7-frame band), {sum(r[7] for r in rows)}/{len(AXES)} (grass-only band)")
        print('hue hist cand:', ' '.join(f'{x:.2f}' for x in hh))
        print('hue hist ref :', ' '.join(f'{x:.2f}' for x in avg))
    return rows, npass

if __name__ == '__main__':
    p = sys.argv[1]
    score(p)
