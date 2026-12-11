"""Helpers for the Aether-look scene. 1 Blender unit = 1 Roblox stud."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler

def lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return [(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c]

MATS = {}
def M(col, rough=0.55, emit=0.0, metal=0.0, alpha=1.0, spec=0.35, ecol=None, name=None):
    key = (col, rough, emit, metal, alpha, spec, ecol)
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new(name or 'm_' + col)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(col), 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    for k in ('Specular IOR Level',):
        if k in b.inputs: b.inputs[k].default_value = spec
    if emit > 0:
        b.inputs['Emission Color'].default_value = (*lin(ecol or col), 1)
        b.inputs['Emission Strength'].default_value = emit
    if alpha < 1:
        b.inputs['Alpha'].default_value = alpha
        try: m.surface_render_method = 'BLENDED'
        except Exception: pass
    MATS[key] = m
    return m

def link(o, coll=None):
    (coll or bpy.context.scene.collection).objects.link(o)
    return o

def bevel_box(bm, sx, sy, sz, bw, seg=2):
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    if bw > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bw, min(sx, sy, sz) * 0.45), segments=seg, affect='EDGES', profile=0.6)

def mk(name, bm, mat, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), smooth=False):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    if smooth:
        for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    o.data.materials.append(mat)
    o.location = loc; o.rotation_euler = rot
    link(o)
    if parent: o.parent = parent
    return o

def box(name, size, loc, mat, parent=None, rot=(0, 0, 0), bevel=0.06, seg=2):
    bm = bmesh.new(); bevel_box(bm, *size, bevel, seg)
    return mk(name, bm, mat, parent, loc, rot)

def cone(name, r1, r2, depth, loc, mat, parent=None, rot=(0, 0, 0), seg=8):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth)
    return mk(name, bm, mat, parent, loc, rot)

def sphere(name, r, loc, mat, parent=None, sub=2, scale=(1, 1, 1), noise=0.0, seed=0, smooth=False):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    rnd = random.Random(seed)
    for v in bm.verts:
        v.co.x *= scale[0]; v.co.y *= scale[1]; v.co.z *= scale[2]
        if noise: v.co *= 1 + rnd.uniform(-noise, noise)
    return mk(name, bm, mat, parent, loc, smooth=smooth)

def empty(name, loc=(0, 0, 0), parent=None, rot=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    o.location = loc; o.rotation_euler = rot
    link(o)
    if parent: o.parent = parent
    return o

def torus(name, R, r, loc, mat, parent=None, segs=48, rings=8):
    bm = bmesh.new()
    verts = []
    for i in range(segs):
        a = i / segs * math.tau
        row = []
        for j in range(rings):
            b = j / rings * math.tau
            rr = R + r * math.cos(b)
            row.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b))))
        verts.append(row)
    for i in range(segs):
        for j in range(rings):
            bm.faces.new((verts[i][j], verts[(i + 1) % segs][j], verts[(i + 1) % segs][(j + 1) % rings], verts[i][(j + 1) % rings]))
    return mk(name, bm, mat, parent, loc, smooth=True)

# ------------------------------------------------------------------ characters
SKIN = '#e9b98f'
def humanoid(name, loc, yaw, scale, pal, pose=None, kind='ninja', coll=None):
    """R15 style blocky humanoid out of bevelled boxes. Local +Y is forward.
    pal: dict of colours. pose: dict of joint rotations (radians, x = swing)."""
    pose = pose or {}
    root = empty(name, loc, rot=(0, 0, yaw)); root.scale = (scale,) * 3
    P = lambda k, d: pal.get(k, d)
    cloth = M(P('cloth', '#1c2030'), 0.62)
    cloth2 = M(P('cloth2', '#262b3f'), 0.62)
    skin = M(P('skin', SKIN), 0.5)
    acc = M(P('acc', '#2fd0c4'), 0.45)
    dark = M(P('dark', '#101320'), 0.6)
    bev = 0.07
    # legs
    legs = {}
    for side, sx in (('L', -0.5), ('R', 0.5)):
        hip = empty(f'{name}_hip{side}', (sx, 0, 2.7), root, (pose.get('leg' + side, 0), 0, 0))
        box(f'{name}_ul{side}', (0.98, 1.0, 1.2), (0, 0, -0.6), cloth, hip, bevel=bev)
        knee = empty(f'{name}_kn{side}', (0, 0, -1.2), hip, (pose.get('knee' + side, 0), 0, 0))
        box(f'{name}_ll{side}', (0.98, 1.0, 1.2), (0, 0, -0.6), cloth2, knee, bevel=bev)
        box(f'{name}_wrap{side}', (1.02, 1.04, 0.35), (0, 0, -0.35), acc if P('leg_wrap', True) else cloth, knee, bevel=0.03)
        box(f'{name}_ft{side}', (1.0, 1.25, 0.32), (0, 0.12, -1.35), dark, knee, bevel=0.07)
    # torso
    box(f'{name}_lt', (2.0, 1.0, 0.45), (0, 0, 2.93), cloth2, root, bevel=bev)
    box(f'{name}_obi', (2.08, 1.08, 0.38), (0, 0, 3.05), acc, root, bevel=0.05)
    box(f'{name}_ut', (2.0, 1.0, 1.2), (0, 0, 3.75), cloth, root, bevel=bev)
    box(f'{name}_chest', (1.2, 0.04, 0.9), (0, 0.51, 3.85), cloth2, root, bevel=0.0)
    # arms
    for side, sx in (('L', -1.5), ('R', 1.5)):
        sh = empty(f'{name}_sh{side}', (sx, 0, 4.15), root, (pose.get('arm' + side, 0), 0, pose.get('armz' + side, 0)))
        box(f'{name}_ua{side}', (1.0, 1.0, 1.2), (0, 0, -0.55), cloth, sh, bevel=bev)
        el = empty(f'{name}_el{side}', (0, 0, -1.1), sh, (pose.get('elbow' + side, 0), 0, 0))
        box(f'{name}_la{side}', (0.98, 0.98, 1.1), (0, 0, -0.55), cloth2, el, bevel=bev)
        box(f'{name}_wr{side}', (1.02, 1.02, 0.4), (0, 0, -0.78), dark, el, bevel=0.03)
        box(f'{name}_hd{side}', (0.9, 0.9, 0.42), (0, 0, -1.25), skin if P('hands', 'skin') == 'skin' else dark, el, bevel=0.1)
        if side == P('weapon_hand', 'R'):
            legs['hand'] = el
        legs['el' + side] = el
    # neck/head
    box(f'{name}_neck', (0.9, 0.7, 0.2), (0, 0, 4.4), skin, root, bevel=0.03)
    head = empty(f'{name}_head', (0, 0, 4.4), root, (pose.get('head', 0), 0, pose.get('headz', 0)))
    legs['head'] = head
    if kind == 'ninja':
        ninja_head(name, head, pal)
    legs['root'] = root
    return root, legs

def ninja_head(name, head, pal):
    skin = M(pal.get('skin', SKIN), 0.5); hood = M(pal.get('hood', '#161a28'), 0.65)
    acc = M(pal.get('acc', '#2fd0c4'), 0.45); dark = M(pal.get('dark', '#101320'), 0.6)
    white = M('#f4f4f4', 0.4)
    box(f'{name}_skull', (1.2, 1.2, 1.2), (0, 0, 0.62), skin, head, bevel=0.22, seg=3)
    # hood shell: back + top + sides, open front window
    box(f'{name}_hoodtop', (1.42, 1.42, 0.5), (0, -0.04, 1.08), hood, head, bevel=0.16, seg=3)
    box(f'{name}_hoodback', (1.42, 0.45, 1.3), (0, -0.5, 0.62), hood, head, bevel=0.14, seg=3)
    box(f'{name}_hoodL', (0.28, 1.2, 1.18), (-0.66, 0.0, 0.62), hood, head, bevel=0.1, seg=2)
    box(f'{name}_hoodR', (0.28, 1.2, 1.18), (0.66, 0.0, 0.62), hood, head, bevel=0.1, seg=2)
    box(f'{name}_hoodpeak', (1.1, 0.34, 0.2), (0, 0.66, 1.12), hood, head, bevel=0.08)  # forehead overhang
    # mask over lower face
    box(f'{name}_mask', (1.26, 1.28, 0.5), (0, 0.0, 0.22), dark, head, bevel=0.1)
    # headband plate
    box(f'{name}_band', (1.3, 1.3, 0.2), (0, 0, 0.98), acc, head, bevel=0.04)
    box(f'{name}_plate', (0.62, 0.1, 0.2), (0, 0.67, 0.98), M('#c9ced8', 0.25, metal=0.8), head, bevel=0.03)
    # eyes
    for sx in (-0.27, 0.27):
        box(f'{name}_eye{sx}', (0.2, 0.06, 0.2), (sx, 0.62, 0.66), white, head, bevel=0.03)
        box(f'{name}_pupil{sx}', (0.1, 0.07, 0.14), (sx, 0.65, 0.66), M('#101018', 0.3), head, bevel=0.0)
    # scarf tails (we see them from behind on the hero)
    return head

def scarf(name, root, acc_hex, length=1.9, flow=0.4):
    a = M(acc_hex, 0.5)
    box(f'{name}_scarf', (1.55, 1.3, 0.38), (0, 0, 4.38), a, root, bevel=0.1)
    box(f'{name}_tail1', (0.52, 0.12, length), (-0.3, -0.72, 4.2 - length / 2 + 0.2), a, root, rot=(-flow, 0, 0.12), bevel=0.04)
    box(f'{name}_tail2', (0.52, 0.12, length * 0.78), (0.35, -0.72, 4.2 - length * 0.39 + 0.2), a, root, rot=(-flow * 1.2, 0, -0.1), bevel=0.04)

def katana(name, parent, loc, rot, blade_hex='#dfe6f0', wrap_hex='#2fd0c4', length=3.4, scale=1.0, sheath=False):
    k = empty(name, loc, parent, rot); k.scale = (scale,) * 3
    if sheath:
        box(f'{name}_sheath', (0.24, 0.3, length), (0, 0, length / 2 + 0.9), M('#1a1a22', 0.35, spec=0.6), k, bevel=0.04)
    else:
        box(f'{name}_blade', (0.08, 0.3, length), (0, 0, length / 2 + 0.9), M(blade_hex, 0.12, metal=0.9), k, bevel=0.02, seg=1)
    box(f'{name}_tsuba', (0.5, 0.5, 0.1), (0, 0, 0.9), M('#d8b252', 0.3, metal=0.9), k, bevel=0.03)
    box(f'{name}_grip', (0.22, 0.22, 0.95), (0, 0, 0.42), M(wrap_hex, 0.6), k, bevel=0.04)
    box(f'{name}_pommel', (0.28, 0.28, 0.12), (0, 0, -0.08), M('#d8b252', 0.3, metal=0.9), k, bevel=0.03)
    return k

def oni(name, loc, yaw, scale, skin_hex, stripe_hex='#f2c230', pose=None, club=True):
    pal = dict(cloth=skin_hex, cloth2=skin_hex, skin=skin_hex, acc='#f2c230', dark='#1a1010', hands='skin', leg_wrap=False)
    root, j = humanoid(name, loc, yaw, scale, pal, pose, kind='oni')
    skin = M(skin_hex, 0.5); dark = M('#1a1010', 0.5); white = M('#f4eedd', 0.35); ivory = M('#efe4c4', 0.4)
    stripe = M(stripe_hex, 0.5)
    h = j['head']
    box(f'{name}_skull', (1.35, 1.25, 1.25), (0, 0, 0.64), skin, h, bevel=0.22, seg=3)
    # mohawk of black hair
    box(f'{name}_hair', (1.4, 1.1, 0.32), (0, -0.1, 1.28), dark, h, bevel=0.1)
    box(f'{name}_hairb', (1.45, 0.4, 0.9), (0, -0.62, 0.85), dark, h, bevel=0.1)
    # horns
    for sx in (-0.38, 0.38):
        cone(f'{name}_horn{sx}', 0.2, 0.02, 0.85, (sx, 0.32, 1.55), ivory, h, rot=(-0.15, sx * 1.1, 0), seg=6)
    # brows, eyes, mouth, tusks
    for sx in (-0.3, 0.3):
        box(f'{name}_brow{sx}', (0.5, 0.12, 0.14), (sx, 0.66, 0.92), dark, h, rot=(0, 0, -sx * 0.9), bevel=0.02)
        box(f'{name}_eye{sx}', (0.26, 0.06, 0.2), (sx, 0.64, 0.74), M('#fff3a0', 0.3, emit=0.4), h, bevel=0.02)
        box(f'{name}_pup{sx}', (0.1, 0.07, 0.16), (sx, 0.67, 0.74), dark, h, bevel=0.0)
    box(f'{name}_mouth', (0.78, 0.07, 0.24), (0, 0.64, 0.3), dark, h, bevel=0.03)
    for sx in (-0.26, 0.26):
        cone(f'{name}_tusk{sx}', 0.09, 0.01, 0.34, (sx, 0.68, 0.38), white, h, rot=(0, 0, 0), seg=5)
    # tiger loincloth: yellow bands over the hips
    box(f'{name}_cloth', (2.1, 1.12, 0.75), (0, 0, 2.55), stripe, root, bevel=0.06)
    for i, x in enumerate((-0.7, -0.1, 0.5)):
        box(f'{name}_st{i}', (0.2, 1.16, 0.77), (x, 0, 2.55), dark, root, bevel=0.0)
    # fur belt + necklace of skulls
    box(f'{name}_belt', (2.12, 1.1, 0.3), (0, 0, 3.0), M('#4a2d1a', 0.8), root, bevel=0.05)
    for i in range(5):
        sphere(f'{name}_bead{i}', 0.17, (-0.7 + i * 0.35, 0.55, 4.3 - abs(i - 2) * 0.12), ivory, root, sub=1)
    # club (kanabo)
    if club and 'hand' in j:
        c = empty(f'{name}_club', (0, 0.1, -1.1), j['hand'], (-1.2, 0, 0))
        box(f'{name}_cg', (0.3, 0.3, 1.5), (0, 0, 0.3), M('#5b3a22', 0.7), c, bevel=0.06)
        cone(f'{name}_cb', 0.5, 0.32, 2.6, (0, 0, 2.2), M('#3a3640', 0.45, metal=0.5), c, seg=8)
        for i in range(8):
            a = i / 8 * math.tau; z = 1.7 + (i % 3) * 0.7
            cone(f'{name}_sp{i}', 0.12, 0.0, 0.3, (math.cos(a) * 0.44, math.sin(a) * 0.44, z), ivory, c, rot=(-math.sin(a) * 1.4, math.cos(a) * 1.4, 0), seg=4)
    return root, j
