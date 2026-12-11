import sys, os, math, random, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import lib
A = STYLE in 'ACDEG'      # chunky decor sizes
BR = STYLE in 'ACE'       # bright palette
KIND = {'A': 'chibi', 'E': 'chibi', 'B': 'anime', 'F': 'anime', 'C': 'block', 'D': 'block', 'G': 'tall'}[STYLE]
NEON = STYLE in 'CE'
SGROUND = STYLE in 'BCEF'
random.seed(11)
reset()
lib.COLL = bpy.context.scene.collection
sc = bpy.context.scene
FXC = bpy.data.collections.new('FX'); sc.collection.children.link(FXC)
MAINC = sc.collection

def C(a, b):
    if isinstance(a, str): return a if BR else b
    return a if A else b
VERM = '#e8452a'
def desat(h, k=.55):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    y = .3 * c[0] + .59 * c[1] + .11 * c[2]
    c = [v + (y - v) * k for v in c]
    return '#%02x%02x%02x' % tuple(int(max(0, min(1, v)) * 255) for v in c)
def boost(h, f=1.7, add=.04):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    c = [min(1, v * f + add) for v in c]
    return '#%02x%02x%02x' % tuple(int(v * 255) for v in c)
def Mt(name, a, b=None, **kw):
    keep = kw.pop('keep', False)
    if BR: return mat(name, a, **kw)
    col = b or a
    if kw.get('gstr', 0) <= 0 and not kw.get('halo'):
        col = boost(col, 1.7 if lib.TOON else 1.45)
        if STYLE == 'D' and not keep: col = desat(col, .6)
    return mat(name, col, **kw)
def cyl(b, key, m, c, rx, ry, h, rot=None, seg=None, smooth=None):
    if lib.BLOCK and lib.CHARS and key in ('band', 'scarf', 'belt') and seg is None:
        seg = 4; rot = Rz(math.pi / 4).to_3x3(); rx *= 1.414; ry *= 1.414
    M = T(V(c)) @ (rot.to_4x4() if rot is not None else Matrix.Identity(4)) @ S3(rx, ry, 1)
    b._add(key, m, t_cone(1, 1, h, seg or b.cseg), M, b.smooth if smooth is None else smooth)
def cone_at(b, key, m, base, tip, r, seg=None):
    b.limb(key, m, base, tip, r, 0.002, seg=seg)

ELEM = {'fire': '#ff5a1f', 'water': '#2f8cff', 'wind': '#5be3b8', 'earth': '#d9a62e'}
GOLD = C('#f2b632', '#e9b13a'); JADE = C('#3fd6a0', '#34c996')

# ------------------------------------------------------------------ proportions
if KIND == 'chibi':  # chibi: head ~40% of height
    PN = dict(hip_z=.30, thigh=.15, shin=.15, hip_w=.075, lr0=.062, lr1=.05, lr2=.045, boot=(.07, .10, .05),
              torso_c=.45, torso_r=(.165, .125, .16), waist_c=.36, waist_r=(.15, .115, .09),
              sh_z=.53, sh_w=.155, up=.115, fo=.115, ar0=.052, ar1=.046, ar2=.042, hand=.052,
              head_c=.775, head_r=(.225, .21, .205))
elif KIND == 'anime':  # anime ~ 6.5 heads
    PN = dict(hip_z=.50, thigh=.25, shin=.25, hip_w=.058, lr0=.058, lr1=.043, lr2=.035, boot=(.042, .072, .038),
              torso_c=.655, torso_r=(.12, .072, .16), waist_c=.56, waist_r=(.092, .062, .08),
              sh_z=.775, sh_w=.128, up=.17, fo=.165, ar0=.042, ar1=.034, ar2=.03, hand=.033,
              head_c=.92, head_r=(.068, .076, .083))
elif KIND == 'block':   # Roblox R15-ish blocky avatar
    PN = dict(hip_z=.41, thigh=.2, shin=.2, hip_w=.10, lr0=.088, lr1=.085, lr2=.082, boot=(.095, .12, .06),
              torso_c=.60, torso_r=(.21, .11, .20), waist_c=.43, waist_r=(.19, .10, .05),
              sh_z=.76, sh_w=.30, up=.19, fo=.19, ar0=.085, ar1=.082, ar2=.08, hand=.085,
              head_c=.90, head_r=(.135, .13, .135))
else:                    # tall low-poly, head ~1/4
    PN = dict(hip_z=.38, thigh=.19, shin=.19, hip_w=.075, lr0=.058, lr1=.05, lr2=.044, boot=(.055, .09, .045),
              torso_c=.58, torso_r=(.145, .10, .16), waist_c=.46, waist_r=(.12, .09, .09),
              sh_z=.70, sh_w=.15, up=.14, fo=.14, ar0=.048, ar1=.042, ar2=.038, hand=.045,
              head_c=.86, head_r=(.14, .13, .13))
SCN = {'chibi': 2.1, 'anime': 2.9, 'block': 2.3, 'tall': 2.4}[KIND]

# ------------------------------------------------------------------ poses
def D(x, y, z): return V((x, y, z))
POSES = {
 'ready': dict(R=D(.25, .62, -.42), L=D(-.38, .42, -.55), feet=[(-.02, -.10, 0), (.03, .13, 0)], drop=.05, lean=.12, twist=.18, blade=D(.15, .85, .45)),
 'guard': dict(R=D(.12, .62, .22), L=D(-.06, .55, .06), feet=[(-.03, -.12, 0), (.05, .14, 0)], drop=.10, lean=.14, twist=.30, blade=D(.05, .70, .72)),
 'throw': dict(R=D(.20, -.10, .92), L=D(-.30, .72, .28), feet=[(-.04, .20, 0), (.07, -.14, 0)], drop=.12, lean=.26, twist=-.40, blade=D(.05, .85, .52)),
 'crouch': dict(R=D(.32, .55, .20), L=D(-.28, .58, .05), feet=[(-.03, .06, 0), (.05, -.06, 0)], drop=.34, lean=.30, twist=.15, blade=D(.0, .9, .42)),
 'hero': dict(R=D(.30, .62, .62), L=D(-.52, .12, -.50), feet=[(-.06, -.12, 0), (.08, .16, 0)], drop=.07, lean=.05, twist=.28, blade=D(.12, .70, .70)),
 'stand': dict(R=D(.22, .55, .35), L=D(-.28, .62, .15), feet=[(-.02, -.05, 0), (.03, .07, 0)], drop=.02, lean=.12, twist=-.2, blade=D(.0, .9, .4)),
}

def flow(p0, L, n=4, droop=.3, wave=.03, side=0.0, up=0.0):
    p0 = V(p0); out = []
    for k in range(n + 1):
        t = k / n
        out.append(p0 + V((side * t + wave * math.sin(t * 5.5), -L * t, up * t - droop * L * t * t)))
    return out

def katana(b, P, hand, d, L, elem_hex, mblade, mhandle, mgold, mglow, SCl=1.0):
    d = V(d).normalized()
    w = (.034 if A else .02) * SCl
    b.limb('hilt', mhandle, hand - d * .08, hand + d * .055, .016 * SCl, .016 * SCl, seg=6)
    cyl(b, 'tsuba', mgold, hand + d * .06, .04 * SCl, .04 * SCl, .012, rot=align_z(d).to_3x3(), seg=10)
    base = hand + d * .068
    up = V((0, 0, 1)); side = d.cross(up).normalized() if abs(d.z) < .95 else V((1, 0, 0))
    pts = [base + d * L * t + up * (math.sin(t * math.pi) * -.0) + side * 0 for t in (0, .35, .7, 1.0)]
    # slight curve
    pts = [p + (up * 0.0) for p in pts]
    pts = [base + d * L * t + side * (.03 * t * t) for t in (0, .3, .65, 1)]
    b.strip('blade', mblade, pts, w, w * .55, .008 * SCl, xhint=up)
    b.strip('edge', mglow, [p + up * 0.0 for p in pts], w * .30, w * .16, .012 * SCl, xhint=up)

def kunai(b, hand, d, mblade, mhandle, mglow, k=1.0):
    d = V(d).normalized()
    b.limb('kh', mhandle, hand - d * .06 * k, hand + d * .03 * k, .014 * k, .014 * k, seg=6)
    nrm = d.cross(V((0, 0, 1)))
    if nrm.length < .1: nrm = V((1, 0, 0))
    b.torus('kr', mhandle, hand - d * .085 * k, .026 * k, .008 * k, rot=frame_from(nrm).to_3x3())
    b.limb('kb', mblade, hand + d * .03 * k, hand + d * .11 * k, .028 * k, .022 * k, seg=4)
    b.limb('kb2', mblade, hand + d * .11 * k, hand + d * .22 * k, .022 * k, .002, seg=4)

def ring_fx(name, pos, r, col, SCl=1.0, alpha=.9):
    if NEON: col = '#2de6ff'
    old = lib.COLL; lib.COLL = FXC; oc = lib.CHARS; lib.CHARS = False
    b = Builder(name, T(V(pos)), ol=0.0)
    m = Mt(f'ring_{col}', col, glow=col, gstr=4)
    b.torus('r', m, (0, 0, 0.03), r, .028 * SCl)
    b.finish()
    lib.COLL = old; lib.CHARS = oc

