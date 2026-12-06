"""Close-up renders of a model (head/torso detail check).
Usage: ./blender.sh scripts/closeup.py -- <model> [extra glb objects...]  -> renders/closeup_<model>.png
Extra args 'Acc_X' import those accessories from accessories.glb onto the model (shako hidden)."""
import sys, os, math; sys.path.append(os.path.dirname(__file__))
import bpy
from common import reset, ROOT
from turnaround import load, label, stage

args = [a for a in sys.argv[sys.argv.index("--") + 1:] if a != "--"]
name, acc = args[0], " ".join(args[1:]).split()
reset()
VIEWS = [(0, 0.0), (-40, 1.3), (-90, 2.6), (150, 3.9)]
for rz, x in VIEWS:
    root, h = load(name, x - 1.95, rz)
    if acc:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "snowfight3d", "models", "accessories.glb"))
        for o in [o for o in bpy.data.objects if o not in before]:
            if o.name.split(".")[0] not in acc: bpy.data.objects.remove(o)
            else: o.parent = root
        for c in root.children:
            if c.name.startswith("Hat"): c.hide_render = True
        root.location.x = x - 1.95; root.rotation_euler.z = math.radians(rz)
sc = bpy.context.scene
stage(5.4, 1.6, f"closeup_{name}{'_' + '_'.join(a[4:] for a in acc) if acc else ''}.png", (2000, 600), cz=float(os.environ.get("CZ", 1.72)))
