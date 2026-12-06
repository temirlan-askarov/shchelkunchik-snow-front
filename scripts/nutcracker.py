"""Detailed Nutcracker soldier for the snowball game (v2).
Faces -Y (Blender front view), feet at Z=0, ~2.7 m tall with the shako.
Separate objects LegL/LegR/ArmL/ArmR have origins at hip/shoulder so the game can swing them.
Materials are split by part (Coat, Trousers, Boots, Sash, Trim, Gloves, Hair, HatMat, Plume) so the game's skins can
recolour each one; the shako is a separate object "Hat" so a shop hat can replace it.
All key measurements come from nut_spec.py, which accessories.py uses too, so shop items fit the body."""
import sys, os; sys.path.append(os.path.dirname(__file__))
from common import *
from parts import cyl, ball, rbox, join, lathe, tube
from nut_spec import *
KNEE_Z, ELBOW_Z = 0.6, 1.27
GODOT = os.path.join(ROOT, 'godot_game', 'models')

reset()
M = dict(
    red=mat("Coat", (0.55, 0.02, 0.05), 0.5),
    white=mat("White", (0.92, 0.92, 0.9), 0.4),
    black=mat("Black", (0.012, 0.012, 0.016), 0.22),
    skin=mat("Skin", (0.92, 0.66, 0.5), 0.5),
    jaw=mat("JawSkin", (0.84, 0.56, 0.42), 0.55),
    cheek=mat("Cheek", (0.9, 0.25, 0.25), 0.6),
    iris=mat("Iris", (0.06, 0.25, 0.65), 0.15),
    plume=mat("Plume", (0.8, 0.04, 0.06), 0.75),
    trousers=mat("Trousers", (0.9, 0.9, 0.88), 0.55),
    boots=mat("Boots", (0.012, 0.012, 0.016), 0.18),
    sash=mat("Sash", (0.9, 0.9, 0.88), 0.55),
    trim=mat("Trim", (1.0, 0.66, 0.16), 0.28, 1.0),
    gloves=mat("Gloves", (0.9, 0.9, 0.88), 0.55),
    hair=mat("Hair", (0.93, 0.93, 0.9), 0.65),
    hatm=mat("HatMat", (0.012, 0.012, 0.016), 0.25),
    mouth=mat("Mouth", (0.16, 0.03, 0.04), 0.7),
    tongue=mat("Tongue", (0.75, 0.22, 0.25), 0.45),
    medal=mat("Medal", (0.85, 0.86, 0.9), 0.25, 1.0),
    ribbon=mat("Ribbon", (0.1, 0.3, 0.75), 0.6),
)
T = math.tau
parts = {}

# ---------------- legs ----------------
for s, nm in ((1, "LegL"), (-1, "LegR")):
    x = HIP_X * s
    p = [
        lathe([(0.0, 0.6), (0.109, 0.6), (0.108, 0.71), (0.117, 0.83),
               (0.121, 0.92), (0.1, 0.985), (0.0, 0.99)], (x, 0, 0), M["trousers"], 20),         # thigh
        lathe([(0.0, 0.43), (0.099, 0.43), (0.104, 0.52), (0.11, 0.6), (0.0, 0.6)], (x, 0, 0), M["trousers"], 20),   # shin
        ball(0.108, (x, 0, KNEE_Z), M["trousers"], seg=16, ring=10),                       # knee hinge
        tube([(x + s * 0.112, 0, 0.615), (x + s * 0.115, 0, 0.8), (x + s * 0.12, 0, 0.93)], 0.011, M["trim"], 2),   # gold stripe
        tube([(x + s * 0.106, 0, 0.47), (x + s * 0.11, 0, 0.585)], 0.011, M["trim"], 2),
        lathe([(0.0, 0.06), (0.104, 0.06), (0.104, 0.17), (0.112, 0.34), (0.13, 0.415), (0.14, 0.49),
               (0.122, 0.495), (0.0, 0.495)], (x, 0, 0), M["boots"], 20),                 # boot shaft + cuff
        lathe([(0.141, 0.405), (0.146, 0.405), (0.146, 0.425), (0.141, 0.425)], (x, 0, 0), M["trim"], 20, cap=False),
        ball(0.1, (x, -0.1, 0.075), M["boots"], (1.0, 1.75, 0.72)),                        # foot
        ball(0.06, (x, -0.2, 0.1), M["boots"], (1.0, 1.0, 0.6)),                           # toe cap
        rbox((0.21, 0.37, 0.03), (x, -0.08, 0.015), M["black"], 0.012),                    # sole
        rbox((0.18, 0.1, 0.07), (x, 0.07, 0.04), M["black"], 0.015),                       # heel
        ball(0.12, (x, 0, HIP_Z), M["trousers"]),                                          # hip joint
    ]
    parts[nm] = join(p, nm, (x, 0, HIP_Z))