def build_ninja(name, pos, face, elem, pose_name, SC=None, hero=False, z0=0.0, weapon='katana', ring=True):
    P = PN; SC = SC or SCN; ps = POSES[pose_name]
    ec = ELEM[elem]
    cloth = Mt('cloth_h' if hero else 'cloth', '#5a6794' if hero else ('#5565a8' if STYLE == 'C' else '#434b6e'), '#3a3f78' if hero else '#2b2f4f', rough=.8, rim=(0.25, 0.3, 0.7), rim_amt=.35)
    cloth2 = Mt('cloth2', '#2c3250', '#1d2038', rough=.8, rim=(0.2, 0.2, 0.5), rim_amt=.3)
    wrap = Mt('wrap', '#6f7796', '#3a4676', rough=.8)
    skin = Mt('skin', '#f0c19a', '#e9bb98', rough=.7)
    leather = Mt('leather', '#6b4a33', '#3a2a22', rough=.8)
    steel = Mt('steel', '#d9e3ee', '#c7d6e6', rough=.3, metal=.7, rim=(.6, .8, 1), rim_amt=.5)
    mgold = Mt('gold', GOLD, GOLD, rough=.35, metal=.6, rim=(1, .9, .5), rim_amt=.4)
    mE = Mt(f'E_{elem}', ec, ec, rough=.55, rim=(1, 1, 1), rim_amt=.25)
    if STYLE == 'D': mE = Mt('E_verm', VERM, VERM, rough=.55, rim=(1, 1, 1), rim_amt=.25, keep=True)
    mG = Mt(f'G_{elem}', ec, ec, glow=ec, gstr=3.5)
    white = Mt('white', '#ffffff', '#f4f6ff', rough=.4)
    black = Mt('black', '#14151f', '#0c0d18', rough=.5)
    lib.CHARS = True
    root = T(V((pos[0], pos[1], z0))) @ Rz(face) @ S3(SC, SC, SC)
    b = Builder(name, root, ol=0.02)
    hip0 = V((0, 0, P['hip_z'])); drop = ps['drop'] * (P['thigh'] + P['shin'])
    dz = -drop; hw = P['hip_w']
    # legs
    for i, side in enumerate((-1, 1)):
        hp = V((side * hw, 0, P['hip_z'] + dz)); fx, fy, fl = ps['feet'][i]
        ft = V((side * hw + fx * (1 if side > 0 else 1), fy, P['boot'][2] + fl))
        knee, ank = ik2(hp, ft, P['thigh'], P['shin'], V((side * .12, 1, 0)))
        b.limb('legs', cloth2, hp, knee, P['lr0'], P['lr1']); b.sph('legs', cloth2, knee, P['lr1'] * 1.05)
        b.limb('legs', cloth2, knee, ank, P['lr1'], P['lr2'])
        b.sph('boots', black, ank + V((0, P['boot'][1] * .35, -P['boot'][2] * .25)), P['boot'])
        b.limb('wraps', wrap, ank + V((0, 0, .05 * (1 if A else .6))), ank - V((0, 0, .0)), P['lr2'] * 1.22, P['lr2'] * 1.22, seg=8)
        b.sph('legs', cloth2, hp, P['lr0'] * 1.02)
    # upper frame
    U = T(V((0, 0, dz))) @ T(hip0) @ Rx(-ps['lean']) @ Rz(ps['twist']) @ T(-hip0)
    b.frame = U
    tr = P['torso_r']; tc = P['torso_c']
    b.sph('torso', cloth, (0, 0, tc), tr)
    b.sph('waist', cloth2, (0, 0, P['waist_c']), P['waist_r'])
    # chest wrap sash (X)
    zs = tc + tr[2] * .45; zl = tc - tr[2] * .55
    b.limb('sash', wrap, (-tr[0] * .85, tr[1] * .55, zs), (tr[0] * .85, tr[1] * .55, zl), .02 + (.012 if A else 0), .02 + (.012 if A else 0), seg=6)
    b.limb('sash', wrap, (tr[0] * .85, tr[1] * .55, zs), (-tr[0] * .85, tr[1] * .55, zl), .016 + (.012 if A else 0), .016 + (.012 if A else 0), seg=6)
    # belt + knot
    bz = P['waist_c'] - (.02 if A else -.0)
    cyl(b, 'belt', mE, (0, 0, bz), P['waist_r'][0] * 1.06, P['waist_r'][1] * 1.08, .065 if A else .04)
    b.sph('belt', mE, (P['waist_r'][0] * .35, -P['waist_r'][1] * 1.0, bz), .035 if A else .022)
    b.strip('belt', mE, [(P['waist_r'][0] * .35, -P['waist_r'][1] * 1.0, bz), (.07, -.15, bz - .06), (.09, -.26, bz - .15)], .045 if A else .03, .03 if A else .02, .008)
    b.strip('belt', mE, [(P['waist_r'][0] * .2, -P['waist_r'][1] * 1.0, bz), (-.02, -.14, bz - .02), (-.05, -.24, bz - .10)], .045 if A else .03, .03 if A else .02, .008)
    # shoulders / arms
    hands = {}
    R = P['up'] + P['fo']
    for side, key in ((1, 'R'), (-1, 'L')):
        sh = V((side * P['sh_w'], 0, P['sh_z']))
        tgt = sh + ps[key] * R * 1.0
        el, hd = ik2(sh, tgt, P['up'], P['fo'], V((side * .5, -1, -.25)))
        b.sph('sleeve', cloth, sh, P['ar0'] * 1.25)
        b.limb('sleeve', cloth, sh, el, P['ar0'], P['ar1']); b.sph('sleeve', cloth, el, P['ar1'] * 1.05)
        b.limb('sleeve', cloth, el, hd, P['ar1'], P['ar2'])
        # bracer / wrist band
        fd = (hd - el).normalized()
        b.limb('brace', wrap if A else steel, hd - fd * P['fo'] * .62, hd - fd * .005, P['ar2'] * 1.18, P['ar2'] * 1.16, seg=8)
        b.sph('hand', black if not A else cloth2, hd + fd * P['hand'] * .15, P['hand'])
        hands[key] = (hd, el)
    # head
    hc = V((0, 0, P['head_c'])); hr = P['head_r']
    b.sph('hood', cloth, hc, hr)
    b.sph('hood', cloth, hc + V((0, -hr[1] * .55, hr[2] * .1)), (hr[0] * .88, hr[1] * .65, hr[2] * .95))
    # hood tail / knot
    b.limb('hood', cloth, hc + V((0, -hr[1] * .8, hr[2] * .45)), hc + V((0, -hr[1] * 1.7, hr[2] * .2)), hr[0] * .22, hr[0] * .06, seg=7)
    # neck (anime)
    if not A: b.limb('neck', cloth2, (0, 0, P['sh_z'] - .04), hc - V((0, 0, hr[2] * .8)), .034, .03, seg=8)
    # face band (eye slit)
    b.sph('face', skin, hc + V((0, hr[1] * .74, hr[2] * .02)), (hr[0] * .82, hr[1] * .32, hr[2] * (.30 if A else .20)))
    eo = .13 * hr[1] if lib.BLOCK else 0
    ex = hr[0] * (.40 if A else .38); ez = hc.z + hr[2] * (.02 if A else .03)
    if A:
        for s_ in (-1, 1):
            b.sph('eye', white, (s_ * ex, hc.y + eo + hr[1] * .93, ez), (hr[0] * .20, hr[1] * .07, hr[2] * .17), smooth=False)
            b.sph('eye', mG, (s_ * ex, hc.y + eo + hr[1] * 1.0, ez - .004), (hr[0] * .11, hr[1] * .05, hr[2] * .13), smooth=False)
            b.sph('pupil', black, (s_ * ex, hc.y + eo + hr[1] * 1.04, ez - .004), (hr[0] * .05, hr[1] * .03, hr[2] * .09), smooth=False)
            b.box('brow', black, (s_ * ex, hc.y + eo + hr[1] * .93, ez + hr[2] * .24), (hr[0] * .30, .014, .018), rot=Rz(0).to_3x3() @ Matrix.Rotation(s_ * .38, 3, 'Y'), bev=.3)
    else:
        for s_ in (-1, 1):
            b.sph('eye', white, (s_ * ex, hc.y + eo + hr[1] * .93, ez), (hr[0] * .22, hr[1] * .06, hr[2] * .075))
            b.sph('eye', mG, (s_ * ex, hc.y + eo + hr[1] * .98, ez - .0), (hr[0] * .10, hr[1] * .05, hr[2] * .07))
            b.box('brow', black, (s_ * ex, hc.y + eo + hr[1] * .93, ez + hr[2] * .17), (hr[0] * .34, .007, .01), rot=Matrix.Rotation(s_ * .30, 3, 'Y'), bev=.3)
    if lib.BLOCK:
        mh = Mt('hair_' + elem, ec if STYLE == 'C' else '#d8d6cc', ec if STYLE == 'C' else '#d8d6cc', rough=.6, keep=True)
        for k in range(8):
            a_ = -1.05 + k * .3
            base = hc + V((a_ * hr[0] * .8, -hr[1] * .1, hr[2] * .85))
            tip = base + V((a_ * hr[0] * .8, -hr[1] * (.3 + .7 * abs(a_)), hr[2] * (.75 + .5 * (1 - abs(a_)))))
            b.limb('hair', mh, base, tip, hr[0] * .3, .004, seg=4)
    # headband
    hz = hc.z + hr[2] * .52; rr = math.sqrt(1 - .52 ** 2)
    cyl(b, 'band', mE, (0, hc.y, hz), hr[0] * rr * 1.04, hr[1] * rr * 1.04, hr[2] * .20)
    b.box('plate', steel, (0, hr[1] * rr * 1.06, hz), (hr[0] * .50, .014, hr[2] * .25), bev=.3)
    b.sph('plate', mG, (0, hr[1] * rr * 1.08 + .005, hz), (hr[0] * .12, .006, hr[2] * .10), smooth=False)
    tl = 1.0 * (1.4 if hero else 1)
    for s_ in (-1, 1):
        b.strip('tail', mE, flow((s_ * .012, -hr[1] * rr * 1.0, hz), (.16 if A else .15) * tl, 4, .55, .02, side=s_ * .05), .045 if A else .03, .03 if A else .02, .008)
    # scarf
    nz = hc.z - hr[2] * (.80 if A else .72)
    cyl(b, 'scarf', mE, (0, 0, nz), (.155 if A else .06), (.125 if A else .06), .075 if A else .055)
    sl = 1.3 if hero else 1.0
    b.strip('scarfT', mE, flow((.04, -.05, nz), (.38 if A else .36) * sl, 5, .5, .025, side=.1, up=.02), (.09 if hero else .065) if A else (.06 if hero else .045), .05 if A else .03, .01)
    # weapon
    hd = hands['R'][0]
    kd = ps['blade']
    if weapon == 'katana':
        katana(b, P, hd, kd, .30 if A else .38, ec, steel, leather, mgold, mG)
    elif weapon == 'kunai':
        kunai(b, hd, kd, steel, leather, mG, 1.6 if A else .8)
    # sheath on back
    if weapon != 'katana' or hero:
        b.limb('sheath', black, (-.04, -tr[1] * 1.1, P['sh_z'] - .02), (.08, -tr[1] * 1.15, P['torso_c'] - tr[2] * .9), .02, .02, seg=6)
        b.limb('sheath', leather, (-.04, -tr[1] * 1.1, P['sh_z'] - .02), (-.07, -tr[1] * 1.1, P['sh_z'] + .06), .013, .013, seg=6)
    if hero:
        # gold pauldron + clan crest
        for s_ in (-1, 1):
            b.sph('paul', mgold, (s_ * P['sh_w'] * 1.05, 0, P['sh_z'] + .015), (P['ar0'] * 1.9, P['ar0'] * 1.7, P['ar0'] * 1.1))
        b.sph('crest', mgold, (0, tr[1] * 1.0, P['torso_c'] + tr[2] * .15), (.045, .018, .045))
        b.sph('crest', mG, (0, tr[1] * 1.05, P['torso_c'] + tr[2] * .15), (.022, .012, .022))
        for k, el in enumerate(('fire', 'water', 'wind', 'earth')):
            mm = Mt(f'G_{el}', ELEM[el], ELEM[el], glow=ELEM[el], gstr=3.5)
            b.box('sashband', mm, (-.045 + k * .03, tr[1] * .85 + .02, bz - .02), (.022, .012, .08 if A else .06), bev=.3)
        build_coins(b, P, tr, mgold, hero_scale=1.0)
    b.frame = Matrix.Identity(4)
    b.finish(ol=0.02)
    lib.CHARS = False
    if ring:
        ring_fx(name + '_ring', (pos[0], pos[1], z0), (.55 if A else .38) * SC / 1.5, ec, SC if A else SC * .7)
    return root @ U @ V(hands['R'][0])

def build_coins(b, P, tr, mgold, hero_scale=1.0):
    jade = Mt('jade', JADE, JADE, rough=.3, rim=(.7, 1, .9), rim_amt=.5)
    dark = Mt('coinhole', '#3a2a10', '#241808')
    rope = Mt('rope', '#b79a62', '#6e5a36')
    n = 21 if A else 24; t = .034 if A else .03; rad = .155 if A else .115
    base = P['hip_z'] + (.03 if A else .0); yb = -(tr[1] + rad + .02)
    for i in range(n):
        z = base + i * t * 1.03
        jx = random.uniform(-.008, .008); jy = random.uniform(-.006, .006)
        m = jade if i % 4 == 2 else mgold
        cyl(b, 'coin', m, (jx, yb + jy, z), rad, rad, t, seg=14 if A else 24, smooth=False if A else True)
        cyl(b, 'coinface', dark, (jx, yb + jy, z), rad * .98, rad * .98, t * .72, seg=6, smooth=False)
        # square hole accent on the rim edge
        b.box('coinedge', dark, (jx + rad * .93, yb + jy, z), (.012, .03, t * .5), bev=.2) if False else None
    top = base + n * t * 1.03
    for z in (base + .1 * (top - base), base + .5 * (top - base), base + .88 * (top - base)):
        b.torus('rope', rope, (0, yb, z), rad * 1.02, .011)
    # straps to chest
    for s_ in (-1, 1):
        b.limb('strap', rope, (s_ * rad * .85, yb + .01, base + .55 * (top - base)), (s_ * tr[0] * .85, 0, P['sh_z'] + .0), .012, .012, seg=5)
        b.limb('strap', rope, (s_ * tr[0] * .85, 0, P['sh_z'] + .0), (s_ * tr[0] * .7, tr[1] * .95, P['torso_c'] - .02), .012, .012, seg=5)
    # backboard
    b.box('board', Mt('wood', '#6f4a2c', '#2d2018'), (0, yb + rad * .9, (base + top) / 2), (rad * 1.3, .03, top - base + .06), bev=.3)
    # halo + sparkle
    halo = mat('coinhalo', '#ffd36a', glow='#ffc94a', gstr=4, alpha=.07, halo=True)
    b.sph('halo', halo, (0, yb, (base + top) / 2), (rad * 1.5, rad * 1.5, (top - base) * .62), seg=(16, 10), smooth=True)
    return None

# ------------------------------------------------------------------ oni
if KIND == 'chibi':
    PO = dict(hip_z=.27, thigh=.13, shin=.13, hip_w=.105, lr0=.095, lr1=.082, lr2=.072, boot=(.105, .125, .06),
              torso_c=.46, torso_r=(.27, .22, .21), waist_c=.35, waist_r=(.24, .20, .12),
              sh_z=.56, sh_w=.27, up=.12, fo=.13, ar0=.09, ar1=.078, ar2=.072, hand=.09,
              head_c=.80, head_r=(.255, .225, .21))
elif KIND == 'block':
    PO = dict(hip_z=.41, thigh=.2, shin=.2, hip_w=.12, lr0=.11, lr1=.105, lr2=.1, boot=(.12, .14, .07),
              torso_c=.62, torso_r=(.27, .15, .23), waist_c=.43, waist_r=(.23, .12, .06),
              sh_z=.80, sh_w=.38, up=.19, fo=.19, ar0=.105, ar1=.1, ar2=.095, hand=.1,
              head_c=.93, head_r=(.16, .15, .15))
elif KIND == 'tall':
    PO = dict(hip_z=.38, thigh=.19, shin=.19, hip_w=.11, lr0=.085, lr1=.075, lr2=.065, boot=(.09, .11, .055),
              torso_c=.60, torso_r=(.23, .15, .19), waist_c=.45, waist_r=(.19, .12, .09),
              sh_z=.74, sh_w=.27, up=.15, fo=.15, ar0=.075, ar1=.068, ar2=.062, hand=.075,
              head_c=.88, head_r=(.17, .15, .14))
