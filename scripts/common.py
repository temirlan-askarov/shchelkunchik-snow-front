"""Shared helpers for game-asset scripts."""
import bpy, os, math

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name, rgb, rough=0.7, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m

def cube(name, size, loc, material, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = (size[0]/2, size[1]/2, size[2]/2)
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(material)
    if bevel:
        mod = o.modifiers.new("Bevel", "BEVEL"); mod.width = bevel; mod.segments = 2
    return o

def finalize(name, objs):
    """Apply modifiers, join into one mesh, origin at bottom center."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.shade_flat()
    return o

def export(name):
    os.makedirs(f"{ROOT}/exports", exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f"{ROOT}/exports/{name}.glb", export_format="GLB")
    bpy.ops.export_scene.fbx(filepath=f"{ROOT}/exports/{name}.fbx", apply_scale_options="FBX_SCALE_ALL")
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print(f"EXPORTED {name}: ~{tris} triangles")

def render(name, target_h=1.0, res=768):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    bpy.ops.object.camera_add(location=(1.9*target_h, -2.1*target_h, 1.5*target_h))
    cam = bpy.context.object; sc.camera = cam
    tgt = bpy.data.objects.new("tgt", None); tgt.location = (0, 0, target_h*0.62)
    sc.collection.objects.link(tgt)
    c = cam.constraints.new("TRACK_TO"); c.target = tgt
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(30)))
    bpy.context.object.data.energy = 3
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.38, 0.45, 1)
    os.makedirs(f"{ROOT}/renders", exist_ok=True)
    sc.render.filepath = f"{ROOT}/renders/{name}.png"
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=f"{ROOT}/exports/{name}.blend")
