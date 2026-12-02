"""P2-ART boards (art-director, 2026-12-02): composes the Zone 7 creature sheets, the overview, the zone plan and the two
views from the Blender renders (render_z7_creatures.py, render_z7_zone.py). System Python with Pillow:
  python tools/blender/concepts_m7/compose_z7.py
Writes team/requirements/m7-look/creatures/board_<id>.png, board_overview.png, team/requirements/m7-look/zone7/
board_plan.png, board_view_gate.png, board_view_laneend.png. The creature table here is the one source for the sheets
(team/requirements/m7-zone7-creatures.md is written by hand from it). Type: Arial Black stands in for Montserrat Black."""
import os, json
from PIL import Image, ImageDraw
from compose import f, outlined, plate, load, board, para, INK, WHITE, BLUE, TIERS, OUT

CR = os.path.join(OUT, "creatures")
ZN = os.path.join(OUT, "zone7")
SPECIAL = ("SPECIAL", (18, 181, 160))
THEME = "Theme A, Dino Studs (PROVISIONAL: the theme is the manager's pick)"

C = [
    dict(id="z7_t1", cid="concept_z7_t1", name="Nip Raptor", tier=1, body="1 biped, with legs (LegL, LegR)",
         sil="small, leaning forward, a long stiff tail, a big head",
         move="Two quick snaps, then scratches its head with a foot (spec 3.5).",
         sig="Signature: snap-snap with the head (two beats), then a fist jab.",
         cols=[("#E0AE3E", "body, scattered with #D19E32 / #EBBE55"), ("#3E7D3A", "back bands (zone fern leaf)"),
               ("#EFE6CF", "belly (zone bone)"), ("#F4EAD2", "claws")],
         near="Prickle Gecko and Cinder Newt are low lizards on four legs; the raptor stands on two, mustard with green bands, big head.",
         alt="Snap Raptor, Dash Claw"),
    dict(id="z7_t1b", cid="concept_z7_t1b", name="Munch Fern", tier=1, body="2 squat (Sig = the upper trap); hops on its root ball",
         sil="a clam trap on a stalk, two leaf fists, a root ball",
         move="Plants its roots, the trap opens wide, CHOMP, then a leaf-fist double slap; hit: snaps shut and shivers.",
         sig="P2-ART2's new creature, here at Common size. It takes the second Common slot in place of Crack Hatchling (TEAM CALL M7-ART-7).",
         cols=[("#C23B5A", "trap (shade #AE3350)"), ("#F6C6D2", "inside the trap"), ("#F2EAD0", "spike teeth"),
               ("#3E8E4A", "leaves and fists (#4FA052, #357B40)"), ("#5A4636", "root ball (zone tar family)"), ("#B7C96A", "moss collar")],
         near="No boss, special or pet is a plant. Chomp Frog also chomps but is a squat frog with no stalk and no red.",
         alt="Gulp Trap, Jaw Sprout"),
    dict(id="z7_t2", cid="concept_z7_t2", name="Bonk Dome", tier=2, body="4 charger (Head = the dome, the striking part)",
         sil="a thick round skull like a helmet, short arms",
         move="Paws the ground, charges, headbutts, then sees stars after its own headbutt.",
         sig="Signature: the dome lands first (head rush), a short-arm fist as the second beat.",
         cols=[("#8A6CB8", "body (#7C5FA9, #9878C4)"), ("#EFE6CF", "dome (zone bone, #E3D8BC)"), ("#4A3A3E", "dome freckles and beak (zone tar)"),
               ("#D9C8EE", "belly and knuckles"), ("#CDBF7E", "knobs round the dome")],
         near="Headbutt Ram is the other charger: white wool and spiral horns on four legs. Bonk Dome is violet, upright, with a smooth bone dome.",
         alt="Dome Bonk, Thick Skull"),
    dict(id="z7_t2b", cid="concept_z7_t2b", name="Swoop Ptero", tier=2, body="6 flyer (WingL, WingR; wing-hand fists)",
         sil="wide angular wings, a long crest behind the head, a long beak",
         move="Hovers, folds its wings, dive-bombs, lands on its face.",
         sig="Signature: the dive, beak first, then a wing-hand slap.",
         cols=[("#5E9AD6", "body and wing arms (#5088C8, #6CA8E0)"), ("#CFE6F5", "wing membrane (#B8D8EE)"),
               ("#F2A93A", "crest (zone amber, matte here)"), ("#F4EAD2", "beak"), ("#EFE6CF", "belly")],
         near="Plunder Parrot (round, red and green), Ash Bat (grey, orange wings), Bumble Brute (bee): none has a beak-and-crest line or stepped angular wings.",
         alt="Dive Ptero, Crest Swoop"),
    dict(id="z7_t3", cid="concept_z7_t3", name="Club Tail", tier=3, body="3 tailed striker (TailA, TailB holds the club)",
         sil="low, an armoured back of square plates, a brick club on the tail",
         move="Spins once and swings the club (the manager's rule: a tail gets used).",
         sig="Signature: the club lands in front (first beat), then a front-paw fist.",
         cols=[("#5A4A4E", "body (#4E4044, #66565A)"), ("#EFE6CF", "plates and knobs (zone bone)"), ("#3A2E32", "club"),
               ("#B5563C", "rust band on the club")],
         near="Cannon Turtle is low with a round shell and a cannon; Snap Scorpion's tail is a curled stinger. Club Tail is a flat plated slab with a block club.",
         alt="Bash Tail, Brick Club"),
    dict(id="z7_t3b", cid="concept_z7_t3b", name="Sail Back", tier=3, body="1 biped, with legs (Sig = the sail)",
         sil="a tall fan sail down the spine",
         move="The sail flashes a colour before each attack, so it teaches the counter.",
         sig="Signature: sail flash (wind-up), then a two-fist hammer. Neon sail edge 1.2% of its outside (Rare cap 6%).",
         cols=[("#4C6DB0", "body (#4262A3, #5878BC)"), ("#F2A93A", "sail bands (zone amber)"), ("#E8833A", "sail bands, second"),
               ("#4A3A3E", "sail spines (zone tar)"), ("#FFC45A", "sail edge, Neon"), ("#EFE6CF", "belly")],
         near="Nothing among the 38 has a sail. Ember Drake has wings and is red; Prickle Gecko has back spikes and is low.",
         alt="Fan Back, Flash Sail"),
    dict(id="z7_t4", cid="concept_z7_t4", name="Triple Horn", tier=4, body="4 charger (Head = frill and horns)",
         sil="a frill like a shield, three horns",
         move="Hides behind its frill to guard, then rams.",
         sig="Signature: guard behind the frill, then a horn rush of one step.",
         cols=[("#C46F8F", "body (#B5637F, #D07E9C)"), ("#EFE6CF", "frill (zone bone)"), ("#4A3A3E", "frill rim and beak (zone tar)"),
               ("#F2A93A", "frill spots (zone amber, matte)"), ("#F4EAD2", "horns")],
         near="Coal Boar and Headbutt Ram are the other chargers (tusks; wool and curled horns). None has a frill; none is rose.",
         alt="Shield Horn, Tri Ram"),
    dict(id="z7_t4b", cid="concept_z7_t4b", name="Spike Stego", tier=4, body="3 tailed striker (TailA, TailB with four spikes)",
         sil="a double row of upright plates, four tail spikes",
         move="Plates rattle down its back like dominoes before the tail whip.",
         sig="Signature: plate rattle (wind-up), tail whip over the body, then a fist. Neon plate tips 1.4% (Epic cap 6%).",
         cols=[("#3F7F4E", "body (#357045, #4A8E58)"), ("#EFE6CF", "plates (zone bone)"), ("#F7B548", "plate tips, Neon (zone amber)"),
               ("#CDE3B8", "belly"), ("#F4EAD2", "tail spikes, toes")],
         near="Prickle Gecko is a lime lizard with short back spikes; Club Tail (same zone) has a flat back and a club. Tall plate rows are Spike Stego's alone.",
         alt="Plate Stomp, Rattle Back"),
    dict(id="z7_t5", cid="concept_z7_t5", name="Tower Neck", tier=5, body="5 rearing swayer (Upper = the neck, carries Head)",
         sil="a very long neck, a small head high above the fight",
         move="Rears up and brings the neck down like a hammer.",
         sig="Signature: the neck hammer, then a block-foot stomp. Neon ridge 0.5% (Legendary cap 10%) plus the Legendary aura.",
         cols=[("#2E8C8A", "body (#287C7A, #3A9C98)"), ("#24506E", "spots"), ("#F7B548", "ridge knobs, Neon (zone amber)"),
               ("#EFE6CF", "belly and toes (zone bone)")],
         near="Dune Cobra is the other rearing swayer: a sand snake with no legs. Tower Neck stands on four pillar legs with a body.",
         alt="Long Neck, Sky Neck"),
    dict(id="z7_t6", cid="concept_z7_t6", name="Rumble Rex", tier=6, body="1 biped (LegL, LegR; tail in Body)",
         sil="a huge head, a huge tail, tiny arms in oversized boxing gloves",
         move="Tries to jab, cannot reach, looks at its arms, headbutts. On defeat it falls apart into a neat pile of bricks and one glove waves.",
         sig="Signature: the headbutt (jaw first). The zone's moment worth filming. Neon spikes 1.1% (Mythic cap 15%) plus the Mythic aura.",
         cols=[("#D2692E", "body (#C25C26, #DE7838)"), ("#F2DDB0", "belly"), ("#6B3A24", "back bands"),
               ("#E02A2A", "gloves (Huss red, as Champ Roo's), white cuffs"), ("#F7B548", "back spikes, Neon (zone amber)")],
         near="Ember Drake is red with wings and a rock club; Champ Roo wears red gloves on long arms. Rex is orange, wingless, huge-headed, with tiny arms.",
         alt="Rumble Rex is the spec's name; Jab Rex, Tiny Arms"),
    dict(id="sp_scrap", cid="concept_sp_scrap", name="Rascal Ringtail", tier=0, body="1 biped with the tailed striker's TailA, TailB",
         sil="a small round body, two oversized mitts, a thick ringed tail as long as the body, round ears, a pale mask",
         move="Big Scary: rears up, mitts in the air, wobbles, tips over backwards, springs up. On a collect it dashes to the pad, slaps it, dashes back.",
         sig="The day-7 special, the runner (earns like a Rare, about 6 studs on a spot). Mitts are taped cream, not red: Champ Roo and Brawl Badger already wear red gloves.",
         cols=[("#B5482A", "fur (#A63F24, #C45532)"), ("#3A2A26", "legs, arms, belly"), ("#F2E6CF", "face mask, cheeks, ear insides"),
               ("#E8C9A0", "tail rings"), ("#F4EAD2", "mitts (#E9DCC0)"), ("#6B4A35", "mitt tape")],
         near="Champ Roo (orange kangaroo, red gloves, joey), Brawl Badger pet (grey, red gloves), Zen Panda pet (white, seated): the ringed tail, the mask and taped mitts are its own. No robe, no staff, not a film character.",
         alt="Scrappy Red, Maple Mitts"),
]


