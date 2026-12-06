"""Achievement artwork, rendered from the game's own models: ./blender.sh scripts/ach_icons.py
-> godot_game/textures/ach_freeze5.png (a mouse frozen in a block of ice under five snowflakes)
-> godot_game/textures/ach_victory.png (the nutcracker cheering inside a gold laurel wreath, confetti)"""
import sys, os, math, random; sys.path.append(os.path.dirname(__file__))
import bpy
from common import ROOT, mat
from parts import cyl, ball, tube, sweep

OUT = os.path.join(ROOT, "godot_game", "textures"); os.makedirs(OUT, exist_ok=True)
MODELS = os.path.join(ROOT, "godot_game", "models")


def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"; sc.render.resolution_x = sc.render.resolution_y = 256
    sc.render.film_transparent = False
    try: sc.eevee.use_raytracing = True
    except Exception: pass
    return sc


def backdrop(c_in, c_out, y=3.0):
    """Big emissive plane behind the subject with a radial gradient."""
    bpy.ops.mesh.primitive_plane_add(size=12, location=(0, y, 1.0), rotation=(math.pi / 2, 0, 0))
    p = bpy.context.object
    m = bpy.data.materials.new("Backdrop"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    o = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); gr = nt.nodes.new("ShaderNodeTexGradient")
    gr.gradient_type = "SPHERICAL"; mp.inputs["Scale"].default_value = (1.6, 1.6, 1.6); mp.inputs["Location"].default_value = (0.0, 0.0, 0)
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*c_out, 1); ramp.color_ramp.elements[1].color = (*c_in, 1)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"]); nt.links.new(mp.outputs["Vector"], gr.inputs["Vector"])
    nt.links.new(gr.outputs["Fac"], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], o.inputs["Surface"])
    p.data.materials.append(m)


def light(rot, e, col=(1, 1, 1)):
    bpy.ops.object.light_add(type="SUN", rotation=[math.radians(a) for a in rot]); l = bpy.context.object.data
    l.energy = e; l.color = col


def camera(loc, target, ortho):
    bpy.ops.object.camera_add(location=loc)
    cam = bpy.context.object; cam.data.type = "ORTHO"; cam.data.ortho_scale = ortho
    from mathutils import Vector
    d = Vector(target) - Vector(loc); cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam


def load(glb, action=None, frac=0.5, rz=0.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, glb))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.name.startswith("Skin_"): o.hide_render = True
    arm = next((o for o in new if o.type == "ARMATURE"), None)
    root = next(o for o in new if o.parent is None)
    root.rotation_euler.z = rz
    if arm and action:
        act = next(a for a in bpy.data.actions if a.name.split("|")[-1] == action)
        arm.animation_data.action = act
        if hasattr(arm.animation_data, "action_slot") and act.slots: arm.animation_data.action_slot = act.slots[0]
        f0, f1 = act.frame_range; bpy.context.scene.frame_set(int(f0 + (f1 - f0) * frac))
    return root


def snowflake(c, r, m):
    out = []
    for k in range(3):
        a = k * math.pi / 3
        out.append(cyl(r * 0.09, r * 0.09, r * 2, c, m, verts=6, rot=(0, a + math.pi / 2, 0)))
    for k in range(6):
        a = k * math.pi / 3
        tip = (c[0] + math.cos(a) * r * 0.6, c[1], c[2] + math.sin(a) * r * 0.6)
        for s in (1, -1):
            out.append(cyl(r * 0.06, r * 0.06, r * 0.5, (tip[0] + math.cos(a + s * 0.8) * r * 0.2, c[1], tip[2] + math.sin(a + s * 0.8) * r * 0.2),
                           m, verts=6, rot=(0, -(a + s * 0.8) + math.pi / 2, 0)))
    return out


def render(name):
    bpy.context.scene.render.filepath = os.path.join(OUT, name)
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- 1: freeze five mice
sc = scene()
backdrop((0.32, 0.62, 0.95), (0.02, 0.06, 0.2))
load("mouse_private.glb", "hit", 0.4, rz=0.45)
ice = mat("Ice", (0.6, 0.85, 1.0), 0.05)
b = ice.node_tree.nodes["Principled BSDF"]
b.inputs["Alpha"].default_value = 0.38
try: ice.surface_render_method = "BLENDED"
except Exception: pass
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 1.06)); cube = bpy.context.object
cube.scale = (1.15, 0.95, 2.1); cube.rotation_euler.z = 0.45
bv = cube.modifiers.new("b", "BEVEL"); bv.width = 0.08; bv.segments = 3
cube.data.materials.append(ice)
flake = mat("Flake", (0.92, 0.97, 1.0), 0.3)
fb = flake.node_tree.nodes["Principled BSDF"]
fb.inputs["Emission Color"].default_value = (0.8, 0.92, 1.0, 1); fb.inputs["Emission Strength"].default_value = 1.5
for k in range(5):
    a = math.radians(150 - k * 30)
    snowflake((math.cos(a) * 1.3, -1.0, 1.25 + math.sin(a) * 1.3), 0.14 if k != 2 else 0.19, flake)
light((50, 0, -30), 3.5); light((60, 0, 150), 2.0, (0.6, 0.8, 1.0))
camera((0, -8, 1.3), (0, 0, 1.25), 3.3)
render("ach_freeze5.png")

# ---------------------------------------------------------------- 2: nutcracker victory
sc = scene()
backdrop((0.95, 0.55, 0.22), (0.35, 0.03, 0.06))
load("nutcracker.glb", "victory", 0.15, rz=0.25)
gold = mat("Laurel", (1.0, 0.68, 0.18), 0.25, 1.0)
for s in (1, -1):                                  # laurel wreath: two arcs of leaves
    for k in range(11):
        a = math.radians(-70 + k * 13)
        cx, cz = s * math.cos(a) * 1.0, 0.95 + math.sin(a) * 1.0
        l = ball(0.09, (0, 0, 0), gold, (0.45, 0.15, 1.0), seg=10, ring=6)
        l.rotation_euler = (0, s * (-a + math.pi / 2 - 0.6), 0); l.location = (cx, 0.5, cz)
        l2 = ball(0.08, (0, 0, 0), gold, (0.45, 0.15, 1.0), seg=10, ring=6)
        l2.rotation_euler = (0, s * (-a + math.pi / 2 + 0.6), 0); l2.location = (s * math.cos(a) * 1.13, 0.5, 0.95 + math.sin(a) * 1.13)
tube([(math.cos(math.radians(a)) * 1.06, 0.5, 0.95 + math.sin(math.radians(a)) * 1.06) for a in range(-75, 256, 15)], 0.02, gold, 1)
random.seed(3)
cols = [mat("C1", (1, 0.85, 0.3), 0.3, 1.0), mat("C2", (0.95, 0.95, 1.0), 0.4), mat("C3", (0.2, 0.7, 0.4), 0.4), mat("C4", (0.3, 0.5, 1.0), 0.4)]
for k in range(40):
    x, z = random.uniform(-1.5, 1.5), random.uniform(-0.3, 2.4)
    if abs(x) < 0.55 and 0.0 < z < 2.0: continue
    bpy.ops.mesh.primitive_plane_add(size=0.07, location=(x, -0.6, z), rotation=(random.uniform(0, 3), random.uniform(0, 3), random.uniform(0, 3)))
    bpy.context.object.data.materials.append(cols[k % 4])
light((50, 0, -30), 3.5); light((60, 0, 150), 2.0, (1.0, 0.8, 0.6))
camera((0, -8, 1.0), (0, 0, 1.0), 3.1)
render("ach_victory.png")
print("ICONS DONE")
