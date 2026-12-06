"""Game currency: a gold coin with a mouse head in relief. ./blender.sh scripts/coin_icon.py
-> godot_game/textures/coin.png (256x256, transparent background)"""
import sys, os, math; sys.path.append(os.path.dirname(__file__))
import bpy
from common import ROOT, mat
from parts import cyl, ball, tube

OUT = os.path.join(ROOT, "godot_game", "textures", "coin.png")
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x = sc.render.resolution_y = 256
sc.render.film_transparent = True
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.5, 0.45, 1)   # something for the metal to reflect

gold = mat("Gold", (1.0, 0.66, 0.18), 0.28, 1.0)
field = mat("Field", (0.72, 0.42, 0.1), 0.5, 1.0)
bright = mat("Bright", (1.0, 0.82, 0.38), 0.22, 1.0)
dark = mat("Dark", (0.08, 0.05, 0.03), 0.4)
F = -0.09                                    # front face of the coin (camera looks along +Y)
R = (math.pi / 2, 0, 0)

cyl(1.0, 1.0, 0.18, (0, 0, 0), gold, verts=64, rot=R)                       # body
cyl(0.82, 0.82, 0.02, (0, F - 0.005, 0), field, verts=64, rot=R)              # sunken field
tube([(math.cos(a / 48 * math.tau) * 0.86, F - 0.012, math.sin(a / 48 * math.tau) * 0.86) for a in range(48)],
     0.035, bright, 2, closed=True)                                           # raised rim
for k in range(28):                                                           # beads on the edge
    a = k / 28 * math.tau
    ball(0.028, (math.cos(a) * 0.935, F - 0.01, math.sin(a) * 0.935), bright, seg=8, ring=6)

# mouse head in relief
ball(0.37, (0, F - 0.02, -0.06), bright, (1.0, 0.32, 0.9), seg=32, ring=16)               # head
for s in (1, -1):
    ball(0.24, (s * 0.34, F - 0.015, 0.3), bright, (1.0, 0.22, 1.0), seg=28, ring=14)     # ears
    ball(0.15, (s * 0.34, F - 0.06, 0.3), field, (1.0, 0.1, 1.0), seg=24, ring=10)        # inner ear
    ball(0.055, (s * 0.13, F - 0.135, 0.02), dark, (1, 0.6, 1.2), seg=12, ring=8)         # eyes
    for d in (0.05, -0.04):                                                               # whiskers
        tube([(s * 0.1, F - 0.17, -0.2 + d * 0.3), (s * 0.3, F - 0.14, -0.17 + d), (s * 0.5, F - 0.1, -0.15 + d * 1.6)], 0.012, dark, 1)
ball(0.17, (0, F - 0.1, -0.2), bright, (0.9, 0.65, 0.75), seg=24, ring=12)                # snout
ball(0.06, (0, F - 0.21, -0.19), dark, seg=12, ring=8)                                    # nose

for rot, e, col in (((50, 0, -40), 3.2, (1, 0.95, 0.85)), ((70, 0, 140), 1.4, (0.8, 0.85, 1.0))):
    bpy.ops.object.light_add(type="SUN", rotation=[math.radians(a) for a in rot])
    bpy.context.object.data.energy = e; bpy.context.object.data.color = col
from mathutils import Vector
bpy.ops.object.camera_add(location=(-1.4, -8, 1.2))
cam = bpy.context.object; cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.18
cam.rotation_euler = (Vector((0, 0, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
sc.camera = cam
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("COIN DONE", OUT)