else:
    PO = dict(hip_z=.46, thigh=.24, shin=.23, hip_w=.085, lr0=.078, lr1=.060, lr2=.046, boot=(.06, .095, .04),
              torso_c=.68, torso_r=(.17, .105, .17), waist_c=.56, waist_r=(.115, .085, .09),
              sh_z=.81, sh_w=.19, up=.19, fo=.18, ar0=.064, ar1=.052, ar2=.045, hand=.052,
              head_c=.945, head_r=(.072, .078, .08))
ONI_POSES = {
 'club_up': dict(R=D(.70, .05, .80), L=D(-.60, .45, -.10), feet=[(-.06, -.06, 0), (.08, .16, 0)], drop=.04, lean=.04, twist=.10, blade=D(.55, -.05, .85)),
 'club_fwd': dict(R=D(.38, .55, .62), L=D(-.55, .45, .10), feet=[(-.05, -.10, 0), (.07, .17, 0)], drop=.08, lean=.22, twist=.20, blade=D(.20, .75, .55)),
 'hit': dict(R=D(.40, .20, .30), L=D(-.35, .68, .52), feet=[(-.06, -.14, 0), (.08, .02, .0)], drop=.10, lean=-.20, twist=-.25, blade=D(.35, .40, .30)),
 'march': dict(R=D(.35, .10, .85), L=D(-.55, .35, -.20), feet=[(-.05, -.14, 0), (.07, .16, 0)], drop=.05, lean=.10, twist=.15, blade=D(.25, -.10, .95)),
}

def build_oni(name, pos, face, pose_name, glow_hex, SC, boss=False):
    P = PO; ps = ONI_POSES[pose_name]
    skin = Mt('oni_skin', '#6a4a9e', '#2b1f52', rough=.7, rim=(.55, .3, .9), rim_amt=.55)
    skin2 = Mt('oni_skin2', '#8a66bd', '#3b2c6a', rough=.7, rim=(.55, .3, .9), rim_amt=.5)
    dark = Mt('oni_dark', '#2a2140', '#181030', rough=.7, rim=(.5, .2, .8), rim_amt=.4)
    bone = Mt('bone', '#efe2c6', '#cbbd9f', rough=.55, rim=(1, .9, .8), rim_amt=.3)
    iron = Mt('iron', '#4a4558', '#2a2842', rough=.5, metal=.5, rim=(.6, .4, 1), rim_amt=.5)
    club = Mt('clubwood', '#5a3f34', '#3a2a2c', rough=.7, rim=(.7, .3, .5), rim_amt=.4)
    cloth = Mt('oni_cloth', '#7a2f4a', '#3a1228', rough=.8)
    mG = Mt('OG_' + glow_hex, glow_hex, glow_hex, glow=glow_hex, gstr=4.5)
    hairm = Mt('oni_hair', '#4d3c80', '#c8c1dc', rough=.8)
    lib.CHARS = True
    root = T(V((pos[0], pos[1], 0))) @ Rz(face) @ S3(SC, SC, SC)
    b = Builder(name, root, ol=0.026 if not boss else 0.032)
    hip0 = V((0, 0, P['hip_z'])); dz = -ps['drop'] * (P['thigh'] + P['shin']); hw = P['hip_w']
    for i, side in enumerate((-1, 1)):
        hp = V((side * hw, 0, P['hip_z'] + dz)); fx, fy, fl = ps['feet'][i]
        ft = V((side * hw + fx, fy, P['boot'][2] + fl))
        knee, ank = ik2(hp, ft, P['thigh'], P['shin'], V((side * .2, 1, 0)))
        b.limb('legs', skin, hp, knee, P['lr0'], P['lr1']); b.sph('legs', skin, knee, P['lr1'] * 1.1)
        b.limb('legs', skin, knee, ank, P['lr1'], P['lr2'])
        b.sph('feet', dark, ank + V((0, P['boot'][1] * .3, -P['boot'][2] * .2)), P['boot'])
        for k in (-1, 0, 1):   # toe claws
            b.limb('claw', bone, ank + V((k * P['boot'][0] * .5, P['boot'][1] * 1.0, -P['boot'][2] * .3)), ank + V((k * P['boot'][0] * .55, P['boot'][1] * 1.55, -P['boot'][2] * .4)), .014, .002, seg=5)
        b.sph('legs', skin, hp, P['lr0'] * 1.05)
    U = T(V((0, 0, dz))) @ T(hip0) @ Rx(-ps['lean']) @ Rz(ps['twist']) @ T(-hip0)
    b.frame = U
    tr = P['torso_r']; tc = P['torso_c']
    b.sph('torso', skin, (0, 0, tc), tr)
    b.sph('waist', skin, (0, 0, P['waist_c']), P['waist_r'])
    # pecs + belly highlight
    for s_ in (-1, 1):
        b.sph('pec', skin2, (s_ * tr[0] * .42, tr[1] * .55, tc + tr[2] * .25), (tr[0] * .42, tr[1] * .5, tr[2] * .32))
    # glowing runes on chest
    b.box('rune', mG, (0, tr[1] * .98, tc + tr[2] * .05), (.012, .01, tr[2] * .45), bev=.3)
    for s_ in (-1, 1):
        b.box('rune', mG, (s_ * .045, tr[1] * .96, tc + tr[2] * .12), (.05, .01, .012), rot=Matrix.Rotation(s_ * .6, 3, 'Y'), bev=.3)
    # loincloth
    wc = P['waist_c']; wr = P['waist_r']
    cyl(b, 'belt', iron, (0, 0, wc - .01), wr[0] * 1.08, wr[1] * 1.1, .06)
    b.box('cloth', cloth, (0, wr[1] * 1.0, wc - .09), (wr[0] * 1.2, .03, .16 if A else .2), bev=.3)
    for k in (-1, 0, 1):
        b.box('stripe', mG, (k * wr[0] * .45, wr[1] * 1.0 + .02, wc - .09), (.02, .01, .11 if A else .14), bev=.3)
    # arms
    R = P['up'] + P['fo']; hands = {}
    for side, key in ((1, 'R'), (-1, 'L')):
        sh = V((side * P['sh_w'], 0, P['sh_z']))
        tgt = sh + ps[key] * R
        el, hd = ik2(sh, tgt, P['up'], P['fo'], V((side * .6, -1, -.2)))
        b.sph('arm', skin, sh, P['ar0'] * 1.3)
        b.limb('arm', skin, sh, el, P['ar0'], P['ar1']); b.sph('arm', skin, el, P['ar1'] * 1.08)
        b.limb('arm', skin, el, hd, P['ar1'], P['ar2'])
        fd = (hd - el).normalized()
        b.limb('cuff', iron, hd - fd * P['fo'] * .55, hd - fd * .005, P['ar2'] * 1.3, P['ar2'] * 1.25, seg=8)
        b.limb('cuffg', mG, hd - fd * P['fo'] * .58, hd - fd * P['fo'] * .5, P['ar2'] * 1.32, P['ar2'] * 1.32, seg=8)
        b.sph('hand', skin, hd + fd * P['hand'] * .2, P['hand'] * 1.1)
        for k in (-1, 0, 1):
            b.limb('claw', bone, hd + fd * P['hand'] * .9 + V((k * P['hand'] * .5, 0, 0)), hd + fd * P['hand'] * 1.8 + V((k * P['hand'] * .6, 0, 0)), .012, .002, seg=5)
        # spiked shoulder pad
        b.sph('pad', iron, sh + V((side * P['ar0'] * .6, 0, P['ar0'] * .9)), (P['ar0'] * 1.5, P['ar0'] * 1.4, P['ar0'] * .9))
        for k in range(3):
            a = (k - 1) * .5
            b.limb('spike', bone, sh + V((side * P['ar0'] * (.8 + abs(a)), 0, P['ar0'] * 1.3)), sh + V((side * P['ar0'] * (1.3 + abs(a) * 2) , a * .06, P['ar0'] * 3.0)), .02 if A else .014, .002, seg=5)
        hands[key] = hd
    # head
    hc = V((0, 0, P['head_c'])); hr = P['head_r']
    fo = .14 if lib.BLOCK else 0
    b.sph('head', skin, hc, hr)
    b.sph('jaw', skin, hc + V((0, hr[1] * .3, -hr[2] * .45)), (hr[0] * .85, hr[1] * .75, hr[2] * .55))
    # brow ridge
    b.box('brow', dark, hc + V((0, hr[1] * (.8 + fo), hr[2] * .22)), (hr[0] * 1.5, hr[1] * (.24 + fo), hr[2] * .2), bev=.5, smooth=False)
    for s_ in (-1, 1):
        ex = s_ * hr[0] * .42
        b.sph('eye', mG, hc + V((ex, hr[1] * (.86 + fo), hr[2] * .05)), (hr[0] * .22, hr[1] * (.09 + fo), hr[2] * .13), rot=Matrix.Rotation(s_ * -.4, 3, 'Y'))
        b.box('brow', dark, hc + V((ex, hr[1] * (.9 + fo), hr[2] * .26)), (hr[0] * .6, hr[1] * (.1 + fo), hr[2] * .1), rot=Matrix.Rotation(s_ * .55, 3, 'Y'), bev=.4, smooth=False)
        # tusks
        b.limb('tusk', bone, hc + V((s_ * hr[0] * .38, hr[1] * (.78 + fo), -hr[2] * .55)), hc + V((s_ * hr[0] * .50, hr[1] * (1.0 + fo), -hr[2] * .05)), hr[0] * .09, .004, seg=6)
        # ears
        b.limb('ear', skin, hc + V((s_ * hr[0] * .92, 0, hr[2] * .1)), hc + V((s_ * hr[0] * 1.5, -hr[1] * .1, hr[2] * .4)), hr[0] * .16, .004, seg=5)
        # horns (curved, 2 segments)
        h0 = hc + V((s_ * hr[0] * .45, hr[1] * .15, hr[2] * .85))
        h1 = h0 + V((s_ * hr[0] * .35, hr[1] * .1, hr[2] * .55))
        h2 = h1 + V((s_ * hr[0] * .05, hr[1] * .35, hr[2] * (.75 if boss else .45)))
        hs = 1.3 if boss else 1.0
        hs *= 1.0 if A else 1.5
        b.limb('horn', bone, h0, h1, hr[0] * .17 * hs, hr[0] * .12 * hs, seg=7)
        b.limb('horn', bone, h1, h2, hr[0] * .12 * hs, hr[0] * .008, seg=7)
        b.limb('horntip', mG, h1 + (h2 - h1) * .72, h2, hr[0] * .06 * hs, hr[0] * .008, seg=6)
    # mouth + teeth
    b.sph('mouth', black := Mt('mouthblack', '#120a14', '#050208'), hc + V((0, hr[1] * (.78 + fo), -hr[2] * .45)), (hr[0] * .5, hr[1] * (.18 + fo), hr[2] * .22))
    for k in (-2, -1, 0, 1, 2):
        b.limb('teeth', bone, hc + V((k * hr[0] * .17, hr[1] * (.93 + fo), -hr[2] * .3)), hc + V((k * hr[0] * .17, hr[1] * (.95 + fo), -hr[2] * .5)), hr[0] * .055, .003, seg=4)
    # mane of hair
    for k in range(7):
        a = -1.2 + k * .4
        b.limb('mane', hairm, hc + V((math.sin(a) * hr[0] * .6, -hr[1] * .55, hr[2] * (.4 + .35 * math.cos(a)))),
               hc + V((math.sin(a) * hr[0] * 1.2, -hr[1] * 1.45, hr[2] * (.5 + .9 * math.cos(a) * .5))), hr[0] * .22, .004, seg=5)
    # club
    hd = hands['R']; kd = V(ps['blade']).normalized()
    L = (.5 if A else .62) * (1.15 if boss else 1.0)
    rb = (.08 if A else .07) * (1.2 if boss else 1.0)
    b.limb('club', club, hd - kd * .1, hd + kd * .22, rb * .38, rb * .45, seg=8)
    b.limb('club', club, hd + kd * .20, hd + kd * (.2 + L), rb * .55, rb * 1.35, seg=10)
    b.sph('club', club, hd + kd * (.2 + L), rb * 1.35)
    side = kd.cross(V((0, 0, 1))); side = side.normalized() if side.length > .1 else V((1, 0, 0))
    up = side.cross(kd).normalized()
    for t in (.35, .55, .75, .92):
        for k in range(6):
            a = k * math.pi / 3 + t * 2
            dr = (side * math.cos(a) + up * math.sin(a)).normalized()
            pc = hd + kd * (.2 + L * t); rr_ = rb * (.55 + .8 * t)
            b.limb('stud', iron, pc + dr * rr_ * .85, pc + dr * (rr_ + rb * .75), rb * .26, rb * .05, seg=5)
    for t in (.45, .7):
        pc = hd + kd * (.2 + L * t); rr_ = rb * (.55 + .8 * t)
        b.limb('clubrune', mG, pc + up * rr_ * .98 - kd * rb * .15, pc + up * rr_ * .98 + kd * rb * .15, rb * .13, rb * .13, seg=4)
    b.frame = Matrix.Identity(4)
    b.finish(ol=0.026 if not boss else 0.034)
    lib.CHARS = False
    # corruption disc + rune ring on ground
    gb = Builder(name + '_gr', T(V((pos[0], pos[1], 0))), ol=0)
    dm = mat('corrupt', '#2a123f', glow='#3a1060', gstr=.5, alpha=.55, halo=True)
    cyl(gb, 'disc', dm, (0, 0, .035), .55 * SC, .55 * SC, .02, seg=28, smooth=True)
    gb.finish()
    lib.COLL = FXC
    gb = Builder(name + '_gr2', T(V((pos[0], pos[1], 0))), ol=0)
    gb.torus('r', Mt('OR_' + glow_hex, glow_hex, glow_hex, glow=glow_hex, gstr=4), (0, 0, .05), .55 * SC, .03 * (1.3 if boss else 1))
    gb.finish()
    lib.COLL = MAINC
    return root @ U @ hands['R']

