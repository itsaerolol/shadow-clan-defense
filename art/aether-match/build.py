"""Shadow Clan Defense, Aether-look gameplay scene.
blender -b --factory-startup --python build.py
env: OUT (png path), DRAFT=1 (fast), SAVE=1 (also save scene.blend)"""
import bpy, bmesh, math, random, os, sys, json
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from scene_lib import *
import tuning
T = tuning.T

LOBBY = os.environ.get('LOBBY') == '1'
OUT = os.environ.get('OUT', os.path.join(HERE, 'render_raw.png'))
DRAFT = os.environ.get('DRAFT', '1') == '1'
rnd = random.Random(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ------------------------------------------------------------------ spline path
CP = T['path_cp']
def catmull(pts, n=24):
    out = []
    P = [pts[0]] + list(pts) + [pts[-1]]
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = [Vector(p) for p in P[i-1:i+3]]
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2*p0 - 5*p1 + 4*p2 - p3) * t*t + (-p0 + 3*p1 - 3*p2 + p3) * t**3))
    out.append(Vector(pts[-1]))
    return out
PATH = catmull(CP)
CUM = [0]
for a, b in zip(PATH, PATH[1:]): CUM.append(CUM[-1] + (b - a).length)
LEN = CUM[-1]
def at(s):
    s = max(0, min(LEN, s))
    for i in range(1, len(CUM)):
        if CUM[i] >= s:
            f = (s - CUM[i-1]) / max(CUM[i] - CUM[i-1], 1e-6)
            return PATH[i-1].lerp(PATH[i], f), (PATH[i] - PATH[i-1]).normalized()
    return PATH[-1], (PATH[-1] - PATH[-2]).normalized()
def snap(pt):
    i = min(range(len(PATH)), key=lambda k: (PATH[k].x - pt[0]) ** 2 + (PATH[k].y - pt[1]) ** 2)
    d = (PATH[min(i + 1, len(PATH) - 1)] - PATH[max(i - 1, 0)]).normalized()
    return PATH[i], d
def normal(d): return Vector((-d.y, d.x))

# ------------------------------------------------------------------ special materials
def node_mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; return m, nt, nt.nodes, nt.links

def grass_mat():
    m, nt, n, l = node_mat('grass')
    b = n['Principled BSDF']; b.inputs['Roughness'].default_value = 0.9; b.inputs['Specular IOR Level'].default_value = 0.1
    tc = n.new('ShaderNodeTexCoord')
    nz = n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 0.06; nz.inputs['Detail'].default_value = 3
    nz2 = n.new('ShaderNodeTexNoise'); nz2.inputs['Scale'].default_value = 0.35; nz2.inputs['Detail'].default_value = 2
    ramp = n.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (*lin(T['grass_a']), 1); ramp.color_ramp.elements[1].color = (*lin(T['grass_b']), 1)
    ramp.color_ramp.elements[0].position = 0.38; ramp.color_ramp.elements[1].position = 0.58
    mix = n.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'OVERLAY'; mix.inputs['Factor'].default_value = 0.35
    l.new(tc.outputs['Object'], nz.inputs['Vector']); l.new(tc.outputs['Object'], nz2.inputs['Vector'])
    l.new(nz.outputs['Fac'], ramp.inputs['Fac'])
    l.new(ramp.outputs['Color'], mix.inputs['A']); l.new(nz2.outputs['Color'], mix.inputs['B'])
    l.new(mix.outputs['Result'], b.inputs['Base Color'])
    bump = n.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.12
    l.new(nz2.outputs['Fac'], bump.inputs['Height']); l.new(bump.outputs['Normal'], b.inputs['Normal'])
    return m

