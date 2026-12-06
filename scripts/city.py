"""Story map "Разрушенный город": a fairy-tale Christmas town wrecked by the mouse army.
South gate (start) -> main street lined with gingerbread houses (some burnt / broken) -> the survivor's house ->
the central square (the game puts the big Christmas tree at the origin) -> the mouse-held castle to the north.
Writes godot_game/models/city.glb and godot_game/data/city_layout.json (game coordinates: x right, z = -blender y).
Usage: ./blender.sh scripts/city.py [--no-render]"""
import sys, os, math, random, json
sys.path.append(os.path.dirname(__file__))
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from common import reset, ROOT

random.seed(7)
np.random.seed(7)
reset()
C = bpy.context
scene = C.scene


# ---------------------------------------------------------------- procedural textures (same recipe as arena.py)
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
    if tracks:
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


def plaster_image(name, base, seed, soot=0.0):
    """Pastel plaster with soft stains; soot darkens the upper part (burnt houses)."""
    S = 256
    h = fbm(S, seed)
    col = np.ones((S, S, 3)) * np.array(base) * (0.9 + 0.16 * h)[..., None]
    if soot:
        s = np.clip((fbm(S, seed + 5, ((2, .5), (4, .3), (8, .2))) - 0.42) * 2.2 * soot, 0, 0.6)
        col *= (1 - s)[..., None]
    return np_image(name, col)


def stone_image(name, base, size=256, cols=4, rows=8):
    rng = np.random.default_rng(len(name) + 3)
    bw, bh = size / cols, size / rows
    y, x = np.mgrid[0:size, 0:size].astype(float)
    r = (y // bh).astype(int); xs = (x + np.where(r % 2, bw / 2, 0)) % size; c = (xs // bw).astype(int)
    tint = rng.uniform(0.85, 1.1, (rows + 1, cols + 1))[r, c] * (0.94 + 0.1 * fbm(size, 3))
    col = np.array(base)[None, None] * tint[..., None]
    col[((y - r * bh) < 2.5) | ((xs - c * bw) < 2.5)] = np.array(base) * 0.62
    return np_image(name, col)


def pmat(name, rgb, rough=0.7, metal=0.0, emit=None, strength=0.0, image=None, normal=None, nstrength=1.0):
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
    return m


snowC, snowN = snow_textures("CSnow", 1, (0.88, 0.92, 0.99), 0.05, 6.0)
tramC, tramN = snow_textures("CSnowTrampled", 4, (0.83, 0.87, 0.95), 0.06, 9.0, tracks=0.12)
roadC, roadN = snow_textures("CSnowRoad", 7, (0.8, 0.83, 0.88), 0.06, 4.0, tracks=0.13)

PASTEL = [(0.93, 0.62, 0.66), (0.62, 0.85, 0.76), (0.98, 0.86, 0.55), (0.62, 0.76, 0.95), (0.8, 0.68, 0.92), (0.98, 0.72, 0.5)]
WALLS = [pmat(f"Plaster{i}", (1, 1, 1), 0.85, image=plaster_image(f"PlasterTex{i}", c, 10 + i)) for i, c in enumerate(PASTEL)]
BURNT = [pmat(f"PlasterBurnt{i}", (1, 1, 1), 0.9, image=plaster_image(f"PlasterBurntTex{i}", c, 30 + i, soot=1.6)) for i, c in enumerate(PASTEL)]
ROOFS = [pmat("RoofRed", (0.55, 0.08, 0.07), 0.6), pmat("RoofTeal", (0.06, 0.38, 0.4), 0.55), pmat("RoofBrown", (0.3, 0.15, 0.08), 0.7),
         pmat("RoofBlue", (0.12, 0.2, 0.45), 0.55)]
MAT = dict(
    snow=pmat("Snow", (1, 1, 1), 0.85, image=snowC, normal=snowN, nstrength=0.6),
    tramp=pmat("SnowTrampled", (1, 1, 1), 0.9, image=tramC, normal=tramN, nstrength=0.8),
    road=pmat("SnowRoad", (1, 1, 1), 0.7, image=roadC, normal=roadN, nstrength=0.6),
    snowB=pmat("SnowBoulder", (1, 1, 1), 0.75, image=snowC, normal=snowN, nstrength=1.0),
    ice=pmat("Ice", (0.72, 0.88, 1.0), 0.08, 0.0, emit=(0.3, 0.55, 0.8), strength=0.25),
    timber=pmat("Timber", (0.22, 0.12, 0.06), 0.8),
    char=pmat("Charred", (0.035, 0.03, 0.03), 0.95),
    ember=pmat("Ember", (1.0, 0.35, 0.05), 0.6, emit=(1.0, 0.32, 0.04), strength=6.0),
    flame=pmat("Flame", (1.0, 0.6, 0.15), 0.5, emit=(1.0, 0.55, 0.12), strength=9.0),
    rice=pmat("RoomIce", (0.74, 0.88, 1.0), 0.06, emit=(0.3, 0.55, 0.9), strength=0.35),   # v35: the frozen room
    rsnow=pmat("RoomSnow", (0.9, 0.94, 1.0), 0.85),
    cflame=pmat("CandleFlame", (1.0, 0.6, 0.15), 0.5, emit=(1.0, 0.55, 0.12), strength=9.0),
    hflame=pmat("HearthFlame", (1.0, 0.6, 0.15), 0.5, emit=(1.0, 0.55, 0.12), strength=9.0),   # v33: lit by the player
    stone=pmat("StoneWall", (1, 1, 1), 0.85, image=stone_image("StoneTex", (0.78, 0.74, 0.72))),
    pinkstone=pmat("CastleStone", (1, 1, 1), 0.8, image=stone_image("CastleTex", (0.95, 0.78, 0.82), cols=3, rows=6)),
    castleW=pmat("CastleWhite", (0.95, 0.93, 0.92), 0.7),
    dome=pmat("DomeTeal", (0.1, 0.55, 0.55), 0.35, 0.3),
    gold=pmat("Gold", (1, 0.75, 0.25), 0.3, 1.0, emit=(1, 0.6, 0.15), strength=0.6),
    void=pmat("GateDark", (0.01, 0.01, 0.015), 1.0),
    glass=pmat("GlassDark", (0.03, 0.05, 0.09), 0.08, 0.2),
    lit=pmat("WindowLit", (0.9, 0.7, 0.4), 0.4, emit=(1.0, 0.68, 0.32), strength=1.8),
    frame=pmat("WinFrame", (0.96, 0.95, 0.9), 0.6),
    door=pmat("DoorWood", (0.32, 0.14, 0.06), 0.6),
    plank=pmat("Plank", (0.42, 0.3, 0.18), 0.85),
    metal=pmat("Iron", (0.12, 0.12, 0.14), 0.45, 0.8),
    lamp=pmat("StreetLamp", (1, 0.85, 0.6), 0.3, emit=(1.0, 0.7, 0.35), strength=8.0),
    lampoff=pmat("LampDead", (0.25, 0.27, 0.3), 0.2, 0.3),
    pine=pmat("PineNeedles", (0.03, 0.16, 0.08), 0.85),
    wood=pmat("Wood", (0.25, 0.14, 0.07), 0.9),
    banner=pmat("BannerMouse", (0.26, 0.1, 0.36), 0.8),
    cheese=pmat("CheeseYellow", (1.0, 0.78, 0.15), 0.6),
    garland=pmat("Garland", (0.25, 0.2, 0.16), 0.5, emit=(1.0, 0.75, 0.3), strength=0.0),
    canvas=pmat("Canvas", (0.75, 0.12, 0.12), 0.8),
    canvas2=pmat("Canvas2", (0.9, 0.88, 0.8), 0.8),
    hill=pmat("FarHill", (0.8, 0.84, 0.92), 0.9),
    cabin=pmat("CabinWall", (0.78, 0.58, 0.42), 0.9),
    floor=pmat("CabinFloor", (0.36, 0.22, 0.12), 0.8),
    paw=pmat("Pawprint", (0.6, 0.66, 0.8), 0.95),
    blanket=pmat("Blanket", (0.2, 0.34, 0.62), 0.9),
    book=pmat("Books", (0.5, 0.16, 0.12), 0.8),
    bulbR=pmat("CozyBulbR", (1.0, 0.3, 0.25), 0.4, emit=(1.0, 0.25, 0.2), strength=5.0),
    bulbY=pmat("CozyBulbY", (1.0, 0.8, 0.35), 0.4, emit=(1.0, 0.75, 0.3), strength=5.0),
    bulbG=pmat("CozyBulbG", (0.4, 1.0, 0.45), 0.4, emit=(0.3, 1.0, 0.4), strength=4.0),
    bulbB=pmat("CozyBulbB", (0.4, 0.6, 1.0), 0.4, emit=(0.35, 0.55, 1.0), strength=4.0),
    knit=pmat("KnitRed", (0.62, 0.1, 0.12), 0.95),
    knit2=pmat("KnitCream", (0.92, 0.86, 0.72), 0.95),
    velvet=pmat("ArmchairVelvet", (0.42, 0.12, 0.16), 0.75),
    jar=pmat("JarGlass", (0.55, 0.75, 0.7), 0.15, 0.0, emit=(0.2, 0.3, 0.25), strength=0.2),
    rust=pmat("RustDrum", (0.3, 0.15, 0.08), 0.75, 0.45),                  # v41: burn barrels
    gatewood=pmat("GateWood", (0.3, 0.17, 0.08), 0.8),
)
SHUTTERS = [ROOFS[0], ROOFS[1], ROOFS[3], MAT["door"]]
for i, c in enumerate([(1, 0.15, 0.25), (1, 0.8, 0.2), (0.2, 0.6, 1), (0.3, 1, 0.5)]):
    MAT[f"gb{i}"] = pmat(f"GarlandBulb{i}", (0.15, 0.15, 0.18), 0.3, emit=c, strength=0.0)


# ---------------------------------------------------------------- mesh builder (game coords in, blender out)
def P(x, z, h=0.0):
    return Vector((x, -z, h))


HIDDEN = [0]


class MB:
    def __init__(self, name):
        self.bm = bmesh.new(); self.mats = []; self.name = name

    def _mat(self, verts, m):
        if m not in self.mats: self.mats.append(m)
        idx = self.mats.index(m)
        for f in {f for v in verts for f in v.link_faces}: f.material_index = idx

    def box(self, c, size, m, rz=0.0, rx=0.0, ry=0.0):
        """c: blender Vector; size: (x, y, z) in blender axes"""
        M = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Diagonal((*size, 1))
        self._mat(bmesh.ops.create_cube(self.bm, size=1.0, matrix=M)["verts"], m)

    def gbox(self, x0, z0, x1, z1, h0, h1, m, rz=0.0):
        """axis-aligned box from game-space extents"""
        self.box(P((x0 + x1) / 2, (z0 + z1) / 2, (h0 + h1) / 2), (abs(x1 - x0), abs(z1 - z0), h1 - h0), m, rz=rz)

    def cone(self, M, r1, r2, depth, m, seg=12):
        self._mat(bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth, matrix=M)["verts"], m)

    def cyl(self, c, r1, r2, h, m, seg=12):
        self.cone(Matrix.Translation(c), r1, r2, h, m, seg)

    def rod(self, p1, p2, r, m, seg=6, r2=None):
        p1, p2 = Vector(p1), Vector(p2); d = p2 - p1
        M = Matrix.Translation((p1 + p2) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        self.cone(M, r, r if r2 is None else r2, d.length, m, seg)

    def lump(self, c, r, m, sub=2, jitter=0.16, squash=0.85, scale=(1, 1, 1), rz=0.0):
        c = Vector(c); seed = Vector((random.uniform(0, 99), random.uniform(0, 99), random.uniform(0, 99)))
        M = Matrix.Translation(c) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Diagonal((scale[0], scale[1], squash * scale[2], 1))
        vs = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r, matrix=M)["verts"]
        for v in vs:
            d = (v.co - c); n = d.normalized()
            v.co += n * r * jitter * noise.noise(d * 1.6 / r + seed)
            if v.co.z < 0.02: v.co.z = 0.02 if v.co.z > -0.5 else v.co.z
        self._mat(vs, m)

    def ball(self, c, r, m, sub=2, scale=(1, 1, 1)):
        M = Matrix.Translation(c) @ Matrix.Diagonal((*scale, 1))
        self._mat(bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r, matrix=M)["verts"], m)

    def prism(self, pts, x0, x1, m):
        """extrude a polygon given in (blender y, z) along blender x from x0 to x1 (gable ends)"""
        a = [self.bm.verts.new((x0, y, z)) for y, z in pts]
        b = [self.bm.verts.new((x1, y, z)) for y, z in pts]
        fs = [self.bm.faces.new(a[::-1]), self.bm.faces.new(b)]
        n = len(pts)
        for i in range(n):
            fs.append(self.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])))
        self._mat(a + b, m)

    def mark(self):
        for v in self.bm.verts: v.tag = True          # (bmesh may reuse freed slots, so indices are no guide)
        return 0

    def xform(self, start, M):
        """move every vertex created since mark() by M (rotated houses)"""
        new = [v for v in self.bm.verts if not v.tag]
        bmesh.ops.transform(self.bm, matrix=M, verts=new)
        for v in new: v.tag = True

    def build(self, smooth=False, uv_scale=2.0):
        # v33: faces that are entirely under the snow can never be seen (box bottoms, buried foundations)
        # and down-facing faces lying on the snow (the bottoms of every box)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        hc = {}
        def gh(v):
            k = v.index
            if k not in hc: hc[k] = height(v.co.x, -v.co.y)
            return hc[k]
        self.bm.verts.index_update()
        dead = [f for f in self.bm.faces if all(v.co.z < gh(v) - 0.12 for v in f.verts)
                or (f.normal.z < -0.9 and all(v.co.z < gh(v) + 0.03 for v in f.verts))]
        if dead:
            bmesh.ops.delete(self.bm, geom=dead, context="FACES")
            HIDDEN[0] += len(dead)
        uv = self.bm.loops.layers.uv.new()
        for f in self.bm.faces:
            n = f.normal; ax = max(range(3), key=lambda i: abs(n[i]))
            for l in f.loops:
                co = l.vert.co
                u, v = ((co.y, co.z) if ax == 0 else (co.x, co.z) if ax == 1 else (co.x, co.y))
                l[uv].uv = (u / uv_scale, v / uv_scale)
        me = bpy.data.meshes.new(self.name); self.bm.to_mesh(me); self.bm.free()
        for m in self.mats: me.materials.append(m)
        for p in me.polygons: p.use_smooth = smooth
        o = bpy.data.objects.new(self.name, me); C.collection.objects.link(o)
        return o