# ---------------- arms ----------------
for s, nm in ((1, "ArmL"), (-1, "ArmR")):
    x = SHOULDER_X * s
    inn = -s                                   # direction towards the body
    p = [
        ball(0.108, (x, 0, SHOULDER_Z), M["red"]),
        lathe([(0.099, 1.52), (0.094, 1.4), (0.087, 1.29)], (x, 0, 0), M["red"], 18, cap=False),
        ball(0.088, (x, 0, ELBOW_Z), M["red"], seg=16, ring=10),                                 # elbow hinge
        lathe([(0.085, 1.25), (0.08, 1.15), (0.083, 1.1)], (x, 0, 0), M["red"], 18, cap=False),
        lathe([(0.0, 1.03), (0.093, 1.03), (0.101, 1.09), (0.104, 1.125), (0.088, 1.13), (0.0, 1.13)], (x, 0, 0), M["trim"], 18),
        ball(0.016, (x + s * 0.098, -0.03, 1.08), M["red"], seg=10, ring=6),             # cuff buttons
        ball(0.016, (x + s * 0.098, 0.03, 1.08), M["red"], seg=10, ring=6),
        lathe([(0.0, 0.99), (0.068, 0.99), (0.072, 1.035), (0.0, 1.035)], (x, 0, 0), M["gloves"], 14),   # wrist
        ball(0.074, (x, 0, 0.95), M["gloves"], (0.78, 1.0, 1.1)),                          # palm
        tube([(x + inn * 0.035, -0.055, 0.985), (x + inn * 0.058, -0.075, 0.945), (x + inn * 0.05, -0.07, 0.905)],
             0.022, M["gloves"], 2),                                                       # thumb
    ]
    for k, fy in enumerate((-0.042, -0.014, 0.014, 0.042)):                               # curled fingers
        fz = 0.9 - (0.006 if k in (1, 2) else 0)
        p.append(tube([(x + s * 0.01, fy, 0.92), (x + s * 0.008, fy, fz - 0.02), (x + inn * 0.02, fy, fz - 0.04),
                       (x + inn * 0.045, fy, fz - 0.02)], 0.019, M["gloves"], 2))
    parts[nm] = join(p, nm, (x, 0, SHOULDER_Z))

# ---------------- body ----------------
b = []
tor = []          # pieces that bend at the waist: one continuous coat, skinned smoothly between hips and spine
prof = sorted(TORSO + [(torso_r(z), z) for z in (0.9, 0.95, 0.97, 1.0, 1.02, 1.07, 1.1, 1.18, 1.22)], key=lambda p: p[1])
tor.append(lathe([(0.0, prof[0][1])] + prof + [(0.0, prof[-1][1])], (0, 0, 0), M["red"], 32, sy=SY))   # the whole coat body
b.append(lathe([(0.372, 0.795), (0.384, 0.8), (0.382, 0.83), (0.366, 0.837)], (0, 0, 0), M["trim"], 32, sy=SY, cap=False))  # hem
r = torso_r(BELT_Z)
tor.append(lathe([(r - 0.01, BELT_Z - 0.045), (r + 0.016, BELT_Z - 0.04), (r + 0.016, BELT_Z + 0.04), (r - 0.01, BELT_Z + 0.045)],
               (0, 0, 0), M["sash"], 32, sy=SY, cap=False))                                 # belt
