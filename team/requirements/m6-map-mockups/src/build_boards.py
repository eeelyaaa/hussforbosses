"""Builds m6-map-mockups.figcraft: a contact sheet and one board per view (art-director, 2026-11-29).

  python build_boards.py <script.json>
  figcraft-cli run <script.json> --out ../m6-map-mockups.figcraft
Rebuilding replaces the file, so edits made in the FigCraft app are lost. Same command-script approach as
pitches/huss-for-bosses/base-layout/src/figlib.py. Pictures: `gen/` are Higgsfield image-to-image mockups made from the
real captures in team/verification (see ../../m6-map-mockups.md for prompts and costs).
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/")
ROOT = HERE.rsplit("/", 1)[0] + "/"            # requirements/m6-map-mockups/
TEAM = ROOT.rsplit("/", 3)[0] + "/"            # team/
GEN = ROOT + "gen/"
V = TEAM + "verification/"
FONT = "Montserrat"
INK, PAPER, NOTE, WHITE = "#101820", "#F3EFE4", "#4A5263", "#FFFFFF"
COL_NOW, COL_A, COL_B = "#6B7385", "#2FB341", "#1F6FD6"
PIN = "#FFD84A"

cmds = []


def add(command, **params):
    name = "n%d" % len(cmds)
    cmds.append({"command": command, "as": name, "params": params})
    return {"$ref": name}


def node(type_, parent, name, x, y, w=None, h=None, text=None, **props):
    p = {"type": type_, "name": name, "select": False, "x": round(x, 1), "y": round(y, 1)}
    if parent is not None: p["parent"] = parent
    if w is not None: p["width"] = round(w, 1)
    if h is not None: p["height"] = round(h, 1)
    if text is not None: p["text"] = text
    if props: p["props"] = props
    return add("node.create", **p)


def frame(parent, name, x, y, w, h, fill="none", clip=False, **props):
    return node("frame", parent, name, x, y, w, h, fill=fill, clip=clip, **props)


def rect(parent, name, x, y, w, h, fill, r=0, stroke=None, sw=0):
    props = {"fill": fill}
    if r: props["cornerRadius"] = r
    if stroke: props.update(stroke=stroke, strokeWeight=sw, strokeAlign="inside")
    return node("rectangle", parent, name, x, y, w, h, **props)


def text(parent, s, x, y, size=16, color=INK, weight="Bold", w=None, align="left"):
    props = dict(fontFamily=FONT, fontStyle=weight, fontSize=int(size), fill=color)
    if w is not None: props.update(textAlign=align, textAutoResize="height")
    return node("text", parent, "T/" + s[:28].replace("\n", " "), x, y, w, None, text=s, **props)


def image(parent, path, x, y, w, h, name):
    return add("image.place", parent=parent, path=path, x=round(x, 1), y=round(y, 1), width=round(w, 1),
               height=round(h, 1), name=name)


def tag(parent, s, x, y, color, w=None, size=18):
    w = w or (len(s) * size * 0.66 + 28)
    rect(parent, "Tag/" + s[:20], x, y, w, size + 16, color, r=6)
    text(parent, s, x + 14, y + 7, size, WHITE, "ExtraBold")


def pin(parent, n, cx, cy, d=30):
    f = frame(parent, "Pin %d" % n, cx - d / 2, cy - d / 2, d, d)
    node("ellipse", f, "Dot", 0, 0, d, d, fill=PIN, stroke=INK, strokeWeight=3, strokeAlign="inside")
    text(f, str(n), 0, d / 2 - 10, 16, INK, "Black", w=d, align="center")


def page(name, index):
    if index == 0: add("page.rename", name=name)
    else:
        add("page.add", name=name)
        add("page.select", index=index)


IW, IH = 1000, 429            # a mockup (1344 x 576) at board size
CAP_H = 353                   # a capture (1371 x 484) at the same width
GAP, M = 28, 36
BW = M * 2 + IW * 3 + GAP * 2

LAYOUT_STAYS = "What stays exactly as built: the camera view, walls and their height, lane, kerbs, gates, floor plan, plots, " \
               "boss roam areas, the stud texture on every wall, floor and kerb, the bosses and the HUD."

# ---------------------------------------------------------------------------------------------------------------------
VIEWS = [
    dict(n=1, slug="1-hub", title="1  HUB LOBBY, from the gate", cap=V + "m5-w3-look/hub-filled.jpg",
         capnote="Real capture: verification/m5-w3-look/hub-filled.jpg (Studio, edit mode).",
         A=("1-hub-A.png", [
             (0.23, 0.42, "Round canopy trees", "kit mesh Canopy_Round (2 greens) on a studded box trunk; one mesh replaces 6 to 8 cubes"),
             (0.24, 0.64, "Pond with lily pads", "one flat part with a slow scrolling texture, pebble balls round the rim, 3 flat lily discs"),
             (0.385, 0.44, "Bunting and lantern posts", "wedge flags on a thin rope, swayed by HFB_Sway; ball lantern is Neon (a real light only if you allow it)"),
             (0.71, 0.43, "Stalls with round awnings", "kit mesh Awning_Round, striped; cylinder barrels, stud crates. Decor only, nothing to tap"),
             (0.26, 0.84, "Flower beds on the kerbs", "kit mesh Flower_Patch in 3 colours, reused by id along the track"),
             (0.11, 0.82, "Rock and bush clusters", "Rock_A / Rock_B / Bush_Clump in groups of 3 to 5 with empty lawn between groups"),
             (0.72, 0.62, "Worn dirt paths on the lawn", "flat no-collide plates in 2 browns, irregular outline; the checker stays underneath"),
             (0.74, 0.14, "Wall-top trees, vines, hills, windmill", "kit toppers on the wall cap, Vine_Hang over the lip; skyline bands behind (view 6); sails turn"),
         ]),
         B=("1-hub-B.png", [
             (0.21, 0.37, "Stepped-dome brick trees", "12 to 16 studded boxes each, 3 greens, 1-stud red fruit; or one baked voxel mesh per tree"),
             (0.27, 0.56, "Brick fountain", "about 30 boxes: stepped basin, blue plates for water, white foam studs"),
             (0.325, 0.52, "Cube lantern posts", "5 boxes, yellow Neon cube head (the M5 lamp, taller, with a bracket)"),
             (0.33, 0.44, "Striped slope-roof stalls", "wedge roofs in 2 colours, brick barrels and crates, a brick cart"),
             (0.25, 0.92, "Raised brick flower beds", "box planter with 20 to 30 one-stud flower cubes; the most parts per metre of any piece here"),
             (0.07, 0.37, "Wall windows and a colour band", "inset Neon window niches and a sand band along 2,000 studs of wall"),
             (0.73, 0.64, "Brick animals", "voxel dog and birds from 3 to 8 boxes, moved by a client loop"),
             (0.75, 0.15, "Stepped brick hills and windmill", "the M5 skyline, denser, with trees on every step"),
         ])),
    dict(n=2, slug="2-plot", title="2  PLAYER PLOT with its bag", cap=V + "m5-final-look/tutorial-step1-fixed.jpg",
         capnote="Real capture: verification/m5-final-look/tutorial-step1-fixed.jpg (play mode, tutorial step 1). UI removed in the mockups. "
                 "The bag itself is not redesigned: the six bag tiers stay as approved.",
         A=("2-plot-A.png", [
             (0.15, 0.22, "Corner tree with a tyre swing", "Canopy_Round on a box trunk; tyre is one torus mesh that sways"),
             (0.36, 0.40, "Fence with ball caps and bunting", "the M3 picket fence kept; Ball caps, wedge flags on HFB_Sway"),
             (0.63, 0.12, "Striped awning on the gallows", "Awning_Round on the existing post (the post stays studded)"),
             (0.715, 0.30, "Hanging lantern", "4 parts, Neon pane; warm PointLight only if lights are allowed"),
             (0.68, 0.55, "Training corner", "dumbbells and kettlebell from cylinders and balls, towel rack, bucket: about 12 parts on a mat"),
             (0.31, 0.47, "Bench, bushes, flowers on the fence line", "Bush_Clump and Flower_Patch reused; bench is 5 boxes"),
             (0.33, 0.60, "Pebbled stepping stones, tufts, doormat", "the grey slabs kept; Pebble balls, Grass_Tuft mesh, one rounded mat"),
             (0.42, 0.31, "A bird on the fence, a butterfly", "voxel critters on a client loop near the plot only"),
         ]),
         B=("2-plot-B.png", [
             (0.08, 0.22, "Stepped brick tree", "12 to 16 studded boxes, 3 greens"),
             (0.62, 0.10, "Brick gallows frame, slope roof", "the post rebuilt thicker with a braced arm and a striped wedge roof"),
             (0.82, 0.19, "Cube lantern", "yellow Neon cube in a 6-box cage"),
             (0.67, 0.50, "Weights rack", "A-frame of boxes with 9 brick dumbbells in 3 colours"),
             (0.46, 0.40, "Trophy shelf", "gold cube trophies on a brick shelf. Decor only in this mockup"),
             (0.385, 0.43, "Speed bag, water cooler, bench", "small brick props, 6 to 10 boxes each"),
             (0.19, 0.38, "Low brick wall with pennants, planters", "replaces the picket fence: 2-tone caps, square cloth pennants, flower boxes"),
             (0.90, 0.52, "Mosaic path and mailbox", "plates in 3 greys laid as a pattern; a red brick mailbox"),
         ])),
    dict(n=3, slug="3-zone1", title="3  ZONE 1 BRICK MEADOW, mid-lane with bosses", cap=V + "m5-w1-look/zone1-a.jpg",
         capnote="Real capture: verification/m5-w1-look/zone1-a.jpg (play mode, roaming Chomp Frogs). UI removed in the mockups. "
                 "Props must stay off the bosses' roam paths: where the mockup shows a tree in the roam area, the build moves it to the wall band.",
         A=("3-zone1-A.png", [
             (0.10, 0.26, "Canopy trees against the walls", "Canopy_Round in 3 sizes on box trunks, on the wall band of each shoulder"),
             (0.32, 0.14, "Vines and blossom over the lip", "Vine_Hang mesh in green and pink, swayed; hides the ruler-straight cap"),
             (0.76, 0.19, "Planter ledges on the cliff face", "a studded ledge box with a small tree and a bush: breaks 2,000 studs of flat wall"),
             (0.20, 0.42, "Hay cart and round bales", "one vignette: cart from boxes and 2 cylinders, bales are cylinders"),
             (0.80, 0.47, "Pond with reeds and mossy rocks", "flat water part, Reed mesh, Rock_A with a green cap"),
             (0.14, 0.62, "Flower drifts, tufts, a dirt trail", "Flower_Patch and Grass_Tuft in clusters; flat dirt plates wander beside the lane"),
             (0.50, 0.13, "Windmill over the far gate", "the M5 windmill with a round cap; the sails turn (client, distance-gated)"),
             (0.03, 0.21, "Petals, butterflies, birds, haze", "one slow particle emitter per zone, voxel critters on loops, Atmosphere haze toward the gate"),
         ]),
         B=("3-zone1-B.png", [
             (0.20, 0.30, "Stepped-dome brick trees", "12 to 16 boxes each, on the shoulders and along the wall tops"),
             (0.07, 0.27, "Arched windows and a yellow band", "wall niches with an arch of small boxes, a 2-stud band the length of the zone"),
             (0.11, 0.17, "Pennant swags on the walls", "square cloth pennants in pink and white, on HFB_Sway"),
             (0.12, 0.42, "Market stall, hay bricks, cart", "one dense vignette, about 60 boxes"),
             (0.33, 0.39, "Brick well", "ring of boxes, 4 posts, blue slope roof"),
             (0.89, 0.42, "Scarecrow and picket fence", "a brick figure on a post; white fence run"),
             (0.72, 0.52, "One-stud flowers, dark plate patches", "hundreds of 1-stud cubes in drifts: the part-count risk of this direction"),
             (0.50, 0.11, "Brick windmill, birds on the walls", "sails turn; voxel birds perch on the cap"),
         ])),
    dict(n=4, slug="4-zone3", title="4  ZONE 3 PIRATE PLATES, from its gate", cap=V + "m5-w3-look/zone3-gate.jpg",
         capnote="Real capture: verification/m5-w3-look/zone3-gate.jpg (Studio, edit mode). The gate frame, the lever post and the hazard strip stay.",
         A=("4-zone3-A.png", [
             (0.50, 0.08, "Rope swags, skull and crossed swords", "Rope_Swag mesh reused 6 times; the emblem is one flat low-poly mesh on the studded lintel"),
             (0.335, 0.27, "Hanging ship lanterns", "6 parts each, Neon panes; gentle swing"),
             (0.14, 0.32, "Torn red sail banners", "one cloth mesh with holes, on HFB_Sway, sail red"),
             (0.31, 0.42, "Palms with curved trunks", "Palm_Trunk and Palm_Frond meshes; fronds sway"),
             (0.34, 0.64, "Chest, barrels, rope coils", "cylinder barrels, a chest with gold Neon studs: one vignette per 30 studs, gaps between"),
             (0.64, 0.61, "Dock, rowing boat, turquoise water", "the stud water gets a scrolling texture and white foam edge parts; boat is one mesh"),
             (0.61, 0.36, "Ship masts behind the wall, gulls", "the M5 brick ship with cloth sails that sway; 6 voxel gulls on loops"),
             (0.19, 0.80, "Seaweed, barnacles, rocks, crabs", "Seaweed mesh sways, Ball barnacles, voxel crabs walk the sand off the lane"),
         ]),
         B=("4-zone3-B.png", [
             (0.50, 0.09, "Voxel skull panel and pennants", "a 16 x 12 mosaic of 1-stud boxes on a red panel; square cloth pennants"),
             (0.25, 0.20, "Chains and cube lanterns", "chain links from boxes, lantern with 4 Neon cubes"),
             (0.50, 0.24, "Portcullis teeth", "a row of grey boxes under the lintel (decor; nothing moves or blocks)"),
             (0.30, 0.48, "Brick palms", "stepped plate fronds, the style guide's palm recipe with more plates"),
             (0.33, 0.70, "Chest, barrels, crabs", "brick barrels of 5 boxes, voxel crabs"),
             (0.68, 0.73, "Dock and boat on stud water", "blue stud plates in 2 tones, white foam plates"),
             (0.60, 0.38, "Brick ship, parrot, cannons", "plate sails, cannons on the wall tops, a voxel parrot on a crate"),
             (0.70, 0.52, "Portholes and plank bands", "ring of small boxes round a blue pane, repeated along the wall"),
         ])),
    dict(n=5, slug="5-lava", title="5  ZONE 5 LAVA BRICKS, mid-lane (direction A only)", cap=V + "m5-w1-look/zone1-a.jpg",
         capnote="No capture of zone 5 exists yet. This mockup was made from the ZONE 1 capture (same canyon section) recoloured to the "
                 "Lava Bricks palette, so wall heights and the lane are right but the real zone 5 props and its hazard are not shown. "
                 "Round two needs a real capture (camera list in m6-map-mockups.md).",
         A=("5-lava-A.png", [
             (0.115, 0.25, "Lava falls down the wall faces", "a Neon part with a scrolling texture set in a wall niche; no light object needed"),
             (0.03, 0.53, "Lava channel at the wall base", "flat Neon strip behind a basalt kerb, off the walkable shoulder"),
             (0.28, 0.36, "Forge with a smoking chimney", "the M5 forge; one smoke emitter, under 20 particles a second"),
             (0.79, 0.40, "Giant ribcage arch", "one low-poly mesh in bone white, reused in two sizes"),
             (0.105, 0.56, "Braziers with flame", "studded bowl, 3 Neon wedge flames that flicker by scale"),
             (0.17, 0.63, "Cracked ground with glowing seams", "thin Neon strips under dark plates with gaps"),
             (0.055, 0.47, "Basalt columns, boulders, dead trees", "Rock_A/B recoloured, hexagon columns from cylinders, Dead_Tree mesh"),
             (0.50, 0.20, "Volcano over the far gate", "the M5 stepped volcano; Neon lava runs, a slow smoke plume"),
         ]), B=None),
    dict(n=6, slug="6-skyline", title="6  THE FAR SKYLINE, seen from the hub (direction A only)", cap=V + "m5-w3-look/hub-filled.jpg",
         capnote="Made from the hub capture. The lobby props were left blocky on purpose, so this picture shows what the skyline alone adds.",
         A=("6-skyline-A.png", [
             (0.08, 0.27, "Wall-top trees, grass lips, vines", "Canopy_Round toppers, overhang boxes of uneven depth, Vine_Hang"),
             (0.20, 0.36, "Band 1: brick spires behind the walls", "studded boxes with a tree on top, no collision, no shadow"),
             (0.59, 0.26, "Band 2: smooth hills with landmarks", "Hill_Mound mesh (or Ball halves), windmill, lighthouse, tower: each zone's landmark seen from the lobby"),
             (0.13, 0.17, "Band 3: pale mountain silhouettes", "6 to 10 big flat-shaded wedges; volcano and rocket tease the late zones"),
             (0.40, 0.25, "Haze between the bands", "Atmosphere density and each band lighter and bluer; cost on phones must be measured"),
             (0.66, 0.08, "Clouds, birds, a balloon", "Cloud mesh drifting, a voxel flock on a loop, one balloon far away"),
         ]), B=None),
]


def callouts(b, x, y, items, color):
    for i, (_, _, what, how) in enumerate(items):
        yy = y + i * 50
        pin(b, i + 1, x + 15, yy + 15)
        text(b, what, x + 40, yy, 17, color, "ExtraBold", w=IW - 40)
        text(b, how, x + 40, yy + 23, 14, NOTE, "SemiBold", w=IW - 40)


def view_board(v):
    h = 150 + IH + 24 + 8 * 50 + 30
    b = frame(None, "board-%s" % v["slug"], 0, 0, BW, h, fill=PAPER, clip=True)
    text(b, v["title"], M, 22, 34, INK, "Black")
    text(b, "Huss for Bosses  ·  M6 map redecoration mockups  ·  concept pictures, not the game  ·  2026-11-29",
         M, 70, 15, NOTE, "Bold")
    cols = [M, M + IW + GAP, M + (IW + GAP) * 2]
    tag(b, "NOW  (real capture)", cols[0], 104, COL_NOW)
    image(b, v["cap"], cols[0], 150, IW, CAP_H, "capture")
    text(b, v["capnote"], cols[0], 150 + CAP_H + 14, 15, INK, "Bold", w=IW)
    text(b, LAYOUT_STAYS, cols[0], 150 + CAP_H + 100, 15, NOTE, "SemiBold", w=IW)
    text(b, "Yellow numbers on a mockup match the list under it: what is new, then how it would be built in Roblox for phones.",
         cols[0], 150 + CAP_H + 170, 15, NOTE, "SemiBold", w=IW)
    tag(b, "A  STUDS + SMOOTH SHAPES", cols[1], 104, COL_A)
    for key, col, colr in (("A", cols[1], COL_A), ("B", cols[2], COL_B)):
        d = v[key]
        if not d: continue
        f = frame(b, "mockup-%s" % key, col, 150, IW, IH)
        image(f, GEN + d[0], 0, 0, IW, IH, "mockup " + key)
        for i, (fx, fy, _, _) in enumerate(d[1]): pin(f, i + 1, fx * IW, fy * IH)
        callouts(b, col, 150 + IH + 24, d[1], colr)
    if v["B"]:
        tag(b, "B  ALL-STUD BRICK DIORAMA", cols[2], 104, COL_B)
    else:
        tag(b, "B  not made this round", cols[2], 104, COL_NOW)
        text(b, "Direction B was not generated for this view: the credit limit for the round (12) went to two directions for the hub, "
                "the plot, zone 1 and zone 3. If you pick B, this view is redone in B in round two.",
             cols[2], 160, 17, INK, "Bold", w=IW)
    return b


def contact():
    cw, ch = 760, 326
    capw, caph = 760, 268
    left = M
    cols = [left, left + cw + 20, left + (cw + 20) * 2]
    w = M * 2 + cw * 3 + 40
    rows_y = 190
    rowh = ch + 74
    qy = rows_y + rowh * 6 + 10
    h = qy + 560
    b = frame(None, "contact-sheet", 0, 0, w, h, fill=PAPER, clip=True)
    text(b, "MAP REDECORATION: PICK A DIRECTION", M, 22, 40, INK, "Black")
    text(b, "Huss for Bosses, M6. Left: the game today. Middle and right: two ways to redecorate the same view. The layout does not change: "
            "same walls, lane, gates, plots, floor plan. Concept pictures (Higgsfield, made from the real captures); every item was "
            "checked as buildable from Parts, wedges, cylinders and a small kit of reused low-poly meshes.",
         M, 76, 16, NOTE, "Bold", w=w - M * 2)
    tag(b, "NOW  (real capture)", cols[0], 142, COL_NOW)
    tag(b, "A  STUDS + SMOOTH SHAPES", cols[1], 142, COL_A)
    tag(b, "B  ALL-STUD BRICK DIORAMA", cols[2], 142, COL_B)
    names = ["1  Hub lobby", "2  Player plot with its bag", "3  Zone 1 Brick Meadow, mid-lane", "4  Zone 3 Pirate Plates, from its gate",
             "5  Zone 5 Lava Bricks (made from the zone 1 capture, recoloured)", "6  The far skyline (only the skyline changed)"]
    for i, v in enumerate(VIEWS):
        y = rows_y + i * rowh
        text(b, names[i], M, y, 20, INK, "Black")
        image(b, v["cap"], cols[0], y + 32, capw, caph, "capture %d" % v["n"])
        image(b, GEN + v["A"][0], cols[1], y + 32, cw, ch, "A %d" % v["n"])
        if v["B"]:
            image(b, GEN + v["B"][0], cols[2], y + 32, cw, ch, "B %d" % v["n"])
        else:
            rect(b, "no B %d" % v["n"], cols[2], y + 32, cw, ch, "#E4DFD0", r=8)
            text(b, "Not made in B this round.\nRedone in the direction you pick.", cols[2] + 30, y + 150, 20, NOTE, "Bold", w=cw - 60,
                 align="center")
    rect(b, "questions", M, qy, w - M * 2, 520, WHITE, r=14, stroke=INK, sw=4)
    text(b, "THREE QUESTIONS", M + 30, qy + 24, 30, INK, "Black")
    qs = [("1", "Which direction: A, B, or A with named pieces of B?",
           "A keeps studs on every wall, floor, kerb and gate and makes the living things round. B keeps everything brick-built and makes it far denser."),
          ("2", "May smooth shapes mix with the stud look?",
           "A needs this. The style guide today says \"everything is boxes\" and \"curves are stepped\". Yes means I change those two lines and nothing else."),
          ("3", "May small lights come back (lanterns, lamp glow)?",
           "M5 banned light objects for phone cost. Without them the lanterns still glow as Neon, they just do not light the ground. Yes means: tested on a phone first, off at low graphics.")]
    for i, (n, q, d) in enumerate(qs):
        y = qy + 84 + i * 104
        pin(b, int(n), M + 52, y + 20, d=40)
        text(b, q, M + 90, y, 24, INK, "ExtraBold", w=w - M * 2 - 130)
        text(b, d, M + 90, y + 36, 16, NOTE, "SemiBold", w=w - M * 2 - 130)
    text(b, "The art director recommends A, with three things taken from B: the pennant swags on the walls, the wall windows and colour band, "
            "and the voxel skull panel on the pirate gate. A fixes \"blocky\" at its source (one shape language) with fewer parts than today; "
            "B answers it with more of the same shape and two to three times the parts. Full reasons, the kit list and costs: "
            "team/requirements/m6-map-mockups.md. Boards with numbered callouts: the other pages of this file.",
         M + 30, qy + 404, 17, INK, "Bold", w=w - M * 2 - 60)
    return b


page("0 Contact sheet", 0)
contact()
for i, v in enumerate(VIEWS):
    page("%d %s" % (v["n"], v["slug"][2:]), i + 1)
    view_board(v)
add("page.select", index=0)
json.dump(cmds, open(sys.argv[1], "w"))
print(len(cmds), "commands")
