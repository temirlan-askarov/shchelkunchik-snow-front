"""Detailed Christmas tree for the middle of the yard: ./blender.sh scripts/xmas_tree.py -> godot_game/models/xmas_tree.glb
Tiers of individual drooping fir branches with snow on top, glass baubles, a spiral of warm lights, bead garlands,
an extruded glowing star, gifts with ribbons and bows, and a snow mound. Same footprint as the old tree (r ~2.6, h ~7.5).
INDOOR=1 -> xmas_tree_indoor.glb for the menu room: no snow anywhere, a velvet tree skirt instead of the snow mound."""
import sys, os, math, random; sys.path.append(os.path.dirname(__file__))
from common import *
from parts import cyl, ball, rbox, join, lathe, tube, sweep, ripple

random.seed(7)
INDOOR = os.environ.get("INDOOR") == "1"
reset()


def emis(name, rgb, strength=3.0):
    m = mat(name, rgb, 0.3)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Emission Color"].default_value = (*rgb, 1); b.inputs["Emission Strength"].default_value = strength
    return m


M = dict(
    bark=mat("TreeBark", (0.22, 0.13, 0.07), 0.9),
    nd=mat("Needles", (0.03, 0.17, 0.09), 0.8),
    nl=mat("NeedlesLight", (0.06, 0.26, 0.13), 0.75),
    snow=mat("Snow", (0.93, 0.96, 1.0), 0.8),
    gold=mat("TreeGold", (1.0, 0.7, 0.2), 0.22, 1.0),
    silver=mat("TreeSilver", (0.85, 0.87, 0.9), 0.18, 1.0),
    star=emis("TreeStar", (1.0, 0.78, 0.3), 4.0),
    bead=mat("TreeBeads", (0.95, 0.82, 0.45), 0.25, 1.0),
    bow=mat("TreeBow", (0.75, 0.04, 0.08), 0.5),
)
BAUBLES = [mat("BaubleRed", (0.75, 0.03, 0.06), 0.12, 0.6), mat("BaubleGold", (1.0, 0.68, 0.2), 0.15, 1.0),
           mat("BaubleBlue", (0.1, 0.3, 0.85), 0.12, 0.6), mat("BaubleSilver", (0.85, 0.88, 0.95), 0.1, 1.0)]
BULBS = [emis("BulbWarm", (1.0, 0.72, 0.35), 6.0), emis("BulbRed", (1.0, 0.2, 0.15), 5.0), emis("BulbGreen", (0.3, 1.0, 0.45), 5.0),
         emis("BulbBlue", (0.35, 0.55, 1.0), 5.0)]
GIFTS = [(mat("GiftRed", (0.7, 0.05, 0.08), 0.6), M["gold"]), (mat("GiftBlue", (0.08, 0.2, 0.6), 0.6), M["silver"]),
         (mat("GiftGreen", (0.05, 0.4, 0.18), 0.6), M["bow"]), (mat("GiftWhite", (0.92, 0.92, 0.9), 0.6), M["bow"])]

H = 7.0           # top of the needles
R0 = 2.55         # radius of the lowest tier
parts = []
# trunk + snow mound
parts.append(cyl(0.32, 0.2, 2.2, (0, 0, 1.1), M["bark"], verts=12))
if INDOOR:
    skirt = lathe([(0.0, 0.2), (0.5, 0.19), (1.8, 0.12), (2.9, 0.04), (3.1, 0.0)], (0, 0, 0), mat("Skirt", (0.45, 0.03, 0.05), 0.85), 40)
    ripple(skirt, 11, 0.07); parts.append(skirt)
    parts.append(tube([(math.cos(a / 40 * math.tau) * 3.0, math.sin(a / 40 * math.tau) * 3.0, 0.05) for a in range(40)], 0.05, M["gold"], 1, closed=True))
else:
    mound = lathe([(0.0, 0.32), (0.6, 0.3), (1.6, 0.22), (2.6, 0.1), (3.2, 0.0)], (0, 0, 0), M["snow"], 40)
    ripple(mound, 9, 0.06); parts.append(mound)

