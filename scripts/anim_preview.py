import os
"""Contact-sheet frames of every animation of a rigged GLB: ./blender.sh scripts/anim_preview.py -- <glb> <outdir> [view_deg]
Writes <outdir>/<action>_<k>.png (k = 0..3 evenly through the clip)."""
import sys, os, math
import bpy
args = [a for a in sys.argv[sys.argv.index("--") + 1:] if a != "--"]
glb, out = args[0], args[1]; view = float(args[2]) if len(args) > 2 else -60
only = args[3].split(",") if len(args) > 3 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
SKIN = os.environ.get("SKIN", "")
for o in bpy.data.objects:
    if o.name.startswith("Skin_") and o.name != "Skin_" + SKIN: o.hide_render = True
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
sc.view_settings.view_transform = "Standard"; sc.render.resolution_x, sc.render.resolution_y = 300, 380
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.82, 0.87, 0.95, 1)
bpy.ops.mesh.primitive_plane_add(size=30)
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(-30))); bpy.context.object.data.energy = 3.5
r = math.radians(view)
bpy.ops.object.camera_add(location=(math.sin(r) * 20, -math.cos(r) * 20, float(os.environ.get('CZ', 1.25))), rotation=(math.radians(90), 0, r))
cam = bpy.context.object; sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = float(os.environ.get("OS", 3.4))
os.makedirs(out, exist_ok=True)
for act in bpy.data.actions:
    nm = act.name.split("|")[-1]
    if only and nm not in only: continue
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and act.slots: arm.animation_data.action_slot = act.slots[0]
    f0, f1 = act.frame_range
    for k in range(4):
        sc.frame_set(int(f0 + (f1 - f0) * k / 4))
        sc.render.filepath = os.path.join(out, f"{nm}_{k}.png"); bpy.ops.render.render(write_still=True)
print("ACTIONS", [a.name for a in bpy.data.actions])
