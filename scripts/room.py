"""Cozy night living room for the main menu, at toy scale (the nutcracker is a toy, the room is huge around him):
./blender.sh scripts/room.py -> godot_game/models/room.glb
Origin = centre of the podium. Blender +Y = away from the camera (Godot -Z).
Objects: Room (static), Flames (animated by a shader in Godot), WindowView (night street shader in Godot).
Materials named Wallpaper / Parquet / Flame / WindowView are replaced by Godot shaders."""
import sys, os, math, random; sys.path.append(os.path.dirname(__file__))
import bpy, bmesh
from common import ROOT, reset, mat
from parts import cyl, ball, rbox, join, tube

random.seed(11)
reset()


def emis(name, rgb, strength=4.0):
    m = mat(name, rgb, 0.4)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Emission Color"].default_value = (*rgb, 1); b.inputs["Emission Strength"].default_value = strength
    return m


M = dict(
    wall=mat("Wallpaper", (0.08, 0.17, 0.13), 0.8),
    floor=mat("Parquet", (0.4, 0.22, 0.11), 0.4),
    hole=mat("Hole", (0.025, 0.018, 0.012), 0.95),
    trim=mat("WoodTrim", (0.2, 0.1, 0.05), 0.45),
    marble=mat("Marble", (0.78, 0.73, 0.66), 0.28),
    marble2=mat("MarbleDark", (0.42, 0.38, 0.34), 0.35),
    soot=mat("Soot", (0.05, 0.035, 0.03), 0.95),
    bark=mat("LogBark", (0.2, 0.11, 0.05), 0.9),
    ember=emis("Ember", (1.0, 0.32, 0.06), 6.0),
    flame=emis("Flame", (1.0, 0.55, 0.15), 8.0),
    frame=mat("WindowFrame", (0.86, 0.84, 0.79), 0.5),
    view=emis("WindowView", (0.08, 0.12, 0.3), 1.0),
    snow=mat("Snow", (0.93, 0.96, 1.0), 0.8),
    curtain=mat("Curtain", (0.36, 0.025, 0.045), 0.85),
    gold=mat("RoomGold", (1.0, 0.7, 0.25), 0.25, 1.0),
    needles=mat("Needles", (0.03, 0.17, 0.09), 0.8),
    red=mat("Stocking", (0.62, 0.04, 0.06), 0.8),
    fur=mat("Fur", (0.95, 0.94, 0.9), 0.95),
    wax=mat("Wax", (0.95, 0.9, 0.78), 0.6),
    candle=emis("CandleFlame", (1.0, 0.75, 0.35), 10.0),
    canvas=mat("Painting", (0.07, 0.09, 0.14), 0.7),
    rug_gold=mat("RugGold", (0.45, 0.3, 0.1), 0.9),
    rug_red=mat("RugRed", (0.16, 0.02, 0.025), 0.95),
    rug_navy=mat("RugNavy", (0.03, 0.04, 0.1), 0.95),
)
BULBS = [emis("BulbWarm", (1.0, 0.72, 0.35), 6.0), emis("BulbRed", (1.0, 0.2, 0.15), 5.0), emis("BulbGreen", (0.3, 1.0, 0.45), 5.0),
         emis("BulbBlue", (0.35, 0.55, 1.0), 5.0)]

WY = 6.0                       # back wall plane
HOLE_X0, HOLE_X1, HOLE_Z = -1.05, 0.45, 1.2      # mouse hole: straight sides up to HOLE_Z, then a semicircle
HOLE_C, HOLE_R = (HOLE_X0 + HOLE_X1) / 2, (HOLE_X1 - HOLE_X0) / 2
WIN_X0, WIN_X1, WIN_Z0, WIN_Z1 = 1.2, 4.0, 1.5, 5.8
FX = -3.4                      # fireplace centre
parts = []


def poly(points, m, name="poly"):
    """One flat face from a list of 3D points."""
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    vs = [bm.verts.new(p) for p in points]
    bm.faces.new(vs); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.data.materials.append(m)
    return o


def wall_rect(x0, x1, z0, z1, y=WY):
    return poly([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], M["wall"], "wall")


