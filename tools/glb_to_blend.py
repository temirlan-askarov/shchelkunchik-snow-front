"""Blender: for every <dir>/**/<name>.glb import it into an empty scene, save <name>.blend next to it
and render a check image <name>_blender.png (so the GLB contents are verified outside Godot).
usage: ./blender.sh tools/glb_to_blend.py <dir> [render]"""
import bpy, sys, os, glob, math
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[-2:]
root = argv[0]; do_render = len(argv) > 1 and argv[1] == "render"
files = sorted(glob.glob(os.path.join(root, "**", "*.glb"), recursive=True))
for f in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    base = f[:-4]
    if do_render:
        pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == "MESH" for c in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        ctr = (lo + hi) / 2; h = max(hi.z - lo.z, hi.x - lo.x)
        cam = bpy.data.objects.new("PreviewCam", bpy.data.cameras.new("PreviewCam")); sc.collection.objects.link(cam)
        cam.data.lens = 70; d = h * 3.2
        cam.location = ctr + Vector((0.45, -0.9, 0.12)).normalized() * d
        cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler(); sc.camera = cam
        sun = bpy.data.objects.new("PreviewSun", bpy.data.lights.new("PreviewSun", "SUN")); sun.data.energy = 3.5
        sun.rotation_euler = (math.radians(50), 0, math.radians(30)); sc.collection.objects.link(sun)
        w = bpy.data.worlds.new("W"); w.color = (0.35, 0.37, 0.45); sc.world = w
        sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
        sc.render.resolution_x, sc.render.resolution_y = 320, 410
        sc.render.filepath = base + "_blender.png"
        bpy.ops.render.render(write_still=True)
        for o in (cam, sun): bpy.data.objects.remove(o)
    bpy.ops.wm.save_as_mainfile(filepath=base + ".blend", compress=True)
    print("BLEND", os.path.basename(base))
