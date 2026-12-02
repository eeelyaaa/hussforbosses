"""Composes the M8 look boards from the Blender renders (art-director, 2026-12-02). System Python with Pillow:
python tools/blender/concepts_m8/compose8.py. Arial Black stands in for Montserrat Black, as on the M7 boards."""
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "..", "concepts_m7"))
import compose as C, post
from PIL import Image, ImageDraw
OUT = os.path.join(C.REPO, "team", "requirements", "m8-look"); R = os.path.join(OUT, "renders")
FOOT = json.load(open(os.path.join(HERE, "footprints.json")))
SIX = [("z1_t1", "Chomp Frog"), ("z2_t2", "Snap Scorpion"), ("z3_t3", "Bit Shark"), ("z4_t4", "Frost Byte"), ("z5_t5", "Ember Drake"), ("z6_t6", "Star Golem")]
NAT = [4.0, 5.3, 6.8, 8.3, 10.9, 14.0]; LAD = [4.0, 5.3, 6.5, 7.5, 8.3, 9.0]; BOLD = [3.5, 4.5, 5.5, 7.0, 8.5, 10.0]; MAXW = 9.5
def fit(bid, t): w, d, _ = FOOT[bid]; return min(t, MAXW / w, MAXW / d)
def today(i): return min(NAT[i], 6.0)
GREEN = (47, 179, 65)

def img(name, w=None): 
    im = post.finish(R, name)
    if w: im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    return im

