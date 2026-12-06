"""Mouse army for the snowball game: 5 different mouse soldiers + their boss, the Mouse General
(the old three-headed Mouse King is still here as build_king, but the game no longer uses him).
Same conventions as nutcracker.py: faces -Y, feet at Z=0,
LegL/LegR/ArmL/ArmR are separate objects with origins at hips/shoulders.
Usage: ./blender.sh scripts/mice.py                 (all)
       ./blender.sh scripts/mice.py drummer king    (only some)"""
import sys, os; sys.path.append(os.path.dirname(__file__))
from common import *
from parts import cyl, ball, rbox, join, lathe, tube, sweep, ripple

C = bpy.context

# ------------------------------------------------------------------ the five mice
VARIANTS = {
    # private: the basic grey soldier with a spiked helmet and a satchel of snowballs
    "private": dict(fur=(0.36, 0.36, 0.40), furD=(0.22, 0.22, 0.26), tunic=(0.06, 0.24, 0.12), trim=(0.7, 0.03, 0.05),
                    h=1.0, w=1.0, hs=1.0, ears=1.0, hat="pickelhaube", tail="classic", extras=("satchel", "cheesebite"),
                    ear="round", iris=(0.55, 0.38, 0.12), whisk="normal", grin=0.8),
    # drummer: small brown mouse in a red coat with white cross-belts, shako and a drum
    "drummer": dict(fur=(0.45, 0.29, 0.16), furD=(0.3, 0.18, 0.09), tunic=(0.62, 0.05, 0.07), trim=(0.92, 0.92, 0.9),
                    h=0.86, w=0.95, hs=1.16, ears=1.28, hat="shako", tail="curl", extras=("drum", "crossbelts", "freckles"),
                    ear="big", iris=(0.2, 0.5, 0.25), whisk="short", grin=1.0),
    # grenadier: big-bellied dark mouse, tall bearskin hat, moustache, carries a huge snowball
    "grenadier": dict(fur=(0.24, 0.24, 0.27), furD=(0.14, 0.14, 0.16), tunic=(0.06, 0.1, 0.32), trim=(1.0, 0.66, 0.16),
                      h=1.1, w=1.42, hs=0.94, ears=0.85, hat="bearskin", tail="stub", extras=("bigball", "moustache", "brows", "plaster", "belly"),
                      ear="notch", iris=(0.45, 0.25, 0.1), whisk="droop", grin=0.5),
    # scout: thin long-eared black mouse in white winter camo, ushanka, goggles, long scarf, backpack
    "scout": dict(fur=(0.1, 0.09, 0.1), furD=(0.05, 0.05, 0.06), tunic=(0.84, 0.86, 0.9), trim=(0.45, 0.47, 0.5),
                  h=1.15, w=0.78, hs=0.96, ears=1.35, hat="ushanka", tail="long", extras=("goggles", "scarf", "backpack", "spyglass"),
                  ear="long", iris=(0.75, 0.6, 0.1), whisk="long", grin=0.9),
    # officer: white mouse with gold epaulettes, bicorne, monocle, medal and sabre
    "officer": dict(fur=(0.88, 0.86, 0.83), furD=(0.7, 0.68, 0.66), tunic=(0.2, 0.12, 0.45), trim=(1.0, 0.66, 0.16),
                    h=1.05, w=1.02, hs=1.0, ears=0.95, hat="bicorne", tail="bow", extras=("epaulettes", "monocle", "sabre", "medal", "moustache"),
                    ear="round", iris=(0.35, 0.2, 0.55), whisk="curl", grin=0.6),
    # BOSS — general: huge old rat in a long greatcoat, papakha, eyepatch, medals, red sash and a marshal's baton
    "general": dict(fur=(0.45, 0.4, 0.35), furD=(0.3, 0.26, 0.22), tunic=(0.3, 0.34, 0.27), trim=(0.72, 0.05, 0.06),
                    h=1.12, w=1.3, hs=1.06, ears=0.95, hat="papakha", tail="stub",
                    extras=("greatcoat", "epaulettes", "moustache", "eyepatch", "medals", "baton", "sash", "brows"),
                    ear="notch", iris=(0.85, 0.05, 0.05), whisk="curl", grin=1.0, fangs=True, glow=True),
    # THE MOUSE KING: the general's frame, but a cunning, slightly frightening face: both eyes glowing red, fangs, a lopsided grin,
    # long curled whiskers, a battle-bitten ear; no hat - the game puts his gold crown on
    "king": dict(fur=(0.34, 0.31, 0.33), furD=(0.2, 0.18, 0.2), tunic=(0.3, 0.34, 0.27), trim=(0.72, 0.05, 0.06),
                 h=1.12, w=1.3, hs=1.08, ears=1.0, hat="", tail="long",
                 extras=("greatcoat", "epaulettes", "medals", "baton", "sash", "brows"),
                 ear="notch", iris=(0.9, 0.06, 0.04), whisk="curl", grin=1.4, fangs=True, glow=True, boss=True),
}


def mats(v=None):
    v = v or {}
    return dict(
        fur=mat("Fur", v.get("fur", (0.36, 0.36, 0.40)), 0.85),
        furD=mat("FurDark", v.get("furD", (0.22, 0.22, 0.26)), 0.85),
        muzzle=mat("Muzzle", tuple(0.55 * c + 0.45 * 0.93 for c in v.get("fur", (0.36, 0.36, 0.40))), 0.85),
        ice=mat("SkinIce", (0.62, 0.85, 1.0), 0.08, 0.1),
        frost=mat("SkinFrost", (0.95, 0.97, 1.0), 0.9),
        cheese=mat("SkinCheese", (1.0, 0.76, 0.18), 0.55),
        cheeseD=mat("SkinCheeseHole", (0.78, 0.5, 0.06), 0.7),
        lamp=emis("SkinLamp", (1.0, 0.72, 0.3), 6.0),
        cloak=mat("SkinCloak", (0.05, 0.05, 0.09), 0.8),
        stripe=mat("SkinStripe", (0.9, 0.9, 0.88), 0.6),
        pink=mat("Pink", (0.95, 0.5, 0.58), 0.6),
        black=mat("Black", (0.01, 0.01, 0.012), 0.2),
        white=mat("White", (0.92, 0.92, 0.9), 0.55),
        gold=mat("Gold", (1.0, 0.66, 0.16), 0.28, 1.0),
        silver=mat("Silver", (0.75, 0.77, 0.8), 0.25, 1.0),
        tunic=mat("Tunic", v.get("tunic", (0.32, 0.06, 0.45)), 0.6),
        trim=mat("Trim", v.get("trim", (0.7, 0.03, 0.05)), 0.6),
        red=mat("Red", (0.7, 0.03, 0.05), 0.6),
        blue=mat("Blue", (0.08, 0.2, 0.6), 0.6),
        cape=mat("Cape", (0.55, 0.02, 0.06), 0.7),
        ermine=mat("Ermine", (0.95, 0.95, 0.93), 0.9),
        helmet=mat("Helmet", (0.08, 0.2, 0.1), 0.35, 0.3),
        hatfur=mat("HatFur", (0.05, 0.04, 0.04), 1.0),
        papakha=mat("Papakha", (0.3, 0.29, 0.28), 1.0),
        ushanka=mat("Ushanka", (0.33, 0.22, 0.13), 1.0),
        leather=mat("Leather", (0.3, 0.17, 0.08), 0.6),
        snow=mat("Snow", (0.93, 0.96, 1.0), 0.8),
        lens=mat("Lens", (0.15, 0.55, 0.75), 0.05, 0.3),
        eyeRed=mat("EyeRed", (0.9, 0.02, 0.05), 0.2),
        holly=mat("Holly", (0.08, 0.4, 0.15), 0.45),
        elfG=mat("SkinElf", (0.1, 0.5, 0.2), 0.75),
        bulbs=[emis("BulbR", (1, 0.15, 0.1), 3.0), emis("BulbG", (1, 0.75, 0.2), 3.0), emis("BulbB", (0.3, 0.55, 1), 3.0)],
        jewel=mat("Jewel", (0.05, 0.25, 0.9), 0.1),
        iris=mat("Iris", v.get("iris", (0.4, 0.3, 0.15)), 0.2),
        mouth=mat("Mouth", (0.18, 0.04, 0.05), 0.7),
        tongue=mat("Tongue", (0.85, 0.35, 0.4), 0.5),
        plaster=mat("Plaster", (0.95, 0.85, 0.7), 0.7),
        crust=mat("Crust", (0.95, 0.7, 0.2), 0.6),
    )


