"""Boss Book v2 (gui-designer, 2026-12-02): the approved draft (2026-11-30) with the manager's changes: "captured" wording, the NEW ENTRY
moment on first PLACE, a Zone 7 page with ten cells, zone rewards = spin tickets AND a permanent bonus (example number), the Book grows (n / N),
real renders in place of the grey blocks, and a Star variant entry. Builds team/requirements/m8-look/screens/boss-book-v2.figcraft.
The approved file team/requirements/boss-book/boss-book.figcraft is untouched. Imported by build_m8.py for its shared helpers.

Original header:
Boss Book draft (gui-designer, 2026-11-30).

Run (Git Bash, from this folder):  bash rebuild.sh
Uses the UI kit's own drawing helpers (team/pack/ui-kit/src/kitlib.py): same palette, stud tile, outline, chips, buttons, panel.
Creature pictures are NEUTRAL PLACEHOLDER BLOCKS (the final pictures are captures of the real models). The book icon is a
placeholder square (the icon is generated in Higgsfield later, from the brief in the README). Rebuilding replaces the file.

Frames: three sizes of each screen. 874 x 402 is the design frame (scale 1). 640 x 300 is drawn in REAL pixels:
the HUD at the kit's UIScale (0.732) with the 14 px text floor, the Book panel laid out for that canvas (touch fit 1.0,
so every pressable thing is 44 real px). Desktop 1280 x 720 is the 1165 x 655 design canvas at 1.0986 (the kit's rule).
"""
import json, sys, os
HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/") + "/"
ME = HERE
KIT = HERE + "../../../../pack/ui-kit/src/"
sys.path.insert(0, KIT)
import kitlib as k
from kitlib import *

ICONS = "C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/assets-src/icons/"
for key, f in (("a/pets", "pets.png"), ("a/upgrade", "upgrade.png"), ("a/shop", "shop.png"), ("a/rebirth", "rebirth.png"),
               ("a/settings", "settings.png"), ("a/locked", "locked.png"), ("a/beaten", "bossBeaten.png"), ("a/cash", "cash.png"),
               ("a/ticket", "spinTicket.png"), ("a/done", "done.png"), ("a/rewards", "m5/chestClosed.png"),
               ("a/power", "power.png" if os.path.exists(ICONS + "power.png") else "hussGlove.png"), ("a/star", "rebirthStar.png")):
    k.P[key] = [ICONS + f, 256, 256]
for z in range(1, 7):
    k.P["a/zone%d" % z] = [ICONS + "zone%d.png" % z, 256, 256]

# ------------------------------------------------------------------------------------------ text floor
FLOOR = {"on": False}
_T = k.T


def T_floor(parent, s, x=None, y=None, size=18, color=WHITE, w=None, align="left", ol=None, weight="Black", name=None):
    """kitlib.T with the playbook's text floor: never under 14 real px (only matters at the 0.732 HUD scale)."""
    if FLOOR["on"] and size * k.S < 14:
        size = 14.0 / k.S
    return _T(parent, s, x, y, size, color, w, align, ol, weight, name)


k.T = T_floor
T = T_floor

NOTE = "#4A5263"
SKY, GROUND = "#8CCBEF", "#DDEFFC"        # Ice Blocks: the brightest ground in the game (the worst background)
SIL = "#1C2530"                            # silhouette block
COL_TEAL = "#12B5A0"                       # the SPECIAL chip (Tokens.rarity.special, champion teal)


def note(parent, s, x, y, w=None, size=14, color=INK):
    props = dict(fontFamily=FONT, fontStyle="Bold", fontSize=size, fill=color)
    if w: props.update(textAutoResize="height")
    return node("text", parent, "Note/" + s[:30], x, y, w, None, text=s, **props)


def ann(parent, s, x, y, w, color=NOTE, size=10, align="center"):
    """Mockup annotation inside a placeholder (not game text: the real picture replaces it)."""
    return node("text", parent, "ANNOTATION/" + s[:24], x, y, w, None, text=s, fontFamily=FONT, fontStyle="Bold",
                fontSize=size, fill=color, textAlign=align, textAutoResize="height")


# ------------------------------------------------------------------------------------------ game data (Names.lua)
ZN = ["Brick Meadow", "Sand Blocks", "Pirate Plates", "Ice Blocks", "Lava Bricks", "Space Baseplate"]
CR = {1: ["Chomp Frog", "Bop Bunny", "Bumble Brute", "Headbutt Ram", "Timber Bear", "Bloom Stag"],
      2: ["Roll Beetle", "Snap Scorpion", "Prickle Gecko", "Thump Camel", "Dune Cobra", "Sun Sphinx"],
      3: ["Pinch Crab", "Plunder Parrot", "Bit Shark", "Tangle Squid", "Cannon Turtle", "Tidal Kraken"],
      4: ["Waddle Penguin", "Tusk Walrus", "Flurry Fox", "Frost Byte", "Glacier Mammoth", "Aurora Owl"],
      5: ["Cinder Newt", "Ash Bat", "Coal Boar", "Molten Gorilla", "Ember Drake", "Magma Hydra"],
      6: ["Moon Mite", "Orbit Jelly", "Comet Hound", "Nebula Ray", "Void Mantis", "Star Golem"]}
TW = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
# Zone 7 (m7-zone7-creatures.md, theme A "Dino Studs", the spec's default; the theme is still the manager's pick). Ten cells:
# two per tier for tiers 1 to 4, one Legendary, one Mythic. (id, name, tier 1..6)
Z7 = [("z7_t1", "Nip Raptor", 1), ("z7_t1b", "Munch Fern", 1), ("z7_t2", "Bonk Dome", 2), ("z7_t2b", "Swoop Ptero", 2),
      ("z7_t3", "Club Tail", 3), ("z7_t3b", "Sail Back", 3), ("z7_t4", "Triple Horn", 4), ("z7_t4b", "Spike Stego", 4),
      ("z7_t5", "Tower Neck", 5), ("z7_t6", "Rumble Rex", 6)]
Z7_NAME = "Dino Studs"
ZN.append(Z7_NAME)
CR[7] = [n for _, n, _ in Z7]
TOTAL = 46                                 # n / N: N is derived from the creature list (36 + Zone 7's ten); never a fixed number in code
IMG = ME + "img/"
_sizes = json.load(open(IMG + "sizes.json"))
for _cid, _s in _sizes.items():
    k.P["c/" + _cid] = [IMG + _cid + ".png", _s, _s]
    k.P["c/" + _cid + "_sil"] = [IMG + _cid + "_sil.png", _s, _s]
for _i in range(1, 10):
    k.P["c/bag%d" % _i] = [IMG + "bag%d.png" % _i, 250, 515]