# ------------------------------------------------------------------ props
WOOD = ('#a06a3c', '#3b2a22'); WOOD2 = ('#7c4f2c', '#2b1e19')
if NEON: WOOD = ('#bd7a3e', ''); WOOD2 = ('#9a6030', '')
if STYLE == 'G': WOOD = ('#1d1a24', '#1d1a24'); WOOD2 = ('#14121c', '#14121c')
if STYLE == 'D': WOOD = ('#3b2a22', '#3b2a22'); WOOD2 = ('#2b1e19', '#2b1e19')
def wood(n=1): return Mt('wood' + str(n), WOOD[0] if n == 1 else WOOD2[0], WOOD[1] if n == 1 else WOOD2[1], rough=.28 if STYLE == 'G' else .8, metal=.15 if STYLE == 'G' else 0, rim=(.8, .7, 1), rim_amt=.25)
def trim(i=0):
    if NEON: return mat('neon%d' % (i % 2), ['#27e8ff', '#b45cff'][i % 2], glow=['#27e8ff', '#b45cff'][i % 2], gstr=7)
    if STYLE == 'G': return mat('goldtrim', '#d9a93f', rough=.3, metal=.9)
    return None
def stone(n=0):
    cs = [('#9aa0ad', '#3b4052'), ('#838a99', '#2f3345')]
    if NEON: cs = [('#8297bb', ''), ('#6f86ab', '')]
    return Mt('stone%d' % n, *cs[n], rough=.9, rim=(.7, .8, 1), rim_amt=.25)
def tile():
    if STYLE == 'G': return Mt('rooftile', '#1b1a24', '#1b1a24', rough=.5, metal=0, rim=(.6, .8, 1), rim_amt=.4)
    if NEON: return Mt('rooftile', '#2a469c', '', rough=.5, rim=(.6, .8, 1), rim_amt=.4)
    return Mt('rooftile', '#3b6a8a', '#1b2740', rough=.6, rim=(.6, .8, 1), rim_amt=.4)
def red():
    if STYLE in 'DG': return Mt('redlac', VERM, VERM, rough=.35, rim=(1, .6, .5), rim_amt=.3, keep=True)
    return Mt('redlac', '#c3402e', '#6d1d28', rough=.5, rim=(1, .6, .5), rim_amt=.3)
def lantern_glow(): return Mt('lantg', '#ffb64a', '#ffb64a', glow='#ffa03a', gstr=5)

def jrock(b, key, m, c, r, jitter=.28, seg=1):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2 if lib.SMOOTHM else 1, radius=1.0)
    for v in bm.verts: v.co *= 1 + random.uniform(-jitter, jitter)
    M = T(V(c)) @ Rz(random.uniform(0, 6.28)) @ S3(*r)
    b._add(key, m, bm, M, lib.SMOOTHM)

def build_tower(pos, face=0.0):
    TS = .85
    b = Builder('tower', T(V((pos[0], pos[1], 0))) @ Rz(face) @ S3(TS, TS, TS), ol=0.035)
    w = wood(1); w2 = wood(2); rt = tile(); rd = red(); gold = Mt('gold', GOLD, GOLD, rough=.35, metal=.6)
    H = 2.5; pr = .13
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.limb('post', w2, (sx * 1.0, sy * 1.0, 0), (sx * .82, sy * .82, H), pr * 1.15, pr, seg=C(7, 12))
            b.box('foot', stone(1), (sx * 1.0, sy * 1.0, .08), (.42, .42, .2), bev=.3)
            b.limb('post2', w2, (sx * .82, sy * .82, H), (sx * .82, sy * .82, H + 1.75), pr * .8, pr * .7, seg=C(6, 10))
    for z in (.85, 1.65):
        for sx in (-1, 1):
            b.limb('brace', w, (sx * (1.0 - z * .07), -1.0, z), (sx * (1.0 - z * .07), 1.0, z), .06, .06, seg=6)
            b.limb('brace', w, (sx * 1.0, -1.0, z - .8), (sx * .88, 1.0, z + .0), .05, .05, seg=6)
        b.limb('brace', w, (-1, -1.0 + 0, z), (1, -1.0, z), .06, .06, seg=6)
    # deck
    b.box('deck', w, (0, 0, H), (2.5, 2.5, .16), bev=.3)
    for k in range(5):
        b.box('plank', w2, (-1.0 + k * .5, 0, H + .085), (.02, 2.45, .02), bev=.2)
    # rail
    for sy, zs_ in ((-1, (H + .5,)), (1, (H + .55, H + 1.0))):
        for z in zs_:
            b.limb('rail', w2, (-.82, sy * .82, z), (.82, sy * .82, z), .045, .045, seg=6)
    for sx in (-1, 1):
        for z in (H + .55, H + 1.0):
            b.limb('rail', w2, (sx * .82, -.82, z), (sx * .82, .82, z), .045, .045, seg=6)
    # roof (pushed to the back so the camera sees the ninja)
    top = H + 2.45; ry = .95
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.limb('post3', w2, (sx * .82, sy * .82, H + 1.75), (sx * .82, sy * .82, top), pr * .7, pr * .62, seg=C(6, 10))
    cyl(b, 'beam', w2, (0, ry, top), 1.0, 1.0, .14, seg=4, rot=Rz(math.pi / 4).to_3x3())
    b._add('roof', rt, t_cone(1.9, .12, 1.0, 4), T(V((0, ry, top + .65))) @ Rz(math.pi / 4), False)
    b._add('roofrim', rd, t_cone(2.05, 1.85, .12, 4), T(V((0, ry, top + .14))) @ Rz(math.pi / 4), False)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.limb('tip', rd, (sx * 1.35, ry + sy * 1.35, top + .08), (sx * 1.6, ry + sy * 1.6, top + .4), .09, .02, seg=5)
    b.sph('fin', gold, (0, ry, top + 1.35), .13)
    b.limb('fin', gold, (0, ry, top + 1.2), (0, ry, top + 1.8), .05, .01, seg=6)
    # lantern
    for sx in (-1, 1):
        b.limb('rope', Mt('rope', '#b79a62', '#6e5a36'), (sx * .85, -.9, top - .05), (sx * .85, -.9, top - .35), .012, .012, seg=4)
        b.sph('lant', lantern_glow(), (sx * .85, -.9, top - .5), (.15, .15, .2), seg=(8, 6))
        b.box('lantcap', rd, (sx * .85, -.9, top - .3), (.16, .16, .05), bev=.3)
    # banner
    b.limb('pole', w2, (-1.0, 1.0, H), (-1.0, 1.0, top + 1.6), .045, .045, seg=6)
    b.strip('flag', Mt('flagblue', '#2fb592', '#1d7a68', rough=.8), [(-1.0, 1.0, top + 1.5), (-1.45, .9, top + 1.45), (-1.9, 1.0, top + 1.3), (-2.3, .88, top + 1.2)], .75, .5, .03, xhint=V((0, 0, 1)))
    b.sph('flagemb', Mt('G_wind', ELEM['wind'], ELEM['wind'], glow=ELEM['wind'], gstr=3.5), (-1.5, .88, top + 1.42), (.14, .02, .14), seg=(10, 6), smooth=True)
    # ladder
    for sx in (-.3, .3):
        b.limb('lad', w, (-1.2 + sx - .4, -1.45, 0), (-1.2 + sx - .4, -1.05, H), .04, .04, seg=5)
    for k in range(8):
        z = .3 + k * .3
        b.limb('lad', w, (-1.5, -1.45 + z / H * .4, z), (-.9, -1.45 + z / H * .4, z), .03, .03, seg=5)
    # sandbags -> stone planters at base
    for k, x in enumerate((-.5, .5)):
        jrock(b, 'base', stone(k % 2), (x, 1.5, .2), (.38, .3, .24))
    t0, t1 = trim(0), trim(1)
    if t0:
        for sx in (-1, 1):
            b.box('trim', t0, (sx * 1.25, 0, H + .02), (.05, 2.5, .06), bev=.2)
        b.box('trim', t0, (0, -1.25, H + .02), (2.5, .05, .06), bev=.2)
        b.box('trim', t1, (0, ry - 1.45, top + .02), (2.9, .05, .06), bev=.2)
        b.box('trim', t1, (0, ry + 1.45, top + .02), (2.9, .05, .06), bev=.2)
        for sx in (-1, 1):
            b.box('trim', t1, (sx * 1.45, ry, top + .02), (.05, 2.9, .06), bev=.2)
        for sx in (-1, 1):
            for sy in (-1, 1):
                b.box('trim', t0, (sx * .82, sy * .82, H + 1.2), (.05, .05, 1.9), bev=.2)
    b.finish(ol=0.03)
    return (T(V((pos[0], pos[1], 0))) @ Rz(face)) @ V((0, -.3, H + .1)), top + H*0

def build_barricade(pos, face=0.0, width=1.5):
    b = Builder('barricade', T(V((pos[0], pos[1], 0))) @ Rz(face), ol=0.03)
    bam = Mt('bamboo', '#c4cf6a', '#6b8236', rough=.55, rim=(.9, 1, .6), rim_amt=.3)
    bam2 = Mt('bamboo2', '#9aa84e', '#475a28', rough=.6)
    rope = Mt('rope', '#b79a62', '#6e5a36')
    for k in range(6):
        x = -width + k * (2 * width / 5)
        b.box('stone', stone(k % 2), (x, 0, .27), (.68, .62, .54), bev=.28)
    for k in range(5):
        x = -width + (k + .5) * (2 * width / 5)
        b.box('stone', stone((k + 1) % 2), (x + random.uniform(-.04, .04), -.02, .78), (.62, .55, .48), bev=.28)
    n = 9
    for k in range(n):
        x = -width * 1.05 + k * (2.1 * width / (n - 1)); lean = .55 + random.uniform(-.08, .08)
        p0 = V((x, -.05, .9)); p1 = V((x, .15 + lean * .6, 1.85)); p2 = p1 + (p1 - p0).normalized() * .45
        b.limb('stake', bam, p0, p1, .075, .07, seg=C(6, 10))
        b.limb('stake', bam, p1, p2, .07, .004, seg=C(6, 10))
        for t in (.3, .65):
            q = p0 + (p1 - p0) * t
            b.limb('node', bam2, q - V((0, .0, .03)), q + V((0, 0, .03)), .09, .09, seg=C(6, 10))
    for z, y in ((1.15, .14), (1.55, .3)):
        b.limb('lash', rope, (-width * 1.1, y, z), (width * 1.1, y, z), .04, .04, seg=6)
    b.strip('cloth', Mt('E_water', ELEM['water'], ELEM['water'], rough=.8), [(.0, .22, 1.7), (.0, .27, 1.3), (.04, .26, .95)], .5, .5, .03, xhint=V((1, 0, 0)))
    b.sph('emb', Mt('G_water', ELEM['water'], ELEM['water'], glow=ELEM['water'], gstr=3.5), (0, .3, 1.4), (.12, .02, .12), seg=(10, 6), smooth=True)
    b.finish(ol=0.028)