def tier_of(c):
    return SPECIAL if c["tier"] == 0 else TIERS[c["tier"] - 1]


def chip(d, xy, label, col, size=20):
    x, y = xy
    w = int(len(label) * size * 0.78) + 24
    plate(d, (x, y, x + w, y + size + 14), col, lip=True, outline=3)
    outlined(d, (x + 12, y + 6), label, size)
    return w


def stats(cid):
    return json.load(open(os.path.join(CR, cid + "_stats.json")))


def sil_img(cid, h):
    s = Image.open(os.path.join(CR, cid + "_sil.png")).convert("RGBA")
    s = s.crop(s.getbbox())
    return s.resize((max(1, int(s.width * h / s.height)), h), Image.LANCZOS)


def creature_board(c):
    st = stats(c["cid"])
    tname, tcol = tier_of(c)
    im, d = board(1600, 1100, c["name"].upper(), f'{c["id"]}  ·  zone 7  ·  {THEME}')
    hero = load(os.path.join(CR, c["cid"] + "_hero.png"), w=860)
    im.paste(hero.convert("RGB"), (20, 106)); d.rectangle((20, 106, 880, 106 + hero.height), outline=INK, width=3)
    d.text((28, 106 + hero.height + 8), "Concept render, 3/4, at its true size beside a 5-stud avatar (Blender, cubes from the data).",
           font=f(15, True), fill=INK)
    x0 = 900
    w = chip(d, (x0, 104), tname, tcol)
    d.text((x0 + w + 14, 110), f'{st["height_studs"]} studs tall  ·  cube {st["cube"]}  ·  {st["height_cubes"]} cubes',
           font=f(17, True), fill=INK)
    d.text((x0, 146), "Body type: " + c["body"], font=f(16, True), fill=INK)
    # front render well and silhouette well
    plate(d, (x0, 176, x0 + 330, 486), WHITE, lip=False)
    fr = Image.open(os.path.join(CR, c["cid"] + "_front.png")).convert("RGBA"); fr = fr.crop(fr.getbbox())
    sc = min(300 / fr.width, 290 / fr.height); fr = fr.resize((int(fr.width * sc), int(fr.height * sc)), Image.LANCZOS)
    im.paste(fr, (x0 + 165 - fr.width // 2, 481 - fr.height), fr)
    d.text((x0 + 8, 182), "FRONT", font=f(14), fill=INK)
    plate(d, (x0 + 350, 176, x0 + 680, 486), WHITE, lip=False)
    s160 = sil_img(c["cid"], 160); s64 = sil_img(c["cid"], 64)
    if s160.width > 300: s160 = s160.resize((300, int(s160.height * 300 / s160.width)), Image.LANCZOS)
    im.paste(s160, (x0 + 515 - s160.width // 2, 214), s160)
    im.paste(s64, (x0 + 515 - s64.width // 2, 400), s64)
    d.text((x0 + 358, 182), "SILHOUETTE 160 px", font=f(14), fill=INK)
    d.text((x0 + 358, 380), "64 px", font=f(14), fill=INK)
    # palette
    y = 504
    d.text((x0, y), "COLOURS", font=f(18), fill=INK); y += 28
    for hx, job in c["cols"]:
        rgb = tuple(int(hx[i:i + 2], 16) for i in (1, 3, 5))
        d.rectangle((x0, y, x0 + 34, y + 26), fill=rgb, outline=INK, width=2)
        d.text((x0 + 44, y + 4), f"{hx}  {job}", font=f(15, True), fill=INK); y += 32
    y += 6
    y = para(d, (x0, y), "Silhouette: " + c["sil"] + ".", 74, size=15)
    y = para(d, (x0, y + 4), "Move: " + c["move"], 74, size=15)
    y = para(d, (x0, y + 4), c["sig"], 74, size=15)
    y = para(d, (x0, y + 4), "Not close to the 38: " + c["near"], 74, size=15)
    para(d, (x0, y + 4), "Other names: " + c["alt"], 74, size=15)
    p = os.path.join(CR, "board_" + c["id"] + ".png"); im.save(p); print("wrote", p)


def overview():
    im, d = board(2400, 1520, "ZONE 7 CREATURES + THE RED PANDA", "Ten creatures in six tiers (tiers 1 to 4 have two) and the day-7 special  ·  " + THEME)
    lu = load(os.path.join(CR, "lineup.png"), w=2360)
    lu = lu.crop((0, 140, lu.width, lu.height - 120))
    im.paste(lu.convert("RGB"), (20, 104)); d.rectangle((20, 104, 2380, 104 + lu.height), outline=INK, width=3)
    d.text((30, 104 + lu.height + 6), "All eleven at true size, tier order, an avatar (5 studs) on the left. Concept renders from tools/blender/concepts_m7/concept_*.json.",
           font=f(16, True), fill=INK)
    y0 = 104 + lu.height + 40; cw = 212
    for k, c in enumerate(C):
        x = 20 + k * (cw + 2)
        plate(d, (x, y0, x + cw - 6, y0 + 330), WHITE, lip=False)
        fr = Image.open(os.path.join(CR, c["cid"] + "_front.png")).convert("RGBA"); fr = fr.crop(fr.getbbox())
        sc = min(180 / fr.width, 200 / fr.height); fr = fr.resize((int(fr.width * sc), int(fr.height * sc)), Image.LANCZOS)
        im.paste(fr, (x + (cw - 6) // 2 - fr.width // 2, y0 + 214 - fr.height), fr)
        tname, tcol = tier_of(c)
        chip(d, (x + 8, y0 + 226), tname, tcol, size=14)
        d.text((x + 10, y0 + 262), c["name"], font=f(17), fill=INK)
        d.text((x + 10, y0 + 290), c["id"], font=f(14, True), fill=INK)
    p = os.path.join(CR, "board_overview.png"); im.save(p); print("wrote", p)


# ------------------------------------------------------------------------------------------------- zone
K = 2400 / 330.0          # px a stud on the plan (render 1600 x 2400 covers X -110..110, Y -50..280)


def P(X, Y):              # local (X across, Y along) -> pixel on the turned plan (lane left to right, the bay on top)
    return ((Y + 50) * K, (X + 110) * K)


def dashed(d, a, b, col, w=4, dash=18):
    (x0, y0), (x1, y1) = a, b
    L = max(1, ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** .5); n = int(L // dash)
    for i in range(0, n, 2):
        t0, t1 = i / n, min(1, (i + 1) / n)
        d.line((x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0, x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1), fill=col, width=w)


def pin(d, xy, n, r=22):
    x, y = xy
    d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 216, 74), outline=INK, width=4)
    d.text((x, y), str(n), font=f(22), fill=INK, anchor="mm")


def dim(d, a, b, label, off=(0, 0)):
    d.line((a[0], a[1], b[0], b[1]), fill=INK, width=4)
    for p in (a, b):
        d.ellipse((p[0] - 6, p[1] - 6, p[0] + 6, p[1] + 6), fill=INK)
    mx, my = (a[0] + b[0]) / 2 + off[0], (a[1] + b[1]) / 2 + off[1]
    tw = len(label) * 12 + 16
    d.rectangle((mx - tw / 2, my - 15, mx + tw / 2, my + 15), fill=WHITE, outline=INK, width=2)
    d.text((mx, my), label, font=f(17, True), fill=INK, anchor="mm")


PLAN_NOTES = [
    (1, "Zone 6's end wall cracked open (world Z 1434..1436). Off look while ZONE7 is off: the intact M6 wall."),
    (2, "Gate 7 at Z 1436 (Zones.gateZ(7)): the standard arch, 36 open, striped dry moss and fern."),
    (3, "Big Stomp throat Z 1436..1466: three prints 12 x 8, staggered, one a slice. Shadow 0.9 s, foot down 0.5 s, next print 1.2 s later, cycle 3.6 s. 24 of 36 studs always clear (MIN_WAY)."),
    (4, "The room Z 1466..1636: 170 long, 92 wall to wall, walls 32 (tar, bone band and cap), lane stripe 36."),
    (5, "Roam area (dashed): along 34..196, half width 42. Pickup inside it starts the Stampede (proposal)."),
    (6, "Bay (left, u 103..127, 16 deep) and hero A: a ribcage arch over it, 56 to 58 tall."),
    (7, "Hero B: a stepped skull cliff behind the right wall (u 160, abs(v) 60), 72 tall, amber eyes facing the gate."),
    (8, "New end wall Z 1634..1636 (Zones.Z7.LANE_END_Z 1636)."),
    (9, "The Big Bag moved 200 studs: plinth Z 1656..1696, the same 13 parts, seen over the end wall."),
    (10, "Its hills move too: Z 1760 and 1880 (off this plan, to the right)."),
    (11, "Shoulder dressing only (ferns, tar pools with amber cubes, bone piles): keep-outs stay small; nothing on the lane."),
]


def plan_board():
    raw = Image.open(os.path.join(ZN, "z7_plan_raw.png")).convert("RGB").rotate(-90, expand=True)   # lane left -> right
    W, H = raw.size                                                                                      # 2400 x 1600
    im, d = board(W + 40, H + 600, "ZONE 7: TOP-DOWN PLAN, TO SCALE", "Lane end, gate 7, the Big Stomp throat, the room, the landmarks and the moved Big Bag  ·  " + THEME)
    ox, oy = 20, 100
    im.paste(raw, (ox, oy))
    dd = ImageDraw.Draw(im)
    def Q(X, Y):
        x, y = P(X, Y); return (ox + x, oy + y)
    # roam area
    a, b = Q(-42, 34), Q(42, 196)
    for (p0, p1) in (((a[0], a[1]), (b[0], a[1])), ((b[0], a[1]), (b[0], b[1])), ((b[0], b[1]), (a[0], b[1])), ((a[0], b[1]), (a[0], a[1]))):
        dashed(dd, p0, p1, (155, 77, 255), w=5)
    # dimensions
    dim(dd, Q(54, 0), Q(54, 30), "throat 30", off=(0, 0))
    dim(dd, Q(54, 30), Q(54, 200), "room 170", off=(0, 0))
    dim(dd, Q(-46, 214), Q(46, 214), "92", off=(0, 0))
    dim(dd, Q(-18, -30), Q(18, -30), "lane 36", off=(0, 0))
    dim(dd, Q(60, 220), Q(60, 260), "plinth 40", off=(0, 0))
    # pins
    for n, (X, Y) in {1: (-34, -2), 2: (24, 0), 3: (0, 15), 4: (30, 110), 5: (-38, 196), 6: (-58, 115), 7: (62, 160),
                      8: (0, 200), 9: (-26, 240), 10: (40, 276), 11: (-38, 64)}.items():
        pin(dd, Q(X, Y), n)
    # scale bar and avatar note
    sx, sy = ox + 40, oy + H - 70
    dd.rectangle((sx, sy, sx + 20 * K, sy + 16), fill=WHITE, outline=INK, width=3)
    dd.rectangle((sx, sy, sx + 10 * K, sy + 16), fill=INK)
    dd.text((sx, sy - 30), "20 studs (an avatar is 5)", font=f(17, True), fill=INK)
    dd.text((ox + 40, oy + 20), "ZONE 6 (space)", font=f(26), fill=WHITE, stroke_width=3, stroke_fill=INK)
    dd.text((Q(0, 120)[0] - 120, oy + 20), "ZONE 7 (Dino Studs)", font=f(26), fill=WHITE, stroke_width=3, stroke_fill=INK)
    dd.text((Q(0, 240)[0] - 80, oy + 20), "BEHIND THE END", font=f(26), fill=WHITE, stroke_width=3, stroke_fill=INK)
    # notes, two columns, row by row
    y = oy + H + 20
    for i in range(0, len(PLAN_NOTES), 2):
        yy = y
        for col, (n, t) in enumerate(PLAN_NOTES[i:i + 2]):
            x = 30 + col * 1200
            pin(dd, (x + 22, y + 14), n, r=18)
            yy = max(yy, para(dd, (x + 52, y), t, 108, size=17))
        y = max(yy, y + 34) + 8
    para(dd, (30, y + 10),
         "Frame: X across from the lane centre (world X 206), Z along the lane (world). Every number from Config.Zones (M5.REGION, Z7) and the "
         "M5 design table; the builder reads them from Config, never from this picture. Walk: hub to the room middle about 1,475 studs, 55 s at "
         "carry 27, 33 s with the Stampede (m7-numbers.md). Purple dashes: roam area. Creatures shown at true size: Nip Raptor, Munch Fern, Bonk Dome, "
         "Triple Horn, Sail Back, Tower Neck, Spike Stego.", 230, size=16)
    p = os.path.join(ZN, "board_plan.png"); im.save(p); print("wrote", p)


def view_board(src, name, title, sub, pins, notes):
    v = Image.open(os.path.join(ZN, src)).convert("RGB")
    im, d = board(1640, 1360, title, sub + "  ·  " + THEME)
    im.paste(v, (20, 100)); d.rectangle((20, 100, 1620, 1000), outline=INK, width=3)
    for n, (x, y) in pins.items():
        pin(d, (20 + x, 100 + y), n)
    y = 1020
    for n, t in notes:
        pin(d, (42, y + 14), n, r=18)
        y = para(d, (74, y), t, 150, size=17) + 6
    p = os.path.join(ZN, name); im.save(p); print("wrote", p)


if __name__ == "__main__":
    for c in C:
        creature_board(c)
    overview()
    plan_board()
    view_board("z7_view_gate.png", "board_view_gate.png", "ZONE 7: FROM THE GATE", "The player's camera standing in gate 7, looking into the room",
               {1: (230, 170), 2: (1150, 230), 3: (800, 140), 4: (770, 380), 5: (880, 500), 6: (180, 600), 7: (1060, 860)},
               [(1, "Hero A, the ribcage arch over the bay (left), 56 to 58 tall: the first landmark seen."),
                (2, "Hero B, the skull cliff behind the right wall, 72 tall, amber eyes facing the gate."),
                (3, "The Big Bag, moved 200 studs, over the new end wall: still the thing at the end of the runway."),
                (4, "New end wall Z 1636: tar with a bone band, the zone's wall look."),
                (5, "Roaming creatures at true size: Nip Raptor, Bonk Dome, Triple Horn, Sail Back, Tower Neck, Spike Stego, Munch Fern."),
                (6, "Tar pools with Neon amber cubes and ferns stay in the shoulders, off the lane."),
                (7, "The last Big Stomp print at the throat's end (orange-and-ink stripes: hazard only).")])
    view_board("z7_view_laneend.png", "board_view_laneend.png", "THE LANE END CRACKS OPEN", "From zone 6's room: the end wall broken open round gate 7",
               {1: (330, 300), 2: (450, 420), 3: (800, 360), 4: (680, 60), 5: (760, 640), 6: (270, 700)},
               [(1, "Zone 6's end wall, broken open in stepped 2 x 2 bricks round the gate (part one's cracks, finished). Off look: the intact M6 wall."),
                (2, "Amber light on the broken edge (Neon, 1 stud wide): the same glow as part one's tease."),
                (3, "Gate 7: the standard arch, striped in dry moss and fern, so zone 7's colours show before you enter."),
                (4, "Big Stomp: only the leg is ever seen, a stepped olive-grey column out of the sky; the foot over a print, its shadow first."),
                (5, "The three footprint pads, tar with a toe print and orange-and-ink hazard stripes."),
                (6, "Fallen bricks on zone 6's floor, no collision.")])