# ---------------------------------------------------------------- layout (game coordinates)
# The street zigzags from the broken south gate to the square: 5 legs, 4 turns (each turn is a new little scene).
#   L1 north from the gate, L2 east, L3 north past the survivor's house, L4 west, L5 north into the square.
LEGS = [(-22.0, 64.0, -10.0, 98.6),     # L1  x0, z0, x1, z1
        (-22.0, 64.0, 24.0, 76.0),      # L2
        (12.0, 40.0, 24.0, 76.0),       # L3
        (-6.5, 40.0, 24.0, 52.0),       # L4
        (-6.5, 17.0, 6.5, 52.0)]        # L5
ROAD = [(-22.0, 76.0, -10.0, 97.0), (-22.0, 64.0, 24.0, 76.0), (12.0, 52.0, 24.0, 64.0), (-6.5, 40.0, 24.0, 52.0), (-6.5, 19.0, 6.5, 40.0)]  # disjoint
SQUARE = (-19.0, -19.0, 19.0, 19.0)
ALLEY_W = (-29.0, -3.0, -19.0, 3.0)
ALLEY_E = (19.0, -3.0, 29.0, 3.0)
GATE = (-3.2, -24.0, 3.2, -19.0)
WALK = LEGS + [SQUARE, ALLEY_W, ALLEY_E, GATE]
LAYOUT = {"walk": [list(r) for r in WALK], "boxes": [], "colliders": [], "piles": [], "lamps": [], "fires": [], "walls": [],
          "start": [-11.1, 95.6], "survivor": [0.0, 0.0], "survivor_yaw": 0.0, "porch": [0.0, 0.0], "tree": [0.0, 0.0], "gate": [0.0, -21.5],
          "alleys": [[-27.0, 0.0], [27.0, 0.0]], "windows": [], "lamp_lights": [],
          "path": [[-16.0, 97.0], [-16.0, 70.0], [18.0, 70.0], [18.0, 46.0], [0.0, 46.0], [0.0, 17.0], [0.0, 0.0]],
          # mouse pickets: before the survivor / ambush while warming him / between him and the square
          "mice": [],
          "ambush": [],
          "mice2": []}
XF = [None]          # (cos, sin, tx, tz) while a rotated house is being built


def gx(x, z):
    if XF[0] is None: return x, z
    c, s, tx, tz = XF[0]
    return x * c - z * s + tx, x * s + z * c + tz


def add_box(x0, z0, x1, z1, h):
    x0, z0 = gx(x0, z0); x1, z1 = gx(x1, z1)
    LAYOUT["boxes"].append([round(min(x0, x1), 2), round(min(z0, z1), 2), round(max(x0, x1), 2), round(max(z0, z1), 2), round(h, 2)])


def add_col(x, z, r, h):
    x, z = gx(x, z)
    LAYOUT["colliders"].append([round(x, 2), round(z, 2), round(r, 2), round(h, 2)])


# ---------------------------------------------------------------- houses
def window(mb, x, z, h, face, along_x, state, trim=None):
    """face: +1/-1 outward normal sign; along_x: facade runs along x (normal along z) else along z (normal along x).
    trim: a shutter material -> painted shutters and a little flower box (intact homes only)"""
    n = Vector((0, -face, 0)) if along_x else Vector((face, 0, 0))
    c = P(x, z, h)
    if trim is not None and state in ("dark", "lit") and not along_x:
        for sd in (-1, 1):
            sc = c + n * 0.09 + Vector((0, sd * 0.86, 0))
            mb.box(sc, (0.06, 0.42, 1.5), trim)
            for yy in (-0.35, 0.0, 0.35): mb.box(sc + n * 0.035 + Vector((0, 0, yy)), (0.02, 0.34, 0.05), MAT["frame"])
        bc = c + n * 0.24 + Vector((0, 0, -0.9))
        mb.box(bc, (0.3, 1.3, 0.22), MAT["plank"])
        mb.box(bc + Vector((0, 0, 0.14)), (0.32, 1.32, 0.07), MAT["snow"])
        for k in range(4): mb.ball(bc + Vector((0.02, -0.45 + k * 0.3, 0.2)), 0.09, MAT["pine"], 1)
    sz = (1.1, 0.14, 1.4) if along_x else (0.14, 1.1, 1.4)
    mb.box(c + n * 0.04, (sz[0] + (0.22 if along_x else 0), sz[1] + (0 if along_x else 0.22), 1.62), MAT["frame"])
    mb.box(c + n * 0.08, sz, MAT["lit"] if state == "lit" else MAT["glass"])
    if along_x: mb.box(c + n * 0.1, (0.08, 0.12, 1.4), MAT["frame"]); mb.box(c + n * 0.1, (1.1, 0.12, 0.08), MAT["frame"])
    else: mb.box(c + n * 0.1, (0.12, 0.08, 1.4), MAT["frame"]); mb.box(c + n * 0.1, (0.12, 1.1, 0.08), MAT["frame"])
    mb.box(c + n * 0.18 + Vector((0, 0, -0.78)), (1.4, 0.3, 0.1) if along_x else (0.3, 1.4, 0.1), MAT["snow"])
    if state == "boarded":
        for s in (-1, 1):
            if along_x: mb.box(c + n * 0.2, (1.5, 0.05, 0.2), MAT["plank"], ry=s * 0.6)
            else: mb.box(c + n * 0.2, (0.05, 1.5, 0.2), MAT["plank"], rx=s * 0.6)
    if state == "lit":
        wx, wz = gx(x + (0 if along_x else face * 0.6), z + (face * 0.6 if along_x else 0))
        LAYOUT["windows"].append([round(wx, 2), round(wz, 2), round(h, 2)])


def house(mb, x0, z0, x1, z1, floors, pal, ruin, face_x, door=True, lit=False, name="", hollow=False):
    """Gingerbread town house: plaster walls, timber frame, steep gable facing the street (along x).
    face_x: the x of the street facade (houses sit on either side of the street). ruin: 0 intact, 1 burnt/broken roof, 2 shell."""
    w_x, d_z = abs(x1 - x0), abs(z1 - z0)
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    face = 1 if face_x > cx else -1          # outward normal of the street facade (+x or -x)
    if abs(face_x - cx) < 1e-3: face = 0
    H = floors * 3.0
    wall = BURNT[pal] if ruin else WALLS[pal]
    t = 0.35
    if hollow:
        cabin(mb, x0, z0, x1, z1, H, wall)
    elif ruin < 2:
        mb.gbox(x0, z0, x1, z1, 0, H, wall)
        add_box(x0, z0, x1, z1, H + (0 if ruin else d_z * 0.45))
    else:
        # shell: four jagged walls made of columns of random height
        cols = []
        for (ax, az, bx, bz) in ((x0, z0, x1, z0), (x1, z0, x1, z1), (x1, z1, x0, z1), (x0, z1, x0, z0)):
            L = math.hypot(bx - ax, bz - az); n = max(2, int(L / 0.9))
            for k in range(n):
                f0, f1 = k / n, (k + 1) / n
                hh = max(0.6, H * (0.35 + 0.6 * abs(noise.noise(Vector((ax + k * 0.37, az, 3.3))))) + random.uniform(-0.4, 0.4))
                px0, pz0 = ax + (bx - ax) * f0, az + (bz - az) * f0
                px1, pz1 = ax + (bx - ax) * f1, az + (bz - az) * f1
                if abs(px1 - px0) < 0.01: px0 -= t / 2; px1 += t / 2
                else: pz0 -= t / 2; pz1 += t / 2
                mb.gbox(px0, pz0, px1, pz1, 0, hh, wall)
                mb.gbox(px0, pz0, px1, pz1, hh, hh + 0.12, MAT["snow"])
        add_box(x0, z0, x1, z1, H * 0.6)
        for k in range(5):                                         # rubble inside
            mb.lump(P(cx + random.uniform(-w_x / 3, w_x / 3), cz + random.uniform(-d_z / 3, d_z / 3), 0.1), random.uniform(0.8, 1.4), MAT["snowB"], sub=1, jitter=0.3, squash=0.5)
        for k in range(3):                                         # charred beams sticking out
            a = P(cx + random.uniform(-w_x / 3, w_x / 3), cz + random.uniform(-d_z / 3, d_z / 3), 0.2)
            mb.rod(a, a + Vector((random.uniform(-1.5, 1.5), random.uniform(-1.5, 1.5), random.uniform(2.0, 3.5))), 0.12, MAT["char"], 5)
    # timber frame on the facades
    if ruin < 2:
        for f in range(floors):
            z = f * 3.0
            mb.gbox(x0 - 0.05, z0 - 0.05, x1 + 0.05, z1 + 0.05, z + 2.85, z + 3.0, MAT["timber"])
        for (xx, zz) in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)):
            mb.gbox(xx - 0.12, zz - 0.12, xx + 0.12, zz + 0.12, 0, H, MAT["timber"])
        if hollow:
            for (a0, b0, a1, b1) in ((x0 - 0.1, z0 - 0.1, x0 + 0.05, z1 + 0.1), (x0 - 0.1, z0 - 0.1, x1 + 0.1, z0 + 0.05), (x0 - 0.1, z1 - 0.05, x1 + 0.1, z1 + 0.1),
                                     (x1 - 0.05, z0 - 0.1, x1 + 0.1, cz - 0.8), (x1 - 0.05, cz + 0.8, x1 + 0.1, z1 + 0.1)):
                mb.gbox(a0, b0, a1, b1, 0, 0.5, MAT["stone"])
        else:
            mb.gbox(x0 - 0.1, z0 - 0.1, x1 + 0.1, z1 + 0.1, 0, 0.5, MAT["stone"])
    # roof: gable ridge along x so the triangle faces the street
    pitch_h = d_z * 0.55
    if ruin == 0 or ruin == 1:
        y0, y1 = -z0, -z1
        ym = (y0 + y1) / 2
        gable = [(y0, H), (y1, H), (ym, H + pitch_h)]
        mb.prism(gable, x0, x1, wall)
        for xx in (x0, x1):                                         # timber on gables
            mb.rod(Vector((xx, y0, H)), Vector((xx, ym, H + pitch_h)), 0.09, MAT["timber"], 4)
            mb.rod(Vector((xx, y1, H)), Vector((xx, ym, H + pitch_h)), 0.09, MAT["timber"], 4)
            mb.rod(Vector((xx, ym, H)), Vector((xx, ym, H + pitch_h)), 0.07, MAT["timber"], 4)
        if ruin == 0:                                               # white barge boards and a downspout
            for xx in (x0 - 0.06, x1 + 0.06):
                for yy in (y0, y1):
                    mb.rod(Vector((xx, yy + (0.35 if yy > ym else -0.35), H - 0.18)), Vector((xx, ym, H + pitch_h + 0.12)), 0.07, MAT["frame"], 4)
            mb.rod(Vector((x1 + 0.12, y0 + 0.15 if y0 < y1 else y0 - 0.15, 0.1)), Vector((x1 + 0.12, y0 + 0.15 if y0 < y1 else y0 - 0.15, H)), 0.06, MAT["metal"], 5)
        slope = math.atan2(pitch_h, d_z / 2); L = math.hypot(pitch_h, d_z / 2) + 0.5
        roof = ROOFS[(pal + 1) % len(ROOFS)]
        for side in (-1, 1):
            if ruin == 1 and side == 1:                             # broken: rafters only, half of the slab
                for k in range(int(w_x / 1.0) + 1):
                    xx = x0 + 0.3 + k * (w_x - 0.6) / max(1, int(w_x / 1.0))
                    mb.rod(Vector((xx, ym, H + pitch_h)), Vector((xx, ym + side * d_z / 2, H)), 0.08, MAT["char"], 4)
                cy = ym + side * d_z / 4
                mb.box(Vector((x0 + w_x * 0.2, cy, H + pitch_h / 2 + 0.15)), (w_x * 0.4, L, 0.18), roof, rx=-side * slope)
                continue
            cy = ym + side * d_z / 4
            mb.box(Vector((cx, cy, H + pitch_h / 2 + 0.15)), (w_x + 0.7, L, 0.2), roof, rx=-side * slope)
            mb.box(Vector((cx, cy, H + pitch_h / 2 + 0.3)), (w_x + 0.75, L * 0.96, 0.14), MAT["snow"], rx=-side * slope)
            for k in range(int(w_x / 0.45)):                        # icicles on the eaves
                xx = x0 - 0.3 + k * 0.45 + random.uniform(-0.1, 0.1); Li = random.uniform(0.15, 0.7)
                mb.cone(Matrix.Translation(Vector((xx, ym + side * (d_z / 2 + 0.2), H - Li / 2))) @ Matrix.Rotation(math.pi, 4, "X"), 0.06, 0.0, Li, MAT["ice"], seg=4)
        # chimney
        chx = cx + random.uniform(-w_x / 4, w_x / 4); chy = ym + d_z * 0.2
        mb.box(Vector((chx, chy, H + pitch_h * 0.8)), (0.7, 0.7, pitch_h * 0.9), MAT["stone"])
        mb.box(Vector((chx, chy, H + pitch_h * 1.25 + 0.05)), (0.8, 0.8, 0.12), MAT["snow"])
    # windows and door on the street facade (and on the square facades)
    if face != 0 and ruin < 2:
        fx = face_x
        n_w = max(1, int(d_z / 2.6))
        for f in range(floors):
            for i in range(n_w):
                zz = z0 + d_z / n_w * (i + 0.5) if z1 > z0 else z1 + d_z / n_w * (i + 0.5)
                zz = min(z0, z1) + d_z / n_w * (i + 0.5)
                if door and f == 0 and abs(zz - cz) < 1.3: continue
                st = "lit" if lit else ("boarded" if (ruin and random.random() < 0.4) else ("broken" if ruin else ("boarded" if random.random() < 0.25 else "dark")))
                window(mb, fx, zz, 1.7 + f * 3.0, face, False, st, SHUTTERS[pal % len(SHUTTERS)] if ruin == 0 else None)
            # gable window
        mb.box(P(fx + face * 0.04, cz, H + pitch_h * 0.45) if ruin < 2 else P(fx, cz, 1), (0.14, 0.9, 0.9), MAT["lit"] if lit else MAT["glass"])
        if door and hollow:                  # the door stands open, swung inwards
            mb.box(P(fx + 0.1, cz - 0.86 - 0.62, 1.15), (0.08, 1.2, 2.3), MAT["door"])     # v32: swung outwards, nothing in the way
        if door and not hollow:
            mb.box(P(fx + face * 0.06, cz, 1.15), (0.16, 1.3, 2.3), MAT["door"])
            mb.ball(P(fx + face * 0.16, cz + 0.42, 1.1), 0.05, MAT["gold"], 1)                      # knob
            if ruin == 0 and random.random() < 0.6:                                              # a wreath
                for k in range(10):
                    a = k * math.tau / 10
                    mb.ball(P(fx + face * 0.18, cz + math.cos(a) * 0.3, 1.65 + math.sin(a) * 0.3), 0.1, MAT["pine"], 1)
                mb.box(P(fx + face * 0.22, cz, 1.38), (0.06, 0.2, 0.14), MAT["canvas"])
            elif ruin == 0:
                mb.box(P(fx + face * 0.16, cz, 2.0), (0.04, 0.34, 0.22), MAT["frame"])              # house number plate
        if door:
            mb.box(P(fx + face * 0.1, cz, 2.38), (0.2, 1.6, 0.16), MAT["timber"])
            mb.box(P(fx + face * 0.55, cz, 2.75), (1.1, 2.0, 0.12), ROOFS[pal % len(ROOFS)])        # little canopy
            mb.box(P(fx + face * 0.55, cz, 2.86), (1.15, 2.05, 0.1), MAT["snow"])
            mb.box(P(fx + face * 0.5, cz, 0.12), (1.0, 1.8, 0.24), MAT["stone"])                       # step
    # snow drifts along the walls
    for k in range(int(d_z / 2.5)):
        zz = min(z0, z1) + 1.0 + k * 2.5
        if hollow and abs(zz - cz) < 1.6: continue
        for xx in (x0, x1):
            mb.lump(P(xx + (0.4 if xx == max(x0, x1) else -0.4), zz, 0.1), 0.7, MAT["snow"], sub=1, jitter=0.2, squash=0.5, scale=(1.0, 1.8, 1.0))


