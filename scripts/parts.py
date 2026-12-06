"""Shared part helpers for character models."""
import bpy, math
C = bpy.context

def _fin(o, m):
    o.data.materials.append(m)
    return o

def cyl(r_bot, r_top, depth, loc, m, verts=16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r_bot, radius2=r_top, depth=depth, location=loc, rotation=rot)
    return _fin(C.object, m)

def ball(r, loc, m, scale=(1, 1, 1), seg=16, ring=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=r, location=loc)
    o = C.object; o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return _fin(o, m)

def rbox(size, loc, m, bevel=0.02, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = C.object; o.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bpy.ops.object.transform_apply(scale=True)
    if bevel:
        b = o.modifiers.new("Bevel", "BEVEL"); b.width = bevel; b.segments = 2
    return _fin(o, m)

def join(objs, name, pivot):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        C.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
        o.select_set(True)
    C.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = C.object; o.name = name; o.data.name = name
    C.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    try:
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42))
    except Exception:
        bpy.ops.object.shade_smooth()
    return o



def lathe(profile, loc, m, segs=24, sy=1.0, a0=0.0, a1=None, cap=True):
    """Revolve a (radius, z) profile around Z at loc. sy squashes depth (Y). a0..a1 limits the sweep
    (angles measured from -Y = front, so a half sweep (-pi/2, pi/2) is the front half). Returns the object."""
    import bmesh
    full = a1 is None
    if full: a1 = a0 + math.tau
    n = segs if full else segs + 1
    me = bpy.data.meshes.new("lathe"); bm = bmesh.new()
    rings = []
    for r, z in profile:
        ring = []
        for k in range(n):
            a = a0 + (a1 - a0) * k / segs
            ring.append(bm.verts.new((loc[0] + math.sin(a) * r, loc[1] - math.cos(a) * r * sy, loc[2] + z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        A, B = rings[i], rings[i + 1]
        for k in range(segs):
            k2 = (k + 1) % n
            try: bm.faces.new((A[k], A[k2], B[k2], B[k]))
            except ValueError: pass
    if cap and full:
        for ring, rev in ((rings[0], True), (rings[-1], False)):
            if profile[0 if rev else -1][0] > 1e-4:
                try: bm.faces.new(list(reversed(ring)) if rev else ring)
                except ValueError: pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("lathe", me); C.collection.objects.link(o)
    C.view_layer.objects.active = o
    return _fin(o, m)


def tube(points, r, m, res=3, closed=False, taper=None):
    """Round cord along a polyline (smoothed as a NURBS-ish bezier). Converted to a mesh."""
    cu = bpy.data.curves.new("tube", "CURVE"); cu.dimensions = "3D"
    cu.bevel_depth = r; cu.bevel_resolution = res; cu.use_fill_caps = True; cu.resolution_u = 4
    sp = cu.splines.new("BEZIER"); sp.bezier_points.add(len(points) - 1)
    for bp, p in zip(sp.bezier_points, points):
        bp.co = p; bp.handle_left_type = bp.handle_right_type = "AUTO"
    sp.use_cyclic_u = closed
    o = bpy.data.objects.new("tube", cu); C.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); C.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH")
    o = C.object
    return _fin(o, m)


def sweep(points, hw, hd, m, out=None, closed=False):
    """Flat band (strap, scarf tail, ribbon) along points: half width hw, half thickness hd.
    out(p) gives the 'outward' direction of the band face (default: horizontal radial from the Z axis)."""
    import bmesh
    from mathutils import Vector
    P = [Vector(p) for p in points]
    n = len(P)
    me = bpy.data.meshes.new("sweep"); bm = bmesh.new(); rings = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        o = Vector(out(p)) if out else Vector((p.x, p.y, 0))
        if o.length < 1e-6: o = Vector((0, -1, 0))
        o = (o - t * o.dot(t)).normalized(); s = t.cross(o).normalized()
        w = hw(i / (n - 1)) if callable(hw) else hw
        rings.append([bm.verts.new(p + s * a * w + o * b * hd) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for i in range(n - 1 + (1 if closed else 0)):
        A, B = rings[i], rings[(i + 1) % n]
        for k in range(4):
            bm.faces.new((A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]))
    if not closed:
        bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("sweep", me); C.collection.objects.link(o)
    return _fin(o, m)


def ripple(o, n, amp, z0=-1e9, z1=1e9, center=(0, 0)):
    """Knitted / fluted look: push vertices radially by amp*cos(n*angle) (only between z0 and z1)."""
    for v in o.data.vertices:
        x, y, z = v.co.x - center[0], v.co.y - center[1], v.co.z
        if z0 <= z <= z1 and (x * x + y * y) > 1e-8:
            a = math.atan2(x, -y); f = 1 + amp * math.cos(n * a)
            v.co.x = center[0] + x * f; v.co.y = center[1] + y * f
    return o