def build_palisade_gate(y=7.0):
    b = Builder('palisade', T(V((0, y, 0))), ol=0.035)
    w = wood(1); w2 = wood(2); rd = red(); rope = Mt('rope', '#b79a62', '#6e5a36')
    xs = []
    x = 2.7
    while x < 11: xs.append(x); xs.append(-x); x += .52
    for x in xs:
        h = 3.3 + random.uniform(-.25, .45); m = w if random.random() > .35 else w2
        b.limb('log', m, (x, 0, 0), (x, 0, h), .27, .25, seg=C(7, 11))
        b.limb('logtip', m, (x, 0, h), (x, 0, h + .55), .25, .02, seg=C(7, 11))
    for sgn in (-1, 1):
        for z in (.8, 2.0):
            b.box('rail', w2, (sgn * 6.7, -.34, z), (8.4, .16, .2), bev=.3)
        for k in range(3):
            xx = sgn * (3.6 + k * 2.3)
            b.limb('wrap', rope, (xx - .6, -.3, 1.4), (xx + .6, -.3, 1.4), .03, .03, seg=4)
    # gate pillars
    for s_ in (-1, 1):
        b.limb('pillar', w2, (s_ * 2.15, 0, 0), (s_ * 2.15, 0, 4.7), .38, .34, seg=C(8, 14))
        b.box('pbase', stone(0), (s_ * 2.15, 0, .2), (1.05, 1.05, .45), bev=.3)
        b.limb('pcap', rd, (s_ * 2.15, 0, 4.7), (s_ * 2.15, 0, 5.2), .45, .35, seg=C(8, 14))
        b.sph('pcap', Mt('gold', GOLD, GOLD, rough=.35, metal=.6), (s_ * 2.15, 0, 5.35), .22)
    b.box('lintel', w2, (0, 0, 4.45), (5.4, .55, .45), bev=.3)
    b.box('lintel2', rd, (0, -.05, 4.95), (5.9, .5, .22), bev=.3)
    for sx, ang in ((-1, .26), (1, -.26)):
        b.box('gable', tile(), (sx * 1.5, 0, 5.45), (3.6, 1.5, .16), rot=Matrix.Rotation(ang, 3, 'Y'), bev=.3)
    # lanterns
    for s_ in (-1, 1):
        b.limb('rope', rope, (s_ * 1.5, -.1, 4.2), (s_ * 1.5, -.1, 3.6), .015, .015, seg=4)
        b.sph('lant', lantern_glow(), (s_ * 1.5, -.1, 3.35), (.22, .22, .3), seg=(8, 6))
    # door leaves (open, angled inward to the +y side)
    for s_ in (-1, 1):
        piv = V((s_ * 1.95, .1, 0))
        rot = Matrix.Rotation(-s_ * 1.0, 3, 'Z')
        for k in range(5):
            off = rot @ V((-s_ * (.18 + k * .36), 0, 0))
            b.box('door', w if k % 2 else w2, piv + off + V((0, 0, 1.75)), (.34, .16, 3.5), rot=rot, bev=.25)
        b.box('doorband', Mt('iron', '#4a4558', '#1b1a26', rough=.5, metal=.5), piv + rot @ V((-s_ * .9, -.1, 2.7)), (1.9, .1, .22), rot=rot, bev=.3)
        b.box('doorband', Mt('iron', '#4a4558', '#1b1a26', rough=.5, metal=.5), piv + rot @ V((-s_ * .9, -.1, .9)), (1.9, .1, .22), rot=rot, bev=.3)
    # banners
    for s_, el in ((-1, 'earth'), (1, 'fire')):
        b.strip('ban', Mt('E_' + el, ELEM[el], ELEM[el], rough=.8), [(s_ * 2.5, -.4, 4.3), (s_ * 2.5, -.42, 3.7), (s_ * 2.52, -.4, 3.0)], .5, .45, .03, xhint=V((1, 0, 0)))
    t0, t1 = trim(0), trim(1)
    if t0:
        for sy in (-.29,):
            b.box('trim', t0, (0, sy, 4.45), (5.3, .05, .07), bev=.2)
            b.box('trim', t1, (0, -.3, 4.83), (5.8, .05, .06), bev=.2)
        for s_ in (-1, 1):
            b.box('trim', t0, (s_ * 2.15, -.4, 2.4), (.06, .05, 3.9), bev=.2)
            b.box('trim', t1, (s_ * 2.15, -.4, 4.1), (.9, .05, .06), bev=.2)
            b.box('trim', t1, (s_ * 2.15, -.4, .7), (.9, .05, .06), bev=.2)
        for sx in (-1, 1):
            b.box('trim', t0, (sx * 1.5, -.75, 5.34), (3.6, .05, .06), rot=Matrix.Rotation(.26 * sx * -1, 3, 'Y'), bev=.2)
    b.finish(ol=0.032)

def build_pine(pos, s=1.0, tint=0):
    b = Builder('pine', T(V((pos[0], pos[1], 0))) @ Rz(random.uniform(0, 6)) @ S3(s, s, s), ol=0.03)
    gc = [('#2f7a4d', '#1c3a3a'), ('#3a8a52', '#1f4540'), ('#27694a', '#17323a')][tint % 3]
    gm = Mt('pine%d' % (tint % 3), gc[0], gc[1], rough=.8, rim=(.6, 1, .9), rim_amt=.3)
    b.limb('trunk', wood(2), (0, 0, 0), (0, 0, 1.2), .2, .15, seg=C(6, 10))
    for i, (z, r, h) in enumerate(((.8, 1.35, 1.3), (1.6, 1.05, 1.2), (2.3, .78, 1.1), (2.9, .5, 1.0))):
        b._add('leaf', gm, t_cone(r, .03, h, C(7, 14)), T(V((0, 0, z + h / 2))), lib.SMOOTHM)
    b.finish(ol=0.03)

def build_bamboo(pos, n=7, s=1.0):
    b = Builder('bamboo', T(V((pos[0], pos[1], 0))), ol=0.02)
    bam = Mt('bamboo', '#c4cf6a', '#6b8236', rough=.55, rim=(.9, 1, .6), rim_amt=.3)
    bam2 = Mt('bamboo2', '#9aa84e', '#475a28', rough=.6)
    leaf = Mt('bleaf', '#78c24a', '#2f6a3a', rough=.7)
    for i in range(n):
        x = random.uniform(-.7, .7); y = random.uniform(-.7, .7); h = random.uniform(4.2, 6.0) * s
        lx = random.uniform(-.25, .25); ly = random.uniform(-.25, .25)
        seg_n = 5
        pts = [V((x + lx * t * t * 1.0, y + ly * t * t, h * t)) for t in [k / seg_n for k in range(seg_n + 1)]]
        for k in range(seg_n):
            b.limb('stalk', bam if k % 2 else bam2, pts[k], pts[k + 1], .075, .07, seg=C(6, 10))
            b.limb('node', bam2, pts[k + 1] - V((0, 0, .02)), pts[k + 1] + V((0, 0, .02)), .09, .09, seg=C(6, 10))
        for k in range(5):
            a = random.uniform(0, 6.28); z0 = h * random.uniform(.7, 1)
            base = pts[-1] if k == 0 else pts[3] + (pts[-1] - pts[3]) * random.uniform(0, 1)
            b.limb('leaf', leaf, base, base + V((math.cos(a) * .8, math.sin(a) * .8, -.15)), .09, .004, seg=4)
    b.finish(ol=0.02)

def build_rock(pos, r=(.7, .6, .5)):
    b = Builder('rock', ol=0.025)
    jrock(b, 'rock', stone(random.randint(0, 1)), (pos[0], pos[1], r[2] * .35), r)
    b.finish(ol=0.025)

def build_pad(pos):
    b = Builder('pad', T(V((pos[0], pos[1], 0))) @ Rz(-0.0), ol=0.02)
    ol = Mt('olive', '#8c9a3a', '#5d6a2a', rough=.8, rim=(1, 1, .6), rim_amt=.25)
    ol2 = Mt('olive2', '#a3b24a', '#6f7d34', rough=.8)
    cream = Mt('cream', '#f4efc0', '#d8d3a0', rough=.7)
    if NEON:
        b._add('base', Mt('padbase', '#2a3350', ''), t_cone(1.55, 1.5, .18, 6), T(V((0, 0, .09))), False)
        b._add('top', ol2, t_cone(1.38, 1.36, .06, 6), T(V((0, 0, .2))), False)
        t0 = trim(0)
        for k in range(6):
            a_ = k * math.pi / 3 + math.pi / 6; rr_ = 1.5 * math.cos(math.pi / 6)
            b.box('trim', t0, (math.cos(a_) * rr_, math.sin(a_) * rr_, .2), (1.55, .08, .07), rot=Rz(a_ + math.pi / 2).to_3x3(), bev=.2)
        for k in range(28):
            a_ = k * 2 * math.pi / 28; rr_ = 1.08
            b.box('dash', cream, (math.cos(a_) * rr_, math.sin(a_) * rr_, .24), (.17, .05, .02), rot=Rz(a_ + math.pi / 2).to_3x3(), bev=.3)
        b.finish(ol=0.02)
        return V((pos[0], pos[1], .24))
    b.box('base', ol, (0, 0, .09), (2.5, 2.5, .18), bev=.45)
    b.box('top', ol2, (0, 0, .2), (2.2, 2.2, .06), bev=.4)
    for sd in range(4):
        for k in range(7):
            u = -.88 + k * .293
            if sd == 0: c = (u, -.98, .24); d = (.18, .06, .02)
            elif sd == 1: c = (u, .98, .24); d = (.18, .06, .02)
            elif sd == 2: c = (-.98, u, .24); d = (.06, .18, .02)
            else: c = (.98, u, .24); d = (.06, .18, .02)
            b.box('dash', cream, c, d, bev=.3)
    if STYLE == 'G':
        t0 = trim(0)
        for sx in (-1, 1):
            b.box('trim', t0, (sx * 1.25, 0, .19), (.05, 2.5, .05), bev=.2)
            b.box('trim', t0, (0, sx * 1.25, .19), (2.5, .05, .05), bev=.2)
    b.finish(ol=0.02)
    return V((pos[0], pos[1], .24))

def build_puffy(pos, s=1.0, tint=0):
    b = Builder('puffy', T(V((pos[0], pos[1], 0))) @ Rz(random.uniform(0, 6)) @ S3(s, s, s), ol=0.0)
    cols = ['#3fc24a', '#35ad46', '#5bd65c'][tint % 3]
    lm = Mt('puf%d' % (tint % 3), cols, '', rough=.65)
    b.limb('trunk', wood(2), (0, 0, 0), (0, 0, 1.8), .26, .2, seg=10)
    for (x, y, z, r) in ((0, 0, 2.5, 1.25), (.85, .2, 2.0, .9), (-.8, -.1, 2.0, .95), (.1, .8, 3.0, .85), (-.2, -.7, 2.9, .8)):
        b.sph('crown', lm, (x, y, z), r, seg=(14, 10), smooth=True)
    b.finish(ol=0)

# ------------------------------------------------------------------ ground
def smoothstep(a, b_, x):
    t = max(0, min(1, (x - a) / (b_ - a))); return t * t * (3 - 2 * t)
def path_x(y): return .75 * math.sin(.28 * y + .4)
def path_w(y): return 1.65 + .25 * math.sin(y * .9 + 1)
def hmap(x, y):
    r = math.hypot(x, y - 1)
    far = smoothstep(7.5, 16, r)
    n = math.sin(x * .45 + 1.3) * math.cos(y * .38) + .6 * math.sin(x * .9 + y * .7) + .35 * math.sin(x * 1.7 - y * 1.3)
    dpath = abs(x - path_x(y)) - path_w(y)
    flat = smoothstep(.3, 3, dpath) if y < 7 else 1
    return n * .5 * far * (.4 + .6 * flat) + (smoothstep(8, 14, y) * 1.2 if y > 7 else 0) * (.6 + .4 * math.sin(x * .6))

def hexrgb(h): return lin(h)
def LC(h): return lin(desat(h, .55) if STYLE == 'D' else h)
def mixc(a, b_, t): return [a[i] + (b_[i] - a[i]) * t for i in range(3)]
def jit(c, a): return [max(0, min(1, v * (1 + random.uniform(-a, a)))) for v in c]

