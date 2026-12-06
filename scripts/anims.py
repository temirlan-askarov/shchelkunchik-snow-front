"""Procedural keyframe animation library for every character (same bone names, see rig.py).
Legs are solved with 2-bone IK from foot trajectories, so feet plant on the ground for any body proportions.
All clips are authored at 30 fps. Looping clips end on the same pose they start with.
Angles: degrees about the armature's rest axes (see rig.apply_pose)."""
import math
from rig import make_action

FPS = 30
TAU = math.tau
import os as _os
_e = lambda k, d: tuple(float(x) for x in _os.environ.get(k, d).split(","))
WAVE_UA = _e("WAVE_UA", "-135,-30,0"); WAVE_FA = _e("WAVE_FA", "-40,0,0")
SAL_UA = _e("SAL_UA", "-25,-82,0"); SAL_FA = _e("SAL_FA", "-5,-140,0"); SAL_HA = _e("SAL_HA", "-10,0,0")


def smooth(u):
    u = max(0.0, min(1.0, u)); return u * u * (3 - 2 * u)


def lerp(a, b, u): return a + (b - a) * u


def mix(p1, p2, u):
    """Blend two poses."""
    out = {}
    for k in set(p1) | set(p2):
        a = p1.get(k, (0, 0, 0)); b = p2.get(k, (0, 0, 0))
        out[k] = tuple(lerp(x, y, u) for x, y in zip(a, b))
    return out


class Body:
    def __init__(self, hip_z, ankle_z, thigh, shin, bones, arm_scale=1.0):
        self.hip_z, self.ankle_z, self.a, self.b = hip_z, ankle_z, thigh, shin
        self.bones = set(bones); self.k = (thigh + shin) / 0.85; self.arm_scale = arm_scale
        self.tails = sorted(b for b in bones if b.startswith("tail."))

    # ----- 2-bone leg IK in the sagittal plane -----
    def leg(self, pose, side, foot_y, foot_z, hips_loc, pitch=0.0):
        """Place the ankle at (foot_y, ankle_z + foot_z) given the hips offset; adds thigh/shin/foot rotations."""
        hy, hz = hips_loc[1], self.hip_z + hips_loc[2]
        ty, tz = foot_y, self.ankle_z + foot_z
        dy, dz = ty - hy, hz - tz
        D = min(math.hypot(dy, dz), (self.a + self.b) * 0.999)
        alpha = math.atan2(dy, dz)                                   # + = ankle behind the hip
        beta = math.acos(max(-1, min(1, (self.a ** 2 + D ** 2 - self.b ** 2) / (2 * self.a * D))))
        gamma = math.acos(max(-1, min(1, (self.a ** 2 + self.b ** 2 - D ** 2) / (2 * self.a * self.b))))
        th = math.degrees(alpha - beta); sh = math.degrees(math.pi - gamma)
        hp = pose.get("hips", (0, 0, 0))[0]
        pose[f"thigh.{side}"] = (th - hp, pose.get(f"thigh.{side}", (0, 0, 0))[1], 0)
        pose[f"shin.{side}"] = (sh, 0, 0)
        pose[f"foot.{side}"] = (-(th + sh) + pitch, 0, 0)

    def tail(self, pose, t, amp=12, lift=0):
        for i, b in enumerate(self.tails):
            pose[b] = (lift - 4 * i, 0, amp * math.sin(TAU * t + i * 0.7))

    # ----- gait cycle -----
    def gait(self, p, L, lift, duty, drop, bob, lean, arm_amp, elbow, twist=6, foot_x=0.0):
        L *= self.k; lift *= self.k; drop *= self.k; bob *= self.k
        pose = {}
        loc = (0, 0, drop - bob * math.cos(2 * TAU * (p - duty / 2)))
        pose["loc"] = loc
        pose["hips"] = (0, 0, twist * math.cos(TAU * p))
        pose["spine"] = (lean, 0, -twist * 1.6 * math.cos(TAU * p))
        pose["head"] = (-lean * 0.7, 0, twist * 0.6 * math.cos(TAU * p))
        for side, off in (("L", 0.0), ("R", 0.5)):
            q = (p + off) % 1.0
            if q < duty:
                u = q / duty; y = -L / 2 + L * u; z = 0.0
                pitch = 30 * max(0, (u - 0.75) / 0.25) if duty < 0.55 else 18 * max(0, (u - 0.7) / 0.3)
            else:
                u = (q - duty) / (1 - duty); y = L / 2 - L * smooth(u); z = lift * math.sin(math.pi * u) ** 0.8
                pitch = -12 * math.sin(math.pi * u)
            sx = foot_x if side == "L" else -foot_x
            self.leg(pose, side, y, z, loc, pitch)
            sg = 1 if side == "L" else -1
            sw = arm_amp * math.cos(TAU * (p + off)) * self.arm_scale
            pose[f"upperarm.{side}"] = (sw, -sg * 7, 0)
            pose[f"forearm.{side}"] = (-elbow - max(0, -sw) * 0.4, 0, 0)
            pose[f"hand.{side}"] = (-8, 0, 0)
        self.tail(pose, p, 14, -10 if L > 0.9 else 0)
        return pose

    # ----- static postures -----
    def crouch_base(self, t=0.0, depth=0.36, lean=30):
        d = depth * self.k
        loc = (0, 0.04 * self.k, -d)
        pose = {"loc": loc, "hips": (8, 0, 0), "spine": (lean + 1.5 * math.sin(TAU * t), 0, 0), "head": (-lean * 0.8, 0, 0)}
        self.leg(pose, "L", -0.12 * self.k, 0, loc); self.leg(pose, "R", 0.16 * self.k, 0, loc)
        pose["thigh.L"] = (pose["thigh.L"][0], -6, 0); pose["thigh.R"] = (pose["thigh.R"][0], 6, 0)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (-30, -sg * 12, 0)
            pose[f"forearm.{side}"] = (-65, 0, 0)
            pose[f"hand.{side}"] = (-10, 0, 0)
        self.tail(pose, t, 8, 10)
        return pose

    def stand(self, t=0.0):
        br = math.sin(TAU * t)
        pose = {"loc": (0, 0, -0.012 * self.k * (1 + br) / 2), "spine": (2 + 1.5 * br, 0, 0), "head": (-1 - br, 0, 2 * math.sin(TAU * t * 0.5))}
        self.leg(pose, "L", -0.03, 0, pose["loc"]); self.leg(pose, "R", 0.03, 0, pose["loc"])
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (2 * br, -sg * (6 + 1.5 * br), 0)
            pose[f"forearm.{side}"] = (-14, 0, 0)
            pose[f"hand.{side}"] = (-6, 0, 0)
        self.tail(pose, t, 6)
        return pose


