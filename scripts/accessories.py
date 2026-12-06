"""Shop accessories for the Nutcracker (v2), fitted to the body measurements in nut_spec.py
(same space as nutcracker.py: faces -Y, feet at Z=0).
Every item is one object named Acc_<Id>. Materials "AccTint" / "AccTint2" are white and re-coloured in game,
so one mesh gives many colour variants (scarves, knit hats, capes, mittens...).
Usage: ./blender.sh scripts/accessories.py  -> snowfight3d/models/accessories.glb"""
import sys, os; sys.path.append(os.path.dirname(__file__))
from common import *
from parts import cyl, ball, rbox, join, lathe, tube, sweep, ripple
from nut_spec import *

reset()
M = dict(
    t1=mat("AccTint", (0.92, 0.92, 0.92), 0.85),
    t2=mat("AccTint2", (0.92, 0.92, 0.92), 0.85),
    fur=mat("AccFurBrown", (0.3, 0.19, 0.1), 1.0),
    furW=mat("AccFurWhite", (0.95, 0.95, 0.93), 1.0),
    red=mat("AccRed", (0.75, 0.04, 0.06), 0.7),
    black=mat("AccBlack", (0.02, 0.02, 0.025), 0.25),
    silver=mat("AccSilver", (0.8, 0.82, 0.85), 0.25, 1.0),
    gold=mat("AccGold", (1.0, 0.7, 0.2), 0.3, 1.0),
    orange=mat("AccHelmet", (1.0, 0.55, 0.05), 0.35),
    lens=mat("AccLens", (0.1, 0.45, 0.7), 0.05, 0.4),
    dark=mat("AccDarkLens", (0.02, 0.02, 0.03), 0.05, 0.6),
    snow=mat("AccSnow", (0.95, 0.97, 1.0), 0.8),
    leather=mat("AccLeather", (0.35, 0.2, 0.09), 0.6),
)
ice = mat("AccIce", (0.65, 0.88, 1.0), 0.05)
bs = ice.node_tree.nodes["Principled BSDF"]; bs.inputs["Emission Color"].default_value = (0.4, 0.8, 1, 1); bs.inputs["Emission Strength"].default_value = 1.2
lamp = mat("AccLamp", (1, 0.95, 0.7), 0.2)
bs = lamp.node_tree.nodes["Principled BSDF"]; bs.inputs["Emission Color"].default_value = (1, 0.9, 0.6, 1); bs.inputs["Emission Strength"].default_value = 6
M["ice"], M["lamp"] = ice, lamp
T = math.tau
R = HAT_R + 0.01          # inner radius of hat brims
Z = HAT_SEAT              # brim line (above the eyebrows)


def item(name, objs, pivot=(0, 0, 0)):
    return join(objs, "Acc_" + name, pivot)


def ring(r, z0, z1, m, segs=28, bulge=0.02, sy=1.0, center=(0, 0, 0)):
    """Rounded band (fur brim, knitted cuff) around the head/neck."""
    return lathe([(r - 0.004, z0), (r + bulge * 0.7, z0 + (z1 - z0) * 0.15), (r + bulge, (z0 + z1) / 2),
                  (r + bulge * 0.7, z1 - (z1 - z0) * 0.15), (r - 0.004, z1)], center, m, segs, sy=sy, cap=False)


def dome(r, z0, h, m, segs=28, n=10, sy=1.0, bottom=None):
    """Half-ellipsoid cap from z0 up to z0+h with base radius r."""
    prof = [(r * math.cos(k / n * math.pi / 2), z0 + h * math.sin(k / n * math.pi / 2)) for k in range(n + 1)]
    if bottom is not None: prof = [(r, bottom)] + prof
    prof[-1] = (0.0, prof[-1][1])
    return lathe(prof, (0, 0, 0), m, segs, sy=sy, cap=False)


# ================= hats (replace the shako) =================
# Ushanka: fur crown, thick turned-up brim, ear flaps outside the side hair, tie strings
crown = dome(R + 0.012, Z - 0.02, 0.215, M["fur"], n=8)
ripple(crown, 14, 0.025)
flapx = HAIR_OUT + 0.038
ush = [crown, ring(R + 0.012, Z - 0.035, Z + 0.07, M["fur"], bulge=0.035),
       rbox((0.3, 0.07, 0.15), (0, -(R + 0.05), Z + 0.07), M["fur"], 0.035, rot=(-0.25, 0, 0)),      # front flap turned up
       ball(0.038, (0, -(R + 0.092), Z + 0.085), M["red"], (1, 0.35, 1), seg=12, ring=8)]            # badge
for k in range(5):                                                                                    # star points on badge
    a = k / 5 * T
    ush.append(cyl(0.016, 0.0, 0.035, (math.sin(a) * 0.03, -(R + 0.1), Z + 0.085 + math.cos(a) * 0.03), M["red"], verts=4, rot=(0, -a, 0)))
for s in (1, -1):
    ush.append(rbox((0.06, 0.26, 0.3), (s * flapx, 0.02, Z - 0.13), M["fur"], 0.03, rot=(0, -0.08 * s, 0)))
    ush.append(tube([(s * flapx, -0.02, Z - 0.28), (s * (flapx - 0.01), -0.05, Z - 0.36), (s * (flapx - 0.03), -0.04, Z - 0.43)],
                    0.008, M["leather"], 1))
item("Ushanka", ush)

# Knit hat: ribbed dome, folded cuff in colour 2 with a stripe, pompom
kn = lathe([(R + 0.004, Z), (R + 0.006, Z + 0.06), (R - 0.01, Z + 0.15), (0.2, Z + 0.22), (0.14, Z + 0.28), (0.07, Z + 0.31), (0.0, Z + 0.315)],
           (0, 0, 0), M["t1"], 32, cap=False)
ripple(kn, 24, 0.022)
cuff = ring(R + 0.008, Z - 0.03, Z + 0.085, M["t2"], segs=32, bulge=0.018)
ripple(cuff, 48, 0.02)
stripe = lathe([(R + 0.009, Z + 0.1), (R + 0.006, Z + 0.135)], (0, 0, 0), M["t2"], 32, cap=False)
ripple(stripe, 24, 0.022)
pom = ball(0.075, (0, 0, Z + 0.36), M["t2"], seg=16, ring=10)
ripple(pom, 11, 0.12)
item("KnitHat", [kn, cuff, stripe, pom])

# Miner helmet: shell, brim, crest, lamp with glowing glass
mh = [dome(R + 0.02, Z - 0.01, 0.24, M["orange"], n=8, sy=1.05),
      lathe([(R + 0.01, Z - 0.01), (R + 0.075, Z - 0.03), (R + 0.075, Z - 0.012), (R + 0.01, Z + 0.006)], (0, 0, 0), M["orange"], 28, sy=1.05, cap=False),
      tube([(0, -(R + 0.02) * 1.05 + 0.02, Z + 0.08), (0, -0.2, Z + 0.18), (0, -0.08, Z + 0.235), (0, 0.08, Z + 0.235),
            (0, 0.2, Z + 0.18), (0, (R + 0.02) * 1.05 - 0.02, Z + 0.08)], 0.022, M["orange"], 2),
      cyl(0.065, 0.075, 0.09, (0, -(R + 0.045) * 1.05, Z + 0.1), M["silver"], verts=18, rot=(math.pi / 2, 0, 0)),
      cyl(0.056, 0.056, 0.02, (0, -(R + 0.09) * 1.05, Z + 0.1), M["lamp"], verts=18, rot=(math.pi / 2, 0, 0)),
      rbox((0.06, 0.04, 0.08), (0, -(R + 0.01) * 1.05, Z + 0.06), M["black"], 0.01)]
item("MinerHelmet", mh)