def cobble_mat():
    m, nt, n, l = node_mat('cobble')
    b = n['Principled BSDF']; b.inputs['Roughness'].default_value = 0.85; b.inputs['Specular IOR Level'].default_value = 0.2
    tc = n.new('ShaderNodeTexCoord')
    vor = n.new('ShaderNodeTexVoronoi'); vor.feature = 'DISTANCE_TO_EDGE'; vor.inputs['Scale'].default_value = T['cobble_scale']
    vor2 = n.new('ShaderNodeTexVoronoi'); vor2.inputs['Scale'].default_value = T['cobble_scale']
    ramp = n.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (*lin(T['cobble_gap']), 1)
    ramp.color_ramp.elements[1].position = 0.12; ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    stone = n.new('ShaderNodeValToRGB')
    stone.color_ramp.elements[0].color = (*lin(T['cobble_a']), 1); stone.color_ramp.elements[1].color = (*lin(T['cobble_b']), 1)
    mul = n.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs['Factor'].default_value = 1
    bump = n.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.3
    l.new(tc.outputs['UV'], vor.inputs['Vector']); l.new(tc.outputs['UV'], vor2.inputs['Vector'])
    l.new(vor.outputs['Distance'], ramp.inputs['Fac'])
    l.new(vor2.outputs['Color'], stone.inputs['Fac'])
    l.new(stone.outputs['Color'], mul.inputs['A']); l.new(ramp.outputs['Color'], mul.inputs['B'])
    l.new(mul.outputs['Result'], b.inputs['Base Color'])
    l.new(ramp.outputs['Color'], bump.inputs['Height']); l.new(bump.outputs['Normal'], b.inputs['Normal'])
    return m

def rock_mat():
    m, nt, n, l = node_mat('rock')
    b = n['Principled BSDF']; b.inputs['Roughness'].default_value = 0.8; b.inputs['Specular IOR Level'].default_value = 0.15
    tc = n.new('ShaderNodeTexCoord'); nz = n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 0.2; nz.inputs['Detail'].default_value = 4
    ramp = n.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (*lin(T['rock_a']), 1); ramp.color_ramp.elements[1].color = (*lin(T['rock_b']), 1)
    l.new(tc.outputs['Object'], nz.inputs['Vector']); l.new(nz.outputs['Fac'], ramp.inputs['Fac'])
    l.new(ramp.outputs['Color'], b.inputs['Base Color'])
    return m

def leaf_mat(a, b_):
    m, nt, n, l = node_mat('leaf')
    b = n['Principled BSDF']; b.inputs['Roughness'].default_value = 0.8; b.inputs['Specular IOR Level'].default_value = 0.1
    tc = n.new('ShaderNodeTexCoord'); nz = n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1.2
    ramp = n.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (*lin(a), 1); ramp.color_ramp.elements[1].color = (*lin(b_), 1)
    l.new(tc.outputs['Object'], nz.inputs['Vector'])
    l.new(nz.outputs['Fac'], ramp.inputs['Fac'])
    l.new(ramp.outputs['Color'], b.inputs['Base Color'])
    return m

def water_mat():
    m, nt, n, l = node_mat('water')
    b = n['Principled BSDF']; b.inputs['Base Color'].default_value = (*lin('#2aa9f2'), 1)
    b.inputs['Roughness'].default_value = 0.08; b.inputs['Specular IOR Level'].default_value = 0.8
    b.inputs['Emission Color'].default_value = (*lin('#35b8ff'), 1); b.inputs['Emission Strength'].default_value = 0.35
    return m

MG, MC, MR = grass_mat(), cobble_mat(), rock_mat()
M_LEAF = [leaf_mat(T['leaf_a'], T['leaf_b']), leaf_mat(T['leaf2_a'], T['leaf2_b'])]
M_WOOD = M('#7a5232', 0.8); M_WOOD2 = M('#c78d58', 0.7); M_BARK = M('#4d3524', 0.9)
M_CYAN = M('#38e8ff', 0.3, emit=T['cyan_emit'], ecol='#38e8ff')
M_WHITE_E = M('#ffffff', 0.3, emit=3.0, ecol='#ffffff')

# ------------------------------------------------------------------ terrain
def terrain():
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=90, y_segments=90, size=170)
    for v in bm.verts:
        r = math.hypot(v.co.x, v.co.y)
        v.co.z = max(0, (r - 90)) * 0.2 * (0.5 + 0.5 * math.sin(v.co.x * 0.11) * math.cos(v.co.y * 0.09))
    return mk('terrain', bm, MG, loc=(0, 30, 0), smooth=True)
terrain()