fy = front_y(BELT_Z, 0.02)
tor.append(rbox((0.13, 0.03, 0.105), (0, fy, BELT_Z), M["trim"], 0.012))                   # buckle
tor.append(rbox((0.075, 0.03, 0.05), (0, fy - 0.006, BELT_Z), M["sash"], 0.008))
# hussar frogging: gold cords across the chest with buttons
tor.append(tube([on_torso(0, z, 0.004) for z in (1.05, 1.2, 1.35, 1.5, 1.585)], 0.008, M["trim"], 2))   # placket
for i, z in enumerate((1.1, 1.18, 1.26, 1.34, 1.42)):
    am = 0.4 + 0.055 * i
    pts = [on_torso(a, z + 0.012 * math.cos(a / am * math.pi / 2) ** 2 * 0, 0.006) for a in [am * (k / 6 - 1) for k in range(13)]]
    b.append(tube(pts, 0.0105, M["trim"], 2))
    for a in (-am, am):
        b.append(ball(0.021, on_torso(a, z, 0.012), M["trim"], seg=10, ring=6))
        b.append(tube([on_torso(a * 1.0, z, 0.008), on_torso(a * 1.08, z + 0.02, 0.008), on_torso(a * 1.14, z, 0.008),
                       on_torso(a * 1.08, z - 0.02, 0.008), on_torso(a * 1.0, z, 0.008)], 0.007, M["trim"], 1))   # loop
    b.append(ball(0.024, on_torso(0, z, 0.014), M["trim"], seg=12, ring=8))
# coat tails at the back
for s in (1, -1):
    a0, a1 = (T / 2 - 0.55, T / 2 - 0.03) if s > 0 else (T / 2 + 0.03, T / 2 + 0.55)
    tor.append(lathe([(torso_r(1.04) + 0.006, 1.04), (0.352, 0.9), (0.39, 0.78), (0.395, 0.66)], (0, 0, 0), M["red"], 8,
                   sy=SY, a0=a0, a1=a1, cap=False))
    ae = T / 2 - 0.03 * s
    b.append(tube([(math.sin(ae) * rr, -math.cos(ae) * rr * SY, z) for rr, z in ((0.355, 0.9), (0.39, 0.78), (0.398, 0.66))] +
                  [(math.sin(a) * 0.4, -math.cos(a) * 0.4 * SY, 0.655) for a in ((ae + (a0 if s > 0 else a1)) / 2, a0 if s > 0 else a1)],
                  0.009, M["trim"], 1))
    tor.append(ball(0.024, on_torso(T / 2 - 0.13 * s, 1.05, 0.02), M["trim"], seg=10, ring=6))
# epaulettes
for s in (1, -1):
    x = 0.335 * s
    b.append(ball(0.1, (x, 0, 1.585), M["trim"], (1.25, 1.05, 0.3)))
    b.append(ball(0.075, (x, 0, 1.605), M["red"], (1.15, 0.95, 0.28)))
    for k in range(11):
        a = -1.45 + 2.9 * k / 10
        px, py = x + s * math.cos(a) * 0.118, math.sin(a) * 0.098
        b.append(cyl(0.011, 0.012, 0.1, (px, py, 1.53), M["trim"], verts=6))
        b.append(ball(0.016, (px, py, 1.48), M["trim"], seg=8, ring=5))
# aiguillette: two gold cord loops from the right epaulette to the top chest button, with gold tips
for k, sag in enumerate((0.0, 0.07)):
    pts = [(-0.3, -0.05, 1.575), on_torso(-0.55, 1.47 - sag, 0.02), on_torso(-0.35, 1.4 - sag * 1.2, 0.022), on_torso(-0.12, 1.43 - sag * 0.4, 0.02),
           on_torso(-0.02, 1.5, 0.016)]
    b.append(tube(pts, 0.0085, M["trim"], 2))