# Top hat: slightly flared crown, curled brim, coloured band with a bow
th = [lathe([(0.0, Z + 0.02), (0.205, Z + 0.02), (0.2, Z + 0.25), (0.218, Z + 0.46), (0.0, Z + 0.46)], (0, 0, 0), M["black"], 28),
      lathe([(0.2, Z + 0.035), (0.3, Z + 0.03), (0.33, Z + 0.06), (0.318, Z + 0.07), (0.295, Z + 0.045), (0.2, Z + 0.05)],
            (0, 0, 0), M["black"], 28, sy=0.95, cap=False),
      ring(0.204, Z + 0.06, Z + 0.135, M["t1"], bulge=0.006),
      ball(0.045, (0.2, -0.05, Z + 0.1), M["t1"], (0.5, 1.2, 0.8), seg=12, ring=8),
      ball(0.045, (0.2, 0.05, Z + 0.1), M["t1"], (0.5, 1.2, 0.8), seg=12, ring=8),
      ball(0.025, (0.21, 0.0, Z + 0.1), M["t1"], seg=10, ring=6)]
item("TopHat", th)

# Ice crown: band sitting on the head top, alternating icicle spikes, gems
cr = [ring(R - 0.02, Z + 0.0, Z + 0.09, M["ice"], segs=32, bulge=0.012)]
for k in range(10):
    a = k / 10 * T; h = 0.17 if k % 2 == 0 else 0.1
    cr.append(cyl(0.042, 0.0, h, (math.sin(a) * (R - 0.012), -math.cos(a) * (R - 0.012), Z + 0.09 + h / 2), M["ice"], verts=5))
    if k % 2 == 0:
        cr.append(ball(0.022, (math.sin(a) * (R + 0.0), -math.cos(a) * (R + 0.0), Z + 0.045), M["lens"], (1, 1, 1.2), seg=10, ring=6))
item("IceCrown", cr)

# ================= neck =================
# chunky scarf: two knitted rolls around neck and beard, a knot and two tails down the chest
SC_C, SC_RX, SC_RY = (0, -0.012, 0), 0.24, 0.262 / 0.24
sc = []
for z0, z1, mm in ((1.565, 1.645, M["t1"]), (1.63, 1.715, M["t1"])):
    o = lathe([(SC_RX - 0.02, z0), (SC_RX + 0.012, z0 + 0.012), (SC_RX + 0.022, (z0 + z1) / 2), (SC_RX + 0.012, z1 - 0.012), (SC_RX - 0.02, z1)],
              SC_C, mm, 32, sy=SC_RY, cap=False)
    sc.append(ripple(o, 30, 0.018, center=SC_C[:2]))
sc.append(ring(SC_RX + 0.016, 1.6, 1.618, M["t2"], segs=32, bulge=0.012, sy=SC_RY, center=SC_C))
sc.append(ring(SC_RX + 0.016, 1.668, 1.686, M["t2"], segs=32, bulge=0.012, sy=SC_RY, center=SC_C))
kx = 0.13
kz = 1.585
sc.append(ball(0.065, (kx, front_y(1.55, 0.06) - 0.03, kz), M["t1"], (1.1, 0.75, 0.9), seg=14, ring=8))        # knot
for i, (dx, ln, tw) in enumerate(((0.0, 0.42, 0.06), (0.075, 0.34, -0.04))):
    pts = []
    for k in range(7):
        z = kz - 0.03 - ln * k / 6
        x = kx + dx + tw * math.sin(k / 6 * 2.2)
        pts.append((x, front_y(z, 0.03 + 0.008 * i) if z > 0.95 else front_y(0.95, 0.03), z))
    sc.append(sweep(pts, lambda u: 0.058 - 0.008 * u, 0.012, M["t1"]))
    end = pts[-1]
    sc.append(sweep([(end[0], end[1], end[2] + 0.07), (end[0], end[1], end[2] + 0.04)], 0.06, 0.015, M["t2"]))   # stripe
    for f in range(5):                                                                                               # fringe
        fx = end[0] - 0.04 + f * 0.02
        sc.append(cyl(0.007, 0.007, 0.05, (fx, end[1], end[2] - 0.03), M["t2"], verts=5))
item("Scarf", sc)

# ================= face =================
# ski goggles: two framed lenses, nose bridge, strap all around the head outside the hair
lz, ly = EYE_Z + 0.004, FACE_Y - 0.032
g = []
for s in (1, -1):
    g += [lathe([(0.0, -0.016), (0.074, -0.016), (0.074, 0.018), (0.06, 0.022), (0.0, 0.022)], (0, 0, 0), M["silver"], 20),
          lathe([(0.0, 0.0), (0.06, 0.0), (0.06, 0.012), (0.0, 0.03)], (0, 0, 0), M["lens"], 20)]
    for o in g[-2:]:
        o.rotation_euler.x = math.pi / 2; o.location = (EYE_X * s, ly, lz)
g.append(rbox((0.06, 0.03, 0.03), (0, ly + 0.002, lz + 0.01), M["silver"], 0.01))
sx, sb = HAIR_OUT + 0.014, HAIR_BACK + 0.012
g.append(sweep([(0.15, ly + 0.01, lz), (sx - 0.01, -0.13, lz), (sx, 0.0, lz), (sx - 0.02, 0.15, lz), (0.12, sb - 0.01, lz),
                (0, sb, lz), (-0.12, sb - 0.01, lz), (-(sx - 0.02), 0.15, lz), (-sx, 0.0, lz), (-(sx - 0.01), -0.13, lz),
                (-0.15, ly + 0.01, lz)], 0.032, 0.006, M["t1"] if False else M["black"], out=lambda p: (p[0], p[1], 0)))
item("Goggles", g)

# sunglasses: dark rounded lenses, thin frame, arms that tuck into the side hair
sg = [rbox((0.06, 0.02, 0.018), (0, FACE_Y - 0.03, EYE_Z + 0.012), M["black"], 0.006)]
for s in (1, -1):
    l = rbox((0.13, 0.02, 0.085), (EYE_X * s, FACE_Y - 0.03, EYE_Z), M["dark"], 0.035)
    l.modifiers["Bevel"].segments = 4
    fr = rbox((0.144, 0.014, 0.1), (EYE_X * s, FACE_Y - 0.024, EYE_Z), M["black"], 0.04)
    fr.modifiers["Bevel"].segments = 4
    sg += [l, fr,
           tube([(s * 0.155, FACE_Y - 0.025, EYE_Z + 0.02), (s * (HEAD_HX + 0.012), -0.12, EYE_Z + 0.02),
                 (s * (HEAD_HX + 0.016), 0.0, EYE_Z + 0.01)], 0.008, M["black"], 1)]
item("Sunglasses", sg)

# earmuffs: fluffy muffs outside the side hair, band hugging the top of the head
mx = HAIR_OUT + 0.04
em = [tube([(mx - 0.01, 0.0, 1.88), (mx - 0.02, 0.0, 1.97), (0.2, 0.0, HEAD_Z1 + 0.025), (0.1, 0.0, HEAD_Z1 + 0.04), (0, 0.0, HEAD_Z1 + 0.042),
            (-0.1, 0.0, HEAD_Z1 + 0.04), (-0.2, 0.0, HEAD_Z1 + 0.025), (-(mx - 0.02), 0.0, 1.97), (-(mx - 0.01), 0.0, 1.88)], 0.016, M["silver"], 2)]
for s in (1, -1):
    em += [ripple(ball(0.1, (s * mx, 0.0, 1.82), M["t1"], (0.55, 1, 1.1), seg=18, ring=10), 16, 0.05, center=(s * mx, 0.0)),
           cyl(0.06, 0.06, 0.02, (s * (mx - 0.04), 0.0, 1.82), M["silver"], verts=16, rot=(0, math.pi / 2, 0))]
item("Earmuffs", em)

# ================= back =================
# cape: hangs from the shoulders behind the arms, lining in colour 2, cords to the collar
cp = [(0.2, 1.645), (0.27, 1.615), (0.315, 1.55), (0.33, 1.45), (0.345, 1.25), (0.39, 1.0), (0.435, 0.8), (0.455, 0.64)]
A0, A1 = T / 2 - 1.12, T / 2 + 1.12
cape = lathe(cp, (0, 0, 0), M["t1"], 22, sy=SY, a0=A0, a1=A1, cap=False)
ripple(cape, 9, 0.03, z1=1.2)
lining = lathe([(r - 0.008, z) for r, z in cp], (0, 0, 0), M["t2"], 22, sy=SY, a0=A0, a1=A1, cap=False)
ripple(lining, 9, 0.03, z1=1.2)
capeo = [cape, lining,
         lathe([(0.19, 1.635), (0.205, 1.675), (0.18, 1.71)], (0, 0, 0), M["t1"], 22, sy=SY, a0=A0 - 0.3, a1=A1 + 0.3, cap=False)]   # collar