def ribbon(pts, width, z_top, mat, name, z_bot=-0.1, w_fn=None):
    bm = bmesh.new(); uv = bm.loops.layers.uv.new('UV')
    rows = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); nrm = normal(d)
        w = width * (w_fn(i / len(pts)) if w_fn else 1) / 2
        a = p + nrm * w; b = p - nrm * w
        rows.append((bm.verts.new((a.x, a.y, z_top)), bm.verts.new((b.x, b.y, z_top)),
                     bm.verts.new((a.x, a.y, z_bot)), bm.verts.new((b.x, b.y, z_bot))))
    for i in range(len(rows) - 1):
        A, B = rows[i], rows[i + 1]
        for vs, top in (((A[0], A[1], B[1], B[0]), True), ((A[2], A[0], B[0], B[2]), False), ((A[1], A[3], B[3], B[1]), False)):
            f = bm.faces.new(vs)
            for lp in f.loops:
                v = lp.vert
                lp[uv].uv = (v.co.x * 0.5, v.co.y * 0.5) if top else (v.co.x * 0.5, v.co.z * 2)
    return mk(name, bm, mat)

ribbon(PATH, T['path_w'], 0.22, MC, 'path', w_fn=lambda t: 1 + 0.12 * math.sin(t * 17))
ribbon(catmull([(26, -6), (34, 2), (38, 14), (36, 24)], 12), 9, 0.22, MC, 'lobe')

def chevron(p, d, size=2.6):
    nrm = normal(d); bm = bmesh.new()
    def V(a, b):
        q = p + d * a + nrm * b; return bm.verts.new((q.x, q.y, 0.34))
    pts = [V(size*0.6, 0), V(-size*0.1, size), V(-size*0.55, size), V(size*0.1, 0), V(-size*0.55, -size), V(-size*0.1, -size)]
    bm.faces.new((pts[0], pts[1], pts[2], pts[3])); bm.faces.new((pts[0], pts[3], pts[4], pts[5]))
    mk('chev', bm, M_CYAN)
for s in T['chevrons']:
    p, d = at(s); chevron(p, d)

# ------------------------------------------------------------------ rocks
def rock(loc, size, seed, tall=1.0):
    r = random.Random(seed)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    for v in bm.verts:
        v.co.x *= size * r.uniform(0.75, 1.2); v.co.y *= size * r.uniform(0.75, 1.2); v.co.z *= size * tall * r.uniform(0.7, 1.25)
        if v.co.z < 0: v.co.z *= 0.35
    return mk('rock', bm, MR, loc=loc, rot=(0, 0, r.uniform(0, 6.28)))
def cliff(loc, size, seed, hs=1.0):
    r = random.Random(seed)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in bm.verts:
        k = r.uniform(0.7, 1.3)
        v.co.x *= size * 1.1 * k; v.co.y *= size * 0.9 * k; v.co.z *= size * 1.35 * hs * r.uniform(0.8, 1.2)
        if v.co.z < -size * 0.2: v.co.z = -size * 0.2
    return mk('cliff', bm, MR, loc=loc, rot=(0, 0, r.uniform(0, 6.28)))

for i in range(T['cliffs']):
    t = i / (T['cliffs'] - 1)
    cliff((-110 + 220 * t + rnd.uniform(-6, 6), 84 + rnd.uniform(-6, 8), 8), rnd.uniform(22, 32), 100 + i, T['cliff_h'][i % len(T['cliff_h'])])
for i in range(7):
    cliff((-62 - rnd.uniform(0, 12), 10 + i * 15, 6), rnd.uniform(18, 26), 300 + i)
    cliff((62 + rnd.uniform(0, 12), 10 + i * 15, 6), rnd.uniform(18, 26), 330 + i)
for loc, sz in T['rocks']:
    rock((loc[0], loc[1], 0.2), sz, int(loc[0] * 13 + loc[1]), tall=T['rock_tall'])

def island(cx, cy, r, h):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=9, radius1=r * 1.05, radius2=r * 0.92, depth=h)
    for v in bm.verts: v.co.x *= rnd.uniform(0.92, 1.08); v.co.y *= rnd.uniform(0.92, 1.08)
    mk('island_stone', bm, MR, loc=(cx, cy, h / 2))
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=9, radius1=r * 0.93, radius2=r * 0.93, depth=0.3)
    mk('island_top', bm, MG, loc=(cx, cy, h + 0.1))
island(*T['island'])