b.append(tube([on_torso(-0.6, 1.5, 0.02), on_torso(-0.66, 1.36, 0.022), on_torso(-0.64, 1.25, 0.022)], 0.0085, M["trim"], 2))
b.append(cyl(0.012, 0.004, 0.06, on_torso(-0.64, 1.22, 0.022), M["trim"], verts=8))
# medals on the left chest: ribbon bar + hanging star / round medal
for k, (a, star) in enumerate(((0.42, True), (0.56, False))):
    c = on_torso(a, 1.27, 0.012)
    b.append(rbox((0.05, 0.012, 0.045), c, M["ribbon"], 0.006, rot=(0, 0, a)))
    b.append(rbox((0.016, 0.013, 0.045), c, M["trim"], 0.004, rot=(0, 0, a)))
    m = on_torso(a, 1.2, 0.02)
    if star:
        for j in range(5):
            aa = j / 5 * T
            b.append(cyl(0.018, 0.0, 0.045, (m[0] + math.sin(aa) * 0.02 * math.cos(a), m[1] - 0.004, m[2] + math.cos(aa) * 0.02), M["medal"], verts=4,
                         rot=(math.pi / 2, aa, 0)))
        b.append(ball(0.014, (m[0], m[1] - 0.008, m[2]), M["cheek"], (1, 0.5, 1), seg=10, ring=6))
    else:
        b.append(cyl(0.028, 0.028, 0.01, m, M["trim"], verts=16, rot=(math.pi / 2, 0, a)))
        b.append(cyl(0.02, 0.02, 0.012, (m[0], m[1] - 0.002, m[2]), M["medal"], verts=16, rot=(math.pi / 2, 0, a)))
# pocket flaps with a button on each hip of the coat
for s in (1, -1):
    for a in (0.95 * s,):
        c = on_torso(a, 0.92, 0.012)
        tor.append(rbox((0.15, 0.025, 0.05), c, M["red"], 0.01, rot=(0, 0, a)))
        tor.append(tube([on_torso(a - 0.17, 0.9, 0.024), on_torso(a, 0.895, 0.026), on_torso(a + 0.17, 0.9, 0.024)], 0.006, M["trim"], 1))
        tor.append(ball(0.014, on_torso(a, 0.905, 0.03), M["trim"], seg=8, ring=5))
# stand collar
cr, c0, c1 = COLLAR
b.append(lathe([(cr - 0.015, c0), (cr + 0.004, c0), (cr, c1), (cr - 0.015, c1)], (0, 0, 0), M["trim"], 24, sy=0.95, cap=False))

# ---------------- head ----------------
hz = HEAD_CZ
head = rbox((HEAD_HX * 2, HEAD_HY * 2, HEAD_Z1 - HEAD_Z0), (0, 0, hz), M["skin"], HEAD_BEVEL)
head.modifiers["Bevel"].segments = 6
b.append(head)
jw = []                                                                                    # lower jaw: hinged, opens to talk / "crack"
jw.append(rbox((0.37, 0.24, 0.14), (0, -0.085, 1.625), M["jaw"], 0.04))                    # big nutcracker jaw
jw.append(rbox((0.3, 0.2, 0.03), (0, -0.095, 1.69), M["mouth"], 0.01))                      # inside of the lower jaw
jw.append(ball(0.075, (0, -0.1, 1.69), M["tongue"], (1.5, 1.2, 0.35), seg=14, ring=8))       # tongue
for k in range(6):                                                                         # lower teeth
    jw.append(rbox((0.04, 0.02, 0.026), (-0.1 + k * 0.04, -0.196, 1.697), M["white"], 0.006))
b.append(rbox((0.32, 0.2, 0.06), (0, -0.095, 1.69), M["mouth"], 0.012))                    # mouth cavity (seen when the jaw drops)
b.append(rbox((0.3, 0.025, 0.02), (0, -0.2, 1.71), M["black"], 0.006))                      # upper lip line
for k in range(6):                                                                         # upper teeth
    b.append(rbox((0.04, 0.02, 0.03), (-0.1 + k * 0.04, -0.205, 1.704), M["white"], 0.006))
for s in (1, -1):                                                                          # jaw hinge slits
    b.append(rbox((0.012, 0.2, 0.012), (0.186 * s, -0.08, 1.698), M["black"], 0.004))
