import bpy, bmesh, math, random, os
from mathutils import Vector, Matrix, Euler, Quaternion

STYLE = os.environ.get("STYLE", "A")
TOON = STYLE in 'BD'
SMOOTHM = STYLE in 'BF'
HIRES = STYLE in 'BF'
BLOCK = STYLE in 'CD'
OL_ALL = STYLE in 'BD'
OL_CHARS = STYLE == 'G'
CHARS = False
HERE = os.path.dirname(os.path.abspath(__file__))
V = Vector

def lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return [(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c]

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global COLL
    COLL = bpy.context.scene.collection

# ---------------------------------------------------------------- materials
MATS = {}
NOLINE = set()
INK = (0.015, 0.012, 0.03)

def _toon_nodes(nt, base, rim, rim_amt, ramp_stops, vcol=False):
    nodes, links = nt.nodes, nt.links
    out = nodes.new('ShaderNodeOutputMaterial')
    em = nodes.new('ShaderNodeEmission')
    df = nodes.new('ShaderNodeBsdfDiffuse'); df.inputs['Color'].default_value = (1, 1, 1, 1)
    s2 = nodes.new('ShaderNodeShaderToRGB')
    rp = nodes.new('ShaderNodeValToRGB'); rp.color_ramp.interpolation = 'CONSTANT'
    el = rp.color_ramp.elements
    while len(el) < len(ramp_stops): el.new(0.5)
    for e, (pos, col) in zip(el, ramp_stops):
        e.position = pos; e.color = (*col, 1)
    mul = nodes.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'
    mul.inputs['Factor'].default_value = 1.0
    mul.inputs['B'].default_value = (*base, 1)
    if vcol:
        vc = nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'; links.new(vc.outputs['Color'], mul.inputs['B'])
    links.new(df.outputs['BSDF'], s2.inputs['Shader'])
    links.new(s2.outputs['Color'], rp.inputs['Fac'])
    links.new(rp.outputs['Color'], mul.inputs['A'])
    last = mul.outputs['Result']
    if rim is not None:
        lw = nodes.new('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value = 0.55
        rr = nodes.new('ShaderNodeValToRGB'); rr.color_ramp.interpolation = 'CONSTANT'
        rr.color_ramp.elements[0].position = 0.0; rr.color_ramp.elements[0].color = (0, 0, 0, 1)
        rr.color_ramp.elements[1].position = 0.62; rr.color_ramp.elements[1].color = (1, 1, 1, 1)
        links.new(lw.outputs['Fresnel'], rr.inputs['Fac'])
        m2 = nodes.new('ShaderNodeMix'); m2.data_type = 'RGBA'; m2.blend_type = 'ADD'
        m2.inputs['Factor'].default_value = rim_amt
        rimc = nodes.new('ShaderNodeMix'); rimc.data_type = 'RGBA'; rimc.blend_type = 'MULTIPLY'
        rimc.inputs['Factor'].default_value = 1.0
        rimc.inputs['B'].default_value = (*rim, 1)
        links.new(rr.outputs['Color'], rimc.inputs['A'])
        links.new(last, m2.inputs['A']); links.new(rimc.outputs['Result'], m2.inputs['B'])
        last = m2.outputs['Result']
    links.new(last, em.inputs['Color'])
    links.new(em.outputs['Emission'], out.inputs['Surface'])
    return out

TOON_STOPS = [(0.0, (0.34, 0.32, 0.56)), (0.36, (0.74, 0.74, 0.93)), (0.76, (1.04, 1.0, 0.97))]

def mat(name, col, rough=0.65, metal=0.0, glow=None, gstr=0.0, alpha=1.0, noline=False,
        rim=None, rim_amt=0.0, stops=None, halo=False, vcol=False):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes): nt.nodes.remove(n)
    base = lin(col)
    glowc = lin(glow) if glow else base
    if halo or alpha < 1:
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (*glowc, 1); em.inputs['Strength'].default_value = max(gstr, 1.0)
        tr = nt.nodes.new('ShaderNodeBsdfTransparent')
        mx = nt.nodes.new('ShaderNodeMixShader'); mx.inputs['Fac'].default_value = alpha
        nt.links.new(tr.outputs[0], mx.inputs[1]); nt.links.new(em.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], out.inputs['Surface'])
        try: m.surface_render_method = 'BLENDED'
        except Exception: pass
        m.use_backface_culling = False
        m['halo'] = True
        NOLINE.add(m.name)
    elif TOON and gstr <= 0:
        _toon_nodes(nt, base, rim, rim_amt, stops or TOON_STOPS, vcol)
    else:
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        if TOON:
            em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (*glowc, 1); em.inputs['Strength'].default_value = gstr
            nt.links.new(em.outputs[0], out.inputs['Surface'])
        else:
            bs = nt.nodes.new('ShaderNodeBsdfPrincipled')
            bs.inputs['Base Color'].default_value = (*base, 1)
            bs.inputs['Roughness'].default_value = rough
            bs.inputs['Metallic'].default_value = metal
            if vcol:
                vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'; nt.links.new(vc.outputs['Color'], bs.inputs['Base Color'])
            if gstr > 0:
                bs.inputs['Emission Color'].default_value = (*glowc, 1)
                bs.inputs['Emission Strength'].default_value = gstr
            if STYLE == 'F' and not vcol and gstr <= 0:
                tc = nt.nodes.new('ShaderNodeTexCoord'); nz = nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 3.0; nz.inputs['Detail'].default_value = 4
                sp = nt.nodes.new('ShaderNodeSeparateXYZ'); m1 = nt.nodes.new('ShaderNodeMath'); m1.operation = 'MULTIPLY'; m1.inputs[1].default_value = .12
                m2 = nt.nodes.new('ShaderNodeMath'); m2.operation = 'MULTIPLY'; m2.inputs[1].default_value = .7
                m3 = nt.nodes.new('ShaderNodeMath'); m3.operation = 'ADD'
                rp = nt.nodes.new('ShaderNodeValToRGB')
                rp.color_ramp.elements[0].color = (*[min(1, c * .78) for c in base], 1); rp.color_ramp.elements[1].color = (*[min(1, c * 1.22 + .01) for c in base], 1)
                rp.color_ramp.elements[0].position = .2; rp.color_ramp.elements[1].position = .85
                nt.links.new(tc.outputs['Object'], nz.inputs['Vector']); nt.links.new(tc.outputs['Object'], sp.inputs[0])
                nt.links.new(nz.outputs['Fac'], m2.inputs[0]); nt.links.new(sp.outputs['Z'], m1.inputs[0])
                nt.links.new(m2.outputs[0], m3.inputs[0]); nt.links.new(m1.outputs[0], m3.inputs[1]); nt.links.new(m3.outputs[0], rp.inputs['Fac'])
                nt.links.new(rp.outputs['Color'], bs.inputs['Base Color'])
            if STYLE == 'G' and rim is not None and gstr <= 0:
                lw = nt.nodes.new('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value = .45
                rr = nt.nodes.new('ShaderNodeValToRGB'); rr.color_ramp.interpolation = 'CONSTANT'
                rr.color_ramp.elements[0].position = 0; rr.color_ramp.elements[0].color = (0, 0, 0, 1)
                rr.color_ramp.elements[1].position = .6; rr.color_ramp.elements[1].color = (*rim, 1)
                nt.links.new(lw.outputs['Fresnel'], rr.inputs['Fac']); nt.links.new(rr.outputs['Color'], bs.inputs['Emission Color'])
                bs.inputs['Emission Strength'].default_value = 1.2 + rim_amt * 2
            nt.links.new(bs.outputs[0], out.inputs['Surface'])
    if noline or gstr > 0: NOLINE.add(m.name)
    MATS[name] = m
    return m

def ink_mat():
    if 'INK' in MATS: return MATS['INK']
    m = bpy.data.materials.new('INK'); m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes): nt.nodes.remove(n)
    out = nt.nodes.new('ShaderNodeOutputMaterial'); em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*INK, 1)
    nt.links.new(em.outputs[0], out.inputs['Surface'])
    m.use_backface_culling = True
    MATS['INK'] = m
    return m