# clouds
for cx, cz, cy in T.get('clouds', [(-20, 70, 260), (60, 90, 280), (140, 60, 300)]):
    for k in range(5):
        sphere('cloud', rnd.uniform(14, 22), (cx + k * 18 + rnd.uniform(-6, 6), cy, cz + rnd.uniform(-4, 6)), M('#ffffff', 1.0, emit=1.2), sub=2, scale=(1.4, 1, 0.55), noise=0.08, seed=k)
# ------------------------------------------------------------------ trees
def tree(loc, scale, seed, leaf, lean):
    r = random.Random(seed)
    root = empty('tree', (loc[0], loc[1], loc[2]))
    trunk_h = 9 * scale
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.9 * scale, radius2=0.45 * scale, depth=trunk_h)
    mk('trunk', bm, M_BARK, root, loc=(lean * 1.5, 0, trunk_h / 2), rot=(0, lean * 0.4, 0))
    for k in range(3):
        a = r.uniform(0, math.tau); bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.35 * scale, radius2=0.15 * scale, depth=5 * scale)
        mk('br', bm, M_BARK, root, loc=(math.cos(a) * 1.6 * scale, math.sin(a) * 1.6 * scale, trunk_h * 0.8), rot=(math.sin(a) * 0.9, -math.cos(a) * 0.9, 0))
    for k in range(T['canopy_blobs']):
        a = r.uniform(0, math.tau); rr = r.uniform(0, 5.2) * scale
        z = trunk_h + r.uniform(0.5, 5.5) * scale
        sphere('leaf', r.uniform(2.6, 4.4) * scale, (math.cos(a) * rr + lean * 2, math.sin(a) * rr, z), M_LEAF[leaf], root, sub=2, scale=(1, 1, 0.82), noise=0.22, seed=seed * 50 + k)
    return root
for loc, sc, seed, lf, lean in T['trees']:
    tree(loc, sc, seed, lf, lean)

# ------------------------------------------------------------------ fences
def fence(p0, p1, h=3.2):
    p0, p1 = Vector(p0), Vector(p1); d = p1 - p0; L = d.length; d.normalize()
    root = empty('fence', (p0.x, p0.y, 0.1), rot=(0, 0, math.atan2(d.y, d.x)))
    n = int(L / 1.1)
    for i in range(n + 1):
        x = i * L / n; hh = h * (1 + 0.08 * math.sin(i * 1.7))
        box('pk', (0.42, 0.18, hh), (x, 0, hh / 2), M_WOOD2, root, bevel=0.03)
        cone('tip', 0.3, 0.0, 0.55, (x, 0, hh + 0.25), M_WOOD2, root, seg=4)
    for z in (0.9, 2.1):
        box('rail', (L + 0.3, 0.14, 0.3), (L / 2, 0.2, z), M_WOOD, root, bevel=0.03)
for a, b in T['fences']: fence(a, b)

# ------------------------------------------------------------------ grass tufts + pebbles
def tufts(n, seed=5):
    r = random.Random(seed); bm = bmesh.new()
    for k in range(n):
        cx, cy = r.uniform(-60, 60), r.uniform(-8, 80)
        pp_ = min(PATH, key=lambda q: (q.x - cx) ** 2 + (q.y - cy) ** 2)
        if math.hypot(pp_.x - cx, pp_.y - cy) < T['path_w'] * 0.7: continue
        g = r.uniform(0.7, 1.4)
        for j in range(6):
            a = r.uniform(0, math.tau); h_ = r.uniform(0.8, 1.4) * g
            c = bmesh.ops.create_cone(bm, cap_ends=False, segments=3, radius1=0.16, radius2=0.0, depth=h_)
            for v in c['verts']:
                v.co.z += h_ / 2 + 0.05
                v.co.x += math.cos(a) * v.co.z * 0.25; v.co.y += math.sin(a) * v.co.z * 0.25
                v.co.x += cx + r.uniform(-0.3, 0.3) if False else 0
            bmesh.ops.translate(bm, vec=(cx + r.uniform(-0.4, 0.4), cy + r.uniform(-0.4, 0.4), 0), verts=c['verts'])
    mk('tufts', bm, M(T['tuft'], 0.8))