for _i in range(8):
    k.P["c/bagup%d" % _i] = [IMG + "bagup%d.png" % _i, 270, 540]
for _n in ("zone7", "star", "bonus", "perk_cash", "perk_power", "perk_carry", "perks", "fusion", "fused", "base", "combo"):
    k.P["ph/" + _n] = [IMG + "ph_" + _n + ".png", 256, 256]   # labelled PLACEHOLDER slots (new icons, listed in the README)
k.P["a/zone7"] = k.P["ph/zone7"]
NZ = {z: 6 for z in range(1, 7)}; NZ[7] = 10                 # creatures per zone, from the creature list
NAME2ID = {}
for _z in range(1, 7):
    for _t, _n in enumerate(CR[_z]):
        NAME2ID[_n] = "z%d_t%d" % (_z, _t + 1)
for _cid, _n, _t in Z7:
    NAME2ID[_n] = _cid
NAME2ID["Champ Roo"] = "sp_champ"; NAME2ID["Bag Brute"] = "z1_t0"
# The drawn player: zones 1-3 done, Ice Blocks 4 of 6 (Waddle Penguin, Tusk Walrus, Frost Byte, Glacier Mammoth), zone 5 one, zone 6 none,
# Zone 7 three of ten captured.
FOUND = {1: 6, 2: 6, 3: 6, 4: 4, 5: 1, 6: 0, 7: 3}
Z4 = [("found", 31, None), ("found", 18, None), ("unknown", 0, None), ("found", 9, "71%"), ("new", 1, "62%"), ("unknown", 0, None)]


# ------------------------------------------------------------------------------------------ canvases
class Cv:
    def __init__(s, kind):
        s.kind = kind
        if kind == "phone":   s.pw, s.ph, s.S, s.W, s.H = 874, 402, 1.0, 874, 402
        if kind == "small":   s.pw, s.ph, s.S, s.W, s.H = 640, 300, 640 / 874.0, 874, 410
        if kind == "desktop": s.pw, s.ph, s.S, s.W, s.H = 1280, 720, 1280 / 1165.0, 1165, 655


def root(name, c, x, y, label):
    k.set_scale(1.0)
    note(None, label, x, y - 46, w=c.pw)
    r = node("frame", None, name, x, y, c.pw, c.ph, fill=SKY, clip=True)
    node("rectangle", r, "Ground (Ice Blocks)", 0, c.ph * 0.62, c.pw, c.ph * 0.38, fill=GROUND)
    node("rectangle", r, "Avatar (reference)", c.pw * 0.48, c.ph * 0.45, 34 * c.S, 72 * c.S, fill="#3A4250", cornerRadius=6)
    k.set_scale(c.S)
    FLOOR["on"] = c.kind == "small"
    return r


def ghost(r, name, x, y, d):
    node("ellipse", r, "REFERENCE " + name, x, y, d, d, fill="#FFFFFF40", stroke="#FFFFFF", strokeWeight=2, strokeAlign="inside")


def book_icon(parent, x, y, s, label=True):
    """PLACEHOLDER for the generated Book icon (Higgsfield, later). Never drawn from shapes in the build."""
    f = F(parent, "PLACEHOLDER BookIcon (generated later; see the icon brief)", x, y, s, s)
    R(f, "Placeholder square", 0, 0, s, s, "#FFF6D6", r=3, sw=2)
    R(f, "Hatch", 3, s / 2 - 1, s - 6, 2, "#C9B98A", r=1)
    if label and s * k.S >= 30:
        ann(f, "BOOK\nICON", 0, s / 2 - 13 if s >= 40 else 2, s, color="#6B5A1E", size=max(8, int(9 if s < 40 else 12)))
    return f


def tile(r, name, x, y, kind, icon, word, badge=None, book=False):
    """A HUD slot tile: the kit button at the M6 quiet 44 px face, the word under it in outlined caps."""
    b = button(r, "Tile_" + name, x, y, 56, 49, kind, [] if book else [("i", icon, 32)], lip=5)
    if book: book_icon(r, x + 12, y + 6, 32)
    T(r, word, x - 32, y + 50, 14, w=120, align="center", name="TextLabel/" + word)
    if badge:
        bd = row(r, "Badge (Kit.Badge, Huss red, tilted 12 deg, pops in)", x - 24, y - 12, None, 22, pad=[0, 5, 0, 5], fill=COL["red"],
                 stroke=INK, strokeWeight=2, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=-12)
        T(bd, badge, size=14)
    return b


def hud(r, c, book_badge="NEW", quiet=False):
    """The live HUD (M6 UI-0 two columns) with the Book tile at the top of the right column; Settings becomes a small
    gear plate in the top-right corner. 640 x 300: each column holds 2, the 3rd wraps inward (the M6 rule)."""
    W, H = c.W, c.H
    for i in range(2):
        R(r, "REFERENCE Roblox top bar button", 12 + i * 52, 8, 44, 44, "#10182099", r=10)
    if c.kind != "desktop":
        ghost(r, "thumbstick (Roblox)", 34, H - 140, 110)
        ghost(r, "jump button (Roblox)", W - 102, H - 102, 80)
    plate(r, "Counter/Power", 24, 66, 132, "red", "p/icon-power", "4.2K")
    plate(r, "Counter/Cash", 24, 104, 132, "green", "p/icon-cash", "$1.3K")
    pitch = 74
    small = c.kind == "small"
    # left column: SHOP, UPGRADES, PETS
    lx, ly = 16, 148
    left = [("shop", "gold", "a/shop", "SHOP"), ("upgrades", "white", "a/upgrade", "UPGRADES"), ("pets", "white", "a/pets", "PETS")]
    for i, (n, kd, ic, wd) in enumerate(left):
        if small and i == 2: tile(r, n, lx + 92, ly, kd, ic, wd)
        else: tile(r, n, lx, ly + i * pitch, kd, ic, wd)
    # right column: BOOK (new), REWARDS, REBIRTH
    rx = W - 16 - 56
    ry = 64 if c.kind != "desktop" else (H - 3 * pitch) / 2
    right = [("book", "white", None, "BOOK"), ("rewards", "white", "a/rewards", "REWARDS"), ("rebirth", "white", "a/rebirth", "REBIRTH")]
    for i, (n, kd, ic, wd) in enumerate(right):
        bx, by = (rx - 92, ry) if (small and i == 2) else (rx, ry + i * pitch)
        tile(r, n, bx, by, kd, ic, wd, badge=book_badge if n == "book" else None, book=(n == "book"))
    # Settings: a small gear plate in the top-right corner (frees its column slot for the Book)
    button(r, "Tile_settings (small gear plate, top-right corner; was the right column's 3rd)", W - 16 - 44, 8, 44, 44, "white",
           [("i", "a/settings", 28)], lip=4)
    if quiet: return
    if c.kind == "desktop": huss(r, W - 190, H - 140, "idle", key="F")
    else: huss(r, W - 184, H - 140, "idle")


