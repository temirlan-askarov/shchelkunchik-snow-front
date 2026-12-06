"""Snow arena map "Шахтёрский двор" for the snowball game (v2: full winter district).
Yard: brick buildings, floodlight masts, snow boulder walls (same layout as the game's colliders), Christmas tree.
Outside: cleared roads with plough berms, snowed-in cars, birches and spruces, street lamps, playground,
bus stop, heating main (теплотрасса), a ring of distant panel blocks with lit windows, terrikons and a mine headframe.
Blender coords: X right, Y forward (game Z = -Y), Z up. Arena is 60 x 40 m.
Usage: ./blender.sh scripts/arena.py"""
import sys, os, math, random
sys.path.append(os.path.dirname(__file__))
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from common import reset, ROOT

random.seed(11)
np.random.seed(11)
reset()
C = bpy.context
scene = C.scene


# ---------------------------------------------------------------- procedural textures (numpy, tileable)
def value_noise(size, cells, rng):
    g = rng.random((cells, cells))
    t = np.arange(size) * cells / size
    i0 = np.floor(t).astype(int); f = t - i0; f = f * f * (3 - 2 * f); i1 = (i0 + 1) % cells
    a = g[np.ix_(i0, i0)]; b = g[np.ix_(i0, i1)]; c = g[np.ix_(i1, i0)]; d = g[np.ix_(i1, i1)]
    fy, fx = f[:, None], f[None, :]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(size, seed, octaves=((4, .5), (8, .25), (16, .13), (32, .07), (64, .05))):
    rng = np.random.default_rng(seed)
    return sum(value_noise(size, c, rng) * w for c, w in octaves) / sum(w for _, w in octaves)