def room_ice(mb, x0, z0, x1, z1, t, CH, fx0, fz):
    """v35: the room froze when the fire went out — icicles under the beams, along the walls and the mantel,
    snow drifts in the corners, snow on the mantel and ice crust on the floor (RoomIce / RoomSnow: they melt in the game)"""
    ice, sn = MAT["rice"], MAT["rsnow"]
    ix0, ix1, iz0, iz1 = x0 + t + 0.06, x1 - t - 0.06, z0 + t + 0.06, z1 - t - 0.06
    def icicle(x, z, top, lmin=0.1, lmax=0.42):
        L = random.uniform(lmin, lmax); r = random.uniform(0.022, 0.05)
        mb.cone(Matrix.Translation(P(x, z, top - L / 2)), 0.0, r, L, ice, 5)
    for k in range(5):                                     # under the ceiling beams
        xx = x0 + 0.9 + k * (x1 - x0 - 1.8) / 4
        zz = iz0 + 0.25
        while zz < iz1 - 0.2:
            icicle(xx + random.uniform(-.06, .06), zz, CH - 0.22); zz += random.uniform(0.3, 0.55)
    xx = ix0 + 0.2
    while xx < ix1 - 0.2:                                  # along the side walls, just under the ceiling
        icicle(xx, iz0 + 0.03, CH, 0.08, 0.32); icicle(xx + 0.15, iz1 - 0.03, CH, 0.08, 0.32); xx += random.uniform(0.3, 0.5)
    zz = iz0 + 0.2
    while zz < iz1 - 0.2:
        icicle(ix0 + 0.03, zz, CH, 0.08, 0.32); zz += random.uniform(0.3, 0.5)
    for k in range(9):                                     # the mantel edge
        icicle(fx0 + 1.12, fz - 1.3 + k * 0.32 + random.uniform(-.05, .05), 2.15, 0.08, 0.3)
    mb.gbox(fx0 + 0.66, fz - 1.36, fx0 + 1.14, fz + 1.36, 2.3, 2.35, sn)          # snow on the mantel
    for (cx_, cz_) in ((ix0 + 0.3, iz0 + 0.3), (ix0 + 0.3, iz1 - 0.3), (ix1 - 0.35, iz0 + 0.3), (ix1 - 0.35, iz1 - 0.3)):
        mb.lump(P(cx_, cz_, 0.02), 0.55, sn, sub=1, jitter=0.25, squash=0.32, scale=(1.2, 1.2, 1))
    for k in range(7):                                     # drifts along the walls
        side = k % 3
        if side == 0: px, pz = random.uniform(ix0 + 0.8, ix1 - 0.8), iz0 + 0.2
        elif side == 1: px, pz = random.uniform(ix0 + 0.8, ix1 - 0.8), iz1 - 0.2
        else: px, pz = ix0 + 0.2, random.uniform(iz0 + 0.8, iz1 - 0.8)
        mb.lump(P(px, pz, 0.02), random.uniform(0.28, 0.45), sn, sub=1, jitter=0.25, squash=0.28, scale=(1.4, 1.0, 1))
    for k in range(9):                                     # ice crust on the floor
        px, pz = random.uniform(ix0 + 0.5, ix1 - 0.5), random.uniform(iz0 + 0.5, iz1 - 0.5)
        w, d = random.uniform(0.4, 1.1), random.uniform(0.3, 0.8)
        mb.gbox(px - w / 2, pz - d / 2, px + w / 2, pz + d / 2, 0.056, 0.068, ice, rz=random.uniform(0, 3.1))