# ---------------------------------------------------------------- back wall with a mouse hole and a window opening
parts += [wall_rect(-12, HOLE_X0, 0, 9), wall_rect(HOLE_X0, HOLE_X1, HOLE_Z + HOLE_R, 9),
          wall_rect(HOLE_X1, WIN_X0, 0, 9), wall_rect(WIN_X0, WIN_X1, 0, WIN_Z0), wall_rect(WIN_X0, WIN_X1, WIN_Z1, 9),
          wall_rect(WIN_X1, 12, 0, 9)]
arc = [(HOLE_C + math.cos(math.radians(a)) * HOLE_R, WY, HOLE_Z + math.sin(math.radians(a)) * HOLE_R) for a in range(180, 89, -10)]
parts.append(poly([(HOLE_X0, WY, HOLE_Z + HOLE_R)] + arc[::-1] + [(HOLE_X0, WY, HOLE_Z)][:0], M["wall"], "spL"))
arc2 = [(HOLE_C + math.cos(math.radians(a)) * HOLE_R, WY, HOLE_Z + math.sin(math.radians(a)) * HOLE_R) for a in range(0, 91, 10)]
parts.append(poly([(HOLE_X1, WY, HOLE_Z + HOLE_R)] + arc2, M["wall"], "spR"))
# side walls and floor
parts.append(poly([(-12, -12, 0), (-12, WY, 0), (-12, WY, 9), (-12, -12, 9)], M["wall"], "wallL"))
parts.append(poly([(12, WY, 0), (12, -12, 0), (12, -12, 9), (12, WY, 9)], M["wall"], "wallR"))
parts.append(poly([(-12, -12, 0), (12, -12, 0), (12, WY, 0), (-12, WY, 0)], M["floor"], "floor"))

# mouse hole tunnel: dark recess the mice come out of
D = 2.2
parts.append(poly([(HOLE_X0, WY, 0), (HOLE_X0, WY + D, 0), (HOLE_X0, WY + D, HOLE_Z), (HOLE_X0, WY, HOLE_Z)], M["hole"]))
parts.append(poly([(HOLE_X1, WY + D, 0), (HOLE_X1, WY, 0), (HOLE_X1, WY, HOLE_Z), (HOLE_X1, WY + D, HOLE_Z)], M["hole"]))
parts.append(poly([(HOLE_X0, WY, 0.001), (HOLE_X1, WY, 0.001), (HOLE_X1, WY + D, 0.001), (HOLE_X0, WY + D, 0.001)], M["hole"]))
parts.append(poly([(HOLE_X0, WY + D, 0), (HOLE_X1, WY + D, 0), (HOLE_X1, WY + D, 2.2), (HOLE_X0, WY + D, 2.2)], M["hole"]))
for k in range(9):
    a0, a1 = math.radians(k * 20), math.radians((k + 1) * 20)
    p = lambda a, y: (HOLE_C + math.cos(a) * HOLE_R, y, HOLE_Z + math.sin(a) * HOLE_R)
    parts.append(poly([p(a0, WY), p(a1, WY), p(a1, WY + D), p(a0, WY + D)], M["hole"]))
parts.append(tube([(HOLE_C + math.cos(math.radians(a)) * (HOLE_R + 0.05), WY - 0.03, HOLE_Z + math.sin(math.radians(a)) * (HOLE_R + 0.05)) for a in range(0, 181, 10)],
                  0.06, M["trim"], 1))    # worn wooden lip around the hole

# baseboards and chair rail (broken by the hole / window)
for x0, x1 in ((-12, HOLE_X0), (HOLE_X1, 12)):
    parts.append(rbox((x1 - x0, 0.1, 0.38), ((x0 + x1) / 2, WY - 0.05, 0.19), M["trim"], 0.01))
for x0, x1 in ((-12, WIN_X0 - 0.15), (WIN_X1 + 0.15, 12)):
    parts.append(rbox((x1 - x0, 0.12, 0.12), ((x0 + x1) / 2, WY - 0.06, 2.3), M["trim"], 0.02))
for sx in (-1, 1):
    parts.append(rbox((0.1, 18, 0.38), (sx * 11.95, -3, 0.19), M["trim"], 0.01))
    parts.append(rbox((0.12, 18, 0.12), (sx * 11.94, -3, 2.3), M["trim"], 0.02))