def cycle(arm, name, n, fn, step=2):
    frames = [(f, fn(f / n)) for f in range(0, n + 1, step)]
    frames[-1] = (n, fn(0.0))
    return make_action(arm, name, frames)


def build_all(arm, body, throw_arm="R", boss=False):
    B = body
    acts = []
    acts.append(cycle(arm, "idle", 60, lambda t: B.stand(t), 4))
    acts.append(cycle(arm, "walk", 32, lambda p: B.gait(p, 0.62, 0.11, 0.6, -0.02, 0.025, 4, 22, 18)))
    acts.append(cycle(arm, "run", 20, lambda p: B.gait(p, 1.3, 0.3, 0.38, -0.05, 0.05, 16, 42, 80, 8)))
    acts.append(cycle(arm, "sprint", 16, lambda p: B.gait(p, 1.65, 0.38, 0.34, -0.06, 0.06, 26, 55, 90, 9)))

    def cwalk(p):
        g = B.gait(p, 0.55, 0.12, 0.62, -0.33, 0.015, 32, 16, 60, 4)
        for side, sg in (("L", 1), ("R", -1)):
            g[f"upperarm.{side}"] = (g[f"upperarm.{side}"][0] - 25, -sg * 12, 0)
        g["head"] = (-26, 0, 0); g["hips"] = (8, 0, g["hips"][2])
        return g
    acts.append(cycle(arm, "crouch_idle", 60, lambda t: B.crouch_base(t), 4))
    acts.append(cycle(arm, "crouch_walk", 28, cwalk))

    # jump: tuck in the air (held pose)
    def jump(t):
        loc = (0, 0, 0)
        pose = {"loc": loc, "spine": (10, 0, 0), "head": (-8, 0, 0)}
        B.leg(pose, "L", -0.18 * B.k, 0.3 * B.k, loc, -10); B.leg(pose, "R", 0.1 * B.k, 0.18 * B.k, loc, 15)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (-35 + 6 * math.sin(TAU * t), -sg * 38, 0)
            pose[f"forearm.{side}"] = (-35, 0, 0)
        B.tail(pose, t, 10, 20)
        return pose
    acts.append(cycle(arm, "jump", 20, jump, 4))

    # ----- throw (right arm overhead; legs in a stride stance so it blends with standing) -----
    t_ = throw_arm; o_ = "L" if t_ == "R" else "R"; ts = -1 if t_ == "R" else 1      # ts: +Z turns towards the throwing side?
    def stance(pose, drop, fwd, back):
        loc = (0, 0.02, -drop * B.k); pose["loc"] = loc
        B.leg(pose, o_, -fwd * B.k, 0, loc); B.leg(pose, t_, back * B.k, 0, loc, 8)
        return pose
    ready = stance({"spine": (6, 0, 0), "head": (-4, 0, 0),
                    f"upperarm.{t_}": (-20, ts * -8, 0), f"forearm.{t_}": (-50, 0, 0),
                    f"upperarm.{o_}": (-15, -ts * -8, 0), f"forearm.{o_}": (-40, 0, 0)}, 0.03, 0.12, 0.12)
    cocked = stance({"hips": (0, 0, ts * 25), "spine": (-6, 0, ts * 30), "head": (4, 0, -ts * 45),
                     f"upperarm.{t_}": (30, ts * -95, 0), f"forearm.{t_}": (25, -ts * 85, 0), f"hand.{t_}": (30, 0, 0),
                     f"upperarm.{o_}": (-85, -ts * -15, 0), f"forearm.{o_}": (-12, 0, 0)}, 0.08, 0.3, 0.2)
    release = stance({"hips": (0, 0, -ts * 15), "spine": (22, 0, -ts * 28), "head": (-16, 0, ts * 30),
                      f"upperarm.{t_}": (-115, ts * -25, 0), f"forearm.{t_}": (-15, 0, 0), f"hand.{t_}": (-30, 0, 0),
                      f"upperarm.{o_}": (25, -ts * -20, 0), f"forearm.{o_}": (-70, 0, 0)}, 0.1, 0.36, 0.22)
    follow = stance({"hips": (0, 0, -ts * 22), "spine": (32, 0, -ts * 38), "head": (-24, 0, ts * 38),
                     f"upperarm.{t_}": (-45, ts * 15, 0), f"forearm.{t_}": (-35, 0, 0), f"hand.{t_}": (-20, 0, 0),
                     f"upperarm.{o_}": (30, -ts * -25, 0), f"forearm.{o_}": (-60, 0, 0)}, 0.12, 0.38, 0.25)
    for p_ in (cocked, release, follow, ready):
        B.tail(p_, 0, 0, 10)
    acts.append(make_action(arm, "throw_charge", [(0, cocked), (10, mix(cocked, {**cocked, f"hand.{t_}": (45, 0, 0), f"forearm.{t_}": (32, -ts * 88, 0)}, 1.0)), (20, cocked)]))
    acts.append(make_action(arm, "throw", [(0, cocked), (4, release), (9, follow), (20, ready)]))

    # ----- v41: carry a present in front of the chest with both hands (an upper-body layer, loops) -----
    def carry(t):
        pose = B.stand(t)
        bob = math.sin(TAU * t)
        pose["spine"] = (-4 + 1.2 * bob, 0, 0); pose["head"] = (2, 0, 0)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (-38 + 2 * bob, sg * 12, 0)
            pose[f"forearm.{side}"] = (-62 - 2 * bob, sg * 24, 0)
            pose[f"hand.{side}"] = (8, 0, sg * 10)
        return pose
    acts.append(cycle(arm, "carry", 40, carry, 2))

    # ----- scoop snow: squat, both hands dig, gather, pack the ball -----
    def scoop(t):
        base = B.crouch_base(0, 0.42, 48)
        ph = t * 3 % 1.0
        stage = int(t * 3)                    # 0 dig, 1 gather, 2 pack/pat
        if stage == 0:
            u = smooth(ph); ua = lerp(-45, -72, u); fa = lerp(-50, -12, u); sp = lerp(48, 58, u)
        elif stage == 1:
            u = smooth(ph); ua = lerp(-72, -55, u); fa = lerp(-12, -70, u); sp = lerp(58, 50, u)
        else:
            u = ph; ua = -50; fa = -80 + 12 * math.sin(TAU * u * 2); sp = 48
        base["spine"] = (sp, 0, 3 * math.sin(TAU * t)); base["head"] = (-sp * 0.6, 0, 0)
        for side, sg in (("L", 1), ("R", -1)):
            close = 18 if stage >= 1 else 6
            base[f"upperarm.{side}"] = (ua, sg * close * 0.6, -sg * close)
            base[f"forearm.{side}"] = (fa, 0, 0)
            base[f"hand.{side}"] = (-20 + (sg * 18 * math.sin(TAU * ph * 2) if stage == 2 else 0), 0, 0)
        return base
    acts.append(cycle(arm, "scoop", 36, scoop))

    # ----- build a snow wall: kneel, push snow forward, pack it with alternating palms -----
    def build(t):
        loc = (0, 0.05 * B.k, -0.4 * B.k)
        pose = {"loc": loc, "hips": (12, 0, 0)}
        B.leg(pose, "L", -0.32 * B.k, 0, loc)                                   # front foot planted
        B.leg(pose, "R", 0.34 * B.k, 0.0, loc, 0)
        pose["shin.R"] = (min(pose["shin.R"][0] + 25, 120), 0, 0)                # knee to the ground
        pose["foot.R"] = (pose["foot.R"][0] - 25 + 40, 0, 0)
        ph = t * 2 % 1.0
        push = smooth(ph / 0.45) if ph < 0.45 else 1 - smooth((ph - 0.45) / 0.55)
        pose["spine"] = (lerp(30, 52, push), 0, 6 * math.sin(TAU * t))
        pose["head"] = (-lerp(22, 36, push), 0, 0)
        for side, sg in (("L", 1), ("R", -1)):
            pat = max(0.0, math.sin(TAU * (ph * 2 + (0 if side == "L" else 0.5))))
            pose[f"upperarm.{side}"] = (lerp(-45, -82, push) + 10 * pat, sg * 10, -sg * 14)
            pose[f"forearm.{side}"] = (lerp(-70, -15, push) - 25 * pat, 0, 0)
            pose[f"hand.{side}"] = (lerp(-10, 55, push) - 20 * pat, 0, 0)            # palms pressing the snow
        B.tail(pose, t, 8, 10)
        return pose
    acts.append(cycle(arm, "build", 40, build))

    # ----- frozen (stiff, arms out) / hit / victory -----
    def frozen(t):
        loc = (0, 0, 0)
        pose = {"loc": loc, "spine": (-8, 0, 0), "head": (-12, 0, 0)}
        B.leg(pose, "L", -0.12, 0, loc); B.leg(pose, "R", 0.12, 0, loc)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (-30, -sg * 55, 0); pose[f"forearm.{side}"] = (-25, 0, 0); pose[f"hand.{side}"] = (0, 0, 0)
        B.tail(pose, 0, 0, 30)
        return pose
    acts.append(make_action(arm, "frozen", [(0, frozen(0)), (10, frozen(0))]))
    st = B.stand(0)
    hit = dict(st); hit.update({"spine": (-18, 0, 10), "head": (-25, 0, -10), "upperarm.L": (-20, -35, 0), "upperarm.R": (-20, 35, 0),
                                "forearm.L": (-50, 0, 0), "forearm.R": (-50, 0, 0)})
    acts.append(make_action(arm, "hit", [(0, st), (4, hit), (14, st)]))

    def victory(t):
        h = abs(math.sin(TAU * t)) * 0.12 * B.k
        loc = (0, 0, h - 0.03)
        pose = {"loc": loc, "spine": (-6, 0, 0), "head": (-10, 0, 0)}
        B.leg(pose, "L", -0.05, h * 0.6, loc); B.leg(pose, "R", 0.05, h * 0.6, loc)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (-150 + 12 * math.sin(TAU * t * 2), sg * 38, 0); pose[f"forearm.{side}"] = (-12, 0, 0)
        B.tail(pose, t, 25, 25)
        return pose
    acts.append(cycle(arm, "victory", 30, victory))

    # ----- menu gestures: wave hello (right hand high, forearm swinging), salute (hand to the brim, at attention) -----
    def wave(t):
        pose = B.stand(t)
        pose["spine"] = (-2, 0, 4); pose["head"] = (-6, 0, -6)
        pose["upperarm.R"] = (WAVE_UA[0], WAVE_UA[1], WAVE_UA[2])
        pose["forearm.R"] = (WAVE_FA[0], WAVE_FA[1], WAVE_FA[2] + 38 * math.sin(TAU * t * 2))
        pose["hand.R"] = (0, 0, 10 * math.sin(TAU * t * 2 - 0.6))
        return pose
    acts.append(cycle(arm, "wave", 40, wave))

    def salute(t):
        loc = (0, 0, 0)
        pose = {"loc": loc, "spine": (-4, 0, 0), "head": (-4 + 1.0 * math.sin(TAU * t), 0, 0)}
        B.leg(pose, "L", 0.0, 0, loc); B.leg(pose, "R", 0.0, 0, loc)
        pose["upperarm.L"] = (0, -6, 0); pose["forearm.L"] = (-6, 0, 0); pose["hand.L"] = (0, 0, 0)
        pose["upperarm.R"] = SAL_UA; pose["forearm.R"] = SAL_FA; pose["hand.R"] = SAL_HA
        B.tail(pose, t, 4, 0)
        return pose
    acts.append(cycle(arm, "salute", 40, salute, 4))

    # ----- dance: a little toy-soldier jig (hop from foot to foot, hands on hips then up) -----
    def dance(t):
        side_hop = math.sin(TAU * t * 2)
        h = abs(math.sin(TAU * t * 2)) * 0.07 * B.k
        loc = (0.04 * side_hop * B.k, 0, h - 0.02)
        pose = {"loc": loc, "hips": (0, 0, 10 * side_hop), "spine": (-4, 6 * side_hop, -8 * side_hop), "head": (-6, -8 * side_hop, 12 * side_hop)}
        up = t >= 0.5
        B.leg(pose, "L", -0.05, h * 0.5 + (0.12 * B.k * max(0, side_hop) if not up else 0.0), loc, -10 * max(0, side_hop))
        B.leg(pose, "R", 0.05, h * 0.5 + (0.12 * B.k * max(0, -side_hop) if not up else 0.0), loc, -10 * max(0, -side_hop))
        for side, sg in (("L", 1), ("R", -1)):
            if up:
                pose[f"upperarm.{side}"] = (-140 + 20 * math.sin(TAU * t * 4 + sg), sg * 30, 0); pose[f"forearm.{side}"] = (-20, 0, 0)
            else:
                pose[f"upperarm.{side}"] = (10, -sg * 45, 0); pose[f"forearm.{side}"] = (-95, sg * 30, 0); pose[f"hand.{side}"] = (0, 0, 0)
        B.tail(pose, t, 30, 25)
        return pose
    acts.append(cycle(arm, "dance", 48, dance))

    # ----- shake: brrr, shaking the snow off after thawing (fast shiver, arms rubbing) -----
    def shake(t):
        pose = B.stand(0)
        f = math.sin(TAU * t * 6) * (1 - 0.6 * t)
        pose["hips"] = (0, 0, 12 * f); pose["spine"] = (4, 6 * f, -14 * f); pose["head"] = (-4, 10 * f, 20 * f)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (-20 + 8 * f * sg, -sg * 25, sg * 30); pose[f"forearm.{side}"] = (-100 + 10 * f, sg * 25, 0)
        B.tail(pose, t * 4, 35, 20)
        return pose
    acts.append(cycle(arm, "shake", 24, shake, 1))

    # ----- bow: a courteous bow, right hand to the chest, left arm behind the back -----
    def bow(t):
        u = math.sin(math.pi * min(1.0, t * 1.15)) ** 0.7
        pose = B.stand(0)
        pose["hips"] = (16 * u, 0, 0); pose["spine"] = (32 * u, 0, 0); pose["head"] = (10 * u, 0, 0)
        pose["upperarm.R"] = (-35 * u, 20 * u, 0); pose["forearm.R"] = (-95 * u - 14, -25 * u, 0)
        pose["upperarm.L"] = (25 * u, -10, 0); pose["forearm.L"] = (-60 * u - 14, 0, 0)
        B.leg(pose, "L", -0.03, 0, pose["loc"]); B.leg(pose, "R", 0.08 * u, 0, pose["loc"])
        B.tail(pose, t, 10, 10)
        return pose
    acts.append(cycle(arm, "bow", 40, bow))
    if boss:
        import bpy
        for a in [a for a in acts if a.name == "idle"]:       # v41: the king has his own idle (boss_clips)
            acts.remove(a); bpy.data.actions.remove(a)
        acts += boss_clips(arm, B)
    return [a.name for a in acts]