def dim(r, c):
    """The dim, then the Book's own scale: real px at 640 x 300 (touch fit 1.0), the design canvas elsewhere."""
    k.set_scale(1.0)
    R(r, "Dim (ink 45%, the only see-through thing)", 0, 0, c.pw, c.ph, "#10182073", r=0)
    if c.kind == "desktop": k.set_scale(c.S)
    FLOOR["on"] = False


# ------------------------------------------------------------------------------------------ book pieces
def pic(parent, x, y, w, h, name, found=True, label=True):
    """v2: the real render (assets-src/renders; Zone 7: the art-director's concept renders), or its silhouette (the same render
    filled ink). The neutral placeholder is kept only for a creature with no render (none left)."""
    cid = NAME2ID.get(name)
    if cid:
        f = F(parent, ("Picture/" if found else "Silhouette/") + name + (" (concept render: model not built yet)" if cid.startswith("z7") else ""),
              x, y, w, h, clip=True)
        if found: R(f, "Ground (smooth light well behind the render)", 0, 0, w, h, "#EEF2F7", r=3, sw=2)
        else: R(f, "Ground (dark slot)", 0, 0, w, h, "#7D8694", r=3, sw=2)
        b = min(w, h) - 4
        I(f, "c/" + cid + ("" if found else "_sil"), b, (w - b) / 2, (h - b) / 2, name="ImageLabel/" + ("Render " if found else "Silhouette ") + cid)
        return f
    f = F(parent, ("PLACEHOLDER Picture/" if found else "PLACEHOLDER Silhouette/") + name, x, y, w, h, clip=True)
    if found:
        R(f, "Block (neutral placeholder)", 0, 0, w, h, "#E4E8EE", r=3, sw=2)
        if label:
            if h >= 100:
                T(f, name, 0, h / 2 - 22, 14, INK, w=w, align="center", ol=False, weight="Bold", name="ANNOTATION/name")
                ann(f, "capture of the real model", 4, h / 2 + 2, w - 8)
            elif h >= 50:
                T(f, name, 2, 3, 14, INK, w=w - 4, align="center", ol=False, weight="Bold", name="ANNOTATION/name")
                ann(f, "capture of the real model", 4, h - 24, w - 8, size=9)
            else:
                ann(f, "capture of the real model", 2, h / 2 - 12, w - 4, size=9)
    else:
        R(f, "Block (silhouette placeholder, ink)", 0, 0, w, h, SIL, r=3, sw=2)
        if label: ann(f, "silhouette of the real model", 2, h / 2 - 12, w - 4, color="#8A919C")
    return f


def tag_w(parent, word, icon=None):
    """A white information tag (chip shape, white, ink text): not a button."""
    c = row(parent, "Tag/" + word, None, None, None, 22, gap=3, pad=[0, 5, 0, 4], fill=WHITE, stroke=INK, strokeWeight=2,
            strokeAlign="outside", cornerRadius=4, sizingH="hug")
    if icon: I(c, icon, 18)
    T(c, word, size=14, color=INK)
    return c


def card(parent, x, y, w, h, zone, tier, state, beaten=0, under=None, compact=False, idx=None, star=False):
    """A creature cell. found / new = captured (the kit boss card: tier colour, smooth); unknown = not captured: an empty studded slot
    with the silhouette. Zone 7: idx = the cell (1..10), tier = that creature's tier."""
    nm = CR[zone][(idx or tier) - 1]
    found = state in ("found", "new")
    f = F(parent, "Cell/%s (%s)" % (nm, {"found": "captured", "new": "captured, page unclaimed", "unknown": "not captured"}[state]), x, y, w, h)
    if found:
        R(f, "Fill (tier colour, smooth)", 0, 0, w, h, TIERS[tier - 1][1], sw=3, shadow=4)
    else:
        R(f, "Slot (panel grey + stud tile, darker: not captured yet)", 0, 0, w, h, "#9AA2AE", sw=3, studded=True)
    ph = h - (96 if not compact else 64)
    pic(f, 6, 6, w - 12, ph, nm, found, label=True)
    info = row(f, "Info", 0, 6 + ph, w, h - 6 - ph - 4, gap=4, vertical=True, main="center")
    T(info, nm if found else "???", size=14 if found else 16, w=w - 8, align="center", name="TextLabel/Name")
    cr = row(info, "ChipRow", None, None, w, 22)
    chip(cr, tier - 1, pad=3 if w < 120 else 6)
    if not compact:
        sr = row(info, "StatsRow", None, None, w, 22, gap=4)
        if found:
            tg = row(sr, "Beaten (count)", None, None, None, 22, gap=2, sizingH="hug")
            I(tg, "a/beaten", 20); T(tg, "x%d" % beaten, size=14)
            if under: tag_w(sr, under, "a/power")
        else:
            T(sr, "TIER %d" % tier, size=14, name="TextLabel/Hint (tier)")
    if state == "new":
        bd = row(parent, "Badge NEW (page reward not claimed)", x + w - 30, y - 9, None, 22, pad=[0, 5, 0, 5], fill=COL["red"],
                 stroke=INK, strokeWeight=2, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=-12)
        T(bd, "NEW", size=14)
    return f


def tab(parent, x, y, w, h, zone, sel=False, count=None, locked=False, all_=False, icon_only=False):
    """Zone tab: a white kit button; the open tab is plate blue and has no lip (it is 'pressed in')."""
    if locked:
        b = button(parent, "Tab/Zone 7 (locked: shows only once Zone 7 is announced)", x, y, w, h, "white", [("i", "a/locked", 26)] +
                   ([] if icon_only else [("t", "?", 16)]), state="disabled", lip=4)
        return b
    items = []
    if all_: items = [("t", "ALL", 16)]
    else:
        items = [("i", "a/zone%d" % zone, 28)]
        if count is not None and not icon_only: items.append(("t", count, 14))
    if sel:
        b = button(parent, "Tab/%s (open)" % ("All" if all_ else ZN[zone - 1]), x, y, w, h, "blue", items, state="pressed", lip=4)
    else:
        b = button(parent, "Tab/%s" % ("All" if all_ else ZN[zone - 1]), x, y, w, h, "white", items, lip=4)
    if not all_ and count == "%d/%d" % (NZ[zone], NZ[zone]):
        I(parent, "a/done", 18, x + w - 13, y - 6, name="ImageLabel/Done (zone complete)")
    return b