# eyes, brows, cheeks, nose
brows = []
for s in (1, -1):
    ex = EYE_X * s
    b.append(ball(0.05, (ex, -0.176, EYE_Z), M["white"], (1.0, 0.55, 1.12)))
    b.append(ball(0.031, (ex, -0.197, EYE_Z - 0.004), M["iris"], (1, 0.42, 1), seg=14, ring=8))
    b.append(ball(0.016, (ex, -0.207, EYE_Z - 0.004), M["black"], (1, 0.5, 1), seg=10, ring=6))
    b.append(ball(0.007, (ex + 0.011, -0.212, EYE_Z + 0.008), M["white"], seg=8, ring=5))
    brows.append(rbox((0.12, 0.032, 0.026), (ex + 0.005 * s, -0.196, 1.946), M["black"], 0.009, rot=(0, -0.2 * s, 0)))
    b.append(ball(0.042, (0.15 * s, -0.183, 1.806), M["cheek"], (1, 0.35, 0.82)))
b.append(cyl(0.036, 0.01, 0.075, (0, -0.226, 1.805), M["skin"], verts=12, rot=(math.pi / 2 + 0.25, 0, 0)))
b.append(ball(0.016, (0, -0.262, 1.795), M["cheek"], seg=10, ring=6))
# moustache (curled), beard, hair
for s in (1, -1):
    b.append(tube([(0.012 * s, -0.222, 1.742), (0.07 * s, -0.232, 1.724), (0.125 * s, -0.222, 1.733), (0.158 * s, -0.205, 1.752),
                   (0.15 * s, -0.204, 1.772)], 0.026, M["hair"], 2))
b.append(ball(0.036, (0, -0.224, 1.742), M["hair"], (1.25, 0.75, 0.85)))
for k in range(9):                                                                         # beard: U of fluffy tufts under the jaw
    a = -1.3 + 2.6 * k / 8
    jw.append(ball(0.058, (math.sin(a) * 0.158, -math.cos(a) * 0.158 - 0.04, 1.548), M["hair"], (1, 1, 1.05), seg=12, ring=8))
for x, y, z, r in ((0, -0.19, 1.5, 0.06), (-0.075, -0.18, 1.515, 0.05), (0.075, -0.18, 1.515, 0.05), (0, -0.195, 1.45, 0.042)):
    jw.append(ball(r, (x, y, z), M["hair"], (1, 0.85, 1.1), seg=12, ring=8))
for s in (1, -1):                                                                          # sideburns
    b.append(ball(0.05, (s * 0.2, -0.075, 1.74), M["hair"], (0.45, 1, 1.3), seg=12, ring=8))


def head_r(a, off):
    """distance from the head axis to its rounded-box surface in direction a (0 = straight back, +x = left)"""
    n = 4.0
    cx, cy = abs(math.sin(a)), abs(math.cos(a))
    return 1.0 / ((cx / HEAD_HX) ** n + (cy / HEAD_HY) ** n) ** (1 / n) + off


# combed-back hair: tapered locks lying on the back of the head, each ending in a small outward curl
NL = 11
for i in range(NL):
    a = -1.75 + 3.5 * i / (NL - 1)
    side_k = 1.0 - 0.55 * abs(a) / 1.75                # thinner, flatter towards the ears
    long_ = 1.0 if i % 2 == 0 else 0.82
    zs = [1.975, 1.92, 1.85, 1.78, 1.72]
    offs = [-0.01, 0.0, 0.006, 0.01, 0.012]
    zend = 1.72 - 0.07 * long_ * side_k
    zs.append(zend); offs.append(0.03)
    pts = []
    for z, o in zip(zs, offs):
        r = head_r(a, o * side_k)
        aw = a + 0.06 * math.sin(z * 38 + i)                # gentle wave along the lock
        pts.append((math.sin(aw) * r, math.cos(aw) * r, z))
    rr = head_r(a, 0.03 * side_k)
    pts.append((math.sin(a) * (rr + 0.03 * side_k), math.cos(a) * (rr + 0.03 * side_k), zend - 0.012))       # curl out
    pts.append((math.sin(a) * (rr + 0.045 * side_k), math.cos(a) * (rr + 0.045 * side_k), zend + 0.012))    # and up
    b.append(tube(pts, 0.036 + 0.012 * side_k, M["hair"], 3))