for s in (1, -1):
    a = A0 if s > 0 else A1
    ex, ey = math.sin(a) * 0.22, -math.cos(a) * 0.22 * SY
    capeo.append(tube([(ex, ey, 1.635), (s * 0.17, -0.04, 1.65), (s * 0.12, -0.15, 1.64)], 0.012, M["gold"], 1))
    capeo.append(ball(0.03, (s * 0.12, -0.15, 1.64), M["gold"], seg=12, ring=8))
item("Cape", capeo)

# backpack: rounded leather pack flush with the back, coloured flap and pocket, snowballs, straps over the shoulders
by = back_y(1.25)
pk = rbox((0.36, 0.2, 0.42), (0, by + 0.1, 1.24), M["leather"], 0.06)
pk.modifiers["Bevel"].segments = 3
bp = [pk,
      rbox((0.37, 0.21, 0.13), (0, by + 0.105, 1.44), M["t1"], 0.04),                           # flap
      rbox((0.24, 0.06, 0.16), (0, by + 0.215, 1.15), M["t1"], 0.03),                           # pocket
      rbox((0.05, 0.02, 0.06), (0, by + 0.247, 1.2), M["gold"], 0.008),                         # buckle
      ball(0.085, (-0.09, by + 0.11, 1.53), M["snow"]), ball(0.085, (0.08, by + 0.12, 1.535), M["snow"]),
      ball(0.08, (0.0, by + 0.09, 1.6), M["snow"])]
for s in (1, -1):
    pts = [(s * 0.12, by + 0.01, 1.42), (s * 0.15, back_y(1.55, 0.012), 1.55), (s * 0.17, 0.1, 1.625), (s * 0.175, -0.05, 1.63),
           (s * 0.18, front_y(1.55, 0.012), 1.55)] + [(s * (0.18 + 0.03 * (1.45 - z)), front_y(z, 0.012), z) for z in (1.45, 1.33, 1.2)]
    pts.append(on_torso(s * 1.15, 1.12, 0.012)); pts.append(on_torso(s * 1.9, 1.1, 0.012)); pts.append((s * 0.14, by + 0.01, 1.08))
    bp.append(sweep(pts, 0.024, 0.007, M["leather"]))
item("Backpack", bp)

# ================= hands (one object per arm; the game parents them to ArmL / ArmR) =================
for s, nm in ((1, "MittenL"), (-1, "MittenR")):
    x = SHOULDER_X * s; inn = -s
    mt = [ball(0.104, (x + inn * 0.008, -0.005, HAND_Z - 0.02), M["t1"], (0.95, 1.1, 1.2), seg=18, ring=12),
          ball(0.046, (x + inn * 0.05, -0.08, HAND_Z - 0.005), M["t1"], (1, 1, 1.35), seg=12, ring=8),
          ripple(lathe([(0.083, 0.985), (0.094, 0.995), (0.096, 1.04), (0.088, 1.05)], (x, 0, 0), M["t2"], 22, cap=False), 22, 0.04, center=(x, 0)),
          ripple(ball(0.034, (x + s * 0.06, 0.0, HAND_Z + 0.07), M["t2"], (0.8, 1.6, 0.5), seg=12, ring=6), 6, 0.0)]
    item(nm, mt, (x, 0, SHOULDER_Z))


# =====================================================================================================
# v3: every shop item has its own model (no more recoloured copies)
# =====================================================================================================
def emis(name, rgb, strength=2.0, rough=0.3):
    m = mat(name, rgb, rough)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Emission Color"].default_value = (*rgb, 1); bsdf.inputs["Emission Strength"].default_value = strength
    return m

M["tinsel"] = mat("AccTinsel", (0.08, 0.5, 0.22), 0.35, 0.8)
BULBS = [emis("AccBulbRed", (1, 0.12, 0.1)), emis("AccBulbGold", (1, 0.75, 0.2)), emis("AccBulbBlue", (0.25, 0.5, 1)),
         emis("AccBulbPink", (1, 0.35, 0.7))]

# ---- Chullo: Andean knit hat with ear flaps and braids, no cuff, small tassel on top
ch = lathe([(R + 0.004, Z - 0.02), (R + 0.006, Z + 0.05), (R - 0.01, Z + 0.14), (0.19, Z + 0.22), (0.12, Z + 0.285), (0.05, Z + 0.31),
            (0.0, Z + 0.315)], (0, 0, 0), M["t1"], 32, cap=False)
ripple(ch, 24, 0.018)
chl = [ch]
for zz in (Z + 0.035, Z + 0.125):
    chl.append(ripple(lathe([(R + 0.011, zz), (R + 0.011, zz + 0.022)], (0, 0, 0), M["t2"], 32, cap=False), 24, 0.02))
for k in range(14):                                                                     # row of knitted diamonds
    a = k / 14 * T; rr = R + 0.016
    chl.append(ball(0.022, (math.sin(a) * rr, -math.cos(a) * rr, Z + 0.08), M["t2"], (1, 0.4, 1.5), seg=8, ring=6))
fx = HAIR_OUT + 0.03
for s in (1, -1):
    chl.append(ripple(ball(0.1, (s * fx, 0.0, Z - 0.1), M["t1"], (0.32, 1.0, 1.25), seg=16, ring=10), 10, 0.03, center=(s * fx, 0.0)))
    braid = [(s * fx, 0.0, Z - 0.21)] + [(s * (fx + 0.012 * math.sin(k * 1.7)), 0.012 * math.cos(k * 1.7), Z - 0.21 - 0.045 * k) for k in range(1, 6)]
    chl.append(tube(braid, 0.014, M["t2"], 2))
    chl.append(cyl(0.004, 0.03, 0.06, (s * fx, 0.0, Z - 0.21 - 0.045 * 5 - 0.03), M["t2"], verts=8))
chl.append(tube([(0, 0, Z + 0.31), (0.01, 0.0, Z + 0.37)], 0.012, M["t2"], 1))
chl.append(ripple(ball(0.035, (0.01, 0.0, Z + 0.395), M["t2"], seg=12, ring=8), 8, 0.15))
item("Chullo", chl)

# ---- Snood: one fat cable-knit loop high on the neck + a second loop draped over the chest
SN = 0.25
sn = lathe([(SN - 0.02 + 0.075 * math.cos(math.radians(t)), 1.635 + 0.08 * math.sin(math.radians(t))) for t in range(-100, 101, 20)],
           SC_C, M["t1"], 36, sy=SC_RY, cap=False)
ripple(sn, 18, 0.035, center=SC_C[:2])
loop = []
for k in range(33):
    a = k / 32 * T
    loop.append((math.sin(a) * 0.3, -math.cos(a) * 0.3 * 1.12 - 0.01, 1.6 - 0.13 * max(0.0, math.cos(a)) ** 1.5))
snl = [sn, tube(loop, 0.05, M["t1"], 3, closed=True)]
for k in range(16):                                                                     # cable twists on the draped loop
    a = (k + 0.5) / 16 * T
    snl.append(ball(0.04, (math.sin(a) * 0.3, -math.cos(a) * 0.3 * 1.12 - 0.01, 1.6 - 0.13 * max(0.0, math.cos(a)) ** 1.5 + 0.03),
                    M["t1"], (1.2, 1.2, 0.6), seg=10, ring=6))
item("Snood", snl)

# ---- Garland: green tinsel around the shoulders with glowing bulbs and a gold star in front
gpath = []
for k in range(41):
    a = k / 40 * T
    gpath.append((math.sin(a) * 0.3, -math.cos(a) * 0.29 * 1.12, 1.58 - 0.09 * max(0.0, math.cos(a)) ** 2))