def cabin(mb, x0, z0, x1, z1, H, wall):
    """the survivor's house is hollow: thin walls, a door opening in the street facade (at x1, facing +x, centred on z),
    a ceiling at 3 m and a little room inside (local frame of place_house; layout entries go through gx)"""
    t = 0.3; DW = 0.8; cz = (z0 + z1) / 2
    lining = MAT["cabin"]
    for (a0, b0, a1, b1) in ((x0, z0, x0 + t, z1), (x0, z0, x1, z0 + t), (x0, z1 - t, x1, z1), (x1 - t, z0, x1, cz - DW), (x1 - t, cz + DW, x1, z1)):
        mb.gbox(a0, b0, a1, b1, 0, H, wall); add_box(a0, b0, a1, b1, H)
    mb.gbox(x1 - t, cz - DW, x1, cz + DW, 2.4, H, wall)                       # lintel
    # inside: wallpaper lining, plank floor, ceiling
    CH = 3.7                                                                   # v32: a taller, airier room
    mb.gbox(x0 + t, z0 + t, x0 + t + 0.03, z1 - t, 0, CH, lining)
    mb.gbox(x0 + t, z0 + t, x1 - t, z0 + t + 0.03, 0, CH, lining)
    mb.gbox(x0 + t, z1 - t - 0.03, x1 - t, z1 - t, 0, CH, lining)
    mb.gbox(x1 - t - 0.03, z0 + t, x1 - t, cz - DW, 0, CH, lining)
    mb.gbox(x1 - t - 0.03, cz + DW, x1 - t, z1 - t, 0, CH, lining)
    mb.gbox(x1 - t - 0.03, cz - DW, x1 - t, cz + DW, 2.4, CH, lining)
    mb.gbox(x0 + t, z0 + t, x1 - t, z1 - t, 0.0, 0.05, MAT["floor"])
    mb.gbox(x0, z0, x1, z1, CH, CH + 0.25, MAT["plank"])
    for k in range(5):                                                         # ceiling beams
        xx = x0 + 0.9 + k * (x1 - x0 - 1.8) / 4
        mb.gbox(xx - 0.1, z0 + t, xx + 0.1, z1 - t, CH - 0.22, CH, MAT["timber"])
    # fireplace on the back wall, the fire almost out
    fx0 = x0 + t; fz = cz + 1.2
    mb.gbox(fx0, fz - 1.2, fx0 + 0.9, fz + 1.2, 0, 2.15, MAT["stone"])
    mb.gbox(fx0 + 0.88, fz - 0.7, fx0 + 0.93, fz + 0.7, 0.12, 1.25, MAT["void"])
    mb.gbox(fx0, fz - 1.4, fx0 + 1.15, fz + 1.4, 2.15, 2.3, MAT["timber"])     # mantel
    mb.gbox(fx0, fz - 0.8, fx0 + 0.6, fz + 0.8, 2.3, CH, MAT["stone"])
    for k in range(3):
        mb.cone(Matrix.Translation(P(fx0 + 0.98 + random.uniform(-.05, .05), fz + random.uniform(-.35, .35), 0.32)), random.uniform(0.09, 0.14), 0.0, random.uniform(0.3, 0.5), MAT["hflame"], 6)
    for k in range(5):                                                         # v33: the fire is out until the player lights it
        zz = fz - 0.45 + k * 0.22
        mb.cone(Matrix.Translation(P(fx0 + 1.0, zz, 0.42)), 0.11 + 0.04 * (k % 2), 0.0, 0.5 + 0.25 * (k % 3), MAT["hflame"], 6)
    for k in range(4):
        mb.rod(P(fx0 + 0.95, fz - 0.45 + k * 0.3, 0.13), P(fx0 + 1.15, fz - 0.35 + k * 0.25, 0.16), 0.06, MAT["ember"] if k % 2 else MAT["char"], 5)
    for k in range(3):                                                         # candles on the mantel
        mb.cyl(P(fx0 + 0.6, fz - 0.9 + k * 0.9, 2.42), 0.04, 0.04, 0.24, MAT["canvas2"], 6)
        mb.cone(Matrix.Translation(P(fx0 + 0.6, fz - 0.9 + k * 0.9, 2.62)), 0.03, 0.0, 0.09, MAT["cflame"], 6)
    add_col(fx0 + 0.5, fz, 1.15, 2.3)
    hx, hz = gx(fx0 + 1.3, fz); LAYOUT["hearth"] = [round(hx, 2), round(hz, 2)]
    lx_, lz_ = gx(fx0 + 2.55, fz); LAYOUT["n2_lie"] = [round(lx_, 2), round(lz_, 2)]
    # (v34: n2_lie is on the rug in front of the hearth, not in it)
    _rs = random.getstate(); random.seed(35)               # (keeps the rest of the town's random layout as it was)
    room_ice(mb, x0, z0, x1, z1, t, CH, fx0, fz)
    random.setstate(_rs)
    # a rug in front of it
    mb.gbox(fx0 + 1.1, fz - 1.3, fx0 + 3.2, fz + 1.3, 0.05, 0.07, MAT["canvas"])
    # the old wardrobe against the side wall (the snowball sack is next to it)
    wx = x0 + 2.6
    mb.gbox(wx - 0.75, z0 + t, wx + 0.75, z0 + t + 0.7, 0, 2.3, MAT["wood"])
    mb.gbox(wx - 0.8, z0 + t, wx + 0.8, z0 + t + 0.75, 2.3, 2.42, MAT["timber"])
    mb.gbox(wx - 0.02, z0 + t + 0.7, wx + 0.02, z0 + t + 0.73, 0.15, 2.2, MAT["timber"])
    for sx in (-0.15, 0.15): mb.box(P(wx + sx, z0 + t + 0.76, 1.2), (0.05, 0.05, 0.05), MAT["gold"])
    add_col(wx, z0 + t + 0.35, 0.85, 2.4)
    kx, kz = gx(wx + 1.15, z0 + t + 0.45); LAYOUT["sack"] = [round(kx, 2), round(kz, 2)]
    ax_, az_ = gx(wx + 1.0, z0 + t + 1.5); LAYOUT["wardrobe_at"] = [round(ax_, 2), round(az_, 2)]
    # v32: no table in the walkway any more — a velvet armchair with a knitted plaid by the fire, a little side table
    ax0, az0 = fx0 + 2.35, fz + 2.0
    mb.gbox(ax0 - 0.45, az0 - 0.4, ax0 + 0.45, az0 + 0.4, 0.0, 0.45, MAT["velvet"])
    mb.gbox(ax0 - 0.45, az0 + 0.25, ax0 + 0.45, az0 + 0.42, 0.45, 1.25, MAT["velvet"])
    for sx in (-1, 1): mb.gbox(ax0 + sx * 0.45 - 0.09, az0 - 0.4, ax0 + sx * 0.45 + 0.09, az0 + 0.4, 0.45, 0.72, MAT["velvet"])
    mb.lump(P(ax0, az0 - 0.02, 0.52), 0.32, MAT["velvet"], sub=1, jitter=0.05, squash=0.35, scale=(1.3, 1.1, 1))
    mb.gbox(ax0 - 0.3, az0 + 0.18, ax0 + 0.36, az0 + 0.3, 0.55, 1.2, MAT["knit"])
    for k in range(4): mb.gbox(ax0 - 0.3, az0 + 0.17, ax0 + 0.36, az0 + 0.19, 0.62 + k * 0.16, 0.68 + k * 0.16, MAT["knit2"])
    add_col(ax0, az0, 0.6, 1.2)
    stx, stz = ax0 + 0.85, az0 + 0.25
    mb.cyl(P(stx, stz, 0.3), 0.05, 0.08, 0.6, MAT["wood"], 8)
    mb.cyl(P(stx, stz, 0.62), 0.3, 0.3, 0.04, MAT["plank"], 16)
    mb.ball(P(stx - 0.06, stz, 0.73), 0.09, MAT["canvas2"], 1, scale=(1, 1, 0.8))      # teapot
    mb.rod(P(stx + 0.02, stz, 0.74), P(stx + 0.13, stz, 0.8), 0.015, MAT["canvas2"], 4)
    mb.cyl(P(stx + 0.13, stz - 0.12, 0.68), 0.04, 0.035, 0.08, MAT["canvas"], 8)          # cup
    for k in range(3): mb.cyl(P(stx - 0.05 + k * 0.07, stz + 0.13, 0.65), 0.035, 0.035, 0.015, MAT["cheese"], 8)   # cookies
    for k in range(3):
        mb.lump(P(x1 - 0.6 - k * 0.45, cz + random.uniform(-0.4, 0.4), 0.02), 0.45 - k * 0.1, MAT["snow"], sub=1, jitter=0.25, squash=0.25)
    # ---- v24: a lived-in room
    ix0, ix1, iz0, iz1 = x0 + t + 0.03, x1 - t - 0.03, z0 + t + 0.03, z1 - t - 0.03
    # wainscoting (wood panels up to 1 m with a rail) and skirting
    for (a0, b0, a1, b1) in ((ix0, iz0, ix0 + 0.04, iz1), (ix0, iz0, ix1, iz0 + 0.04), (ix0, iz1 - 0.04, ix1, iz1),
                             (ix1 - 0.04, iz0, ix1, cz - DW), (ix1 - 0.04, cz + DW, ix1, iz1)):
        mb.gbox(a0, b0, a1, b1, 0.05, 1.0, MAT["wood"])
        ex = 0.03 if a1 - a0 < 0.1 else 0.0; ez = 0.03 if b1 - b0 < 0.1 else 0.0
        mb.gbox(a0 - ex, b0 - ez, a1 + ex, b1 + ez, 0.98, 1.06, MAT["timber"])
    # floorboards
    for k in range(int((ix1 - ix0) / 0.45)):
        xx = ix0 + 0.45 * (k + 1)
        mb.gbox(xx - 0.012, iz0, xx + 0.012, iz1, 0.05, 0.056, MAT["timber"])
    # the street-side windows seen from inside: dark night glass, frames, red curtains
    n_w = max(1, int(abs(z1 - z0) / 2.6))
    for i in range(n_w):
        wz = min(z0, z1) + abs(z1 - z0) / n_w * (i + 0.5)
        if abs(wz - cz) < 1.3: continue
        mb.gbox(ix1 - 0.06, wz - 0.62, ix1 - 0.02, wz + 0.62, 0.95, 2.45, MAT["frame"])
        mb.gbox(ix1 - 0.08, wz - 0.52, ix1 - 0.05, wz + 0.52, 1.05, 2.35, MAT["glass"])
        mb.gbox(ix1 - 0.1, wz - 0.03, ix1 - 0.07, wz + 0.03, 1.05, 2.35, MAT["frame"])
        mb.gbox(ix1 - 0.1, wz - 0.52, ix1 - 0.07, wz + 0.52, 1.67, 1.73, MAT["frame"])
        mb.gbox(ix1 - 0.22, wz - 0.6, ix1 - 0.06, wz + 0.6, 0.93, 1.0, MAT["plank"])          # sill
        for sd in (-1, 1):
            mb.gbox(ix1 - 0.2, wz + sd * 0.55 - 0.16, ix1 - 0.12, wz + sd * 0.55 + 0.16, 0.9, 2.55, MAT["canvas"])
        mb.gbox(ix1 - 0.22, wz - 0.85, ix1 - 0.16, wz + 0.85, 2.55, 2.6, MAT["metal"])
    # a bed against the back wall, left of the fireplace
    bx0, bx1, bz0, bz1 = ix0, ix0 + 1.0, iz0 + 0.1, iz0 + 2.1
    mb.gbox(bx0, bz0, bx1, bz1, 0.15, 0.45, MAT["wood"])
    mb.gbox(bx0 + 0.05, bz0 + 0.05, bx1 - 0.05, bz1 - 0.05, 0.45, 0.62, MAT["canvas2"])
    mb.gbox(bx0 + 0.04, bz0 + 0.55, bx1 - 0.02, bz1 - 0.02, 0.6, 0.7, MAT["blanket"])
    mb.lump(P(bx0 + 0.5, bz0 + 0.3, 0.68), 0.26, MAT["canvas2"], sub=1, jitter=0.1, squash=0.45, scale=(1.4, 0.8, 1))
    mb.gbox(bx0, bz0 - 0.06, bx1, bz0, 0.0, 1.15, MAT["wood"])                    # headboard
    mb.gbox(bx0, bz1, bx1, bz1 + 0.06, 0.0, 0.8, MAT["wood"])
    add_col((bx0 + bx1) / 2, (bz0 + bz1) / 2, 0.9, 0.7)
    # a clock above the bed and a painting on the side wall
    mb.cone(Matrix.Translation(P(ix0 + 0.05, (bz0 + bz1) / 2, 2.05)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), 0.28, 0.28, 0.06, MAT["frame"], 16)
    mb.cone(Matrix.Translation(P(ix0 + 0.09, (bz0 + bz1) / 2, 2.05)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), 0.23, 0.23, 0.03, MAT["canvas2"], 16)
    mb.box(P(ix0 + 0.12, (bz0 + bz1) / 2, 2.13), (0.02, 0.03, 0.18), MAT["metal"])
    mb.box(P(ix0 + 0.12, (bz0 + bz1) / 2 + 0.05, 2.04), (0.02, 0.12, 0.03), MAT["metal"])
    pz_ = iz1 - 0.04
    mb.gbox(ix0 + 1.6, pz_ - 0.05, ix0 + 2.8, pz_, 1.5, 2.35, MAT["gold"])
    mb.gbox(ix0 + 1.7, pz_ - 0.07, ix0 + 2.7, pz_ - 0.05, 1.6, 2.25, MAT["blanket"])
    mb.gbox(ix0 + 1.7, pz_ - 0.08, ix0 + 2.7, pz_ - 0.06, 1.6, 1.85, MAT["snow"])
    mb.cone(Matrix.Translation(P(ix0 + 2.2, pz_ - 0.08, 1.95)), 0.22, 0.0, 0.35, MAT["pine"], 4)
    # a wall shelf with jars and books above the table
    shx0, shx1 = x1 - 3.1, x1 - 1.4
    mb.gbox(shx0, iz1 - 0.3, shx1, iz1, 1.78, 1.83, MAT["plank"])
    mb.gbox(shx0, iz1 - 0.3, shx1, iz1, 2.28, 2.33, MAT["plank"])
    for k in range(4):
        mb.cyl(P(shx0 + 0.2 + k * 0.4, iz1 - 0.15, 1.94), 0.07, 0.07, 0.22, MAT["jar"], 8)
    for k in range(6):
        hh = random.uniform(0.2, 0.3)
        mb.gbox(shx0 + 0.15 + k * 0.1, iz1 - 0.26, shx0 + 0.23 + k * 0.1, iz1 - 0.04, 2.33, 2.33 + hh, MAT["book"] if k % 3 else MAT["blanket"])
    mb.gbox(shx1 - 0.5, iz1 - 0.26, shx1 - 0.1, iz1 - 0.04, 2.33, 2.36, MAT["canvas"])
    # firewood stack and fire tools by the fireplace
    for r_ in range(3):
        for k in range(4 - r_):
            yy = 0.12 + r_ * 0.2
            mb.rod(P(ix0 + 0.1, fz + 1.5 + 0.11 + k * 0.21 + r_ * 0.1, yy), P(ix0 + 0.75, fz + 1.5 + 0.11 + k * 0.21 + r_ * 0.1, yy), 0.1, MAT["plank"] if (k + r_) % 2 else MAT["timber"], 6)
    add_col(ix0 + 0.4, fz + 1.85, 0.45, 0.7)
    for k in range(3):
        tz_ = fz - 1.45 - k * 0.12
        mb.rod(P(ix0 + 0.95, tz_, 0.05), P(ix0 + 0.95, tz_ + 0.03, 0.85), 0.018, MAT["metal"], 4)
    mb.rod(P(ix0 + 0.95, fz - 1.6, 0.85), P(ix0 + 0.95, fz - 1.25, 0.85), 0.02, MAT["metal"], 4)
    # mantel garland and stockings
    for k in range(13):
        zz = fz - 1.3 + k * 2.6 / 12
        mb.ball(P(fx0 + 1.1, zz, 2.12 - 0.12 * math.sin(k / 12 * math.pi)), 0.08, MAT["pine"], 1)
        if k % 3 == 1: mb.ball(P(fx0 + 1.17, zz, 2.05 - 0.12 * math.sin(k / 12 * math.pi)), 0.045, MAT["gold"] if k % 2 else MAT["canvas"], 1)
    for k in range(2):
        sz_ = fz - 0.95 + k * 1.9
        mb.gbox(fx0 + 1.02, sz_ - 0.11, fx0 + 1.12, sz_ + 0.11, 1.62, 2.05, MAT["canvas"])
        mb.gbox(fx0 + 1.02, sz_ - 0.11, fx0 + 1.12, sz_ + 0.24, 1.5, 1.66, MAT["canvas"])
        mb.gbox(fx0 + 1.0, sz_ - 0.13, fx0 + 1.14, sz_ + 0.13, 1.95, 2.08, MAT["canvas2"])
    # a little Christmas tree in the front corner, a drum and a wooden horse under it
    tx_, tz_ = x1 - 1.05, iz0 + 0.75
    mb.cyl(P(tx_, tz_, 0.15), 0.22, 0.26, 0.3, MAT["canvas"], 8)
    for k, (r_, hh, h0) in enumerate(((0.62, 0.7, 0.3), (0.48, 0.6, 0.75), (0.32, 0.55, 1.15))):
        mb.cone(Matrix.Translation(P(tx_, tz_, h0 + hh / 2)), r_, 0.04, hh, MAT["pine"], 8)
        for j in range(5):
            a = j * math.tau / 5 + k
            mb.ball(P(tx_ + math.cos(a) * r_ * 0.7, tz_ + math.sin(a) * r_ * 0.7, h0 + hh * 0.3), 0.05, (MAT["gold"], MAT["canvas"], MAT["jar"])[(j + k) % 3], 1)
    mb.ball(P(tx_, tz_, 1.75), 0.09, MAT["gold"], 1)
    add_col(tx_, tz_, 0.6, 1.8)
    mb.cyl(P(tx_ - 0.75, tz_ + 0.15, 0.14), 0.17, 0.17, 0.26, MAT["canvas"], 10)
    mb.cyl(P(tx_ - 0.75, tz_ + 0.15, 0.28), 0.18, 0.18, 0.03, MAT["gold"], 10)
    mb.gbox(tx_ - 0.3, tz_ + 0.45, tx_ + 0.15, tz_ + 0.55, 0.22, 0.36, MAT["wood"])
    mb.gbox(tx_ + 0.1, tz_ + 0.45, tx_ + 0.2, tz_ + 0.55, 0.3, 0.52, MAT["wood"])
    for lx2 in (-0.25, 0.1): mb.gbox(tx_ + lx2, tz_ + 0.46, tx_ + lx2 + 0.04, tz_ + 0.54, 0.05, 0.24, MAT["wood"])
    # v32: string lights along the walls, a wreath by the door, presents under the little tree
    bulbs = (MAT["bulbR"], MAT["bulbY"], MAT["bulbG"], MAT["bulbB"])
    runs = ((ix0 + 0.05, iz0 + 0.3, ix0 + 0.05, iz1 - 0.3), (ix0 + 0.3, iz1 - 0.05, ix1 - 0.3, iz1 - 0.05), (ix0 + 0.3, iz0 + 0.05, ix1 - 0.3, iz0 + 0.05))
    bi = 0
    for (a0, b0, a1, b1) in runs:
        L_ = math.hypot(a1 - a0, b1 - b0); n = int(L_ / 0.38)
        for k in range(n + 1):
            f = k / max(n, 1); xx = a0 + (a1 - a0) * f; zz = b0 + (b1 - b0) * f
            yy = CH - 0.42 - 0.16 * math.sin((f * n % 3) / 3 * math.pi)
            mb.ball(P(xx, zz, yy), 0.045, bulbs[bi % 4], 1); bi += 1
            if k < n:
                f2 = (k + 1) / n; x2 = a0 + (a1 - a0) * f2; z2 = b0 + (b1 - b0) * f2
                mb.rod(P(xx, zz, yy + 0.04), P(x2, z2, CH - 0.42 + 0.04), 0.008, MAT["pine"], 3)
    wrx, wrz = x1 - t - 0.06, cz + DW + 0.75
    for k in range(14):
        a = k * math.tau / 14
        mb.ball(P(wrx, wrz + math.cos(a) * 0.3, 1.9 + math.sin(a) * 0.3), 0.09, MAT["pine"], 1)
        if k % 3 == 0: mb.ball(P(wrx - 0.05, wrz + math.cos(a) * 0.3, 1.9 + math.sin(a) * 0.3), 0.04, MAT["canvas"], 1)
    mb.box(P(wrx - 0.06, wrz, 1.6), (0.04, 0.16, 0.1), MAT["canvas"])
    for k, (gx_, gz_, gs, gm) in enumerate(((-0.35, -0.2, 0.26, MAT["canvas"]), (0.25, -0.35, 0.2, MAT["blanket"]), (0.05, 0.4, 0.22, MAT["gold"]))):
        cx_, cz_ = tx_ + gx_ - 0.3, tz_ + gz_
        mb.box(P(cx_, cz_, gs * 0.45), (gs, gs, gs * 0.9), gm)
        mb.box(P(cx_, cz_, gs * 0.45), (gs * 1.02, 0.04, gs * 0.92), MAT["canvas2"] if gm != MAT["canvas2"] else MAT["canvas"])
        mb.box(P(cx_, cz_, gs * 0.45), (0.04, gs * 1.02, gs * 0.92), MAT["canvas2"])
    # a lantern hanging from the middle beam
    lxx = x0 + 0.9 + 2 * (x1 - x0 - 1.8) / 4
    mb.rod(P(lxx, cz - 1.0, CH - 0.22), P(lxx, cz - 1.0, 2.95), 0.015, MAT["metal"], 4)
    mb.box(P(lxx, cz - 1.0, 2.8), (0.22, 0.22, 0.3), MAT["lit"])
    mb.cone(Matrix.Translation(P(lxx, cz - 1.0, 3.0)), 0.17, 0.03, 0.12, MAT["metal"], 4)
    lgx, lgz = gx(lxx, cz - 1.0); LAYOUT["room_lamp"] = [round(lgx, 2), round(lgz, 2)]
    # walkable room + doorway, and the points the game needs
    def wrect(a0, b0, a1, b1):
        p0 = gx(a0, b0); p1 = gx(a1, b1)
        return [round(min(p0[0], p1[0]), 2), round(min(p0[1], p1[1]), 2), round(max(p0[0], p1[0]), 2), round(max(p0[1], p1[1]), 2)]
    LAYOUT["room"] = wrect(x0 + t + 0.02, z0 + t + 0.02, x1 - t - 0.02, z1 - t - 0.02)
    LAYOUT["walk"].append(LAYOUT["room"])
    LAYOUT["walk"].append(wrect(x1 - 1.0, cz - DW, x1 + 1.2, cz + DW))
    di = gx(x1 - 1.1, cz); do = gx(x1 + 1.4, cz)
    LAYOUT["door_in"] = [round(di[0], 2), round(di[1], 2)]; LAYOUT["door_out"] = [round(do[0], 2), round(do[1], 2)]