tufts(T['tufts'])
def pebbles(n, seed=9):
    r = random.Random(seed); bm = bmesh.new()
    for k in range(n):
        cx, cy = r.uniform(-50, 50), r.uniform(-6, 70)
        pp_ = min(PATH, key=lambda q: (q.x - cx) ** 2 + (q.y - cy) ** 2)
        if math.hypot(pp_.x - cx, pp_.y - cy) < T['path_w'] * 0.55: continue
        c = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r.uniform(0.3, 0.7))
        for v in c['verts']: v.co.z *= 0.6
        bmesh.ops.translate(bm, vec=(cx, cy, 0.1), verts=c['verts'])
    mk('pebbles', bm, MR)
pebbles(35)

# ------------------------------------------------------------------ gate (our own clan gate)
def gate(loc, yaw):
    root = empty('gate', (loc[0], loc[1], 0.2), rot=(0, 0, yaw))
    red = M('#a3231f', 0.45); wood = M('#2a1d1a', 0.7); gold = M('#e2b94a', 0.3, metal=0.9)
    for sx in (-5.6, 5.6):
        box('base', (3.0, 3.0, 1.2), (sx, 0, 0.6), MR, root, bevel=0.2)
        cyl = bmesh.new(); bmesh.ops.create_cone(cyl, cap_ends=True, segments=12, radius1=1.05, radius2=0.95, depth=11)
        mk('pillar', cyl, red, root, loc=(sx, 0, 6.7), smooth=True)
        box('cap', (2.4, 2.4, 0.5), (sx, 0, 12.3), wood, root, bevel=0.1)
    box('nuki', (13.2, 0.9, 0.9), (0, 0, 9.2), red, root, bevel=0.1)
    box('kasagi', (16.8, 1.9, 0.9), (0, 0, 12.8), wood, root, bevel=0.12)
    for sx in (-1, 1):
        box('kasagi_tip', (2.6, 1.9, 0.9), (sx * 8.5, 0, 13.1), wood, root, rot=(0, -sx * 0.28, 0), bevel=0.12)
    box('shimaki', (15.4, 1.5, 0.7), (0, 0, 13.6), red, root, bevel=0.1)
    box('plaque', (3.0, 0.35, 3.0), (0, 0.55, 10.8), M('#14101a', 0.5), root, bevel=0.06)
    t = torus('mark', 0.9, 0.12, (0, 0.78, 10.8), gold, root, segs=24, rings=6); t.rotation_euler = (math.pi / 2, 0, 0)
    for sx in (-3.2, 3.2):
        box('banner', (1.8, 0.14, 4.2), (sx, 0.5, 6.8), M('#1b1a2c', 0.8), root, bevel=0.03)
        box('banner_stripe', (1.8, 0.16, 0.5), (sx, 0.5, 8.7), M('#c98b3a', 0.6), root, bevel=0.0)
    for sx in (-8.2, 8.2):
        box('lbase', (1.3, 1.3, 1.6), (sx, 0, 0.8), MR, root, bevel=0.1)
        box('lbox', (1.7, 1.7, 1.4), (sx, 0, 2.3), MR, root, bevel=0.1)
        box('lglow', (1.0, 1.75, 0.8), (sx, 0, 2.3), M('#ffcf7a', 0.3, emit=6, ecol='#ffb84a'), root, bevel=0.0)
        cone('lroof', 1.8, 0.2, 1.1, (sx, 0, 3.55), MR, root, seg=4, rot=(0, 0, math.pi / 4))
    return root
GP, GD = at(LEN - 0.5)
gate(GP, math.atan2(-GD.x, GD.y)).scale = (0.8, 0.8, 0.8)

# ------------------------------------------------------------------ waterfall and stream
fl = T['fall_loc']
box('fall', (7, 1.2, 28), fl, M('#d6f2ff', 0.1, emit=1.6, ecol='#9fdcff'), bevel=0.3)
for k in range(6):
    sphere('mist', 4.5 + k * 0.4, (fl[0] + rnd.uniform(-5, 5), fl[1] - 3 + rnd.uniform(-2, 2), 1.5 + k * 0.5), M('#e8f8ff', 0.5, emit=0.7, ecol='#ffffff'), sub=1, scale=(1, 1, 0.5), noise=0.1, seed=k)
pp = catmull(T['stream'], 14)
ribbon(pp, 5.5, 0.06, water_mat(), 'stream', z_bot=-0.2)
ribbon(pp, 6.8, 0.03, M('#e9f9ff', 0.6, emit=0.25), 'foam', z_bot=-0.2)