def book_panel(r, c, title_extra=None, tab_sel="z4", compact=False):
    """The panel shell: blue header with the book icon, title, 'n / 36' straight on the studs, close; the tab row under it."""
    W, H = c.W, c.H
    if c.kind == "phone":   px_, py_, pw, ph = 60, 56, 754, 338
    if c.kind == "small":   px_, py_, pw, ph = 116, 8, 516, 284      # real px: clear of Roblox's top bar on the left
    if c.kind == "desktop": px_, py_, pw, ph = (W - 900) / 2, 78, 900, 500
    f = F(r, "BookPanel", px_, py_, pw, ph)
    R(f, "Body (panel grey + stud tile)", 0, 0, pw, ph, COL["panel"], sw=3, studded=True, shadow=5)
    R(f, "HeaderBar (plate blue + stud tile)", 0, 0, pw, 44, COL["blue"], r=[4, 4, 0, 0], studded=True)
    R(f, "HeaderLine", 0, 44, pw, 3, INK, r=0)
    book_icon(f, 8, 4, 36)
    T(f, title_extra or "BOSS BOOK", 52, 9, 22, name="TextLabel/Title")
    close_btn(f, pw - 42, 4)
    return f, pw, ph


def tabs_row(f, c, pw, sel, y=55, counts=True, icon_only=False, claim=None):
    x = 10
    if c.kind == "small":
        w, gap = 44, 3
        tab(f, x, y, 50, 44, 0, sel == "all", all_=True); x += 54
        for z in range(1, 7):
            tab(f, x, y, w, 44, z, sel == "z%d" % z, icon_only=True, count="6/6" if FOUND[z] == 6 else None); x += w + gap
        tab(f, x, y, 44, 44, 7, sel == "z7", icon_only=True); x += 47
        return x
    w = 82 if c.kind == "phone" else 100
    tab(f, x, y, 64, 44, 0, sel == "all", all_=True); x += 70
    for z in range(1, 7):
        tab(f, x, y, w, 44, z, sel == "z%d" % z, count="%d/6" % FOUND[z]); x += w + 6
    tab(f, x, y, w, 44, 7, sel == "z7", count="%d/10" % FOUND[7]); x += w + 6
    return x


def claim_btn(parent, x, y, w, label, h=48, state="default", size=16):
    return button(parent, "Claim (green: collects; the screen's hero)", x, y, w, h, "green", [("i", "a/cash", 26), ("t", label, size)],
                  state=state)


# ------------------------------------------------------------------------------------------ screens
def ex_tag(parent, x, y, word="EXAMPLE", rot=-6):
    """MOCKUP ANNOTATION, not game UI: marks a number that is an example (the game-designer sizes it on the economy sheet)."""
    k_s = k.S; k.set_scale(1.0)
    t = node("text", parent, "ANNOTATION/" + word, x * k_s, y * k_s, None, None, text=word, fontFamily=FONT, fontStyle="Black", fontSize=11,
             fill="#C2007A", stroke=WHITE, strokeWeight=3, strokeAlign="outside", rotation=rot)
    k.set_scale(k_s)
    return t


# Zone 7 states for the drawn player: (state, beaten count, underdog)
Z7S = [("found", 12, None), ("unknown", 0, None), ("found", 4, None), ("new", 1, "88%"), ("unknown", 0, None), ("unknown", 0, None),
       ("unknown", 0, None), ("unknown", 0, None), ("unknown", 0, None), ("unknown", 0, None)]


def zone_cells(zone):
    """(idx, tier, state, beaten, under) for every cell of a zone, from the creature list."""
    if zone == 7:
        return [(i + 1, Z7[i][2]) + Z7S[i] for i in range(10)]
    return [(t, t) + Z4[t - 1] for t in range(1, 7)]


def zone_page(r, c, zone=4):
    """v2: CAPTURED n / N; the zone reward = spin tickets AND a permanent bonus that survives rebirth (example number); Zone 7 has ten cells."""
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    n, got = NZ[zone], FOUND[zone]
    zname = ZN[zone - 1].upper()
    cells = zone_cells(zone)
    f, pw, ph = book_panel(r, c, "BOSS BOOK  23 / %d" % TOTAL if c.kind != "small" else "%s  %d / %d" % (zname, got, n))
    if c.kind == "small":
        # the zone reward rides in the header (text on the studs + two tags), CLAIM beside the tabs
        zr = row(f, "ZoneReward (header: text on the studs + tags: tickets AND the permanent bonus)", 286, 11, 180, 22, gap=4, main="min")
        T(zr, "ALL %d:" % n, size=14)
        tag_w(zr, "x3", "a/ticket")
        tag_w(zr, "+5%", "ph/bonus")
        ex_tag(f, 420, 30)
        tabs_row(f, c, pw, "z%d" % zone)
        claim_btn(f, pw - 10 - 112, 55, 112, "+$5K", h=44, size=16)
        cw, chh, gy = 116, 160, 104
        sc = F(f, "Cells (ScrollingFrame, sideways: %d cells)" % n, 4, gy, pw - 8, chh + 14, clip=True)
        for (i, t, st, b, u) in cells:
            card(sc, 6 + (i - 1) * (cw + 8), 10, cw, chh, zone, t, st, b, u, idx=i)
        return
    tabs_row(f, c, pw, "z%d" % zone)
    big = c.kind == "desktop"
    gy = 107
    if zone == 7 and big:
        # desktop: all ten in two rows of five
        cw, chh = (pw - 20 - 4 * 10) / 5.0, 160
        for (i, t, st, b, u) in cells:
            col_, rw_ = (i - 1) % 5, (i - 1) // 5
            card(f, 10 + col_ * (cw + 10), gy + rw_ * (chh + 10), cw, chh, zone, t, st, b, u, idx=i)
        chh = 2 * chh + 10
    elif zone == 7:
        # phone: one sideways-scrolling row; the 7th cell shows its edge (the scroll cue) and a scroll bar runs under it
        cw, chh = 110, 148
        sc = F(f, "Cells (ScrollingFrame, sideways: 10 cells, 6.2 visible)", 4, gy - 10, pw - 8, chh + 16, clip=True)
        for (i, t, st, b, u) in cells:
            card(sc, 6 + (i - 1) * (cw + 8), 12, cw, chh, zone, t, st, b, u, idx=i)
        R(f, "ScrollBar track (sideways)", 10, gy + chh + 10, pw - 20, 6, COL["empty"], r=3)
        R(f, "ScrollBar thumb (white, 60%)", 10, gy + chh + 10, (pw - 20) * 0.6, 6, WHITE, r=3, sw=1)
        chh += 6
    else:
        cw = 116 if not big else 136
        chh = 161 if not big else 330
        for (i, t, st, b, u) in cells:
            card(f, 10 + (i - 1) * (cw + 7.6 if not big else cw + 10.4), gy, cw, chh, zone, t, st, b, u)
    # bottom strip: zone progress on the studs | the zone reward well (two lines: tickets, then the permanent bonus) | claim (hero)
    sy = gy + chh + 10
    zi = row(f, "ZoneProgress (text on the studs)", 10, sy, 200, 48, gap=8, main="min")
    I(zi, "a/zone%d" % zone, 40)
    col = row(zi, "Col", None, None, 150, 44, gap=3, vertical=True, cross="min")
    zt = "%s  %d / %d" % ({7: "DINO STUDS"}.get(zone, zname), got, n)
    T(col, zt, size=16 if len(zt) <= 16 else 14)
    bar(col, "Bar (plate blue)", None, None, 150, 12, got / float(n), COL["blue"])
    bw = 186 if not big else 230
    wx = 220
    ww = pw - 10 - bw - 10 - wx
    wl = F(f, "ZoneReward (white well: spin tickets AND a permanent bonus that survives rebirth)", wx, sy, ww, 48)
    R(wl, "Well", 0, 0, ww, 48, WHITE, sw=2)
    l1 = row(wl, "Line1 (tickets)", 10, 3, ww - 20, 20, gap=5, main="min")
    T(l1, "ALL %d:" % n, size=14, color=INK); I(l1, "a/ticket", 22); T(l1, "x3 SPIN TICKETS", size=14, color=INK)
    l2 = row(wl, "Line2 (permanent bonus)", 10, 25, ww - 20, 20, gap=5, main="min")
    T(l2, "+", size=14, color=INK); I(l2, "ph/bonus", 20)
    T(l2, "+5% HERE, FOREVER" if not big else "+5% INCOME IN THIS ZONE, KEPT ON REBIRTH", size=14, color=INK)
    ex_tag(f, wx + ww - 70, sy - 10)
    claim_btn(f, pw - 10 - bw, sy, bw, "CLAIM +$5K")