gl = [tube(gpath, 0.022, M["tinsel"], 2, closed=True)]
for i, p in enumerate(gpath[:-1]):
    gl.append(ripple(ball(0.034, p, M["tinsel"], seg=8, ring=6), 6, 0.35))
for k in range(9):
    i = int(k / 9 * 40) + 2
    p = gpath[i]
    gl.append(cyl(0.012, 0.012, 0.022, (p[0], p[1], p[2] - 0.035), M["silver"], verts=8))
    gl.append(ball(0.03, (p[0], p[1], p[2] - 0.065), BULBS[k % 4], (1, 1, 1.35), seg=12, ring=8))
sp = gpath[20 if False else 0]
st = (0, -0.29 * 1.12 - 0.03, 1.49)
for k in range(10):
    a = k / 10 * T; rr = 0.07 if k % 2 == 0 else 0.035
    gl.append(cyl(0.022, 0.0, rr, (math.sin(a) * rr / 2, st[1], st[2] + math.cos(a) * rr / 2), M["gold"], verts=4, rot=(0, -a, 0)))
gl.append(ball(0.03, st, M["gold"], (1, 0.5, 1), seg=12, ring=8))
item("Garland", gl)

# ---- Order sash: broad ribbon from the right shoulder to the left hip, gold edging, big star of the order
pts, edge = [], []
n = 28
for k in range(n + 1):
    a = -1.55 + (2 * math.pi) * k / n
    t = (a + 1.55) / (2 * math.pi)
    z = 1.55 - 0.53 * (t / 0.48) if t < 0.48 else 1.02 + 0.53 * ((t - 0.48) / 0.52)
    pts.append(on_torso(a, z, 0.03))
rb = [sweep(pts, 0.05, 0.006, M["t1"], closed=True)]
for off in (0.052, -0.052):
    rb.append(sweep([(p[0], p[1], p[2] + off) for p in pts], 0.007, 0.008, M["t2"], closed=True))
oc = on_torso(1.15, 1.08, 0.05)
for k in range(16):
    a = k / 16 * T; rr = 0.1 if k % 2 == 0 else 0.055
    o = cyl(0.03, 0.0, rr, (0, 0, 0), M["gold"], verts=4)
    o.rotation_euler = (0, -a, 0); o.location = (oc[0] + math.sin(a) * rr / 2 * 0.3, oc[1], oc[2] + math.cos(a) * rr / 2)
    rb.append(o)
rb.append(ball(0.04, oc, M["t2"], (1, 0.5, 1), seg=14, ring=8))
rb.append(ball(0.06, (oc[0], oc[1] + 0.004, oc[2]), M["gold"], (1, 0.25, 1), seg=16, ring=8))
for k in range(8):
    a = k / 8 * T; rr = 0.1 if k % 2 == 0 else 0.06
    rb.append(cyl(0.028, 0.0, rr, (oc[0] + math.sin(a) * rr / 2 * 0.55, oc[1] + 0.002, oc[2] + math.cos(a) * rr / 2), M["gold"], verts=4,
                  rot=(0, -a, 0)))
item("OrderSash", rb)

# ---- Fluffy boa: a fat fur rope round the shoulders, both ends hanging down the front
bo = []
for k in range(36):
    a = k / 36 * T
    p = (math.sin(a) * 0.29, -math.cos(a) * 0.28 * 1.12, 1.6 - 0.05 * max(0.0, math.cos(a)))
    bo.append(ripple(ball(0.065, p, M["t1"], (1.1, 1.1, 0.95), seg=12, ring=8), 9, 0.25))
for s in (1, -1):
    for k in range(5):
        z = 1.5 - 0.055 * k
        bo.append(ripple(ball(0.06 - 0.004 * k, (s * (0.11 + 0.01 * k), front_y(z, 0.06), z), M["t1"], seg=12, ring=8), 9, 0.25))
item("FurBoa", bo)

# ---- Carnival mask: gilded eye rims, velvet half-mask, a plume of feathers at one side, ribbon behind
cm = []
for s in (1, -1):
    o = lathe([(0.05, -0.01), (0.068, -0.006), (0.068, 0.008), (0.05, 0.012)], (0, 0, 0), M["gold"], 22, cap=False)
    o.rotation_euler.x = math.pi / 2; o.location = (EYE_X * s, FACE_Y - 0.03, EYE_Z)
    cm.append(o)
up = [(-0.205, -0.11, EYE_Z + 0.02), (-0.16, FACE_Y - 0.02, EYE_Z + 0.06), (-0.09, FACE_Y - 0.03, EYE_Z + 0.08), (0, FACE_Y - 0.032, EYE_Z + 0.065),
      (0.09, FACE_Y - 0.03, EYE_Z + 0.08), (0.16, FACE_Y - 0.02, EYE_Z + 0.06), (0.205, -0.11, EYE_Z + 0.02)]
lo = [(-0.2, -0.11, EYE_Z - 0.02), (-0.15, FACE_Y - 0.02, EYE_Z - 0.06), (-0.06, FACE_Y - 0.03, EYE_Z - 0.06), (0, FACE_Y - 0.04, EYE_Z - 0.03),
      (0.06, FACE_Y - 0.03, EYE_Z - 0.06), (0.15, FACE_Y - 0.02, EYE_Z - 0.06), (0.2, -0.11, EYE_Z - 0.02)]
cm.append(sweep(up, 0.03, 0.008, M["t1"], out=lambda p: (0, -1, 0.2)))
cm.append(sweep(lo, 0.022, 0.008, M["t1"], out=lambda p: (0, -1, -0.1)))
for s in (1, -1):
    cm.append(ball(0.03, (s * 0.205, -0.11, EYE_Z), M["t1"], (0.6, 1, 1.4), seg=10, ring=8))
    cm.append(tube([(s * 0.2, -0.1, EYE_Z), (s * (HEAD_HX + 0.016), 0.0, EYE_Z), (s * 0.15, HEAD_HY + 0.03, EYE_Z)], 0.007, M["black"], 1))
for k, (dx, h, mm) in enumerate(((0.0, 0.3, M["t2"]), (0.04, 0.24, M["t1"]), (-0.03, 0.22, M["t2"]))):
    root = (0.21, -0.11, EYE_Z + 0.05)
    cm.append(sweep([root, (0.25 + dx, -0.1, EYE_Z + h * 0.5), (0.27 + dx * 2, -0.08, EYE_Z + h)],
                    lambda u: 0.012 + 0.03 * math.sin(min(u, 0.95) * math.pi), 0.005, mm, out=lambda p: (0, -1, 0)))
cm.append(ball(0.028, (0.21, -0.115, EYE_Z + 0.04), M["gold"], seg=12, ring=8))
item("CarnivalMask", cm)

# ---- Royal mantle: long velvet mantle, ermine collar with black tails, gold chain clasp, gold hem
mp = [(0.2, 1.645), (0.285, 1.615), (0.34, 1.54), (0.36, 1.4), (0.41, 1.0), (0.48, 0.65), (0.53, 0.36)]
B0, B1 = T / 2 - 1.35, T / 2 + 1.35
mant = lathe(mp, (0, 0, 0), M["t1"], 28, sy=SY, a0=B0, a1=B1, cap=False)
ripple(mant, 12, 0.03, z1=1.25)
ml = [mant, lathe([(r - 0.045, z) for r, z in mp], (0, 0, 0), M["dark"], 28, sy=SY, a0=B0, a1=B1, cap=False)]
ml.append(tube([(math.sin(a) * 0.535, -math.cos(a) * 0.535 * SY, 0.36) for a in [B0 + (B1 - B0) * k / 20 for k in range(21)]], 0.016, M["t2"], 1))
erm = lathe([(0.18, 1.6), (0.3, 1.6), (0.36, 1.55), (0.37, 1.5), (0.33, 1.46)], (0, 0, 0), M["furW"], 32, sy=SY, a0=B0 - 0.5, a1=B1 + 0.5, cap=False)
ripple(erm, 20, 0.04)
ml.append(erm)
for k in range(12):
    a = B0 - 0.4 + (B1 - B0 + 0.8) * k / 11
    ml.append(ball(0.016, (math.sin(a) * 0.35, -math.cos(a) * 0.35 * SY, 1.52 + 0.02 * (k % 2)), M["black"], (1, 1, 1.8), seg=8, ring=6))