def emis(name, rgb, strength=2.0):
    m = mat(name, rgb, 0.3)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Emission Color"].default_value = (*rgb, 1); bsdf.inputs["Emission Strength"].default_value = strength
    return m


def tail(points, r, m, end_r=0.35):
    cu = bpy.data.curves.new("Tail", "CURVE"); cu.dimensions = "3D"
    cu.bevel_depth = r; cu.bevel_resolution = 2; cu.use_fill_caps = True
    sp = cu.splines.new("BEZIER"); sp.bezier_points.add(len(points) - 1)
    for bp, p in zip(sp.bezier_points, points):
        bp.co = p; bp.handle_left_type = bp.handle_right_type = "AUTO"
    sp.bezier_points[-1].radius = end_r
    o = bpy.data.objects.new("Tail", cu); C.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); C.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH")
    o = C.object; o.data.materials.append(m)
    return o


def open_front(o, ymax):
    """Delete the faces of o that face the viewer (center y < ymax) so a cape is open at the front."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y + o.location.y < ymax or abs(f.normal.z) > 0.9], context="FACES")
    bm.to_mesh(o.data); bm.free()
    return o


def head(M, cx, cz, s, king, crown, ears=1.0, eyes="round"):
    """Mouse head centered at (cx, 0, cz), scale s. Returns list of parts."""
    P = lambda x, y, z: (cx + x * s, y * s, cz + z * s)
    out = [
        ball(0.3 * s, P(0, 0, 0), M["fur"], (1, 1.05, 0.95)),                              # skull
        ball(0.17 * s, P(0, -0.3, -0.06), M["fur"], (0.9, 1.5, 0.8)),                      # snout
        ball(0.055 * s, P(0, -0.52, -0.05), M["pink"]),                                    # nose
        rbox((0.09 * s, 0.03 * s, 0.08 * s), P(0, -0.4, -0.17), M["white"], 0.01 * s),     # buck teeth
        ball(0.15 * s, P(0, -0.2, -0.2), M["furD"], (1.1, 0.9, 0.55)),                     # chin
        ball(0.1 * s, P(0, -0.36, 0.03), M["muzzle"], (0.9, 1.2, 0.6)),                     # bridge of the nose
    ]
    for side in (1, -1):
        out.append(ball(0.085 * s, P(0.075 * side, -0.4, -0.08), M["muzzle"], (1.0, 0.9, 0.85)))   # whisker pads
        for k in range(3):                                                                    # cheek fur tufts
            a = -0.5 + k * 0.45
            out.append(cyl(0.05 * s, 0.0, 0.12 * s, P(0.27 * side, -0.08 + 0.05 * k, -0.1 + a * 0.12), M["fur"], verts=6,
                           rot=(0, (math.pi / 2 + 0.3 * a) * side, 0)))
        out.append(ball(0.05 * s, P(0.06 * side, -0.27, 0.19), M["furD"], (1.6, 0.6, 0.5)))   # brow ridge
    e = ears
    for side in (1, -1):
        eye_sc = (1, 1, 0.55) if eyes == "narrow" else (1, 1, 1)
        out += [
            ball(0.2 * s * e, P(0.24 * side * (0.9 + 0.1 * e), 0.04, 0.26 + 0.05 * (e - 1)), M["fur"], (1, 0.32, 1)),      # ear
            ball(0.14 * s * e, P(0.24 * side * (0.9 + 0.1 * e), -0.02, 0.26 + 0.05 * (e - 1)), M["pink"], (1, 0.22, 1)),   # inner ear
            ball(0.205 * s * e, P(0.24 * side * (0.9 + 0.1 * e), 0.055, 0.26 + 0.05 * (e - 1)), M["furD"], (1, 0.2, 1)),   # back of ear
            ball(0.055 * s, P(0.12 * side, -0.24, 0.08), M["eyeRed"] if king else M["black"], eye_sc),   # eye
            ball(0.018 * s, P(0.135 * side, -0.29, 0.1), M["white"], seg=8, ring=6),       # eye glint
        ]
        for k, tilt in enumerate((-0.12, 0.0, 0.12)):                                      # whiskers
            out.append(cyl(0.006 * s, 0.004 * s, 0.3 * s, P(0.16 * side, -0.42, -0.06 + tilt * 0.4), M["black"], verts=5,
                           rot=(0, math.pi / 2 + tilt * side, 0.35 * side)))
    if crown:
        out += [cyl(0.17 * s, 0.19 * s, 0.13 * s, P(0, 0.02, 0.3), M["gold"], verts=20)]
        for k in range(7):
            a = k / 7 * math.tau
            out.append(cyl(0.035 * s, 0.0, 0.13 * s, P(math.cos(a) * 0.18, 0.02 + math.sin(a) * 0.18, 0.43), M["gold"], verts=6))
            out.append(ball(0.022 * s, P(math.cos(a) * 0.182, 0.02 + math.sin(a) * 0.182, 0.3), M["jewel"] if k % 2 else M["trim"], seg=8, ring=6))
    return out


def head2(M, cz, s, V):
    """Expressive mouse head centred at (0, 0, cz), scale s. Returns dict of part lists:
    head (rigid on the head bone), jaw (lower jaw), brow.L/R, ear.L/R (posed by the game), lid bones."""
    P = lambda x, y, z: (x * s, y * s, cz + z * s)
    e = V["ears"]; shape = V.get("ear", "round"); g = V.get("grin", 0.8)
    H = [
        ball(0.3 * s, P(0, 0, 0), M["fur"], (1, 1.05, 0.95), seg=24, ring=14),              # skull
        ball(0.17 * s, P(0, -0.3, -0.06), M["fur"], (0.9, 1.5, 0.8), seg=20, ring=12),      # snout
        ball(0.058 * s, P(0, -0.52, -0.045), M["pink"], seg=14, ring=10),                   # nose
        ball(0.016 * s, P(0.018, -0.565, -0.02), M["white"], seg=8, ring=6),                # nose shine
        ball(0.1 * s, P(0, -0.36, 0.03), M["muzzle"], (0.9, 1.2, 0.6)),                     # bridge of the nose
        ball(0.12 * s, P(0, -0.33, -0.17), M["mouth"], (0.95, 0.9, 0.45)),                  # mouth inside (seen when the jaw drops)
    ]
    for side in (1, -1):                                                                     # big buck teeth
        H.append(rbox((0.045 * s, 0.026 * s, 0.085 * s), P(0.024 * side, -0.425, -0.165), M["white"], 0.01 * s))
    if V.get("fangs"):
        for side in (1, -1):
            H.append(cyl(0.018 * s, 0.0, 0.07 * s, P(0.075 * side, -0.4, -0.18), M["white"], verts=6, rot=(math.pi, 0, 0)))
    for side in (1, -1):
        # whisker pads, raised on one side: a sly, lopsided smirk
        up = 0.02 * g if side == 1 else -0.005
        H.append(ball(0.088 * s, P(0.075 * side, -0.405, -0.085 + up), M["muzzle"], (1.0, 0.9, 0.85)))
        H.append(tube([P(0.0, -0.462, -0.13), P(0.06 * side, -0.455, -0.14 + up * 0.6), P(0.12 * side, -0.42, -0.12 + up * 1.8),
                       P(0.15 * side, -0.38, -0.09 + up * 2.6)], 0.008 * s, M["black"], 1))                 # smile line
        for k in range(5):                                                                    # cheek fur tufts
            a = -0.6 + k * 0.3
            H.append(cyl(0.055 * s, 0.0, 0.15 * s, P(0.275 * side, -0.06 + 0.045 * k, -0.08 + a * 0.14), M["fur"], verts=6,
                         rot=(0, (math.pi / 2 + 0.35 * a) * side, 0)))
        # eyes: white, coloured iris, pupil, two shines
        ex, ey, ez = 0.122 * side, -0.238, 0.08
        H.append(ball(0.064 * s, P(ex, ey + 0.012, ez), M["white"], (1.0, 0.75, 1.12), seg=16, ring=10))
        H.append(ball(0.04 * s, P(ex + 0.004 * side, ey - 0.03, ez - 0.004), M["iris"], (1, 0.45, 1), seg=14, ring=8))
        H.append(ball(0.022 * s, P(ex + 0.004 * side, ey - 0.046, ez - 0.004), M["eyeRed"] if V.get("glow") else M["black"], (1, 0.45, 1), seg=10, ring=6))
        H.append(ball(0.011 * s, P(ex + 0.02 * side, ey - 0.055, ez + 0.022), M["white"], seg=8, ring=5))
        H.append(ball(0.006 * s, P(ex - 0.008 * side, ey - 0.056, ez - 0.02), M["white"], seg=6, ring=4))
        # whiskers: curved strands from the pads
        wk = V.get("whisk", "normal")
        L = {"short": 0.26, "long": 0.46, "droop": 0.36, "curl": 0.38}.get(wk, 0.36)
        for k, tilt in enumerate((-0.07, 0.0, 0.07)):
            x0, y0, z0 = 0.12 * side, -0.45, -0.075 + tilt
            if wk == "droop":   pts = [(x0, y0, z0), (x0 + side * L * 0.5, y0 + 0.02, z0 - 0.03), (x0 + side * L, y0 + 0.08, z0 - 0.14 + tilt)]
            elif wk == "curl":  pts = [(x0, y0, z0), (x0 + side * L * 0.55, y0 + 0.02, z0 + 0.02), (x0 + side * L * 0.9, y0 + 0.06, z0 + 0.1 + tilt),
                                       (x0 + side * L * 0.85, y0 + 0.07, z0 + 0.16 + tilt)]
            else:               pts = [(x0, y0, z0), (x0 + side * L * 0.5, y0 + 0.02, z0 + tilt * 0.6), (x0 + side * L, y0 + 0.07, z0 + tilt * 1.6 - 0.02)]
            H.append(tube([P(*q) for q in pts], 0.0055 * s, M["black"], 1))
    if "freckles" in V["extras"]:
        for side in (1, -1):
            for dx, dz in ((0.17, -0.02), (0.2, -0.06), (0.15, -0.07), (0.21, 0.0)):
                H.append(ball(0.011 * s, P(dx * side, -0.33 + dx * 0.25, dz), M["furD"], (1, 0.5, 1), seg=6, ring=4))
    J = [ball(0.13 * s, P(0, -0.25, -0.215), M["furD"], (1.05, 1.0, 0.5)),                  # chin / lower jaw
         ball(0.09 * s, P(0, -0.36, -0.2), M["muzzle"], (1.0, 0.9, 0.5)),
         ball(0.06 * s, P(0, -0.32, -0.19), M["tongue"], (1.2, 1.0, 0.4))]
    out = {"head": H, "jaw": J, "brow.L": [], "brow.R": [], "ear.L": [], "ear.R": [], "lids": [], "lid_bones": [], "bones": {}}
    for side, sd in ((1, "L"), (-1, "R")):
        bw = 1.25 if "brows" in V["extras"] else 1.0
        out["brow." + sd].append(rbox((0.11 * s * bw, 0.03 * s, 0.03 * s * bw), P(0.122 * side, -0.27, 0.165), M["furD"], 0.012 * s, rot=(0, -0.22 * side, 0)))
        out["bones"]["brow." + sd] = (P(0.122 * side, -0.24, 0.165), P(0.122 * side, -0.32, 0.165))
        # ears: on their own bones so they can perk up, droop and twitch
        er = 0.2 * e; ez = 0.25 + 0.05 * (e - 1); ex = 0.24 * side * (0.9 + 0.1 * e)
        sc = {"long": (1, 0.3, 1.45), "big": (1.08, 0.3, 1.05), "notch": (1, 0.3, 0.95)}.get(shape, (1, 0.3, 1))
        zoff = 0.08 if shape == "long" else 0.0
        E = [ball(er * s, P(ex, 0.04, ez + zoff), M["fur"], sc, seg=20, ring=12),
             ball(er * 0.72 * s, P(ex, -0.02, ez + zoff - 0.01), M["pink"], (sc[0], 0.22, sc[2] * 0.95), seg=16, ring=10),
             ball(er * 1.02 * s, P(ex, 0.058, ez + zoff), M["furD"], (sc[0], 0.2, sc[2]), seg=20, ring=12)]
        for k in range(3):                                                                    # fluffy tufts on the rim
            a = 0.5 + k * 0.45
            E.append(cyl(0.03 * s, 0.0, 0.09 * s, P(ex + math.cos(a) * er * 0.95 * side * sc[0], 0.03, ez + zoff + math.sin(a) * er * sc[2] * 0.98),
                         M["fur"], verts=5, rot=(0, (0.6 - k * 0.4) * side, 0)))
        if shape == "notch" and side == -1:                                                   # battle-bitten ear + a sticking plaster
            E.append(ball(er * 0.35 * s, P(ex - 0.1 * side, 0.02, ez + 0.16), M["black"], (1, 0.4, 1), seg=10, ring=6))
        if "plaster" in V["extras"] and side == 1:
            for rz in (0.6, -0.6):
                E.append(rbox((0.15 * s, 0.012 * s, 0.045 * s), P(ex, -0.03, ez + 0.02), M["plaster"], 0.006 * s, rot=(0, rz, 0)))
        out["ear." + sd] = E
        out["bones"]["ear." + sd] = (P(ex * 0.85, 0.03, ez - 0.12 * sc[2]), P(ex * 1.05, 0.03, ez + 0.22 * sc[2]))
        # eyelids (fur), closed in the rest pose; the game blinks / squints them
        ezs = 0.6 if "brows" in V["extras"] else 1.0
        lx, ly, lz = 0.122 * side * s, -0.245 * s, cz + 0.08 * s
        out["lids"].append(ball(0.07 * s, (lx, ly, lz), M["fur"], (1.0, 0.85, 1.06 * ezs), seg=16, ring=10))
        out["lid_bones"].append((sd, (lx, ly - 0.03 * s, lz + 0.075 * s * ezs), (lx, ly - 0.03 * s, lz - 0.075 * s * ezs)))
    out["bones"]["jaw"] = (P(0, -0.12, -0.13), P(0, -0.32, -0.13))
    return out


def hat(M, kind, hc, s):
    """Headgear on a head centred at (0, 0, hc) with scale s."""
    P = lambda x, y, z: (x * s, y * s, hc + z * s)
    if kind == "pickelhaube":
        return [ball(0.28 * s, P(0, 0.02, 0.16), M["helmet"], (1.08, 1.1, 0.62)),
                cyl(0.31 * s, 0.31 * s, 0.04 * s, P(0, 0.02, 0.12), M["gold"], verts=24),
                cyl(0.03 * s, 0.0, 0.14 * s, P(0, 0.02, 0.38), M["gold"], verts=8)]
    if kind == "shako":
        return [cyl(0.19 * s, 0.23 * s, 0.3 * s, P(0, 0.03, 0.36), M["blue"], verts=20),
                cyl(0.235 * s, 0.235 * s, 0.04 * s, P(0, 0.03, 0.52), M["black"], verts=20),
                cyl(0.195 * s, 0.195 * s, 0.035 * s, P(0, 0.03, 0.22), M["gold"], verts=20),
                rbox((0.26 * s, 0.12 * s, 0.025 * s), P(0, -0.16, 0.22), M["black"], 0.01 * s, rot=(0.25, 0, 0)),   # visor
                ball(0.05 * s, P(0, -0.2, 0.4), M["gold"], (1, 0.4, 1.2)),                                           # plate
                ball(0.07 * s, P(0, 0.0, 0.58), M["white"])]                                                        # pompom
    if kind == "bearskin":
        return [ball(0.27 * s, P(0, 0.03, 0.42), M["hatfur"], (1.08, 1.05, 1.9)),
                cyl(0.012 * s, 0.012 * s, 0.5 * s, P(0, -0.22, 0.02), M["gold"], verts=6, rot=(0, math.pi / 2, 0)),   # chin chain
                ball(0.06 * s, P(0.25, 0.0, 0.62), M["red"], (0.6, 0.6, 2.2))]                                       # plume
    if kind == "ushanka":
        parts = [ball(0.31 * s, P(0, 0.02, 0.17), M["ushanka"], (1.06, 1.06, 0.62)),
                 cyl(0.3 * s, 0.31 * s, 0.1 * s, P(0, 0.02, 0.1), M["ushanka"], verts=20),
                 rbox((0.24 * s, 0.05 * s, 0.13 * s), P(0, -0.3, 0.16), M["ushanka"], 0.03 * s, rot=(-0.25, 0, 0)),   # front fold
                 cyl(0.035 * s, 0.035 * s, 0.015 * s, P(0, -0.34, 0.18), M["red"], verts=5, rot=(math.pi / 2, 0, 0))]  # star
        for side in (1, -1):
            parts.append(rbox((0.06 * s, 0.2 * s, 0.26 * s), P(0.3 * side, 0.0, -0.05), M["ushanka"], 0.03 * s, rot=(0, -0.15 * side, 0)))
        return parts
    if kind == "papakha":
        return [cyl(0.25 * s, 0.27 * s, 0.34 * s, P(0, 0.02, 0.33), M["papakha"], verts=24),
                cyl(0.24 * s, 0.24 * s, 0.02 * s, P(0, 0.02, 0.505), M["red"], verts=24),
                rbox((0.46 * s, 0.03 * s, 0.015 * s), P(0, 0.02, 0.52), M["gold"], 0.005),
                rbox((0.03 * s, 0.46 * s, 0.015 * s), P(0, 0.02, 0.52), M["gold"], 0.005),
                cyl(0.05 * s, 0.05 * s, 0.02 * s, P(0, -0.25, 0.36), M["red"], verts=5, rot=(math.pi / 2, 0, 0))]
    if kind == "bicorne":
        return [ball(0.36 * s, P(0, 0.04, 0.27), M["black"], (1.3, 0.34, 0.55)),
                ball(0.37 * s, P(0, 0.04, 0.22), M["gold"], (1.31, 0.36, 0.08)),
                cyl(0.06 * s, 0.06 * s, 0.03 * s, P(0.18, -0.09, 0.3), M["red"], verts=12, rot=(math.pi / 2, 0, 0)),   # cockade
                ball(0.06 * s, P(0.0, 0.06, 0.48), M["white"], (2.4, 0.6, 0.7))]                                        # feather
    return []


def build_mouse(variant):
    reset()
    V = VARIANTS[variant]; M = mats(V)
    if V.get("glow"): M["eyeRed"] = emis("EyeGlow", (1.0, 0.08, 0.05), 4.0)
    h, w, hs, ex = V["h"], V["w"], V["hs"], V["extras"]
    parts = {}
    hip, sh = 0.82 * h, 1.42 * h
    ax = 0.37 + 0.36 * (w - 1)            # shoulder x
    lx = 0.15 * max(0.85, min(1.2, w))    # hip x
    fy = -0.32 * w                        # front of the belly
    # legs
    for side, nm in ((1, "LegL"), (-1, "LegR")):
        x = lx * side
        parts[nm] = join([
            ball(0.12 * max(1, w * 0.9), (x, 0, hip), M["tunic"]),
            cyl(0.085 * max(1, w * 0.85), 0.1 * max(1, w * 0.85), 0.5 * h, (x, 0.02, hip - 0.27 * h), M["tunic"]),   # trousers
            cyl(0.06, 0.07, 0.3 * h, (x, 0.02, 0.17 * h), M["fur"]),                                            # shin
            ball(0.11, (x, -0.1, 0.05), M["pink"], (0.9, 1.9, 0.45)),                                           # big foot
            cyl(0.09 * max(1, w * 0.85), 0.088 * max(1, w * 0.85), 0.04, (x, 0.02, hip - 0.5 * h), M["trim"]),      # trouser hem
            cyl(0.012, 0.012, 0.48 * h, (x + side * 0.088 * max(1, w * 0.85), 0.02, hip - 0.27 * h), M["trim"], verts=6),   # stripe
        ] + [ball(0.035, (x + dx, -0.29, 0.035), M["pink"], (1, 1.2, 0.8), seg=10, ring=6) for dx in (-0.055, 0.0, 0.055)]
          + [ball(0.012, (x + dx, -0.325, 0.03), M["white"], seg=6, ring=4) for dx in (-0.055, 0.0, 0.055)], nm, (x, 0, hip))
    # arms
    for side, nm in ((1, "ArmL"), (-1, "ArmR")):
        x = ax * side; hand = (x, 0, sh - 0.58 * h)
        p = [
            ball(0.095, (x, 0, sh), M["tunic"]),
            cyl(0.078, 0.085, 0.22 * h, (x, 0, sh - 0.12 * h), M["tunic"]),                 # upper sleeve
            ball(0.078, (x, 0, sh - 0.24 * h), M["tunic"], seg=14, ring=8),                  # elbow
            cyl(0.07, 0.078, 0.2 * h, (x, 0, sh - 0.34 * h), M["tunic"]),                    # lower sleeve
            cyl(0.075, 0.075, 0.05, (x, 0, sh - 0.43 * h), M["trim"]),
            cyl(0.04, 0.045, 0.1, (x, 0, sh - 0.5 * h), M["fur"]),
            ball(0.075, hand, M["pink"], (1, 1, 1.2)),
            cyl(0.082, 0.082, 0.02, (x, 0, sh - 0.405 * h), M["gold"], verts=16),          # cuff piping
        ] + [ball(0.026, (x - side * 0.01 + dx * 0.6, -0.03 + dx, hand[2] - 0.085), M["pink"], (1, 1, 1.5), seg=8, ring=6)
             for dx in (-0.045, -0.015, 0.015, 0.045)] + [ball(0.026, (x - side * 0.065, -0.04, hand[2] - 0.02), M["pink"], (1, 1, 1.4), seg=8, ring=6)]
        if "drum" in ex:                     # drumsticks in both hands
            p += [cyl(0.014, 0.01, 0.42, (x - 0.02 * side, -0.16, hand[2] + 0.02), M["leather"], verts=6, rot=(1.2, 0, 0)),
                  ball(0.025, (x - 0.02 * side, -0.35, hand[2] - 0.06), M["white"], seg=8, ring=6)]
        if "bigball" in ex and side == 1:    # huge snowball ready to throw
            p.append(ball(0.2, (x + 0.05, -0.12, hand[2] + 0.05), M["snow"], seg=14, ring=9))
        if "baton" in ex and side == 1:      # marshal's baton
            p += [cyl(0.035, 0.035, 0.42, (x + 0.02, -0.12, hand[2] + 0.02), M["red"], verts=10, rot=(1.15, 0, 0)),
                  ball(0.045, (x + 0.02, -0.31, hand[2] - 0.07), M["gold"], seg=10, ring=6),
                  ball(0.045, (x + 0.02, 0.07, hand[2] + 0.11), M["gold"], seg=10, ring=6)]
        if "epaulettes" in ex:
            p.append(cyl(0.12, 0.11, 0.04, (x, 0, sh + 0.08), M["gold"], verts=16))
            for k in range(7):
                a = k / 7 * math.pi + (0 if side > 0 else math.pi)
                p.append(cyl(0.012, 0.012, 0.1, (x + math.cos(a) * 0.1 * side, math.sin(a) * 0.1 - 0.0, sh + 0.02), M["gold"], verts=4))
        parts[nm] = join(p, nm, (x, 0, sh))
    # body: one continuous tunic (lathe) so the waist can bend smoothly between hips and spine
    PR = [(0.2, 0.62), (0.33, 0.66), (0.355, 0.76), (0.362, 0.9), (0.356, 1.0), (0.34, 1.12), (0.31, 1.25), (0.275, 1.37), (0.225, 1.47),
          (0.17, 1.54), (0.12, 1.6)]
    def rad(z):
        zz = z / h
        for (r0, z0), (r1, z1) in zip(PR, PR[1:]):
            if z0 <= zz <= z1: return (r0 + (r1 - r0) * (zz - z0) / (z1 - z0)) * w
        return PR[-1][0] * w
    front = lambda z, off=0.0: -(rad(z) * 0.9 + off)
    tun = lathe([(r * w, z * h) for r, z in PR], (0, 0, 0), M["tunic"], 32, sy=0.9, cap=False)
    b = [tun,
         lathe([(0.34 * w, 0.615 * h), (0.345 * w, 0.66 * h), (0.338 * w, 0.68 * h)], (0, 0, 0), M["trim"], 32, sy=0.9, cap=False),      # hem
         lathe([(0.37 * w, 0.92 * h), (0.372 * w, 0.98 * h)], (0, 0, 0), M["black"] if "drum" not in ex else M["white"], 32, sy=0.9),  # belt
         rbox((0.11, 0.04, 0.09), (0, front(0.95 * h, 0.02), 0.95 * h), M["gold"], 0.01),                                                # buckle
         lathe([(0.15, 1.53 * h), (0.19, 1.555 * h), (0.17, 1.62 * h), (0.13, 1.63 * h)], (0, 0, 0), M["trim"], 24, sy=0.95, cap=False),   # collar
         sweep([(0, front(z * h, 0.004), z * h) for z in (1.0, 1.1, 1.2, 1.3, 1.4, 1.5)], 0.028, 0.006, M["trim"], out=lambda p: (0, -1, 0)),
         sweep([(0, front(z * h, 0.004), z * h) for z in (0.68, 0.76, 0.86, 0.9)], 0.028, 0.006, M["trim"], out=lambda p: (0, -1, 0)),
    ]
    for z in (1.04, 1.13, 1.22, 1.31, 1.4):
        for xx in (0.075, -0.075):
            b.append(ball(0.022, (xx * w * (1.0 - (z - 1.0) * 0.35), front(z * h, -0.004), z * h), M["gold"], (1, 0.6, 1), seg=10, ring=6))
    for side in (1, -1):
        b.append(rbox((0.11, 0.025, 0.06), (0.17 * side * w, front(1.04 * h) + 0.04 * w, 1.04 * h), M["trim"], 0.008, rot=(0, 0.42 * side, 0)))   # pocket flaps
        b.append(rbox((0.1, 0.2, 0.03), (ax * 0.72 * side, 0, 1.53 * h), M["trim"], 0.01, rot=(0, -0.35 * side, 0)))                               # shoulder boards
    fy = front(0.95 * h)
    # tail: its own mesh on a 3-bone chain (it swishes), with a fluffy tip
    tb = (0, 0.3 * w, 0.85 * h)
    shape = V["tail"]
    TP = {"curl": [tb, (0, 0.6, 0.5), (0.1, 0.9, 0.55), (0.2, 0.85, 0.85), (0.05, 0.7, 0.8)],
          "stub": [tb, (0, 0.65 * w, 0.55), (0, 0.9 * w, 0.42), (0.1, 1.05 * w, 0.5)],
          "long": [tb, (0, 0.7, 0.4), (0.0, 1.15, 0.12), (-0.25, 1.55, 0.1), (-0.4, 1.85, 0.38), (-0.38, 1.95, 0.62)]}.get(
        shape, [tb, (0, 0.65, 0.45), (0, 1.0, 0.35), (0.15, 1.25, 0.6), (0.1, 1.3, 0.95)])
    tr = {"stub": 0.065, "long": 0.034}.get(shape, 0.042)
    tl = [tail(TP, tr, M["pink"], 0.45)]
    tip = TP[-1]
    for k in range(5):                                                       # fur tuft at the tip
        a = k / 5 * math.tau
        tl.append(cyl(0.028, 0.0, 0.11, (tip[0] + math.cos(a) * 0.02, tip[1] + math.sin(a) * 0.02, tip[2] + 0.04), M["furD"], verts=5,
                      rot=(math.sin(a) * 0.6, math.cos(a) * 0.6, 0)))
    if shape == "bow":
        q = TP[-2]
        tl += [ball(0.07, (q[0], q[1] - 0.02, q[2] + 0.02), M["red"], (1.5, 0.6, 1)), ball(0.07, (q[0], q[1] + 0.03, q[2] + 0.02), M["red"], (0.6, 1.5, 1))]
    parts["Tail"] = join(tl, "Tail", (0, 0, 0))
    # tail bones: split the path in three
    def _pt(u):
        import mathutils
        segs = [mathutils.Vector(p) for p in TP]; Ls = [(segs[i + 1] - segs[i]).length for i in range(len(segs) - 1)]; tot = sum(Ls); d = u * tot
        for i, l in enumerate(Ls):
            if d <= l or i == len(Ls) - 1: return tuple(segs[i] + (segs[i + 1] - segs[i]) * min(1.0, d / max(l, 1e-6)))
            d -= l
    tail_bones = [_pt(u) for u in (0.0, 0.33, 0.66, 1.0)]
    # neck + head + hat
    b.append(cyl(0.11, 0.12, 0.12, (0, 0, 1.62 * h), M["fur"]))
    hc = 1.62 * h + 0.28 * hs
    HD = head2(M, hc, hs, V)
    b += HD["head"]
    lids, lid_bones = HD["lids"], HD["lid_bones"]
    b += hat(M, V["hat"], hc, hs)
    # extras
    if "satchel" in ex:
        b += [rbox((0.22, 0.12, 0.2), (-0.36 * w, 0.02, 0.88 * h), M["leather"], 0.03),
              rbox((0.05, 0.02, 0.95), (0.0, -0.31 * w, 1.2 * h), M["leather"], 0.005, rot=(0, 0.62, 0)),
              ball(0.07, (-0.36 * w, -0.02, 1.0 * h), M["snow"], seg=10, ring=6)]
    if "crossbelts" in ex:
        for sgn in (1, -1):
            b.append(rbox((0.05, 0.02, 0.62 * h), (0.0, fy - 0.005, 1.2 * h), M["white"], 0.005, rot=(0, 0.6 * sgn, 0)))
    if "drum" in ex:
        dz = 0.78 * h
        b += [cyl(0.2, 0.2, 0.2, (0.16, -0.36, dz), M["red"], verts=20, rot=(0.25, 0, 0)),
              cyl(0.205, 0.205, 0.03, (0.16, -0.335, dz + 0.1), M["gold"], verts=20, rot=(0.25, 0, 0)),
              cyl(0.205, 0.205, 0.03, (0.16, -0.385, dz - 0.1), M["gold"], verts=20, rot=(0.25, 0, 0)),
              cyl(0.19, 0.19, 0.01, (0.16, -0.33, dz + 0.115), M["white"], verts=20, rot=(0.25, 0, 0))]
        for k in range(8):                   # zigzag cords
            a = k / 8 * math.tau
            b.append(cyl(0.008, 0.008, 0.22, (0.16 + math.cos(a) * 0.2, -0.36 + math.sin(a) * 0.2, dz), M["white"], verts=4,
                         rot=(0.25, 0.35 if k % 2 else -0.35, 0)))
    if "moustache" in ex:
        mz = hc - 0.1 * hs
        for side in (1, -1):
            mm = M["white"] if variant in ("officer", "general") else M["furD"]
            big = 1.35 if variant == "general" else 1.0
            b.append(ball(0.09 * hs * big, (0.09 * side * hs * big, -0.43 * hs, mz), mm, (1.4, 0.5, 0.45)))
            b.append(ball(0.04 * hs * big, (0.21 * side * hs * big, -0.4 * hs, mz + 0.05), mm, (0.8, 0.6, 0.8)))
    if "belly" in ex:          # a proud round belly under the tunic
        b.append(ball(0.3 * w, (0, front(1.0 * h) + 0.17 * w, 1.0 * h), M["tunic"], (1.0, 0.75, 1.0)))
        for z in (0.92, 1.04, 1.16):
            b.append(ball(0.024, (0, front(1.0 * h) - 0.055 * w - 0.03 * (1 - abs(z - 1.04) * 6), z * h), M["gold"], (1, 0.6, 1), seg=10, ring=6))
    if "cheesebite" in ex:     # a bitten slice of cheese poking out of the satchel
        b.append(cyl(0.11, 0.11, 0.06, (-0.36 * w, 0.02, 1.0 * h + 0.04), M["crust"], verts=3, rot=(0.0, math.pi / 2, 0.3)))
        b.append(ball(0.03, (-0.33 * w, -0.0, 1.06 * h), M["cheeseD"], (1, 1, 0.8), seg=8, ring=6))
    if "spyglass" in ex:       # brass spyglass on the belt
        b += [cyl(0.035, 0.03, 0.3, (0.3 * w, -0.12, 0.86 * h), M["gold"], verts=12, rot=(0.25, 0.2, 0)),
              cyl(0.04, 0.04, 0.04, (0.3 * w, -0.16, 0.99 * h), M["leather"], verts=12, rot=(0.25, 0.2, 0))]
    if "goggles" in ex:
        gz = hc + 0.17 * hs
        for side in (1, -1):
            b.append(cyl(0.07 * hs, 0.07 * hs, 0.05, (0.1 * side * hs, -0.28 * hs, gz), M["silver"], verts=14, rot=(math.pi / 2 - 0.3, 0, 0)))
            b.append(cyl(0.055 * hs, 0.055 * hs, 0.055, (0.1 * side * hs, -0.285 * hs, gz), M["lens"], verts=14, rot=(math.pi / 2 - 0.3, 0, 0)))
    if "scarf" in ex:
        sz = 1.56 * h
        b += [cyl(0.2, 0.18, 0.1, (0, 0, sz), M["red"], verts=16), cyl(0.205, 0.19, 0.035, (0, 0, sz), M["white"], verts=16),
              rbox((0.14, 0.035, 0.55), (0.14, 0.34, sz - 0.12), M["red"], 0.015, rot=(-1.05, 0, 0.35)),
              rbox((0.145, 0.04, 0.06), (0.16, 0.47, sz - 0.2), M["white"], 0.005, rot=(-1.05, 0, 0.35)),
              rbox((0.145, 0.04, 0.06), (0.12, 0.3, sz - 0.1), M["white"], 0.005, rot=(-1.05, 0, 0.35))]
        for x, z, r in ((0.16, 1.15, 0.09), (-0.12, 1.3, 0.07), (-0.05, 0.98, 0.1), (0.2, 1.38, 0.06)):   # winter camo blotches
            b.append(ball(r, (x * w, -0.3 * w + abs(x) * 0.3, z * h), M["trim"], (1.3, 0.3, 0.9)))
    if "backpack" in ex:
        b += [rbox((0.42 * w + 0.1, 0.2, 0.46), (0, 0.38 * w, 1.18 * h), M["leather"], 0.05),
              cyl(0.08, 0.08, 0.46, (0, 0.4 * w, 1.47 * h), M["trim"], verts=12, rot=(0, math.pi / 2, 0))]
    if "greatcoat" in ex:      # long coat down to the knees + fur collar + double row of buttons
        b.append(cyl(0.5 * w, 0.37 * w, 0.62 * h, (0, 0.02, 0.66 * h), M["tunic"], verts=28))
        b.append(cyl(0.505 * w, 0.505 * w, 0.05, (0, 0.02, 0.37 * h), M["trim"], verts=28))
        b.append(ball(0.3, (0, 0.03, 1.56 * h), M["furD"], (1.35, 1.2, 0.4)))
        for z in (0.55, 0.7, 0.85):
            for xx in (0.12, -0.12):
                r = 0.5 * w - 0.13 * w * (z - 0.35) / 0.62          # coat radius at this height
                b.append(ball(0.03, (xx * w, -(r ** 2 - (xx * w) ** 2) ** 0.5 - 0.005, z * h), M["gold"], seg=10, ring=6))
    if "sash" in ex:
        b.append(rbox((0.09, 0.02, 0.75 * h), (0.0, fy - 0.01, 1.18 * h), M["trim"], 0.006, rot=(0, -0.62, 0)))
    if "medals" in ex:
        for k, c in enumerate(("red", "blue", "gold")):
            b += [rbox((0.06, 0.02, 0.07), (0.1 + k * 0.075, fy + 0.035, 1.36 * h), M[c], 0.005),
                  cyl(0.032, 0.032, 0.02, (0.1 + k * 0.075, fy + 0.025, 1.3 * h), M["gold"], verts=10, rot=(math.pi / 2, 0, 0))]
    if "eyepatch" in ex:
        ez = hc + 0.08 * hs
        b += [ball(0.085 * hs, (-0.12 * hs, -0.29 * hs, ez), M["black"], (1.1, 0.4, 0.95)),
              rbox((0.5 * hs, 0.02, 0.025), (0, -0.2 * hs, ez + 0.06 * hs), M["black"], 0.005, rot=(0, 0.35, 0))]
    if "monocle" in ex:
        mz = hc + 0.08 * hs
        b += [cyl(0.075 * hs, 0.075 * hs, 0.012, (-0.12 * hs, -0.3 * hs, mz), M["gold"], verts=16, rot=(math.pi / 2, 0, 0)),
              cyl(0.006, 0.006, 0.35, (-0.17 * hs, -0.3 * hs, mz - 0.2), M["gold"], verts=4, rot=(0.0, 0.15, 0))]
    if "medal" in ex:
        b += [rbox((0.06, 0.02, 0.08), (-0.14, fy + 0.03, 1.33 * h), M["red"], 0.005),
              cyl(0.05, 0.05, 0.02, (-0.14, fy + 0.02, 1.27 * h), M["gold"], verts=5, rot=(math.pi / 2, 0, 0))]
    if "sabre" in ex:
        b += [cyl(0.03, 0.025, 0.85, (0.38 * w, -0.05, 0.62 * h), M["black"], verts=8, rot=(0.0, 0.35, 0)),
              ball(0.05, (0.25 * w, -0.05, 0.98 * h), M["gold"], (1, 1, 1.4)),
              cyl(0.012, 0.012, 0.16, (0.26 * w, -0.1, 1.0 * h), M["gold"], verts=6, rot=(1.2, 0, 0))]
    parts["Body"] = join(b, "Body", (0, 0, 0))
    parts["Lids"] = join(lids, "Lids", (0, 0, 0))
    parts["Jaw"] = join(HD["jaw"], "Jaw", (0, 0, 0))
    for k in ("brow.L", "brow.R", "ear.L", "ear.R"): parts[k] = join(HD[k], k.replace(".", ""), (0, 0, 0))
    skins = {}
    # frost: ice crystals on the shoulders, white fur ruff, snowflake brooch
    fr = [ripple(lathe([(0.16, 1.5 * h), (0.27 * w, 1.53 * h), (0.24 * w, 1.6 * h), (0.15, 1.63 * h)], (0, 0, 0), M["frost"], 24, sy=0.95, cap=False), 14, 0.12)]
    for side in (1, -1):
        for k in range(4):
            fr.append(cyl(0.035, 0.0, 0.16 - 0.025 * k, (ax * side * (0.7 + 0.12 * k), 0.06 * (k - 1.5), 1.56 * h), M["ice"], verts=5,
                          rot=(0.3 * (k - 1.5), -0.5 * side, 0)))
    bz = 1.27 * h; by = front(bz, 0.012)
    for k in range(3):
        fr.append(rbox((0.16, 0.012, 0.018), (0, by, bz), M["ice"], 0.004, rot=(0, k * math.pi / 3, 0)))
    fr.append(ball(0.025, (0, by - 0.01, bz), M["frost"], seg=10, ring=6))
    skins["frost"] = fr
    # pirate: red/white striped neckerchief, gold earring, eyepatch, cutlass on the belt
    pi = []
    for k in range(4):
        pi.append(lathe([(0.19 + 0.004 * k, (1.5 + k * 0.03) * h), (0.19 + 0.004 * k, (1.53 + k * 0.03) * h)], (0, 0, 0), M["red"] if k % 2 == 0 else M["stripe"], 24, sy=0.95))
    pi.append(sweep([(0.04, front(1.48 * h, 0.01), 1.48 * h), (0.08, front(1.4 * h, 0.02), 1.38 * h), (0.1, front(1.32 * h, 0.03), 1.3 * h)], 0.05, 0.008, M["red"],
                    out=lambda p: (0, -1, 0)))
    ex_ = 0.24 * (0.9 + 0.1 * V["ears"]) * hs
    pi.append(tube([(ex_ + 0.02, -0.03, hc + 0.1 * hs), (ex_ + 0.04, -0.06, hc + 0.03 * hs), (ex_ + 0.02, -0.02, hc - 0.02 * hs), (ex_ + 0.01, 0.0, hc + 0.05 * hs)],
                   0.008, M["gold"], 1, closed=True))
    if "eyepatch" not in ex and "monocle" not in ex and "goggles" not in ex:
        pi += [ball(0.075 * hs, (-0.12 * hs, -0.29 * hs, hc + 0.08 * hs), M["black"], (1.1, 0.4, 0.95)),
               rbox((0.5 * hs, 0.02, 0.022), (0, -0.2 * hs, hc + 0.14 * hs), M["black"], 0.005, rot=(0, 0.3, 0))]
    cx_ = -0.36 * w
    pi.append(sweep([(cx_, -0.05, 0.92 * h), (cx_ - 0.02, -0.1, 0.7 * h), (cx_ - 0.03, -0.16, 0.5 * h), (cx_ - 0.02, -0.27, 0.36 * h)],
                    lambda u: 0.03 + 0.012 * u, 0.006, M["silver"], out=lambda p: (-1, 0, 0)))
    pi.append(ball(0.04, (cx_, -0.04, 0.95 * h), M["gold"], (1, 1, 0.6)))
    skins["pirate"] = pi
    # cheese: a wedge of cheese on the back with holes, and cheese-hole patches on the tunic
    ch = []
    wz = 1.15 * h; wy = 0.36 * w
    wedge = cyl(0.34, 0.34, 0.2, (0, wy + 0.1, wz), M["cheese"], verts=3, rot=(math.pi / 2, 0, math.pi / 2))
    ch.append(wedge)
    for dx, dz, r in ((0.08, 0.06, 0.04), (-0.07, -0.05, 0.05), (0.0, 0.12, 0.03), (-0.1, 0.1, 0.025), (0.1, -0.08, 0.03)):
        ch.append(cyl(r, r, 0.21, (dx, wy + 0.1, wz + dz), M["cheeseD"], verts=12, rot=(math.pi / 2, 0, 0)))
    for side in (1, -1):
        ch.append(sweep([(0.14 * side, front(1.45 * h, 0.01), 1.45 * h), (0.2 * side * w, 0.0, 1.5 * h), (0.15 * side, wy, 1.32 * h)], 0.022, 0.006, M["leather"]))
    for x, z, r in ((0.12, 1.12, 0.04), (-0.15, 0.86, 0.05), (0.2, 0.8, 0.03), (-0.06, 1.32, 0.03)):
        ch.append(ball(r, (x * w, front(z * h, -0.003) + abs(x) * 0.12, z * h), M["cheeseD"], (1, 0.25, 1), seg=12, ring=6))
    skins["cheese"] = ch
    # night watch: short dark hooded cape, glowing lantern on the belt, silver crescent badge
    ni = [lathe([(0.2, 1.6 * h), (0.36 * w, 1.5 * h), (0.42 * w, 1.25 * h), (0.45 * w, 1.0 * h)], (0, 0, 0), M["cloak"], 24, sy=0.95,
                a0=math.pi - 1.9, a1=math.pi + 1.9, cap=False)]
    M["cloak"].use_backface_culling = False
    ni.append(ball(0.28 * hs, (0, 0.12 * hs, hc - 0.18 * hs), M["cloak"], (1.05, 0.7, 0.55)))        # folded hood
    lx_ = 0.33 * w
    ni += [cyl(0.006, 0.006, 0.12, (lx_, -0.12, 0.88 * h), M["silver"], verts=4),
           cyl(0.05, 0.05, 0.1, (lx_, -0.12, 0.76 * h), M["lamp"], verts=8),
           cyl(0.06, 0.04, 0.025, (lx_, -0.12, 0.825 * h), M["black"], verts=8),
           cyl(0.04, 0.06, 0.025, (lx_, -0.12, 0.7 * h), M["black"], verts=8)]
    cz_ = 1.3 * h
    ni.append(sweep([(0.11 + 0.05 * math.cos(t), front(cz_ + 0.05 * math.sin(t), 0.01), cz_ + 0.05 * math.sin(t)) for t in [0.9 + k * 0.5 for k in range(10)]],
                    lambda u: 0.014 * math.sin(u * math.pi) + 0.003, 0.006, M["silver"], out=lambda p: (0, -1, 0)))
    skins["night"] = ni
    # ---- v31: one small New Year touch per skin, so each reads differently
    # pirate: a candy cane tucked into the belt
    cx2 = 0.33 * w
    cane = [(cx2, -0.16, 0.62 * h), (cx2, -0.17, 0.85 * h), (cx2, -0.18, 1.02 * h), (cx2 - 0.05, -0.19, 1.08 * h), (cx2 - 0.09, -0.19, 1.02 * h)]
    pi.append(tube(cane, 0.022, M["stripe"], 2))
    for k in range(9):
        u = k / 8; i = min(int(u * 4), 3); f = u * 4 - i
        q = tuple(cane[i][j] + (cane[i + 1][j] - cane[i][j]) * f for j in range(3))
        pi.append(ball(0.024, q, M["red"], (1, 1, 0.45), seg=10, ring=6))
    # cheese: a sprig of holly on the wedge
    hz = wz + 0.16
    for k, (dx, rz) in enumerate(((0.0, 0.4), (0.05, -0.5), (-0.04, 1.2))):
        q = (dx, wy + 0.1, hz + 0.01 * k)
        o = ball(0.045, q, M["holly"], (1.6, 0.35, 0.6), seg=10, ring=6)
        from mathutils import Euler, Vector
        R_ = Euler((0, rz, 0)).to_matrix()
        for v in o.data.vertices: v.co = Vector(q) + R_ @ (v.co - Vector(q))
        ch.append(o)
    for k in range(3):
        ch.append(ball(0.02, (0.012 * k - 0.012, wy + 0.08, hz + 0.03), M["red"], seg=8, ring=6))
    # night: a string of little glowing bulbs along the cloak's shoulders
    gz = 1.5 * h
    gpts = [(math.sin(a_) * 0.37 * w, -math.cos(a_) * 0.37 * w * 0.95, gz - 0.03 * math.cos(a_ * 3)) for a_ in [math.pi - 1.6 + 3.2 * k / 10 for k in range(11)]]
    ni.append(tube(gpts, 0.006, M["black"], 1))
    for k, q in enumerate(gpts[1:-1]):
        ni.append(ball(0.022, (q[0], q[1], q[2] - 0.025), M["bulbs"][k % 3], (1, 1, 1.3), seg=10, ring=6))
    # elf: a felt collar of green points with red tips and a gold jingle bell
    el = []
    for k in range(10):
        a_ = k / 10 * math.tau
        el.append(cyl(0.055, 0.0, 0.13, (math.sin(a_) * 0.21, -math.cos(a_) * 0.21 * 0.95, 1.52 * h), M["elfG"], verts=6, rot=(math.pi / 2 + 0.7, 0, a_)))
        el.append(ball(0.016, (math.sin(a_) * 0.29, -math.cos(a_) * 0.29 * 0.95, 1.45 * h), M["red"], seg=8, ring=6))
    el.append(lathe([(0.19, 1.53 * h), (0.205, 1.56 * h), (0.19, 1.59 * h)], (0, 0, 0), M["red"], 24, sy=0.95, cap=False))
    el += [ball(0.04, (0, front(1.47 * h, 0.05), 1.47 * h), M["gold"], seg=12, ring=8),
           cyl(0.01, 0.01, 0.02, (0, front(1.47 * h, 0.05), 1.51 * h), M["gold"], verts=8)]
    skins["elf"] = el
    if V.get("plain"): skins = {}                   # v41: no costume pieces for the plain soldiers
    for k in list(skins): skins[k] = join(skins[k], "Skin_" + k, (0, 0, 0))

    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    name = "mouse_" + variant
    # ---- rig + animations -> godot_game/models/mouse_<variant>.glb
    import rig, anims
    knee, ankle = 0.31 * h, 0.08
    BONES = rig.skeleton(hip_z=hip, chest_top=1.55 * h, neck_z=1.58 * h, head_top=hc + 0.35 * hs, sh_x=ax, sh_z=sh,
                         elbow_z=sh - 0.24 * h, wrist_z=sh - 0.47 * h, hand_end=sh - 0.66 * h, hip_x=lx, knee_z=knee,
                         ankle_z=ankle, toe_y=-0.25, spine_z=0.9 * h, tail=tail_bones, lids=lid_bones, face=HD["bones"])
    arm = rig.make_armature("MouseRig", BONES)
    side = lambda x: "L" if x > 0 else "R"
    for nm in ("LegL", "LegR"):
        rig.assign_groups(parts[nm], lambda c, m: f"thigh.{side(c[0])}" if c[2] >= knee else (f"shin.{side(c[0])}" if c[2] > 0.09 else f"foot.{side(c[0])}"))
    for nm in ("ArmL", "ArmR"):
        rig.assign_groups(parts[nm], lambda c, m: f"upperarm.{side(c[0])}" if c[2] >= sh - 0.245 * h else (f"forearm.{side(c[0])}" if c[2] > sh - 0.47 * h else f"hand.{side(c[0])}"))
    def body_cls(c, m):
        x, y, z = c
        if z >= 1.6 * h: return "head"
        return "spine" if z >= 0.9 * h else "hips"
    rig.assign_groups(parts["Body"], body_cls)
    rig.assign_groups(parts["Lids"], lambda c, m: f"lid.{side(c[0])}")
    rig.assign_groups(parts["Jaw"], lambda c, m: "jaw")
    for k in ("brow.L", "brow.R", "ear.L", "ear.R"): rig.assign_groups(parts[k], lambda c, m, k=k: k)
    # tail: every vertex follows the nearest of the 3 tail bones, blended near the joints
    import mathutils
    TB = [mathutils.Vector(p) for p in tail_bones]
    def tail_w(co):
        best = []
        for i in range(3):
            a, bb = TB[i], TB[i + 1]; ab = bb - a; t = max(0.0, min(1.0, (co - a).dot(ab) / max(ab.length_squared, 1e-9)))
            best.append(((co - (a + ab * t)).length, i, t))
        d, i, t = min(best)
        out = {f"tail.{i + 1}": 1.0}
        if t > 0.8 and i < 2: k2 = (t - 0.8) / 0.4; out = {f"tail.{i + 1}": 1.0 - k2, f"tail.{i + 2}": k2}
        return out
    rig.blend_groups(parts["Tail"], tail_w)
    def waist(o):
        # every torso vertex (hips/spine group) gets a smooth hips->spine mix so bending at the waist never opens a gap
        hg, sg = o.vertex_groups.get("hips"), o.vertex_groups.get("spine")
        if hg is None or sg is None: return
        mw = o.matrix_world
        for v in o.data.vertices:
            gs = {o.vertex_groups[g.group].name for g in v.groups}
            if not gs & {"hips", "spine"}: continue
            z = (mw @ v.co).z
            t = min(1.0, max(0.0, (z - 0.8 * h) / (0.42 * h))); t = t * t * (3 - 2 * t)
            hg.add([v.index], 1.0 - t, "REPLACE"); sg.add([v.index], t, "REPLACE")
    waist(parts["Body"])
    for k, o in skins.items():
        rig.assign_groups(o, body_cls); waist(o)
    rig.bind(arm, [parts["Body"], parts["Lids"], parts["Jaw"], parts["brow.L"], parts["brow.R"], parts["ear.L"], parts["ear.R"], parts["Tail"],
                   parts["LegL"], parts["LegR"], parts["ArmL"], parts["ArmR"]], "Mouse")
    for k, o in skins.items(): rig.bind(arm, [o], "Skin_" + k)
    names = anims.build_all(arm, anims.Body(hip, ankle, hip - knee, knee - ankle, list(BONES), arm_scale=0.9), boss=V.get("boss", False))
    arm.animation_data.action = bpy.data.actions["idle"]
    gd = os.path.join(ROOT, "godot_game", "models"); os.makedirs(gd, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(gd, name + ".glb"), export_format="GLB", export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_optimize_animation_size=False)
    print(f"EXPORTED rigged {name}: ~{tris} triangles, {len(names)} anims")


def build_king():
    reset()
    M = mats({"tunic": (0.32, 0.06, 0.45)})
    parts = {}
    hip, sh = 0.82, 1.42
    for side, nm in ((1, "LegL"), (-1, "LegR")):
        x = 0.15 * side
        parts[nm] = join([
            ball(0.12, (x, 0, hip), M["tunic"]),
            cyl(0.085, 0.1, 0.5, (x, 0.02, hip - 0.27), M["tunic"]),
            cyl(0.06, 0.07, 0.3, (x, 0.02, 0.17), M["fur"]),
            ball(0.11, (x, -0.1, 0.05), M["pink"], (0.9, 1.9, 0.45)),
        ], nm, (x, 0, hip))
    for side, nm in ((1, "ArmL"), (-1, "ArmR")):
        x = 0.37 * side
        p = [
            ball(0.095, (x, 0, sh), M["tunic"]),
            cyl(0.07, 0.085, 0.42, (x, 0, sh - 0.22), M["tunic"]),
            cyl(0.075, 0.075, 0.05, (x, 0, sh - 0.43), M["trim"]),
            cyl(0.04, 0.045, 0.1, (x, 0, sh - 0.5), M["fur"]),
            ball(0.075, (x, 0, sh - 0.58), M["pink"], (1, 1, 1.2)),
        ]
        if side == 1:   # scepter in the left hand
            p += [cyl(0.022, 0.022, 0.9, (x, -0.05, sh - 0.55), M["gold"], verts=8),
                  ball(0.07, (x, -0.05, sh - 0.08), M["gold"]),
                  ball(0.035, (x, -0.05, sh + 0.0), M["jewel"], seg=8, ring=6)]
        parts[nm] = join(p, nm, (x, 0, sh))
    b = [
        ball(0.36, (0, 0, 1.05), M["tunic"], (1, 0.9, 1.15)),
        cyl(0.3, 0.24, 0.3, (0, 0, 1.38), M["tunic"]),
        cyl(0.35, 0.35, 0.07, (0, 0, 0.95), M["black"]),
        rbox((0.11, 0.04, 0.09), (0, -0.33, 0.95), M["gold"], 0.01),
        cyl(0.17, 0.2, 0.08, (0, 0, 1.55), M["trim"]),
        rbox((0.05, 0.02, 0.5), (0, -0.315, 1.2), M["trim"], 0.006),
    ]
    for z in (1.08, 1.2, 1.32):
        b.append(ball(0.025, (0.06, -0.325 if z < 1.25 else -0.27, z), M["gold"], seg=10, ring=6))
    b.append(tail([(0, 0.3, 0.85), (0, 0.65, 0.45), (0, 1.0, 0.35), (0.15, 1.25, 0.6), (0.1, 1.3, 0.95)], 0.04, M["pink"]))
    # cape with ermine trim and three heads (a nod to the seven-headed king of the tale)
    b.append(open_front(cyl(0.55, 0.3, 1.22, (0, 0.1, 0.95), M["cape"], verts=28), -0.12))
    b.append(open_front(cyl(0.57, 0.57, 0.09, (0, 0.1, 0.35), M["ermine"], verts=28), -0.12))
    b.append(ball(0.3, (0, 0.02, 1.58), M["ermine"], (1.3, 1.1, 0.35)))
    for k in range(10):
        a = k / 10 * math.tau
        if math.sin(a) > -0.2:
            b.append(ball(0.025, (math.cos(a) * 0.575, 0.1 + math.sin(a) * 0.575, 0.35), M["black"], seg=8, ring=6))
    b.append(cyl(0.12, 0.12, 0.12, (0, 0, 1.66), M["fur"]))
    b += head(M, 0, 1.98, 0.98, True, True)
    for side in (1, -1):
        b.append(cyl(0.08, 0.09, 0.32, (0.3 * side, 0.06, 1.68), M["fur"], rot=(0, 0.75 * side, 0)))
        b += head(M, 0.5 * side, 1.84, 0.64, True, True)
    parts["Body"] = join(b, "Body", (0, 0, 0))
    tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    for path in (os.path.join(ROOT, "snowfight3d", "models", "mouse_king.glb"), os.path.join(ROOT, "exports", "mouse_king.glb")):
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    print(f"EXPORTED mouse_king: ~{tris} triangles")
    parts["ArmR"].rotation_euler.x = math.radians(-30)
    parts["LegL"].rotation_euler.x = math.radians(15)
    parts["LegR"].rotation_euler.x = math.radians(-15)
    render("mouse_king", target_h=2.1)


# v41: the soldiers lose every hat, bag, weapon and badge — plain mice that differ only in build, fur and uniform colour
# (the game recolours them); facial features (moustache, brows, freckles) and the grenadier's belly stay
PLAIN_KEEP = ("moustache", "brows", "freckles", "belly")
for _v, _V in VARIANTS.items():
    if _V.get("boss") or _v == "general": continue
    _V["hat"] = ""
    _V["extras"] = tuple(e for e in _V["extras"] if e in PLAIN_KEEP)
    _V["plain"] = True

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
todo = [a for a in args if a != "--"] or list(VARIANTS)
for v in todo:
    build_mouse(v)