def np_image(name, rgb, non_color=False):
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    if non_color: img.colorspace_settings.name = "Non-Color"
    px = np.ones((h, w, 4), np.float32); px[..., :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(px.ravel()); img.pack()
    return img


def normal_from_height(hgt, strength):
    dx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) * strength
    dy = (np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)) * strength
    n = np.dstack((-dx, -dy, np.ones_like(hgt))); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def snow_textures(name, seed, tint, var, bump, tracks=0.0):
    S = 512
    h = fbm(S, seed)
    fine = fbm(S, seed + 1, ((64, .6), (128, .4)))
    col = np.ones((S, S, 3)) * np.array(tint)
    col *= (1 - var + var * 2 * h)[..., None]
    if tracks:  # trampled / packed snow: darker blotches and footprints
        blot = np.clip((fbm(S, seed + 2, ((6, .6), (12, .4))) - .45) * 3, 0, 1)
        col *= (1 - tracks * blot)[..., None]
        rng = np.random.default_rng(seed + 3)
        yy, xx = np.mgrid[0:S, 0:S]
        for _ in range(140):
            cx, cy, a = rng.integers(0, S), rng.integers(0, S), rng.random() * math.pi
            dx, dy = (xx - cx + S // 2) % S - S // 2, (yy - cy + S // 2) % S - S // 2
            u, v = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
            col[(u / 9) ** 2 + (v / 4.5) ** 2 < 1] *= 0.9
    hgt = h * 0.7 + fine * 0.3
    return np_image(name + "Col", col), np_image(name + "Nrm", normal_from_height(hgt, bump), True)


def window_textures(name, S=512, cells=8, lit_p=0.3, wall=(0.55, 0.53, 0.5)):
    rng = np.random.default_rng(5)
    col = np.ones((S, S, 3)) * np.array(wall) * (0.92 + 0.08 * fbm(S, 9))[..., None]
    emi = np.zeros((S, S, 3)); c = S // cells
    for r in range(cells):
        col[r * c:r * c + 2] *= 0.8                                      # panel seams
        for k in range(cells):
            y0, x0 = r * c + int(c * .3), k * c + int(c * .28)
            y1, x1 = r * c + int(c * .82), k * c + int(c * .72)
            if rng.random() < lit_p:
                w = np.array((1.0, 0.72, 0.38)) if rng.random() < .7 else np.array((0.9, 0.85, 0.7))
                col[y0:y1, x0:x1] = w; emi[y0:y1, x0:x1] = w
            else:
                col[y0:y1, x0:x1] = (0.06, 0.08, 0.12)
            col[y0 - 3:y0, x0 - 2:x1 + 2] = (0.92, 0.94, 0.98)          # snow on the sill above
    return np_image(name + "Col", col), np_image(name + "Emit", emi)


# ---------------------------------------------------------------- materials
def pmat(name, rgb, rough=0.7, metal=0.0, emit=None, strength=0.0, image=None, normal=None, emit_img=None, nstrength=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = strength
    if image:
        tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = image
        nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    if normal:
        tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = normal
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = nstrength
        nt.links.new(tex.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if emit_img:
        tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = emit_img
        nt.links.new(tex.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = strength or 1.0
    return m


def brick_image(name, base, mortar, size=512, cols=8, rows=24):
    rng = np.random.default_rng(len(name))
    bw, bh = size / cols, size / rows
    y, x = np.mgrid[0:size, 0:size].astype(float)
    r = (y // bh).astype(int); xs = (x + np.where(r % 2, bw / 2, 0)) % size; c = (xs // bw).astype(int)
    tint = rng.uniform(0.82, 1.12, (rows + 1, cols + 1))[r, c] * rng.uniform(0.95, 1.05, (size, size))
    col = np.array(base)[None, None] * tint[..., None]
    mortar_mask = ((y - r * bh) < 2.2) | ((xs - c * bw) < 2.2)
    col[mortar_mask] = mortar
    col[: int(bh * 2)] = col[: int(bh * 2)] * 0.6 + 0.35   # a bit of frost on top rows of each tile
    return np_image(name, col)


snowC, snowN = snow_textures("Snow", 1, (0.88, 0.92, 0.99), 0.05, 6.0)
tramC, tramN = snow_textures("SnowTrampled", 4, (0.83, 0.87, 0.95), 0.06, 9.0, tracks=0.12)
roadC, roadN = snow_textures("SnowRoad", 7, (0.8, 0.83, 0.88), 0.06, 4.0, tracks=0.13)
panC, panE = window_textures("Panel")

MAT = dict(
    snow=pmat("Snow", (1, 1, 1), 0.85, image=snowC, normal=snowN, nstrength=0.6),
    tramp=pmat("SnowTrampled", (1, 1, 1), 0.9, image=tramC, normal=tramN, nstrength=0.8),
    road=pmat("SnowRoad", (1, 1, 1), 0.7, image=roadC, normal=roadN, nstrength=0.6),
    snowB=pmat("SnowBoulder", (1, 1, 1), 0.75, image=snowC, normal=snowN, nstrength=1.0),
    ice=pmat("Ice", (0.72, 0.88, 1.0), 0.08, 0.0, emit=(0.3, 0.55, 0.8), strength=0.25),
    brick=pmat("Brick", (1, 1, 1), 0.85, image=brick_image("BrickTex", (0.36, 0.12, 0.08), (0.55, 0.53, 0.5))),
    brick2=pmat("Brick2", (1, 1, 1), 0.85, image=brick_image("BrickTex2", (0.45, 0.2, 0.12), (0.5, 0.48, 0.46))),
    panel=pmat("PanelBlock", (1, 1, 1), 0.9, image=panC, emit_img=panE, strength=1.6),
    concrete=pmat("Concrete", (0.42, 0.42, 0.44), 0.9),
    frame=pmat("Frame", (0.78, 0.78, 0.74), 0.6),
    glass=pmat("Glass", (0.03, 0.05, 0.09), 0.08, 0.2),
    lit=pmat("WindowLit", (0.9, 0.7, 0.4), 0.4, emit=(1.0, 0.72, 0.38), strength=1.6),
    door=pmat("Door", (0.2, 0.1, 0.05), 0.6),
    metal=pmat("Metal", (0.18, 0.19, 0.21), 0.45, 0.8),
    foil=pmat("PipeFoil", (0.62, 0.64, 0.66), 0.45, 0.7),
    lamp=pmat("LampPanel", (1, 0.97, 0.88), 0.3, emit=(1.0, 0.96, 0.85), strength=12.0),
    street=pmat("StreetLamp", (1, 0.85, 0.6), 0.3, emit=(1.0, 0.7, 0.35), strength=8.0),
    needles=pmat("Needles", (0.04, 0.22, 0.09), 0.8),
    pine=pmat("PineNeedles", (0.03, 0.16, 0.08), 0.85),
    birch=pmat("BirchBark", (0.86, 0.85, 0.8), 0.8),
    twig=pmat("Twigs", (0.12, 0.09, 0.08), 0.9),
    wood=pmat("Wood", (0.25, 0.14, 0.07), 0.9),
    gold=pmat("StarGold", (1, 0.75, 0.2), 0.3, 1.0, emit=(1, 0.65, 0.15), strength=4.0),
    heap=pmat("Terrikon", (0.07, 0.065, 0.08), 1.0),
    sign=pmat("SignRed", (1, 0.1, 0.08), 0.5, emit=(1, 0.08, 0.05), strength=8.0),
    coal=pmat("Coal", (0.02, 0.02, 0.02), 0.5),
    carrot=pmat("Carrot", (1.0, 0.35, 0.05), 0.6),
    scarf=pmat("Scarf", (0.7, 0.05, 0.08), 0.8),
    tire=pmat("Tire", (0.03, 0.03, 0.03), 0.9),
    play_r=pmat("PlayRed", (0.75, 0.08, 0.06), 0.5),
    play_y=pmat("PlayYellow", (0.95, 0.7, 0.05), 0.5),
    play_b=pmat("PlayBlue", (0.08, 0.3, 0.75), 0.5),
    green=pmat("ContainerGreen", (0.1, 0.3, 0.15), 0.7, 0.3),
)
BULBS = [pmat(f"Bulb{i}", c, 0.3, emit=c, strength=2.0) for i, c in enumerate(
    [(1, 0.15, 0.25), (1, 0.8, 0.2), (0.2, 0.6, 1), (0.6, 0.3, 1), (0.3, 1, 0.5)])]
GIFTS = [pmat("GiftRed", (0.7, 0.03, 0.06), 0.5), pmat("GiftBlue", (0.05, 0.15, 0.6), 0.5), pmat("GiftGreen", (0.05, 0.4, 0.15), 0.5)]
CARS = [pmat(f"Car{i}", c, 0.35, 0.5) for i, c in enumerate(
    [(0.6, 0.05, 0.05), (0.1, 0.2, 0.5), (0.8, 0.8, 0.78), (0.15, 0.35, 0.2), (0.5, 0.45, 0.1), (0.1, 0.1, 0.12)])]


# ---------------------------------------------------------------- mesh builder
class MB:
    """Collects many primitives into one mesh object (fast: bmesh, no operators)."""
    def __init__(self, name):
        self.bm = bmesh.new(); self.mats = []; self.name = name

    def _mat(self, verts, m):
        if m not in self.mats: self.mats.append(m)
        idx = self.mats.index(m)
        for f in {f for v in verts for f in v.link_faces}: f.material_index = idx

    def box(self, c, size, m, rz=0.0, rx=0.0, ry=0.0):
        M = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Diagonal((*size, 1))
        self._mat(bmesh.ops.create_cube(self.bm, size=1.0, matrix=M)["verts"], m)

    def cone(self, M, r1, r2, depth, m, seg=12):
        self._mat(bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth, matrix=M)["verts"], m)

    def cyl(self, c, r1, r2, h, m, seg=12):
        self.cone(Matrix.Translation(c), r1, r2, h, m, seg)

    def rod(self, p1, p2, r, m, seg=6, r2=None):
        p1, p2 = Vector(p1), Vector(p2); d = p2 - p1
        M = Matrix.Translation((p1 + p2) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        self.cone(M, r, r if r2 is None else r2, d.length, m, seg)

    def lump(self, c, r, m, sub=2, jitter=0.16, squash=0.85, scale=(1, 1, 1), rz=0.0):
        """Irregular snow boulder / drift."""
        c = Vector(c); seed = Vector((random.uniform(0, 99), random.uniform(0, 99), random.uniform(0, 99)))
        M = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Diagonal((scale[0], scale[1], squash * scale[2], 1))
        vs = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r, matrix=M)["verts"]
        for v in vs:
            d = (v.co - c); n = d.normalized()
            v.co += n * r * jitter * noise.noise(d * 1.6 / r + seed)
            if v.co.z < c.z - r * 0.15 and v.co.z < 0.02: v.co.z = min(v.co.z, 0.02)
        self._mat(vs, m)

    def ball(self, c, r, m, sub=2):
        self._mat(bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r, matrix=Matrix.Translation(c))["verts"], m)

    def build(self, smooth=False, uv_scale=2.0, loc=(0, 0, 0), rotz=0.0):
        """Box-projected UVs in world space (so tiling textures line up between pieces)."""
        uv = self.bm.loops.layers.uv.new()
        W = Matrix.Translation(loc) @ Matrix.Rotation(rotz, 4, "Z")
        R = W.to_3x3()
        for f in self.bm.faces:
            n = R @ f.normal; ax = max(range(3), key=lambda i: abs(n[i]))
            for l in f.loops:
                co = W @ l.vert.co
                u, v = ((co.y, co.z) if ax == 0 else (co.x, co.z) if ax == 1 else (co.x, co.y))
                l[uv].uv = (u / uv_scale, v / uv_scale)
        me = bpy.data.meshes.new(self.name); self.bm.to_mesh(me); self.bm.free()
        for m in self.mats: me.materials.append(m)
        for p in me.polygons: p.use_smooth = smooth
        o = bpy.data.objects.new(self.name, me); C.collection.objects.link(o)
        o.location = loc; o.rotation_euler.z = rotz
        return o


# ---------------------------------------------------------------- layout
# buildings: name, centre, rotz, w, d, floors, brick
BUILDINGS = [("School", (0, 34), math.pi, 54, 12, 4, "brick"), ("HouseSouthW", (-22, -36), 0, 30, 11, 5, "brick2"),
             ("HouseSouthE", (23, -35), 0, 26, 11, 3, "brick"), ("HouseWest", (-46, 2), -math.pi / 2, 40, 12, 4, "brick2"),
             ("HouseEast", (46, -4), math.pi / 2, 34, 12, 5, "brick"), ("Garage", (44, 24), math.pi / 2 + 0.3, 12, 9, 1, "brick2")]
# roads: x1, y1, x2, y2, width  (ring road + driveways into the yard)
ROADS = [(-64, -52, 64, -52, 8), (-64, 50, 64, 50, 8), (-64, -52, -64, 50, 8), (64, -52, 64, 50, 8),
         (1.5, -52, 1.5, -26, 5), (-64, 26, -31, 26, 5), (64, 18, 52, 18, 5),
         (-64, -52, -140, -52, 9), (64, 50, 140, 50, 9)]
PLAYGROUND = (-52, -36)
MASTS = ((-35, -25), (35, -25), (35, 25), (-35, 25))


def seg_dist(px, py, x1, y1, x2, y2):
    dx, dy = x2 - x1, y2 - y1; L2 = dx * dx + dy * dy
    t = max(0, min(1, ((px - x1) * dx + (py - y1) * dy) / L2)) if L2 else 0
    return math.hypot(px - (x1 + t * dx), py - (y1 + t * dy))


def road_dist(x, y):
    return min(seg_dist(x, y, *r[:4]) - r[4] / 2 for r in ROADS)


def in_building(x, y, margin):
    for _, (cx, cy), rz, w, d, _, _ in BUILDINGS:
        lx = (x - cx) * math.cos(-rz) - (y - cy) * math.sin(-rz)
        ly = (x - cx) * math.sin(-rz) + (y - cy) * math.cos(-rz)
        if abs(lx) < w / 2 + margin and abs(ly) < d / 2 + margin: return True
    return False


def smooth(t): t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


def height(x, y):
    out = max(abs(x) - 31.5, abs(y) - 21.5)
    if out <= 0: return 0.03 * noise.noise(Vector((x * 0.4, y * 0.4, 1)))
    h = 0.15 * smooth(out / 3) + 1.0 * math.exp(-((out - 4.5) / 2.0) ** 2)
    h += 1.1 * max(0.0, noise.noise(Vector((x * 0.045, y * 0.045, 2.0)))) * smooth((out - 7) / 8)
    h += 0.06 * noise.noise(Vector((x * 0.5, y * 0.5, 3.0)))
    pg = math.hypot(x - PLAYGROUND[0] - 1, y - PLAYGROUND[1] - 2)
    if pg < 14: h = h * smooth((pg - 10) / 4) + 0.12 * (1 - smooth((pg - 10) / 4))
    rd = road_dist(x, y)
    if rd < 0: return 0.0
    if rd < 3.0: return h * smooth(rd / 3.0) + 0.6 * math.sin(math.pi * rd / 3.0) * (1 - 0.4 * smooth(rd / 3.0))  # plough berm
    return h


# ---------------------------------------------------------------- ground
def ground():
    S, N = 240, 160
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=N, y_subdivisions=N, size=S)
    g = C.object; g.name = "Ground"
    for v in g.data.vertices: v.co.z = height(v.co.x, v.co.y)
    g.data.materials.append(MAT["snow"]); g.data.materials.append(MAT["tramp"])
    uv = g.data.uv_layers.active.data
    for p in g.data.polygons:
        p.use_smooth = True
        c = p.center; p.material_index = 1 if (abs(c.x) < 31.6 and abs(c.y) < 21.6) else 0
        for li in p.loop_indices:
            co = g.data.vertices[g.data.loops[li].vertex_index].co; uv[li].uv = (co.x / 5.0, co.y / 5.0)
    # far terrain: rolling snowy steppe to the horizon (sunk below the detailed ground in the middle)
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=48, y_subdivisions=48, size=760)
    f = C.object; f.name = "FarTerrain"
    for v in f.data.vertices:
        r = max(abs(v.co.x), abs(v.co.y))
        v.co.z = -3.0 if r < 112 else (7 * max(0, noise.noise(Vector((v.co.x * 0.008, v.co.y * 0.008, 5)))) + 1.5 * noise.noise(Vector((v.co.x * .03, v.co.y * .03, 6)))) * smooth((r - 115) / 60) - 0.4
    f.data.materials.append(MAT["snow"])
    uv = f.data.uv_layers.active.data
    for p in f.data.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            co = f.data.vertices[f.data.loops[li].vertex_index].co; uv[li].uv = (co.x / 9.0, co.y / 9.0)
    return g


def roads():
    mb = MB("Roads")
    for x1, y1, x2, y2, w in ROADS:
        L = math.hypot(x2 - x1, y2 - y1); rz = math.atan2(y2 - y1, x2 - x1)
        mb.box(((x1 + x2) / 2, (y1 + y2) / 2, 0.02), (L + w, w, 0.06), MAT["road"], rz=rz)
    return mb.build(False, uv_scale=6.0)


# ---------------------------------------------------------------- buildings
def building(name, loc, rotz, w, d, floors, brick, door=True):
    mb = MB(name); h = floors * 3.2 + 1.0
    mb.box((0, 0, h / 2), (w, d, h), brick)
    mb.box((0, 0, 0.35), (w + 0.2, d + 0.2, 0.7), MAT["concrete"])                      # plinth
    for sx, sy, ln, rz in ((0, d / 2, w, 0), (0, -d / 2, w, 0), (w / 2, 0, d, math.pi / 2), (-w / 2, 0, d, math.pi / 2)):
        mb.box((sx, sy, h + 0.4), (ln + 0.3 if rz == 0 else ln, 0.3, 0.8), MAT["concrete"], rz=rz)  # parapet
        mb.box((sx, sy, h + 0.85), (ln + 0.4 if rz == 0 else ln + 0.1, 0.42, 0.12), MAT["snow"], rz=rz)  # snow on parapet
    mb.box((0, 0, h + 0.2), (w - 0.3, d - 0.3, 0.4), MAT["snow"])                         # snow on roof
    for k in range(max(1, int(w / 14))):                                                   # roof boxes
        mb.box((-w / 2 + 6 + k * 12, random.uniform(-d / 4, d / 4), h + 0.9), (2.2, 2.2, 1.6), MAT["concrete"])
        mb.box((-w / 2 + 6 + k * 12, 0, h + 1.8), (2.5, 2.5, 0.22), MAT["snow"])
    # icicles under the roof edge and snow drifts at the base, all four sides
    for sx, sy, ln, rz, sgn in ((0, d / 2, w, 0, 1), (0, -d / 2, w, 0, -1), (w / 2, 0, d, math.pi / 2, 1), (-w / 2, 0, d, math.pi / 2, -1)):
        along = Vector((math.cos(rz), math.sin(rz), 0)); out = Vector((-math.sin(rz), math.cos(rz), 0)) * (1 if rz == 0 else -1) * sgn
        t = -ln / 2 + 0.4
        while t < ln / 2 - 0.4:
            L = random.uniform(0.15, 0.95) if random.random() < 0.7 else random.uniform(0.05, 0.2)
            p = Vector((sx, sy, h - 0.05)) + along * t + out * 0.2
            mb.cone(Matrix.Translation(p - Vector((0, 0, L / 2))) @ Matrix.Rotation(math.pi, 4, "X"), 0.07, 0.0, L, MAT["ice"], seg=4)
            t += random.uniform(0.35, 0.9)
        t = -ln / 2 + 1.2
        while t < ln / 2 - 1.0:
            if not (door and sy < 0 and rz == 0 and abs(t) < 2.6):
                p = Vector((sx, sy, 0.15)) + along * t + out * 0.9
                mb.lump(p, 1.0, MAT["snow"], sub=1, jitter=0.18, squash=0.55, scale=(random.uniform(1.6, 2.6), 1.0, random.uniform(0.7, 1.1)), rz=rz)
            t += random.uniform(2.2, 3.6)
    # windows on all four facades; facade at -Y faces the arena (entrance there)
    def facade(length, cx, cy, rz, with_door):
        n = max(1, int((length - 2) / 3.2))
        for f in range(floors):
            z = 1.0 + 1.6 + f * 3.2
            for i in range(n):
                t = -length / 2 + length / n * (i + 0.5)
                if with_door and f == 0 and abs(t) < 2.0: continue
                lx, ly = (cx + t * math.cos(rz), cy + t * math.sin(rz))
                out = Vector((-math.sin(rz), math.cos(rz), 0)) * (1 if (cy > 0 or (cy == 0 and cx < 0)) else -1)
                base = Vector((lx, ly, z))
                mb.box(base + out * 0.04, (1.6, 0.12, 2.0), MAT["frame"], rz=rz)
                mb.box(base + out * 0.08, (1.3, 0.12, 1.7), MAT["lit"] if random.random() < 0.35 else MAT["glass"], rz=rz)
                mb.box(base + out * 0.14 + Vector((0, 0, -1.05)), (1.7, 0.25, 0.1), MAT["concrete"], rz=rz)
                mb.box(base + out * 0.15 + Vector((0, 0, -0.96)), (1.62, 0.24, 0.08), MAT["snow"], rz=rz)   # snow on sill
        if with_door:
            out = Vector((0, -1, 0)) if cy < 0 else Vector((0, 1, 0))
            mb.box(Vector((cx, cy, 1.95)) + out * 0.06, (2.2, 0.15, 2.5), MAT["door"])
            mb.box(Vector((cx, cy, 3.4)) + out * 0.9, (3.6, 1.8, 0.2), MAT["concrete"])
            mb.box(Vector((cx, cy, 3.6)) + out * 0.9, (3.7, 1.9, 0.2), MAT["snow"])
            for k in range(-4, 5):
                mb.cone(Matrix.Translation(Vector((cx + k * 0.4, cy, 3.1)) + out * 1.75) @ Matrix.Rotation(math.pi, 4, "X"), 0.05, 0, random.uniform(.2, .5), MAT["ice"], seg=4)
    facade(w, 0, -d / 2, 0, door)
    facade(w, 0, d / 2, 0, False)
    facade(d, w / 2, 0, math.pi / 2, False)
    facade(d, -w / 2, 0, math.pi / 2, False)
    o = mb.build(False, uv_scale=2.0, loc=loc, rotz=rotz)
    return o, h


# ---------------------------------------------------------------- floodlight masts
def flood_mast(i, x, y):
    mb = MB(f"FloodMast{i}"); H = 19
    legs = [(-1.4, -1.4), (1.4, -1.4), (1.4, 1.4), (-1.4, 1.4)]
    top = 0.45
    P = lambda k, z: Vector((legs[k][0] * (1 - (1 - top) * z / H), legs[k][1] * (1 - (1 - top) * z / H), z))
    for k in range(4):
        mb.rod(P(k, 0), P(k, H), 0.09, MAT["metal"])
    z = 0.0
    while z < H - 0.5:
        z2 = min(H, z + 2.4)
        for k in range(4):
            mb.rod(P(k, z), P((k + 1) % 4, z2), 0.035, MAT["metal"], 4)
            mb.rod(P(k, z2), P((k + 1) % 4, z2), 0.04, MAT["metal"], 4)
        z = z2
    mb.box((0, 0, H + 0.1), (2.4, 2.4, 0.2), MAT["metal"])
    mb.box((0, 0, H + 0.26), (2.5, 2.5, 0.12), MAT["snow"])
    tilt = math.radians(22)
    pc = Vector((0, -0.6, H + 1.9))
    R = Matrix.Rotation(tilt, 4, "X")
    mb.box(pc, (4.4, 0.4, 3.2), MAT["metal"], rx=tilt)
    mb.box(pc + (R @ Vector((0, 0.05, 1.66, 1))).to_3d(), (4.5, 0.55, 0.14), MAT["snow"], rx=tilt)
    for r in range(3):
        for c in range(4):
            off = Vector((-1.5 + c * 1.0, -0.22, -1.0 + r * 1.0))
            off = (R @ off.to_4d()).to_3d()
            mb.cone(Matrix.Translation(pc + off) @ R @ Matrix.Rotation(math.pi / 2, 4, "X"), 0.36, 0.36, 0.1, MAT["lamp"], seg=12)
    mb.rod((0, 0, H), pc + Vector((0, 0, -1.5)), 0.08, MAT["metal"])
    mb.lump((0, 0, 0.1), 1.6, MAT["snow"], sub=1, jitter=0.2, squash=0.4)
    o = mb.build(False, loc=(x, y, 0), rotz=math.atan2(-x, y))
    em = bpy.data.objects.new(f"FloodLamp{i}", None); C.collection.objects.link(em)
    em.parent = o; em.location = pc
    return o


# ---------------------------------------------------------------- snow walls & piles (game layout)
HALF = [(-22, -7, -22, -3), (-22, 3, -22, 7), (-15, -15, -11, -15), (-15, 15, -11, 15), (-13, -4.5, -10, -1.5),
        (-13, 4.5, -10, 1.5), (-6, -10.5, -4, -7.5), (-6, 10.5, -4, 7.5), (-18, -11, -18, -8), (-18, 11, -18, 8)]
SEGS = HALF + [(-a, b, -c, d) for a, b, c, d in HALF] + [(-1.6, -16, 1.6, -16), (-1.6, 16, 1.6, 16)]
PILES = [(-26, 0), (-16, -6), (-16, 6), (-7, -15.5), (-7, 15.5)]
PILES = PILES + [(-x, z) for x, z in PILES] + [(0, -9), (0, 9)]


def snow_walls():
    mb = MB("SnowWalls")
    for ax, az, bx, bz in SEGS:
        a = Vector((ax, -az, 0)); b = Vector((bx, -bz, 0)); L = (b - a).length; dirv = (b - a).normalized()
        n = max(3, round(L / 0.95) + 1)
        for i in range(n):
            p = a + dirv * (L * i / (n - 1))
            mb.lump(p + Vector((random.uniform(-.1, .1), random.uniform(-.1, .1), 0.5)), random.uniform(0.58, 0.72), MAT["snowB"])
        for i in range(n - 1):
            p = a + dirv * (L * (i + 0.5) / (n - 1))
            mb.lump(p + Vector((0, 0, 1.12)), random.uniform(0.45, 0.56), MAT["snowB"])
        # loose snow spilled at the foot of the wall
        mb.lump((a + b) / 2 + Vector((0, 0, 0.0)), L / 2 + 0.5, MAT["snow"], sub=1, jitter=0.1, squash=0.12, scale=(1, 0.45 / (L / 2 + 0.5) * 2.2, 1), rz=math.atan2(dirv.y, dirv.x))
    for x, y in ((-20, 13), (20, -13), (-8, 0.5), (8, -0.5), (-25, -14), (25, 14)):
        mb.lump((x, y, 0.7), random.uniform(1.0, 1.3), MAT["snowB"], jitter=0.2)
    def edge(p1, p2):
        a, b = Vector((*p1, 0)), Vector((*p2, 0)); L = (b - a).length; d = (b - a).normalized(); n = int(L / 1.25)
        nrm = Vector((d.y, -d.x, 0))
        out = nrm if nrm.dot(a) > 0 else -nrm
        for i in range(n + 1):
            p = a + d * (L * i / n)
            mb.lump(p + out * 0.2 + Vector((0, 0, 0.55)), random.uniform(0.7, 0.95), MAT["snowB"])
            mb.lump(p + out * 1.5 + Vector((0, 0, 0.75)), random.uniform(0.9, 1.2), MAT["snowB"], sub=1, jitter=0.12)
    X, Y = 31.2, 21.2
    edge((-X, -Y), (X, -Y)); edge((-X, Y), (X, Y)); edge((-X, -Y + 1.3), (-X, Y - 1.3)); edge((X, -Y + 1.3), (X, Y - 1.3))
    w = mb.build(True)
    pm = MB("SnowPiles")
    for x, z in PILES:
        pm.lump((x, -z, 0.05), 1.3, MAT["snow"], jitter=0.1, squash=0.5)
    return w, pm.build(True)


# ---------------------------------------------------------------- tree, snowmen
def xmas_tree():
    mb = MB("ChristmasTree")
    mb.cyl((0, 0, 0.6), 0.4, 0.3, 1.2, MAT["wood"])
    for r, h, z in ((2.4, 2.6, 2.0), (1.9, 2.3, 3.6), (1.35, 2.0, 5.0), (0.8, 1.6, 6.2)):
        mb.cyl((0, 0, z), r, 0.0, h, MAT["needles"], seg=14)
        mb.cyl((0, 0, z - h / 2 + 0.17), r * 1.03, r * 0.85, 0.34, MAT["snow"], seg=14)
        mb.cyl((0, 0, z + h * 0.18), r * 0.42, 0.0, h * 0.42, MAT["snow"], seg=14)
    for i in range(60):
        z = random.uniform(1.2, 6.6); r = (7.1 - z) * 0.37 + 0.12; a = i * 2.39
        mb.ball((math.cos(a) * r, math.sin(a) * r, z), 0.1, BULBS[i % 5], sub=1)
    mb.ball((0, 0, 7.35), 0.38, MAT["gold"], sub=1)
    for x, y, c in ((1.6, -1.2, 0), (-1.5, -1.4, 2), (0.4, 2.0, 4), (-1.2, 1.5, 1)):
        mb.box((x, y, 0.28), (0.6, 0.6, 0.56), GIFTS[c % 3]); mb.box((x, y, 0.28), (0.62, 0.12, 0.58), MAT["gold"])
        mb.box((x, y, 0.58), (0.64, 0.64, 0.06), MAT["snow"])
    mb.lump((0, 0, 0.05), 2.6, MAT["snow"], sub=1, jitter=0.15, squash=0.12)
    return mb.build(False)


def snowman(i, x, y, rz):
    mb = MB(f"Snowman{i}")
    for r, z in ((0.75, 0.6), (0.55, 1.6), (0.38, 2.35)):
        mb.ball((0, 0, z), r, MAT["snow"], sub=2)
    mb.cone(Matrix.Translation((0, -0.5, 2.35)) @ Matrix.Rotation(math.pi / 2, 4, "X"), 0.07, 0.0, 0.35, MAT["carrot"])
    for sx in (-0.13, 0.13): mb.ball((sx, -0.33, 2.47), 0.045, MAT["coal"], sub=1)
    for z in (1.75, 1.55, 1.35): mb.ball((0, -0.53, z), 0.05, MAT["coal"], sub=1)
    mb.cyl((0, 0, 2.05), 0.42, 0.42, 0.14, MAT["scarf"], seg=16)
    mb.cyl((0, 0, 2.75), 0.28, 0.25, 0.35, MAT["coal"], seg=14)
    for s in (-1, 1): mb.rod((s * 0.5, 0, 1.7), (s * 1.1, -0.1, 2.15), 0.03, MAT["twig"], 4)
    return mb.build(True, loc=(x, y, 0), rotz=rz)


# ---------------------------------------------------------------- outside the yard
def free_spot(x, y, margin=3.0):
    if abs(x) < 40 and abs(y) < 30: return False                   # arena + bank + masts
    if in_building(x, y, margin): return False
    if road_dist(x, y) < margin: return False
    if math.hypot(x - PLAYGROUND[0], y - PLAYGROUND[1]) < 9: return False
    return True


def pine(mb, x, y, s, seg=9, far=False):
    z0 = height(x, y) - 0.1
    if not far: mb.cyl((x, y, z0 + 0.6 * s), 0.22 * s, 0.16 * s, 1.2 * s, MAT["wood"], seg=6)
    tiers = 3 if far else (4 if s < 1.3 else 5)
    for k in range(tiers):
        r = (2.0 - k * 0.42) * s; hh = (2.9 - k * 0.3) * s; zc = z0 + (1.7 + k * 1.3) * s
        rot = Matrix.Rotation(random.uniform(0, 6.3), 4, "Z")
        mb.cone(Matrix.Translation((x, y, zc)) @ rot, r, 0.0, hh, MAT["pine"], seg)
        if far:
            if k == tiers - 1: mb.cone(Matrix.Translation((x, y, zc + hh * 0.3)) @ rot, r * 0.42, 0.0, hh * 0.42, MAT["snow"], seg)
            continue
        mb.cone(Matrix.Translation((x, y, zc + hh * 0.3)) @ rot, r * 0.43, 0.0, hh * 0.43, MAT["snow"], seg)   # snowy tip
        mb.cone(Matrix.Translation((x, y, zc - hh / 2 + 0.05 * s)) @ rot, r * 1.01, r * 0.88, 0.1 * s, MAT["snow"], seg)  # thin rim


def birch(mb, x, y, s):
    z0 = height(x, y) - 0.1; H = random.uniform(7, 10) * s
    lean = Vector((random.uniform(-.3, .3), random.uniform(-.3, .3), 0))
    top = Vector((x, y, z0 + H)) + lean
    mb.rod((x, y, z0), top, 0.16 * s, MAT["birch"], 7, r2=0.06 * s)
    for k in range(7):
        t = random.uniform(0.35, 0.9); base = Vector((x, y, z0)).lerp(top, t)
        a = random.uniform(0, math.tau); L = random.uniform(1.5, 3.0) * s * (1.2 - t)
        tip = base + Vector((math.cos(a) * L, math.sin(a) * L, L * random.uniform(0.6, 1.1)))
        mb.rod(base, tip, 0.05 * s, MAT["twig"], 4, r2=0.015)
        mb.rod(base + Vector((0, 0, 0.05)), tip + Vector((0, 0, 0.05)), 0.03 * s, MAT["snow"], 4, r2=0.01)
    mb.lump((x, y, z0 + 0.1), 0.9 * s, MAT["snow"], sub=1, jitter=0.2, squash=0.35)


def trees():
    mb = MB("Trees")
    placed = 0; tries = 0
    while placed < 110 and tries < 6000:
        tries += 1
        x, y = random.uniform(-110, 110), random.uniform(-100, 100)
        if not free_spot(x, y, 3.5): continue
        if random.random() < 0.55: pine(mb, x, y, random.uniform(0.9, 1.6))
        else: birch(mb, x, y, random.uniform(0.85, 1.2))
        placed += 1
    # rows of birches along the ring road
    for k in range(-5, 6):
        for xx, yy in ((k * 11 + 3, -58.5), (k * 11 - 2, 56.5)):
            if free_spot(xx, yy, 2.0): birch(mb, xx, yy, 1.0)
    far = MB("FarTrees")
    for _ in range(160):
        a = random.uniform(0, math.tau); r = random.uniform(115, 175)
        x, y = math.cos(a) * r * 1.1, math.sin(a) * r
        pine(far, x, y, random.uniform(1.2, 2.0), seg=5, far=True)
    print("trees", placed)
    return mb.build(False, uv_scale=3.0), far.build(False, uv_scale=3.0)


def car(mb, x, y, rz, m):
    z = 0.0
    W = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z")
    def B(c, s, mat, rx=0.0): mb.box((W @ Vector((*c, 1))).to_3d(), s, mat, rz=rz, rx=rx)
    B((0, 0, 0.62), (1.75, 4.1, 0.62), m)
    B((0, -0.25, 1.18), (1.55, 2.0, 0.55), MAT["glass"])
    B((0, -0.25, 1.48), (1.6, 2.05, 0.08), m)
    B((0, -0.25, 1.62), (1.68, 2.15, 0.24), MAT["snow"])                  # snow cap on roof
    B((0, 1.45, 0.98), (1.78, 1.2, 0.14), MAT["snow"])                    # hood
    B((0, -1.75, 0.98), (1.78, 0.6, 0.12), MAT["snow"])                   # trunk
    for sx in (-0.82, 0.82):
        for sy in (-1.3, 1.3):
            c = (W @ Vector((sx, sy, 0.33, 1))).to_3d()
            mb.cone(Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y"), 0.33, 0.33, 0.22, MAT["tire"], seg=10)
    mb.lump((W @ Vector((1.0, 0, 0.1, 1))).to_3d(), 1.0, MAT["snow"], sub=1, jitter=0.15, squash=0.4, scale=(0.6, 2.2, 1), rz=rz)


def street():
    mb = MB("Street")
    # parked cars along the ring road and driveways
    spots = [(k * 9 - 40, -49.2, math.pi / 2) for k in range(9)] + [(k * 9 - 30, 47.2, -math.pi / 2) for k in range(7)] + \
            [(-61.2, k * 9 - 30, 0) for k in range(6)] + [(61.2, k * 9 - 38, math.pi) for k in range(5)] + [(2.8, -38, 0), (2.8, -44, 0.05)]
    for x, y, rz in spots:
        if random.random() < 0.72 and not in_building(x, y, 0.5):
            car(mb, x + random.uniform(-.4, .4), y, rz + random.uniform(-.06, .06), random.choice(CARS))
    # street lamps along the ring road
    lamps = []
    for k in range(-6, 7):
        lamps += [(k * 10.5, -57.2, math.pi / 2), (k * 10.5, 55.2, -math.pi / 2)]
    for k in range(-4, 5):
        lamps += [(-69.2, k * 11, 0), (69.2, k * 11, math.pi)]
    for x, y, rz in lamps:
        z0 = height(x, y) - 0.2; d = Vector((math.cos(rz), math.sin(rz), 0))
        top = Vector((x, y, z0 + 7.5)); head = top + d * 1.6
        mb.rod((x, y, z0), top, 0.1, MAT["metal"], 6, r2=0.07)
        mb.rod(top - Vector((0, 0, 0.1)), head, 0.05, MAT["metal"], 5)
        mb.box(head - Vector((0, 0, 0.12)), (0.75, 0.38, 0.2), MAT["metal"], rz=rz + math.pi / 2)
        mb.box(head - Vector((0, 0, 0.24)), (0.6, 0.28, 0.05), MAT["street"], rz=rz + math.pi / 2)
        mb.box(head + Vector((0, 0, 0.03)), (0.8, 0.42, 0.1), MAT["snow"], rz=rz + math.pi / 2)
    # bus stop
    bx, by = 26, -57.6
    for sx in (-2.6, 2.6): mb.rod((bx + sx, by - 0.7, 0), (bx + sx, by - 0.7, 2.6), 0.06, MAT["metal"])
    mb.box((bx, by + 0.6, 1.3), (5.4, 0.08, 2.4), MAT["glass"])
    mb.box((bx, by, 2.7), (5.8, 1.9, 0.14), MAT["metal"]); mb.box((bx, by, 2.88), (5.9, 2.0, 0.22), MAT["snow"])
    mb.box((bx, by + 0.3, 0.5), (4.4, 0.45, 0.08), MAT["wood"]); mb.box((bx, by + 0.3, 0.56), (4.4, 0.47, 0.06), MAT["snow"])
    # garbage containers and benches
    for k in range(4):
        cx = -12 + k * 1.7
        mb.box((cx, -46.5, 0.65), (1.5, 1.1, 1.3), MAT["green"]); mb.box((cx, -46.5, 1.37), (1.55, 1.15, 0.16), MAT["snow"])
    for x, y, rz in ((-10, -26, 0), (10, -26.5, 0), (-30, 28.5, 0), (30, 28.7, 0), (-52, -27, 0.3)):
        for sx in (-0.7, 0.7): mb.box((x + sx * math.cos(rz), y + sx * math.sin(rz), 0.22), (0.08, 0.4, 0.44), MAT["metal"], rz=rz)
        mb.box((x, y, 0.47), (1.8, 0.45, 0.06), MAT["wood"], rz=rz); mb.box((x, y, 0.55), (1.82, 0.47, 0.1), MAT["snow"], rz=rz)
        mb.box((x, y + 0.24, 0.8), (1.8, 0.05, 0.3), MAT["wood"], rz=rz)
    return mb.build(False, uv_scale=2.0)


def playground():
    mb = MB("Playground"); px, py = PLAYGROUND
    # swings
    for sx in (-1.8, 1.8):
        mb.rod((px + sx, py - 1.0, 0), (px + sx, py, 2.6), 0.07, MAT["play_b"]); mb.rod((px + sx, py + 1.0, 0), (px + sx, py, 2.6), 0.07, MAT["play_b"])
    mb.rod((px - 1.9, py, 2.6), (px + 1.9, py, 2.6), 0.08, MAT["play_b"]); mb.box((px, py, 2.72), (3.8, 0.2, 0.1), MAT["snow"])
    for sx in (-0.8, 0.8):
        for k in (-0.25, 0.25): mb.rod((px + sx + k, py, 2.55), (px + sx + k, py, 0.6), 0.015, MAT["metal"], 4)
        mb.box((px + sx, py, 0.58), (0.6, 0.25, 0.05), MAT["play_r"]); mb.box((px + sx, py, 0.64), (0.6, 0.25, 0.06), MAT["snow"])
    # slide
    sx, sy = px + 6, py + 1
    mb.box((sx, sy, 1.6), (1.4, 1.4, 0.12), MAT["play_y"]); mb.box((sx, sy, 1.72), (1.45, 1.45, 0.12), MAT["snow"])
    for a in (-0.6, 0.6):
        for b in (-0.6, 0.6): mb.rod((sx + a, sy + b, 0), (sx + a, sy + b, 1.6), 0.05, MAT["play_y"], 5)
    mb.box((sx, sy - 2.2, 0.85), (0.9, 3.3, 0.08), MAT["play_r"], rx=-0.5); mb.box((sx, sy - 2.2, 0.95), (0.9, 3.3, 0.08), MAT["snow"], rx=-0.5)
    # carousel and sandbox
    mb.cyl((px - 5, py + 3, 0.35), 1.4, 1.4, 0.12, MAT["play_r"], seg=16); mb.cyl((px - 5, py + 3, 0.46), 1.42, 1.3, 0.12, MAT["snow"], seg=16)
    mb.rod((px - 5, py + 3, 0), (px - 5, py + 3, 1.2), 0.06, MAT["metal"])
    mb.box((px + 1, py + 5.5, 0.15), (3.2, 3.2, 0.3), MAT["wood"]); mb.lump((px + 1, py + 5.5, 0.2), 1.6, MAT["snow"], sub=1, jitter=0.1, squash=0.25)
    # low fence around
    for k in range(24):
        a = k / 24 * math.tau; mb.rod((px + 1 + math.cos(a) * 8.5, py + 2 + math.sin(a) * 7, 0), (px + 1 + math.cos(a) * 8.5, py + 2 + math.sin(a) * 7, 0.9), 0.04, MAT["metal"], 4)
    return mb.build(False)


def teplotrassa():
    """Above-ground heating main in foil insulation — very Karaganda."""
    mb = MB("Teplotrassa"); y0 = -66
    x = -150.0
    while x < 150:
        z = height(x, y0) + 1.2
        for dy in (0, 0.95):
            mb.rod((x, y0 + dy, z), (x + 6.2, y0 + dy, z), 0.36, MAT["foil"], 10)
            mb.box((x + 3.1, y0 + dy, z + 0.38), (6.2, 0.42, 0.14), MAT["snow"])
        mb.box((x, y0 + 0.47, z - 0.75), (0.4, 2.0, 0.3), MAT["concrete"]); mb.box((x, y0 + 0.47, z - 1.2), (0.3, 0.3, 1.0), MAT["concrete"])
        x += 6.2
    return mb.build(False, uv_scale=3.0)


def city():
    """Ring of distant 9- and 5-storey panel blocks with lit windows (textured, cheap)."""
    mb = MB("CityBlocks"); hf = Vector((-75, 110))
    for a_deg in range(0, 360, 14):
        a = math.radians(a_deg + random.uniform(-4, 4)); r = random.uniform(98, 128)
        x, y = math.cos(a) * r * 1.15, math.sin(a) * r
        if (Vector((x, y)) - hf).length < 28: continue
        w = random.choice((36, 48, 60)); d = 12; floors = random.choice((9, 9, 5, 12)); h = floors * 3.0
        rz = math.atan2(y, x) + math.pi / 2
        mb.box((x, y, h / 2 - 1), (w, d, h + 2), MAT["panel"], rz=rz)
        mb.box((x, y, h + 0.15), (w + 0.3, d + 0.3, 0.35), MAT["snow"], rz=rz)
    return mb.build(False, uv_scale=24.0)


def background():
    mb = MB("Terrikons")
    for x, y, s in ((-130, 190, 1.4), (-30, 220, 1.8), (95, 200, 1.3), (210, 80, 1.5), (-210, -60, 1.4), (60, -220, 1.6)):
        mb.cone(Matrix.Translation((x, y, 16 * s)), 30 * s, 0.0, 34 * s, MAT["heap"], seg=9)
        mb.cone(Matrix.Translation((x, y, 34 * s - 5.2 * s)), 10 * s, 0.0, 11.5 * s, MAT["snow"], seg=9)
        mb.cone(Matrix.Translation((x, y, 3 * s)), 31 * s, 26 * s, 6 * s, MAT["snow"], seg=9)
    hf = MB("MineHeadframe")
    for k in ((-2, -2), (2, -2), (2, 2), (-2, 2)):
        hf.rod((k[0] * 1.3, k[1] * 1.3, 0), (k[0] * 0.6, k[1] * 0.6, 26), 0.3, MAT["metal"], 6)
    for z in range(4, 26, 5):
        hf.box((0, 0, z), (4.6 - z * 0.1, 4.6 - z * 0.1, 0.35), MAT["metal"]); hf.box((0, 0, z + 0.25), (4.7 - z * 0.1, 4.7 - z * 0.1, 0.15), MAT["snow"])
    hf.cone(Matrix.Translation((0, 0, 27.5)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), 2.4, 2.4, 0.4, MAT["sign"], seg=20)
    hf.box((9, 0, 5), (14, 10, 10), MAT["brick2"]); hf.box((9, 0, 10.2), (14.4, 10.4, 0.4), MAT["snow"])  # hoist house
    hf.rod((9, 3, 10), (9, 3, 24), 0.9, MAT["brick"], 10); hf.rod((9, 3, 24), (9, 3, 24.6), 0.95, MAT["snow"], 10)  # chimney
    h = hf.build(False, loc=(-75, 110, 0))
    return mb.build(False), h


def rooftop_sign(text, x, y, z):
    font = bpy.data.fonts.load("/System/Library/Fonts/Supplemental/Arial Bold.ttf")
    cu = bpy.data.curves.new("Sign", "FONT"); cu.body = text; cu.font = font; cu.size = 2.6
    cu.align_x = "CENTER"; cu.extrude = 0.12
    o = bpy.data.objects.new("RoofSign", cu); C.collection.objects.link(o)
    o.location = (x, y, z); o.rotation_euler.x = math.pi / 2
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); C.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH"); o = C.object
    o.data.materials.append(MAT["sign"])
    mb = MB("SignFrame")
    for dx in (-9, -3, 3, 9): mb.rod((x + dx, y + 0.3, z - 2.2), (x + dx, y + 0.3, z + 0.6), 0.06, MAT["metal"], 6)
    mb.build(False)
    return o


# ---------------------------------------------------------------- assemble
ground()
roads()
h1 = 0
for name, (x, y), rz, w, d, fl, br in BUILDINGS:
    _, h = building(name, (x, y, 0), rz, w, d, fl, MAT[br], door=name != "Garage")
    if name == "School": h1 = h
rooftop_sign("ҚАРАҒАНДЫ", 0, 33, h1 + 2.0)
for i, (x, y) in enumerate(MASTS):
    flood_mast(i, x, y)
snow_walls()
xmas_tree()
snowman(0, -27, -16, 0.6); snowman(1, 27, 16, math.pi + 0.5); snowman(2, 6, -24.5, 0.1)
trees()
street()
playground()
teplotrassa()
city()
background()

tris = 0
for o in bpy.data.objects:
    if o.type != "MESH": continue
    t = sum(len(p.vertices) - 2 for p in o.data.polygons); tris += t
    print(f"  {o.name:16s} {t:7d}")
print(f"ARENA triangles ~{tris}")

# ---------------------------------------------------------------- export
os.makedirs(os.path.join(ROOT, "exports"), exist_ok=True)
glb = os.path.join(ROOT, "exports", "arena.glb")
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_apply=True, export_image_format="JPEG", export_jpeg_quality=88)
# Godot's JPEG loader rejects Blender's colour JPEGs (CICP metadata) -> PNG copy for the Godot project
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "godot_map", "models", "arena.glb"), export_format="GLB", export_apply=True, export_image_format="AUTO")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "exports", "arena.blend"))
print("EXPORTED", glb, os.path.getsize(glb) // 1024, "KB")

# ---------------------------------------------------------------- preview renders (overcast day)
if "--no-render" not in sys.argv:
    sc = scene
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.62, 0.75, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(55), 0, math.radians(-35)))
    C.object.data.energy = 2.2
    for name, loc, target, lens in (("arena_overview", (95, -125, 80), (0, -2, 0), 30),
                                    ("arena_ground", (-18, -18, 2.2), (10, 8, 2), 22),
                                    ("arena_street", (-48, -62, 2.4), (-20, -44, 3), 24),
                                    ("arena_playground", (-36, -48, 4), (-56, -32, 1), 24)):
        bpy.ops.object.camera_add(location=loc); cam = C.object; sc.camera = cam
        cam.data.lens = lens; cam.data.clip_end = 1200
        t = bpy.data.objects.new("T_" + name, None); t.location = target; sc.collection.objects.link(t)
        c = cam.constraints.new("TRACK_TO"); c.target = t
        sc.render.filepath = os.path.join(ROOT, "renders", name + ".png")
        bpy.ops.render.render(write_still=True)
