"""Builds event-zone7.figcraft (EVT-Z7-1, the Zone 7 Event card cover) with the FigCraft CLI, and exports it.
2026-12-03 art-director (artdir-z7event). No generation. Spec: team/requirements/event-zone7.md.
Modelled on build_event_rush.py (EVT-RUSH-1): the same plate-blue stud bar and line treatment the manager approved
for Rush Weekend ("yea rush weekend with subtitle is good"), so the two cards read as one family.

  python build_event_zone7.py                      # PLACEHOLDER background (a cropped M7.5 look capture, marked)
  python build_event_zone7.py --bg <capture.png>   # SWAP THE BACKGROUND: the one step; rebuilds the file and every export
  PASS=2 python build_event_zone7.py --bg <...>    # run again as pass 2 to refresh the tile check from the new exports

The background is one image layer, "Picture/BACKGROUND", the bottom layer of every option frame, placed cover-fit (scaled
to fill 1920 x 1080, centred; --oy shifts it up/down in px, --ox left/right, --zoom >1 crops in). Rebuilding replaces the
.figcraft, so edits made by hand in the FigCraft app are lost: change this script instead.
Text widths are measured in FigCraft itself at the start of every run (one headless step), so centring is exact."""
import json, os, re, subprocess, sys, argparse
from PIL import Image

P = "C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/assets-src/page/"
E = P + "export/"
FC = "C:/Program Files/ArtCraft/FigCraft/figcraft-cli.exe"
OUT = P + "event-zone7.figcraft"
LOOKS = "C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/team/verification/m75-looks/"
PLACEHOLDER_SRC = LOOKS + "z7_creatures.jpg"  # edit-mode look capture 2026-12-03 00:2x, 1378 x 533 with Studio chrome
RUSH_A = E + "event-rush-weekend-a-1920x1080.png"
ap = argparse.ArgumentParser()
ap.add_argument("--bg", default=None)
ap.add_argument("--zoom", type=float, default=None)
ap.add_argument("--oy", type=float, default=None)
ap.add_argument("--ox", type=float, default=0.0)
ap.add_argument("--tmp", default=os.environ.get("TMPDIR", os.path.dirname(OUT)))
A = ap.parse_args()
TMP = A.tmp.replace("\\", "/")
SCRIPT = TMP + "/event-zone7-script.json"

PLACEHOLDER = A.bg is None
# defaults: the placeholder is pushed in and down so its creatures clear the title (the real capture is framed for it: 1.0, 0)
if A.zoom is None: A.zoom = 1.3 if PLACEHOLDER else 1.0
if A.oy is None: A.oy = 150.0 if PLACEHOLDER else 0.0
if PLACEHOLDER:
    # Crop the look capture to its clean 16:9 part: drop the Studio chrome (top strip, right scrollbar, the view cube at
    # x 1270+) and keep the skull cliff's eyes (left) and Rumble Rex. 900 x 506 -> a 2.1x enlargement: soft, layout only.
    BG = TMP + "/_event-zone7-placeholder-bg.png"
    Image.open(PLACEHOLDER_SRC).convert("RGB").crop((232, 12, 1132, 518)).save(BG)
else:
    BG = A.bg.replace("\\", "/")

# style guide section 3 (palette: plate blue = header bars) and 6 (type); the release-art title treatment
INK, WHITE, BLUE, BLUELIP, YELLOW = "#101820", "#FFFFFF", "#1F6FD6", "#164E96", "#FFD23F"
MB = ("Montserrat", "Black")
TOP, CAP = 0.25, 0.72  # glyph top offset and cap height, in em (measured for build_event_rush.py)
SAFE = (384, 216, 1152, 648)  # the middle 60%: the event image's crop is undocumented (experience-events.md)

# ---- the three options: (key, label, bar text, bar size, line text, line size). All on the Rush card's blue bar.
OPTIONS = [
    ("a", "A  Plate (recommended): ZONE 7 IS OPEN + line", "ZONE 7 IS OPEN", 116, "DINO STUDS: 10 NEW BOSSES", 70),
    ("b", "B  Plate: DINO STUDS + line", "DINO STUDS", 136, "ZONE 7 IS OPEN", 80),
    ("c", "C  Plate: ZONE 7: DINO STUDS + line", "ZONE 7: DINO STUDS", 90, "10 NEW BOSSES", 84),
]

def measure(strings):
    """Width of each string in Montserrat Black at 100 px, in em, read back from FigCraft (node.get)."""
    cmds = []
    for i, s in enumerate(strings):
        cmds.append({"command": "node.create", "as": "m%d" % i, "params": {"type": "text", "name": s, "x": 0, "y": i * 200, "text": s,
                     "props": {"fontFamily": MB[0], "fontStyle": MB[1], "fontSize": 100, "textAutoResize": "widthAndHeight"}}})
        cmds.append({"command": "node.get", "params": {"id": {"$ref": "m%d" % i}}})
    mj = TMP + "/_event-zone7-measure.json"
    json.dump(cmds, open(mj, "w"))
    r = subprocess.run([FC, "run", mj, "--out", TMP + "/_event-zone7-measure.figcraft"], capture_output=True, text=True)
    out = {}
    for l in r.stdout.splitlines():
        if '"node.get"' in l and '"ok":true' in l:
            n = json.loads(l)["result"]; n = n.get("node", n)
            out[n["name"]] = n["width"] / 100.0
    missing = [s for s in strings if s not in out]
    if missing: sys.exit("measure failed for %s: %s" % (missing, r.stdout[-300:] + r.stderr[-300:]))
    return out

EM = measure(sorted({o[2] for o in OPTIONS} | {o[4] for o in OPTIONS} | {"PLACEHOLDER PICTURE"}))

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
    img(parent, BG, (1920 - w) / 2 + A.ox, (1080 - h) / 2 + A.oy, w, h, "Picture/BACKGROUND")