# ------------------------------------------------------------------ rings
def ring_cyan(p, r=2.1):
    torus('cring', r, 0.09, (p[0], p[1], 0.3), M_CYAN)
    bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, segments=40, radius=r * 0.96)
    mk('cdisc', bm, M('#38e8ff', 0.5, emit=0.25, alpha=0.18), loc=(p[0], p[1], 0.28))
def dashed(p, r, n=44):
    root = empty('dash', (p[0], p[1], 0.3))
    for i in range(n):
        a = i / n * math.tau
        box('d', (1.5, 0.28, 0.1), (math.cos(a) * r, math.sin(a) * r, 0), M_WHITE_E, root, rot=(0, 0, a + math.pi / 2), bevel=0.0, seg=1)

# ------------------------------------------------------------------ hero
H = (29, 29) if LOBBY else T['hero']
hero_pose = dict(armL=-0.12, armR=0.1, elbowL=-0.1, elbowR=-0.15, legL=0.06, legR=-0.06)
hero_pal = dict(cloth='#1a1f2e', cloth2='#232a3d', hood='#141826', acc=T['hero_acc'], dark='#0d0f18')
hero, hj = humanoid('hero', (H[0], H[1], 0.22), math.pi if LOBBY else 0.0, 1.0, hero_pal, hero_pose)
scarf('hero', hero, T['hero_acc'], length=2.3, flow=0.5)
katana('hero_katana', hero, (-0.8, -0.64, 2.6), (0.0, 0.75, 0.0), wrap_hex=T['hero_acc'], length=3.4, sheath=True)
box('hero_pack', (1.2, 0.55, 1.2), (-0.4, -0.78, 3.7), M('#2b2418', 0.8), hero, bevel=0.1)
t_ = torus('hero_emblem', 0.5, 0.09, (0, -0.55, 3.8), M(T['hero_acc'], 0.4, emit=0.6), hero); t_.rotation_euler = (math.pi / 2, 0, 0)
box('hero_emb2', (0.3, 0.06, 0.55), (0, -0.55, 3.8), M(T['hero_acc'], 0.4, emit=0.6), hero, bevel=0.02)
torus('hero_ring', 2.2, 0.16, (H[0], H[1], 0.3), M('#0a0b10', 0.3))
if not LOBBY: box('hero_tail', (0.5, 2.0, 0.2), (H[0], H[1] - 3.1, 0.34), M('#0a0b10', 0.3), bevel=0.1)

# ------------------------------------------------------------------ ninja units
ELEM = dict(fire='#ff8a2b', wind='#27d3c1', earth='#e8a83a', water='#3b9bff', shade='#a05bff')
labels = []
def ninja_unit(key, loc, face_to, weapon, pose):
    p = Vector(loc); d = Vector(face_to) - p; yaw = math.atan2(-d.x, d.y)
    pal = dict(cloth='#1b2030', cloth2='#252b3f', hood='#171b2b', acc=ELEM[key], dark='#0f121c')
    root, j = humanoid('u_' + key, (p.x, p.y, 0.3), yaw, 0.92, pal, pose)
    scarf('u_' + key, root, ELEM[key], length=2.1, flow=0.45)
    el = M(ELEM[key], 0.35, emit=3.5, ecol=ELEM[key])
    if weapon == 'blade':
        katana('wp', j['hand'], (0, 0.15, -1.3), (-1.4, 0, 0), wrap_hex=ELEM[key], length=3.0)
    elif weapon == 'fire':
        for side in 'LR':
            sphere('flame', 0.85, (0, 0.3, -1.9), el, j['el' + side], sub=1, scale=(0.8, 0.8, 1.3), noise=0.2, seed=3)
    elif weapon == 'staff':
        k = empty('staff', (0, 0.1, -1.2), j['hand'], (-0.5, 0, 0))
        box('shaft', (0.24, 0.24, 6.5), (0, 0, 1.6), M('#6e4a2a', 0.7), k, bevel=0.05)
        sphere('orb', 0.75, (0, 0, 5.2), el, k, sub=1)
    elif weapon == 'hammer':
        k = empty('hammer', (0, 0.1, -1.2), j['hand'], (-0.9, 0, 0))
        box('shaft', (0.3, 0.3, 4.2), (0, 0, 1.2), M('#6e4a2a', 0.7), k, bevel=0.05)
        box('head', (1.9, 1.3, 1.3), (0, 0, 3.6), M('#5a5e6e', 0.35, metal=0.6), k, bevel=0.15)
        box('band', (1.95, 1.35, 0.3), (0, 0, 3.6), M(ELEM[key], 0.4), k, bevel=0.04)
    elif weapon == 'twin':
        for side in 'LR':
            box('kunai', (0.12, 0.3, 1.8), (0, 0.45, -1.5), M('#dfe6f0', 0.12, metal=0.9), j['el' + side], rot=(-0.3, 0, 0), bevel=0.02, seg=1)
    ring_cyan(loc)
    labels.append(dict(id='u_' + key, kind='unit', key=key, pos=[p.x, p.y, 6.4 * 0.92]))
