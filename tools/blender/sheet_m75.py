"""M7.5 wave 0: contact sheets, built model beside its approved concept (plain python + Pillow, after verify_m75.py renders).
  python tools/blender/sheet_m75.py
Writes team/verification/m75-creature-models/sheet_<id>.png: APPROVED front | BUILT front (same camera) | APPROVED hero |
BUILT three-quarter (same camera, same ground, same avatar) | BUILT back three-quarter, with a caption row (name, tier, body
type, triangles, groups, height) read from the groups.json and m75_verify.json; and lineup.png: the approved lineup above the
built lineup (same camera, true sizes, an avatar first)."""
import json, os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
CON = os.path.join(REPO, "team", "requirements", "m7-look", "creatures")
VER = os.path.join(REPO, "team", "verification", "m75-creature-models")
REND = os.path.join(VER, "renders")
OUT = os.path.join(REPO, "assets-src", "models", "m7")
IDS = ["z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap"]
BG = (222, 222, 222)


def font(n):
    for f in ("arialbd.ttf", "arial.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(f, n)
        except OSError:
            pass
    return ImageFont.load_default()


def tile(path, w, h):
    im = Image.open(path).convert("RGBA")
    im.thumbnail((w, h), Image.LANCZOS)
    t = Image.new("RGBA", (w, h), BG + (255,))
    t.alpha_composite(im, ((w - im.width) // 2, (h - im.height) // 2))
    return t.convert("RGB")


def sheet(cid, ver):
    g = json.load(open(os.path.join(OUT, cid + ".groups.json")))
    v = ver[cid]
    panels = [("APPROVED front", os.path.join(CON, "concept_%s_front.png" % cid), 450, 450),
              ("BUILT front (FBX)", os.path.join(REND, cid + "_front.png"), 450, 450),
              ("APPROVED three-quarter", os.path.join(CON, "concept_%s_hero.png" % cid), 500, 450),
              ("BUILT three-quarter (FBX)", os.path.join(REND, cid + "_34.png"), 500, 450),
              ("BUILT back", os.path.join(REND, cid + "_back.png"), 450, 450)]
    W = sum(p[2] for p in panels) + 10 * (len(panels) + 1); TOP = 92; LAB = 30
    H = TOP + LAB + 450 + 10
    S = Image.new("RGB", (W, H), (250, 250, 250)); d = ImageDraw.Draw(S)
    d.text((10, 8), "%s  %s  (%s, body type %d %s)" % (g["name"], cid, g["tier"], g["body_type"], g["body_type_name"]),
           fill=(20, 21, 28), font=font(30))
    neon = ", ".join(m[0] for m in g["neon_meshes"]) or "none"
    d.text((10, 50), "tris %d (target %d, cap %d) | groups %s | Neon %s | built %.2f studs tall, tier H %.1f | checks %s"
           % (g["tris"], g["target"], g["hard_cap"], ", ".join(m[0] for m in g["meshes"]), neon, g["height_studs_built"],
              g["H"], "PASS" if v["ok"] else "FAIL " + "; ".join(v["problems"])), fill=(60, 60, 70), font=font(19))
    x = 10
    for lab, p, w, h in panels:
        d.text((x, TOP + 2), lab, fill=(20, 21, 28) if lab.startswith("BUILT") else (120, 70, 20), font=font(20))
        S.paste(tile(p, w, h), (x, TOP + LAB))
        x += w + 10
    path = os.path.join(VER, "sheet_%s.png" % cid)
    S.save(path)
    return path


def lineup():
    a = Image.open(os.path.join(CON, "lineup.png")).convert("RGB")
    b = Image.open(os.path.join(REND, "lineup.png")).convert("RGB")
    W = max(a.width, b.width); LAB = 44
    S = Image.new("RGB", (W, a.height + b.height + 2 * LAB), (250, 250, 250)); d = ImageDraw.Draw(S)
    d.text((12, 8), "APPROVED lineup (concept): avatar, then " + ", ".join(IDS), fill=(120, 70, 20), font=font(28))
    S.paste(a, (0, LAB))
    d.text((12, a.height + LAB + 8), "BUILT lineup (the FBX files, m75-atlas.png), same camera and true sizes", fill=(20, 21, 28), font=font(28))
    S.paste(b, (0, a.height + 2 * LAB))
    path = os.path.join(VER, "lineup.png")
    S.save(path)
    return path


if __name__ == "__main__":
    ver = json.load(open(os.path.join(OUT, "m75_verify.json")))
    for cid in IDS:
        print("wrote", sheet(cid, ver))
    print("wrote", lineup())