for s in (1, -1):
    a = B0 - 0.45 if s > 0 else B1 + 0.45
    ml.append(cyl(0.035, 0.035, 0.012, (math.sin(a) * 0.3, -math.cos(a) * 0.3 * SY - 0.01, 1.55), M["t2"], verts=16, rot=(math.pi / 2, 0, 0)))
ml.append(tube([(math.sin(B0 - 0.45) * 0.3, -math.cos(B0 - 0.45) * 0.3 * SY - 0.02, 1.55), (0, front_y(1.5, 0.05), 1.49),
                (math.sin(B1 + 0.45) * 0.3, -math.cos(B1 + 0.45) * 0.3 * SY - 0.02, 1.55)], 0.009, M["t2"], 1))
item("Mantle", ml)

# ---- hands: fur-cuff leather gloves (with fingers) and ice gauntlets (crystal spikes)
for s, nm in ((1, "FurGloveL"), (-1, "FurGloveR")):
    x = SHOULDER_X * s; inn = -s
    gv = [ball(0.098, (x + inn * 0.008, -0.005, HAND_Z - 0.01), M["t1"], (0.9, 1.05, 1.05), seg=18, ring=12)]
    for k in range(4):
        fy_ = -0.055 + k * 0.036
        gv.append(tube([(x + inn * 0.01, fy_, HAND_Z - 0.08), (x + inn * 0.02, fy_ - 0.01, HAND_Z - 0.14), (x + inn * 0.035, fy_ - 0.02, HAND_Z - 0.17)],
                       0.019, M["t1"], 2))
    gv.append(tube([(x + inn * 0.06, -0.06, HAND_Z - 0.02), (x + inn * 0.085, -0.08, HAND_Z - 0.07)], 0.021, M["t1"], 2))
    gv.append(ripple(lathe([(0.085, 0.975), (0.118, 0.99), (0.122, 1.04), (0.09, 1.065)], (x, 0, 0), M["furW"], 24, cap=False), 16, 0.12,
                     center=(x, 0)))
    gv.append(tube([(x + s * 0.0, -0.09, HAND_Z + 0.02), (x, -0.1, HAND_Z - 0.03)], 0.006, M["gold"], 1))
    item(nm, gv, (x, 0, SHOULDER_Z))
# =====================================================================================================
# v4 (game version 31): reworked Santa hat, wings and ice gauntlets; new hats and back items
# =====================================================================================================
M["red2"] = mat("AccRedVelvet", (0.62, 0.03, 0.06), 0.8)
M["green"] = mat("AccElfGreen", (0.1, 0.5, 0.2), 0.7)
M["brown"] = mat("AccAntler", (0.36, 0.22, 0.11), 0.8)
M["tin"] = mat("AccTin", (0.72, 0.76, 0.82), 0.4, 0.55)
M["steel"] = mat("AccSteel", (0.8, 0.82, 0.86), 0.3, 0.6)
M["burlap"] = mat("AccBurlap", (0.62, 0.45, 0.26), 1.0)
M["plum"] = mat("AccPlum", (0.12, 0.025, 0.09), 0.5)
M["needle"] = mat("AccNeedle", (0.06, 0.32, 0.14), 0.8)
M["ruby"] = emis("AccRuby", (0.85, 0.03, 0.12), 1.2, 0.1)
M["sapph"] = emis("AccSapphire", (0.1, 0.3, 0.95), 1.2, 0.1)
M["flame"] = emis("AccFlame", (1.0, 0.55, 0.12), 6.0)
M["berry"] = mat("AccBerry", (0.85, 0.05, 0.08), 0.3)
M["holly"] = mat("AccHolly", (0.08, 0.4, 0.15), 0.45)


def spin(o, rot, pivot):
    """Rotate a part's mesh about its own centre (ball() bakes the location, so rotation_euler would turn it about the world origin)."""
    from mathutils import Euler, Vector
    R_ = Euler(rot).to_matrix(); pv = Vector(pivot)
    for v in o.data.vertices: v.co = pv + R_ @ (v.co - pv)
    return o


def circle(c, r, n=24, plane="xz"):
    """Points of a circle around centre c, in the XZ plane (faces front/back) or XY plane (horizontal)."""
    out = []
    for k in range(n):
        a = k / n * T
        out.append((c[0] + math.cos(a) * r, c[1], c[2] + math.sin(a) * r) if plane == "xz" else (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, c[2]))
    return out


def gear(c, r, m, teeth=10, depth=0.012):
    """A cog facing front (-Y): rim, spokes, teeth."""
    g = [tube(circle(c, r * 0.78, 28), r * 0.16, m, 2, closed=True), cyl(r * 0.25, r * 0.25, depth * 2, c, m, verts=12, rot=(math.pi / 2, 0, 0))]
    for k in range(3):
        a = k / 3 * math.pi
        g.append(rbox((r * 1.5, depth * 1.6, r * 0.14), c, m, 0.0, rot=(0, a, 0)))
    for k in range(teeth):
        a = k / teeth * T
        g.append(rbox((r * 0.22, depth * 2, r * 0.26), (c[0] + math.cos(a) * r * 1.0, c[1], c[2] + math.sin(a) * r * 1.0), m, 0.004, rot=(0, -a + math.pi / 2, 0)))
    return g


def holly(c, m_leaf, m_berry, flip=1):
    h = []
    for k, (dx, dz, rz) in enumerate(((0.0, 0.0, 0.5), (0.05, 0.02, -0.4), (-0.03, 0.035, 1.3))):
        q = (c[0] + dx * flip, c[1], c[2] + dz)
        h.append(spin(ball(0.04, q, m_leaf, (1.7, 0.35, 0.7), seg=10, ring=6), (0, rz * flip, 0), q))
    for k in range(3):
        h.append(ball(0.017, (c[0] + (0.012 * k - 0.012) * flip, c[1] - 0.02, c[2] + 0.01 + 0.012 * (k % 2)), m_berry, seg=10, ring=6))
    return h


# ---- Santa hat (reworked): plush cuff, tall soft cone flopping back and to the side, big fluffy pompom
santa = [ripple(ring(R + 0.012, Z - 0.035, Z + 0.1, M["furW"], segs=36, bulge=0.04), 22, 0.035)]
cone = lathe([(R + 0.004, Z + 0.06), (R - 0.004, Z + 0.14), (0.205, Z + 0.22), (0.15, Z + 0.3), (0.09, Z + 0.36), (0.0, Z + 0.39)],
             (0, 0, 0), M["red2"], 32, cap=False)
ripple(cone, 7, 0.05, z0=Z + 0.08)
santa.append(cone)
tail = [(0.0, 0.01, Z + 0.36), (0.07, 0.06, Z + 0.43), (0.16, 0.12, Z + 0.43), (0.24, 0.16, Z + 0.36), (0.28, 0.17, Z + 0.27)]
santa.append(tube(tail, 0.06, M["red2"], 3, taper=None))
for k, p in enumerate(tail[1:]):
    santa.append(ball(0.07 - 0.009 * k, p, M["red2"], seg=14, ring=8))
pom = ball(0.085, (0.29, 0.175, Z + 0.21), M["furW"], seg=18, ring=12)
santa.append(ripple(pom, 13, 0.14, center=(0.29, 0.175)))
item("SantaHat", santa)

# ---- Tubeteika: low four-sided embroidered skullcap, dark velvet with white "pepper" motifs
tb = [lathe([(R + 0.006, Z - 0.035), (R + 0.012, Z + 0.03), (R + 0.004, Z + 0.09), (0.2, Z + 0.115), (0.0, Z + 0.125)],
            (0, 0, 0), M["t1"], 4 * 8, cap=False)]
