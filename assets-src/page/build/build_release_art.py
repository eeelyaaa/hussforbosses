"""Builds release-art.figcraft (huss-for-bosses release art) as a FigCraft command script, runs it, exports every piece.
Run from anywhere:  python build_release_art.py   (3 passes: preview and contact frames place the exports of the earlier pass)
2026-11-30 art-director. No generation: pictures are the files in ../generated/."""
import json, os, subprocess, sys, re
P = "C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/assets-src/page/"
G, E = P + "generated/", P + "export/"
FC = "C:/Program Files/ArtCraft/FigCraft/figcraft-cli.exe"
OUT = P + "release-art.figcraft"
TMP = os.environ.get("TMPDIR", "C:/Users/elya/AppData/Local/Temp/claude/618afc978724aad5/a1def7d2-afcd-47a7-9f1e-cb358d274527/scratchpad") + "/release-art-script.json"
INK, WHITE, RED, REDLIP, BLUE, BLUELIP = "#101820", "#FFFFFF", "#E02A2A", "#A11E1E", "#1F6FD6", "#164E96"
MB = ("Montserrat", "Black")
EM = {"HUSS": 2.91, "FOR BOSSES": 6.8, "HUSS HUSS HUSS!": 9.63, "36 BOSSES": 5.85, "???": 1.81, "HUSS HUSS": 6.2, "HUSS!": 3.2}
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
def text(parent, s, x, y, size, color=INK, name=None, ol=0, w=None, align="left"):
    p = dict(fontFamily=MB[0], fontStyle=MB[1], fontSize=size, fill=color)
    if ol: p.update(stroke=INK, strokeWeight=ol, strokeAlign="outside", strokeJoin="round")
    if w is not None: p.update(textAlign=align, textAutoResize="height")
    else: p["textAutoResize"] = "widthAndHeight"
    return node("text", parent, name or ("Text/" + s[:24]), x, y, w, None, text=s, **p)
def title(parent, s, x, y, size, ol, sh, name=None):
    """Title type: white, ink outline, hard ink shadow straight down (style guide section 6)."""
    text(parent, s, x, y + sh, size, INK, (name or s) + " shadow", ol=ol)
    return text(parent, s, x, y, size, WHITE, name or ("Title/" + s), ol=ol)
def img(parent, path, x, y, w, h, name):
    return add("image.place", path=path, parent=parent, x=x, y=y, width=w, height=h, name=name)
def exists(p): return os.path.exists(p)
def tw(s, size): return EM[s] * size

LAY = {"x": 0, "y": 300, "rowh": 0}
PAGEW = 6400
def slot(w, h, label):
    if LAY["x"] and LAY["x"] + w > PAGEW: LAY.update(x=0, y=LAY["y"] + LAY["rowh"] + 360, rowh=0)
    x, y = LAY["x"], LAY["y"]; LAY["x"] += w + 240; LAY["rowh"] = max(LAY["rowh"], h)
    text(None, label, x, y - 130, 56, "#101820", name="Label/" + label)
    return x, y
def guide(parent, name, x, y, w, h):
    rect(parent, "guide/" + name, x, y, w, h, "none", stroke="#FF00AA", strokeWeight=4, strokeAlign="inside", visible=False)

def wide_pic(parent, src, name, zoom=1.0, ox=0, oy=0):
    w = 1920 * zoom; h = 1086 * zoom
    return img(parent, src, ox, -3 * zoom + oy, w, h, name)