def build_ground():
    N = 64; ext = 34.0; cell = 2 * ext / N
    pts = {}
    for i in range(N + 1):
        for j in range(N + 1):
            x = -ext + i * cell + random.uniform(-.28, .28) * cell * (0 if i in (0, N) else 1)
            y = -ext + j * cell - 6 + random.uniform(-.28, .28) * cell * (0 if j in (0, N) else 1)
            pts[(i, j)] = (x, y, hmap(x, y))
    bm = bmesh.new(); vs = {k: bm.verts.new(p) for k, p in pts.items()}
    for i in range(N):
        for j in range(N):
            a, b_, c, d = vs[(i, j)], vs[(i + 1, j)], vs[(i + 1, j + 1)], vs[(i, j + 1)]
            if random.random() < .5: tris = [(a, b_, c), (a, c, d)]
            else: tris = [(a, b_, d), (b_, c, d)]
            for t in tris:
                f = bm.faces.new(t); f.smooth = SGROUND
    mesh = bpy.data.meshes.new('ground'); bm.to_mesh(mesh); bm.free()
    gm = mat('ground_vc', '#ffffff', rough=.95, vcol=True); mesh.materials.append(gm)
    ca = mesh.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
    if NEON: pal = ('#3aa83a', '#2c9334', '#5cc548', '#5a3fb0', '#3a2a80')
    elif STYLE == 'F': pal = ('#4f8f58', '#3b7547', '#6ea565', '#4a3a72', '#2d2450')
    else: pal = (C('#7bb844', '#3f8a62'), C('#5f9e3a', '#2f7452'), C('#9ccc55', '#52a070'), C('#4c3f70', '#4a3a78'), C('#33284f', '#2d2250'))
    g1, g2, g3, bad, bad2 = [LC(c) for c in pal]
    def paint(cx, cy, smooth):
        if smooth:
            t = .5 + .5 * math.sin(cx * .35 + 1) * math.cos(cy * .3); u = .5 + .5 * math.sin(cx * .9 + cy * .7)
            base = mixc(mixc(g1, g2, t), g3, u * .3); rb = .5 + .5 * math.sin(cx * .5 + cy)
        else:
            t = random.random(); base = mixc(g1, g2, t) if random.random() < .75 else mixc(g1, g3, random.random())
            base = jit(base, .05); rb = random.random()
        base = mixc(base, g2, smoothstep(10, 22, math.hypot(cx, cy - 1)) * .6)
        cor = smoothstep(7.2, 9.5, cy)
        base = mixc(base, mixc(bad, bad2, rb), cor)
        return [v * (1 - .55 * smoothstep(8, 16, cy)) for v in base]
    for poly in mesh.polygons:
        if SGROUND:
            for li in poly.loop_indices:
                co = mesh.vertices[mesh.loops[li].vertex_index].co
                ca.data[li].color = (*paint(co.x, co.y, True), 1)
        else:
            cx = sum(mesh.vertices[v].co.x for v in poly.vertices) / 3; cy = sum(mesh.vertices[v].co.y for v in poly.vertices) / 3
            base = paint(cx, cy, False)
            for li in poly.loop_indices: ca.data[li].color = (*base, 1)
    o = bpy.data.objects.new('ground', mesh); lib.COLL.objects.link(o)
    return o

def build_path():
    ys = [-9 + k * .55 for k in range(35)]
    for layer, (wmul, z, cols) in enumerate(((1.28, .012, ('#7d5a3a', '#5a4030')), (1.0, .03, ('#d4a56e', '#d4a56e')))):
        bm = bmesh.new(); rows = []
        for y in ys:
            xc = path_x(y); w = path_w(y) * wmul
            L = (xc - w + random.uniform(-.12, .12), y, z); R = (xc + w + random.uniform(-.12, .12), y, z)
            # mid row for facets
            Mi = (xc + random.uniform(-.1, .1), y + random.uniform(-.1, .1), z + .01)
            rows.append([bm.verts.new(L), bm.verts.new(Mi), bm.verts.new(R)])
        for k in range(len(rows) - 1):
            for s_ in (0, 1):
                a, b_, c, d = rows[k][s_], rows[k][s_ + 1], rows[k + 1][s_ + 1], rows[k + 1][s_]
                for t in ((a, b_, c), (a, c, d)):
                    f = bm.faces.new(t); f.smooth = SGROUND
        mesh = bpy.data.meshes.new('path%d' % layer); bm.to_mesh(mesh); bm.free()
        mesh.materials.append(mat('ground_vc', '#ffffff', vcol=True))
        ca = mesh.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
        c1 = LC(C(cols[0], '#6a5058' if layer == 0 else '#a07e68')); c2 = LC(C('#b98650' if layer else '#6a4b32', '#85685a' if layer else '#4a383c'))
        if NEON: c1 = lin('#838a9a' if layer else '#555c6c'); c2 = lin('#6f7788' if layer else '#454c5c')
        for poly in mesh.polygons:
            cy = sum(mesh.vertices[v].co.y for v in poly.vertices) / 3
            base = jit(mixc(c1, c2, random.random()), .06)
            base = mixc(base, LC(C('#6a4f6e', '#4a3a68')), smoothstep(7.4, 9, cy) * .7)
            for li in poly.loop_indices: ca.data[li].color = (*base, 1)
        o = bpy.data.objects.new('path%d' % layer, mesh); lib.COLL.objects.link(o)

def build_cobbles():
    b = Builder('cobbles', ol=0.0)
    gm = [Mt('cob%d' % i, c, '', rough=.9) for i, c in enumerate(('#8a91a2', '#78809a', '#9aa1b3', '#69718a'))]
    for _ in range(300):
        y = random.uniform(-9, 7.6); x = path_x(y) + random.uniform(-1, 1) * path_w(y) * .95
        d = random.uniform(.3, .46)
        b.box('c', random.choice(gm), (x, y, .055), (d, d * random.uniform(.8, 1.1), .07), rot=Rz(random.uniform(0, 3.14)).to_3x3(), bev=.55, smooth=False)
    b.finish(ol=0)

def build_ink_splash(p):
    b = Builder('inksplash', T(V((p.x, p.y, 0))), ol=0)
    ink = Mt('ink', '#0a0910', '', noline=True, rough=1.0, keep=True)
    for k in range(14):
        a = k * 6.28 / 14 + random.uniform(-.2, .2); L = random.uniform(.5, 1.5); w = random.uniform(.05, .14)
        c = (math.cos(a) * L * .55, math.sin(a) * L * .55, .07)
        b.sph('s', ink, c, (L * .5, w, .012), rot=Rz(a).to_3x3(), seg=(10, 4), smooth=False)
        b.sph('s', ink, (math.cos(a) * (L * 1.15), math.sin(a) * (L * 1.15), .07), (random.uniform(.05, .11),) * 2 + (.012,), seg=(8, 4), smooth=False)
    b.sph('s', ink, (0, 0, .07), (.55, .5, .014), seg=(14, 5), smooth=False)
    vm = Mt('E_verm', VERM, VERM, keep=True, noline=True)
    for k in range(5):
        a = random.uniform(0, 6.28); r_ = random.uniform(.7, 1.5)
        b.sph('v', vm, (math.cos(a) * r_, math.sin(a) * r_, .08), (.07, .07, .012), seg=(8, 4), smooth=False)
    b.finish(ol=0)

def build_brush_strokes():
    b = Builder('strokes', ol=0)
    ink = Mt('ink', '#0a0910', '', noline=True, rough=1.0, keep=True)
    for (x, y, a0, L) in ((-1.6, -0.3, .5, 2.2), (2.5, -2.6, -.3, 1.8), (-1.3, 4.2, .2, 2.0), (2.7, 0.9, 1.1, 1.6), (0.3, -5.3, -.1, 2.4), (-3.9, -3.4, .6, 1.8)):
        n = 14
        for k in range(n):
            t = k / n; a = a0 + .5 * math.sin(t * 3)
            px = x + math.cos(a0) * L * t + math.sin(t * 3) * .15; py = y + math.sin(a0) * L * t
            w = (.16 * math.sin(math.pi * min(1, t * 1.1) ** .7) + .02) * (1 + .3 * random.random())
            b.sph('st', ink, (px, py, hmap(px, py) + .06), (L / n * 1.4, w, .01), rot=Rz(a).to_3x3(), seg=(8, 4), smooth=False)
    b.finish(ol=0)

def build_dashed_ring(c, r, n=44, col='#ffffff'):
    old = lib.COLL; lib.COLL = FXC
    b = Builder('dring', T(V((c[0], c[1], .09))), ol=0)
    m = mat('dashw', col, glow=col, gstr=2.5)
    for k in range(n):
        a = k * 2 * math.pi / n
        b.box('d', m, (math.cos(a) * r, math.sin(a) * r, 0), (r * 2 * math.pi / n * .55, .07, .02), rot=Rz(a + math.pi / 2).to_3x3(), bev=.2)
    b.finish(ol=0)
    lib.COLL = old

def build_haze():
    b = Builder('haze', ol=0)
    m = mat('haze', '#cfe0ff', glow='#bcd4ff', gstr=1.0, alpha=.028, halo=True)
    for z in (.8, 2.0, 3.4):
        b.box('h', m, (0, 1.5, z), (16, 24, .02), bev=0)
    b.finish(ol=0)

def build_god_rays():
    b = Builder('rays', ol=0)
    m = mat('ray', '#fff2c0', glow='#ffe8a0', gstr=2, alpha=.05, halo=True)
    d = V((.55, .30, -.78)).normalized()
    for k in range(6):
        base = V((-4 + k * 1.7 + random.uniform(-.5, .5), random.uniform(-3, 7), 0))
        top = base - d * 16
        b.limb('r', m, top, base, random.uniform(.1, .25), random.uniform(.35, .7), seg=6, smooth=True)
    b.finish(ol=0)

def build_tufts(n, cut):
    b = Builder('tufts', ol=0)
    ms = [Mt('tuft%d' % i, c[0], c[1], rough=.8) for i, c in enumerate([('#8ccf4e', '#3f7a58'), ('#6fb23f', '#2f6a4c'), ('#a7dc62', '#58946a')])]
    for _ in range(n):
        x = random.uniform(-7, 7); y = random.uniform(-6, 9)
        if abs(x - path_x(y)) < path_w(y) * 1.25: continue
        if cut(x, y): continue
        z = hmap(x, y); m = random.choice(ms); s = random.uniform(.7, 1.3)
        for k in range(3):
            a = k * 2.1 + random.random()
            b.limb('t', m, (x, y, z), (x + math.cos(a) * .12 * s, y + math.sin(a) * .12 * s, z + .35 * s), .07 * s, .003, seg=3, smooth=False)
    b.finish(ol=0)
    # flowers dots
    fb = Builder('flowers', ol=0)
    fm = [Mt('fl%d' % i, c, c) for i, c in enumerate(('#ffd75a', '#ff8fb0', '#ffffff'))]
    for _ in range(40 if A else 18):
        x = random.uniform(-7, 7); y = random.uniform(-6, 7)
        if abs(x - path_x(y)) < path_w(y) * 1.3 or cut(x, y): continue
        fb.sph('f', random.choice(fm), (x, y, hmap(x, y) + .22), .05, seg=(6, 4), smooth=False)
    fb.finish(ol=0)

def build_pebbles():
    b = Builder('pebbles', ol=0.01)
    for _ in range(40):
        y = random.uniform(-5, 7); x = path_x(y) + random.uniform(-1.8, 1.8)
        jrock(b, 'p', stone(random.randint(0, 1)), (x, y, .04), (random.uniform(.07, .16), random.uniform(.07, .14), .07))
    b.finish(ol=0.01)

# ------------------------------------------------------------------ camera / FX
YAW = -18.0; PITCH_DOWN = 52.0
DIST = float(os.environ.get('DIST', 45.0)); LENS = float(os.environ.get('LENS', 85)); TARGET = V((0.2, float(os.environ.get('TY', 2.7)), 0.6))
cam_rot = Euler((math.radians(90 - PITCH_DOWN), 0, math.radians(YAW)))
CM = cam_rot.to_matrix()
cam_fwd = CM @ V((0, 0, -1)); CRIGHT = CM @ V((1, 0, 0)); CUP = CM @ V((0, 1, 0))
cam_pos = TARGET - cam_fwd * DIST
cd = bpy.data.cameras.new('cam'); cd.lens = LENS; cd.sensor_fit = 'VERTICAL'; cd.sensor_height = 36
cd.clip_start = .5; cd.clip_end = 200
cobj = bpy.data.objects.new('cam', cd); lib.COLL.objects.link(cobj)
cobj.location = cam_pos; cobj.rotation_euler = cam_rot; sc.camera = cobj

def face_to(fx, fy): return math.atan2(-fx, fy)

def build_spark(p):
    b = Builder('spark', T(V(p)), ol=0)
    wh = mat('spark_w', '#ffffff', glow='#ffffff', gstr=9)
    bl = mat('spark_b', '#7fd0ff', glow='#58b8ff', gstr=7)
    halo = mat('spark_halo', '#6fc4ff', glow='#58b8ff', gstr=3, alpha=.10, halo=True)
    b.sph('core', wh, (0, 0, 0), .12, seg=(12, 8), smooth=True)
    b.sph('halo', halo, (0, 0, 0), .4, seg=(14, 10), smooth=True)
    for k in range(12):
        a = k * math.pi / 6 + .15; L = .62 if k % 2 == 0 else .38
        d = CRIGHT * math.cos(a) + CUP * math.sin(a) + cam_fwd * -.15
        b.limb('ray', wh if k % 2 == 0 else bl, d * .12, d * L, .06 if k % 2 == 0 else .045, .004, seg=4, smooth=False)
    b.torus('ring', bl, (0, 0, 0), .42, .016, rot=frame_from(-cam_fwd).to_3x3())
    for k in range(6):
        a = random.uniform(0, 6.28); r_ = random.uniform(.7, 1.3)
        d = CRIGHT * math.cos(a) + CUP * math.sin(a)
        b.sph('dot', wh, d * r_, .035, seg=(6, 4), smooth=False)
    b.finish(ol=0)

