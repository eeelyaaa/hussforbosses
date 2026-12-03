"""Builds event-rush-weekend.figcraft (EVT-RUSH-1, the Rush Weekend Event card cover) with the FigCraft CLI, and exports it.
2026-12-02 art-director (artdir-rushcover). No generation. Spec: team/requirements/event-rush-weekend.md.

  python build_event_rush.py                      # placeholder background (the released fight thumbnail)
  python build_event_rush.py --bg <capture.png>   # SWAP THE BACKGROUND: the one step; rebuilds the file and every export

The background is one image layer, "Picture/BACKGROUND", the bottom layer of every option frame, placed cover-fit (scaled
to fill 1920 x 1080, centred; --oy shifts it up/down in px, --zoom >1 crops in). Rebuilding replaces the .figcraft, so edits
made by hand in the FigCraft app are lost: change this script instead.
Two passes: pass 1 builds the options and exports them; pass 2 adds the tile-check frame (the exports at 320 x 180 on a
light and a dark ground) and exports it."""
import json, os, re, subprocess, sys, argparse
from PIL import Image

P = "C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/assets-src/page/"
E = P + "export/"
FC = "C:/Program Files/ArtCraft/FigCraft/figcraft-cli.exe"
OUT = P + "event-rush-weekend.figcraft"
PLACEHOLDER = P + "generated/thumb2_fight.png"
ap = argparse.ArgumentParser()
ap.add_argument("--bg", default=PLACEHOLDER)
ap.add_argument("--zoom", type=float, default=1.0)
ap.add_argument("--oy", type=float, default=0.0)
ap.add_argument("--tmp", default=os.environ.get("TMPDIR", os.path.dirname(OUT)))
A = ap.parse_args()
BG = A.bg.replace("\\", "/")
SCRIPT = A.tmp.replace("\\", "/") + "/event-rush-weekend-script.json"

# style guide section 3 (palette) and 6 (type); the release-art title treatment (release-art.md section 4)
INK, WHITE, BLUE, BLUELIP = "#101820", "#FFFFFF", "#1F6FD6", "#164E96"
LEGEND, LEGENDLIP, MYTHIC, MYTHICLIP = "#FF9F1A", "#B87213", "#FF3D7F", "#B82C5C"  # rarity tier chips, lip = fill x 0.72
MB = ("Montserrat", "Black")
EM = {"RUSH WEEKEND": 8.87, "RUSH": 2.94, "WEEKEND": 5.58, "RARE RUSHES ALL WEEKEND": 15.81, "MORE": 3.19, "LEGENDARY": 6.63, "MYTHIC": 4.18}  # measured in FigCraft at 100 px
TOP, CAP = 0.25, 0.72  # glyph top offset and cap height, in em (measured)
SAFE = (384, 216, 1152, 648)  # the middle 60%: the event image's crop is undocumented (experience-events.md)

cmds = []
def add(command, **params):
    name = "n%d" % len(cmds); cmds.append({"command": command, "as": name, "params": params}); return {"$ref": name}
def node(t, parent, name, x, y, w=None, h=None, text=None, **props):
    p = {"type": t, "name": name, "x": x, "y": y, "select": False}
    if parent is not None: p["parent"] = parent
    if w is not None: p["width"] = w
    if h is not None: p["height"] = h
    if text is not None: p["text"] = text
    if props: p["props"] = props
    return add("node.create", **p)
def frame(parent, name, x, y, w, h, fill="none", clip=True, **props):
    return node("frame", parent, name, x, y, w, h, fill=fill, clip=clip, **props)
def rect(parent, name, x, y, w, h, fill, **props):
    return node("rectangle", parent, name, x, y, w, h, fill=fill, **props)
def text(parent, s, x, y, size, color=INK, name=None, ol=0):
    p = dict(fontFamily=MB[0], fontStyle=MB[1], fontSize=size, fill=color, textAutoResize="widthAndHeight")
    if ol: p.update(stroke=INK, strokeWeight=ol, strokeAlign="outside", strokeJoin="round")
    return node("text", parent, name or ("Text/" + s[:24]), x, y, None, None, text=s, **p)