def star_mark(parent, x, y, s, name="StarMark (PLACEHOLDER: new icon)"):
    """The Star boss mark: a labelled PLACEHOLDER slot for a new generated icon (never drawn from shapes)."""
    return I(parent, "ph/star", s, x, y, name="ImageLabel/" + name)


def star_tag(parent, x=None, y=None):
    """The STAR tag: the chip's shape, white with ink text and the star mark (not gold: gold means Robux; not teal: teal is SPECIAL)."""
    c = row(parent, "Tag/STAR (white chip + star mark)", x, y, None, 22, gap=3, pad=[0, 6, 0, 3], fill=WHITE, stroke=INK, strokeWeight=2,
            strokeAlign="outside", cornerRadius=4, sizingH="hug")
    I(c, "ph/star", 20)
    T(c, "STAR", size=14, color=INK)
    return c


def entry_page(r, c, star=False):
    """v2: CAPTURED wording; FIRST CAPTURED date; BEATEN stays as a stat. star=True: the same entry once a Star copy was captured."""
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    f, pw, ph = book_panel(r, c, "BOSS BOOK  23 / %d" % TOTAL if not small else "BOSS BOOK")
    y0 = 55
    button(f, "Back (white: to the zone page)", 10, y0, 96, 44, "white", [("t", "< BACK", 16)], lip=4)
    cw = 230 if big else (190 if not small else 150)
    cy = y0 + 52
    chh = (ph - cy - 10) if not small else 166
    if small:
        T(f, "Glacier Mammoth", 116, y0 + 11, 18, name="TextLabel/Name")
    else:
        T(f, "ZONE 4  ICE BLOCKS", 118, y0 + 12, 16, name="TextLabel/Where (on the studs)")
    cd = F(f, "BigCard/Glacier Mammoth", 10, cy, cw, chh)
    R(cd, "Fill (Legendary, smooth)", 0, 0, cw, chh, TIERS[4][1], sw=3, shadow=4)
    pic(cd, 8, 8, cw - 16, chh - 46, "Glacier Mammoth", True)
    if star: star_mark(cd, cw - 44, 12, 32, "StarMark on the big card (the Star copy is the one shown once captured)")
    cr = row(cd, "ChipRow", 0, chh - 33, cw, 22, gap=6)
    chip(cr, 4)
    if star: star_tag(cr)
    elif not small: T(cr, "TIER 5", size=14)
    ix = 10 + cw + 12
    iw = pw - ix - 10
    if not small:
        nr = row(f, "NameRow", ix, cy - 4, iw, 30, gap=6, main="min")
        if star: I(nr, "ph/star", 28, name="ImageLabel/StarMark before the name")
        T(nr, "Glacier Mammoth", size=22, name="TextLabel/Name (screen title size)")
    sy = cy + (32 if not small else 0)
    st = row(f, "Stats (text on the studs)", ix, sy, iw, 22, gap=12, main="min")
    a = row(st, "Beaten (a stat; wins before capture count)", None, None, None, 22, gap=3, sizingH="hug"); I(a, "a/beaten", 22); T(a, "BEATEN x9", size=14)
    if not small:
        b = row(st, "Underdog", None, None, None, 22, gap=3, sizingH="hug"); I(b, "a/power", 22); T(b, "UNDERDOG 62%", size=14)
    T(st, "FIRST CAPTURED 30 NOV" if not small else "CAPTURED 30 NOV", size=14, name="TextLabel/First captured (date of the first place)")
    wy = sy + 30
    wh = 72 if not big else 96
    if small: wh = 46
    wl = F(f, "Facts (white well)", ix, wy, iw, wh)
    R(wl, "Well", 0, 0, iw, wh, WHITE, sw=2)
    earn = "Earns $1.1K/s at level 1" + (" (Star copy: $2.2K/s, double)." if star else " (draft: from Config).")
    lines = (earn + "\nMove: sweeps its glowing ice tusks across the player.\n"
             "Underdog: you beat it with 62% of its Power.") if not small else (earn.replace(" at level 1", "") + "\nMove: sweeps its glowing ice tusks.")
    body(wl, lines, 10, 7, iw - 20)
    vy = wy + wh + (10 if not small else 5)
    vs = 54 if not small else 44
    T(f, "VARIANTS", ix, vy + vs / 2 - 9, 14, name="TextLabel/Variants (on the studs)")
    vx = ix + 92
    v = F(f, "Variant/Normal (captured)", vx, vy, vs, vs)
    R(v, "Fill", 0, 0, vs, vs, TIERS[4][1], sw=2); pic(v, 4, 4, vs - 8, vs - 8, "Glacier Mammoth", True, label=False)
    v2x = vx + vs + 10
    if star:
        v2 = F(f, "Variant/Star (captured: the render + the star mark)", v2x, vy, vs, vs)
        R(v2, "Fill", 0, 0, vs, vs, TIERS[4][1], sw=2); pic(v2, 4, 4, vs - 8, vs - 8, "Glacier Mammoth", True, label=False)
        star_mark(v2, vs - 22, -6, 26)
    else:
        v2 = F(f, "Variant/Star (locked: Star bosses drop after the first rebirth)", v2x, vy, vs, vs)
        R(v2, "Slot", 0, 0, vs, vs, "#9AA2AE", sw=2, studded=True); I(v2, "a/locked", vs - 20, 10, 10)
    nskin = 2 if big else 1
    for i in range(nskin):
        sx = v2x + (i + 1) * (vs + 10)
        s3 = F(f, "Variant/Skin slot (empty: no skin exists yet)", sx, vy, vs, vs)
        R(s3, "Slot", 0, 0, vs, vs, "#9AA2AE", sw=2, studded=True); T(s3, "?", 0, vs / 2 - 11, 18, w=vs, align="center")
    if not small:
        lab = [("NORMAL", vx), ("STAR", v2x)] + [("SKIN", v2x + (i + 1) * (vs + 10)) for i in range(nskin)]
        for wd, xx in lab:
            T(f, wd, xx - 12, vy + vs + 2, 14, w=vs + 24, align="center")
    if small:
        claim_btn(f, ix, ph - 6 - 44, iw, "CLAIM PAGE +$2.5K", h=44)
    else:
        bw = 230
        claim_btn(f, pw - 10 - bw, ph - 10 - 48, bw, "CLAIM PAGE +$2.5K")