def build_dmg(p, body, size, roll=-.14):
    rot = (Euler(cam_rot).to_matrix() @ Rz(roll).to_3x3()).to_euler()
    face = mat('dmg_face', '#ff3b2a' if NEON else '#ffffff', glow='#ff3b2a' if NEON else '#ffffff', gstr=1.4)
    edge = Mt('dmg_edge', '#1b1030', '#1b1030', rough=1.0) if A else mat('dmg_edge', '#1b1030', glow='#1b1030', gstr=1)
    if A:
        edge = mat('dmg_edge', '#1b1030', glow='#1b1030', gstr=.05)
    text3d(body, size, None, p, rot, face, edge, edge=size * .09, extrude=size * .12, zoff=size * .12)

def build_coin_fx(p, tilt, r=.22):
    b = Builder('coinfx', T(V(p)) @ tilt, ol=0.015)
    mg = Mt('gold', GOLD, GOLD, rough=.35, metal=.6)
    mgl = mat('coinglow', '#ffd25a', glow='#ffc23a', gstr=1.2)
    jade = Mt('jade', JADE, JADE)
    cyl(b, 'c', mg, (0, 0, 0), r, r, .07, seg=C(14, 28), smooth=lib.SMOOTHM)
    cyl(b, 'ci', mgl, (0, 0, .001), r * .78, r * .78, .075, seg=C(14, 28), smooth=lib.SMOOTHM)
    b.box('hole', Mt('coinhole', '#3a2a10', '#241808'), (0, 0, .0), (r * .38, r * .38, .09), bev=.2)
    halo = mat('coinhalo2', '#ffd36a', glow='#ffc94a', gstr=4, alpha=.09, halo=True)
    b.sph('h', halo, (0, 0, 0), r * 1.45, seg=(12, 8), smooth=True)
    b.finish(ol=0.015)

def build_sparkle(p, s=.3):
    b = Builder('sparkle', T(V(p)), ol=0)
    wh = mat('sparkle', '#fff3b0', glow='#ffe680', gstr=6)
    for ax in ((CRIGHT, CUP), ):
        b.limb('s', wh, -CRIGHT * s, CRIGHT * s, .02, .02, seg=4); b.limb('s', wh, -CUP * s, CUP * s, .02, .02, seg=4)
        d1 = (CRIGHT + CUP).normalized() * s * .45; d2 = (CRIGHT - CUP).normalized() * s * .45
        b.limb('s', wh, -d1, d1, .012, .012, seg=4); b.limb('s', wh, -d2, d2, .012, .012, seg=4)
    b.sph('s', wh, (0, 0, 0), s * .12, seg=(6, 4), smooth=False)
    b.finish(ol=0)

def elem_fx(elem, p, SCl=1.0):
    col = ELEM[elem]; b = Builder('fx_' + elem, T(V(p)), ol=0)
    g = mat('fxg_' + elem, col, glow=col, gstr=5); h = mat('fxh_' + elem, col, glow=col, gstr=3, alpha=.0, halo=True)
    if elem == 'fire':
        gy = mat('fxg_fy', '#ffd25a', glow='#ffd25a', gstr=7)
        for k in range(5):
            a = k * 1.3
            base = V((math.cos(a) * .12, math.sin(a) * .12, 0)); tip = base + V((math.cos(a) * .08, math.sin(a) * .08, .5 - .06 * k))
            b.limb('f', g, base, tip, .1 - .01 * k, .005, seg=6)
        b.limb('f', gy, (0, 0, -.02), (0, 0, .34), .06, .004, seg=6)
        b.sph('h', h, (0, 0, .2), .5, seg=(12, 8), smooth=True)
    elif elem == 'water':
        b.torus('w', g, (0, 0, 0), .55, .035, rot=Rx(.5).to_3x3())
        b.torus('w', g, (0, 0, 0), .38, .03, rot=Rx(-.7).to_3x3() @ Rz(.8).to_3x3())
        for k in range(4):
            a = k * 1.6; b.sph('d', g, (math.cos(a) * .6, math.sin(a) * .6, .15 * k - .2), .06, seg=(8, 6), smooth=True)
        b.sph('h', h, (0, 0, 0), .6, seg=(12, 8), smooth=True)
    elif elem == 'wind':
        for k in range(3):
            b.torus('wd', g, (0, 0, k * .22 - .2), .55 - k * .08, .022, rot=Rx(.35 * (k - 1)).to_3x3())
        b.sph('h', h, (0, 0, 0), .8, seg=(12, 8), smooth=True)
    else:
        for k in range(5):
            a = k * 1.25
            jrock(b, 'er', Mt('earthrock', '#c28a3a', '#6a4a22', rough=.8), (math.cos(a) * .5, math.sin(a) * .5, .12 * k - .1), (.11, .09, .09))
        b.sph('h', h, (0, 0, 0), .8, seg=(12, 8), smooth=True)
    b.finish(ol=0.012)

def build_kunai_flight(p, d):
    b = Builder('kflight', ol=0.012)
    steel = Mt('steel', '#d9e3ee', '#c7d6e6', rough=.3, metal=.7)
    kunai(b, V(p), d, steel, Mt('leather', '#6b4a33', '#3a2a22'), None, k=2.0 if A else 1.0)
    d = V(d).normalized()
    trail = mat('ktrail', '#ff9a5a', glow='#ff7a3a', gstr=5, alpha=.5, halo=True)
    b.limb('tr', trail, V(p) - d * 1.5, V(p) - d * .1, .004, .07, seg=6)
    b.finish(ol=0.012)

# ------------------------------------------------------------------ scene assembly
t0 = time.time()
build_ground(); build_path()
if NEON: build_cobbles()
else: build_pebbles()
if STYLE == 'D': build_brush_strokes()
build_palisade_gate(7.0)
tower_top, tower_roof = build_tower((-2.9, 0.7), face=0.15)
build_barricade((2.9, 0.9), face=-0.1, width=.85)
pad_c = build_pad((2.0, -4.7))
# pines / bamboo / rocks
for p_, s_ in (((-6.2, 4.6), 1.5), ((-6.4, -3.4), 1.2), ((6.2, -2.4), 1.2), ((5.8, 5.4), 1.6), ((-4.2, 6.6), 1.1), ((-6.6, 1.4), 1.4)):
    (build_puffy if NEON else build_pine)(p_, s_, tint=random.randint(0, 2))
build_bamboo((5.6, 2.6), 7, .85); build_bamboo((5.9, 4.0), 6, 1.0); build_bamboo((-5.4, -5.0), 5, .75)
for p_, r_ in (((-2.6, -4.3), (.75, .6, .55)), ((-1.2, 4.0), (.5, .4, .4)), ((2.6, 0.2), (.45, .38, .34)), ((-4.6, -2.0), (.9, .7, .6)), ((5.0, -0.4), (.6, .5, .45)), ((1.8, 5.8), (.55, .45, .4))):
    build_rock(p_, r_)
def cut_zone(x, y):
    return (abs(x - -2.9) < 2.0 and abs(y - .7) < 2.0) or (abs(x - 2.0) < 1.6 and abs(y + 4.7) < 1.6)
build_tufts(380 if A else 220, cut_zone)


def build_void():
    b = Builder('void', ol=0.03)
    cm = mat('crystal', '#b57aff', glow='#9b5cff', gstr=2.2)
    cm2 = Mt('crystal2', '#5a3a9a', '#2a1a55', rough=.4)
    for (x, y, h) in ((-5.5, 11, 4.2), (-3.2, 12.5, 3.0), (-6.8, 13, 5.0), (4.8, 11.5, 4.6), (6.5, 13.5, 3.6), (2.6, 14, 3.2), (0.0, 15.5, 5.0)):
        for k in range(3):
            a = random.uniform(0, 6.28); r_ = random.uniform(0, .5)
            base = V((x + math.cos(a) * r_, y + math.sin(a) * r_, hmap(x, y) - .3))
            tip = base + V((random.uniform(-.5, .5), random.uniform(-.5, .5), h * random.uniform(.5, 1.0)))
            b.limb('c', cm if k else cm2, base, tip, .42, .01, seg=5, smooth=False)
    # dead trees
    dead = Mt('deadwood', '#2a2038', '#0c0916', rough=.9)
    for (x, y) in ((-8.0, 9.8), (7.5, 9.5), (-2.0, 10.5), (3.5, 10.2)):
        z = hmap(x, y); top = V((x + random.uniform(-.4, .4), y, z + 4.5))
        b.limb('t', dead, (x, y, z - .2), top, .3, .08, seg=6)
        for k in range(3):
            q = V((x, y, z)) + (top - V((x, y, z))) * (.4 + k * .18)
            sgn = random.choice((-1, 1))
            b.limb('t', dead, q, q + V((sgn * 1.3, random.uniform(-.4, .4), .9)), .1, .02, seg=5)
    b.finish(ol=0.03)
build_void()

# characters
HS = 1.32
hero_hand = build_ninja('hero', (-0.9, -3.6), face_to(.9, -.8), 'fire', 'hero', SC=SCN * HS, hero=True)
fire_hand = build_ninja('fire', (-2.4, -1.9), face_to(1.0, -.15), 'fire', 'throw', weapon='kunai')
build_ninja('earth', (1.4, -1.5), face_to(-.9, -.35), 'earth', 'guard')
build_ninja('water', (2.9, -0.4), face_to(-.9, .2), 'water', 'crouch', weapon='kunai')
wind_hand = build_ninja('wind', (tower_top.x, tower_top.y), face_to(1.0, -.25), 'wind', 'throw', z0=tower_top.z, weapon='kunai', ring=False)

OS = {'chibi': 2.0, 'anime': 2.7, 'block': 2.2, 'tall': 2.25}[KIND]
oniA = build_oni('oniA', (-0.2, 1.7), -2.95, 'hit', '#ff7a2a', OS)
oniB = build_oni('oniB', (1.5, 3.2), -2.7, 'club_fwd', '#35d0ff', OS * .95)
boss = build_oni('boss', (0.1, 5.4), -3.05, 'club_up', '#ff3a3a', OS * 1.65, boss=True)

lib.COLL = FXC
# FX
spark_p = V((-0.75, 0.95, 1.7)); build_spark(spark_p)
build_dmg(V((-0.5, 1.3, 4.5 if A else 5.1)), '-20', 1.25)
build_kunai_flight((-1.5, 0.0, 1.9), (.6, 1, -.12))
elem_fx('fire', fire_hand + V((0, 0, .05)))
elem_fx('wind', tower_top + V((0, 0, 1.6 if A else 2.0)))
elem_fx('water', V((2.9, -0.4, 1.4)))
elem_fx('earth', V((1.5, -1.6, 1.9 if A else 2.4)))
for k, (cx, cy, cz) in enumerate(((1.0, -4.2, 3.0), (1.7, -3.5, 3.7), (2.5, -2.8, 4.0), (-.7, -4.3, 3.3), (2.6, -4.4, 2.3))):
    build_coin_fx((cx, cy, cz), Euler((random.uniform(.2, 1.3), random.uniform(-.6, .6), random.uniform(0, 3))).to_matrix().to_4x4())
    build_sparkle((cx + .3, cy + .1, cz + .3), .22)
build_sparkle((0.1, -4.4, 3.8), .28)
# floating labels
lvface = mat('lv_face', '#ffe27a', glow='#ffd24a', gstr=1.3); lvedge = mat('lv_edge', '#2a1a10', glow='#2a1a10', gstr=.05)
rot_cam = cam_rot
text3d('LV 5', .7, None, V((-2.9, 0.7, 7.3)), rot_cam, lvface, lvedge, edge=.05, extrude=.08, zoff=.08)
text3d('LV 2', .6, None, V((2.9, 0.9, 3.6)), rot_cam, lvface, lvedge, edge=.045, extrude=.07, zoff=.07)
# build pad price
cfa = mat('cost_face', '#fffbe0', glow='#fff6c0', gstr=1.2); cfe = mat('cost_edge', '#3a3a10', glow='#2d2d0a', gstr=.05)
text3d('30', 1.15, None, pad_c + V((.25, -.0, .04)), Euler((0, 0, math.radians(YAW))), cfa, cfe, edge=.05, extrude=.05, zoff=.05)
cb = Builder('padcoin', T(pad_c + V((-.62, .0, .0))) @ Rz(math.radians(YAW)), ol=0.015)
cyl(cb, 'c', Mt('gold', GOLD, GOLD, rough=.35, metal=.6), (0, 0, .06), .24, .24, .08, seg=C(14, 28), smooth=lib.SMOOTHM)
cyl(cb, 'ci', mat('coinglow', '#ffd25a', glow='#ffc23a', gstr=1.2), (0, 0, .062), .18, .18, .09, seg=C(14, 28), smooth=lib.SMOOTHM)
cb.finish(ol=0.015)
if STYLE == 'D': build_ink_splash(V((spark_p.x, spark_p.y, 0)))
if NEON:
    build_dashed_ring((tower_top.x, tower_top.y), 3.4); build_dashed_ring((2.9, -0.4), 2.3)
