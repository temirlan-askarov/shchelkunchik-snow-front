"""Character sheets: each game model from 4 sides (front, 3/4, side, back) + a lineup of all characters.
Usage: ./blender.sh scripts/turnaround.py   -> renders/sheet_<name>.png, renders/characters_lineup.png"""
import sys, os, math
sys.path.append(os.path.dirname(__file__))
import bpy
from mathutils import Vector
from common import reset, ROOT

MODELS = [("nutcracker", "Щелкунчик"), ("mouse_private", "Мышь-рядовой"), ("mouse_drummer", "Мышь-барабанщик"),
          ("mouse_grenadier", "Мышь-гренадер"), ("mouse_scout", "Мышь-разведчик"), ("mouse_officer", "Мышь-офицер"),
          ("mouse_general", "Мышь-генерал (босс)")]
ONLY = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
VIEWS = [(0, "спереди"), (-45, "3/4"), (-90, "сбоку"), (180, "сзади")]


def load(name, x, rz):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "snowfight3d", "models", name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new(f"{name}_{x}", None); bpy.context.collection.objects.link(root)
    for o in new:
        if o.parent is None: o.parent = root
    root.location = (x, 0, 0); root.rotation_euler.z = math.radians(rz)
    bpy.context.view_layer.update()
    zs = [(o.matrix_world @ Vector(c)).z for o in new if o.type == "MESH" for c in o.bound_box]
    return root, max(zs)


def label(text, x, z, size):
    cu = bpy.data.curves.new("L", "FONT"); cu.body = text; cu.size = size; cu.align_x = "CENTER"
    cu.font = bpy.data.fonts.load("/System/Library/Fonts/Supplemental/Arial Bold.ttf")
    o = bpy.data.objects.new("L", cu); bpy.context.collection.objects.link(o)
    o.location = (x, 0, z); o.rotation_euler.x = math.pi / 2
    m = bpy.data.materials.new("Txt"); m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.08, 0.1, 0.16, 1); cu.materials.append(m)


def stage(width, height, out, res, cz=None):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = res
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.86, 0.9, 0.96, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
    fl = bpy.data.materials.new("Floor"); fl.use_nodes = True
    fl.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.9, 0.93, 0.98, 1); bpy.context.object.data.materials.append(fl)
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(-30))); bpy.context.object.data.energy = 3.0
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(60), 0, math.radians(150))); bpy.context.object.data.energy = 1.2
    bpy.ops.object.camera_add(location=(0, -60, height * 0.48 if cz is None else cz), rotation=(math.radians(90), 0, 0))
    cam = bpy.context.object; sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = max(width, height * res[0] / res[1]) * 1.04
    sc.render.filepath = os.path.join(ROOT, "renders", out)
    bpy.ops.render.render(write_still=True)


def lineup(models, out, gap=1.9):
    reset()
    top = 0
    for i, (name, title) in enumerate(models):
        x = (i - (len(models) - 1) / 2) * gap
        _, h = load(name, x, -25); top = max(top, h)
        label(title.replace("Мышь-", "").replace("Мышиный ", "").capitalize(), x, -0.45, 0.3)
    stage(gap * len(models), top + 1.0, out, (2400, 900), cz=(top - 0.8) / 2 + 0.05)



if __name__ == "__main__":
    # one sheet per character: 4 views side by side
    for name, title in MODELS:
        if ONLY and name not in ONLY: continue
        reset()
        gap = 2.6 if name != "mouse_king" else 3.2
        top = 0
        for i, (rz, vt) in enumerate(VIEWS):
            x = (i - 1.5) * gap
            _, h = load(name, x, rz); top = max(top, h)
            label(vt, x, -0.45, 0.28)
        label(title, 0, top + 0.35, 0.45)
        stage(gap * 4, top + 1.6, f"sheet_{name}.png", (1800, 900))



    lineup([m for m in MODELS if m[0].startswith("mouse")], "mice_lineup.png")
    lineup(MODELS, "characters_lineup.png", 1.9)