# tiers of drooping branches around a dark core
TIERS = 12
tips = []                                  # branch tips -> places for baubles / snow
for t in range(TIERS):
    u = t / (TIERS - 1)
    z = 1.25 + u * (H - 1.7)
    r = R0 * (1 - u) ** 0.95 + 0.25
    n = max(7, int(20 - u * 12))
    core = lathe([(r * 0.7, z - 0.6), (r * 0.3, z + 0.35), (0.0, z + 0.75)], (0, 0, 0), M["nd"], 16)
    parts.append(core)
    for k in range(n):
        a = (k + 0.5 * (t % 2)) / n * math.tau + random.uniform(-0.12, 0.12)
        L = r * random.uniform(0.9, 1.05)
        droop = 0.35 + 0.25 * (1 - u)
        ca, sa = math.cos(a), math.sin(a)
        p0 = (ca * 0.15, sa * 0.15, z + 0.1)
        p1 = (ca * L * 0.55, sa * L * 0.55, z + 0.05 - droop * 0.25)
        p2 = (ca * L, sa * L, z - droop)
        # needle mass: a flattened cone along the branch, serrated so it reads as many small twigs
        mid = ((p0[0] + p2[0]) / 2, (p0[1] + p2[1]) / 2, (p0[2] + p2[2]) / 2 + 0.03)
        ln = math.dist(p0, p2)
        tilt = math.atan2(p0[2] - p2[2], math.hypot(p2[0] - p0[0], p2[1] - p0[1]))
        br = cyl(0.42 * (0.55 + 0.45 * (1 - u)), 0.04, ln, (0, 0, 0), M["nd"] if k % 3 else M["nl"], verts=12)
        ripple(br, 6, 0.3)
        br.scale = (1.0, 0.5, 1.0)
        br.rotation_euler = (0, math.pi / 2 + tilt, a)
        br.location = mid
        parts.append(br)
        parts.append(tube([p0, p1, p2], 0.022, M["bark"], 1))
        # snow resting on the upper side of the branch
        sn = ball(0.2 * (0.6 + 0.4 * (1 - u)), (0, 0, 0), M["snow"], (1.6, 0.9, 0.38), seg=12, ring=6)
        sn.rotation_euler = (0, tilt * 0.8, a); sn.location = (ca * L * 0.62, sa * L * 0.62, z + 0.06 - droop * 0.45)
        if INDOOR: bpy.data.objects.remove(sn)
        else: parts.append(sn)
        tips.append((p2, a, u))
# top spike
parts.append(cyl(0.18, 0.0, 0.9, (0, 0, H + 0.2), M["nd"], verts=10))

# baubles on branch tips
random.shuffle(tips)
for i, (p, a, u) in enumerate(tips[:70]):
    r = 0.11 - 0.04 * u
    c = (p[0] * 0.96, p[1] * 0.96, p[2] - r - 0.03)
    parts.append(cyl(0.004, 0.004, 0.06, (c[0], c[1], c[2] + r + 0.02), M["silver"], verts=4))
    parts.append(cyl(r * 0.3, r * 0.3, 0.035, (c[0], c[1], c[2] + r * 0.92), M["gold"], verts=10))
    parts.append(ball(r, c, BAUBLES[i % 4], seg=14, ring=10))

# spiral of lights (a dark wire with glowing bulbs) and two bead garlands
def cone_r(z):
    u = (z - 1.25) / (H - 1.7)
    return R0 * max(0.0, 1 - u) ** 0.95 + 0.15


wire = []
for k in range(240):
    s = k / 239
    z = 1.0 + s * (H - 1.4)
    a = s * math.tau * 5.5
    rr = cone_r(z) * 0.86
    wire.append((math.cos(a) * rr, math.sin(a) * rr, z - 0.25))