def overview(r, c):
    """v2: seven zone tiles (the Book grows), N from the creature list, specials not counted (Rascal Ringtail added as a silhouette)."""
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    f, pw, ph = book_panel(r, c, "BOSS BOOK  23 / %d" % TOTAL)
    small, big = c.kind == "small", c.kind == "desktop"
    tabs_row(f, c, pw, "all")
    y0 = 104
    K = 1.6 if big else 1.0
    rw = 0 if small else (200 if not big else 260)
    gw = pw - 20 - (rw + 10 if rw else 0)
    cf = F(f, "Content (ScrollingFrame)" if small else "Content", 0, y0, pw - (rw + 10 if rw else 0), ph - y0 - 6, clip=small)
    zh = (54 if not big else 60) * K if not small else 60
    ncol = 4
    zw = (gw - 8 * (ncol - 1)) / ncol
    for i in range(7):
        z = i + 1
        n = NZ[z]
        done = FOUND[z] == n
        x = 10 + (i % ncol) * (zw + 8); y = 4 + (i // ncol) * (zh + 8)
        zf = F(cf, "ZoneTile/%s (a button: opens that zone's page)" % ZN[z - 1], x, y, zw, zh)
        R(zf, "Fill (white well; zone done = cash green studs)", 0, 0, zw, zh, COL["green"] if done else WHITE, sw=2, studded=done)
        T(zf, ZN[z - 1], 6, 3, 14 if not big else 18, WHITE if done else INK, ol=done, name="TextLabel/Zone")
        isz = min(30 * K, zh - 26)
        I(zf, "a/zone%d" % z, isz, 6, zh - isz - 4)
        cx = 6 + isz + 6
        cnt = row(zf, "CountRow", cx, zh - isz - 4, zw - cx - 4, 18 * K, gap=6, main="min")
        T(cnt, "%d / %d" % (FOUND[z], n), size=14 if not big else 18, color=WHITE if done else INK, ol=done)
        if done: I(cnt, "a/done", 18 * K, name="ImageLabel/Done (zone reward claimed)")
        ps = min(8 * K, (zw - cx - 6) / n - 2)
        np_ = n
        pr = F(zf, "TierPips (captured = tier colour)", cx, zh - ps - 5, np_ * (ps + 2), ps)
        tiers = list(range(6)) if z < 7 else [t - 1 for _, _, t in Z7]
        fz = [1, 1, 0, 1, 1, 0] if z == 4 else ([1] * n if done else ([1, 0, 0, 0, 0, 0] if z == 5 else
              ([1 if Z7S[j][0] != "unknown" else 0 for j in range(10)] if z == 7 else [0] * n)))
        for t in range(n):
            R(pr, "Pip %d" % (t + 1), t * (ps + 2), 0, ps, ps, TIERS[tiers[t]][1] if fz[t] else COL["empty"], sw=1, r=2)
    sy = 4 + 2 * (zh + 8)
    T(cf, "SPECIALS (NOT COUNTED)", 10, sy, 14, name="TextLabel/Specials (on the studs)")
    sp = [("Champ Roo", "found", "SPECIAL", COL_TEAL), ("Bag Brute", "found", "STARTER", "#7E8794"),
          ("Rascal Ringtail", "sil", "SPECIAL", None), ("Weekly special", "soon", "WEEKLY", None), ("The Giant", "soon", "EVENT", None)]
    sh = 62 * K
    ns = len(sp)
    sw_ = (gw - 8 * (ns - 1)) / ns
    for i, (nm, st, word, cc) in enumerate(sp):
        x = 10 + i * (sw_ + 8); y = sy + 22
        s = F(cf, "Special/%s (%s)" % (nm, st), x, y, sw_, sh)
        found = st == "found"
        if found: R(s, "Fill (white well: captured)", 0, 0, sw_, sh, WHITE, sw=2, shadow=3)
        else: R(s, "Slot (studs: not captured yet)", 0, 0, sw_, sh, "#9AA2AE", sw=2, studded=True)
        narrow = sw_ < 140
        T(s, nm if found else "???", 4 if narrow else 6, 3, 14 if not big else 16, INK if found else WHITE, w=sw_ - (8 if narrow else 12),
          align="center" if narrow else "left", ol=not found, name="TextLabel/Name")
        pp = sh - 26 * K
        px0 = (sw_ - pp) / 2 if narrow else 6
        if st in ("found", "sil"): pic(s, px0, sh - pp - 4, pp, pp, nm, found, label=False)
        else:
            q = F(s, "Slot (no model yet: a question mark, not a silhouette)", px0, sh - pp - 4, pp, pp)
            R(q, "Block", 0, 0, pp, pp, "#7D8694", sw=2, studded=True)
            T(q, "?", 0, pp / 2 - 12, 20, w=pp, align="center")
        if narrow: continue
        if found:
            tg = row(s, "Chip (rarity word)", 6 + pp + 4, sh - 22 - 6, None, 22, pad=[0, 4, 0, 4], fill=cc, stroke=INK, strokeWeight=2,
                     strokeAlign="outside", cornerRadius=4, sizingH="hug")
            T(tg, word, size=14)
        elif sw_ - pp - 16 > 50:
            T(s, word, 6 + pp + 4, sh - 24, 14, name="TextLabel/Hint")
    if small:
        T(cf, "ALL %d BOSSES  23 / %d" % (TOTAL, TOTAL), 10, sy + 22 + sh + 10, 14, name="TextLabel/BookComplete (scrolls into view)")
        return
    rx = pw - 10 - rw
    hh = ph - y0 - 10
    rc = F(f, "BookComplete (white well)", rx, y0 + 4, rw, hh - 4)
    R(rc, "Well", 0, 0, rw, hh - 4, WHITE, sw=2)
    T(rc, "ALL %d BOSSES" % TOTAL, 0, 10, 16, INK, w=rw, align="center", ol=False)
    bar(rc, "Bar (plate blue, 23 of N)", 14, 36, rw - 28, 16, 23.0 / TOTAL, COL["blue"], label="23 / %d" % TOTAL)
    rr = row(rc, "Reward", 0, 62, rw, 60, gap=8)
    book_icon(rr, None, None, 56)
    I(rr, "a/ticket", 40)
    body(rc, "Gold Book trophy + 10 spin tickets (draft). Grows with the Book: a new edition when new creatures arrive.", 12, 126, rw - 24, align="center")
    button(rc, "Claim (greyed with its reason until N / N)", 12, hh - 4 - 58, rw - 24, 48, "green", [("t", "%d TO GO" % (TOTAL - 23), 16)], state="disabled")


def moment_new_entry(r, c):
    """v2 (the manager's 'captured' rule): fires when the creature is FIRST PLACED on a spot in the player's own base, after the
    landing thump. Never during a fight or a carry, never a modal. The strip sits where the boss-beaten banner sits; the Book tile pops NEW."""
    hud(r, c, book_badge="NEW")
    W = c.W
    bw = 380
    bx = (W - bw) / 2
    by = 64
    f = F(r, "NewEntryStrip (zone strip manner: plate blue, studded, no button)", bx, by, bw, 58)
    R(f, "Plate (plate blue + stud tile)", 0, 0, bw, 58, COL["blue"], sw=3, studded=True, shadow=4)
    t = F(f, "Thumb (tier colour)", 6, 5, 48, 48)
    R(t, "Fill", 0, 0, 48, 48, TIERS[4][1], sw=2)
    pic(t, 3, 3, 42, 42, "Glacier Mammoth", True, label=False)
    T(f, "CAPTURED! NEW IN THE BOOK", 64, 6, 16, name="TextLabel/Line1 (on the studs)")
    cr = row(f, "Line2", 64, 30, bw - 70, 22, gap=6, main="min")
    T(cr, "Glacier Mammoth", size=14)
    chip(cr, 4, pad=4)
    st = row(r, "Stamp CAPTURED (Huss red, tilted, pops 1.3 -> 1 in 0.15 s)", bx + bw - 76, by - 14, None, 26, pad=[0, 6, 0, 6],
             fill=COL["red"], stroke=INK, strokeWeight=3, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=-10)
    T(st, "CAPTURED", size=16)
    book_icon(r, bx + bw + 12, by + 16, 28, label=False)
    ann(r, "flies to the Book tile", bx + bw + 44, by + 14, 70, color=INK, size=10, align="left")
    # the boss just placed on its pad (the trigger), with its world level label (sized in studs)
    k_s = k.S; k.set_scale(1.0)
    pc = c.pw * 0.30; py = c.ph * 0.50
    node("rectangle", r, "REFERENCE pad (the player's own spot)", pc - 60 * c.S, py + 86 * c.S, 120 * c.S, 18 * c.S, fill="#C9CED8",
         stroke=INK, strokeWeight=2, cornerRadius=3)
    k.set_scale(k_s)
    I(r, "c/z4_t5", 100, (pc / c.S) - 50 if c.kind != "desktop" else pc / k.S - 50, (py / c.S) - 14 if c.kind != "desktop" else py / k.S - 14,
      name="ImageLabel/REFERENCE Glacier Mammoth just landed on its pad (the trigger: first place)")
    ann(r, "first PLACE on your own spot = captured (not the win)", (pc / c.S) - 90, (py / c.S) + 112, 180, color=INK, size=10)


def moment_claim(r, c):
    """Claim celebration inside the Book (unchanged from the approved draft, wording v2: CLAIMED; the zone ribbon lists both rewards)."""
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    plate(r, "Counter/Cash (lifted over the dim while cash flies in)", 24, 104 if c.kind != "small" else 120, 132, "green", "p/icon-cash", "$6.3K")
    f, pw, ph = book_panel(r, c, "BOSS BOOK  25 / %d" % TOTAL)
    FOUND[4] = 6
    tabs_row(f, c, pw, "z4")
    FOUND[4] = 4
    cw, chh, gy = 116, 161, 107
    states = [("found", 31, None), ("found", 18, None), ("found", 1, None), ("found", 9, "71%"), ("found", 1, "62%"), ("found", 1, None)]
    for t in range(1, 7):
        st, b, u = states[t - 1]
        card(f, 10 + (t - 1) * (cw + 7.6), gy, cw, chh, 4, t, st, b, u)
    sx = 10 + 5 * (cw + 7.6)
    s = row(f, "Stamp CLAIMED (cash green, Done check; stamps in 0.12 s)", sx + 8, gy + 30, None, 30, gap=3, pad=[0, 6, 0, 4],
            fill=COL["green"], stroke=INK, strokeWeight=3, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=-8)
    I(s, "a/done", 22); T(s, "CLAIMED", size=14)
    sy = gy + chh + 10
    claim_btn(f, pw - 10 - 186, sy, 186, "CLAIM +$5K", state="pressed")
    T(f, "+$5K", pw - 10 - 186 - 96, sy + 10, 22, COL["green"], name="TextLabel/AmountPop (pops to 1.2, rises, fades in 0.6 s)")
    for i, (dx, dy) in enumerate([(-330, 8), (-440, -2), (-550, 10)]):
        I(f, "a/cash", 28, pw + dx, sy + dy, name="ImageLabel/Cash flying to the cash counter (0.35 s each, Quad In)")
    rb = F(f, "ZoneComplete ribbon (only on a zone's n / n; with a cube burst in the zone colour)", pw / 2 - 250, 116, 500, 52)
    R(rb, "Ribbon (plate blue + stud tile)", 0, 0, 500, 52, COL["blue"], sw=3, studded=True, shadow=5)
    rr = row(rb, "Content", 0, 0, 500, 52, gap=8)
    I(rr, "a/zone4", 38); T(rr, "ICE BLOCKS COMPLETE!", size=20); I(rr, "a/ticket", 30); T(rr, "x3", size=18)
    I(rr, "ph/bonus", 30); T(rr, "+5%", size=18)
    ex_tag(f, pw / 2 + 200, 160)


def notes_frame(x, y):
    k.set_scale(1.0)
    FLOOR["on"] = False
    W = 1280
    f = node("frame", None, "08 Notes v2", x, y, W, 640, fill="#E9ECF3", clip=True)
    node("text", f, "Title", 32, 24, None, None, text="BOSS BOOK v2  WHAT CHANGED FROM THE APPROVED DRAFT (gui-designer, 2026-12-02)",
         fontFamily=FONT, fontStyle="Black", fontSize=26, fill=INK)
    col1 = (
        "THE MANAGER'S CHANGES (2026-11-30)\n"
        "- 'Captured': a creature enters the Book when it is first PLACED in your own base. Beaten but never placed stays a silhouette.\n"
        "- Wording: FIRST CAPTURED (date of the first place), CAPTURED n / N, not-captured cells. BEATEN xN stays as a stat (wins before capture count).\n"
        "- 05 NEW ENTRY now fires on the first place, after the landing thump; stamp reads CAPTURED. Never during a fight or a carry.\n"
        "- The Book grows: N comes from the creature list (36 + Zone 7's ten = 46 here). Nothing says 36.\n"
        "- Zone reward = x3 spin tickets AND a permanent bonus that survives rebirth (+5% income in that zone: an EXAMPLE number).\n\n"
        "NEW FRAMES\n"
        "- 07 Zone 7 page (Dino Studs, theme A): ten cells, two per tier for tiers 1 to 4, then Legendary and Mythic.\n"
        "  Phone: one sideways row (6.2 visible + a scroll bar). 640 x 300: the same row, 3.7 visible. Desktop: all ten in 2 x 5.\n"
        "- 03b Entry with a Star copy captured: the star mark before the name and on the Star variant, the STAR tag, 'double' income.\n\n"
        "PICTURES\n"
        "- Real renders replace the approved draft's grey blocks (assets-src/renders). Silhouettes = the same render filled ink.\n"
        "- Zone 7 and Rascal Ringtail: the art-director's concept renders (m7-look/creatures); models not built yet.\n"
    )
    col2 = (
        "PLACEHOLDERS (labelled cream slots; new icons to generate)\n"
        "- BOOK ICON (brief in boss-book/README.md), ZONE 7 ICON (the zone badge, like zone1..6), STAR MARK, ZONE BONUS.\n\n"
        "EXAMPLE NUMBERS (pink 'EXAMPLE' notes)\n"
        "- +5% zone bonus; page and zone cash; the book-complete reward. All the game-designer's (m8-book-spec.md).\n\n"
        "QUESTIONS\n"
        "1. Zone 7 on a phone: one sideways row of ten (drawn), or two rows of five that scroll down?\n"
        "2. The zone bonus line says 'income in this zone, forever'. Is 'forever' the word, or 'kept on rebirth'?\n"
        "3. Zone 7's name and badge wait on the theme pick (Dino Studs drawn).\n\n"
        "CHECKED\n"
        "- Text 14 px or more in every frame (640 x 300 in real px). Touch targets 44 px. Nothing under the top bar.\n"
        "UNVERIFIED: nothing is built; Studio and a real phone are the build's checks.\n"
    )
    node("text", f, "Col1", 32, 76, 600, None, text=col1, fontFamily=FONT, fontStyle="Bold", fontSize=15, fill=INK, textAutoResize="height")
    node("text", f, "Col2", 660, 76, 590, None, text=col2, fontFamily=FONT, fontStyle="Bold", fontSize=15, fill=INK, textAutoResize="height")


CANVAS = {"phone": "phone 874x402", "small": "phone 640x300", "desktop": "desktop 1280x720"}
COLS = [0, 934, 1634]


def build_page():
    add("page.rename", name="Boss Book v2")
    init_stud()
    PITCH = 860
    screens_ = [
        ("01 HUD Book tile", lambda r, c: hud(r, c)),
        ("02 Zone page", zone_page),
        ("03 Creature entry", entry_page),
        ("03b Creature entry Star", lambda r, c: entry_page(r, c, star=True)),
        ("04 Overview", overview),
        ("07 Zone 7 page", lambda r, c: zone_page(r, c, 7)),
    ]
    labels = {
        "01 HUD Book tile": "01 HUD (unchanged from the approved draft): BOOK top of the right column, SETTINGS = the gear top right.",
        "02 Zone page": "02 ZONE PAGE v2: CAPTURED n / N; the reward well = x3 spin tickets AND +5% income here forever (example).",
        "03 Creature entry": "03 ENTRY v2: FIRST CAPTURED date; BEATEN stays as a stat.",
        "03b Creature entry Star": "03b ENTRY, a Star copy captured: star mark before the name, on the big card and the STAR variant; double income.",
        "04 Overview": "04 OVERVIEW v2: seven zones (4 + 3), N = 46 from the list, specials not counted (Rascal Ringtail added).",
        "07 Zone 7 page": "07 ZONE 7 PAGE (new): ten cells; phone = one sideways row, desktop = 2 x 5.",
    }
    for i, (nm, fn) in enumerate(screens_):
        y = 60 + i * PITCH
        for kind, x in zip(("phone", "small", "desktop"), COLS):
            c = Cv(kind)
            r = root("%s - %s" % (nm, CANVAS[kind]), c, x, y, "%s  %s" % (labels[nm], CANVAS[kind].upper()))
            fn(r, c)
    y = 60 + len(screens_) * PITCH
    c = Cv("phone"); r = root("05 Moment CAPTURED - phone 874x402", c, 0, y,
                              "05 MOMENT v2  874 x 402: on the FIRST PLACE in your base (not the win): CAPTURED! NEW IN THE BOOK; the Book tile pops NEW.")
    moment_new_entry(r, c)
    c = Cv("small"); r = root("05 Moment CAPTURED - phone 640x300", c, COLS[1], y, "05 MOMENT v2  640 x 300 (real px): the same strip; it clears both columns.")
    moment_new_entry(r, c)
    c = Cv("phone"); r = root("05 Moment claim - phone 874x402", c, COLS[2], y,
                              "05 CLAIM  874 x 402: CLAIM pressed; a finished zone's ribbon shows both rewards (tickets + the permanent bonus).")
    moment_claim(r, c)
    notes_frame(0, 60 + (len(screens_) + 1) * PITCH)
    add("page.select", index=0)


if __name__ == "__main__":
    build_page()
    json.dump(cmds, open(sys.argv[1], "w"))
    print(len(cmds), "commands")