if not LOBBY:
  for key, pos, face, weapon, pose in T['units']:
    ninja_unit(key, pos, face, weapon, pose)
  dashed(T['range_unit'], T['range_r'])

# ------------------------------------------------------------------ oni
ONI = [('Oni Grunt', '#c6342a', 1.0, 10, 10), ('Oni Grunt', '#c6342a', 1.0, 10, 10), ('Blue Oni', '#3b6fd0', 1.15, 30, 30),
       ('Oni Brute', '#7c2bb4', 1.45, 70, 66), ('Oni Grunt', '#c6342a', 1.0, 10, 10), ('Blue Oni', '#3b6fd0', 1.15, 30, 24), ('Oni Grunt', '#c6342a', 1.0, 10, 10)]
for i, ((nm, col, sc, mx, hp), pt) in enumerate(zip(ONI, [] if LOBBY else T['oni_pts'])):
    p, d = snap(pt); yaw = math.atan2(-d.x, d.y)
    ph = i * 1.3
    pose = dict(legL=0.5 * math.sin(ph), legR=-0.5 * math.sin(ph), kneeL=0.4 if math.sin(ph) < 0 else 0.0, kneeR=0.4 if math.sin(ph) > 0 else 0.0,
                armL=-0.5 * math.sin(ph), armR=0.5 * math.sin(ph) - 0.2, elbowR=-0.5)
    oni(f'oni{i}', (p.x, p.y, 0.3), yaw, sc, col, pose=pose, club=True)
    labels.append(dict(id=f'oni{i}', kind='enemy', name=nm, hp=hp, max=mx, pos=[p.x, p.y, 5.9 * sc + 0.4]))

# ------------------------------------------------------------------ starburst + damage number
def starburst(loc, r=3.2, n=14):
    root = empty('burst', loc)
    em = M('#fff6b0', 0.3, emit=8, ecol='#fff2a0'); em2 = M('#ffffff', 0.3, emit=10)
    for i in range(n):
        a = i / n * math.tau; L = r * (1.4 if i % 2 else 0.85) * rnd.uniform(0.85, 1.15)
        cone('ray', 0.2, 0.0, L, (math.cos(a) * L / 2, 0, math.sin(a) * L / 2), em, root, rot=(0, math.pi / 2 - a, 0), seg=4)
    sphere('core', r * 0.28, (0, 0, 0), em2, root, sub=1)
    return root
def dmg_text(text, loc, size, fillhex='#e8171c'):
    root = empty('dmg', loc)
    try: font = bpy.data.fonts.load('C:/Windows/Fonts/impact.ttf')
    except Exception: font = None
    for layer, col in enumerate(['#ffffff', fillhex]):
        c = bpy.data.curves.new('t', 'FONT'); c.body = text; c.size = size; c.align_x = 'CENTER'
        if font: c.font = font
        c.extrude = 0.03
        if layer == 0: c.bevel_depth = size * 0.07
        o = bpy.data.objects.new('t', c); o.data.materials.append(M(col, 0.4, emit=1.0 if layer == 0 else 0.4, ecol=col))
        link(o); o.parent = root; o.location = (0, 0.45 - 0.9 * layer, 0); o.rotation_euler = (math.pi / 2, 0, 0)
    return root
bp, bd = snap(T['burst_pt'])
if not LOBBY:
  starburst((bp.x, bp.y, 4.2 * 1.15))
  dmg_text('17', (bp.x + 5.0, bp.y - 2.0, 5.6), 4.6)

