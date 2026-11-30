"""Adds the name labels under each tile of assets-src/renders/m6/c/m6c_render_sheet.png (plain Python + Pillow, after build_m6c.py --sheet).
  python tools/blender/label_sheet_m6c.py
Under each tile: the label row, then (left) the 64 px silhouette with the fists, the 64 px silhouette with FistL/FistR hidden,
and (right) the play-camera render on the zone floor colour (az 0, el 30)."""
import os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
REND = os.path.abspath(os.path.join(HERE, "..", "..", "assets-src", "renders", "m6", "c"))
ROWS = [("z5_t1", "Cinder Newt"), ("z5_t2", "Ash Bat"), ("z5_t3", "Coal Boar"), ("z5_t4", "Molten Gorilla"), ("z5_t6", "Magma Hydra"),
        ("z6_t1", "Moon Mite"), ("z6_t2", "Orbit Jelly"), ("z6_t3", "Comet Hound"), ("z6_t4", "Nebula Ray"), ("z6_t5", "Void Mantis")]
T, PAD, LAB, LOW = 256, 8, 22, 120
im = Image.open(os.path.join(REND, "m6c_render_sheet.png")).convert("RGB")
d = ImageDraw.Draw(im)
try:
    f = ImageFont.truetype("arial.ttf", 15)
except Exception:
    f = ImageFont.load_default()
small = ImageFont.load_default()
for i, (cid, nm) in enumerate(ROWS):
    r, c = divmod(i, 5)
    x0 = PAD + c * (T + PAD); y0 = PAD + r * (T + LAB + LOW + PAD)
    d.text((x0 + 2, y0 + T + 3), "%s  %s" % (cid, nm), fill=(20, 20, 30), font=f)
    d.text((x0 + 2, y0 + T + LAB + 66), "fists", fill=(70, 70, 90), font=small)
    d.text((x0 + 70, y0 + T + LAB + 66), "no fists", fill=(70, 70, 90), font=small)
    d.text((x0 + 2, y0 + T + LAB + 82), "64 px silhouettes", fill=(70, 70, 90), font=small)
im.save(os.path.join(REND, "m6c_render_sheet.png"))
print("labelled")