def fence(mb, ax, az, bx, bz, broken=False):
    L = math.hypot(bx - ax, bz - az); n = max(2, int(L / 0.5))
    for k in range(n + 1):
        if broken and random.random() < 0.35: continue
        f = k / n; x = ax + (bx - ax) * f; z = az + (bz - az) * f
        tilt = random.uniform(-0.35, 0.35) if broken else 0.0
        mb.box(P(x, z, 0.65), (0.09, 0.09, 1.3), MAT["plank"], rz=0.0, ry=tilt)
    for hh in (0.45, 1.05):
        mb.rod(P(ax, az, hh), P(bx, bz, hh), 0.045, MAT["plank"], 4)
    mb.rod(P(ax, az, 1.33), P(bx, bz, 1.33), 0.07, MAT["snow"], 4)


def place_house(mb, fx, fz, dx, dz, w, depth, floors, pal, ruin, lit=False, porch=False, hollow=False):
    """a house whose street facade is centred at (fx, fz) and faces the road along (dx, dz) (an axis direction)"""
    a = math.atan2(dz, dx)
    c, s = round(math.cos(a)), round(math.sin(a))
    start = mb.mark()
    XF[0] = (c, s, fx, fz)
    house(mb, -depth, -w / 2, 0.0, w / 2, floors, pal, ruin, 0.0, door=True, lit=lit, hollow=hollow)
    if porch:                                   # bench and a lantern by the survivor's door
        mb.box(P(0.55, -1.7, 0.45), (0.5, 1.6, 0.12), MAT["plank"])
        for k in (-1, 1): mb.box(P(0.55, -1.7 + k * 0.7, 0.22), (0.4, 0.1, 0.44), MAT["plank"])
        mb.rod(P(0.05, 1.6, 2.1), P(0.45, 1.6, 2.1), 0.03, MAT["metal"], 4)
        mb.box(P(0.45, 1.6, 1.85), (0.25, 0.25, 0.35), MAT["lamp"])
    XF[0] = None
    mb.xform(start, Matrix.Translation((fx, -fz, 0)) @ Matrix.Rotation(-a, 4, "Z"))
    lx = lambda u, v: (fx + u * c - v * s, fz + u * s + v * c)
    return lx


def lamp(mb, x, z, lit, ox, oz):
    """street lamp at (x, z), arm pointing along (ox, oz) over the road"""
    hx, hz = x + ox * 0.6, z + oz * 0.6
    mb.cyl(P(x, z, 0.25), 0.22, 0.2, 0.5, MAT["metal"], 8)
    mb.rod(P(x, z, 0.4), P(x, z, 3.6), 0.07, MAT["metal"], 6)
    mb.rod(P(x, z, 3.55), P(hx, hz, 3.75), 0.04, MAT["metal"], 4)
    mb.box(P(hx, hz, 3.55), (0.3, 0.3, 0.45), MAT["lamp"] if lit else MAT["lampoff"])
    mb.cone(Matrix.Translation(P(hx, hz, 3.88)), 0.3, 0.05, 0.22, MAT["metal"], 4)
    mb.cone(Matrix.Translation(P(hx, hz, 3.98)), 0.28, 0.02, 0.12, MAT["snow"], 4)
    if lit: LAYOUT["lamps"].append([round(hx, 2), round(hz, 2), 3.4])
    add_col(x, z, 0.3, 3.6)
    return hx, hz


LAMP_COUNT = [0]


def row(mb, ax, az, bx, bz, dx, dz, depth, t0=0.0, t1=None, lead_gap=False):
    """a row of houses along the facade line a->b (from t0 to t1 metres along it), facing the road along (dx, dz);
    fenced gaps between them, a lamp in every other gap"""
    L = math.hypot(bx - ax, bz - az); ux, uz = (bx - ax) / L, (bz - az) / L
    t1 = L if t1 is None else t1
    t = t0

    def gap_at(t, gap):
        g0x, g0z = ax + ux * t, az + uz * t
        g1x, g1z = ax + ux * (t + gap), az + uz * (t + gap)
        fence(mb, g0x - dx * 0.3, g0z - dz * 0.3, g1x - dx * 0.3, g1z - dz * 0.3, broken=random.random() < 0.6)
        xs = (g0x, g1x, g0x - dx * depth, g1x - dx * depth); zs = (g0z, g1z, g0z - dz * depth, g1z - dz * depth)
        add_box(min(xs), min(zs), max(xs), max(zs), 1.2)
        LAMP_COUNT[0] += 1
        if LAMP_COUNT[0] % 2 == 0:
            mx, mz = (g0x + g1x) / 2 + dx * 0.7, (g0z + g1z) / 2 + dz * 0.7
            lit = LAMP_COUNT[0] % 4 == 0 or random.random() < 0.45
            hx, hz = lamp(mb, mx, mz, lit, dx, dz)
            if LAMP_COUNT[0] % 4 == 0: LAYOUT["lamp_lights"].append([round(hx, 2), round(hz, 2)])

    if lead_gap:
        gap_at(t, 2.0); t += 2.0
    while t < t1 - 3.0:
        w = random.choice((6.5, 7.0, 8.0, 8.5, 9.0))
        if t1 - t - w < 5.5: w = t1 - t
        w = min(w, 11.0)
        cx, cz = ax + ux * (t + w / 2), az + uz * (t + w / 2)
        ruin = random.choices((0, 1, 2), (0.45, 0.35, 0.2))[0]
        fl = random.choice((1, 2, 2)) if ruin < 2 else 2
        lit = ruin == 0 and random.random() < 0.3          # a few surviving homes still glow
        place_house(mb, cx, cz, dx, dz, w, depth, fl, random.randrange(6), ruin, lit=lit)
        t += w
        if t >= t1 - 0.5: break
        gap = min(random.uniform(1.6, 2.4), t1 - t)
        gap_at(t, gap)
        t += gap


def survivor_house(mb, ax, az, bx, bz, dx, dz, depth, t, w):
    L = math.hypot(bx - ax, bz - az); ux, uz = (bx - ax) / L, (bz - az) / L
    cx, cz = ax + ux * (t + w / 2), az + uz * (t + w / 2)
    lx = place_house(mb, cx, cz, dx, dz, w, depth, 2, 3, 0, lit=True, porch=True, hollow=True)
    sx, sz = lx(1.6, 0.0); LAYOUT["survivor"] = [round(sx, 2), round(sz, 2)]
    LAYOUT["survivor_yaw"] = round(math.atan2(dx, dz), 3)
    px, pz = lx(2.2, 1.4); LAYOUT["porch"] = [round(px, 2), round(pz, 2)]


def street_houses(mb):
    """houses line both sides of every leg of the zigzag; facades sit 0.5 m off the road edge"""
    row(mb, -22.5, 64.0, -22.5, 97.0, 1, 0, 7.0)                 # L1 west
    row(mb, -9.5, 76.5, -9.5, 97.0, -1, 0, 7.0)                  # L1 east
    row(mb, -22.5, 63.5, 11.5, 63.5, 0, 1, 5.5)                  # L2 north
    row(mb, -2.0, 76.5, 24.5, 76.5, 0, -1, 7.0)                  # L2 south
    row(mb, 24.5, 76.5, 24.5, 39.5, -1, 0, 7.0, t1=12.0)       # L3 east, then the survivor's house, then more
    row(mb, 24.5, 76.5, 24.5, 39.5, -1, 0, 7.0, t0=12.0, t1=14.0, lead_gap=True)
    survivor_house(mb, 24.5, 76.5, 24.5, 39.5, -1, 0, 7.0, 14.0, 8.5)
    row(mb, 24.5, 76.5, 24.5, 39.5, -1, 0, 7.0, t0=22.5, lead_gap=True)
    row(mb, 13.0, 39.5, 24.5, 39.5, 0, 1, 7.0)                   # L4 north
    row(mb, -7.0, 52.5, 11.5, 52.5, 0, -1, 5.0)                  # L4 south
    row(mb, -7.0, 52.5, -7.0, 28.0, 1, 0, 8.0)                   # L5 west
    row(mb, 7.0, 39.5, 7.0, 28.0, -1, 0, 6.0)                    # L5 east


def square_houses(mb):
    # south side of the square, either side of the street mouth
    for side in (-1, 1):
        house(mb, side * 7.0, 20.0, side * 19.5, 28.0, 2, 3 if side < 0 else 0, 0 if side < 0 else 1, side * 7.0, door=False)
        add_box(min(side * 6.5, side * 19.5), 19.5, max(side * 6.5, side * 19.5), 20.5, 0.0)   # (no-op filler for the facade line)
    # west / east sides: two houses each around the alley
    for side in (-1, 1):
        fx = side * 20.0
        house(mb, fx, -19.5, fx + side * 9, -4.0, 2, 4 if side < 0 else 5, 1 if side < 0 else 0, fx)
        house(mb, fx, 4.0, fx + side * 9, 19.5, 2, 1 if side < 0 else 2, 0 if side < 0 else 2, fx)
        # alley barricade (mice come over it)
        bx = side * 29.5
        mb.gbox(bx - 0.6, -3.2, bx + 0.6, 3.2, 0, 1.6, MAT["plank"])
        for k in range(4): mb.lump(P(bx, -2.4 + k * 1.6, 1.6), 0.6, MAT["snow"], sub=1, jitter=0.2, squash=0.6)
        add_box(bx - 0.6, -3.2, bx + 0.6, 3.2, 1.6)
    # corners between the square houses and the castle wall
    for side in (-1, 1):
        mb.gbox(side * 19.5, -21.5, side * 29.0, -19.5, 0, 3.5, MAT["stone"])
        mb.gbox(side * 19.5, -21.5, side * 29.0, -19.5, 3.5, 3.7, MAT["snow"])


def barrel(mb, x, z, tipped=False):
    if tipped:
        mb.rod(P(x - 0.45, z, 0.38), P(x + 0.45, z, 0.38), 0.38, MAT["wood"], 10)
        for k in (-0.3, 0.3): mb.rod(P(x + k - 0.03, z, 0.38), P(x + k + 0.03, z, 0.38), 0.4, MAT["metal"], 10)
        add_col(x, z, 0.5, 0.8)
    else:
        mb.cyl(P(x, z, 0.45), 0.36, 0.36, 0.9, MAT["wood"], 10)
        for h in (0.2, 0.7): mb.cyl(P(x, z, h), 0.38, 0.38, 0.06, MAT["metal"], 10)
        mb.cyl(P(x, z, 0.93), 0.34, 0.3, 0.08, MAT["snow"], 10)
        add_col(x, z, 0.4, 0.95)


def crates(mb, x, z, rz):
    mb.box(P(x, z, 0.4), (0.8, 0.8, 0.8), MAT["plank"], rz=rz)
    mb.box(P(x + 0.75, z + 0.2, 0.35), (0.7, 0.7, 0.7), MAT["plank"], rz=rz + 0.4)
    mb.box(P(x + 0.2, z - 0.1, 1.0), (0.6, 0.6, 0.5), MAT["plank"], rz=rz - 0.3)
    mb.box(P(x + 0.2, z - 0.1, 1.28), (0.62, 0.62, 0.07), MAT["snow"], rz=rz - 0.3)
    add_col(x + 0.35, z + 0.05, 0.9, 1.25)


def snowman(mb, x, z, yaw):
    for h, r in ((0.55, 0.62), (1.35, 0.45), (1.95, 0.32)):
        mb.ball(P(x, z, h), r, MAT["snow"], sub=2)
    fx, fz = math.sin(yaw), math.cos(yaw)
    mb.rod(P(x + fx * 0.28, z + fz * 0.28, 1.97), P(x + fx * 0.6, z + fz * 0.6, 1.95), 0.05, MAT["cheese"], 6, r2=0.0)   # carrot
    for s in (-1, 1):
        mb.ball(P(x + fx * 0.28 + fz * s * 0.12, z + fz * 0.28 - fx * s * 0.12, 2.07), 0.04, MAT["char"], sub=1)
        mb.rod(P(x + fz * s * 0.4, z - fx * s * 0.4, 1.4), P(x + fz * s * 0.95, z - fx * s * 0.95, 1.75), 0.03, MAT["wood"], 4)
    mb.cyl(P(x, z, 2.3), 0.22, 0.22, 0.3, MAT["metal"], 10)                 # bucket hat
    mb.rod(P(x - fz * 0.3, z + fx * 0.3, 1.68), P(x + fz * 0.3, z - fx * 0.3, 1.68), 0.07, MAT["canvas"], 6)   # scarf
    add_col(x, z, 0.6, 2.3)