def plate(parent, name, x, y, w, h, fill, lip, ol=8):
    """A square stud plate with its darker lip and an ink outline (the kit's plates, as the ads' wordmark and the Rush card)."""
    p = frame(parent, "Plate/" + name, x, y, w, h, fill=fill, clip=False, stroke=INK, strokeWeight=ol, strokeAlign="outside", strokeJoin="miter")
    lh = max(8, round(h * 0.09))
    rect(p, "lip", 0, h - lh, w, lh, lip)
    st = 50 if h >= 120 else 34
    for r in range(int((h - lh) // (st * 0.88))):
        for c in range(int(w // st)):
            rect(p, "stud", 12 + c * st + (st // 2 if r % 2 else 0), 8 + r * st * 0.88, st * 0.44, st * 0.44, "#FFFFFF1F")
    return p, lh
def placeholder_tag(parent):
    """A small yellow tag, bottom left, outside the middle 60%: says the picture is a stand-in. Gone with --bg."""
    s, padx, h = 30, 18, 52
    w = EM["PLACEHOLDER PICTURE"] * s + 2 * padx
    t = frame(parent, "PLACEHOLDER tag", 32, 1080 - 32 - h, w, h, fill=YELLOW, clip=False, stroke=INK, strokeWeight=4, strokeAlign="outside")
    text(t, "PLACEHOLDER PICTURE", padx, (h - CAP * s) / 2 - TOP * s, s, INK, "PLACEHOLDER")

LAY = {"x": 0}
CX = 960
BW, BH = 1152, 172  # the Rush card's bar: the middle 60% wide
for key, label, bar, bsize, line, lsize in OPTIONS:
    x = LAY["x"]; LAY["x"] += 1920 + 240
    text(None, label + ("   [PLACEHOLDER PICTURE]" if PLACEHOLDER else ""), x, -130, 56, INK, name="Label/" + key)
    f = frame(None, "event-zone7-" + key, x, 0, 1920, 1080)
    background(f)
    p, lh = plate(f, bar + " bar", CX - BW / 2, 216, BW, BH, BLUE, BLUELIP)
    gt = (BH - lh - CAP * bsize) / 2
    tx = (BW - EM[bar] * bsize) / 2
    ol = 10 if bsize <= 120 else 11
    text(p, bar, tx, gt - TOP * bsize + 7, bsize, INK, bar + " shadow", ol=ol)
    text(p, bar, tx, gt - TOP * bsize, bsize, WHITE, "Title/" + bar, ol=ol)
    title(f, line, CX, 216 + BH + 40, lsize, 9, 7, name="Line/" + line)
    guide(f, "middle-60pct", *SAFE)
    if PLACEHOLDER: placeholder_tag(f)

# ---- pass 2: the tile check (each export at 320 x 180, the size Roblox lists events at, on light and dark grounds),
# with the Rush Weekend cover (option A, on its real capture) at the end: the two cards can be live side by side
TILES = [E + "event-zone7-%s-1920x1080.png" % k for k in "abc"]
if all(os.path.exists(t) for t in TILES) and os.environ.get("PASS") == "2":
    tx = LAY["x"]
    text(None, "Tile check 320 x 180 (Zone 7 A, B, C; Rush Weekend A beside them)", tx, -130, 56, INK, name="Label/tile")
    tc = frame(None, "tile-check", tx, 0, 4 * 340 + 20, 2 * 200 + 20, fill="#F2F2F2")
    rect(tc, "dark ground", 0, 210, 4 * 340 + 20, 210, INK)
    for row in range(2):
        for i, t in enumerate(TILES + [RUSH_A]):
            img(tc, t, 20 + i * 340, 20 + row * 210, 320, 180, "Tile/" + os.path.basename(t))

json.dump(cmds, open(SCRIPT, "w"))
r = subprocess.run([FC, "run", SCRIPT, "--out", OUT], capture_output=True, text=True)
bad = [l for l in r.stdout.splitlines() if l.startswith("{") and '"ok":true' not in l]
print("run:", (r.stdout.strip().splitlines() or [r.stderr[-300:]])[-1][:160], "| errors:", bad[:3])
info = subprocess.run([FC, "info", OUT], capture_output=True, text=True).stdout
ids = {m.group(2): m.group(1) for m in re.finditer(r'\s*(\S+)\s+FRAME\s+"(.*?)"', info)}
for k in "abc":
    nm = "event-zone7-" + k
    out = E + nm + "-1920x1080.png"
    subprocess.run([FC, "export", OUT, "--node", ids[nm], "-o", out], capture_output=True, text=True)
    sz = os.path.getsize(out)
    if sz > 3_000_000:  # Roblox thumbnails: under 3 MB
        j = out[:-4] + ".jpg"
        subprocess.run([FC, "export", OUT, "--node", ids[nm], "--format", "jpg", "-o", j], capture_output=True, text=True)
        Image.open(out).convert("RGB").resize((320, 180), Image.LANCZOS).save(E + nm + "-tile-320x180.png")
        os.remove(out); print(nm, "png", sz, "over 3 MB -> jpg", os.path.getsize(j)); continue
    print(nm, sz)
    Image.open(out).convert("RGB").resize((320, 180), Image.LANCZOS).save(E + nm + "-tile-320x180.png")
if "tile-check" in ids:
    subprocess.run([FC, "export", OUT, "--node", ids["tile-check"], "-o", E + "_event-zone7-tile-check.png"], capture_output=True, text=True)
    print("tile-check exported")
print("background:", BG, "(PLACEHOLDER)" if PLACEHOLDER else "")