# ------------------------------------------------------------------ camera
cam_d = bpy.data.cameras.new('cam'); cam = bpy.data.objects.new('cam', cam_d); link(cam)
cam_d.sensor_fit = 'VERTICAL'; cam_d.angle = math.radians(T['fov'])
cam_d.clip_start = 0.5; cam_d.clip_end = 600
pitch = math.radians(T['pitch']); yawc = math.radians(T['cam_yaw'])
tgt_p = Vector((H[0], H[1], 0)) + Vector(T['cam_target'])
dirv = Vector((math.sin(yawc) * math.cos(pitch), -math.cos(yawc) * math.cos(pitch), math.sin(pitch)))
cam.location = tgt_p + dirv * T['cam_dist']
cam.rotation_euler = (tgt_p - cam.location).to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam
bpy.context.view_layer.update()
for name in (() if LOBBY else ('burst', 'dmg')):
    ob = bpy.data.objects[name]
    ob.rotation_euler = (cam.location - ob.location).to_track_quat('-Y', 'Z').to_euler()
# keep the damage text upright-readable: faces the camera plane

render_w, render_h = 1920, 1080
scene.render.resolution_x = render_w; scene.render.resolution_y = render_h
out = {}
for lb in labels:
    co = world_to_camera_view(scene, cam, Vector(lb['pos']))
    lb['px'] = [co.x * render_w, (1 - co.y) * render_h]; lb['depth'] = co.z
out['labels'] = labels
co = world_to_camera_view(scene, cam, Vector((bp.x + 5.0, bp.y - 2.0, 5.6))); out['dmg'] = [co.x * render_w, (1 - co.y) * render_h]
co = world_to_camera_view(scene, cam, Vector((H[0], H[1], 6.8))); out['hero'] = [co.x * render_w, (1 - co.y) * render_h]
json.dump(out, open(os.path.splitext(OUT)[0] + '.json', 'w'), indent=1)

# ------------------------------------------------------------------ lights + world
sun_d = bpy.data.lights.new('sun', 'SUN'); sun_d.energy = T['sun']; sun_d.color = lin(T['sun_col'])
sun_d.angle = math.radians(T['sun_angle'])
sun = bpy.data.objects.new('sun', sun_d); link(sun)
sun.rotation_euler = (math.radians(T['sun_el']), 0, math.radians(T['sun_az']))
w = bpy.data.worlds.new('w'); scene.world = w; w.use_nodes = True
n, l = w.node_tree.nodes, w.node_tree.links
for x in list(n): n.remove(x)
tc = n.new('ShaderNodeTexCoord'); sep = n.new('ShaderNodeSeparateXYZ'); mr = n.new('ShaderNodeMapRange')
mr.inputs['From Min'].default_value = -0.05; mr.inputs['From Max'].default_value = 0.85
ramp = n.new('ShaderNodeValToRGB')
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (*lin(T['sky_hor']), 1)
ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = (*lin(T['sky_top']), 1)
bg = n.new('ShaderNodeBackground'); bg.inputs['Strength'].default_value = T['sky_str']; wo = n.new('ShaderNodeOutputWorld')
l.new(tc.outputs['Generated'], sep.inputs['Vector']); l.new(sep.outputs['Z'], mr.inputs['Value']); l.new(mr.outputs['Result'], ramp.inputs['Fac'])
l.new(ramp.outputs['Color'], bg.inputs['Color']); l.new(bg.outputs['Background'], wo.inputs['Surface'])

# ------------------------------------------------------------------ render
for eng in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
    try: scene.render.engine = eng; break
    except Exception: continue
ev = scene.eevee
def tryset(o, k, v):
    try: setattr(o, k, v)
    except Exception as e: print('skip', k, e)
tryset(ev, 'taa_render_samples', 16 if DRAFT else 96)
tryset(ev, 'use_raytracing', not DRAFT)
tryset(ev, 'use_shadows', True)
tryset(ev, 'use_fast_gi', True)
scene.view_settings.view_transform = T['view']
try: scene.view_settings.look = T['look']
except Exception: pass
scene.view_settings.exposure = T['exposure']
scene.render.resolution_percentage = 50 if DRAFT else 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print('rendered', OUT)
if os.environ.get('SAVE'): bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'scene.blend'))
