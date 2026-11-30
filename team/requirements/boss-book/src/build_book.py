"""Boss Book draft (gui-designer, 2026-11-30). Builds team/requirements/boss-book/boss-book.figcraft.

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
KIT = HERE + "../../../pack/ui-kit/src/"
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
# The drawn player: zones 1-3 done, Ice Blocks 4 of 6 (Waddle Penguin, Tusk Walrus, Frost Byte, Glacier Mammoth), zone 5 one, zone 6 none.
FOUND = {1: 6, 2: 6, 3: 6, 4: 4, 5: 1, 6: 0}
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
    """NEUTRAL PLACEHOLDER for a creature picture: the final picture is a capture of the real model (or its silhouette)."""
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


def card(parent, x, y, w, h, zone, tier, state, beaten=0, under=None, compact=False):
    """A creature cell. found / new = the kit boss card (tier colour, smooth); unknown = an empty studded slot with a silhouette."""
    nm = CR[zone][tier - 1]
    found = state in ("found", "new")
    f = F(parent, "Cell/%s (%s)" % (nm, state), x, y, w, h)
    if found:
        R(f, "Fill (tier colour, smooth)", 0, 0, w, h, TIERS[tier - 1][1], sw=3, shadow=4)
    else:
        R(f, "Slot (panel grey + stud tile, darker: not found yet)", 0, 0, w, h, "#9AA2AE", sw=3, studded=True)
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
    if not all_ and count == "6/6":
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
        tab(f, x, y, 40, 44, 7, locked=True, icon_only=True); x += 44
        return x
    w = 82 if c.kind == "phone" else 100
    tab(f, x, y, 64, 44, 0, sel == "all", all_=True); x += 70
    for z in range(1, 7):
        tab(f, x, y, w, 44, z, sel == "z%d" % z, count="%d/6" % FOUND[z]); x += w + 6
    tab(f, x, y, 60, 44, 7, locked=True)
    return x + 66


def claim_btn(parent, x, y, w, label, h=48, state="default", size=16):
    return button(parent, "Claim (green: collects; the screen's hero)", x, y, w, h, "green", [("i", "a/cash", 26), ("t", label, size)],
                  state=state)


# ------------------------------------------------------------------------------------------ screens
def zone_page(r, c):
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    f, pw, ph = book_panel(r, c, "BOSS BOOK  23 / 36" if c.kind != "small" else "ICE BLOCKS  4 / 6")
    if c.kind == "small":
        # the zone reward rides in the header (text on the studs + a white tag), CLAIM beside the tabs
        zr = row(f, "ZoneReward (header: text on the studs + tag)", 330, 11, 136, 22, gap=6, main="min")
        T(zr, "ALL 6:", size=14)
        tag_w(zr, "x3", "a/ticket")
        tabs_row(f, c, pw, "z4")
        claim_btn(f, pw - 10 - 112, 55, 112, "+$5K", h=44, size=16)
        # cells: a sideways-scrolling row (3.7 visible: the cut-off cell says 'scroll')
        cw, chh, gy = 116, 160, 104
        sc = F(f, "Cells (ScrollingFrame, sideways)", 4, gy, pw - 8, chh + 14, clip=True)
        for t in range(1, 7):
            st, b, u = Z4[t - 1]
            card(sc, 6 + (t - 1) * (cw + 8), 10, cw, chh, 4, t, st, b, u)
        return
    tabs_row(f, c, pw, "z4")
    big = c.kind == "desktop"
    cw = 116 if not big else 136
    chh = 161 if not big else 330
    gy = 107
    for t in range(1, 7):
        st, b, u = Z4[t - 1]
        card(f, 10 + (t - 1) * (cw + 7.6 if not big else cw + 10.4), gy, cw, chh, 4, t, st, b, u)
    # bottom strip: zone progress on the studs | zone-complete reward well | claim (hero)
    sy = gy + chh + 10
    zi = row(f, "ZoneProgress (text on the studs)", 10, sy, 260, 48, gap=8, main="min")
    I(zi, "a/zone4", 40)
    col = row(zi, "Col", None, None, 200, 44, gap=3, vertical=True, cross="min")
    T(col, "ICE BLOCKS  4 / 6", size=16)
    bar(col, "Bar (plate blue)", None, None, 180, 12, 4 / 6.0, COL["blue"])
    wx = 280 if not big else 300
    ww = pw - 10 - 186 - 10 - wx if not big else pw - 10 - 230 - 10 - wx
    wl = F(f, "ZoneReward (white well)", wx, sy, ww, 48)
    R(wl, "Well", 0, 0, ww, 48, WHITE, sw=2)
    wr = row(wl, "Content", 0, 0, ww, 48, gap=6)
    T(wr, "ALL 6:", size=14, color=INK); I(wr, "a/ticket", 30); T(wr, "x3 SPIN TICKETS", size=14, color=INK)
    claim_btn(f, pw - 10 - (186 if not big else 230), sy, 186 if not big else 230, "CLAIM +$5K")


def entry_page(r, c):
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    f, pw, ph = book_panel(r, c, "BOSS BOOK  23 / 36" if not small else "BOSS BOOK")
    y0 = 55
    button(f, "Back (white: to the zone page)", 10, y0, 96, 44, "white", [("t", "< BACK", 16)], lip=4)
    cw = 230 if big else (190 if not small else 150)
    cy = y0 + 52
    chh = (ph - cy - 10) if not small else 166
    if small:
        T(f, "Glacier Mammoth", 116, y0 + 11, 18, name="TextLabel/Name")
    else:
        T(f, "ZONE 4  ICE BLOCKS", 118, y0 + 12, 16, name="TextLabel/Where (on the studs)")
    # the big card: tier colour, the picture, the chip and the tier
    cd = F(f, "BigCard/Glacier Mammoth", 10, cy, cw, chh)
    R(cd, "Fill (Legendary, smooth)", 0, 0, cw, chh, TIERS[4][1], sw=3, shadow=4)
    pic(cd, 8, 8, cw - 16, chh - 46, "Glacier Mammoth", True)
    cr = row(cd, "ChipRow", 0, chh - 33, cw, 22, gap=6)
    chip(cr, 4)
    if not small: T(cr, "TIER 5", size=14)
    ix = 10 + cw + 12
    iw = pw - ix - 10
    if not small:
        T(f, "Glacier Mammoth", ix, cy - 2, 22, name="TextLabel/Name (screen title size)")
    sy = cy + (32 if not small else 0)
    # stats: text straight on the studs (no box: the manager's rule for text-only lines)
    st = row(f, "Stats (text on the studs)", ix, sy, iw, 22, gap=12, main="min")
    a = row(st, "Beaten", None, None, None, 22, gap=3, sizingH="hug"); I(a, "a/beaten", 22); T(a, "BEATEN x1", size=14)
    b = row(st, "Underdog", None, None, None, 22, gap=3, sizingH="hug"); I(b, "a/power", 22); T(b, "UNDERDOG 62%", size=14)
    if not small:
        T(st, "FIRST 30 NOV 2026", size=14)
    # the facts well
    wy = sy + 30
    wh = 72 if not big else 96
    if small: wh = 46
    wl = F(f, "Facts (white well)", ix, wy, iw, wh)
    R(wl, "Well", 0, 0, iw, wh, WHITE, sw=2)
    lines = ("Earns $1.1K/s at level 1 (draft: from Config).\n"
             "Move: sweeps its glowing ice tusks across the player.\n"
             "Underdog: you beat it with 62% of its Power.") if not small else \
            ("Earns $1.1K/s at level 1 (draft).\nMove: sweeps its glowing ice tusks.")
    body(wl, lines, 10, 7, iw - 20)
    # variants: normal (found), Star (locked until one drops), skin slots (empty: no skin exists yet)
    vy = wy + wh + (10 if not small else 5)
    vs = 54 if not small else 44
    T(f, "VARIANTS", ix, vy + vs / 2 - 9, 14, name="TextLabel/Variants (on the studs)")
    vx = ix + 92
    v = F(f, "Variant/Normal (found)", vx, vy, vs, vs)
    R(v, "Fill", 0, 0, vs, vs, TIERS[4][1], sw=2); pic(v, 4, 4, vs - 8, vs - 8, "Glacier Mammoth", True, label=False)
    v2x = vx + vs + 10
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
    # page reward claim: the hero
    if small:
        claim_btn(f, ix, ph - 6 - 44, iw, "CLAIM PAGE +$2.5K", h=44)
    else:
        bw = 230
        claim_btn(f, pw - 10 - bw, ph - 10 - 48, bw, "CLAIM PAGE +$2.5K")


def overview(r, c):
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    f, pw, ph = book_panel(r, c, "BOSS BOOK  23 / 36")
    small, big = c.kind == "small", c.kind == "desktop"
    tabs_row(f, c, pw, "all")
    y0 = 104
    K = 1.6 if big else 1.0
    rw = 0 if small else (200 if not big else 260)
    gw = pw - 20 - (rw + 10 if rw else 0)
    cf = F(f, "Content (ScrollingFrame)" if small else "Content", 0, y0, pw - (rw + 10 if rw else 0), ph - y0 - 6, clip=small)
    zh = 60 * K
    zw = (gw - 16) / 3
    for i in range(6):
        z = i + 1
        done = FOUND[z] == 6
        x = 10 + (i % 3) * (zw + 8); y = 4 + (i // 3) * (zh + 8)
        zf = F(cf, "ZoneTile/%s (a button: opens that zone's page)" % ZN[z - 1], x, y, zw, zh)
        R(zf, "Fill (white well; zone done = cash green studs)", 0, 0, zw, zh, COL["green"] if done else WHITE, sw=2, studded=done)
        T(zf, ZN[z - 1], 6, 4, 14 if not big else 18, WHITE if done else INK, ol=done, name="TextLabel/Zone")
        isz = 30 * K
        I(zf, "a/zone%d" % z, isz, 6, zh - isz - 4)
        cx = 6 + isz + 6
        cnt = row(zf, "CountRow", cx, 24 * K, zw - cx - 4, 18 * K, gap=6, main="min")
        T(cnt, "%d / 6" % FOUND[z], size=14 if not big else 18, color=WHITE if done else INK, ol=done)
        if done: I(cnt, "a/done", 18 * K, name="ImageLabel/Done (zone reward claimed)")
        ps = 10 * K
        pr = F(zf, "TierPips (found = tier colour)", cx, zh - ps - 6, 6 * (ps + 3), ps)
        fz = [1, 1, 0, 1, 1, 0] if z == 4 else ([1] * 6 if done else ([1, 0, 0, 0, 0, 0] if z == 5 else [0] * 6))
        for t in range(6):
            R(pr, "Pip %d" % (t + 1), t * (ps + 3), 0, ps, ps, TIERS[t][1] if fz[t] else COL["empty"], sw=2, r=2)
    # specials row (not counted in the 36)
    sy = 4 + 2 * (zh + 8)
    T(cf, "SPECIALS (NOT IN THE 36)", 10, sy, 14, name="TextLabel/Specials (on the studs)")
    sp = [("Champ Roo", "found", "SPECIAL", INK), ("Bag Brute", "found", "STARTER", "#8A5A2B"), ("Weekly special", "soon", "WEEKLY", None),
          ("The Giant", "soon", "EVENT", None)]
    sh = 66 * K
    sw_ = (gw - 24) / 4
    for i, (nm, st, word, cc) in enumerate(sp):
        x = 10 + i * (sw_ + 8); y = sy + 22
        s = F(cf, "Special/%s (%s)" % (nm, st), x, y, sw_, sh)
        found = st == "found"
        if found: R(s, "Fill (white well: found)", 0, 0, sw_, sh, WHITE, sw=2, shadow=3)
        else: R(s, "Slot (studs: not met yet)", 0, 0, sw_, sh, "#9AA2AE", sw=2, studded=True)
        T(s, nm if found else "???", 6, 4, 14 if not big else 18, INK if found else WHITE, w=sw_ - 12, ol=not found, name="TextLabel/Name")
        pp = sh - 30 * K
        if found: pic(s, 6, sh - pp - 5, pp, pp, nm, True, label=False)
        else:  # not out yet: no model exists, so no silhouette (show only what exists)
            q = F(s, "Slot (no model yet: a question mark, not a silhouette)", 6, sh - pp - 5, pp, pp)
            R(q, "Block", 0, 0, pp, pp, "#7D8694", sw=2, studded=True)
            T(q, "?", 0, pp / 2 - 12, 20, w=pp, align="center")
        if found:
            tg = row(s, "Chip (rarity word)", 6 + pp + 6, sh - 22 - 8, None, 22, pad=[0, 4, 0, 4], fill=cc, stroke=INK, strokeWeight=2,
                     strokeAlign="outside", cornerRadius=4, sizingH="hug")
            T(tg, word, size=14)
        else:
            T(s, word, 6 + pp + 6, sh - 26, 14, name="TextLabel/Hint")
    if small:
        # the book-complete well is the next row down (scrolls into view); its top edge shows
        T(cf, "ALL 36 BOSSES  23 / 36", 10, sy + 22 + sh + 10, 14, name="TextLabel/BookComplete (scrolls into view)")
        return
    # book-complete reward column
    rx = pw - 10 - rw
    hh = ph - y0 - 10
    rc = F(f, "BookComplete (white well)", rx, y0 + 4, rw, hh - 4)
    R(rc, "Well", 0, 0, rw, hh - 4, WHITE, sw=2)
    T(rc, "ALL 36 BOSSES", 0, 10, 16, INK, w=rw, align="center", ol=False)
    bar(rc, "Bar (plate blue, 23 of 36)", 14, 36, rw - 28, 16, 23 / 36.0, COL["blue"], label="23 / 36")
    rr = row(rc, "Reward", 0, 62, rw, 60, gap=8)
    book_icon(rr, None, None, 56)
    I(rr, "a/ticket", 40)
    body(rc, "Gold Book trophy + 10 spin tickets (draft).", 12, 128, rw - 24, align="center")
    button(rc, "Claim (greyed with its reason until 36 / 36)", 12, hh - 4 - 58, rw - 24, 48, "green", [("t", "13 TO GO", 16)], state="disabled")


def moment_new_entry(r, c):
    """Right after a FIRST win: the existing boss-beaten banner gets a NEW ENTRY stamp; the Book tile pops its NEW badge.
    Never a modal; never inside a fight (it waits for the fight plate to clear)."""
    hud(r, c, book_badge="NEW")
    W = c.W
    bw = 380 if c.kind != "small" else 380
    bx = (W - bw) / 2
    by = 64
    f = F(r, "NewEntryStrip (zone strip manner: plate blue, studded, no button)", bx, by, bw, 58)
    R(f, "Plate (plate blue + stud tile)", 0, 0, bw, 58, COL["blue"], sw=3, studded=True, shadow=4)
    t = F(f, "Thumb (tier colour)", 6, 5, 48, 48)
    R(t, "Fill", 0, 0, 48, 48, TIERS[4][1], sw=2)
    pic(t, 3, 3, 42, 42, "Glacier Mammoth", True, label=False)
    T(f, "NEW IN THE BOOK!", 64, 6, 16, name="TextLabel/Line1 (on the studs)")
    cr = row(f, "Line2", 64, 30, bw - 70, 22, gap=6, main="min")
    T(cr, "Glacier Mammoth", size=14)
    chip(cr, 4, pad=4)
    st = row(r, "Stamp NEW ENTRY (Huss red, tilted, pops 1.3 -> 1 in 0.15 s)", bx + bw - 70, by - 14, None, 26, pad=[0, 6, 0, 6],
             fill=COL["red"], stroke=INK, strokeWeight=3, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=-10)
    T(st, "NEW ENTRY", size=16)
    # flight path: a small copy of the book icon travels to the Book tile
    book_icon(r, bx + bw + 12, by + 16, 28, label=False)
    ann(r, "flies to the Book tile", bx + bw + 44, by + 14, 70, color=INK, size=10, align="left")


def moment_claim(r, c):
    """Claim celebration inside the Book: the claimed card gets a CLAIMED check, cash flies to a cash plate shown over the
    dim; a zone-complete claim adds a ribbon across the panel and a cube burst in the zone colour."""
    hud(r, c, book_badge=None, quiet=True); dim(r, c)
    plate(r, "Counter/Cash (lifted over the dim while cash flies in)", 24, 104 if c.kind != "small" else 120, 132, "green", "p/icon-cash", "$6.3K")
    f, pw, ph = book_panel(r, c, "BOSS BOOK  25 / 36")
    FOUND[4] = 6
    tabs_row(f, c, pw, "z4")
    FOUND[4] = 4
    cw, chh, gy = 116, 161, 107
    states = [("found", 31, None), ("found", 18, None), ("found", 1, None), ("found", 9, "71%"), ("found", 1, "62%"), ("found", 1, None)]
    for t in range(1, 7):
        st, b, u = states[t - 1]
        card(f, 10 + (t - 1) * (cw + 7.6), gy, cw, chh, 4, t, st, b, u)
    # CLAIMED stamp on the card just claimed (Aurora Owl, tier 6)
    sx = 10 + 5 * (cw + 7.6)
    s = row(f, "Stamp CLAIMED (cash green, Done check; stamps in 0.12 s)", sx + 8, gy + 30, None, 30, gap=3, pad=[0, 6, 0, 4],
            fill=COL["green"], stroke=INK, strokeWeight=3, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=-8)
    I(s, "a/done", 22); T(s, "CLAIMED", size=14)
    # pop of the amount over the button + icons on their way
    sy = gy + chh + 10
    claim_btn(f, pw - 10 - 186, sy, 186, "CLAIM +$5K", state="pressed")
    T(f, "+$5K", pw - 10 - 186 - 96, sy + 10, 22, COL["green"], name="TextLabel/AmountPop (pops to 1.2, rises, fades in 0.6 s)")
    for i, (dx, dy) in enumerate([(-330, 8), (-440, -2), (-550, 10)]):
        I(f, "a/cash", 28, pw + dx, sy + dy, name="ImageLabel/Cash flying to the cash counter (0.35 s each, Quad In)")
    # zone complete ribbon (what a 6 / 6 claim adds)
    rb = F(f, "ZoneComplete ribbon (only on a zone's 6 / 6; with a cube burst in the zone colour)", pw / 2 - 210, 116, 420, 52)
    R(rb, "Ribbon (plate blue + stud tile)", 0, 0, 420, 52, COL["blue"], sw=3, studded=True, shadow=5)
    rr = row(rb, "Content", 0, 0, 420, 52, gap=8)
    I(rr, "a/zone4", 38); T(rr, "ICE BLOCKS COMPLETE!", size=20); I(rr, "a/ticket", 30); T(rr, "x3", size=18)


def notes_frame(x, y):
    k.set_scale(1.0)
    FLOOR["on"] = False
    W = 1280
    f = node("frame", None, "06 Notes", x, y, W, 800, fill="#E9ECF3", clip=True)
    node("text", f, "Title", 32, 24, None, None, text="BOSS BOOK  DRAFT NOTES (gui-designer, 2026-11-30)", fontFamily=FONT,
         fontStyle="Black", fontSize=30, fill=INK)
    col1 = (
        "BUILT FROM THE KIT (team/pack/ui-kit, style guide 6)\n"
        "- Panel: panel grey + stud tile, 3 px ink outline, radius 4, hard shadow 5 px; plate-blue 44 px header; 36 px white close.\n"
        "- Found creature cell = the kit's boss card: filled with its tier colour (smooth), picture on top, tier chip under the name.\n"
        "- Tier chips (6 colours + the word), the Done check, Locked padlock, cash, spin ticket, boss-beaten trophy, zone badges: board 04 icons.\n"
        "- Buttons: kit button states. Tabs are white kit buttons; the open tab is plate blue in its pressed look.\n"
        "- Claim is green (collects); one hero per screen. Book-complete claim is greyed with its reason (13 TO GO).\n"
        "- White wells for body text; text-only lines (counts, 'ALL 6:', NEW IN THE BOOK!) sit straight on the studs with the outline.\n"
        "- NEW badge = Kit.Badge (Huss red, tilted 12 deg). Progress bars = kit bar in plate blue.\n"
        "- HUD tiles = the M6 quiet 44 px face; the counters, Huss button and columns are the live HUD.\n\n"
        "NEW (not in the kit)\n"
        "- The not-found slot: a darker panel grey (#9AA2AE) + studs, an ink silhouette, '???' and the rarity chip as the hint.\n"
        "- Zone tab with a count, the locked Zone 7 tab, the zone tile with six tier pips (overview).\n"
        "- White info tag (chip shape, white, ink text): the underdog %. Specials' chips: SPECIAL (ink), STARTER (brown).\n"
        "- NEW ENTRY stamp (Huss red, 16 px, tilted) and CLAIMED stamp (green + Done check). Zone-complete ribbon.\n"
        "- Settings moves from the right column to a small 44 px gear plate in the top-right corner.\n"
        "- The Book icon (placeholder here).\n\n"
        "PLACEHOLDERS\n"
        "- Light grey blocks = a capture of the real model. Ink blocks = its silhouette (the same capture, filled ink).\n"
        "- Cream square = the Book icon, generated later in Higgsfield from the brief on the right.\n"
        "- Every number (rewards, income, the underdog %) is a DRAFT for the game-designer.\n"
    )
    col2 = (
        "OPEN QUESTIONS FOR THE MANAGER\n"
        "1. HUD: the Book takes the top of the right column and SETTINGS moves to a small gear in the top-right corner (drawn). "
        "Or keep 3 + 3 and let the Book wrap into a second column, as the HUD already does on small phones?\n"
        "2. Rewards: a little cash per page, 3 spin tickets per zone, 10 spin tickets + a gold Book trophy for all 36 (drawn). "
        "Or should finishing a zone give something permanent that survives rebirth (for example +5% income for that zone)?\n"
        "3. Specials (Champ Roo, Bag Brute, the weekly specials, the Giant) sit in their own row and do not count toward 36 / 36 "
        "(drawn). When Zone 7 comes, should the total grow to 46 and the book reopen, or should Zone 7 be a second book?\n\n"
        "ICON BRIEF (Higgsfield, in the board 04 style)\n"
        "A thick closed book built from cubes and stud blocks, seen from the front and slightly above: a plate-blue cover with a "
        "studded edge, a red bookmark ribbon hanging out of the bottom, and a white cube silhouette of a boss's head stamped on the "
        "cover (a plain blocky head with two ears, no particular creature). Flat palette colours with one shadow tone, thick ink "
        "outline, white rim about 40 px at 1024, clear ground, no gloss, glow or gradient, no letters.\n"
        "At 150 px (the book-complete well, the panel header art) the stamped head reads; at 64 px (and drawn 32 px on the HUD "
        "tile) the blue book shape and the red ribbon must carry it alone. Judge it pasted on a phone screenshot over the "
        "Ice Blocks ground, beside the Shop and Rebirth tiles.\n\n"
        "CHECKED\n"
        "- 640 x 300 real px: every text 14 px or more; longest names (Glacier Mammoth, Waddle Penguin, Space Baseplate) "
        "wrap to two lines inside 116 px cells; touch targets 44 px.\n"
        "- Nothing sits under Roblox's top bar, the thumbstick or the jump button; the Book opens over a 45% dim.\n"
        "- Found at 640 x 300: the floored 14 px labels UPGRADES and REWARDS reach the screen edge (as in the live HUD); check in the emulator.\n"
        "UNVERIFIED: nothing is built. The top-right gear under Roblox's newer top bar on real phones; desktop player list.\n"
    )
    node("text", f, "Col1", 32, 80, 590, None, text=col1, fontFamily=FONT, fontStyle="Bold", fontSize=15, fill=INK, textAutoResize="height")
    node("text", f, "Col2", 652, 80, 596, None, text=col2, fontFamily=FONT, fontStyle="Bold", fontSize=15, fill=INK, textAutoResize="height")


# ------------------------------------------------------------------------------------------ page
add("page.rename", name="Boss Book draft")
init_stud()
COLS = [0, 934, 1634]
ROW = 0
PITCH = 860
screens_ = [
    ("01 HUD Book tile", None, [(hud, "HUD: the Book takes the top of the right column (NEW badge = a page waits); SETTINGS becomes the small gear top right.")]),
    ("02 Zone page", zone_page, None),
    ("03 Creature entry", entry_page, None),
    ("04 Overview", overview, None),
]
labels = {
    "01 HUD Book tile": {
        "phone": "01 HUD  PHONE 874 x 402: right column BOOK (NEW), REWARDS, REBIRTH; left SHOP, UPGRADES, PETS; Settings = gear plate top right.",
        "small": "01 HUD  PHONE 640 x 300 (real px, UIScale 0.732, text floor 14): each column holds 2; REBIRTH and PETS wrap inward (the M6 rule).",
        "desktop": "01 HUD  DESKTOP 1280 x 720: right column centred; the gear stays top right."},
    "02 Zone page": {
        "phone": "02 ZONE PAGE  874 x 402: zone tabs (+ ALL, + a locked Zone 7), six cells by tier, progress on the studs, zone reward well, CLAIM (hero).",
        "small": "02 ZONE PAGE  640 x 300 (real px): icon-only tabs, the zone name in the header, CLAIM beside the tabs, cells scroll sideways.",
        "desktop": "02 ZONE PAGE  DESKTOP 1280 x 720: the same, bigger cells."},
    "03 Creature entry": {
        "phone": "03 ENTRY  874 x 402 (tap a found cell): big picture card, stats on the studs, facts well, variants (normal, Star, skin slots), CLAIM PAGE.",
        "small": "03 ENTRY  640 x 300 (real px): the same pieces, two skin slots become one, facts shortened.",
        "desktop": "03 ENTRY  DESKTOP 1280 x 720."},
    "04 Overview": {
        "phone": "04 OVERVIEW  874 x 402 (ALL tab): six zone tiles with tier pips, specials row, book-complete well (claim greyed until 36 / 36).",
        "small": "04 OVERVIEW  640 x 300 (real px): the book-complete well moves to its own row below (scroll); drawn without it.",
        "desktop": "04 OVERVIEW  DESKTOP 1280 x 720."},
}
for i, (nm, fn, _) in enumerate(screens_):
    y = 60 + i * PITCH
    for kind, x in zip(("phone", "small", "desktop"), COLS):
        c = Cv(kind)
        r = root("%s - %s" % (nm, {"phone": "phone 874x402", "small": "phone 640x300", "desktop": "desktop 1280x720"}[kind]), c, x, y,
                 labels[nm][kind])
        if fn is None: hud(r, c)
        else: fn(r, c)

y = 60 + 4 * PITCH
c = Cv("phone"); r = root("05 Moment NEW ENTRY - phone 874x402", c, 0, y,
                          "05 MOMENT  874 x 402: after a FIRST win, in the boss-beaten banner's place: NEW IN THE BOOK + NEW ENTRY stamp (2.5 s); the Book tile pops NEW. Never in a fight, never a modal.")
moment_new_entry(r, c)
c = Cv("small"); r = root("05 Moment NEW ENTRY - phone 640x300", c, COLS[1], y, "05 MOMENT  640 x 300 (real px): the same strip; it clears both columns.")
moment_new_entry(r, c)
c = Cv("phone"); r = root("05 Moment claim - phone 874x402", c, COLS[2], y,
                          "05 MOMENT  874 x 402: CLAIM pressed: card stamped CLAIMED, +$5K pops, cash flies to the cash counter; a 6 / 6 zone adds the ribbon.")
moment_claim(r, c)

notes_frame(0, 60 + 5 * PITCH)
add("page.select", index=0)
json.dump(cmds, open(sys.argv[1], "w"))
print(len(cmds), "commands")
