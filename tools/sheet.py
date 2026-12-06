"""usage: python3 tools/sheet.py <dir> <out.png> [cols] [w] — contact sheet of all PNGs in dir with file names"""
import sys, glob, os
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]; cols = int(sys.argv[3]) if len(sys.argv) > 3 else 8; W = int(sys.argv[4]) if len(sys.argv) > 4 else 240
fs = sorted(f for f in glob.glob(d + "/*.png") if not os.path.basename(f).startswith("_"))
im0 = Image.open(fs[0]); H = int(W * im0.height / im0.width)
sh = Image.new("RGB", (W * cols, (H + 16) * ((len(fs) + cols - 1) // cols)), (20, 22, 30)); dr = ImageDraw.Draw(sh)
for i, f in enumerate(fs):
    x, y = (i % cols) * W, (i // cols) * (H + 16)
    sh.paste(Image.open(f).convert("RGB").resize((W, H)), (x, y + 16)); dr.text((x + 3, y + 2), os.path.basename(f)[:-4], fill=(230, 220, 180))
sh.save(out); print(out, len(fs))