ripple(tb[0], 4, 0.045)
tb.append(ring(R + 0.012, Z - 0.04, Z - 0.005, M["t2"], segs=32, bulge=0.008))
for k in range(4):
    a = k / 4 * T + T / 8
    rr = R + 0.022
    p = (math.sin(a) * rr, -math.cos(a) * rr, Z + 0.035)
    tb.append(spin(ball(0.045, p, M["t2"], (1.1, 0.25, 0.6), seg=12, ring=8), (0, 0, a), p))
    for j in (-1, 1):
        b = a + j * 0.32
        tb.append(ball(0.016, (math.sin(b) * rr, -math.cos(b) * rr, Z + 0.06), M["t2"], seg=8, ring=6))
for k in range(4):                                                                                      # seams from rim to top
    a = k / 4 * T
    tb.append(tube([(math.sin(a) * (R + 0.016), -math.cos(a) * (R + 0.016), Z + 0.0), (math.sin(a) * (R + 0.012), -math.cos(a) * (R + 0.012), Z + 0.085),
                    (math.sin(a) * 0.12, -math.cos(a) * 0.12, Z + 0.122)], 0.006, M["t2"], 1))
item("Tubeteika", tb)

# ---- Royal crown: red velvet cap, ermine rim, gold band with gems, eight arches of points with pearls, orb and cross
cw = [ripple(ring(R + 0.006, Z - 0.035, Z + 0.035, M["furW"], segs=36, bulge=0.03), 20, 0.03),
      dome(R - 0.02, Z + 0.02, 0.2, M["red2"], n=8)]
for k in range(16):
    a = k / 16 * T
    cw.append(ball(0.011, (math.sin(a) * (R + 0.03), -math.cos(a) * (R + 0.03), Z + 0.0 + 0.012 * (k % 2)), M["black"], (1, 1, 1.6), seg=8, ring=6))
cw.append(lathe([(R + 0.008, Z + 0.03), (R + 0.016, Z + 0.05), (R + 0.016, Z + 0.1), (R + 0.006, Z + 0.11)], (0, 0, 0), M["gold"], 36, cap=False))
for k in range(8):
    a = k / 8 * T; rr = R + 0.02
    cw.append(ball(0.02, (math.sin(a) * rr, -math.cos(a) * rr, Z + 0.075), M["ruby"] if k % 2 == 0 else M["sapph"], (1, 0.6, 1.2), seg=10, ring=6))
    cw.append(cyl(0.034, 0.0, 0.11, (math.sin(a) * (R + 0.01), -math.cos(a) * (R + 0.01), Z + 0.16), M["gold"], verts=4, rot=(0, 0, -a)))
    cw.append(ball(0.016, (math.sin(a) * (R + 0.01), -math.cos(a) * (R + 0.01), Z + 0.225), M["furW"], seg=10, ring=6))
for k in range(4):                                                                                       # arches up to the orb
    a = k / 4 * T
    cw.append(tube([(math.sin(a) * (R + 0.012), -math.cos(a) * (R + 0.012), Z + 0.1), (math.sin(a) * 0.18, -math.cos(a) * 0.18, Z + 0.24),
                    (math.sin(a) * 0.07, -math.cos(a) * 0.07, Z + 0.3), (0, 0, Z + 0.31)], 0.012, M["gold"], 2))
cw += [ball(0.04, (0, 0, Z + 0.34), M["gold"], seg=14, ring=10), rbox((0.016, 0.016, 0.09), (0, 0, Z + 0.41), M["gold"], 0.004),
       rbox((0.06, 0.016, 0.016), (0, 0, Z + 0.42), M["gold"], 0.004)]
item("RoyalCrown", cw)

# ---- Reindeer antlers on a headband with little jingle bells (the shako stays hidden, hair shows)
an = [tube([(0.235, 0.0, 1.9), (0.235, 0.0, 1.98), (0.19, 0.0, HEAD_Z1 + 0.03), (0.08, 0.0, HEAD_Z1 + 0.05), (0, 0.0, HEAD_Z1 + 0.052),
            (-0.08, 0.0, HEAD_Z1 + 0.05), (-0.19, 0.0, HEAD_Z1 + 0.03), (-0.235, 0.0, 1.98), (-0.235, 0.0, 1.9)], 0.018, M["t1"], 2)]
for s in (1, -1):
    base = (s * 0.13, 0.0, HEAD_Z1 + 0.04)
    main = [base, (s * 0.17, 0.02, HEAD_Z1 + 0.16), (s * 0.25, 0.04, HEAD_Z1 + 0.27), (s * 0.3, 0.02, HEAD_Z1 + 0.37)]
    an.append(tube(main, 0.036, M["brown"], 3))
    an.append(ball(0.034, main[-1], M["brown"], seg=10, ring=6))
    an.append(ball(0.05, base, M["brown"], (1, 1, 0.7), seg=12, ring=8))
    for (u, dx, dz, dy) in ((1, 0.1, 0.05, -0.04), (1, -0.05, 0.1, -0.02), (2, -0.03, 0.14, -0.02), (2, 0.12, 0.06, 0.02), (3, 0.08, 0.08, 0.0)):
        p = main[u]; tip = (p[0] + s * dx, p[1] + dy, p[2] + dz)
        an.append(tube([p, ((p[0] + tip[0]) / 2, p[1], (p[2] + tip[2]) / 2 + 0.015), tip], 0.024, M["brown"], 2))
        an.append(ball(0.023, tip, M["brown"], seg=8, ring=6))
    an.append(ball(0.03, (s * 0.21, -0.02, HEAD_Z1 - 0.01), M["gold"], seg=12, ring=8))
    an.append(cyl(0.008, 0.008, 0.02, (s * 0.21, -0.02, HEAD_Z1 + 0.02), M["gold"], verts=8))
    an.append(ball(0.05, (s * 0.2, 0.02, HEAD_Z1 - 0.05), M["t2"], (0.5, 1, 1.3), seg=12, ring=8))             # felt ears
item("Antlers", an)

# ---- Elf hat: green felt cone that curls forward, striped red/white cuff, gold bell at the tip
el = [ripple(ring(R + 0.012, Z - 0.035, Z + 0.075, M["t2"], segs=36, bulge=0.02), 12, 0.02),
      ring(R + 0.016, Z + 0.01, Z + 0.035, M["furW"], segs=36, bulge=0.01)]
for k in range(12):                                                                                       # zig-zag hem points
    a = k / 12 * T
    el.append(cyl(0.035, 0.0, 0.06, (math.sin(a) * (R + 0.02), -math.cos(a) * (R + 0.02), Z - 0.06), M["t2"], verts=4, rot=(math.pi, 0, -a)))
ec = [(0.0, 0.0, Z + 0.07), (0.0, 0.03, Z + 0.24), (0.02, 0.0, Z + 0.4), (0.03, -0.12, Z + 0.47), (0.03, -0.2, Z + 0.42)]
el.append(lathe([(R + 0.004, Z + 0.07), (0.21, Z + 0.15)], (0, 0, 0), M["green"], 32, cap=False))
for k in range(len(ec) - 1):                                                                              # tapered segments along the curl
    r0 = 0.21 * (1 - k / (len(ec) - 1)) + 0.02; r1 = 0.21 * (1 - (k + 1) / (len(ec) - 1)) + 0.02
    el.append(tube([ec[k], ec[k + 1]], (r0 + r1) / 2 * 0.72, M["green"], 3))
    el.append(ball((r0 + r1) / 2 * 0.72, ec[k + 1], M["green"], seg=14, ring=8))
el.append(ball(0.04, (0.03, -0.22, Z + 0.37), M["gold"], seg=14, ring=10))
el.append(cyl(0.012, 0.012, 0.02, (0.03, -0.22, Z + 0.405), M["gold"], verts=8))
item("ElfHat", el)

# ---- Knight helmet: polished bascinet, visor raised over the brow, cheek guards outside the hair, crest plume (colour 1)
kh = [dome(R + 0.03, Z - 0.06, 0.27, M["steel"], n=10, sy=1.02),
      lathe([(R + 0.03, Z - 0.075), (R + 0.045, Z - 0.06), (R + 0.045, Z - 0.03), (R + 0.03, Z - 0.02)], (0, 0, 0), M["gold"], 36, sy=1.02, cap=False)]
