"""Low-poly treasure chest for games."""
import sys, os; sys.path.append(os.path.dirname(__file__))
from common import *

reset()
wood = mat("Wood", (0.42, 0.22, 0.09), 0.85)
metal = mat("Iron", (0.25, 0.25, 0.27), 0.4, 0.9)
gold = mat("Gold", (1.0, 0.72, 0.15), 0.3, 1.0)

W, D, H = 1.0, 0.65, 0.5
parts = [cube("Body", (W, D, H), (0, 0, H/2), wood, 0.02)]
def half_cyl(radius, depth, x, material):
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=radius, depth=depth, location=(x, 0, H), rotation=(0, math.radians(90), 0))
    o = bpy.context.object; o.data.materials.append(material)
    bpy.ops.object.transform_apply(location=False, rotation=True)
    bm = bmesh.new(); bm.from_mesh(o.data)
    r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(0,0,0), plane_no=(0,0,1), clear_inner=True)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(o.data); bm.free()
    return o
import bmesh
parts.append(half_cyl(D/2, W, 0, wood))
# Iron bands
for x in (-0.38, 0.38):
    parts.append(cube("Band", (0.08, D+0.03, H+0.01), (x, 0, H/2), metal))
    parts.append(half_cyl(D/2+0.015, 0.08, x, metal))
# Lock
parts.append(cube("Lock", (0.14, 0.05, 0.18), (0, -D/2-0.02, H-0.02), gold, 0.01))

obj = finalize("TreasureChest", parts)
export("treasure_chest")
render("treasure_chest", target_h=0.9)