parts.append(tube(wire, 0.01, mat("Wire", (0.02, 0.05, 0.02), 0.5), 1))
for k in range(0, 240, 3):
    p = wire[k]
    parts.append(ball(0.045, (p[0] * 1.01, p[1] * 1.01, p[2] - 0.03), BULBS[(k // 3) % 4], (1, 1, 1.3), seg=8, ring=6))
for g in range(2):
    pts = []
    for k in range(160):
        s = k / 159
        z = 1.6 + s * (H - 2.5)
        a = s * math.tau * 3.0 + math.pi * g + 0.6
        rr = cone_r(z) * 0.9
        sag = 0.12 * abs(math.sin(s * math.tau * 6))
        pts.append((math.cos(a) * rr, math.sin(a) * rr, z - 0.4 - sag))
    parts.append(tube(pts, 0.018, M["bead"], 1))

# star: extruded five-point star with a glowing core and a gold rim
star_z = H + 0.75
pts = []
for k in range(10):
    a = k / 10 * math.tau + math.pi / 2
    rr = 0.5 if k % 2 == 0 else 0.21
    pts.append((math.cos(a) * rr, 0.0, star_z + math.sin(a) * rr))
import bmesh
me = bpy.data.meshes.new("star"); bm = bmesh.new()
front = [bm.verts.new((x, -0.07, z)) for x, _, z in pts]; back = [bm.verts.new((x, 0.07, z)) for x, _, z in pts]
cf = bm.verts.new((0, -0.16, star_z)); cb = bm.verts.new((0, 0.16, star_z))
for i in range(10):
    j = (i + 1) % 10
    bm.faces.new((front[i], front[j], cf)); bm.faces.new((back[j], back[i], cb)); bm.faces.new((front[j], front[i], back[i], back[j]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
so = bpy.data.objects.new("star", me); bpy.context.collection.objects.link(so); so.data.materials.append(M["star"])
parts.append(so)
parts.append(tube(pts, 0.022, M["gold"], 1, closed=True))
parts.append(cyl(0.06, 0.09, 0.3, (0, 0, H + 0.2), M["gold"], verts=10))

# gifts with ribbons and bows
for i, (x, y, sx, sy, sz, rz) in enumerate(((1.7, -1.3, 0.62, 0.62, 0.55, 0.3), (-1.6, -1.5, 0.8, 0.5, 0.42, -0.4), (0.5, -2.2, 0.45, 0.45, 0.7, 0.1),
                                            (-1.3, 1.6, 0.7, 0.7, 0.6, 0.6), (1.9, 1.0, 0.5, 0.5, 0.36, -0.2), (-2.3, 0.2, 0.42, 0.55, 0.32, 0.9),
                                            (2.15, -0.35, 0.36, 0.36, 0.3, 0.5))):
    body, rib = GIFTS[i % 4]
    z = 0.2 + sz / 2
    g = [rbox((sx, sy, sz), (0, 0, z), body, 0.025), rbox((sx + 0.02, 0.09, sz + 0.02), (0, 0, z), rib, 0.01),
         rbox((0.09, sy + 0.02, sz + 0.02), (0, 0, z), rib, 0.01), rbox((sx + 0.03, sy + 0.03, 0.05), (0, 0, z + sz / 2 - 0.01), body, 0.02)]
    for s in (1, -1):
        lo = ball(0.1, (0, 0, 0), rib, (1.2, 0.45, 0.75), seg=12, ring=8); lo.rotation_euler = (0, -0.5 * s, 0); lo.location = (s * 0.09, 0, z + sz / 2 + 0.07); g.append(lo)
    g.append(ball(0.04, (0, 0, z + sz / 2 + 0.05), rib, seg=10, ring=6))
    if not INDOOR: g.append(ball(min(sx, sy) * 0.42, (0.05, 0.03, z + sz / 2 + 0.02), M["snow"], (1.4, 1.2, 0.3), seg=10, ring=6))
    go = join(g, f"Gift{i}", (0, 0, 0)); go.rotation_euler = (0, 0, rz); go.location = (x, y, 0)
    parts.append(go)

tree = join(parts, "XmasTree", (0, 0, 0))
tris = sum(len(p.vertices) - 2 for p in tree.data.polygons)
out = os.path.join(ROOT, "godot_game", "models", "xmas_tree_indoor.glb" if INDOOR else "xmas_tree.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True)
print("EXPORTED xmas tree", tris, "tris")