for s in (1, -1):
    kh.append(rbox((0.05, 0.2, 0.24), (s * (HAIR_OUT + 0.04), -0.02, Z - 0.17), M["steel"], 0.03, rot=(0.1, 0, 0)))
    for k in range(3):
        kh.append(ball(0.012, (s * (HAIR_OUT + 0.068), -0.08 + 0.06 * k, Z - 0.1), M["gold"], seg=8, ring=6))
visor = lathe([(R + 0.05, Z + 0.02), (R + 0.06, Z + 0.07), (R + 0.045, Z + 0.12)], (0, 0, 0), M["steel"], 24, sy=1.02, a0=-1.2, a1=1.2, cap=False)
kh.append(visor)
for k in range(5):                                                                                         # breathing slots
    a = -0.6 + k * 0.3
    kh.append(rbox((0.04, 0.012, 0.012), (math.sin(a) * (R + 0.063), -math.cos(a) * (R + 0.063) * 1.02, Z + 0.07), M["black"], 0.0, rot=(0, 0, -a)))
crest = [(0, -0.2, Z + 0.17), (0, -0.1, Z + 0.25), (0, 0.04, Z + 0.27), (0, 0.17, Z + 0.22), (0, 0.27, Z + 0.1), (0, 0.32, Z - 0.05)]
for k, p in enumerate(crest):
    kh.append(ripple(ball(0.06 + 0.01 * math.sin(k / 5 * math.pi), p, M["t1"], (0.55, 1.2, 1.0), seg=12, ring=8), 7, 0.18, center=(p[0], p[1])))
kh.append(rbox((0.04, 0.04, 0.06), (0, -0.25, Z + 0.11), M["gold"], 0.01))
item("KnightHelm", kh)

# ---- Snowman bucket: a dented tin bucket worn upside-down and tilted, handle, a cap of snow, a sprig of holly
bk = [lathe([(0.0, 0.0), (0.27, 0.0), (0.27, 0.02), (0.24, 0.05), (0.2, 0.32), (0.21, 0.335), (0.0, 0.335)], (0, 0, 0), M["tin"], 28),
      lathe([(0.22, 0.12), (0.226, 0.135)], (0, 0, 0), M["black"], 28, cap=False),
      lathe([(0.205, 0.26), (0.212, 0.275)], (0, 0, 0), M["black"], 28, cap=False),
      tube([(0.0, -0.25, 0.06), (0.15, -0.21, 0.0), (0.27, -0.06, -0.07), (0.28, 0.08, -0.09), (0.2, 0.2, -0.04), (0.0, 0.25, 0.06)],
           0.009, M["black"], 1)]
for k in range(5):
    a = k / 5 * T
    bk.append(ripple(ball(0.08, (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.36), M["snow"], (1.2, 1.2, 0.5), seg=12, ring=8), 5, 0.2,
                     center=(math.cos(a) * 0.08, math.sin(a) * 0.08)))
bk += holly((0.16, -0.17, 0.27), M["holly"], M["berry"])
for o in bk:
    o.rotation_euler = (o.rotation_euler[0] - 0.12, o.rotation_euler[1] + 0.16, o.rotation_euler[2]); o.location = (0.0, 0.01, Z - 0.03)
bpy.ops.object.select_all(action="DESELECT")
for o in bk: o.select_set(True)
bpy.context.view_layer.objects.active = bk[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=False)
item("SnowBucket", bk)

# ---- Clockmaker's top hat (story reward): plum silk, gold band, a cog badge, holly
ct = [lathe([(0.0, Z + 0.02), (0.205, Z + 0.02), (0.195, Z + 0.24), (0.215, Z + 0.43), (0.0, Z + 0.43)], (0, 0, 0), M["plum"], 32),
      lathe([(0.2, Z + 0.035), (0.31, Z + 0.03), (0.34, Z + 0.065), (0.326, Z + 0.075), (0.3, Z + 0.045), (0.2, Z + 0.05)],
            (0, 0, 0), M["plum"], 32, sy=0.95, cap=False),
      ring(0.203, Z + 0.055, Z + 0.13, M["gold"], segs=32, bulge=0.006)]
ct += gear((0.0, -0.215, Z + 0.095), 0.055, M["gold"], 10, 0.01)
ct += holly((0.11, -0.19, Z + 0.1), M["holly"], M["berry"])
item("ClockTopHat", ct)

# ================= back (v4) =================
BY = back_y(1.3)
# ---- Snow-angel wings (reworked): toy wings of rounded petal-feathers fanning up and out from the shoulder blades
wg = [rbox((0.16, 0.06, 0.14), (0, back_y(1.42, 0.03), 1.42), M["t1"], 0.05)]
for s in (1, -1):
    root = (s * 0.07, back_y(1.42, 0.07), 1.44)
    for k, (L, w, a, mm) in enumerate(((0.66, 0.2, 0.62, M["t1"]), (0.6, 0.2, 0.3, M["t1"]), (0.5, 0.19, 0.0, M["furW"]),
                                       (0.4, 0.17, -0.3, M["furW"]), (0.3, 0.15, -0.6, M["furW"]))):
        d = (s * math.cos(a), 0.0, math.sin(a))
        c = (root[0] + d[0] * L * 0.5, root[1] + 0.012 * k, root[2] + d[2] * L * 0.5)
        wg.append(spin(ball(1.0, c, mm, (L * 0.5, 0.028, w * 0.5), seg=16, ring=10), (0, -a if s > 0 else math.pi + a, 0), c))
        tip = (root[0] + d[0] * L * 0.92, root[1] + 0.012 * k + 0.02, root[2] + d[2] * L * 0.92)
        wg.append(ball(w * 0.28, tip, M["furW"], (1, 0.5, 1), seg=10, ring=6))
item("Wings", wg)

# ---- Sack of gifts: a lumpy burlap sack over the back, tied with gold cord, presents peeking out, a strap across the chest
sk = ripple(ball(0.28, (0.06, BY + 0.2, 1.3), M["t1"], (1.0, 0.75, 1.15), seg=24, ring=14), 7, 0.1, center=(0.06, BY + 0.2))
gs = [sk, ripple(lathe([(0.12, 0.0), (0.09, 0.07), (0.12, 0.14)], (0.12, BY + 0.2, 1.58), M["t1"], 18, cap=False), 9, 0.15, center=(0.12, BY + 0.2)),
      tube(circle((0.12, BY + 0.2, 1.645), 0.095, 18, "xy"), 0.013, M["gold"], 2, closed=True)]
for (dx, dy, dz, sz, m1, m2, rz) in ((0.03, 0.0, 1.76, 0.17, M["red"], M["gold"], 0.3), (0.22, 0.04, 1.73, 0.14, M["green"], M["furW"], -0.4),
                                     (0.12, 0.07, 1.84, 0.12, M["gold"], M["red"], 0.9)):
    c = (dx, BY + 0.2 + dy, dz)
    gs.append(rbox((sz, sz, sz), c, m1, 0.01, rot=(0.2, rz, rz)))
    gs.append(rbox((sz * 1.04, sz * 0.25, sz * 1.04), c, m2, 0.0, rot=(0.2, rz, rz)))
    gs.append(ball(sz * 0.22, (c[0], c[1], c[2] + sz * 0.55), m2, (1.4, 0.6, 0.8), seg=10, ring=6))
    gs.append(rbox((sz * 0.25, sz * 1.04, sz * 1.04), c, m2, 0.0, rot=(0.2, rz, rz)))
gs.append(sweep([(0.2, BY + 0.05, 1.6), (0.22, back_y(1.55, 0.012), 1.55), (0.21, 0.0, 1.635), (0.18, front_y(1.5, 0.014), 1.5),
                 on_torso(0.1, 1.3, 0.014), on_torso(-0.5, 1.12, 0.014), on_torso(-1.4, 1.05, 0.014), (-0.15, BY + 0.06, 1.05)], 0.028, 0.007, M["leather"]))
item("GiftSack", gs)

