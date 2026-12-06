"""Fit check: Nutcrackers wearing shop accessories. ./blender.sh scripts/outfit_preview.py -> renders/outfits.png"""
import sys, os, math; sys.path.append(os.path.dirname(__file__))
import bpy
from common import reset, ROOT
from turnaround import load, label, stage

OUTFITS2 = [("Chullo", "Snood", None, None), ("Chullo", "Garland", "CarnivalMask", "FurGloveL FurGloveR"), (None, "OrderSash", None, "Mantle"),
           (None, "FurBoa", "CarnivalMask", "IceGauntletL IceGauntletR"), ("Chullo", "OrderSash", None, "Mantle"), (None, "Garland", None, "FurGloveL FurGloveR")]
OUTFITS = [("Ushanka", "Scarf", None, None), ("SantaHat", None, "Goggles", "MittenL MittenR"), ("KnitHat", "Scarf", "Earmuffs", "Backpack"),
           ("MinerHelmet", None, "Sunglasses", "Cape"), ("TopHat", "Scarf", None, "Wings"), ("IceCrown", None, None, "Cape")]
ACC = os.path.join(ROOT, "snowfight3d", "models", "accessories.glb")
if os.environ.get("SET")=="2": OUTFITS = OUTFITS2
reset()
top = 0
for i, outfit in enumerate(OUTFITS):
    x = (i - 2.5) * 1.5
    rz = float(os.environ.get("RZ","-35")) if i % 2 == 0 else float(os.environ.get("RZ2","160"))
    root, h = load("nutcracker", x, rz); top = max(top, h)
    want = {"Acc_" + n for part in outfit if part for n in part.split()}
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ACC)
    for o in [o for o in bpy.data.objects if o not in before]:
        if o.name.split(".")[0] not in want: bpy.data.objects.remove(o)
        else: o.parent = root
    root.location.x = x
    for c in root.children:
        if c.name.startswith("Hat"): c.hide_render = True
    label(str(outfit[0] or outfit[1]), x, -0.4, 0.2)
for m in bpy.data.materials:
    if m.name.startswith("AccTint") and m.use_nodes:
        b = m.node_tree.nodes.get("Principled BSDF")
        if b: b.inputs["Base Color"].default_value = (0.1, 0.25, 0.7, 1) if m.name.startswith("AccTint2") else (0.55, 0.05, 0.12, 1)
stage(1.5 * 6, top + 1.0, os.environ.get("OUT","outfits.png"), (2200, 900), cz=(top - 0.7) / 2 + 0.05)