# ---------------------------------------------------------------- fireplace
FY0, FY1 = 5.1, WY             # depth of the surround
OX0, OX1, OZ = FX - 1.35, FX + 1.35, 2.25      # opening
parts += [rbox((0.85, FY1 - FY0, OZ), (FX - 1.775, (FY0 + FY1) / 2, OZ / 2), M["marble"], 0.03),
          rbox((0.85, FY1 - FY0, OZ), (FX + 1.775, (FY0 + FY1) / 2, OZ / 2), M["marble"], 0.03),
          rbox((4.4, FY1 - FY0, 0.7), (FX, (FY0 + FY1) / 2, OZ + 0.35), M["marble"], 0.03),
          rbox((4.9, 1.2, 0.18), (FX, 5.45, 3.04), M["marble"], 0.04),
          rbox((5.2, 1.6, 0.12), (FX, 5.0, 0.06), M["marble2"], 0.02)]
for sx in (-1, 1):   # fluted pilasters
    for k in range(3):
        parts.append(cyl(0.05, 0.05, 1.9, (FX + sx * (1.775 + (k - 1) * 0.2), FY0 - 0.01, 1.1), M["marble"], verts=8))
parts.append(rbox((0.9, 0.08, 0.5), (FX, FY0 - 0.02, OZ + 0.35), M["gold"], 0.02))           # keystone plaque
# soot box inside
parts.append(poly([(OX0 + 0.25, WY - 0.05, 0.12), (OX1 - 0.25, WY - 0.05, 0.12), (OX1 - 0.25, WY - 0.05, OZ), (OX0 + 0.25, WY - 0.05, OZ)], M["soot"]))
parts.append(poly([(OX0, FY0, 0.12), (OX0 + 0.25, WY - 0.05, 0.12), (OX0 + 0.25, WY - 0.05, OZ), (OX0, FY0, OZ)], M["soot"]))
parts.append(poly([(OX1 - 0.25, WY - 0.05, 0.12), (OX1, FY0, 0.12), (OX1, FY0, OZ), (OX1 - 0.25, WY - 0.05, OZ)], M["soot"]))
parts.append(poly([(OX0, FY0, OZ), (OX1, FY0, OZ), (OX1, WY, OZ), (OX0, WY, OZ)], M["soot"]))
# logs, embers, andirons
for i, (dx, dz, rz) in enumerate(((-0.1, 0.3, 0.12), (0.15, 0.3, -0.1), (0.0, 0.58, 0.35))):
    lg = cyl(0.17, 0.17, 1.7, (0, 0, 0), M["bark"], verts=10, rot=(0, math.pi / 2, 0))
    lg.rotation_euler = (0, math.pi / 2, rz); lg.location = (FX + dx, 5.55 + i * 0.05, dz); parts.append(lg)
for k in range(14):
    parts.append(ball(random.uniform(0.06, 0.12), (FX + random.uniform(-0.8, 0.8), random.uniform(5.3, 5.8), 0.16), M["ember"], (1.3, 1, 0.6), seg=8, ring=5))
for sx in (-1, 1):
    parts.append(rbox((0.08, 0.9, 0.08), (FX + sx * 0.9, 5.45, 0.2), M["soot"], 0.01))
    parts.append(cyl(0.07, 0.04, 0.5, (FX + sx * 0.9, 5.0, 0.37), M["gold"], verts=10))
    parts.append(ball(0.09, (FX + sx * 0.9, 5.0, 0.66), M["gold"], seg=12, ring=8))
# flames (own object: Godot sways them)
flames = []
for k in range(9):
    h = random.uniform(0.7, 1.35); r = random.uniform(0.16, 0.26)
    f = cyl(r, 0.0, h, (FX + (k - 4) * 0.17 + random.uniform(-0.05, 0.05), 5.55 + random.uniform(-0.12, 0.12), 0.4 + h / 2), M["flame"], verts=8)
    flames.append(f)
