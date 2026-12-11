"""Portrait renders of our ninja units for the HUD cards. blender -b --python portrait.py
env: UNIT=fire|wind|earth|water|shade|hero  MODE=bust|full  OUT=path.png"""
import bpy, bmesh, math, os, sys
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from scene_lib import *
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
UNIT = os.environ.get('UNIT', 'fire'); MODE = os.environ.get('MODE', 'bust'); OUT = os.environ.get('OUT', os.path.join(HERE, f'portrait_{UNIT}_{MODE}.png'))
ELEM = dict(fire='#ff8a2b', wind='#27d3c1', earth='#e8a83a', water='#3b9bff', shade='#a05bff', hero='#27d3c1')
WEAP = dict(fire='fire', wind='staff', earth='hammer', water='blade', shade='twin', hero='blade')
POSE = dict(fire=dict(armL=-1.0, armR=-1.2, elbowL=-0.5, elbowR=-0.4, legL=0.15, legR=-0.1),
            wind=dict(armR=-0.7, elbowR=-0.7, legL=0.1, legR=-0.1), earth=dict(armR=-0.6, elbowR=-0.5, legL=0.05, legR=-0.05),
            water=dict(armR=-0.8, elbowR=-0.9, legL=0.1, legR=-0.1), shade=dict(armL=-0.7, armR=-0.7, elbowL=-0.9, elbowR=-0.9, legL=0.12, legR=-0.12),
            hero=dict(armR=-0.5, elbowR=-0.9, legL=0.1, legR=-0.1))[UNIT]
pal = dict(cloth='#1b2030', cloth2='#262c42', hood='#181c2c', acc=ELEM[UNIT], dark='#0f121c')
root, j = humanoid('u', (0, 0, 0), math.pi + (0.5 if MODE == 'full' else 0.25), 1.0, pal, POSE)
scarf('u', root, ELEM[UNIT], length=2.1, flow=0.45)
el = M(ELEM[UNIT], 0.35, emit=3.5, ecol=ELEM[UNIT]); w = WEAP[UNIT]
if w == 'blade': katana('wp', j['hand'], (0, 0.15, -1.3), (-1.4, 0, 0), wrap_hex=ELEM[UNIT], length=3.0)
elif w == 'fire':
    for s in 'LR': sphere('flame', 0.85, (0, 0.3, -1.9), el, j['el' + s], sub=1, scale=(0.8, 0.8, 1.3), noise=0.2, seed=3)
elif w == 'staff':
    k = empty('staff', (0, 0.1, -1.2), j['hand'], (-0.5, 0, 0)); box('shaft', (0.24, 0.24, 6.5), (0, 0, 1.6), M('#6e4a2a', 0.7), k, bevel=0.05); sphere('orb', 0.75, (0, 0, 5.2), el, k, sub=1)
elif w == 'hammer':
    k = empty('hammer', (0, 0.1, -1.2), j['hand'], (-0.9, 0, 0)); box('shaft', (0.3, 0.3, 4.2), (0, 0, 1.2), M('#6e4a2a', 0.7), k, bevel=0.05)
    box('head', (1.9, 1.3, 1.3), (0, 0, 3.6), M('#5a5e6e', 0.35, metal=0.6), k, bevel=0.15); box('band', (1.95, 1.35, 0.3), (0, 0, 3.6), M(ELEM[UNIT], 0.4), k, bevel=0.04)
elif w == 'twin':
    for s in 'LR': box('kunai', (0.12, 0.3, 1.8), (0, 0.45, -1.5), M('#dfe6f0', 0.12, metal=0.9), j['el' + s], rot=(-0.3, 0, 0), bevel=0.02, seg=1)
# camera
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); link(cam); scene.camera = cam
if MODE == 'bust':
    scene.render.resolution_x = scene.render.resolution_y = 512
    cd.angle = math.radians(19); tgt = Vector((0, 0, 4.25)); cam.location = (1.0, -12, 5.2)
else:
    scene.render.resolution_x, scene.render.resolution_y = 640, 800
    cd.sensor_fit = 'VERTICAL'; cd.angle = math.radians(24); tgt = Vector((0, 0, 3.0)); cam.location = (3.0, -15.5, 4.0)
cam.rotation_euler = (tgt - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler()
sd = bpy.data.lights.new('s', 'SUN'); sd.energy = 4.5; sd.angle = 0.2; so = bpy.data.objects.new('s', sd); link(so); so.rotation_euler = (math.radians(52), 0, math.radians(-40))
fd = bpy.data.lights.new('f', 'AREA'); fd.energy = 6000; fd.size = 14; fd.color = lin(ELEM[UNIT]); fo = bpy.data.objects.new('f', fd); link(fo); fo.location = (-8, 6, 5); fo.rotation_euler = (math.radians(75), 0, math.radians(-125))
wd = bpy.data.worlds.new('w'); scene.world = wd; wd.use_nodes = True
bgn = wd.node_tree.nodes['Background']; bgn.inputs['Color'].default_value = (0.35, 0.4, 0.55, 1); bgn.inputs['Strength'].default_value = 0.9
for eng in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
    try: scene.render.engine = eng; break
    except Exception: pass
try: scene.eevee.taa_render_samples = 32
except Exception: pass
scene.view_settings.view_transform = 'Standard'
scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'; scene.render.image_settings.color_mode = 'RGBA'
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
