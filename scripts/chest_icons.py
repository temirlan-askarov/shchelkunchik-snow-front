"""Shop chest artwork: ./blender.sh scripts/chest_icons.py
-> godot_game/textures/chest_wood.png  (oak planks, iron bands and lock)
-> godot_game/textures/chest_wood_open.png, chest_royal.png, chest_royal_open.png (crimson velvet, gold, gems, glow)
256x256, transparent background, 3/4 view."""
import sys, os, math; sys.path.append(os.path.dirname(__file__))
import bpy
from common import ROOT, mat
from parts import cyl, ball, rbox

OUT = os.path.join(ROOT, "godot_game", "textures")


def emis(name, rgb, strength):
    m = mat(name, rgb, 0.3)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Emission Color"].default_value = (*rgb, 1); b.inputs["Emission Strength"].default_value = strength
    return m


def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.render.film_transparent = True
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.5, 0.48, 0.45, 1)
    return sc


def chest(royal, opened):
    sc = scene()
    body = mat("Body", (0.55, 0.04, 0.07) if royal else (0.36, 0.2, 0.09), 0.55 if royal else 0.75)
    plank = mat("Plank", (0.45, 0.03, 0.06) if royal else (0.29, 0.16, 0.07), 0.6 if royal else 0.8)
    band = mat("Band", (1.0, 0.7, 0.22) if royal else (0.32, 0.33, 0.36), 0.25 if royal else 0.4, 1.0)
    W, D, H = 1.6, 1.0, 0.85
    rbox((W, D, H), (0, 0, H / 2), body, 0.04)
    for k in range(4):                                            # plank seams on the front
        rbox((W + 0.01, 0.02, 0.025), (0, -D / 2 - 0.005, 0.18 + k * 0.2), plank, 0.0)
    for x in (-W / 2 + 0.16, W / 2 - 0.16):                       # vertical bands
        rbox((0.14, D + 0.04, H + 0.02), (x, 0, H / 2), band, 0.02)
    rbox((W + 0.04, D + 0.04, 0.1), (0, 0, 0.05), band, 0.02)     # bottom rim
    # lid: half cylinder hinged at the back top edge
    lid_parts = []
    lid = cyl(D / 2, D / 2, W, (0, 0, 0), body, verts=32, rot=(0, math.pi / 2, 0))
    lid_parts.append(lid)
    for x in (-W / 2 + 0.16, W / 2 - 0.16):
        lid_parts.append(cyl(D / 2 + 0.025, D / 2 + 0.025, 0.14, (x, 0, 0), band, verts=32, rot=(0, math.pi / 2, 0)))
    for o in lid_parts:                                           # keep only the upper half: squash the lower half flat
        o.data.transform(o.matrix_basis)                          # bake the rotation so z is world-up
        o.matrix_basis.identity()
        for v in o.data.vertices:
            if v.co.z < 0: v.co.z = 0
    piv = bpy.data.objects.new("lidpivot", None); bpy.context.collection.objects.link(piv)
    piv.location = (0, D / 2, H)
    for o in lid_parts:
        o.parent = piv; o.location = (o.location.x, -D / 2, 0)
    lock = rbox((0.24, 0.08, 0.3), (0, -D / 2 - 0.04, H - 0.05), band, 0.03)
    ball(0.045, (0, -D / 2 - 0.09, H - 0.08), mat("Keyhole", (0.03, 0.02, 0.02), 0.6), (1, 0.5, 1))
    if royal:
        for x, c in ((-0.42, (0.1, 0.35, 1.0)), (0.42, (0.1, 0.9, 0.4))):
            ball(0.07, (x, -D / 2 - 0.03, H * 0.5), emis("Gem", c, 2.0), (1, 0.6, 1))
        ball(0.09, (0, -D / 2 - 0.1, H + 0.12), emis("Ruby", (1.0, 0.1, 0.15), 2.5), (1, 0.6, 1))
    if opened:
        piv.rotation_euler.x = math.radians(-105)
        glow = emis("Glow", (1.0, 0.7, 0.25), 2.2 if royal else 1.6)
        rbox((W - 0.1, D - 0.1, 0.05), (0, 0, H - 0.02), glow, 0.0)
        for k in range(14 if royal else 8):                       # coins / sparkles on top
            a = k * 2.4
            ball(0.06, (math.cos(a) * 0.45 * (k % 3 + 1) / 3, math.sin(a) * 0.25, H + 0.03), band, (1, 1, 0.35), seg=12, ring=6)
    for rot, e, col in (((55, 0, -35), 3.5, (1, 0.95, 0.85)), ((70, 0, 150), 1.6, (0.75, 0.82, 1.0))):
        bpy.ops.object.light_add(type="SUN", rotation=[math.radians(a) for a in rot])
        bpy.context.object.data.energy = e; bpy.context.object.data.color = col
    from mathutils import Vector
    bpy.ops.object.camera_add(location=(4.6, -6.5, 4.2))
    cam = bpy.context.object; cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.55 if not opened else 2.75
    tgt = Vector((0, 0, 0.62 if not opened else 0.8))
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = os.path.join(OUT, "chest_%s%s.png" % ("royal" if royal else "wood", "_open" if opened else ""))
    bpy.ops.render.render(write_still=True)


for royal in (False, True):
    for opened in (False, True):
        chest(royal, opened)
print("CHESTS DONE")