b.append(lathe([(0.0, 1.99), (0.15, 1.985), (0.19, 1.93), (0.2, 1.8), (0.198, 1.70)], (0, 0.004, 0), M["hair"], 28,
               sy=HEAD_HY / HEAD_HX, a0=math.pi - 1.8, a1=math.pi + 1.8, cap=False))                  # hair cap under the locks
# eyelids (skin), closed in the rest pose; the game scales them open/closed along the bone to blink
lids = []
for s in (1, -1):
    ex = EYE_X * s
    lids.append(ball(0.055, (ex, -0.18, EYE_Z), M["skin"], (1.05, 0.9, 1.16), seg=16, ring=10))
LID_BONES = [("L" if s > 0 else "R", (EYE_X * s, -0.2, EYE_Z + 0.064), (EYE_X * s, -0.2, EYE_Z - 0.064)) for s in (1, -1)]
parts["Body"] = join(b, "Body", (0, 0, 0))
parts["Jaw"] = join(jw, "Jaw", (0, 0, 0))
parts["Brows"] = join(brows, "Brows", (0, 0, 0))
parts["Lids"] = join(lids, "Lids", (0, 0, 0))
parts["Torso"] = join(tor, "Torso", (0, 0, 0))

# ---------------- shako (separate; hidden in game when a shop hat is worn) ----------------
hs = 0.95
hat = [lathe([(0.0, HAT_SEAT - 0.01), (0.228, HAT_SEAT - 0.01), (0.232, 2.06), (0.246, 2.39), (0.25, 2.43), (0.0, 2.43)],
             (0, 0, 0), M["hatm"], 28, sy=hs),
       lathe([(0.229, HAT_SEAT - 0.012), (0.238, HAT_SEAT - 0.012), (0.24, 2.062), (0.231, 2.064)], (0, 0, 0), M["trim"], 28, sy=hs, cap=False),
       lathe([(0.244, 2.385), (0.254, 2.385), (0.256, 2.44), (0.244, 2.44)], (0, 0, 0), M["trim"], 28, sy=hs, cap=False),
       lathe([(0.2, HAT_SEAT - 0.004), (0.31, HAT_SEAT - 0.035)], (0, 0, 0), M["hatm"], 16, sy=0.95, a0=-1.35, a1=1.35, cap=False),  # visor
       tube([(math.sin(a) * 0.31, -math.cos(a) * 0.31 * 0.95, HAT_SEAT - 0.035) for a in [-1.35 + 2.7 * k / 10 for k in range(11)]],
            0.006, M["trim"], 1)]
fz = lambda z, rr: -(rr * hs) - 0.004
for k in range(8):                                                                         # star badge
    a = k / 8 * T; rr = 0.085 if k % 2 == 0 else 0.05
    hat.append(cyl(0.028, 0.0, rr, (math.sin(a) * rr / 2, -0.24 * hs - 0.004, 2.2 + math.cos(a) * rr / 2), M["trim"], verts=4,
                   rot=(0, -a, 0)))
hat.append(ball(0.045, (0, -0.24 * hs - 0.006, 2.2), M["trim"], (1, 0.35, 1)))
hat.append(ball(0.04, (0, -0.25 * hs - 0.004, 2.34), M["white"], (1, 0.3, 1)))           # cockade
hat.append(ball(0.026, (0, -0.25 * hs - 0.01, 2.34), M["plume"], (1, 0.3, 1)))
hat.append(tube([(-0.23, -0.07, 2.36), (-0.15, -0.21, 2.2), (0, -0.25, 2.12), (0.15, -0.21, 2.2), (0.23, -0.07, 2.36)],
                0.012, M["trim"], 2))                                                      # cords