# mantel: garland with bulbs, candles, stockings, painting
gpts = [(FX - 2.35 + t * 4.7, 4.88, 2.95 - 0.28 * math.sin(t * math.pi * 3) ** 2) for t in [i / 30 for i in range(31)]]
parts.append(tube(gpts, 0.13, M["needles"], 2))
for i in range(0, 31, 2):
    p = gpts[i]; parts.append(ball(0.06, (p[0], p[1] - 0.12, p[2] - 0.05), BULBS[(i // 2) % 4], (1, 1, 1.3), seg=8, ring=6))
for x, h in ((FX - 2.0, 0.7), (FX - 1.7, 0.5), (FX + 1.9, 0.6)):
    parts.append(cyl(0.1, 0.1, h, (x, 5.6, 3.13 + h / 2), M["wax"], verts=12))
    parts.append(cyl(0.13, 0.13, 0.05, (x, 5.6, 3.15), M["gold"], verts=12))
    parts.append(ball(0.06, (x, 5.6, 3.13 + h + 0.09), M["candle"], (1, 1, 1.8), seg=10, ring=6))
for x in (FX - 1.1, FX + 1.1):
    parts.append(tube([(x, 4.95, 2.85), (x, 4.95, 2.1)], 0.2, M["red"], 2))
    parts.append(ball(0.24, (x + 0.16, 4.95, 2.0), M["red"], (1.5, 0.85, 0.85), seg=14, ring=8))
    parts.append(cyl(0.25, 0.25, 0.26, (x, 4.95, 2.8), M["fur"], verts=14))
    parts.append(ball(0.09, (x + 0.38, 4.88, 2.0), M["fur"], seg=10, ring=6))
parts.append(rbox((2.4, 0.1, 2.0), (FX, WY - 0.06, 4.6), M["gold"], 0.04))
parts.append(rbox((2.1, 0.06, 1.7), (FX, WY - 0.1, 4.6), M["canvas"], 0.0))

# ---------------------------------------------------------------- window: reveals, frame, sill, curtains, outside view
DY = 0.5
parts.append(poly([(WIN_X0, WY, WIN_Z0), (WIN_X0, WY + DY, WIN_Z0), (WIN_X0, WY + DY, WIN_Z1), (WIN_X0, WY, WIN_Z1)], M["frame"]))
parts.append(poly([(WIN_X1, WY + DY, WIN_Z0), (WIN_X1, WY, WIN_Z0), (WIN_X1, WY, WIN_Z1), (WIN_X1, WY + DY, WIN_Z1)], M["frame"]))
parts.append(poly([(WIN_X0, WY, WIN_Z1), (WIN_X1, WY, WIN_Z1), (WIN_X1, WY + DY, WIN_Z1), (WIN_X0, WY + DY, WIN_Z1)], M["frame"]))
parts.append(rbox((WIN_X1 - WIN_X0 + 0.6, 0.75, 0.12), ((WIN_X0 + WIN_X1) / 2, WY + 0.1, WIN_Z0 - 0.04), M["frame"], 0.03))
FYW = WY + 0.35
for x in (WIN_X0 + 0.06, (WIN_X0 + WIN_X1) / 2, WIN_X1 - 0.06):
    parts.append(rbox((0.12, 0.12, WIN_Z1 - WIN_Z0), (x, FYW, (WIN_Z0 + WIN_Z1) / 2), M["frame"], 0.015))
for z in (WIN_Z0 + 0.06, 3.3, 4.6, WIN_Z1 - 0.06):
    parts.append(rbox((WIN_X1 - WIN_X0, 0.12, 0.1 if z not in (3.3, 4.6) else 0.07), ((WIN_X0 + WIN_X1) / 2, FYW, z), M["frame"], 0.015))
for k in range(9):   # snow piled on the outside ledge
    x = WIN_X0 + 0.15 + k * (WIN_X1 - WIN_X0 - 0.3) / 8
    parts.append(ball(random.uniform(0.15, 0.24), (x, FYW + 0.1, WIN_Z0 + 0.1), M["snow"], (1.4, 1, 0.55), seg=12, ring=6))
view = poly([(WIN_X0 - 0.6, WY + DY + 0.4, WIN_Z0 - 0.5), (WIN_X1 + 0.6, WY + DY + 0.4, WIN_Z0 - 0.5),
             (WIN_X1 + 0.6, WY + DY + 0.4, WIN_Z1 + 0.6), (WIN_X0 - 0.6, WY + DY + 0.4, WIN_Z1 + 0.6)], M["view"], "WindowView")
view.data.uv_layers.new(name="UVMap")
for li, loop in enumerate(view.data.loops):
    view.data.uv_layers[0].data[li].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][li]


def curtain(xa, xb, outer):
    """Heavy velvet drape from the ceiling, gathered by a gold tie-back at z=2.3 towards the 'outer' x."""
    me = bpy.data.meshes.new("curtain"); bm = bmesh.new()
    nx, nz = 28, 26
    rows = []
    for j in range(nz + 1):
        z = j / nz * 9.0
        g = 1.0 - 0.62 * math.exp(-((z - 2.3) / 1.0) ** 2) if z > 0.4 else 1.0 - 0.62 * math.exp(-((z - 2.3) / 1.0) ** 2)
        if z < 2.3: g = min(1.0, g + (2.3 - z) * 0.08)
        row = []
        for i in range(nx + 1):
            u = i / nx
            x = outer + (xa + u * (xb - xa) - outer) * g
            y = WY - 0.25 - 0.12 * math.sin(u * math.pi * 7) * (1.2 - 0.5 * g)
            row.append(bm.verts.new((x, y, z)))
        rows.append(row)
    for j in range(nz):
        for i in range(nx):
            bm.faces.new((rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]))
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("curtain", me); bpy.context.collection.objects.link(o); o.data.materials.append(M["curtain"])
    return o


parts.append(curtain(WIN_X0 - 0.9, WIN_X0 + 0.45, WIN_X0 - 0.9))
parts.append(curtain(WIN_X1 + 0.9, WIN_X1 - 0.45, WIN_X1 + 0.9))
for x in (WIN_X0 - 0.55, WIN_X1 + 0.55):
    parts.append(ball(0.2, (x, WY - 0.42, 2.3), M["gold"], (1.6, 0.8, 0.6), seg=14, ring=8))
    parts.append(tube([(x, WY - 0.45, 2.25), (x + 0.05, WY - 0.5, 1.8)], 0.04, M["gold"], 1))
    parts.append(ball(0.12, (x + 0.05, WY - 0.5, 1.7), M["gold"], (1, 1, 1.6), seg=10, ring=6))

# ---------------------------------------------------------------- rug under the podium
for (rx, ry, h, m) in ((2.7, 1.95, 0.016, M["rug_gold"]), (2.55, 1.8, 0.022, M["rug_red"]), (1.45, 1.0, 0.028, M["rug_navy"])):
    r = cyl(1.0, 1.0, h, (0, 0.4, h / 2), m, verts=72); r.scale = (rx, ry, 1); bpy.ops.object.transform_apply(scale=True); parts.append(r)
for s in (2.2, 1.55):
    parts.append(tube([(math.cos(a / 60 * math.tau) * s * 1.06, 0.4 + math.sin(a / 60 * math.tau) * s * 0.74, 0.026) for a in range(60)], 0.025, M["rug_gold"], 1, closed=True))
for k in range(40):   # fringe on the short ends
    a = math.pi + (k / 39 - 0.5) * 0.7 if k < 20 else (k - 20) / 19 * 0.7 - 0.35
    p = (math.cos(a) * 2.7, 0.4 + math.sin(a) * 1.95, 0.005)
    parts.append(rbox((0.18, 0.03, 0.01), (p[0] + math.cos(a) * 0.09, p[1], 0.006), M["rug_gold"], 0.0))

# ---------------------------------------------------------------- giant presents near the tree
for (x, y, sx, sy, sz, rz, body, rib) in ((2.1, 3.1, 1.3, 1.3, 1.1, 0.35, (0.06, 0.32, 0.16), M["red"]),
                                          (7.0, 1.6, 1.6, 1.3, 1.25, -0.3, (0.3, 0.08, 0.42), M["gold"])):
    bm_ = mat("Gift", body, 0.6)
    z = sz / 2
    g = [rbox((sx, sy, sz), (0, 0, z), bm_, 0.03), rbox((sx + 0.03, 0.18, sz + 0.03), (0, 0, z), rib, 0.01),
         rbox((0.18, sy + 0.03, sz + 0.03), (0, 0, z), rib, 0.01)]
    for s in (1, -1):
        lo = ball(0.24, (0, 0, 0), rib, (1.2, 0.45, 0.75), seg=12, ring=8); lo.rotation_euler = (0, -0.5 * s, 0); lo.location = (s * 0.2, 0, sz + 0.14); g.append(lo)
    g.append(ball(0.09, (0, 0, sz + 0.1), rib, seg=10, ring=6))
    go = join(g, "gift", (0, 0, 0)); go.rotation_euler = (0, 0, rz); go.location = (x, y, 0); parts.append(go)

room = join(parts, "Room", (0, 0, 0))
fl = join(flames, "Flames", (0, 0, 0))
tris = sum(len(p.vertices) - 2 for p in room.data.polygons)
out = os.path.join(ROOT, "godot_game", "models", "room.glb")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True)
print("EXPORTED room", tris, "tris")
