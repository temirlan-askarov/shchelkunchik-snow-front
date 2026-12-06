"""Rigging helpers shared by all characters.
Characters are jointed toys: every rigid piece is weighted 100% to one bone (rigid skinning), so no weight painting.
Bone names are the same for every character (see SKELETON) so anims.py can drive any of them."""
import bpy, bmesh, math
from mathutils import Vector, Quaternion, Euler, Matrix

C = bpy.context
SIDES = ("L", "R")
FACE_PREFIX = ("lid.", "jaw", "brow.", "ear.", "whisk")


def skeleton(hip_z, chest_top, neck_z, head_top, sh_x, sh_z, elbow_z, wrist_z, hand_end, hip_x, knee_z, ankle_z,
             toe_y=-0.22, tail=None, spine_z=None, lids=None, face=None):
    """Bone table: name -> (head, tail, parent). Character faces -Y, +X is the character's left."""
    sz = spine_z if spine_z is not None else hip_z + 0.05
    B = {
        "root": ((0, 0, 0), (0, 0, 0.25), None),
        "hips": ((0, 0, hip_z), (0, 0, sz), "root"),
        "spine": ((0, 0, sz), (0, 0, chest_top), "hips"),
        "head": ((0, 0, neck_z), (0, 0, head_top), "spine"),
    }
    for s, sg in (("L", 1), ("R", -1)):
        x = sh_x * sg
        B[f"upperarm.{s}"] = ((x, 0, sh_z), (x, 0, elbow_z), "spine")
        B[f"forearm.{s}"] = ((x, 0, elbow_z), (x, 0, wrist_z), f"upperarm.{s}")
        B[f"hand.{s}"] = ((x, 0, wrist_z), (x, 0, hand_end), f"forearm.{s}")
        hx = hip_x * sg
        B[f"thigh.{s}"] = ((hx, 0, hip_z), (hx, 0, knee_z), "hips")
        B[f"shin.{s}"] = ((hx, 0, knee_z), (hx, 0, ankle_z), f"thigh.{s}")
        B[f"foot.{s}"] = ((hx, 0, ankle_z), (hx, toe_y, max(ankle_z * 0.4, 0.02)), f"shin.{s}")
    if tail:                                   # list of points from the base of the tail outwards
        prev = "hips"
        for i in range(len(tail) - 1):
            B[f"tail.{i + 1}"] = (tail[i], tail[i + 1], prev); prev = f"tail.{i + 1}"
    for side, top, bottom in (lids or []):     # eyelid bones: head at the upper rim of the eye, pointing down
        B[f"lid.{side}"] = (top, bottom, "head")
    for n, (h, t) in (face or {}).items():     # face bones (jaw, brow.L/R, ear.L/R ...) driven by the game, not by clips
        B[n] = (h, t, "head")
    return B


def make_armature(name, bones):
    arm_data = bpy.data.armatures.new(name)
    arm = bpy.data.objects.new(name, arm_data); C.collection.objects.link(arm)
    bpy.ops.object.select_all(action="DESELECT"); arm.select_set(True); C.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones
    for n, (h, t, p) in bones.items():
        b = eb.new(n); b.head = h; b.tail = t; b.roll = 0
    for n, (h, t, p) in bones.items():
        if p: eb[n].parent = eb[p]; eb[n].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def _islands(bm):
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for v in bm.verts:
        if v.index in seen: continue
        stack, isl = [v], []
        seen.add(v.index)
        while stack:
            a = stack.pop(); isl.append(a)
            for e in a.link_edges:
                o = e.other_vert(a)
                if o.index not in seen: seen.add(o.index); stack.append(o)
        out.append(isl)
    return out


def assign_groups(obj, classify):
    """Put every loose piece of obj into the vertex group of the bone classify(centroid, material_name) returns."""
    me = obj.data; mw = obj.matrix_world
    bm = bmesh.new(); bm.from_mesh(me)
    groups = {}
    for isl in _islands(bm):
        c = sum((mw @ v.co for v in isl), Vector()) / len(isl)
        mat = ""
        for v in isl:
            if v.link_faces:
                mi = v.link_faces[0].material_index
                if mi < len(obj.material_slots) and obj.material_slots[mi].material: mat = obj.material_slots[mi].material.name
                break
        groups.setdefault(classify(tuple(c), mat), []).extend(v.index for v in isl)
    bm.free()
    for bone, idx in groups.items():
        vg = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
        vg.add(idx, 1.0, "REPLACE")
    return groups


def blend_groups(obj, weights):
    """Smooth skinning: weights(world_co) -> {bone: w}; every vertex gets its own mix (used where cloth bends)."""
    mw = obj.matrix_world
    for v in obj.data.vertices:
        for bone, w in weights(mw @ v.co).items():
            if w <= 0.0: continue
            vg = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
            vg.add([v.index], w, "REPLACE")


def bind(arm, objs, name):
    """Join already-grouped objects into one skinned mesh parented to the armature."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    C.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = C.object; o.name = name; o.data.name = name
    C.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.parent = arm; o.matrix_parent_inverse = Matrix()
    md = o.modifiers.new("Armature", "ARMATURE"); md.object = arm
    return o


# ---------------- posing ----------------
def _rest_q(arm, b):
    return arm.data.bones[b].matrix_local.to_quaternion()


def apply_pose(arm, pose):
    """pose: {bone: (rx, ry, rz) degrees about the armature's rest axes, relative to the parent; 'loc': hips offset (x,y,z)}.
    Sign guide (character faces -Y): +X on a hanging limb swings it backwards, on the spine leans forward;
    +Z turns to the character's left; -Y raises the left arm sideways, +Y the right arm."""
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    for b, r in pose.items():
        if b == "loc" or b not in arm.pose.bones: continue
        R = _rest_q(arm, b)
        qw = Euler(tuple(math.radians(a) for a in r), "XYZ").to_quaternion()
        arm.pose.bones[b].rotation_quaternion = R.inverted() @ qw @ R
    if "loc" in pose:
        R = _rest_q(arm, "hips")
        arm.pose.bones["hips"].location = R.inverted() @ Vector(pose["loc"])


def make_action(arm, name, frames, interp="BEZIER"):
    """frames: list of (frame, pose). Creates one action with every bone keyed at every listed frame."""
    if arm.animation_data is None: arm.animation_data_create()
    act = bpy.data.actions.new(name); act.use_fake_user = True
    arm.animation_data.action = act
    for f, pose in frames:
        apply_pose(arm, pose)
        for pb in arm.pose.bones:
            if pb.name.startswith(FACE_PREFIX): continue     # eyelids / jaw / brows / ears are driven by the game (face code)
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if pb.name == "hips": pb.keyframe_insert("location", frame=f)
    try:
        for fc in _fcurves(act):
            for kp in fc.keyframe_points: kp.interpolation = interp
    except Exception:
        pass
    return act


def _fcurves(act):
    if hasattr(act, "fcurves") and len(act.fcurves): return act.fcurves
    out = []
    for layer in getattr(act, "layers", []):
        for strip in layer.strips:
            for bag in strip.channelbags: out.extend(bag.fcurves)
    return out