def title(parent, s, cx, glyph_top, size, ol, sh, name=None):
    """White Montserrat Black, ink outline, hard ink shadow straight down; centred on cx with its cap top at glyph_top."""
    x, y = cx - EM[s] * size / 2, glyph_top - TOP * size
    text(parent, s, x, y + sh, size, INK, (name or s) + " shadow", ol=ol)
    text(parent, s, x, y, size, WHITE, name or ("Title/" + s), ol=ol)
    return glyph_top + CAP * size  # cap bottom
def img(parent, path, x, y, w, h, name):
    return add("image.place", path=path, parent=parent, x=x, y=y, width=w, height=h, name=name)
def guide(parent, name, x, y, w, h):
    rect(parent, "guide/" + name, x, y, w, h, "none", stroke="#FF00AA", strokeWeight=4, strokeAlign="inside", visible=False)
def background(parent):
    iw, ih = Image.open(BG).size
    s = max(1920 / iw, 1080 / ih) * A.zoom
    w, h = iw * s, ih * s
    img(parent, BG, (1920 - w) / 2, (1080 - h) / 2 + A.oy, w, h, "Picture/BACKGROUND")
def plate(parent, name, x, y, w, h, fill, lip, studs=True, ol=8):
    """A square stud plate with its darker lip and an ink outline (the kit's plates, as the ads' wordmark)."""
    p = frame(parent, "Plate/" + name, x, y, w, h, fill=fill, clip=False, stroke=INK, strokeWeight=ol, strokeAlign="outside", strokeJoin="miter")
    lh = max(8, round(h * 0.09))
    rect(p, "lip", 0, h - lh, w, lh, lip)
    if studs:
        st = 50 if h >= 120 else 34
        for r in range(int((h - lh) // (st * 0.88))):
            for c in range(int(w // st)):
                rect(p, "stud", 12 + c * st + (st // 2 if r % 2 else 0), 8 + r * st * 0.88, st * 0.44, st * 0.44, "#FFFFFF1F")
    return p, lh

LAY = {"x": 0}
def option(key, label):
    x = LAY["x"]; LAY["x"] += 1920 + 240
    text(None, label, x, -130, 56, INK, name="Label/" + key)
    f = frame(None, "event-rush-weekend-" + key, x, 0, 1920, 1080)
    background(f)
    return f

CX = 960
# ---- A: header plate. "RUSH WEEKEND" on a plate-blue stud bar (the ads' FOR BOSSES bar), one line under it.
f = option("a", "A  Plate: title on the blue header bar + one line")
size = 116; bw, bh = 1152, 172
p, lh = plate(f, "RUSH WEEKEND bar", CX - bw / 2, 216, bw, bh, BLUE, BLUELIP)
gt = (bh - lh - CAP * size) / 2
x = (bw - EM["RUSH WEEKEND"] * size) / 2
text(p, "RUSH WEEKEND", x, gt - TOP * size + 7, size, INK, "RUSH WEEKEND shadow", ol=10)
text(p, "RUSH WEEKEND", x, gt - TOP * size, size, WHITE, "Title/RUSH WEEKEND", ol=10)
title(f, "RARE RUSHES ALL WEEKEND", CX, 216 + bh + 40, 70, 9, 7, name="Line/RARE RUSHES ALL WEEKEND")
guide(f, "middle-60pct", *SAFE)

# ---- B: big stacked title, no plate, no line (the thumbnails' captions and the giant teaser's ???, the biggest at tile size)
f = option("b", "B  Stacked: RUSH / WEEKEND, title only")
b1 = title(f, "RUSH", CX, 222, 236, 16, 12, name="Title/RUSH")
title(f, "WEEKEND", CX, b1 + 30, 152, 13, 10, name="Title/WEEKEND")
guide(f, "middle-60pct", *SAFE)

# ---- C: title + what it brings, as the game's own tier chips (Legendary orange, Mythic pink, each word written)
f = option("c", "C  Tier chips: title + MORE [LEGENDARY] [MYTHIC]")
b1 = title(f, "RUSH WEEKEND", CX, 228, 126, 12, 9, name="Title/RUSH WEEKEND")
cs, pad, gap, chh = 62, 26, 22, 96
wm, wl, wy = EM["MORE"] * cs, EM["LEGENDARY"] * cs + 2 * pad, EM["MYTHIC"] * cs + 2 * pad
row = wm + gap + wl + gap + wy
x0, y0 = CX - row / 2, b1 + 44
gt = y0 + (chh - 9 - CAP * cs) / 2
text(f, "MORE", x0, gt - TOP * cs + 6, cs, INK, "MORE shadow", ol=9)
text(f, "MORE", x0, gt - TOP * cs, cs, WHITE, "Line/MORE", ol=9)
for (nm, xx, ww, fill, lip) in (("LEGENDARY", x0 + wm + gap, wl, LEGEND, LEGENDLIP), ("MYTHIC", x0 + wm + gap + wl + gap, wy, MYTHIC, MYTHICLIP)):
    p, lh = plate(f, "chip " + nm, xx, y0, ww, chh, fill, lip, studs=False, ol=7)
    ty = (chh - lh - CAP * cs) / 2 - TOP * cs
    text(p, nm, pad, ty + 5, cs, INK, nm + " shadow", ol=7)
    text(p, nm, pad, ty, cs, WHITE, "Chip/" + nm, ol=7)
guide(f, "middle-60pct", *SAFE)

# ---- pass 2: the tile check (each export at 320 x 180, the size Roblox lists events at, on light and dark grounds)
TILES = [E + "event-rush-weekend-%s-1920x1080.png" % k for k in "abc"]
if all(os.path.exists(t) for t in TILES) and os.environ.get("PASS") == "2":
    tx = LAY["x"]
    text(None, "Tile check 320 x 180 (A, B, C; giant teaser for the family)", tx, -130, 56, INK, name="Label/tile")
    tc = frame(None, "tile-check", tx, 0, 4 * 340 + 20, 2 * 200 + 20, fill="#F2F2F2")
    rect(tc, "dark ground", 0, 210, 4 * 340 + 20, 210, INK)
    for row in range(2):
        for i, t in enumerate(TILES + [E + "event-giant-teaser-1920x1080.png"]):
            img(tc, t, 20 + i * 340, 20 + row * 210, 320, 180, "Tile/" + os.path.basename(t))

json.dump(cmds, open(SCRIPT, "w"))
r = subprocess.run([FC, "run", SCRIPT, "--out", OUT], capture_output=True, text=True)
bad = [l for l in r.stdout.splitlines() if l.startswith("{") and '"ok":true' not in l]
print("run:", (r.stdout.strip().splitlines() or [r.stderr[-300:]])[-1][:160], "| errors:", bad[:3])
info = subprocess.run([FC, "info", OUT], capture_output=True, text=True).stdout
ids = {m.group(2): m.group(1) for m in re.finditer(r'\s*(\S+)\s+FRAME\s+"(.*?)"', info)}
for k in "abc":
    nm = "event-rush-weekend-" + k
    out = E + nm + "-1920x1080.png"
    subprocess.run([FC, "export", OUT, "--node", ids[nm], "-o", out], capture_output=True, text=True)
    sz = os.path.getsize(out)
    if sz > 3_000_000:  # Roblox thumbnails: under 3 MB
        j = out[:-4] + ".jpg"
        subprocess.run([FC, "export", OUT, "--node", ids[nm], "--format", "jpg", "-o", j], capture_output=True, text=True)
        Image.open(out).convert("RGB").resize((320, 180), Image.LANCZOS).save(E + nm + "-tile-320x180.png")
        os.remove(out); print(nm, "png", sz, "over 3 MB -> jpg", os.path.getsize(j)); continue
    else: print(nm, sz)
    Image.open(out).convert("RGB").resize((320, 180), Image.LANCZOS).save(E + nm + "-tile-320x180.png")
if "tile-check" in ids:
    subprocess.run([FC, "export", OUT, "--node", ids["tile-check"], "-o", E + "_event-rush-weekend-tile-check.png"], capture_output=True, text=True)
    print("tile-check exported")