def sign(mb, x, z, yaw):
    fx, fz = math.sin(yaw), math.cos(yaw)
    mb.rod(P(x, z, 0), P(x, z, 2.4), 0.06, MAT["wood"], 5)
    mb.box(P(x - fz * 0.5, z + fx * 0.5, 2.0), (1.1, 0.08, 0.35) if abs(fz) > 0.5 else (0.08, 1.1, 0.35), MAT["plank"], rz=0.0)
    mb.box(P(x - fz * 0.5, z + fx * 0.5, 2.21), (1.12, 0.1, 0.06) if abs(fz) > 0.5 else (0.1, 1.12, 0.06), MAT["snow"])
    add_col(x, z, 0.2, 2.4)


def bonfire(mb, x, z):
    """v41: a rusty burn barrel (the game puts a real particle fire on top of it)"""
    mb.cyl(P(x, z, 0.5), 0.42, 0.42, 1.0, MAT["rust"], 16)
    for h in (0.08, 0.5, 0.94): mb.cyl(P(x, z, h), 0.445, 0.445, 0.07, MAT["metal"], 16)
    for k in range(7):                                  # air holes glowing from the inside
        a = k / 7 * math.tau + 0.3; hh = 0.25 + (k % 2) * 0.2
        mb.box(P(x + math.cos(a) * 0.43, z + math.sin(a) * 0.43, hh), (0.09, 0.09, 0.09), MAT["ember"], rz=-a)
    mb.cyl(P(x, z, 0.96), 0.38, 0.38, 0.04, MAT["ember"], 14)           # glowing coals
    for k in range(4):                                  # logs sticking out of the top
        a = k / 4 * math.tau + random.uniform(-.3, .3)
        mb.rod(P(x + math.cos(a) * 0.1, z + math.sin(a) * 0.1, 0.7), P(x + math.cos(a) * 0.36, z + math.sin(a) * 0.36, 1.2), 0.06, MAT["char"] if k % 2 else MAT["timber"], 5)
    for k in range(3):                                  # firewood stacked beside it
        mb.rod(P(x + 0.65, z - 0.4 + k * 0.22, 0.09 + (k % 2) * 0.12), P(x + 1.25, z - 0.35 + k * 0.22, 0.09 + (k % 2) * 0.12), 0.08, MAT["timber"], 6)
    mb.lump(P(x - 0.3, z + 0.55, 0.0), 0.35, MAT["snowB"], sub=1, jitter=0.25, squash=0.5)
    LAYOUT["fires"].append([x, z])
    add_col(x, z, 0.6, 1.1)


def arch(mb, z, x0, x1):
    """a festive arch across the road at the entrance of the last leg; its bulbs light up with the tree"""
    for x in (x0, x1):
        mb.gbox(x - 0.45, z - 0.45, x + 0.45, z + 0.45, 0, 5.6, MAT["stone"])
        mb.gbox(x - 0.55, z - 0.55, x + 0.55, z + 0.55, 5.6, 5.8, MAT["snow"])
        add_col(x, z, 0.55, 5.8)
    mb.gbox(x0, z - 0.35, x1, z + 0.35, 5.0, 5.6, MAT["timber"])
    mb.gbox(x0, z - 0.4, x1, z + 0.4, 5.6, 5.75, MAT["snow"])
    mb.box(P(0.0, z - 0.42, 5.3), (4.0, 0.06, 0.45), MAT["banner"])
    mb.box(P(0.0, z - 0.46, 5.3), (0.6, 0.05, 0.3), MAT["gold"])
    n = 24
    for k in range(n + 1):
        f = k / n; x = x0 + (x1 - x0) * f
        mb.ball(P(x, z - 0.45, 4.85 - math.sin(f * math.pi) * 0.7), 0.09, MAT[f"gb{k % 4}"], sub=1)
    for k in range(n):
        f0, f1 = k / n, (k + 1) / n
        mb.rod(P(x0 + (x1 - x0) * f0, z - 0.45, 4.85 - math.sin(f0 * math.pi) * 0.7), P(x0 + (x1 - x0) * f1, z - 0.45, 4.85 - math.sin(f1 * math.pi) * 0.7), 0.018, MAT["garland"], 3)


def woodpile(mb, x, z, along_x):
    for row_ in range(3):
        for k in range(4 - row_):
            o = (k - (3 - row_) / 2) * 0.24
            px, pz = (x + o, z) if along_x else (x, z + o)
            a, b = (P(px, pz - 0.55, 0.13 + row_ * 0.21), P(px, pz + 0.55, 0.13 + row_ * 0.21)) if along_x else (P(px - 0.55, pz, 0.13 + row_ * 0.21), P(px + 0.55, pz, 0.13 + row_ * 0.21))
            mb.rod(a, b, 0.11, MAT["timber"] if (k + row_) % 3 else MAT["wood"], 7)
    mb.gbox(x - 0.55, z - 0.55, x + 0.55, z + 0.55, 0.7, 0.78, MAT["snow"]) if False else mb.lump(P(x, z, 0.62), 0.4, MAT["snow"], sub=1, jitter=0.2, squash=0.35)
    add_col(x, z, 0.65, 0.8)


def sled(mb, x, z, rz):
    c, sn = math.cos(rz), math.sin(rz)
    def L(u, v, h): return P(x + u * c - v * sn, z + u * sn + v * c, h)
    for v in (-0.3, 0.3):
        mb.rod(L(-0.7, v, 0.06), L(0.6, v, 0.06), 0.03, MAT["metal"], 5)
        mb.rod(L(0.6, v, 0.06), L(0.78, v, 0.25), 0.03, MAT["metal"], 5)
    mb.box(L(0.0, 0.0, 0.28), (1.4, 0.7, 0.06), MAT["door"], rz=rz)
    mb.box(L(-0.2, 0.0, 0.5), (0.5, 0.45, 0.35), MAT["canvas"], rz=rz + 0.2)       # a wrapped parcel
    add_col(x, z, 0.75, 0.6)


def potted_fir(mb, x, z):
    mb.cyl(P(x, z, 0.25), 0.32, 0.26, 0.5, MAT["wood"], 10)
    mb.cyl(P(x, z, 0.5), 0.3, 0.3, 0.04, MAT["snow"], 10)
    for k, (h, r) in enumerate(((0.95, 0.55), (1.45, 0.42), (1.9, 0.28))):
        mb.cone(Matrix.Translation(P(x, z, h)), r, 0.02, 0.75, MAT["pine"], 9)
        mb.cone(Matrix.Translation(P(x, z, h + 0.08)), r * 0.85, 0.02, 0.55, MAT["snow"], 9)
        mb.ball(P(x + r * 0.7, z, h - 0.25), 0.06, MAT[f"gb{k % 4}"], sub=1)
    add_col(x, z, 0.45, 2.2)


def bench_post(mb, x, z, along_x):
    sx, sz = (0.8, 0.0) if along_x else (0.0, 0.8)
    for s_ in (-1, 1):
        mb.rod(P(x + sx * s_, z + sz * s_, 0.0), P(x + sx * s_, z + sz * s_, 0.45), 0.05, MAT["metal"], 5)
    mb.box(P(x, z, 0.47), (1.8, 0.45, 0.06) if along_x else (0.45, 1.8, 0.06), MAT["wood"])
    mb.box(P(x, z, 0.53), (1.8, 0.45, 0.07) if along_x else (0.45, 1.8, 0.07), MAT["snow"])
    add_col(x, z, 0.75, 0.55)


def street_clutter(mb):
    """v41: the streets were bare between the turns — woodpiles, sleds, little firs, benches, barrels and crates
    along the house fronts (never in the middle of the road)"""
    rng = random.Random(41)
    edges = [  # (x0, z0, x1, z1, inward dx, dz) — lines 0.9 m inside the road edge
        (-21.1, 79.0, -21.1, 94.0, 1, 0), (-10.9, 79.0, -10.9, 94.0, -1, 0),
        (-18.0, 64.9, 10.0, 64.9, 0, 1), (-6.0, 75.1, 20.0, 75.1, 0, -1),
        (12.9, 44.0, 12.9, 61.0, 1, 0),
        (-4.0, 40.9, 9.0, 40.9, 0, 1), (16.0, 51.1, 21.0, 51.1, 0, -1), (-4.0, 51.1, 8.0, 51.1, 0, -1),
        (-5.6, 21.0, -5.6, 34.0, 1, 0), (5.6, 21.0, 5.6, 34.0, -1, 0)]
    kinds = ["wood", "sled", "fir", "bench", "barrel", "crates", "fir", "wood"]
    n = 0
    for (x0, z0, x1, z1, dx, dz) in edges:
        L = math.hypot(x1 - x0, z1 - z0); t = rng.uniform(1.0, 3.0)
        while t < L:
            x = x0 + (x1 - x0) * t / L; z = z0 + (z1 - z0) * t / L
            free = all(math.hypot(c[0] - x, c[1] - z) > c[2] + 1.6 for c in LAYOUT["colliders"])
            if free:
                k = kinds[n % len(kinds)]; n += 1
                along_x = dz != 0
                if k == "wood": woodpile(mb, x, z, along_x)
                elif k == "sled": sled(mb, x, z, 0.0 if along_x else math.pi / 2)
                elif k == "fir": potted_fir(mb, x, z)
                elif k == "bench": bench_post(mb, x, z, along_x)
                elif k == "barrel": barrel(mb, x, z, rng.random() < 0.3)
                else: crates(mb, x - 0.3, z, rng.uniform(0, 3))
                t += rng.uniform(5.0, 8.0)
            else:
                t += 1.5
    print("street clutter:", n)


def street_props(mb, ru):
    # turn markers: a bonfire on the outer corner of every turn (warm pools of light), one by the gate
    for x, z in ((-19.3, 66.7), (21.3, 73.3), (21.3, 42.7), (-3.8, 42.7), (-19.5, 94.5)):
        bonfire(mb, x, z)
    arch(mb, 36.0, -7.0, 7.0)
    # rubble heaps (cover)
    for x, z, r in ((5.5, 73.0, 1.3), (14.8, 53.5, 1.2), (12.0, 44.0, 1.2)):   # v41: none by the square any more
        for k in range(4):
            ru.lump(P(x + random.uniform(-r * .5, r * .5), z + random.uniform(-r * .5, r * .5), 0.0), r * random.uniform(0.5, 0.8), MAT["snowB"], sub=1, jitter=0.35, squash=0.55)
        for k in range(3):
            a = P(x + random.uniform(-r * .6, r * .6), z + random.uniform(-r * .6, r * .6), 0.3)
            ru.rod(a, a + Vector((random.uniform(-1.6, 1.6), random.uniform(-1.6, 1.6), random.uniform(0.2, 0.9))), 0.1, MAT["char"] if k else MAT["timber"], 5)
        ru.box(P(x + 0.3, z - 0.2, 0.5), (0.8, 0.6, 0.5), WALLS[random.randrange(6)], rz=random.uniform(0, 3))
        add_col(x, z, r * 0.95, 1.1)
    # overturned carts
    for x, z, rz in ((-14.0, 67.8, 0.25), (8.0, 48.6, 1.75)):
        ru.box(P(x, z, 0.6), (2.6, 1.3, 0.9), MAT["canvas"], rz=rz, ry=1.3)
        for s in (-1, 1):
            ru.cyl(P(x + s * 1.0 * math.cos(rz), z - s * 1.0 * math.sin(rz), 0.55), 0.55, 0.55, 0.12, MAT["wood"], 12)
        add_col(x, z, 1.4, 1.3)
    # a little of everything along the way (kept to the road edges)
    barrel(mb, -11.0, 83.0); barrel(mb, -11.2, 84.0, True); barrel(mb, 22.9, 47.0); barrel(mb, -5.6, 22.5)
    crates(mb, -21.0, 72.5, 0.2); crates(mb, 9.2, 41.0, -0.3); crates(mb, 4.6, 31.5, 0.5)
    snowman(mb, 9.5, 74.6, math.pi); snowman(mb, -5.2, 46.5, math.pi / 2)
    sign(mb, -10.6, 77.6, -math.pi / 2); sign(mb, 12.6, 63.0, math.pi)
    # snow piles for scooping (the game draws them; listed for gameplay)
    LAYOUT["lamp_lights"].append([-21.2, 81.74])       # v39: one more lamp really lights the start street
    # snow walls for cover (v42: none in front of the first mice any more)
    for w in ((0.0, 70.5, 2.5, 68.5), (15.0, 62.5, 17.5, 63.0), (6.0, 45.5, 8.5, 47.5), (1.0, 30.0, 3.4, 30.5)):
        LAYOUT["walls"].append(list(w))
    street_clutter(mb)
    # bits on the road
    for k in range(50):
        r = random.choice(ROAD)
        mb.lump(P(random.uniform(r[0] + 0.5, r[2] - 0.5), random.uniform(r[1] + 0.5, r[3] - 0.5), 0.0), random.uniform(0.15, 0.35), MAT["snowB"], sub=1, jitter=0.3, squash=0.5)


