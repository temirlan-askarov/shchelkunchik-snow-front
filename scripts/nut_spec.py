"""Shared body measurements of the Nutcracker. nutcracker.py builds the body from these numbers and
accessories.py fits every shop item to the same numbers, so clothes sit on the body exactly.
Space: faces -Y, feet at Z=0, X = character's left."""
import math

SY = 0.86                      # torso depth / width ratio (elliptical cross-section)
# coat outer profile (radius in X, z) from hem to neck
TORSO = [(0.375, 0.80), (0.36, 0.86), (0.335, 0.93), (0.305, 0.99), (0.298, 1.04), (0.306, 1.14),
         (0.316, 1.26), (0.316, 1.36), (0.306, 1.45), (0.284, 1.52), (0.245, 1.575), (0.19, 1.61), (0.15, 1.625)]
BELT_Z = 1.0
NECK_Z = 1.625                 # top of the coat
COLLAR = (0.165, 1.6, 1.69)    # stand collar radius, z0, z1

HEAD_Z0, HEAD_Z1 = 1.665, 2.035
HEAD_HX, HEAD_HY = 0.2, 0.19   # half sizes of the rounded head block
HEAD_BEVEL = 0.085
HEAD_CZ = (HEAD_Z0 + HEAD_Z1) / 2
FACE_Y = -HEAD_HY              # front plane of the face
EYE_Z, EYE_X = 1.885, 0.088
HAIR_OUT = 0.228               # side hair never goes further out than this (hats / ushanka flaps sit outside)
HAIR_BACK = 0.255              # back hair never goes further back than this
HAIR_TOP = 1.935               # hair stays below this so hat brims cover it
HAT_SEAT = 2.0                 # brim line of hats
HAT_R = 0.252                  # minimum inner radius of anything worn around the top of the head

SHOULDER_X, SHOULDER_Z = 0.41, 1.53
HAND_Z = 0.95                  # centre of the glove
HIP_X, HIP_Z = 0.15, 0.95


def torso_r(z):
    """Coat radius (X) at height z."""
    p = TORSO
    if z <= p[0][1]: return p[0][0]
    for (r0, z0), (r1, z1) in zip(p, p[1:]):
        if z0 <= z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return p[-1][0]


def on_torso(a, z, off=0.0):
    """Point on the coat surface at angle a (0 = front, +pi/2 = character's left) and height z, pushed out by off."""
    r = torso_r(z) + off
    return (math.sin(a) * r, -math.cos(a) * (r * SY + (off * (1 - SY))), z)


def back_y(z, off=0.0):
    return torso_r(z) * SY + off


def front_y(z, off=0.0):
    return -(torso_r(z) * SY + off)