# ---- Rocket pack: two silver tanks with red nose cones, fins and glowing nozzles, a riveted frame, straps
rp = [rbox((0.3, 0.08, 0.4), (0, BY + 0.05, 1.28), M["t1"], 0.03)]
for s in (1, -1):
    x = s * 0.12; y = BY + 0.15
    rp += [cyl(0.085, 0.085, 0.44, (x, y, 1.3), M["steel"], verts=20),
           cyl(0.085, 0.0, 0.16, (x, y, 1.6), M["red"], verts=20),
           cyl(0.06, 0.08, 0.08, (x, y, 1.04), M["black"], verts=16),
           cyl(0.05, 0.05, 0.012, (x, y, 0.995), M["flame"], verts=16),
           cyl(0.045, 0.0, 0.14, (x, y, 0.92), M["flame"], verts=12, rot=(math.pi, 0, 0)),
           rbox((0.012, 0.09, 0.12), (x + s * 0.08, y, 1.12), M["red"], 0.004),
           rbox((0.09, 0.012, 0.12), (x, y + 0.08, 1.12), M["red"], 0.004)]
    for k in range(3):
        rp.append(lathe([(0.087, 1.18 + k * 0.14), (0.09, 1.19 + k * 0.14)], (x, y, 0), M["gold"], 20, cap=False))
    pts = [(s * 0.1, BY + 0.01, 1.45), (s * 0.15, back_y(1.55, 0.012), 1.55), (s * 0.17, 0.1, 1.625), (s * 0.175, -0.05, 1.63),
           (s * 0.18, front_y(1.55, 0.012), 1.55)] + [(s * (0.18 + 0.03 * (1.45 - z)), front_y(z, 0.012), z) for z in (1.45, 1.33, 1.2)]
    pts.append(on_torso(s * 1.15, 1.12, 0.012)); pts.append(on_torso(s * 1.9, 1.1, 0.012)); pts.append((s * 0.12, BY + 0.01, 1.1))
    rp.append(sweep(pts, 0.024, 0.007, M["black"]))
rp.append(ball(0.03, (0, BY + 0.095, 1.36), M["lamp"], (1, 0.5, 1), seg=12, ring=8))
item("RocketPack", rp)

# ---- Little fir tree strapped to the back: three tiers of needles, baubles, a gold star
ft = [cyl(0.03, 0.03, 0.14, (0, BY + 0.17, 0.98), M["brown"], verts=10)]
for k, (r0, z0, h) in enumerate(((0.26, 1.02, 0.3), (0.21, 1.22, 0.28), (0.15, 1.42, 0.26))):
    t_ = cyl(r0, 0.0, h, (0, BY + 0.17, z0 + h / 2), M["needle"], verts=18)
    ripple(t_, 9, 0.12, center=(0, BY + 0.17)); ft.append(t_)
    for j in range(5):
        a = j / 5 * T + k
        rr = r0 * 0.62
        ft.append(ball(0.026, (math.sin(a) * rr, BY + 0.17 - math.cos(a) * rr * 0.9, z0 + 0.08), BULBS[(j + k) % 4], seg=10, ring=6))
for k in range(10):
    a = k / 10 * T; rr = 0.075 if k % 2 == 0 else 0.035
    ft.append(cyl(0.025, 0.0, rr, (math.sin(a) * rr / 2, BY + 0.17, 1.74 + math.cos(a) * rr / 2), M["gold"], verts=4, rot=(0, -a, 0)))
ft.append(ball(0.03, (0, BY + 0.17, 1.74), M["gold"], (1, 0.5, 1), seg=12, ring=8))
ft.append(tube(circle((0, BY + 0.11, 1.28), 0.0, 4, "xy") if False else [(-0.2, BY + 0.03, 1.3), (-0.08, BY + 0.0, 1.3), (0.08, BY + 0.0, 1.3), (0.2, BY + 0.03, 1.3)], 0.02, M["leather"], 2))
item("FirTree", ft)

# ---- Knight's heater shield on the back: steel rim, field in colour 1, a gold nutcracker star, rivets
sh = []
outline = [(-0.2, 0, 1.58), (0.2, 0, 1.58), (0.2, 0, 1.33), (0.15, 0, 1.17), (0.07, 0, 1.06), (0.0, 0, 1.01), (-0.07, 0, 1.06), (-0.15, 0, 1.17), (-0.2, 0, 1.33)]
import bmesh
me = bpy.data.meshes.new("shield"); bm = bmesh.new()
ys = BY + 0.06
front = [bm.verts.new((x, ys + 0.0 + 0.04 * (x / 0.2) ** 2, z)) for x, _, z in outline]
backv = [bm.verts.new((x, ys + 0.03 + 0.04 * (x / 0.2) ** 2, z)) for x, _, z in outline]
bm.faces.new(list(reversed(front))); bm.faces.new(backv)
for i in range(len(outline)):
    j = (i + 1) % len(outline)
    bm.faces.new((front[i], front[j], backv[j], backv[i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
so = bpy.data.objects.new("shield", me); bpy.context.collection.objects.link(so); so.data.materials.append(M["t1"])
sh.append(so)
rim = [(x * 1.0, BY + 0.075 + 0.04 * (x / 0.2) ** 2, z) for x, _, z in outline]
sh.append(tube(rim, 0.016, M["steel"], 2, closed=True))
sc_ = (0, BY + 0.115, 1.33)
for k in range(10):
    a = k / 10 * T; rr = 0.11 if k % 2 == 0 else 0.05
    sh.append(cyl(0.035, 0.0, rr, (math.sin(a) * rr / 2, sc_[1], sc_[2] + math.cos(a) * rr / 2), M["gold"], verts=4, rot=(0, -a, 0)))
sh.append(ball(0.04, sc_, M["gold"], (1, 0.5, 1), seg=12, ring=8))
for x, z in ((-0.17, 1.55), (0.17, 1.55), (-0.17, 1.3), (0.17, 1.3), (0, 1.06)):
    sh.append(ball(0.014, (x, BY + 0.085 + 0.04 * (x / 0.2) ** 2, z), M["gold"], seg=8, ring=6))
sh.append(sweep([(-0.15, BY + 0.02, 1.5), (-0.05, BY - 0.0, 1.4), (0.05, BY - 0.0, 1.3), (0.15, BY + 0.02, 1.2)], 0.022, 0.006, M["leather"], out=lambda p: (0, 1, 0)))
item("KnightShield", sh)

# ---- hands (reworked ice gauntlets): faceted crystal glove, frosty cuff of icicles, a glowing snowflake on the back of the hand
for s, nm in ((1, "IceGauntletL"), (-1, "IceGauntletR")):
    x = SHOULDER_X * s; inn = -s
    ig = [ball(0.1, (x + inn * 0.008, -0.005, HAND_Z - 0.02), M["ice"], (0.95, 1.08, 1.15), seg=8, ring=6),
          ball(0.045, (x + inn * 0.05, -0.08, HAND_Z - 0.005), M["ice"], (1, 1, 1.35), seg=8, ring=5)]
    ig.append(ripple(lathe([(0.085, 0.975), (0.118, 0.99), (0.122, 1.045), (0.092, 1.065)], (x, 0, 0), M["furW"], 24, cap=False), 12, 0.1, center=(x, 0)))
    for k in range(9):
        a = k / 9 * T
        ig.append(cyl(0.018, 0.0, 0.07 + 0.03 * (k % 2), (x + math.sin(a) * 0.11, -math.cos(a) * 0.11, 0.955), M["ice"], verts=5, rot=(math.pi, 0, 0)))
    sf = (x + s * 0.098, -0.005, HAND_Z - 0.01)
    for k in range(3):
        ig.append(rbox((0.006, 0.09, 0.006), sf, M["lens"], 0.0, rot=(0, k * math.pi / 3, 0) if False else (k * math.pi / 3, 0, 0)))
    item(nm, ig, (x, 0, SHOULDER_Z))


out = os.path.join(ROOT, "snowfight3d", "models", "accessories.glb")
out2 = os.path.join(ROOT, 'godot_game', 'models', 'accessories.glb')
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True)
bpy.ops.export_scene.gltf(filepath=out2, export_format="GLB", export_apply=True)
tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
print("EXPORTED accessories:", [o.name for o in bpy.data.objects], tris, "tris")
