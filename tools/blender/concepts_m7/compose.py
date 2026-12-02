"""Composes the M7 look boards from the Blender renders and real captures (art-director, 2026-12-02). System Python
with Pillow: python tools/blender/concepts_m7/compose.py [teaser|giant|bags|rarity|zone7|creature|all]
Type: Arial Black stands in for Montserrat Black (not installed on this machine); the build uses the kit's font."""
import os, sys
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "team", "requirements", "m7-look")
FONT = "C:/Windows/Fonts/ariblk.ttf"
FONT2 = "C:/Windows/Fonts/arialbd.ttf"
INK = (16, 24, 32); WHITE = (255, 255, 255); PANEL = (180, 187, 198); BLUE = (31, 111, 214)
TIERS = [("COMMON", (169, 178, 189)), ("UNCOMMON", (93, 187, 47)), ("RARE", (46, 139, 255)),
         ("EPIC", (155, 77, 255)), ("LEGENDARY", (255, 159, 26)), ("MYTHIC", (255, 61, 127))]

def f(size, bold2=False):
    return ImageFont.truetype(FONT2 if bold2 else FONT, size)

def outlined(d, xy, text, size, fill=WHITE, stroke=None, anchor="la", font=None):
    fo = font or f(size)
    sw = stroke if stroke is not None else max(2, size // 9)
    d.text(xy, text, font=fo, fill=fill, stroke_width=sw, stroke_fill=INK, anchor=anchor)

def plate(d, box, fill, lip=True, outline=3):
    x0, y0, x1, y1 = box
    if lip:
        lipc = tuple(int(c * 0.72) for c in fill)
        d.rectangle((x0, y0 + 4, x1, y1 + 4), fill=lipc, outline=INK, width=outline)
    d.rectangle(box, fill=fill, outline=INK, width=outline)

def load(p, w=None, h=None):
    im = Image.open(p).convert("RGBA")
    if w and h: im = im.resize((w, h), Image.LANCZOS)
    elif w: im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    elif h: im = im.resize((int(im.width * h / im.height), h), Image.LANCZOS)
    return im

def board(w, h, title, sub):
    im = Image.new("RGB", (w, h), (234, 238, 243))
    d = ImageDraw.Draw(im)
    plate(d, (0, 0, w - 1, 86), BLUE, lip=False, outline=0)
    outlined(d, (28, 14), title, 40)
    d.text((30, 64), sub, font=f(17, True), fill=WHITE)
    return im, d

def para(d, xy, text, width_chars, size=17, fill=INK, gap=5):
    x, y = xy
    for line in text.split("\n"):
        words, cur = line.split(" "), ""
        for wd in words:
            if len(cur) + len(wd) + 1 > width_chars:
                d.text((x, y), cur, font=f(size, True), fill=fill); y += size + gap; cur = wd
            else:
                cur = (cur + " " + wd).strip()
        d.text((x, y), cur, font=f(size, True), fill=fill); y += size + gap
    return y

# ------------------------------------------------------------------------------------------------- teaser
def teaser(gid="concept_giant_a", name="teaser_hub_gate"):
    cap = Image.open(os.path.join(REPO, "assets-src", "page", "captures", "lighting-after-warm.jpg")).convert("RGB")
    cap = cap.crop((100, 0, 1270, 505))  # drop the Studio Output panel and the view cube
    W, H = cap.size
    sil = Image.open(os.path.join(OUT, "giant", gid + "_teaser.png")).convert("RGBA")
    bb = sil.getbbox(); sil = sil.crop(bb)
    tw = 560; sil = sil.resize((tw, int(sil.height * tw / sil.width)), Image.NEAREST)
    # recolour: black body, lit eyes warm yellow
    px = sil.load()
    for y in range(sil.height):
        for x in range(sil.width):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (255, 226, 110, 255) if r > 128 else (12, 10, 16, 255)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gx = 400 - tw // 2; gy = -115
    layer.paste(sil, (gx, gy), sil)
    # mask: only above the wall line, and not over the two gate towers (they stand in front)
    mask = Image.new("L", (W, H), 0); md = ImageDraw.Draw(mask)
    md.rectangle((0, 0, W, 99), fill=255)
    for x0, x1 in ((582, 614), (694, 724)):   # tower columns after the crop
        md.rectangle((x0, 0, x1, 120), fill=0)
    md.rectangle((614, 99, 694, 160), fill=255)  # the gate opening between the towers
    lay_a = layer.split()[3]
    from PIL import ImageChops
    lay_a = ImageChops.multiply(lay_a, mask)
    layer.putalpha(lay_a)
    out = cap.convert("RGBA"); out.alpha_composite(layer)
    d = ImageDraw.Draw(out)
    outlined(d, (W // 2 - 20, 300), "???", 92, anchor="mm")
    out = out.convert("RGB")
    p = os.path.join(OUT, "giant", name + ".png"); out.save(p); print("wrote", p)
    return p

# ------------------------------------------------------------------------------------------------- giant board
GIANTS = [("concept_giant_a", "A. GRUMBLE HILL", "working pick",
           "A stepped, flat-topped hill of zone 1 that wakes up: grass ledges, dirt and slate-cliff sides, a tree on top, "
           "slate-cliff fists with grass on the knuckles. Lit eyes under a stepped brow."),
          ("concept_giant_b", "B. THUNDER HIPPO", "",
           "A hippo standing up: barrel body, a huge square head that is mostly mouth, two big tusk-teeth, pink belly "
           "and knuckle pads. Lilac-grey, a colour no boss uses."),
          ("concept_giant_c", "C. CASTLE CLOBBER", "",
           "A brick watchtower that walked off a wall: battlements for a crown, a window slit with two lit eyes, "
           "a gate for a mouth, stone block fists, ivy. The hub wall's own brick.")]

def giant_board():
    im, d = board(1800, 1240, "M7 GIANT: THREE LOOKS", "About 28 studs (twice a Mythic). Beside Star Golem at 14 studs and an avatar. "
                  "CONCEPT renders from the voxel data in tools/blender/concepts_m7/. PROVISIONAL until the manager picks.")
    cw = 590
    for i, (gid, title, tag, text) in enumerate(GIANTS):
        x = 10 + i * (cw + 5)
        hero = load(os.path.join(OUT, "giant", gid + "_hero.png"), w=cw)
        im.paste(hero, (x, 100), hero)
        fr = load(os.path.join(OUT, "giant", gid + "_front.png"), w=290)
        im.paste(fr, (x, 100 + hero.height + 10), fr)
        sil = Image.open(os.path.join(OUT, "giant", gid + "_sil.png")).convert("RGBA"); sil = sil.crop(sil.getbbox())
        s64 = sil.resize((int(sil.width * 64 / sil.height), 64), Image.LANCZOS)
        s160 = sil.resize((int(sil.width * 160 / sil.height), 160), Image.NEAREST)
        bg = Image.new("RGBA", (290, 290), (255, 255, 255, 255))
        bg.alpha_composite(s160, ((290 - s160.width) // 2, 20)); bg.alpha_composite(s64, ((290 - s64.width) // 2, 200))
        im.paste(bg, (x + 300, 100 + hero.height + 10))
        d.text((x + 305, 100 + hero.height + 270), "silhouette at 160 and 64 px", font=f(13, True), fill=INK)
        y = 100 + hero.height + 310
        outlined(d, (x + 4, y), title, 30)
        if tag:
            plate(d, (x + 380, y + 2, x + 560, y + 38), (47, 179, 65)); outlined(d, (x + 470, y + 20), tag.upper(), 17, anchor="mm")
        para(d, (x + 4, y + 50), text, 62, size=16)
    t = load(os.path.join(OUT, "giant", "teaser_hub_gate.png"), h=300)
    im.paste(t, (10, 930), t)
    para(d, (t.width + 30, 940), "TEASER (part one's Event card), drafted on a real capture of the hub wall and the zone 1 gate: "
         "the working pick blacked out, peeking over the wall left of the gate, two lit eyes, '???'. The card itself is "
         "re-shot in Studio with the real model (brief in m7-giant-look.md).", 80, size=17)
    p = os.path.join(OUT, "giant", "board_giant_looks.png"); im.save(p); print("wrote", p)

# ------------------------------------------------------------------------------------------------- bags
def bags_board():
    im, d = board(1800, 980, "BAG 7 (STRENGTH 31-35): THREE OPTIONS", "Bags 1-6 as built (studio/BuildBags.lua rows) and three bag 7 options, one per Zone 7 theme. "
                  "Default: 7A Fossil Bag (Dino Studs). CONCEPT render.")
    row = load(os.path.join(OUT, "bags", "bags_row.png"), w=1780)
    im.paste(row, (10, 96), row)
    y = 96 + row.height + 10
    notes = ("What makes 7 read above 6 at a glance, whichever option: one step taller (11 studs; 6 is 10), the same "
             "stepped octagon and red band (it is still the bag), and a crown on the cap that no other tier has (a ring "
             "of upright plates around the chain), so the top edge of the silhouette changes. Glow stays inside one "
             "detail colour, as bags 5 and 6.\n"
             "7A Fossil Bag (Dino Studs, default): bone body, tar-dark base and cap, amber Neon cubes, bone plates as the crown.  "
             "7B Gumdrop Bag (Candy Tiles): mint body, berry cap, white icing drips, candy plates.  "
             "7C Grid Bag (Neon Grid): ink-violet body with Neon cyan seams, cyan crown. 7C is dark, as its zone is (see the zone 7 board's note).")
    para(d, (24, y), notes, 190, size=17)
    p = os.path.join(OUT, "bags", "board_bag7.png"); im.save(p); print("wrote", p)

# ------------------------------------------------------------------------------------------------- base rarity
BOSSES = [("Chomp Frog", 0), ("Snap Scorpion", 1), ("Bit Shark", 2), ("Frost Byte", 3), ("Ember Drake", 4), ("Star Golem", 5)]

def label_png(name, tier, style, path, lvl=1):
    """The plate over a placed boss, drawn at 4x for a world-sized plate (2 studs wide = 512 px).
    style: 'now' (today's plate, made solid), 'tier' (tier fill + tier word tab)."""
    W, H = 520, 250
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    word, col = TIERS[tier]
    top = 0
    if style == "tier":
        tw = d.textlength(word, font=f(40)) + 40
        plate(d, ((W - tw) // 2, 0, (W + tw) // 2, 62), col, lip=False, outline=6)
        outlined(d, (W // 2, 32), word, 40, anchor="mm")
        top = 56
        fill = col
    else:
        fill = (200, 205, 212)
    plate(d, (10, top, W - 10, H - 12), fill, outline=7)
    outlined(d, (W // 2, top + (H - 12 - top) * 0.38), "LV %d" % lvl, 74, anchor="mm")
    outlined(d, (W // 2, top + (H - 12 - top) * 0.76), name, 46 if len(name) < 12 else 40, anchor="mm")
    im.save(path)

def rarity_labels():
    os.makedirs(os.path.join(OUT, "rarity", "labels"), exist_ok=True)
    for name, t in BOSSES:
        for st in ("now", "tier"):
            label_png(name, t, st, os.path.join(OUT, "rarity", "labels", "%s_%s.png" % (name.replace(" ", ""), st)))
    print("labels done")

def capture_overlay():
    """Treatment A on the real base capture: today's see-through grey plates replaced by tier plates."""
    cap = Image.open(os.path.join(REPO, "assets-src", "page", "captures", "S4_base_b.png")).convert("RGBA")
    P = {"Chomp Frog": ((103, 304, 230, 358), 0), "Bit Shark": ((217, 201, 310, 242), 2), "Ember Drake": ((311, 192, 383, 223), 4),
         "Star Golem": ((367, 165, 427, 193), 5), "Sun Sphinx": ((835, 158, 900, 187), 5), "Frost Byte": ((870, 198, 949, 233), 3)}
    d = ImageDraw.Draw(cap)
    for name, (bx, t) in P.items():
        x0, y0, x1, y1 = bx; w = x1 - x0; h = y1 - y0
        word, col = TIERS[t]
        # cover the old plate with the new one (same box) and a tier tab above it
        d.rectangle((x0, y0, x1, y1 + 2), fill=tuple(int(c * 0.72) for c in col), outline=INK, width=2)
        d.rectangle((x0, y0, x1, y1 - 1), fill=col, outline=INK, width=2)
        s1 = max(9, int(h * 0.42)); s2 = max(7, int(h * 0.28))
        outlined(d, ((x0 + x1) // 2, y0 + h * 0.36), "LV 1", s1, anchor="mm", stroke=max(1, s1 // 8))
        outlined(d, ((x0 + x1) // 2, y0 + h * 0.76), name, s2, anchor="mm", stroke=max(1, s2 // 7))
        ts = max(7, int(h * 0.26)); tw = int(d.textlength(word, font=f(ts))) + 18
        cx = (x0 + x1) // 2
        d.rectangle((cx - tw // 2, y0 - ts - 6, cx + tw // 2, y0 + 1), fill=col, outline=INK, width=2)
        outlined(d, (cx, y0 - ts // 2 - 2), word, ts, anchor="mm", stroke=max(1, ts // 7))
    cap = cap.convert("RGB")
    before = Image.open(os.path.join(REPO, "assets-src", "page", "captures", "S4_base_b.png")).convert("RGB")
    im, dd = board(2020, 700, "TREATMENT A ON THE REAL BASE (capture, plates redrawn)", "Left: the place today (S4_base_b capture). "
                   "Right: the same frame with tier plates. A phone-size check is still owed in Studio (UNVERIFIED).")
    im.paste(before, (10, 100)); im.paste(cap, (1015, 100))
    p = os.path.join(OUT, "rarity", "rarity_A_on_capture.png"); im.save(p); print("wrote", p)

def rarity_board():
    im, d = board(1800, 2150, "BOSSES IN A BASE SHOW THEIR RARITY: THREE TREATMENTS",
                  "The six approved bosses (one per tier) on real-size spots and cash pads. Plates are world-sized (they shrink with distance) and seen by visitors. CONCEPT render.")
    rows = [("A", "TIER PLATE", "The level plate over the boss takes the tier colour, with the tier word on a tab. The manager's own idea ('the colour of the level little indicator'). Cheapest; reads close up and on a phone; from across the yard it is small."),
            ("B", "TIER SPOT", "The spot's 1-stud rim takes the tier colour (the style guide already says this; the place does not show it yet). Plate stays neutral. Reads from anywhere in the yard and from the visitors' path; says little close up without a word."),
            ("C", "TIER PLINTH", "The spot rises in tier-coloured steps: Common none, Uncommon and Rare one, Epic and Legendary two, Mythic three. Colour and height both carry it (helps colour-blind players). Raises the boss; most build work.")]
    y = 96
    for key, title, text in rows:
        r = load(os.path.join(OUT, "rarity", "row_%s.png" % key), w=1180)
        im.paste(r, (10, y), r)
        outlined(d, (1210, y + 10), "%s. %s" % (key, title), 34)
        para(d, (1212, y + 64), text, 50, size=17)
        y += r.height + 12
    r = load(os.path.join(OUT, "rarity", "row_AB.png"), w=1180)
    im.paste(r, (10, y), r)
    outlined(d, (1210, y + 10), "A + B (RECOMMENDED)", 34)
    plate(d, (1212, y + 60, 1450, y + 96), (47, 179, 65)); outlined(d, (1331, y + 78), "WORKING DEFAULT", 17, anchor="mm")
    para(d, (1212, y + 110), "Plate for the close look (which level, which tier, in words), rim for the yard view. "
         "Both already use the reveal's and the Sell row's tier colours, and nothing pulses (the Legendary and Mythic rim "
         "cubes are the existing aura rule).", 50, size=17)
    p = os.path.join(OUT, "rarity", "board_base_rarity.png"); im.save(p); print("wrote", p)

# ------------------------------------------------------------------------------------------------- zone 7
THEMES = [("dino", "A. DINO STUDS", "default",
           [("#CDBF7E", "dry moss ground"), ("#93AE5A", "fern ground"), ("#EFE6CF", "bone (structure)"), ("#3E7D3A", "fern leaf"),
            ("#4A3A3E", "tar (walls, pools)"), ("#F2A93A", "amber (accent, Neon)")],
           "Behind the cracked wall, a lost valley: stepped fern hills, bone arches, tar pools, amber in the rock. "
           "Landmarks: a ribcage arch over the bay and a skull-shaped stepped cliff behind the far wall. Fits the spec's "
           "ten creatures as written. Bright daytime, unlike every zone so far in its olive-and-bone palette."),
          ("candy", "B. CANDY TILES", "",
           [("#F7D6E6", "frosting ground"), ("#BDEBD9", "mint ground"), ("#E8B57A", "wafer (structure)"), ("#7ED36A", "gumdrop green"),
            ("#8A4B6E", "berry (dark)"), ("#FF5FA2", "candy pink (accent)")],
           "A sweet-shop floor: gumdrop stepped hills, wafer walls, a syrup river of flat studded plates. The only pastel zone; "
           "soft against space before it. The creature list would need re-dressing (body types and moves kept). "
           "Watch: candy pink must stay off the Mythic pink."),
          ("grid", "C. NEON GRID", "",
           [("#2B2A4A", "grid floor (dark)"), ("#3B3A66", "panel"), ("#8C8FB8", "cabinet (structure)"), ("#4FE3E0", "cyan line (Neon)"),
            ("#1C1B33", "deep (walls)"), ("#FF4FD8", "magenta (accent, Neon)")],
           "An arcade at night: dark floor with lit grid lines, cabinets as towers, pixel creatures. Pairs well with voxels. "
           "BUT it breaks the style guide's never list ('a dark zone, a dark ground'). Listed because the spec offered it; "
           "it needs the manager to lift that rule for one zone.")]

def zone7_board():
    im, d = board(1800, 1720, "ZONE 7: THREE THEMES", "Each: the gate from the lane, the palette with jobs, and its bag 7. Default A. Dino Studs. "
                  "World pieces stepped, flat-topped and studded; creatures cubes. CONCEPT renders.")
    y = 96
    for key, title, tag, pal, text in THEMES:
        r = load(os.path.join(OUT, "zone7", "vignette_%s.png" % key), w=900)
        im.paste(r, (10, y), r)
        outlined(d, (930, y + 6), title, 34)
        if tag:
            plate(d, (1330, y + 8, 1500, y + 44), (47, 179, 65)); outlined(d, (1415, y + 26), "DEFAULT", 17, anchor="mm")
        yy = para(d, (932, y + 58), text, 72, size=16)
        for i, (hx, job) in enumerate(pal):
            cx = 932 + (i % 3) * 210; cy = yy + 8 + (i // 3) * 60
            c = tuple(int(hx[k:k + 2], 16) for k in (1, 3, 5))
            plate(d, (cx, cy, cx + 44, cy + 44), c, lip=False, outline=3)
            d.text((cx + 52, cy + 2), hx, font=f(15, True), fill=INK); d.text((cx + 52, cy + 22), job, font=f(14, True), fill=INK)
        b = load(os.path.join(OUT, "zone7", "bag7_%s.png" % key), h=230)
        im.paste(b, (1800 - b.width - 20, y + r.height - 240), b)
        y += r.height + 26
    p = os.path.join(OUT, "zone7", "board_zone7_themes.png"); im.save(p); print("wrote", p)

def creature_board():
    im, d = board(1500, 900, "P2-ART2: ONE NEW CREATURE, MUNCH FERN", "A giant prehistoric snapping plant. Not an animal: none of the 38 creatures (or the pets) is a plant. CONCEPT render.")
    a = load(os.path.join(OUT, "creature", "munchfern_hero.png"), w=740); im.paste(a, (10, 100), a)
    b = load(os.path.join(OUT, "creature", "munchfern_lineup.png"), w=730); im.paste(b, (760, 100), b)
    sil = Image.open(os.path.join(OUT, "creature", "munchfern_sil.png")).convert("RGBA"); sil = sil.crop(sil.getbbox())
    s64 = sil.resize((int(sil.width * 64 / sil.height), 64), Image.LANCZOS)
    bg = Image.new("RGBA", (120, 90), (255, 255, 255, 255)); bg.alpha_composite(s64, ((120 - s64.width) // 2, 13))
    im.paste(bg, (1360, 100 + b.height + 20)); d.text((1360, 100 + b.height + 115), "64 px silhouette", font=f(14, True), fill=INK)
    para(d, (20, 100 + a.height + 20),
         "Look: a clam-shaped trap head (berry-red, pale pink inside, cream spike-teeth on both rims) on a thick stalk, eyes on top "
         "of the trap under a stepped leaf brow, two broad leaf fists, a root ball of tar-dark earth with moss for feet, fronds behind.\n"
         "Fight move: plants its roots, the trap opens wide, CHOMP, then a leaf-fist double slap; on a hit it snaps shut and shivers.\n"
         "Where: Zone 7 (Dino Studs: a lost valley of giant ferns), tier and slot the manager's or the game-designer's call; "
         "default it takes a Common or Uncommon second-creature slot (body type 2, squat, rooted: no walk, it hops).\n"
         "Names: Munch Fern (default), Gulp Trap, Jaw Sprout.\n"
         "Why not close to any of the 38: no plant exists; Bloom Stag has flowers but is a stag; Chomp Frog chomps but is a squat frog "
         "with no stalk. For Candy Tiles it becomes a gumdrop trap; for Neon Grid a pixel trap.", 160, size=17)
    p = os.path.join(OUT, "creature", "board_new_creature.png"); im.save(p); print("wrote", p)

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("labels",): rarity_labels()
    if what in ("teaser", "all"): teaser()
    if what in ("giant", "all"): giant_board()
    if what in ("bags", "all"): bags_board()
    if what in ("rarity", "all"): rarity_board(); capture_overlay()
    if what in ("zone7", "all"): zone7_board()
    if what in ("creature", "all"): creature_board()
