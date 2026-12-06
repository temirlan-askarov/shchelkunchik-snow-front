"""Combine anim_preview frames into one image: python3 scripts/contact_sheet.py <dir> <out.png>"""
import sys, os
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
names = sorted({f.rsplit("_", 1)[0] for f in os.listdir(d) if f.endswith(".png")}, key=lambda n: os.path.getmtime(os.path.join(d, n + "_0.png")))
W, H = 150, 190
sheet = Image.new("RGB", (W * 4 * 2 + 20, ((len(names) + 1) // 2) * (H + 16)), (230, 236, 246))
dr = ImageDraw.Draw(sheet)
for i, n in enumerate(names):
    cx, cy = (i % 2) * (W * 4 + 20), (i // 2) * (H + 16)
    dr.text((cx + 4, cy + 2), n, fill=(20, 30, 60))
    for k in range(4):
        p = os.path.join(d, f"{n}_{k}.png")
        if os.path.exists(p): sheet.paste(Image.open(p).resize((W, H)), (cx + k * W, cy + 14))
sheet.save(out)
