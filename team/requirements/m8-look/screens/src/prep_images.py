"""Prepares the pictures the M8 screen mockups place (gui-designer, 2026-12-02). Run: python prep_images.py
Every picture is a real render already in the repo, cropped to its content; silhouettes are the same render filled ink (the Book's rule:
a silhouette is the capture of the real model, filled). Nothing is drawn. Bags are cut from m7-look/bags/bags_row.png (real bag renders)."""
import os, json
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/") + "/"
GAME = HERE + "../../../../../"
R = GAME + "assets-src/renders/"
Z7 = GAME + "team/requirements/m7-look/creatures/"
OUT = HERE + "img/"
SIL = (0x1C, 0x25, 0x30)
src = {}
for z in range(1, 7):
    for t in range(1, 7):
        cid = "z%d_t%d" % (z, t)
        if z == t: src[cid] = R + "%s_portrait@2x.png" % cid
        else:
            for sub in "abc":
                p = R + "m6/%s/%s@2x.png" % (sub, cid)
                if os.path.exists(p): src[cid] = p
src["sp_champ"] = R + "m6/a/sp_champ@2x.png"
src["z1_t0"] = R + "z1_t0@2x.png"
for cid in ["z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap"]:
    src[cid] = Z7 + "concept_%s_front.png" % cid
sizes = {}
for cid, p in src.items():
    im = Image.open(p).convert("RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    # pad to a square so every picture fits a box the same way
    s = max(im.size); sq = Image.new("RGBA", (s, s), (0, 0, 0, 0)); sq.paste(im, ((s - im.size[0]) // 2, (s - im.size[1]) // 2))
    sq.save(OUT + cid + ".png")
    a = sq.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    sil = Image.new("RGBA", sq.size, SIL + (0,)); sil.putalpha(a)
    sil.save(OUT + cid + "_sil.png")
    sizes[cid] = s
# bags: the nine bag renders in bags_row.png (six live bags, then the three bag-7 candidates)
row = Image.open(GAME + "team/requirements/m7-look/bags/bags_row.png").convert("RGBA")
for i, cx in enumerate([215, 465, 715, 963, 1200, 1440, 1780, 2030, 2268]):
    row.crop((cx - 125, 130, cx + 125, 645)).save(OUT + "bag%d.png" % (i + 1))
json.dump(sizes, open(OUT + "sizes.json", "w"))
print(len(src), "creatures,", "9 bags")
missing = [c for c in src if not os.path.exists(src[c])]
print("missing", missing)

# Labelled PLACEHOLDER slots for icons that do not exist yet (cream square, hatched edge, the slot's name). Not icons: each is listed in
# the README as a new icon to generate in Higgsfield, in board 04's style.
from PIL import ImageDraw, ImageFont
def placeholder(name, label):
    S = 256; im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((6, 6, S - 7, S - 7), 18, fill=(0xFF, 0xF6, 0xD6, 255), outline=(0x6B, 0x5A, 0x1E, 255), width=8)
    for i in range(-S, S, 28): d.line((i, S - 14, i + 28, S - 42), fill=(0xC9, 0xB9, 0x8A, 255), width=5)
    try: f = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 44)
    except Exception: f = ImageFont.load_default()
    lines = label.split("\n"); y = S / 2 - len(lines) * 26
    for ln in lines:
        w = d.textlength(ln, font=f); d.text(((S - w) / 2, y), ln, font=f, fill=(0x6B, 0x5A, 0x1E, 255)); y += 52
    im.save(OUT + "ph_" + name + ".png")
for n, l in [("zone7", "ZONE 7\nICON"), ("star", "STAR\nMARK"), ("bonus", "ZONE\nBONUS"), ("perk_cash", "PERK\nICON 1"),
             ("perk_power", "PERK\nICON 2"), ("perk_carry", "PERK\nICON 3"), ("perks", "PERKS\nICON"), ("fusion", "FUSION\nICON"),
             ("fused", "FUSED\nMARK"), ("base", "BIGGER\nBASE"), ("combo", "COMBO\nICON")]:
    placeholder(n, l)
print("placeholders written")

# The art-director's bag-upgrade examples (m8-look/renders/bags_upgrades.png): the bag keeps its tier look, the upgrade is worn on top.
up = Image.open(GAME + "team/requirements/m8-look/renders/bags_upgrades.png").convert("RGBA")
for i, cx in enumerate([270, 548, 830, 1100, 1420, 1680, 1935, 2180]):
    up.crop((cx - 135, 140, cx + 135, 680)).save(OUT + "bagup%d.png" % i)
print("bag upgrades cut")