# ---------------------------------------------------------------- mesh builder
def _append(dst, src, M, smooth):
    vm = {}
    for v in src.verts: vm[v] = dst.verts.new(M @ v.co)
    flip = M.determinant() < 0
    for f in src.faces:
        vs = [vm[v] for v in f.verts]
        if flip: vs.reverse()
        try:
            nf = dst.faces.new(vs); nf.smooth = smooth
        except ValueError:
            pass

def t_sphere(seg):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg[0], v_segments=seg[1], radius=1.0); return bm
def t_cone(r0, r1, d, seg, cap=True):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=seg, radius1=r0, radius2=r1, depth=d); return bm
def t_box(dims, bev, segs=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((dims[0], dims[1], dims[2], 1)))
    b = min(dims) * 0.5 * bev
    if b > 1e-5:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, segments=segs, affect='EDGES', profile=0.5)
    return bm
def t_torus(R, r, n, m):
    bm = bmesh.new(); rows = []
    for i in range(n):
        a = 2 * math.pi * i / n; row = []
        for j in range(m):
            b = 2 * math.pi * j / m
            x = (R + r * math.cos(b)) * math.cos(a); y = (R + r * math.cos(b)) * math.sin(a); z = r * math.sin(b)
            row.append(bm.verts.new((x, y, z)))
        rows.append(row)
    for i in range(n):
        for j in range(m):
            bm.faces.new([rows[i][j], rows[(i + 1) % n][j], rows[(i + 1) % n][(j + 1) % m], rows[i][(j + 1) % m]])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    return bm