def square_props(mb, fe):
    # ring of lamps with garlands between them (dark until the tree is lit)
    n = 10; R = 13.5
    pts = []
    for i in range(n):
        a = i / n * math.tau + 0.15
        x, z = math.cos(a) * R, math.sin(a) * R
        if abs(x) < 7.5 and z > 10: continue                  # keep the street mouth open
        mb.cyl(P(x, z, 0.2), 0.24, 0.22, 0.4, MAT["metal"], 8)
        mb.rod(P(x, z, 0.3), P(x, z, 4.2), 0.08, MAT["metal"], 6)
        mb.ball(P(x, z, 4.4), 0.3, MAT["lamp"], sub=1)
        mb.cone(Matrix.Translation(P(x, z, 4.75)), 0.34, 0.04, 0.25, MAT["metal"], 6)
        LAYOUT["lamps"].append([round(x, 2), round(z, 2), 4.2])
        add_col(x, z, 0.3, 4.2)
        pts.append((x, z))
    # garland from each lamp to the tree top (like a maypole) — bulbs light up with the tree
    for i, (x, z) in enumerate(pts):
        a = P(x, z, 4.1); b = P(0, 0, 9.2)
        for k in range(1, 12):
            f = k / 12; p = a.lerp(b, f); p.z -= math.sin(f * math.pi) * 0.9
            fe.ball(p, 0.09, MAT[f"gb{(i + k) % 4}"], sub=1)
        for k in range(12):
            f0, f1 = k / 12, (k + 1) / 12
            p0 = a.lerp(b, f0); p0.z -= math.sin(f0 * math.pi) * 0.9
            p1 = a.lerp(b, f1); p1.z -= math.sin(f1 * math.pi) * 0.9
            fe.rod(p0, p1, 0.018, MAT["garland"], 3)
    # broken market stalls in the corners
    for x, z, rz in ((-14, -14, 0.6), (14, -14, -0.6), (-14.5, 13.5, -0.5), (14.5, 13.5, 0.5)):
        for sx in (-1, 1):
            for sy in (-1, 1):
                mb.rod(P(x + sx * 1.1, z + sy * 0.7, 0), P(x + sx * 1.1, z + sy * 0.7, 2.2 if sy < 0 or sx < 0 else 1.2), 0.06, MAT["wood"], 5)
        mb.box(P(x, z, 0.9), (2.4, 1.6, 0.12), MAT["plank"], rz=rz)
        mb.box(P(x, z, 2.3), (2.7, 1.9, 0.08), MAT["canvas" if x < 0 else "canvas2"], rz=rz, rx=0.25)
        mb.box(P(x, z, 2.38), (2.6, 1.8, 0.06), MAT["snow"], rz=rz, rx=0.25)
        add_col(x, z, 1.4, 2.3)                         # v41: (the snow heap beside each stall is gone)
    # benches
    for x, z, rz in ((-8.5, 7.0, 0.9), (8.5, 7.0, -0.9), (-9.5, -6.5, -0.7), (9.5, -6.5, 0.7)):
        mb.box(P(x, z, 0.45), (1.8, 0.5, 0.08), MAT["wood"], rz=rz)
        mb.box(P(x, z, 0.52), (1.82, 0.52, 0.06), MAT["snow"], rz=rz)
        add_col(x, z, 0.8, 0.5)
    # v41: the square is kept clear — no snow piles, no ready-made walls (players build their own)


def dais(mb):
    """the Mouse King's stand in front of the castle gate"""
    x0, x1, z0, z1, h = -3.4, 3.4, -18.6, -14.0, 1.5
    mb.gbox(x0, z0, x1, z1, 0, h, MAT["pinkstone"])
    mb.gbox(x0 - 0.1, z0 - 0.1, x1 + 0.1, z1 + 0.1, h, h + 0.14, MAT["castleW"])
    mb.gbox(x0 + 0.3, z0 + 0.3, x1 - 0.3, z1 - 0.3, h + 0.14, h + 0.17, MAT["banner"])
    for k in range(3):                                                   # steps down to the square
        mb.gbox(-1.4, z1 + k * 0.5, 1.4, z1 + (k + 1) * 0.5, 0, h - (k + 1) * 0.45, MAT["castleW"])
    for x in (x0 + 0.3, x1 - 0.3):                                       # banner poles with cheese flags
        mb.rod(P(x, z1 - 0.3, h), P(x, z1 - 0.3, h + 3.4), 0.05, MAT["gold"], 6)
        mb.box(P(x + (0.45 if x < 0 else -0.45), z1 - 0.3, h + 2.9), (0.9, 0.05, 0.6), MAT["banner"])
        mb.box(P(x + (0.45 if x < 0 else -0.45), z1 - 0.34, h + 2.9), (0.35, 0.04, 0.3), MAT["cheese"])
    mb.gbox(-0.8, z0 + 0.2, 0.8, z0 + 0.9, h, h + 2.0, MAT["banner"])        # throne back
    mb.gbox(-0.95, z0 + 0.15, 0.95, z0 + 0.95, h + 2.0, h + 2.2, MAT["gold"])
    for x in (-2.0, 0.0, 2.0): add_col(x, -16.3, 1.6, h)
    LAYOUT["dais"] = [0.0, -15.6, h]


def festive_square(fe):
    """bulb strings on the square houses and between the lamps: shown when the town is restored (finale)"""
    def string(a, b, sag, n):
        for k in range(n + 1):
            f = k / n; p = a.lerp(b, f); p.z -= math.sin(f * math.pi) * sag
            fe.ball(p, 0.08, MAT[f"gb{k % 4}"], sub=1)
        for k in range(n):
            f0, f1 = k / n, (k + 1) / n
            p0 = a.lerp(b, f0); p0.z -= math.sin(f0 * math.pi) * sag
            p1 = a.lerp(b, f1); p1.z -= math.sin(f1 * math.pi) * sag
            fe.rod(p0, p1, 0.016, MAT["garland"], 3)
    for side in (-1, 1):
        for (za, zb) in ((-19.0, -4.5), (4.5, 19.0)):
            for k in range(4):
                z0 = za + (zb - za) * k / 4; z1 = za + (zb - za) * (k + 1) / 4
                string(P(side * 19.9, z0, 5.8), P(side * 19.9, z1, 5.8), 0.45, 8)
        for k in range(3):
            x0 = side * (7.5 + k * 3.8); x1 = side * (7.5 + (k + 1) * 3.8)
            string(P(x0, 19.9, 5.8), P(x1, 19.9, 5.8), 0.45, 8)
        # wreaths on the alley barricades
        fe.cone(Matrix.Translation(P(side * 29.5, 0.0, 2.2)), 0.5, 0.5, 0.15, MAT["pine"], 12)
        fe.ball(P(side * 29.5, 0.0, 2.7), 0.12, MAT["canvas"], sub=1)
    string(P(-7.0, 18.5, 5.0), P(7.0, 18.5, 5.0), 0.8, 16)


def pawprints(mb):
    """the mouse army's tracks along the road towards the square"""
    path = LAYOUT["path"]
    for lane, off in enumerate((-2.6, 0.3, 2.4)):
        for i in range(1, len(path) - 1):
            ax, az = path[i]; bx, bz = path[i + 1]
            L = math.hypot(bx - ax, bz - az); ux, uz = (bx - ax) / L, (bz - az) / L
            nx, nz = -uz, ux
            t = 0.0; k = 0
            while t < L:
                if (ax + ux * t) ** 2 + (az + uz * t) ** 2 > 19.5 ** 2:
                    side = 0.13 if k % 2 else -0.13
                    wob = math.sin(t * 0.21 + lane * 2.0) * 0.8
                    x = ax + ux * t + nx * (off + side + wob); z = az + uz * t + nz * (off + side + wob)
                    rz = math.atan2(ux, -uz)
                    mb.box(P(x, z, 0.035), (0.12, 0.17, 0.012), MAT["paw"], rz=-math.atan2(uz, ux) + math.pi / 2)
                    mb.box(P(x + ux * 0.13, z + uz * 0.13, 0.035), (0.13, 0.05, 0.012), MAT["paw"], rz=-math.atan2(uz, ux) + math.pi / 2)
                t += 0.62; k += 1


# ---------------------------------------------------------------- castle (held by the mice)
def tower(mb, x, z, r, h, roof, cap=True):
    mb.cyl(P(x, z, h / 2), r, r * 0.95, h, MAT["pinkstone"], 16)
    mb.cyl(P(x, z, h + 0.1), r * 1.12, r * 1.12, 0.3, MAT["castleW"], 16)
    for k in range(10):                                       # merlons
        a = k / 10 * math.tau
        mb.box(P(x + math.cos(a) * r * 1.02, z + math.sin(a) * r * 1.02, h + 0.55), (0.5, 0.5, 0.6), MAT["castleW"], rz=a)
    if cap:
        mb.cone(Matrix.Translation(P(x, z, h + 0.35 + r * 1.4)), r * 1.2, 0.0, r * 2.8, roof, 16)
        mb.cone(Matrix.Translation(P(x, z, h + 0.35 + r * 0.55)), r * 1.22, r * 0.75, r * 0.9, MAT["snow"], 16)
        mb.rod(P(x, z, h + r * 2.9), P(x, z, h + r * 2.9 + 1.4), 0.05, MAT["gold"], 4)
        mb.box(P(x + 0.45, z, h + r * 2.9 + 1.1), (0.8, 0.05, 0.5), MAT["banner"])
    for k in range(int(h / 3)):                               # narrow windows
        a = math.pi / 2
        mb.box(P(x, z + r * 0.98, 2.5 + k * 3.0), (0.4, 0.2, 1.0), MAT["void"])


def castle(mb):
    zf = -22.0                                                # wall front face
    # curtain wall with the gate
    for x0, x1 in ((-32.0, -3.2), (3.2, 32.0)):
        mb.gbox(x0, zf - 2.2, x1, zf, 0, 7.0, MAT["pinkstone"])
        mb.gbox(x0, zf - 2.3, x1, zf + 0.1, 7.0, 7.25, MAT["snow"])
        n = int((x1 - x0) / 1.4)
        for k in range(n):
            xx = x0 + 0.7 + k * 1.4
            mb.gbox(xx - 0.4, zf - 0.5, xx + 0.4, zf, 7.0, 7.8, MAT["castleW"])
            mb.gbox(xx - 0.42, zf - 0.52, xx + 0.42, zf + 0.02, 7.8, 7.92, MAT["snow"])
        add_box(x0, zf - 2.2, x1, zf, 7.8)
    mb.gbox(-3.2, zf - 2.2, 3.2, zf, 5.0, 7.0, MAT["pinkstone"])            # over the gate
    mb.gbox(-3.4, zf - 0.1, 3.4, zf + 0.3, 4.6, 5.2, MAT["castleW"])         # gate arch trim
    mb.gbox(-2.9, zf - 2.0, 2.9, zf - 1.6, 0, 5.0, MAT["void"])              # dark passage
    for k in range(7):                                                        # raised portcullis teeth
        mb.gbox(-2.6 + k * 0.85 - 0.05, zf - 0.8, -2.6 + k * 0.85 + 0.05, zf - 0.6, 3.6, 5.0, MAT["metal"])
    # mouse banners on the wall (purple with a cheese wedge)
    for x in (-18.0, -10.0, 10.0, 18.0):
        mb.gbox(x - 1.1, zf + 0.02, x + 1.1, zf + 0.1, 2.4, 6.4, MAT["banner"])
        mb.box(P(x, zf + 0.15, 4.6), (1.0, 0.06, 0.8), MAT["cheese"], ry=0.0)
    for x in (-6.0, 6.0, -31.0, 31.0):
        tower(mb, x, zf - 1.1, 2.6 if abs(x) < 10 else 3.0, 11.0 if abs(x) < 10 else 9.0, MAT["dome"])
        add_col(x, zf - 1.1, 2.7, 11.0)
    # keep with a big dome and spires
    mb.gbox(-12.0, -46.0, 12.0, -32.0, 0, 15.0, MAT["pinkstone"])
    mb.gbox(-12.3, -46.3, 12.3, -31.7, 15.0, 15.5, MAT["castleW"])
    mb.gbox(-12.1, -46.1, 12.1, -31.9, 15.5, 15.7, MAT["snow"])
    for i in range(6):
        for f in range(3):
            x = -10 + i * 4
            mb.box(P(x, -31.9, 4.0 + f * 4.0), (1.2, 0.2, 2.2), MAT["void"])
            mb.box(P(x, -31.85, 5.25 + f * 4.0), (1.4, 0.24, 0.3), MAT["castleW"])
    mb.cyl(P(0, -39, 17.5), 6.0, 6.0, 4.0, MAT["castleW"], 24)
    mb.ball(P(0, -39, 19.5), 6.2, MAT["dome"], sub=3, scale=(1, 1, 1.05))
    mb.ball(P(0, -39, 21.0), 4.6, MAT["snow"], sub=2, scale=(1, 1, 0.55))
    mb.rod(P(0, -39, 25.5), P(0, -39, 30), 0.15, MAT["gold"], 6, r2=0.02)
    mb.ball(P(0, -39, 26.0), 0.6, MAT["gold"], sub=2)
    for x in (-12.0, 12.0):
        tower(mb, x, -32.0, 2.4, 19.0, MAT["dome"])
    for x in (-12.0, 12.0):
        tower(mb, x, -46.0, 2.2, 16.0, MAT["dome"])
    # courtyard ground behind the gate is out of reach: dark snow + the passage
    mb.gbox(-3.2, -25.0, 3.2, -24.2, 0, 7.0, MAT["pinkstone"])   # back of the passage