def wordmark(parent, x0, y0):
    """HUSS on a Huss-red plate with its dark lip, FOR BOSSES on a plate-blue bar; square plates, studs, ink outline. 1757 x 200."""
    H, lip = 200, 16
    for (nx, w, fill, lp, s, size) in ((x0, 613, RED, REDLIP, "HUSS", 190), (x0 + 629, 1128, BLUE, BLUELIP, "FOR BOSSES", 157)):
        plate = frame(parent, "Plate/" + s, nx, y0, w, H, fill=fill, clip=False, stroke=INK, strokeWeight=8, strokeAlign="outside", strokeJoin="miter")
        rect(plate, "lip", 0, H - lip, w, lip, lp)
        for r in range(4):
            for c in range(int(w // 50)):
                rect(plate, "stud", 14 + c * 50 + (25 if r % 2 else 0), 10 + r * 44, 22, 22, "#FFFFFF1F")
        size_h = size * 1.219
        title(plate, s, (w - tw(s, size)) / 2, (H - lip - size_h) / 2 + 2, size, 8, 6, name="Wordmark/" + s)
    return None

# ---------- frames ----------
ICON, GROUP = G + "icon_src.png", G + "icon_src.png"
T1, T2, T3 = G + "thumb1_punch.png", G + "thumb2_fight.png", G + "thumb3_base.png"

# D1 icon
x, y = slot(1024, 1024, "icon 1024 (exports icon-512.png)")
f = frame(None, "icon", x, y, 1024, 1024)
img(f, ICON, 0, 0, 1024, 1024, "Picture/icon_src")
size = 136
title(f, "HUSS", 546, 66, size, 14, 10, name="Wordmark/HUSS")
guide(f, "safe-8pct", 82, 82, 860, 860)

# D2-D4 thumbnails, picture alone and with the caption
def thumb(name, src, caption):
    x, y = slot(1920, 1080, name)
    f = frame(None, name, x, y, 1920, 1080)
    wide_pic(f, src, "Picture")
    if caption: caption(f)
    guide(f, "bottom-15pct", 0, 918, 1920, 162)
    return f
def cap_punch(f):
    for i, s in enumerate(("HUSS", "HUSS", "HUSS!")):
        title(f, s, 64, 24 + i * 150, 150, 12, 9, name="Caption/%s %d" % (s, i + 1))
def cap_fight(f): title(f, "HUSS HUSS HUSS!", 64, 28, 150, 12, 9, name="Caption/HUSS HUSS HUSS!")
def cap_base(f): title(f, "HUSS", (1920 - tw("HUSS", 200)) / 2, 40, 200, 14, 10, name="Caption/HUSS")  # the manager, 2026-11-30: "instead of the base thumbnail saying 36 bosses, maybe it should just say Huss."
thumb("thumb-1-punch", T1, None); thumb("thumb-1-punch-caption", T1, cap_punch)
thumb("thumb-2-fight", T2, None); thumb("thumb-2-fight-caption", T2, cap_fight)
thumb("thumb-3-base", T3, None); thumb("thumb-3-base-caption", T3, cap_base)

# D7 ads
def ad(name, src, zoom, ox, oy, line):
    x, y = slot(1920, 1080, name)
    f = frame(None, name, x, y, 1920, 1080)
    wide_pic(f, src, "Picture", zoom, ox, oy)
    wordmark(f, 81, 40)
    if line:
        size = 157
        title(f, line, (1920 - tw(line, size)) / 2, 262, size, 12, 9, name="Line/" + line)
    guide(f, "bottom-15pct", 0, 918, 1920, 162)
ad("ad-1-fight", T2, 1.0, 0, 0, None)
ad("ad-2-base", T3, 1.12, -110, -10, "36 BOSSES")
ad("ad-3-punch", T1, 1.0, 0, 0, "HUSS HUSS HUSS!")

# D6 group icon: zoom 1.25 on the glove, the boss's teeth and the avatar's eye so they sit in the middle circle
x, y = slot(1024, 1024, "group-icon 1024 (exports group-icon-512.png)")
f = frame(None, "group-icon", x, y, 1024, 1024)
img(f, GROUP, -82, -144, 1280, 1280, "Picture/icon_src zoom 1.25")
guide(f, "circle-80pct", 102, 102, 820, 820)
f_g = f

# D8 event teaser
x, y = slot(1920, 1080, "event-giant-teaser")
f = frame(None, "event-giant-teaser", x, y, 1920, 1080)
wide_pic(f, T2, "Picture/fight (darkened)")
rect(f, "Tint/ink 55%", 0, 0, 1920, 1080, INK + "8C")
BLK = "#04070A"
cx = 800
giant = frame(f, "Giant silhouette (plain stepped cubes)", 0, 0, 1920, 1080, clip=False)
for (nm, gx, gy, gw, gh) in (
    ("crown", cx - 150, 60, 300, 70), ("horn L", cx - 230, 96, 70, 40), ("horn R", cx + 160, 96, 70, 40),
    ("head", cx - 230, 130, 460, 260), ("ear L", cx - 290, 200, 60, 140), ("ear R", cx + 230, 200, 60, 140),
    ("shoulder step 1", cx - 380, 390, 760, 150), ("shoulder step 2", cx - 470, 540, 940, 90),
    ("arm L", cx - 470, 630, 200, 350), ("arm R", cx + 270, 630, 200, 350), ("torso", cx - 270, 630, 540, 450),
    ("fist L", cx - 500, 900, 260, 120), ("fist R", cx + 240, 900, 260, 120)):
    rect(giant, nm, gx, gy, gw, gh, BLK)
for nm, ex in (("eye L", cx - 150), ("eye R", cx + 60)):
    rect(giant, nm, ex, 230, 90, 50, WHITE)
    rect(giant, nm + " step", ex + (10 if "L" in nm else -10), 214 if True else 0, 70, 16, "#FFFFFF")
size = 380
title(f, "???", (1920 - tw("???", size)) / 2, 458, size, 16, 12, name="Title/???")
guide(f, "middle-60pct", 384, 216, 1152, 648)

# ---------- previews and contact sheet (placed from earlier exports) ----------
FILES = [  # (frame, file, scale)
    ("icon", "icon-512.png", .5), ("thumb-1-punch", "thumb-1-punch-1920x1080.png", 1), ("thumb-1-punch-caption", "thumb-1-punch-1920x1080-caption.png", 1),
    ("thumb-2-fight", "thumb-2-fight-1920x1080.png", 1), ("thumb-2-fight-caption", "thumb-2-fight-1920x1080-caption.png", 1),
    ("thumb-3-base", "thumb-3-base-1920x1080.png", 1), ("thumb-3-base-caption", "thumb-3-base-1920x1080-caption.png", 1),
    ("ad-1-fight", "ad-1-fight-1920x1080.png", 1), ("ad-2-base", "ad-2-base-1920x1080.png", 1), ("ad-3-punch", "ad-3-punch-1920x1080.png", 1),
    ("group-icon", "group-icon-512.png", .5), ("event-giant-teaser", "event-giant-teaser-1920x1080.png", 1),
    ("icon-preview-strip", "icon-preview-strip.png", 1), ("group-preview-strip", "group-icon-preview-strip.png", 1),
    ("tile-check", "_tile-check-320x180.png", 1), ("contact-sheet", "_contact-sheet.png", 1)]
def found(fn):
    for ext in (".png", ".jpg"):
        p = E + fn[:-4] + ext
        if exists(p): return p
    return None

def strip(name, label, src, circle):
    x, y = slot(660, 260, label)
    f = frame(None, name, x, y, 660, 260, fill="#F2F2F2")
    rect(f, "dark ground", 330, 0, 330, 260, INK)
    if src:
        for gx in (0, 330):
            for (d, dx, dy) in ((150, 20, 55), (64, 200, 98)):
                c = frame(f, "crop %d" % d, gx + dx, dy, d, d, cornerRadius=(d / 2 if circle else d * .18), clip=True)
                img(c, src, 0, 0, d, d, "img %d" % d)
    guide(f, "none", 0, 0, 1, 1)
src_icon, src_group = found("icon-512.png"), found("group-icon-512.png")
strip("icon-preview-strip", "icon-preview-strip (150 and 64 px, light and dark ground)", src_icon, False)
strip("group-preview-strip", "group-preview-strip (circle crop, 150 and 64 px)", src_group, True)

tiles = [("thumb-1-punch", "thumb-1-punch-1920x1080.png"), ("thumb-1-punch-caption", "thumb-1-punch-1920x1080-caption.png"),
         ("thumb-2-fight", "thumb-2-fight-1920x1080.png"), ("thumb-2-fight-caption", "thumb-2-fight-1920x1080-caption.png"),
         ("thumb-3-base", "thumb-3-base-1920x1080.png"), ("thumb-3-base-caption", "thumb-3-base-1920x1080-caption.png"),
         ("ad-1-fight", "ad-1-fight-1920x1080.png"), ("ad-2-base", "ad-2-base-1920x1080.png"), ("ad-3-punch", "ad-3-punch-1920x1080.png"),
         ("event-giant-teaser", "event-giant-teaser-1920x1080.png")]
x, y = slot(1840, 960, "tile-check (every 16:9 piece at 320 x 180, light and dark ground)")
f = frame(None, "tile-check", x, y, 1840, 960, fill="#F2F2F2")
rect(f, "dark ground", 0, 480, 1840, 480, INK)
for gi in (0, 1):
    for i, (nm, fn) in enumerate(tiles):
        p = found(fn)
        if not p: continue
        c = frame(f, "tile " + nm, 20 + (i % 5) * 360, gi * 480 + 20 + (i // 5) * 220, 320, 180, clip=True)
        img(c, p, 0, 0, 320, 180, "img")

def kb(p): return "%d KB" % round(os.path.getsize(p) / 1024)
items = []
for (nm, fn, sc) in FILES:
    if nm in ("contact-sheet", "tile-check"): continue
    p = found(fn)
    if p: items.append((os.path.basename(p), p))
CW = 3000
x, y = slot(CW, 1500, "contact-sheet (every export)")
f = frame(None, "contact-sheet", x, y, CW, 1500, fill="#F2F2F2")
title(f, "HUSS FOR BOSSES  RELEASE ART", 40, 24, 64, 6, 4)
cx_, cy_, rowh = 40, 150, 0
for (nm, p) in items:
    from_png = p
    # real pixel size from the file header
    import struct
    with open(p, "rb") as fh:
        b = fh.read(32)
        if b[:8] == b"\x89PNG\r\n\x1a\n": pw, ph = struct.unpack(">II", b[16:24])
        else:
            import io
            from PIL import Image
            pw, ph = Image.open(p).size
    sc = min(520 / pw, 292 / ph) if pw > ph * 1.2 else min(292 / pw, 292 / ph)
    dw, dh = round(pw * sc), round(ph * sc)
    cw, ch = 560, 292 + 96
    if cx_ + cw > CW: cx_, cy_ = 40, cy_ + ch + 30
    card = frame(f, "card/" + nm, cx_, cy_, cw, ch, fill=WHITE, clip=True, cornerRadius=0)
    cc = frame(card, "img", 20, 10, 520, 292, clip=True)
    img(cc, p, 0, 0, dw, dh, "pic")
    text(card, nm, 20, 308, 20, INK, name="name", w=520)
    text(card, "%d x %d  -  %s" % (pw, ph, kb(p)), 20, 340, 20, "#5A6472", name="size", w=520)
    cx_ += cw + 20
json.dump(cmds, open(TMP, "w"))
print("script", len(cmds), "commands")
