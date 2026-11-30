"""Adds the name labels under each tile of assets-src/renders/m6/b/m6b_render_sheet.png (plain Python + Pillow, after build_m6b.py --sheet).
  python tools/blender/label_sheet_m6b.py"""
import os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
REND = os.path.abspath(os.path.join(HERE, "..", "..", "assets-src", "renders", "m6", "b"))
ROWS = [("z3_t1", "Pinch Crab"), ("z3_t2", "Plunder Parrot"), ("z3_t4", "Tangle Squid"), ("z3_t5", "Cannon Turtle"), ("z3_t6", "Tidal Kraken"),
        ("z4_t1", "Waddle Penguin"), ("z4_t2", "Tusk Walrus"), ("z4_t3", "Flurry Fox"), ("z4_t5", "Glacier Mammoth"), ("z4_t6", "Aurora Owl")]
T, PAD, LAB, SIL = 256, 8, 22, 64
im = Image.open(os.path.join(REND, "m6b_render_sheet.png")).convert("RGB")
d = ImageDraw.Draw(im)
try:
    f = ImageFont.truetype("arial.ttf", 15)
except Exception:
    f = ImageFont.load_default()
for i, (cid, nm) in enumerate(ROWS):
    r, c = divmod(i, 5)
    x0 = PAD + c * (T + PAD); y0 = PAD + r * (T + SIL + LAB + PAD)
    d.text((x0 + SIL + 8, y0 + T + 4), "%s  %s" % (cid, nm), fill=(20, 30, 20), font=f)
    d.text((x0 + SIL + 8, y0 + T + 24), "64 px silhouette at left", fill=(70, 90, 70), font=ImageFont.load_default())
im.save(os.path.join(REND, "m6b_render_sheet.png"))
print("labelled")