def chips(d, x0, y0, w, hs, note=None):
    cw = w // 6
    for i, (bid, nm) in enumerate(SIX):
        x = x0 + i * cw
        C.plate(d, (x + 6, y0, x + cw - 6, y0 + 74), C.TIERS[i][1])
        C.outlined(d, (x + cw // 2, y0 + 16), "%s  %s" % (C.TIERS[i][0], nm), 15, anchor="mm")
        wd = FOOT[bid][0] * hs[i]
        cl = "  (held by the width rule; target %.1f)" % (note or hs)[i] if hs[i] < (note or hs)[i] - 0.01 else ""
        C.outlined(d, (x + cw // 2, y0 + 48), "%.1f studs tall  x%.2f" % (hs[i], hs[i] / today(i)), 17, anchor="mm")
        d.text((x + cw // 2, y0 + 90), "%.1f wide%s" % (wd, cl), font=C.f(14, True), fill=C.INK, anchor="mm")

def head(d, xy, text, tag=None, size=30):
    C.outlined(d, xy, text, size)
    if tag:
        tw = int(C.f(size).getlength(text)) + 24
        C.plate(d, (xy[0] + tw, xy[1] + 2, xy[0] + tw + 30 + int(C.f(17).getlength(tag)), xy[1] + 36), GREEN)
        C.outlined(d, (xy[0] + tw + 15, xy[1] + 8), tag, 17)

def save(im, name):
    p = os.path.join(OUT, name); im.save(p); print("wrote", p, im.size)

# ------------------------------------------------------------------------------------------------ 1a size
def b1a():
    W, RW = 2400, 1560
    im, d = C.board(W, 2330, "1a. RARER BOSSES STAND LARGER: THE SIZE LADDER",
                    "Real models (the six approved bosses, one per tier) on real base spots: 8 x 8 x 1, 10 studs centre to centre, cash pad 8 x 3. CONCEPT render, nothing is built.")
    rows = [("size_today", "TODAY", None, [today(i) for i in range(6)], None,
             "Every placed boss is scaled to at most 6 studs (Config.Carry.MAX_HEIGHT, used by Controllers/Base.showPlaced). So Rare, Epic, Legendary and Mythic all stand the SAME height on a base."),
            ("size_ladder", "LADDER 1: STEADY CLIMB", "RECOMMENDED", [fit(b, LAD[i]) for i, (b, _) in enumerate(SIX)], LAD,
             "Target height per tier 4 / 5.3 / 6.5 / 7.5 / 8.3 / 9 studs. Nothing shrinks; Mythic is 1.5x today and stays inside the style guide's 9-stud limit for a spot."),
            ("size_bold", "LADDER 2: BIG GAP", None, [fit(b, BOLD[i]) for i, (b, _) in enumerate(SIX)], BOLD,
             "Target 3.5 / 4.5 / 5.5 / 7 / 8.5 / 10 studs. More contrast, but Common, Uncommon and Rare get SMALLER than today, and a 10-stud Mythic breaks the 9-stud rule and hits the width rule more often.")]
    y = 100
    for name, title, tag, hs, tgt, txt in rows:
        head(d, (16, y), title, tag); y += 44
        y = C.para(d, (18, y), txt, 175, size=16) + 4
        r = img(name, RW); im.paste(r, (10, y)); y += r.height + 6
        chips(d, 10, y, RW, hs, tgt); y += 112
    # the fit check
    x = RW + 40
    head(d, (x, 100), "FIT CHECK: A FULL 17-SPOT BASE")
    plan = Image.open(os.path.join(R, "plot_top_new.png")).convert("RGB"); pd = ImageDraw.Draw(plan)
    def px(sx, sy): return (550 + (sx - 25) * 20, 990 - (sy - 46) * 20)
    for k, bid, tier, h, w, dp in json.load(open(os.path.join(R, "plot_footprints.json"))):
        cx, cy = {1: (5, 22), 2: (45, 22), 3: (5, 32), 4: (45, 32), 5: (5, 42), 6: (45, 42), 7: (5, 52), 8: (45, 52), 9: (5, 62), 10: (45, 62),
                  11: (5, 72), 12: (45, 72), 13: (25, 86), 14: (15, 86), 15: (35, 86), 16: (5, 86), 17: (45, 86)}[k]
        ax, ay = (w, dp) if k >= 13 else (dp, w)
        a, b = px(cx - ax / 2, cy + ay / 2), px(cx + ax / 2, cy - ay / 2)
        pd.rectangle((a[0], a[1], b[0], b[1]), outline=C.INK, width=3)
        C.outlined(pd, px(cx, cy), "%d" % k, 26, anchor="mm")
    pw = 780; plan = plan.resize((pw, int(plan.height * pw / plan.width)), Image.LANCZOS)
    im.paste(plan, (x, 150))
    ty = 150 + plan.height + 14
    C.para(d, (x, ty),
           "From above, to scale (pack/base-layout: plot 50 x 92, spots 8 x 8 on a 10-stud pitch, 2 studs between spots, cash pad 8 x 3 one stud off the spot, aisle 24 wide). "
           "All 17 spots hold the WIDEST creature of their tier at ladder 1, widest beside widest. Black boxes are the model footprints.\n"
           "THE WIDTH RULE: a placed boss is never wider or deeper than 9.5 studs, so two neighbours always keep 0.5 studs apart and nobody stands over the next spot. "
           "It bites on 6 of the 36 creatures: Ember Drake 8.3 -> 7.0 tall (wings), Tidal Kraken 9 -> 7.8, Magma Hydra 9 -> 8.7, Molten Gorilla and Nebula Ray 7.5 -> 7.2, Comet Hound 6.5 -> 6.0 (long body). "
           "They are as wide as the spot allows, so they still read big.\n"
           "RESULT: the largest (Star Golem, 9 tall, 8.8 wide) fits the spot spacing; the back row of five Mythics fits; nothing reaches the aisle or the fence. "
           "Today's widest are already 9.3 wide (Ash Bat) and 9.5 deep (Comet Hound), so the rule adds no new overlap. The 27-spot bigger base (M8b): check again when its spec gives the spot spacing.",
           78, size=16)
    save(im, "board_1a_rarity_size.png")

# ------------------------------------------------------------------------------------------------ 1b treatments
def b1b():
    W, RW = 2400, 1500
    rows = [("t_shine", "A. SHINE", None,
             "The model gets a material step by tier: Common and Uncommon matte as now, Rare and Epic glossy, Legendary and Mythic metallic. The creature keeps every colour.\n"
             "ROBLOX: one property per mesh part (Material, Reflectance, or one SurfaceAppearance per tier), set once when the boss is placed. No new instances, no per-frame work.\n"
             "PHONE COST: none worth counting, all 136 at once.\n"
             "HONEST LIMIT: it is subtle. On small cubes a sheen only shows close up (see the close-up below), and Roblox drops reflections at low graphics levels, so on a weak phone it can vanish. Not enough on its own."),
            ("shine_close", "A, CLOSE UP", None,
             "Frost Byte and Star Golem at ladder 1 size: matte (today) on the left of each pair, shine on the right. What the real materials look like in Studio at graphics level 1 to 3 is UNVERIFIED until one boss is tried there."),
            ("t_outline", "B. TIER OUTLINE", None,
             "A coloured line around the boss in its tier colour (the manager's 'different colour outlines').\n"
             "ROBLOX: a Highlight per boss. The limit is 255 Highlights per client today (the old limit was 31; a disabled one still holds a slot), and the first one on screen costs up to about 1 ms of GPU on a phone. "
             "The game already spends them: the black boss-outline experiment is budgeted to the 20 nearest bosses (Config.Perf.OUTLINE_BUDGET), plus up to 17 spot glows, the arrow and the bag flash.\n"
             "WHAT THAT MEANS: an outline can never be on all 136 placed bosses. Only the nearest 20 or so would have it, so a visitor sees outlines pop on and off as they walk. It cannot carry rarity; at most it is a close-up extra.\n"
             "LOOK: Common grey and Uncommon green nearly vanish on grass; a coloured line also fights the black outline the manager asked for on 2026-12-01 (a boss can have one or the other)."),
            ("t_pad", "C. TIER PAD THAT GLOWS", "PART OF THE RECOMMENDATION",
             "The spot's rim takes the tier colour on three sides (the aisle side stays white so the cash pad never merges with it). From Epic up the rim is Neon, so it glows.\n"
             "ROBLOX: the rim parts already exist on every spot; this is a colour and material change when a boss is placed or removed. Neon is a material, not a light.\n"
             "PHONE COST: none, all 136 at once, at any distance, even when the boss itself has dropped to its far-away block.\n"
             "This is treatment B of the M7 board (and the style guide already asks for it), with the Neon step added."),
            ("t_top", "D. TOP-TIER SHOW", "PART OF THE RECOMMENDATION",
             "Legendary keeps the 6 drifting tier cubes the style guide already gives it. Mythic gets 12, plus a ring of tier cubes turning on its rim and a few white sparkles rising. Nothing below Legendary has any effect, so it stays special.\n"
             "ROBLOX: the tier aura already runs on placed bosses (Config.BossFx). The ring is 8 anchored Neon parts turned by one tween; the sparkles one ParticleEmitter at rate 2.\n"
             "PHONE COST: small if budgeted like the aura is today: own plot always, other plots only the nearest few. A full server of Mythics must not mean 136 emitters."),
            ]
    ims = [(img(n, RW), t, tag, tx) for n, t, tag, tx in rows]
    H = 100 + sum(i[0].height + 14 for i in ims) + 10
    im, d = C.board(W, H, "1b. RARER BOSSES LOOK COOLER: FOUR TREATMENTS", "All at ladder 1 sizes, same six real bosses. Each is something Roblox does cheaply; the creature's own colours are never repainted. CONCEPT render.")
    y = 100
    for r, t, tag, tx in ims:
        im.paste(r, (10, y)); head(d, (RW + 30, y + 4), t, tag)
        C.para(d, (RW + 32, y + 52), tx, 92, size=16); y += r.height + 14
    save(im, "board_1b_rarity_treatments.png")

# ------------------------------------------------------------------------------------------------ 1c recommended
def b1c():
    W = 2400
    combo = img("combo", W)
    im, d = C.board(W, 100 + combo.height + 760, "1c. RECOMMENDED: SIZE + GLOWING TIER PAD + SHINE + TOP-TIER SHOW (+ THE M7 TIER PLATE)",
                    "The whole rarity ladder side by side, ladder 1 sizes. One feature with M7's BASE_RARITY (tier plate A + tier rim B). CONCEPT render.")
    im.paste(combo, (0, 96)); y = 96 + combo.height + 16
    head(d, (16, y), "THE SAME, AS A PHONE SEES IT FROM THE PLOT ENTRANCE (874 x 402, real pixels)"); y += 50
    for k, (nm, cap) in enumerate((("plot_phone_today", "TODAY: all capped at 6 studs, white rims"), ("plot_phone_new", "RECOMMENDED: ladder 1, tier pads, shine, top-tier show"))):
        p = img(nm, 874); x = 16 + k * (874 + 24)
        im.paste(p, (x, y)); d.rectangle((x - 2, y - 2, x + 875, y + 403), outline=C.INK, width=2)
        C.outlined(d, (x + 10, y + 10), cap, 20)
    C.para(d, (16 + 2 * 898 + 10, y),
           "A full 17-spot base, the widest creature of each tier on every spot (the fit check of board 1a). Plates are left out here: they only draw within 70 studs.\n"
           "What reads from the entrance: the coloured pads down both columns (how rich the base is) and the size of the first two or three rows. "
           "The back row is 80 studs away: its bosses are a few pixels tall whatever we do, and only the pad colour and the Mythic sparkle tell them apart. "
           "Shine does not read at this distance at all.", 62, size=16)
    y += 402 + 26
    head(d, (16, y), "WHAT EACH PART DOES, AND HOW IT JOINS M7"); y += 50
    C.para(d, (18, y),
           "SIZE (new, M8): the manager's 'more rare bosses should appear larger'. One number per tier in Config plus the 9.5-stud width rule. Replaces the flat 6-stud cap on a spot. Carry size stays 6.\n"
           "TIER PAD (M7 treatment B + Neon from Epic): the part that reads from far and costs nothing. Carries rarity for all 136 bosses.\n"
           "TIER PLATE (M7 treatment A): level, name and tier as a word, close up. Unchanged from the M7 board.\n"
           "SHINE (new, M8): the manager's 'maybe it shines'. A close-up reward for Rare and above; free; not relied on.\n"
           "TOP-TIER SHOW (the existing aura rule, plus the Mythic ring and sparkles): 'they should look cooler', kept to the two top tiers.\n"
           "NOT RECOMMENDED AS THE CARRIER: the tier outline (board 1b, B): a Highlight cannot be on every placed boss. If the manager wants it anyway: Legendary and Mythic on your own plot only.\n"
           "ONE FEATURE OR TWO: recommended ONE. M7's open pick (A + B) and this are the same question, 'how does a base show rarity'. Approve plate + pad now and they ship with M7 under the flag BASE_RARITY; "
           "size, shine and the Mythic show follow in M8 under the same flag. Nothing built for M7 is thrown away.",
           230, size=17)
    save(im, "board_1c_rarity_recommended.png")

# ------------------------------------------------------------------------------------------------ 2 star
def b2():
    W = 2400
    pads, rings = img("star_pads", 1190), img("star_rings", 1190)
    im, d = C.board(W, 100 + pads.height + 70 + 640 + 250, "2. STAR BOSSES: THREE LOOKS (variant = \"star\", double income)",
                    "The real Bit Shark (Rare), normal on the left, then A, B, C. Left: on base spots (ladder 1 size, Rare tier pad). Right: in a zone fight ring at full size. CONCEPT render.")
    y = 96
    im.paste(pads, (4, y)); im.paste(rings, (1206, y)); y += pads.height + 8
    for k, t in enumerate(("NORMAL", "A. STAR CROWN", "B. GOLD CAST", "C. STAR SPOT")):
        C.outlined(d, (60 + k * 290, y), t, 20); C.outlined(d, (1260 + k * 290, y), t, 20)
    y += 50
    txt = [("NORMAL", None, "Today's Bit Shark."),
           ("A. STAR CROWN", "RECOMMENDED", "Three voxel stars turn slowly over its head: one big, two small, star yellow, Neon. The model is untouched. Works carried, placed, fought and as a far-away block. Roblox: 3 small parts on one tween; costs almost nothing."),
           ("B. GOLD CAST", None, "The whole creature recoloured to gold, glossy; eyes, mouth and teeth kept. The strongest 'shiny' read. Roblox: a second gold copy of the boss atlas (no extra triangles). But it hides the creature's colours, and the Titan is already a yellow-tinted boss: the two would be confused."),
           ("C. STAR SPOT", None, "The boss is unchanged; its spot (or its fight ring) turns star yellow with a white star inlaid, and small stars rise around it. Roblox: a colour swap plus one emitter. Weak point: carried on a head it has no pad, so the star look is lost exactly when others see it.")]
    for k, (t, tag, tx) in enumerate(txt):
        x = 10 + k * 598
        c = img("star_close_" + "NABC"[k], 560); im.paste(c, (x, y))
        head(d, (x, y + c.height + 8), t, tag, size=24)
        C.para(d, (x + 2, y + c.height + 46), tx, 58, size=16)
    y += 608 + 46 + 150
    C.para(d, (16, y),
           "WHY IT READS AS DIFFERENT FROM RARITY: rarity speaks in the six tier colours, on the pad, the plate and the size. A star boss speaks in ONE colour (star yellow) and ONE shape (the star), above or around the creature, and it never changes size. "
           "A Star Rare is still on a blue pad at Rare size, with stars over it. On the name plate: a small star before the name (the gui-designer's, with the M7 plate).\n"
           "WATCH: the gold Rebirth star on the plot's name board is 'the only place the gold Rebirth star is used' (style guide). These stars are star yellow #FFE36E, not shop gold, and chunkier; the manager says if that is different enough. "
           "Star Golem already wears star cubes: on it the crown sits above the halo.", 235, size=17)
    save(im, "board_2_star_bosses.png")

# ------------------------------------------------------------------------------------------------ 3 fusion
def b3():
    W = 2400
    cs = [("fusion_a", "A. THE BIG SQUEEZE", "RECOMMENDED",
           "A giant boxing glove on a blue gantry. Set a boss on each of pads 1, 2, 3, hit the red button: the belt carries them onto the anvil, the glove slams down three times (huss, huss, huss), and the fused boss rolls out to the gold OUT spot to be carried home. "
           "It is the game's own verb, a punch, and the tallest landmark in the hub (22 studs), so a new player sees it from every plot. Footprint about 50 x 14."),
          ("fusion_b", "B. THE FUSION RING", None,
           "A small boxing ring. Three corners take a boss each; the bell rings, the three leap to the middle and the fused boss lands in a column of light. Reads as 'boxing' at once and needs the least machinery. "
           "Weak point: in and out share one platform, so 'three in, one out' is less clear, and the Huss Boxing Ring planned for Update 1 would be a second ring in the same hub. Footprint about 20 x 20."),
          ("fusion_c", "C. THE BOSS MIXER", None,
           "A glass tank on a blue base: three numbered doors in the front, a lever, cubes of the three bosses spinning in the tank, a chute to the gold OUT spot. The clearest 'machine' and the clearest flow (doors in, chute out). "
           "Weak point: nothing about it says punching, and the see-through tank is the most expensive part on a phone. Footprint about 34 x 14.")]
    ims = [img(n, 780) for n, _, _, _ in cs]
    im, d = C.board(W, 100 + ims[0].height + 350, "3. THE FUSION MACHINE: THREE CONCEPTS (in the hub, by the wall)",
                    "\"maybe there should be a fusion machine? and players carry their bosses in there\". Stud parts in the game's palette; a player carrying a Chomp Frog for scale. 3 in, 1 out. CONCEPT render.")
    for k, (n, t, tag, tx) in enumerate(cs):
        x = 10 + k * 798
        im.paste(ims[k], (x, 96)); head(d, (x + 4, 96 + ims[k].height + 10), t, tag, size=26)
        C.para(d, (x + 6, 96 + ims[k].height + 52), tx, 80, size=16)
    C.para(d, (16, 96 + ims[0].height + 250),
           "NOT DECIDED HERE (the fusion spec is not written): what three bosses make (the bigger frog is only a stand-in), whether the three must match, where in the hub it stands (the tech-lead picks the site with the M8b keep-out list), "
           "and whether the result is carried home or delivered to the crate. All three are built from plain stud parts plus one glove or tank mesh; all three keep the result on a normal 8 x 8 spot so the existing carry works.", 235, size=17)
    save(im, "board_3_fusion_machine.png")

# ------------------------------------------------------------------------------------------------ 4 bags
def b4():
    W = 2400
    r = img("bags_upgrades", W)
    im, d = C.board(W, 100 + r.height + 250, "4. BAG UPGRADES: WHAT AN UPGRADED BAG COULD LOOK LIKE (EXAMPLES; THE SPEC IS NOT WRITTEN)",
                    "Today's Starter Bag (left four) and Lava Bag (right four) as built, each followed by three upgrade steps. CONCEPT render.")
    im.paste(r, (0, 96)); y = 96 + r.height + 12
    for k, t in enumerate(("TODAY", "+1 BRONZE", "+2 STEEL", "+3 GOLD")):
        for g in (0, 1): C.outlined(d, (230 + g * 1010 + k * 240, y), t, 20)
    C.para(d, (16, y + 50),
           "ONE RULE FOR EVERY BAG: the bag keeps its tier look (colours, shape, red band), and the upgrade is worn on top of it, so tier and upgrade never get confused. "
           "+1 two bronze bands on the red band's edges. +2 steel bands, corner straps and end caps. +3 gold bands, a crown on the cap and a Neon star on the front.\n"
           "Example milestones only, for the picture: +1 at 100 perfect bursts on that bag, +2 at 500, +3 at 2,000. The real milestones, what an upgrade gives, and whether there are three steps are the game-designer's spec (m8-bag-upgrades-spec.md).\n"
           "Roblox: 2 to 14 extra stud parts on a bag that has about 12; eight bags a server. No cost worth counting. Bag 7 (pick still open) takes the same bands.", 235, size=17)
    save(im, "board_4_bag_upgrades.png")

if __name__ == "__main__":
    what = sys.argv[1:] or ["1a", "1b", "1c", "2", "3", "4"]
    for k, fn in (("1a", b1a), ("1b", b1b), ("1c", b1c), ("2", b2), ("3", b3), ("4", b4)):
        if k in what: fn()