# ---------------------------------------------------------------- start: the broken south gate
def south_gate(mb):
    """v41: the town wall closes the street; the big gate is shut and barred, and next to it there is a hole
    knocked through the wall — that is how the hero got into the town"""
    X, Z = -16.0, 98.0
    H, T0, T1 = 5.2, Z + 0.3, Z + 1.6                  # wall height, front / back faces
    HX0, HX1, HH = X + 4.0, X + 5.8, 2.0               # the breach (east of the gate, clear of its tower)
    def wall(x0, x1, h0=0.0, h1=H):
        mb.gbox(x0, T0, x1, T1, h0, h1, MAT["stone"])
    wall(X - 15.0, X - 2.7); wall(X + 2.7, HX0); wall(HX1, X + 15.0)
    # above the breach the wall still stands, its lower edge broken
    wall(HX0, HX1, HH + 0.35, H)
    for k in range(5):
        mb.box(P(HX0 + 0.2 + k * 0.4, T0 - 0.05, HH + random.uniform(0.0, 0.35)), (0.42, 0.5, 0.36), MAT["stone"], rz=random.uniform(-.3, .3), rx=random.uniform(-.4, .4))
    mb.gbox(HX0 - 0.1, T0 - 0.2, HX1 + 0.1, T1 + 0.2, -0.05, 0.12, MAT["snowB"])   # trampled floor of the hole
    mb.gbox(HX0, T1 - 0.2, HX1, T1 + 0.05, 0.0, HH + 0.3, MAT["void"])              # darkness beyond
    # rubble knocked out of the hole, pushed to the sides so the way out stays free
    for k in range(8):
        sx = HX0 - random.uniform(0.3, 1.4) if k % 2 else HX1 + random.uniform(0.3, 1.4)
        mb.box(P(sx, random.uniform(Z - 1.4, T0), 0.25), (random.uniform(0.4, 0.8), random.uniform(0.3, 0.6), random.uniform(0.3, 0.5)), MAT["stone"], rz=random.uniform(0, 3), rx=random.uniform(-0.4, 0.4))
    for sx in (HX0 - 0.9, HX1 + 0.9):
        mb.lump(P(sx, Z - 0.4, 0.0), 0.75, MAT["snowB"], sub=1, jitter=0.3, squash=0.55)
        add_col(sx, Z - 0.4, 0.6, 0.6)
    # battlements and a snow cap along the top
    mb.gbox(X - 15.0, T0 - 0.05, X + 15.0, T1 + 0.05, H, H + 0.15, MAT["snow"])
    for k in range(14):
        cx = X - 14.0 + k * 2.15
        mb.gbox(cx - 0.45, T0, cx + 0.45, T1, H, H + 0.8, MAT["stone"])
        mb.gbox(cx - 0.5, T0 - 0.05, cx + 0.5, T1 + 0.05, H + 0.8, H + 0.92, MAT["snow"])
    # the gate: two stone towers and shut oak doors under an arch, barred with a beam
    for side in (-1, 1):
        x = X + side * 3.3
        mb.gbox(x - 0.6, Z - 0.3, x + 0.6, Z + 2.0, 0, 7.0, MAT["stone"])
        mb.gbox(x - 0.7, Z - 0.4, x + 0.7, Z + 2.1, 7.0, 7.2, MAT["snow"])
        mb.cone(Matrix.Translation(P(x, Z + 0.85, 7.9)), 1.05, 0.05, 1.5, ROOFS[0], 4)
        mb.cone(Matrix.Translation(P(x, Z + 0.85, 7.6)), 1.1, 0.4, 0.5, MAT["snow"], 4)
        mb.rod(P(x, Z - 0.3, 3.2), P(x, Z - 0.7, 3.4), 0.04, MAT["metal"], 4)   # lantern bracket
        mb.box(P(x, Z - 0.75, 3.15), (0.25, 0.25, 0.38), MAT["lamp"])
        add_col(x, Z + 0.4, 0.8, 7.0)
    mb.gbox(X - 2.7, Z + 0.55, X + 2.7, Z + 1.3, 4.2, 5.4, MAT["stone"])            # lintel
    for k in range(9):                                                              # arch stones
        a = math.pi * k / 8
        mb.box(P(X - math.cos(a) * 2.6, Z + 0.5, 3.4 + math.sin(a) * 0.9), (0.55, 0.5, 0.4), MAT["stone"], ry=-(a - math.pi / 2))
    for side in (-1, 1):                                                            # the two leaves
        x0, x1 = (X - 2.7, X - 0.03) if side < 0 else (X + 0.03, X + 2.7)
        mb.gbox(x0, Z + 0.75, x1, Z + 1.05, 0, 4.2, MAT["gatewood"])
        for k in range(6):
            xx = x0 + (k + 0.5) * (x1 - x0) / 6
            mb.gbox(xx - 0.03, Z + 0.72, xx + 0.03, Z + 0.76, 0.05, 4.15, MAT["plank"])
        for hh in (0.8, 2.2, 3.6):
            mb.gbox(x0 + 0.05, Z + 0.68, x1 - 0.05, Z + 0.74, hh - 0.09, hh + 0.09, MAT["metal"])
        mb.ball(P((x0 + x1) / 2 - side * 0.8, Z + 0.62, 1.7), 0.12, MAT["metal"], sub=1)   # ring handles
    mb.gbox(X - 2.9, Z + 0.45, X + 2.9, Z + 0.68, 1.95, 2.3, MAT["timber"])          # the bar across both leaves
    for side in (-1, 1):
        mb.gbox(X + side * 2.75 - 0.15, Z + 0.4, X + side * 2.75 + 0.15, Z + 0.7, 1.8, 2.45, MAT["metal"])
    mb.gbox(X - 2.8, Z - 0.4, X + 2.8, Z + 0.7, 0, 0.35, MAT["snowB"])              # snow drifted against the gate
    LAYOUT["breach"] = [round((HX0 + HX1) / 2, 2), Z]
    add_box(X - 15.0, T0, X + 15.0, T1, H)


# ---------------------------------------------------------------- ground and surroundings
def town_dist(x, z):
    d1 = math.hypot(max(0.0, abs(x) - 34), max(0.0, z - 22, -50 - z))
    d2 = math.hypot(max(0.0, -33 - x, x - 34), max(0.0, 16 - z, z - 102))
    return min(d1, d2)


def in_town(x, z, m=0.0):
    return town_dist(x, z) <= m


def height(x, z):
    d = town_dist(x, z)
    if d <= 0.0: return 0.0
    h = 1.2 * (1 - math.exp(-d / 6.0)) + 3.5 * max(0.0, noise.noise(Vector((x * 0.04, z * 0.04, 2.0)))) * min(1, d / 20)
    return h + 0.08 * noise.noise(Vector((x * 0.5, z * 0.5, 3.0)))


def ground():
    S, N = 260, 110
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=N, y_subdivisions=N, size=S, location=(0, -20, 0))
    g = C.object; g.name = "Ground"
    for v in g.data.vertices:
        wx, wy = v.co.x, v.co.y - 20
        v.co.z = height(wx, -wy)
    g.data.materials.append(MAT["snow"]); g.data.materials.append(MAT["tramp"])
    uv = g.data.uv_layers.active.data
    for p in g.data.polygons:
        p.use_smooth = True
        cx, cz = p.center.x, -(p.center.y - 20)
        idx = 0
        if -20 < cx < 20 and -22 < cz < 20: idx = 1
        elif -30 < cx < 30 and -3.5 < cz < 3.5: idx = 1
        p.material_index = idx
        for li in p.loop_indices:
            co = g.data.vertices[g.data.loops[li].vertex_index].co; uv[li].uv = (co.x / 5.0, (co.y - 20) / 5.0)
    # the zigzag road: flat strips just above the ground (crisp edges, no z-fighting: the pieces don't overlap)
    rd = MB("Road")
    for (x0, z0, x1, z1) in ROAD:
        rd.gbox(x0, z0, x1, z1, -0.2, 0.03, MAT["road"])
    rd.build(False, uv_scale=5.0)
    # far terrain
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=48, y_subdivisions=48, size=760, location=(0, -20, 0))
    f = C.object; f.name = "FarTerrain"
    for v in f.data.vertices:
        r = max(abs(v.co.x), abs(v.co.y))
        v.co.z = -3.0 if r < 125 else (9 * max(0, noise.noise(Vector((v.co.x * 0.008, v.co.y * 0.008, 5)))) + 1.5 * noise.noise(Vector((v.co.x * .03, v.co.y * .03, 6)))) * min(1, (r - 125) / 60) - 0.4
    f.data.materials.append(MAT["snow"])
    uv = f.data.uv_layers.active.data
    for p in f.data.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            co = f.data.vertices[f.data.loops[li].vertex_index].co; uv[li].uv = (co.x / 9.0, co.y / 9.0)


def pine(mb, x, z, s):
    z0 = height(x, z) - 0.1
    mb.cyl(P(x, z, z0 + 0.6 * s), 0.22 * s, 0.16 * s, 1.2 * s, MAT["wood"], 6)
    for k in range(4):
        r = (2.0 - k * 0.42) * s; hh = (2.9 - k * 0.3) * s; zc = z0 + (1.7 + k * 1.3) * s
        rot = Matrix.Rotation(random.uniform(0, 6.3), 4, "Z")
        mb.cone(Matrix.Translation(P(x, z, zc)) @ rot, r, 0.0, hh, MAT["pine"], 8)
        mb.cone(Matrix.Translation(P(x, z, zc + hh * 0.3)) @ rot, r * 0.43, 0.0, hh * 0.43, MAT["snow"], 8)


def surroundings():
    mb = MB("CityTrees")
    n = 0
    while n < 150:
        x, z = random.uniform(-110, 110), random.uniform(-120, 140)
        if in_town(x, z, 8): continue
        pine(mb, x, z, random.uniform(1.0, 2.0)); n += 1
    mb.build(False)
    # distant rooftops: silhouettes of the rest of the town
    far = MB("FarHouses")
    for k in range(60):
        x, z = random.uniform(-90, 90), random.uniform(-100, 120)
        if in_town(x, z, 14): continue
        w, d, h = random.uniform(5, 9), random.uniform(5, 8), random.uniform(4, 8)
        y0 = height(x, z)
        far.gbox(x - w / 2, z - d / 2, x + w / 2, z + d / 2, y0 - 0.5, y0 + h, WALLS[k % 6] if k % 3 else BURNT[k % 6])
        far.prism([(-(z - d / 2), y0 + h), (-(z + d / 2), y0 + h), (-z, y0 + h + d * 0.55)], x - w / 2 - 0.3, x + w / 2 + 0.3, MAT["snow"])
    far.build(False, uv_scale=4.0)


# ---------------------------------------------------------------- assemble
ground()
hb = MB("StreetHouses"); street_houses(hb); hb.build(False)
sq = MB("SquareHouses"); square_houses(sq); sq.build(False)
ru = MB("Ruins"); pr = MB("StreetProps"); street_props(pr, ru); pr.build(False); ru.build(False)
fe = MB("Festive"); sp = MB("SquareProps"); square_props(sp, fe); dais(sp); festive_square(fe); sp.build(False); fe.build(False)
pw = MB("Pawprints"); pawprints(pw); pw.build(False)
ca = MB("Castle"); castle(ca); ca.build(False, uv_scale=3.0)
sg = MB("SouthGate"); south_gate(sg); sg.build(False)
surroundings()

# ---------------------------------------------------------------- v33: split for culling
def split_faces(o, keyf, namef):
    """split a merged mesh into several objects by a per-face key; returns the new objects"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    groups = {}
    for i, f in enumerate(bm.faces): groups.setdefault(keyf(f), set()).add(i)
    out = []
    for k in sorted(groups, key=str):
        b2 = bm.copy(); b2.faces.ensure_lookup_table()
        keep = groups[k]
        bmesh.ops.delete(b2, geom=[f for i, f in enumerate(b2.faces) if i not in keep], context="FACES")
        me = bpy.data.meshes.new(namef(k)); b2.to_mesh(me); b2.free()
        for m in o.data.materials: me.materials.append(m)
        ob = bpy.data.objects.new(namef(k), me); C.collection.objects.link(ob); out.append(ob)
    bm.free()
    return out


def chunk(name, cell):
    """big merged meshes span the whole town: one piece is never frustum-culled, every light and every shadow split
    touches all of it. Cut it into cells (same faces, same materials) under an empty with the old name."""
    o = bpy.data.objects.get(name)
    if o is None: return
    o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
    o.name = name + "_src"
    parent = bpy.data.objects.new(name, None); C.collection.objects.link(parent)
    def key(f):
        c = f.calc_center_median(); return (math.floor(c.x / cell), math.floor(c.y / cell))
    for ob in split_faces(o, key, lambda k: f"{name}__{k[0] - (-50)}_{k[1] - (-50)}"):
        ob.parent = parent
    bpy.data.objects.remove(o)


# the hearth fire is its own object (the player lights it in v33)
src = bpy.data.objects["StreetHouses"]
hi = [i for i, m in enumerate(src.data.materials) if m and m.name == "HearthFlame"][0]
src.name = "StreetHouses_all"
a, b = split_faces(src, lambda f: f.material_index == hi, lambda k: "HearthFire" if k else "StreetHouses")
bpy.data.objects.remove(src)
# v35: the room's inside, its ice and its candles are separate objects (the room is frozen until the fire is lit)
src = bpy.data.objects["StreetHouses"]; src.name = "StreetHouses_all"
mn = [m.name if m else "" for m in src.data.materials]
r = LAYOUT["room"]; rx0, rx1 = min(r[0], r[2]), max(r[0], r[2]); rz0, rz1 = min(r[1], r[3]), max(r[1], r[3])
def rkey(f):
    nm = mn[f.material_index]
    if nm in ("RoomIce", "RoomSnow"): return 1
    if nm == "CandleFlame": return 2
    c = f.calc_center_median()
    if rx0 < c.x < rx1 and rz0 < -c.y < rz1 and c.z < 3.76: return 3
    return 0
split_faces(src, rkey, lambda k: ["StreetHouses", "RoomIce", "RoomCandles", "RoomInside"][k])
bpy.data.objects.remove(src)
for (nm, cell) in (("StreetHouses", 24), ("SquareHouses", 24), ("CityTrees", 36), ("Ground", 40), ("Pawprints", 30),
                   ("StreetProps", 24), ("Ruins", 30), ("Road", 30), ("FarHouses", 50), ("SquareProps", 24), ("Festive", 24)):
    chunk(nm, cell)
print("HIDDEN faces removed:", HIDDEN[0])

tris = 0
for o in bpy.data.objects:
    if o.type != "MESH": continue
    t = sum(len(p.vertices) - 2 for p in o.data.polygons); tris += t
    print(f"  {o.name:16s} {t:7d}")
print(f"CITY triangles ~{tris}")

glb = os.path.join(ROOT, "godot_game", "models", "city.glb")
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_apply=True, export_image_format="AUTO")
with open(os.path.join(ROOT, "godot_game", "data", "city_layout.json"), "w") as fh:
    json.dump(LAYOUT, fh, indent=1)
print("EXPORTED", glb, os.path.getsize(glb) // 1024, "KB")

if "--no-render" not in sys.argv:
    sc = scene
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.62, 0.75, 1)
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(55), 0, math.radians(-35)))
    C.object.data.energy = 2.2
    for name, loc, target, lens in (("city_overview", P(70, 130, 70), P(0, 40, 0), 26),
                                    ("city_top", P(1, 45.1, 200), P(1, 45, 0), 24),
                                    ("city_street", P(-16, 93, 2.0), P(-16, 70, 2.5), 22),
                                    ("city_square", P(0, 18, 3.0), P(0, -25, 6.0), 20)):
        bpy.ops.object.camera_add(location=loc); cam = C.object; sc.camera = cam
        cam.data.lens = lens; cam.data.clip_end = 1200
        t = bpy.data.objects.new("T_" + name, None); t.location = target; sc.collection.objects.link(t)
        c = cam.constraints.new("TRACK_TO"); c.target = t
        sc.render.filepath = os.path.join(ROOT, "renders", name + ".png")
        bpy.ops.render.render(write_still=True)