if STYLE == 'G':
    for el_, p_ in (('fire', (-0.9, -3.6, 1.0)), ('water', (-2.4, -1.9, 0.6)), ('wind', (1.5, -1.5, 0.8))):
        elem_fx(el_, V(p_), 1.0)
lib.COLL = MAINC
if STYLE == 'F': build_haze()
print('SCENE BUILD SEC', round(time.time() - t0, 1))

# ------------------------------------------------------------------ light + world
def sun(name, d, col, energy, angle, shadow=True):
    ld = bpy.data.lights.new(name, 'SUN'); ld.energy = energy; ld.color = col; ld.angle = math.radians(angle)
    ld.use_shadow = shadow
    o = bpy.data.objects.new(name, ld); lib.COLL.objects.link(o)
    o.rotation_euler = V(d).normalized().to_track_quat('-Z', 'Y').to_euler(); o.location = (0, 0, 20)
    return o
def point(name, p, col, energy, r=.4):
    ld = bpy.data.lights.new(name, 'POINT'); ld.energy = energy; ld.color = col; ld.shadow_soft_size = r; ld.use_shadow = False
    o = bpy.data.objects.new(name, ld); lib.COLL.objects.link(o); o.location = p; return o

world = bpy.data.worlds.new('w'); sc.world = world; world.use_nodes = True
wn = world.node_tree; bg = wn.nodes['Background']
def fxpoint(*a, **k):
    old = lib.COLL; lib.COLL = FXC; o = point(*a, **k); lib.COLL = old; return o
def sky_gradient(c0, c1, strength):
    tc = wn.nodes.new('ShaderNodeTexCoord'); sep = wn.nodes.new('ShaderNodeSeparateXYZ'); rp = wn.nodes.new('ShaderNodeValToRGB')
    wn.links.new(tc.outputs['Generated'], sep.inputs[0]); wn.links.new(sep.outputs['Z'], rp.inputs['Fac'])
    rp.color_ramp.elements[0].position = .35; rp.color_ramp.elements[0].color = (*c0, 1)
    rp.color_ramp.elements[1].position = .75; rp.color_ramp.elements[1].color = (*c1, 1)
    wn.links.new(rp.outputs['Color'], bg.inputs['Color']); bg.inputs['Strength'].default_value = strength
def world_volume(density, aniso):
    vs = wn.nodes.new('ShaderNodeVolumeScatter'); vs.inputs['Density'].default_value = density; vs.inputs['Anisotropy'].default_value = aniso
    vs.inputs['Color'].default_value = (.85, .9, 1, 1)
    wn.links.new(vs.outputs[0], wn.nodes['World Output'].inputs['Volume'])
LANT = ((-2.9, 0.7, 5.5), (-1.5, 6.6, 3.4), (1.5, 6.6, 3.4))
if STYLE == 'A':
    sun('key', (.55, .30, -.70), (1.0, .80, .58), 3.8, 7)
    sun('fill', (-.5, -.6, -.6), (.65, .78, 1.0), .9, 12, shadow=False)
    sky_gradient((.85, .72, .62), (.42, .58, .95), .62)
    point('lantL', (-2.9, 0.7, 5.5), (1.0, .65, .3), 400, .5)
    point('lantG', (-1.5, 6.6, 3.4), (1.0, .65, .3), 500, .5)
    point('lantG2', (1.5, 6.6, 3.4), (1.0, .65, .3), 500, .5)
    fxpoint('sparkL', spark_p + V((0, -.4, .3)), (.55, .8, 1.0), 260, .4)
    fxpoint('fireL', fire_hand, (1.0, .45, .2), 120, .3)
    fxpoint('coinL', (-0.7, -4.4, 3.4), (1.0, .85, .4), 140, .5)
elif STYLE == 'B':
    sun('key', (.45, .35, -.82), (1.0, .94, .88), 2.3, 4)
    sun('rimsun', (-.35, -.75, -.45), (.45, .75, 1.0), .9, 3, shadow=False)
    bg.inputs['Color'].default_value = (.22, .2, .42, 1); bg.inputs['Strength'].default_value = .6
    fxpoint('sparkL', spark_p + V((0, -.4, .3)), (.55, .8, 1.0), 120, .4)
    point('lantG', (-1.5, 6.6, 3.4), (1.0, .65, .3), 160, .5)
    point('lantG2', (1.5, 6.6, 3.4), (1.0, .65, .3), 160, .5)
elif NEON:   # C, E : Aether-like world lighting
    sun('key', (.5, .30, -.75), (1.0, .93, .82), 2.8, 5)
    sun('fill', (-.5, -.6, -.6), (.5, .7, 1.0), 1.0, 12, shadow=False)
    sky_gradient((1.0, .85, .7), (.45, .68, 1.0), .75)
    for p_ in LANT: point('lant', p_, (1.0, .7, .35), 450, .5)
    point('neonC', (0.0, 6.2, 3.2), (.2, .9, 1.0), 900, .6)
    point('neonP', (-2.9, 0.7, 3.4), (.7, .3, 1.0), 500, .6)
    point('neonP2', (2.0, -4.7, 1.4), (.2, .9, 1.0), 300, .6)
    fxpoint('sparkL', spark_p + V((0, -.4, .3)), (.55, .8, 1.0), 300, .4)
    fxpoint('coinL', (-0.7, -4.4, 3.4), (1.0, .85, .4), 160, .5)
elif STYLE == 'D':
    sun('key', (.45, .35, -.82), (.95, .92, .9), 2.3, 4)
    sun('rimsun', (-.35, -.75, -.45), (.5, .7, 1.0), .9, 3, shadow=False)
    bg.inputs['Color'].default_value = (.2, .19, .3, 1); bg.inputs['Strength'].default_value = .55
    for p_ in LANT: point('lant', p_, (1.0, .6, .25), 330, .6)
    point('lantF', (-2.9, 0.7, 3.0), (1.0, .6, .25), 220, .6)
    fxpoint('sparkL', spark_p + V((0, -.4, .3)), (.55, .8, 1.0), 120, .4)
elif STYLE == 'F':
    sun('key', (.5, .28, -.72), (1.0, .78, .55), 5.6, 6)
    sun('rimsun', (-.4, -.7, -.5), (.4, .6, 1.0), 2.0, 5)
    bg.inputs['Color'].default_value = (.22, .28, .5, 1); bg.inputs['Strength'].default_value = .5
    for p_ in LANT: point('lant', p_, (1.0, .65, .3), 380, .5)
    fxpoint('sparkL', spark_p + V((0, -.4, .3)), (.55, .8, 1.0), 220, .4)
    fxpoint('coinL', (-0.7, -4.4, 3.4), (1.0, .85, .4), 120, .5)
else:        # G
    sun('key', (.5, .30, -.70), (1.0, .9, .78), 3.4, 3)
    sun('rimsun', (-.4, -.7, -.5), (.5, .75, 1.0), 2.4, 3, shadow=False)
    bg.inputs['Color'].default_value = (.2, .2, .38, 1); bg.inputs['Strength'].default_value = .55
    for p_ in LANT: point('lant', p_, (1.0, .62, .28), 380, .5)
    fxpoint('sparkL', spark_p + V((0, -.4, .3)), (.55, .8, 1.0), 200, .4)
    fxpoint('fireL', fire_hand, (1.0, .45, .2), 100, .3)

# ------------------------------------------------------------------ render
r = sc.render
r.engine = 'BLENDER_EEVEE'
draft = os.environ.get('DRAFT') == '1'
r.resolution_x = 1080; r.resolution_y = 1920; r.resolution_percentage = 50 if draft else 100
ev = sc.eevee
GI = STYLE in 'ACEFG'
samples = 160 if STYLE in 'AB' else 128
for k, v in (('taa_render_samples', 24 if draft else samples), ('use_raytracing', True), ('use_shadows', True), ('use_fast_gi', True),
             ('fast_gi_method', 'GLOBAL_ILLUMINATION' if GI else 'AMBIENT_OCCLUSION_ONLY'), ('fast_gi_distance', 4.0 if GI else 1.5), ('gi_diffuse_bounces', 2),
             ('shadow_ray_count', 3), ('shadow_step_count', 8), ('shadow_resolution_scale', 1.0),
             ('use_volumetric_shadows', True), ('volumetric_tile_size', '4'), ('volumetric_samples', 48), ('volumetric_end', 70.0)):
    try: setattr(ev, k, v)
    except Exception as e: print('EEVEE attr fail', k, e)
VT = {'A': 'AgX', 'B': 'Standard', 'C': 'Standard', 'D': 'Standard', 'E': 'Standard', 'F': 'AgX', 'G': 'AgX'}[STYLE]
sc.view_settings.view_transform = VT
LOOK = {'A': 'AgX - Medium High Contrast', 'F': 'AgX - Punchy', 'G': 'AgX - Medium High Contrast'}.get(STYLE)
if LOOK:
    try: sc.view_settings.look = LOOK
    except Exception as e:
        try: sc.view_settings.look = LOOK.replace('AgX - ', '')
        except Exception as e2: print('look fail', e2)
sc.view_settings.exposure = float(os.environ.get('EXPO', {'C': -.55, 'E': -.55}.get(STYLE, 0.0)))
sc.view_settings.use_curve_mapping = False
BLM = {'A': (1.0, .35), 'B': (1.2, .25), 'C': (.85, .6), 'D': (1.2, .3), 'E': (.85, .6), 'F': (.9, .45), 'G': (1.0, .4)}[STYLE]
VIG = {'A': (.42, .58), 'B': (.55, .45), 'C': (.3, .7), 'D': (.62, .38), 'E': (.3, .7), 'F': (.5, .5), 'G': (.55, .45)}[STYLE]
try:
    ng = bpy.data.node_groups.new('Comp', 'CompositorNodeTree'); sc.compositing_node_group = ng
    ng.interface.new_socket('Image', in_out='OUTPUT', socket_type='NodeSocketColor')
    rl = ng.nodes.new('CompositorNodeRLayers'); gl = ng.nodes.new('CompositorNodeGlare')
    gl.inputs['Type'].default_value = 'Bloom'
    for k, v in (('Threshold', BLM[0]), ('Strength', BLM[1]), ('Size', .5), ('Quality', 'High')):
        try: gl.inputs[k].default_value = v
        except Exception as e: print('glare', k, e)
    el = ng.nodes.new('CompositorNodeEllipseMask'); el.inputs['Size'].default_value = (1.0, .8)
    try: el.inputs['Position'].default_value = (.5, .5)
    except Exception: pass
    bl = ng.nodes.new('CompositorNodeBlur'); bl.inputs['Size'].default_value = (220, 300)
    mth = ng.nodes.new('ShaderNodeMath'); mth.operation = 'MULTIPLY_ADD'; mth.inputs[1].default_value = VIG[0]; mth.inputs[2].default_value = VIG[1]
    mx = ng.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs['Factor'].default_value = 1.0
    go = ng.nodes.new('NodeGroupOutput')
    L = ng.links
    src = rl.outputs['Image']
    if NEON or STYLE == 'F':
        gb_ = ng.nodes.new('CompositorNodeGlare'); gb_.inputs['Type'].default_value = 'Sun Beams'
        for k, v in (('Threshold', 1.2), ('Strength', .26 if NEON else .25), ('Size', .55), ('Sun Position', (.12, .98)), ('Quality', 'High')):
            try: gb_.inputs[k].default_value = v
            except Exception as e: print('beam', k, e)
        L0 = ng.links; L0.new(src, gb_.inputs['Image']); src = gb_.outputs[0]
    L.new(src, gl.inputs['Image'])
    L.new(el.outputs['Mask'], bl.inputs['Image']); L.new(bl.outputs[0], mth.inputs[0])
    L.new(gl.outputs[0], mx.inputs['A']); L.new(mth.outputs[0], mx.inputs['B'])
    L.new(mx.outputs['Result'], go.inputs[0])
    print('COMP OK')
except Exception as e:
    import traceback; traceback.print_exc(); print('COMP FAIL', e); sc.compositing_node_group = None

name = {'A': 'A_chibi', 'B': 'B_anime', 'C': 'C_roblox_neon', 'D': 'D_ink_steel', 'E': 'E_chibi_neon', 'F': 'F_hidef', 'G': 'G_lacquer'}[STYLE]
suffix = os.environ.get('SUFFIX', '')
r.filepath = os.path.join(HERE, name + suffix + ('_draft' if draft else '') + '.png')
r.image_settings.file_format = 'PNG'
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, name + '.blend'))
t1 = time.time()
bpy.ops.render.render(write_still=True)
print('RENDER SEC', round(time.time() - t1, 1), r.filepath)
if os.environ.get('NOCLEAN') != '1':
    bpy.context.view_layer.layer_collection.children['FX'].exclude = True
    r.filepath = os.path.join(HERE, name + '_clean' + ('_draft' if draft else '') + '.png')
    t2 = time.time(); bpy.ops.render.render(write_still=True)
    print('CLEAN SEC', round(time.time() - t2, 1), r.filepath)