for s in (1, -1):
    hat.append(tube([(s * 0.235, -0.05, 2.36), (s * 0.252, -0.02, 2.25), (s * 0.255, 0.0, 2.17)], 0.01, M["trim"], 1))
    hat.append(cyl(0.02, 0.03, 0.07, (s * 0.255, 0.0, 2.13), M["trim"], verts=8))         # tassel
    hat.append(tube([(s * 0.236, -0.01, HAT_SEAT), (s * 0.236, -0.05, 1.85), (s * 0.215, -0.1, 1.7)], 0.011, M["trim"], 1))  # chin scales
hat.append(cyl(0.03, 0.035, 0.05, (0, -0.05, 2.45), M["trim"], verts=12))
hat.append(ball(0.05, (0, -0.05, 2.49), M["white"], seg=12, ring=8))
hat.append(ball(0.075, (0, -0.04, 2.62), M["plume"], (1, 1, 2.1)))
parts["Hat"] = join(hat, "Hat", (0, 0, HAT_SEAT))

tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)

# ---------------- rig: skeleton, rigid skinning, animations -> godot_game/models/nutcracker.glb ----------------
import rig, anims
BONES = rig.skeleton(hip_z=HIP_Z, chest_top=1.6, neck_z=1.62, head_top=2.03, sh_x=SHOULDER_X, sh_z=SHOULDER_Z,
                     elbow_z=ELBOW_Z, wrist_z=1.02, hand_end=0.86, hip_x=HIP_X, knee_z=KNEE_Z, ankle_z=0.1, spine_z=BELT_Z, lids=LID_BONES,
                     face={"jaw": ((0, 0.01, 1.70), (0, -0.2, 1.70)),
                           "brow.L": ((EYE_X + 0.005, -0.17, 1.946), (EYE_X + 0.005, -0.25, 1.946)),
                           "brow.R": ((-EYE_X - 0.005, -0.17, 1.946), (-EYE_X - 0.005, -0.25, 1.946))})
arm = rig.make_armature("NutcrackerRig", BONES)
side = lambda x: "L" if x > 0 else "R"
HEAD_MATS = ("Hair", "Skin", "JawSkin", "Cheek", "Iris")
for nm in ("LegL", "LegR"):
    rig.assign_groups(parts[nm], lambda c, m: f"thigh.{side(c[0])}" if c[2] >= 0.595 else (f"shin.{side(c[0])}" if c[2] > 0.105 else f"foot.{side(c[0])}"))
for nm in ("ArmL", "ArmR"):
    rig.assign_groups(parts[nm], lambda c, m: f"upperarm.{side(c[0])}" if c[2] >= 1.265 else (f"forearm.{side(c[0])}" if c[2] > 1.02 else f"hand.{side(c[0])}"))
rig.assign_groups(parts["Body"], lambda c, m: "head" if (m in HEAD_MATS or c[2] >= 1.66) else ("spine" if c[2] >= 1.01 else "hips"))
rig.assign_groups(parts["Hat"], lambda c, m: "head")
rig.assign_groups(parts["Lids"], lambda c, m: f"lid.{side(c[0])}")
rig.assign_groups(parts["Jaw"], lambda c, m: "jaw")
rig.assign_groups(parts["Brows"], lambda c, m: f"brow.{side(c[0])}")
def waist(co):
    w = min(1.0, max(0.0, (co.z - 0.88) / 0.3)); w = w * w * (3 - 2 * w)
    return {"hips": 1.0 - w, "spine": w}
rig.blend_groups(parts["Torso"], waist)
hatm = rig.bind(arm, [parts["Hat"]], "Hat")
body = rig.bind(arm, [parts["Body"], parts["Lids"], parts["Jaw"], parts["Brows"], parts["Torso"], parts["LegL"], parts["LegR"], parts["ArmL"], parts["ArmR"]], "Nutcracker")
names = anims.build_all(arm, anims.Body(HIP_Z, 0.1, HIP_Z - KNEE_Z, KNEE_Z - 0.1, list(BONES)))
arm.animation_data.action = bpy.data.actions["idle"]
os.makedirs(GODOT, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(GODOT, "nutcracker.glb"), export_format="GLB", export_animation_mode="ACTIONS",
                          export_force_sampling=True, export_optimize_animation_size=False)
print(f"EXPORTED rigged nutcracker: ~{tris} triangles, anims: {names}")