def ease_out_back(u, k=1.7):
    u = max(0.0, min(1.0, u)); u -= 1.0
    return 1 + u * u * ((k + 1) * u + k)


def boss_clips(arm, B):
    """v41: the Mouse King's moves, redone: every frame keyed (smooth), anticipation before each action, overshoot and
    follow-through after it, the head and tail lagging behind the body. Plus his own idle: a heavy, menacing stance."""
    acts = []

    def idle(t):         # heavy breathing, weight shifting from foot to foot, a slow look around, tail lashing
        br = math.sin(TAU * t * 2); sw = math.sin(TAU * t)
        loc = (0.025 * B.k * sw, 0, -0.03 * B.k - 0.012 * B.k * (1 + br) / 2)
        pose = {"loc": loc, "hips": (4, 0, -5 * sw), "spine": (6 + 2.5 * br, 3 * sw, 6 * sw),
                "head": (-8 - 2 * br, 4 * math.sin(TAU * t + 1.0), 16 * math.sin(TAU * t - 0.6))}
        B.leg(pose, "L", -0.1 * B.k, 0, loc); B.leg(pose, "R", 0.1 * B.k, 0, loc)
        pose["upperarm.L"] = (20, 40, 0); pose["forearm.L"] = (-105, 25, 0); pose["hand.L"] = (0, 0, 0)        # fist on the hip
        tap = max(0.0, math.sin(TAU * t * 4)) ** 3                                                            # baton tapping the palm
        pose["upperarm.R"] = (-30 - 6 * tap, -18, 0); pose["forearm.R"] = (-70 - 18 * tap, -20, 0); pose["hand.R"] = (-10 - 14 * tap, 0, 0)
        B.tail(pose, t, 28, 18)
        return pose
    acts.append(cycle(arm, "idle", 60, idle, 1))

    def appear(t):       # crouched low -> springs up, arms flung wide with an overshoot, head thrown back in a long laugh
        u = ease_out_back(t / 0.4); lf = max(0.0, t - 0.4) / 0.6
        loc = (0, 0, -0.34 * B.k * (1 - min(u, 1.0)) + 0.03 * B.k * max(0.0, u - 1.0))
        laugh = math.sin(TAU * lf * 5) * (1 - lf * 0.5)
        pose = {"loc": loc, "hips": (16 * (1 - u), 0, 0), "spine": (40 * (1 - u) - 14 * u + 3 * laugh, 0, 0),
                "head": (-24 * (1 - u) - 26 * u + 8 * laugh, 0, 4 * math.sin(TAU * lf * 1.5))}
        B.leg(pose, "L", -0.15 * B.k, 0, loc); B.leg(pose, "R", 0.15 * B.k, 0, loc)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (lerp(-15, -45, u) + 5 * laugh, -sg * lerp(18, 100, u), 0)
            pose[f"forearm.{side}"] = (lerp(-80, -20, u) + 8 * laugh, 0, 0)
            pose[f"hand.{side}"] = (lerp(0, -35, u), 0, 0)
        B.tail(pose, t * 1.5, 22 + 22 * min(u, 1.0), 32)
        return pose
    acts.append(make_action(arm, "boss_appear", [(f, appear(f / 60)) for f in range(0, 61)]))

    def attack(t):       # wind-up (lean back, both fists high), a crushing two-handed throw, recoil and settle
        up = smooth(t / 0.42); dn = ease_out_back((t - 0.42) / 0.2, 1.2) if t > 0.42 else 0.0; back = smooth((t - 0.72) / 0.28) if t > 0.72 else 0.0
        loc = (0, 0.04 * B.k * up * (1 - dn), -0.08 * B.k * dn * (1 - back))
        sp = lerp(lerp(0, -22, up), 34, dn) * (1 - back)
        pose = {"loc": loc, "spine": (sp, 0, 6 * up * (1 - dn)), "head": (-sp * 0.5 + 6 * dn * (1 - back), 0, 0), "hips": (8 * dn * (1 - back), 0, 0)}
        B.leg(pose, "L", -0.18 * B.k, 0, loc); B.leg(pose, "R", 0.18 * B.k, 0.03 * B.k * up * (1 - dn), loc, 10 * dn)
        for side, sg in (("L", 1), ("R", -1)):
            ua = lerp(lerp(-10, -175, up), -50, dn); ua = lerp(ua, -12, back)
            pose[f"upperarm.{side}"] = (ua, -sg * lerp(15, 25, up * (1 - dn)), 0)
            pose[f"forearm.{side}"] = (lerp(-20, -80 * up, 1 - dn) * (1 - back) - 16 * back, 0, 0)
            pose[f"hand.{side}"] = (-20 * up * (1 - dn) + 25 * dn * (1 - back), 0, 0)
        B.tail(pose, t * 2, 34, 22)
        return pose
    acts.append(make_action(arm, "boss_attack", [(f, attack(f / 36)) for f in range(0, 37)]))

    def summon(t):       # baton thrust up high, the other hand calls them in; the whole body pumps with each call
        u = ease_out_back(t / 0.25, 1.3)
        bk = math.sin(TAU * t * 2.5) * min(u, 1.0)
        pose = B.stand(0)
        pose["loc"] = (0, 0, -0.04 * B.k * max(0.0, bk))
        pose["spine"] = (-10 * u + 4 * bk, 0, -12 * u); pose["head"] = (-16 * u + 6 * bk, 0, 20 * u)
        pose["upperarm.R"] = (-165 * u, 22 * u, 0); pose["forearm.R"] = (-12 - 8 * bk, 0, 0); pose["hand.R"] = (-10 * bk, 0, 0)
        pose["upperarm.L"] = (-75 * u, -32 * u, 0); pose["forearm.L"] = (-40 - 55 * max(0, bk), 0, 0); pose["hand.L"] = (-45 * max(0, bk), 0, 0)
        B.leg(pose, "L", -0.1 * B.k, 0, pose["loc"]); B.leg(pose, "R", 0.1 * B.k, 0, pose["loc"])
        B.tail(pose, t * 2, 34, 30)
        return pose
    acts.append(make_action(arm, "boss_summon", [(f, summon(f / 42)) for f in range(0, 43)]))

    def defeat(t):       # hit: staggers back two steps, sways, then sinks to one knee, head hanging, tail limp
        st = smooth(t / 0.28); sway = math.sin(TAU * min(t, 0.5) * 3) * (1 - smooth(t / 0.5)); kn = smooth((t - 0.32) / 0.45) if t > 0.32 else 0.0
        loc = (0.03 * B.k * sway, 0.14 * B.k * st, -0.42 * B.k * kn)
        pose = {"loc": loc, "hips": (lerp(-14 * st, 18, kn), 0, 6 * sway), "spine": (lerp(-24 * st, 36, kn), 4 * sway, 8 * kn + 8 * sway),
                "head": (lerp(-30 * st, 34, kn), 0, -12 * kn + 10 * sway)}
        B.leg(pose, "L", lerp(-0.1, -0.3, kn) * B.k, 0.04 * B.k * max(0.0, sway), loc); B.leg(pose, "R", lerp(0.14, 0.3, kn) * B.k, 0, loc)
        if kn > 0: pose["shin.R"] = (pose["shin.R"][0] + 30 * kn, 0, 0)
        for side, sg in (("L", 1), ("R", -1)):
            pose[f"upperarm.{side}"] = (lerp(-65 * st, -8, kn), -sg * lerp(45 * st, 10, kn), 0)
            pose[f"forearm.{side}"] = (lerp(-45 * st, -28, kn), 0, 0)
        B.tail(pose, t * (1 - kn), 16 * (1 - kn), -12 * kn)
        return pose
    acts.append(make_action(arm, "boss_defeat", [(f, defeat(f / 54)) for f in range(0, 55)]))
    return acts