def T(v): return Matrix.Translation(v)
def S3(sx, sy, sz): return Matrix.Diagonal((sx, sy, sz, 1))
def Rx(a): return Matrix.Rotation(a, 4, 'X')
def Ry(a): return Matrix.Rotation(a, 4, 'Y')
def Rz(a): return Matrix.Rotation(a, 4, 'Z')
def align_z(d):
    d = V(d).normalized()
    return V((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
def frame_from(zdir, xhint=V((1, 0, 0))):
    z = V(zdir).normalized(); x = xhint - z * xhint.dot(z)
    if x.length < 1e-4: x = V((0, 1, 0)) - z * z.y
    x.normalize(); y = z.cross(x)
    m = Matrix.Identity(4)
    for i in range(3): m[i][0] = x[i]; m[i][1] = y[i]; m[i][2] = z[i]
    return m

class Builder:
    def __init__(self, name, root=None, ol=0.02, smooth=None):
        self.name = name; self.root = root or Matrix.Identity(4); self.frame = Matrix.Identity(4)
        self.parts = {}; self.ol = ol
        self.smooth = SMOOTHM if smooth is None else smooth
        self.seg = (30, 18) if STYLE == 'F' else (24, 14) if STYLE == 'B' else (8, 6) if BLOCK else (10, 7)
        self.cseg = 26 if STYLE == 'F' else 20 if STYLE == 'B' else 8
        self.chars = CHARS
    def _get(self, key, m):
        k = (key, m.name)
        if k not in self.parts: self.parts[k] = (bmesh.new(), m)
        return self.parts[k][0]
    def _add(self, key, m, tmp, M, smooth):
        _append(self._get(key, m), tmp, self.root @ self.frame @ M, smooth); tmp.free()
    def sph(self, key, m, c, r, rot=None, seg=None, smooth=None):
        if BLOCK and self.chars:
            if key in ('legs', 'sleeve', 'arm'): return
            if key in ('torso', 'waist', 'hood', 'head', 'jaw', 'pec', 'face', 'hand', 'boots', 'feet', 'pad', 'paul'):
                r3 = (r, r, r) if not isinstance(r, (tuple, list, Vector)) else r
                self.box(key, m, c, (2 * r3[0], 2 * r3[1], 2 * r3[2]), rot=rot, bev=.4 if key in ('head', 'hood') else .3); return
        r = (r, r, r) if not isinstance(r, (tuple, list, Vector)) else r
        M = T(V(c)) @ (rot.to_4x4() if rot is not None else Matrix.Identity(4)) @ S3(*r)
        self._add(key, m, t_sphere(seg or self.seg), M, self.smooth if smooth is None else smooth)
    def box(self, key, m, c, dims, rot=None, bev=0.25, smooth=False):
        M = T(V(c)) @ (rot.to_4x4() if rot is not None else Matrix.Identity(4))
        self._add(key, m, t_box(dims, bev), M, smooth)
    def limb(self, key, m, p0, p1, r0, r1, seg=None, cap=True, smooth=None):
        p0, p1 = V(p0), V(p1); d = p1 - p0
        if d.length < 1e-6: return
        if BLOCK and self.chars and key in ('legs', 'sleeve', 'arm', 'cuff', 'cuffg', 'brace', 'wraps'):
            w = 2 * max(r0, r1)
            self.box(key, m, (p0 + p1) / 2, (w, w, d.length * 1.04), rot=frame_from(d).to_3x3(), bev=.3); return
        M = T((p0 + p1) / 2) @ align_z(d)
        self._add(key, m, t_cone(r0, r1, d.length, seg or self.cseg, cap), M, self.smooth if smooth is None else smooth)
    def torus(self, key, m, c, R, r, rot=None, n=None, mm=None):
        M = T(V(c)) @ (rot.to_4x4() if rot is not None else Matrix.Identity(4))
        self._add(key, m, t_torus(R, r, n or (28 if HIRES else 12), mm or (10 if HIRES else 5)), M, self.smooth)
    def strip(self, key, m, pts, w0, w1, t, xhint=V((1, 0, 0))):
        n = len(pts) - 1
        for i in range(n):
            a, b = V(pts[i]), V(pts[i + 1]); d = b - a
            w = w0 + (w1 - w0) * (i + 0.5) / n
            fr = frame_from(d, xhint)
            M = T((a + b) / 2) @ fr
            self._add(key, m, t_box((w, t, d.length * 1.08), 0.35), M, False)
    def finish(self, ol=None):
        objs = []
        for (key, _), (bm, m) in self.parts.items():
            mesh = bpy.data.meshes.new(f"{self.name}_{key}")
            bm.to_mesh(mesh); bm.free(); mesh.update()
            o = bpy.data.objects.new(f"{self.name}_{key}", mesh)
            COLL.objects.link(o); mesh.materials.append(m)
            if m.get('halo'):
                o.visible_shadow = False
            elif (OL_ALL or (OL_CHARS and self.chars)) and m.name not in NOLINE:
                mesh.materials.append(ink_mat())
                sd = o.modifiers.new('ol', 'SOLIDIFY')
                sd.thickness = ol if ol is not None else self.ol
                sd.offset = 1.0; sd.use_flip_normals = True; sd.material_offset = 1
                sd.use_rim = False
            objs.append(o)
        return objs

# ---------------------------------------------------------------- IK
def ik2(p0, target, l1, l2, pole):
    p0, target = V(p0), V(target); d = target - p0
    dist = max(min(d.length, (l1 + l2) * 0.999), 1e-4); dr = d.normalized()
    a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(l1 * l1 - a * a, 0))
    pp = V(pole) - dr * V(pole).dot(dr)
    if pp.length < 1e-5: pp = V((1, 0, 0))
    pp.normalize()
    return p0 + dr * a + pp * h, p0 + dr * dist

# ---------------------------------------------------------------- text
def font(name):
    p = f"C:/Windows/Fonts/{name}"
    return bpy.data.fonts.load(p) if os.path.exists(p) else None

def text3d(body, size, col, loc, rot, mat_face, mat_edge, edge=0.05, extrude=0.03, fnt='impact.ttf', align='CENTER', zoff=0.04):
    out = []
    for i, (m, bev) in enumerate([(mat_edge, edge), (mat_face, 0.004)]):
        cu = bpy.data.curves.new(f"t_{body}_{i}", 'FONT'); cu.body = body; cu.size = size
        cu.align_x = align; cu.align_y = 'CENTER'
        f = font(fnt)
        if f: cu.font = f
        cu.extrude = extrude if i else extrude * 0.5; cu.bevel_depth = bev; cu.bevel_resolution = 2
        o = bpy.data.objects.new(f"t_{body}_{i}", cu); COLL.objects.link(o)
        o.data.materials.append(m)
        o.location = V(loc); o.rotation_euler = rot
        if i == 0:
            o.location = V(loc) + (Euler(rot).to_matrix() @ V((0, 0, -zoff)))
        o.visible_shadow = False
        out.append(o)
    return out
