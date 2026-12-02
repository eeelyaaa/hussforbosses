"""M8 screen mockups for the planning session (gui-designer, 2026-12-02). Builds team/requirements/m8-look/screens/m8-screens.figcraft.

Run (Git Bash, from this folder):  bash rebuild_m8.sh   then   bash export.sh m8-screens m8
Reuses the Boss Book v2 helpers (build_book_v2.py: canvases, HUD, dim, pictures, tags) and the UI kit's kitlib (palette, stud tile,
buttons, chips, panel, wells, prompt). Canvases: 874 x 402 design frame; 640 x 300 in REAL px (HUD at UIScale 0.732 with the 14 px floor,
screens at touch fit 1.0); desktop 1280 x 720 = the 1165 x 655 design canvas at 1.0986. Every number marked EXAMPLE is a placeholder for the
game-designer's spec; cream squares are labelled placeholder slots for icons that do not exist yet (listed in the README).
Pictures are real renders (assets-src/renders) and real bag renders (m7-look/bags/bags_row.png); nothing is drawn as art.
"""
import json, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_book_v2 as bb
from build_book_v2 import *          # noqa: F401,F403  (kitlib helpers come through it)
import kitlib as k

ICONS = bb.ICONS
for key, f in (("a/bag", "bagPanel.png"), ("a/extraSpots", "extraSpots.png"), ("a/autoPunch", "autoPunch.png"), ("a/pickUp", "pickUp.png"),
               ("a/place", "place.png"), ("a/strength", "punchStrength.png"), ("a/fastCarry", "fastCarry.png"), ("a/run", "run.png"),
               ("a/swap", "swap.png"), ("a/starterPack", "starterPack.png")):
    k.P[key] = [ICONS + f, 256, 256]

EPIC = 3                               # tier index 0..5
NOTE_INK = "#4A5263"
GRASS, GRASS2, SKY2 = "#8FD13B", "#6CCB3F", "#8CCBEF"


# ------------------------------------------------------------------------------------------ shared pieces
def modal(r, c, title, icon=None, head="blue", sizes=None, name=None):
    """A kit panel centred in the room each canvas leaves (clear of Roblox's top bar, inside the HUD columns' reach)."""
    sz = sizes or {"phone": (754, 338), "small": (516, 284), "desktop": (900, 500)}
    pw, ph = sz[c.kind]
    if c.kind == "phone":   rx0, ry0, rx1, ry1 = 60, 56, 814, 394
    if c.kind == "small":   rx0, ry0, rx1, ry1 = 116, 8, 632, 292
    if c.kind == "desktop": rx0, ry0, rx1, ry1 = 0, 70, c.W, 640
    x = rx0 + (rx1 - rx0 - pw) / 2.0
    y = ry0 if c.kind != "desktop" else ry0 + (ry1 - ry0 - ph) / 2.0
    f = panel(r, name or ("Modal/" + title), x, y, pw, ph, title, title_icon=icon, head=head)
    return f, pw, ph


def screen(r, c):
    """HUD under a dim (a modal screen is open)."""
    hud(r, c, book_badge=None, quiet=True); dim(r, c)


def kcard(parent, name, x, y, w, h, fill=None, studded=True):
    f = F(parent, name, x, y, w, h)
    R(f, "Card (panel grey + stud tile)", 0, 0, w, h, fill or COL["panel"], sw=3, studded=studded, shadow=4)
    return f


def head_well(parent, x, y, w, h, icon, title, text, size=14):
    """A white well with an icon + an ink heading, a rule, and body text (the rebirth screen's column)."""
    f = F(parent, "Well/" + title, x, y, w, h, clip=True)
    R(f, "Well", 0, 0, w, h, WHITE, sw=2)
    if icon: I(f, icon, 24, 8, 5)
    T(f, title, 38 if icon else 8, 7, 14, INK, ol=False, name="TextLabel/Head")
    R(f, "Rule (ink)", 8, 30, w - 16, 2, INK, r=0)
    body(f, text, 8, 36, w - 16, size=size)
    return f


def red_badge(parent, x, y, word, rot=-12):
    bd = row(parent, "Badge %s (Kit.Badge, Huss red, tilted, pops in)" % word, x, y, None, 22, pad=[0, 5, 0, 5], fill=COL["red"], stroke=INK,
             strokeWeight=2, strokeAlign="outside", cornerRadius=4, sizingH="hug", rotation=rot)
    T(bd, word, size=14)
    return bd


def boss_tile(parent, name, x, y, w, h, cid, tier, lines=(), fused=False, star=False, big=False):
    """A boss card in the kit's manner: tier colour, smooth, the real render, a line of text under it."""
    f = F(parent, "BossCard/" + name, x, y, w, h)
    R(f, "Fill (tier colour, smooth)", 0, 0, w, h, TIERS[tier][1], sw=4 if big else 3, shadow=5 if big else 4)
    lh = 20 * len(lines)
    ps = min(w - 12, h - 12 - lh)
    R(f, "Ground (light well)", 6, 6, w - 12, h - 12 - lh, "#EEF2F7", r=3, sw=2)
    I(f, "c/" + cid, ps - 4, (w - ps) / 2 + 2, 6 + (h - 12 - lh - ps) / 2 + 2, name="ImageLabel/Render " + cid)
    yy = h - 6 - lh
    for ln in lines:
        rr = row(f, "Line", 0, yy, w, 20, gap=4)
        if isinstance(ln, tuple):
            for it in ln:
                if it == "chip": chip(rr, tier, pad=4)
                elif it == "fused": tag_w(rr, "FUSED", "ph/fused")
                elif it == "star": star_tag(rr)
                else: T(rr, it, size=14)
        else:
            T(rr, ln, size=14)
        yy += 20
    if fused: I(f, "ph/fused", 30 if big else 24, w - (36 if big else 28), -8, name="ImageLabel/FusedMark (PLACEHOLDER: new icon)")
    if star: star_mark(f, w - 30, -8, 26)
    return f


def world_bg(r, c, ground=GRASS, horizon=0.46):
    """A plain hub stand-in behind world mockups: sky and grass (scale 1, real px)."""
    s = k.S; k.set_scale(1.0)
    node("rectangle", r, "Sky (stand-in)", 0, 0, c.pw, c.ph, fill=SKY2)
    node("rectangle", r, "Grass (stand-in for the hub)", 0, c.ph * horizon, c.pw, c.ph * (1 - horizon), fill=ground)
    k.set_scale(s)


def tile_xy(c, n):
    """Where hud() puts a right-column tile n (0 BOOK, 1 REWARDS, 2 REBIRTH), in the HUD's design units."""
    rx = c.W - 16 - 56
    ry = 64 if c.kind != "desktop" else (c.H - 3 * 74) / 2
    if c.kind == "small" and n == 2: return rx - 92, ry
    return rx, ry + n * 74


# ------------------------------------------------------------------------------------------ 1. rebirth perks
PERKS = [("CASH FLOW", "ph/perk_cash", "LEVEL 1 > 2", "+10% cash from every boss you own."),
         ("HEAVY HANDS", "ph/perk_power", "LEVEL 0 > 1", "+10% Power from every bag punch."),
         ("QUICK CARRY", "ph/perk_carry", "LEVEL 0 > 1", "Carry bosses 8% faster.")]


def perk_pick(r, c):
    """After the rebirth card (and on join while picks are owed): pick one of three. One tap on PICK takes it; X = later (picks stay owed)."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    f, pw, ph = modal(r, c, "PICK A PERK", "a/rebirth")
    T(f, "1 OF 2 PICKS", pw - 42 - (150 if not small else 136), 12, 16 if not small else 14, name="TextLabel/Owed (on the header studs)")
    y0 = 54
    if not small:
        T(f, "Pick one. It stays with you through every rebirth.", 12, 54, 16, name="TextLabel/Lead (on the studs)")
        y0 = 84
    cw = (pw - 20 - 20) / 3.0
    ch = ph - y0 - 10
    ic = 52 if not small else 40
    for i, (nm, icon, lv, txt) in enumerate(PERKS):
        cx = 10 + i * (cw + 10)
        cf = kcard(f, "PerkCard/%s%s" % (nm, " (gamepad selection: white 4 px ring)" if i == 0 else ""), cx, y0, cw, ch)
        if i == 0:
            R(cf, "SelectionRing (white, 4 px; the gamepad's focus)", -6, -6, cw + 12, ch + 12, "#00000000", r=6,
              stroke=WHITE, strokeWeight=4, strokeAlign="center")
        I(cf, icon, ic, 8, 8, name="ImageLabel/PerkIcon (PLACEHOLDER: new icon)")
        T(cf, nm, ic + 14, 10 if not small else 8, 18 if not small else 16, w=cw - ic - 20, name="TextLabel/PerkName")
        ly = ic + 16
        T(cf, lv, 10, ly, 16 if not small else 14, name="TextLabel/Level (on the studs)")
        ex_tag(cf, cw - 82, ch - (48 if not small else 44) - 30)
        wy = ly + (28 if not small else 24)
        bh = 48 if not small else 44
        wh = ch - wy - bh - 14
        wl = F(cf, "Body (white well)", 8, wy, cw - 16, wh)
        R(wl, "Well", 0, 0, cw - 16, wh, WHITE, sw=2)
        body(wl, txt, 8, 6, cw - 32, size=14 if not big else 16)
        button(cf, "Pick (green: takes it now)", 8, ch - bh - 8, cw - 16, bh, "green", [("t", "PICK", 18)],
               state="hover" if i == 0 else "default")
        if big: keycap(cf, cw - 36, ch - bh - 18, "A", w=24)


def perks_owed(r, c):
    """First join after perks ship, for a player who already rebirthed: a strip (not a modal), the REBIRTH tile's badge shows the count."""
    hud(r, c, book_badge=None)
    tx, ty = tile_xy(c, 2)
    red_badge(r, tx - 24, ty - 12, "2")
    W = c.W
    bw = 430
    bx, by = (W - bw) / 2, 64
    f = F(r, "PerksOwedStrip (zone strip manner: plate blue, studded; stays 8 s, the badge stays until picked)", bx, by, bw, 58)
    R(f, "Plate (plate blue + stud tile)", 0, 0, bw, 58, COL["blue"], sw=3, studded=True, shadow=4)
    I(f, "ph/perks", 46, 6, 6, name="ImageLabel/PerksIcon (PLACEHOLDER: new icon)")
    T(f, "2 PERK PICKS WAITING", 60, 6, 16, name="TextLabel/Line1")
    T(f, "One per rebirth you made", 60, 30, 14, name="TextLabel/Line2")
    button(f, "Pick (green; gamepad: the REBIRTH tile's key opens the same pick)", bw - 108, 6, 100, 46, "green", [("t", "PICK", 18)], lip=4)
    if c.kind == "desktop": keycap(f, bw - 22, 34, "N")


def rebirth_v2(r, c):
    """The live rebirth screen (Ui/Rebirth) with two new strips: YOUR PERKS and the Star boss odds. YOU GET gains '+1 perk pick'."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    f, pw, ph = modal(r, c, "REBIRTH 3", "a/rebirth")
    x0, w = 10, pw - 20
    y = 54
    hb = 36 if not small else 34
    if big: hb = 44
    hp = F(f, "Headline (plate blue band: the YOU GET numbers in hero type)", x0, y, w, hb)
    R(hp, "Plate", 0, 0, w, hb, COL["blue"], sw=3, studded=True)
    hs = 22 if not small else 18
    T(hp, "BAG POWER x4", 12, (hb - hs * 1.25) / 2, hs, name="TextLabel/Power")
    T(hp, "+1 SPOT", 0, (hb - 16 * 1.25) / 2, 16, w=w, align="center", name="TextLabel/Spot")
    T(hp, "CASH x2.5", 0, (hb - hs * 1.25) / 2, hs, w=w - 12, align="right", name="TextLabel/Cash")
    y += hb + 6
    bh_ = 22 if not big else 28
    bar(f, "PowerBar (ready: full)", x0, y, w, bh_, 1.0, COL["blue"], label="POWER 380M / 350M")
    y += bh_ + 6
    colH = {"phone": 106, "small": 58, "desktop": 170}[c.kind]
    cols = F(f, "Columns (scroll when short: REL-UI-SMALL-1)", x0, y, w, colH, clip=True)
    cw = (w - 16 - (10 if not big else 0)) / 3.0
    texts = [("swap", "REBIRTH RESETS", "Your Power\nYour cash and pad cash\nPunch Strength, Speed and every upgrade\nEvery boss you beat"),
             ("a/locked", "YOU KEEP", "Your passes\nYour 12 spin tickets\nYour bought bosses\nYour Boss Book and your perks"),
             ("a/upgrade", "YOU GET", "Bag Power x4\nBoss income x2.5\n+1 boss spot (13 spots)\n+1 PERK PICK")]
    for i, (ic, hd, tx) in enumerate(texts):
        head_well(cols, i * (cw + 8), 0, cw, colH + (60 if not big else 0), "a/swap" if ic == "swap" else ic, hd, tx)
    if not big:
        R(f, "ScrollBar (ink, 8 px: the columns scroll)", pw - 10 - 6, y + 2, 6, colH * 0.6, INK, r=3)
    y += colH + 6
    sh = 44 if not big else 52
    pwid = w * (0.60 if not small else 0.56)
    pk = F(f, "YourPerks (white well; NEW)", x0, y, pwid, sh)
    R(pk, "Well", 0, 0, pwid, sh, WHITE, sw=2)
    pr = row(pk, "Row", 8, 0, pwid - 16, sh, gap=6, main="min")
    T(pr, "YOUR PERKS" if not small else "PERKS", size=14, color=INK)
    for icon, lv in (("ph/perk_cash", "CASH FLOW 1" if not small else "1"), ("ph/perk_power", "HEAVY HANDS 1" if big else "1")):
        cc = row(pr, "PerkChip", None, None, None, 30, gap=3, pad=[0, 6, 0, 3], fill="#EEF2F7", stroke=INK, strokeWeight=2,
                 strokeAlign="outside", cornerRadius=4, sizingH="hug")
        I(cc, icon, 26); T(cc, lv, size=14, color=INK)
    T(pr, "+1 TO PICK", size=14, color=COL["green"], name="TextLabel/Owed after this rebirth")
    sx = x0 + pwid + 8
    sw_ = w - pwid - 8
    so = F(f, "StarOdds (white well; NEW)", sx, y, sw_, sh)
    R(so, "Well", 0, 0, sw_, sh, WHITE, sw=2)
    sr = row(so, "Row", 6, 0, sw_ - 12, sh, gap=5, main="min")
    I(sr, "ph/star", 30, name="ImageLabel/StarMark (PLACEHOLDER)")
    if small:
        T(sr, "STAR 4% > 5%", size=14, color=INK)
    else:
        col_ = row(sr, "Col", None, None, sw_ - 50, sh - 6, gap=0, vertical=True, cross="min")
        T(col_, "STAR BOSS CHANCE", size=14, color=INK)
        T(col_, "4% NOW  >  5% NEXT" + ("  (TOP 10%)" if big else ""), size=14, color=INK, weight="Bold", ol=False)
    ex_tag(f, sx + sw_ - 66, y - 8)
    y += sh + 6
    bw = 236 if not small else 200
    btn_h = min(48, ph - y - 4)
    button(f, "Rebirth (white: opens the confirm, as live)", (pw - bw) / 2, y, bw, btn_h, "white", [("i", "a/rebirth", 28), ("t", "REBIRTH", 18)])


# ------------------------------------------------------------------------------------------ 2. star bosses
def pad_with_label(r, c, x, y, cid, name, star=None, s=110):
    """A placed boss on its pad with the live world level label (LV n + name; sized in studs, shrinks with distance)."""
    R(r, "Pad (stand-in)", x - s * 0.6, y + s * 0.82, s * 1.2, s * 0.16, "#C9CED8", r=3, sw=2)
    I(r, "c/" + cid, s, x - s / 2, y - s * 0.12, name="ImageLabel/" + name + " (render)")
    lw = 150 if not star else 168
    lb = F(r, "WorldLabel (studs; panel grey plate 0.8)", x - lw / 2, y - s * 0.12 - 34, lw, 28)
    R(lb, "Plate (panel grey, 20% see-through)", 0, 0, lw, 28, "#B4BBC6CC", sw=2)
    rr = row(lb, "Row", 0, 0, lw, 28, gap=4)
    if star == "A": I(rr, "ph/star", 22, name="ImageLabel/StarMark (option A: a new mark; PLACEHOLDER)")
    if star == "B": I(rr, "a/star", 22, name="ImageLabel/StarMark (option B: the existing rebirth star icon)")
    T(rr, "LV 4", size=14, color=COL["yellow"]); T(rr, name, size=14)


def star_pads(r, c):
    world_bg(r, c)
    hud(r, c, book_badge=None, quiet=True)
    W, H = c.W, c.H
    y = H * 0.48
    pad_with_label(r, c, W * 0.29, y, "z4_t4", "Frost Byte")
    pad_with_label(r, c, W * 0.51, y, "z4_t4", "Frost Byte", star="A")
    pad_with_label(r, c, W * 0.73, y, "z4_t4", "Frost Byte", star="B")
    for xx, t in ((0.29, "normal"), (0.51, "STAR, option A:\na new star mark"), (0.73, "STAR, option B: the\nrebirth star icon")):
        ann(r, t, W * xx - 70, y + 110 * 1.02, 140, color=INK, size=11)
    ann(r, "The model's own star look (shine, outline) is the animator-vfx and art-director's, with agenda item BASE-RARITY-2.",
        W * 0.26, H - 58, W * 0.52, color=INK, size=11)


def boss_panel_star(r, c):
    """The live boss panel (Ui/BossPanel) for a Star boss: the mark before the name, the STAR tag, 'x2 STAR' beside the income."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    f, pw, ph = modal(r, c, "FROST BYTE", "ph/star")
    lw = {"phone": 250, "small": 160, "desktop": 320}[c.kind]
    lh = ph - 54 - 10
    pw_ = F(f, "PictureWell (light, ink outline)", 10, 54, lw, lh)
    R(pw_, "Well", 0, 0, lw, lh, "#D7DCE3", sw=3)
    b = min(lw - 20, lh - 50)
    I(pw_, "c/z4_t4", b, (lw - b) / 2, 8, name="ImageLabel/Render z4_t4")
    star_mark(pw_, lw - 40, 8, 30)
    cr = row(pw_, "ChipRow", 0, lh - 34, lw, 24, gap=6)
    chip(cr, EPIC, pad=6); star_tag(cr)
    rx = 10 + lw + 12
    rw = pw - rx - 10
    y = 54
    zr = row(f, "Where (on the studs)", rx, y, rw, 24, gap=8, main="min")
    T(zr, "ZONE 4  ICE BLOCKS" if not small else "ZONE 4", size=16 if not small else 14)
    chip(zr, EPIC)
    y += 30
    T(f, "LEVEL 3", rx, y, 16 if not small else 14, name="TextLabel/Level")
    if small: level_pips(f, rx + 74, y + 3, 3, size=9, gap=3)
    else: level_pips(f, rx + 92, y + 3, 3, size=12 if not big else 14, gap=3)
    y += 28
    wh = {"phone": 84, "small": 66, "desktop": 130}[c.kind]
    wl = F(f, "Income (white well)", rx, y, rw, wh)
    R(wl, "Well", 0, 0, rw, wh, WHITE, sw=3)
    isz = 44 if not small else 34
    I(wl, "a/cash", isz, 10, (wh - isz) / 2)
    cx = 10 + isz + 10
    T(wl, "Earns now", cx, wh / 2 - 26, 14 if small else 16, INK, ol=False, weight="Bold")
    nr = row(wl, "Now", cx, wh / 2 - 4, 170, 28, gap=6, main="min")
    T(nr, "$6.00/s", size=22 if not small else 18, color=INK, ol=False)
    sx2 = row(nr, "Tag/x2 STAR (white chip + mark)", None, None, None, 22, gap=3, pad=[0, 5, 0, 3], fill=WHITE, stroke=INK, strokeWeight=2,
              strokeAlign="outside", cornerRadius=4, sizingH="hug")
    I(sx2, "ph/star", 18); T(sx2, "x2", size=14, color=INK)
    if not small:
        ax = rw * 0.62
        I(wl, "p/icon-up", 32, ax, (wh - 32) / 2)
        T(wl, "After", ax + 40, wh / 2 - 26, 16, INK, ol=False, weight="Bold")
        T(wl, "$7.00/s", ax + 40, wh / 2 - 4, 22, INK, ol=False)
    y += wh + 8
    uh = 52 if not small else 46
    button(f, "Upgrade (green, cash)", rx, y, rw, uh, "green", [("i", "a/cash", 30), ("t", "UPGRADE", 20 if not small else 16), ("t", "$102", 20 if not small else 16)])
    y += uh + 8
    button(f, "PickUp (white)", rx, y, min(200, rw * 0.5), min(48, ph - y - 8), "white", [("i", "a/pickUp", 28), ("t", "PICK UP", 16)])


# ------------------------------------------------------------------------------------------ 3. fusion
def fusion_confirm(r, c):
    """At the machine, after the third boss is carried in: what goes in, what comes out, what is lost. FUSE is alarm orange (cannot undo)."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    f, pw, ph = modal(r, c, "FUSION MACHINE", "ph/fusion")
    y = 54
    T(f, "3 IN, 1 OUT", pw - 42 - (130 if not small else 112), 12, 16 if not small else 14, name="TextLabel/Lead (on the header studs)")
    if big:
        T(f, "3 FROST BYTE IN, 1 FUSED FROST BYTE OUT", 0, y, 18, w=pw, align="center", name="TextLabel/Lead (on the studs)")
        y += 30
    K = {"phone": 0.9, "small": 0.64, "desktop": 1.5}[c.kind]
    cw, chh = 104 * K, 122 * K
    rw_, rh_ = 150 * K, 140 * K
    pg, ag = 22 * K, 50 * K
    tot = 3 * cw + 2 * pg + ag + rw_
    x = (pw - tot) / 2
    for i, lv in enumerate((4, 2, 1)):
        boss_tile(f, "In %d (LV %d)" % (i + 1, lv), x, y + (rh_ - chh) / 2, cw, chh, "z4_t4", EPIC, lines=("LV %d" % lv,))
        x += cw
        if i < 2:
            T(f, "+", x, y + rh_ / 2 - 18, 26, w=pg, align="center", name="TextLabel/Plus"); x += pg
    I(f, "i/arrow-white", ag - 10, x + 5, y + rh_ / 2 - (ag - 10) / 2, name="ImageLabel/Arrow (kit block arrow)")
    x += ag
    boss_tile(f, "Out (FUSED, bigger)", x, y, rw_, rh_, "z4_t4", EPIC, lines=(("fused", "LV 1"),), fused=True, big=True)
    ex_tag(f, x + rw_ - 30, y + rh_ - 4, "SIZE EXAMPLE")
    y += rh_ + 10
    bh = 48 if not small else 44
    wh = ph - y - bh - 16
    ww = (pw - 30) / 2.0
    lose = "These 3 Frost Byte and their levels (4, 2, 1). Their pad cash is collected first."
    get = "1 Fused Frost Byte at level 1: 1.5x bigger, earns x3.5 of a level 1 (example)."
    if small:
        lose = "These 3 and their levels (4, 2, 1)."
        get = "1 Fused Frost Byte, LV 1, earns x3.5 (example)."
    head_well(f, 10, y, ww, wh, "a/locked", "YOU LOSE", lose, size=14 if not big else 16)
    head_well(f, 20 + ww, y, ww, wh, "a/upgrade", "YOU GET", get, size=14 if not big else 16)
    y += wh + 6
    button(f, "Cancel (white: the 3 bosses come back out)", 10, y, ww, bh, "white", [("t", "CANCEL", 18)])
    button(f, "Fuse (alarm orange: cannot be undone)", 20 + ww, y, ww, bh, "orange", [("i", "ph/fusion", 28), ("t", "FUSE", 18)])
    if big:
        keycap(f, 10 + ww - 34, y + 30, "B"); keycap(f, 20 + 2 * ww - 34, y + 30, "A")


def fusion_result(r, c):
    """The result moment at the machine: the fused boss pops out (a card over an impact star, 1.2 s), then lands on the player's head
    to carry home like any won boss. The strip names it. Not a modal."""
    hud(r, c, book_badge=None)
    W, H = c.W, c.H
    bw = 400
    bx, by = (W - bw) / 2, 64
    f = F(r, "FusedStrip (plate blue, studded; the boss-beaten banner's place)", bx, by, bw, 58)
    R(f, "Plate (plate blue + stud tile)", 0, 0, bw, 58, COL["blue"], sw=3, studded=True, shadow=4)
    t = F(f, "Thumb (tier colour)", 6, 5, 48, 48)
    R(t, "Fill", 0, 0, 48, 48, TIERS[EPIC][1], sw=2)
    I(t, "c/z4_t4", 42, 3, 3)
    T(f, "FUSED! CARRY IT HOME", 64, 6, 16, name="TextLabel/Line1")
    cr = row(f, "Line2", 64, 30, bw - 70, 22, gap=6, main="min")
    T(cr, "Frost Byte", size=14); chip(cr, EPIC, pad=4); tag_w(cr, "FUSED", "ph/fused")
    cx, cy = W * 0.40, H * 0.58
    d = 190
    node("star", r, "ImpactStar (flash yellow, 8 points; the kit's hit star, 0.2 s)", cx - d / 2, cy - d / 2, d, d, fill=COL["yellow"],
         stroke=INK, strokeWeight=3, strokeAlign="outside", strokeJoin="round", pointCount=8, innerRadius=0.72)
    boss_tile(r, "Reveal (pops 0.6 > 1.15 > 1, then flies to the head)", cx - 62, cy - 72, 124, 144, "z4_t4", EPIC,
              lines=(("fused", "LV 1"),), fused=True, big=True)
    ann(r, "then it lands on your head: carry it home and place it", cx - 90, cy + 106, 180, color=INK, size=11)


# ------------------------------------------------------------------------------------------ 4. bag upgrades
def bag_panel_v2(r, c):
    """The live bag panel (Ui/BagPanel, M5 P5) with a POWER MILESTONES well between the bag hero and the Auto Punch row."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    sz = {"phone": (660, 338), "small": (516, 284), "desktop": (780, 360)}
    f, pw, ph = modal(r, c, "PUNCHING BAG", "a/bag", sizes=sz)
    body_ = F(f, "Body (scrolls)", 0, 50, pw, ph - 54, clip=True)
    x0, w = 10, pw - 20
    y = 4
    hh = 92 if not small else 86
    hero = F(body_, "BagHero (white well, live)", x0, y, w, hh)
    R(hero, "Well", 0, 0, w, hh, WHITE, sw=3)
    lw = 200 if not small else 128
    T(hero, "LAVA BAG  TIER 5 / 6" if not small else "LAVA BAG 5 / 6", 12, 6, 16 if not small else 14, INK, w=lw, ol=False, name="TextLabel/Title")
    T(hero, "x20.0", 12, 28, 26 if not small else 22, COL["red"], name="TextLabel/Big (hero)")
    if not small: body(hero, "per huss", 12, 64, lw)
    uw = 140 if not small else 128
    mx = lw + 22
    mw = w - mx - uw - 20
    bar(hero, "NextBar (plate blue)", mx, 10, mw, 22, 0.4, COL["blue"], label="STRENGTH 22 / 26")
    body(hero, "Next: Star Bag at Punch Strength level 26.", mx, 38, mw)
    button(hero, "Upgrades (white: opens Upgrades)", w - uw - 10, (hh - 48) / 2, uw, 48, "white", [("i", "a/upgrade", 26), ("t", "UPGRADES", 14 if small else 16)])
    y += hh + 6
    mh = 102 if not small else 96
    ms = F(body_, "PowerMilestones (white well; NEW)", x0, y, w, mh)
    R(ms, "Well", 0, 0, w, mh, WHITE, sw=3)
    pb = 44 if not small else 36
    bf = F(ms, "Looks (the art-director's bag-upgrade renders, m8-look board 4: worn on top of the tier bag; now > next)", 8, 6, 2 * pb + 26, mh - 12)
    R(bf, "Now (light well)", 0, 0, pb, mh - 12, "#EEF2F7", r=3, sw=2)
    nb_ = F(bf, "NowClip", 0, 0, pb, mh - 12, clip=True)
    I(nb_, "c/bagup5", mh - 14, (pb - (mh - 14)) / 2.0, 0, name="ImageLabel/Bag now (Lava Bag +1 bronze bands)")
    I(bf, "i/arrow-white", 18, pb + 4, (mh - 12) / 2 - 9)
    R(bf, "Next (light well)", pb + 26, 0, pb, mh - 12, "#EEF2F7", r=3, sw=2)
    xb_ = F(bf, "NextClip", pb + 26, 0, pb, mh - 12, clip=True)
    I(xb_, "c/bagup6", mh - 14, (pb - (mh - 14)) / 2.0, 0, name="ImageLabel/Bag next (Lava Bag +2 steel bands)")
    tx = 8 + 2 * pb + 26 + 12
    tw = w - tx - 10
    T(ms, "BAG UPGRADE +1 / +3" if not small else "UPGRADE +1 / +3", tx, 6, 16 if not small else 14, INK, ol=False)
    bar(ms, "BestPowerBar (cash green: it fills from your best Power ever)", tx, 30, tw, 22, 0.42, COL["green"], label="BEST POWER 4.2M / 10M")
    rr = row(ms, "Reward row", tx, 58, tw, 30, gap=6, main="min")
    T(rr, "AT 10M:", size=14, color=INK)
    tag_w(rr, "COMBO x2", "ph/combo")
    if not small: tag_w(rr, "STEEL BANDS", "a/bag")
    ex_tag(ms, w - 72, mh - 18)
    y += mh + 6
    ah = 66
    ar = F(body_, "AutoPunch row (live; the body scrolls)", x0, y, w, ah)
    R(ar, "Well", 0, 0, w, ah, WHITE, sw=3)
    I(ar, "a/autoPunch", 44, 10, 11)
    T(ar, "AUTO PUNCH", 66, 6, 16, INK, ol=False)
    body(ar, "The bag punches itself while you stand on your bag pad.", 66, 28, w - 66 - 140)
    R(ar, "Toggle (on; live switch)", w - 110, 16, 80, 36, COL["green"], r=6, sw=3)
    R(ar, "Knob", w - 70, 18, 38, 32, WHITE, r=4, sw=2)
    if not big:
        R(f, "ScrollBar (ink: the body scrolls)", pw - 8, 60, 5, (ph - 70) * 0.7, INK, r=3)


# ------------------------------------------------------------------------------------------ 5. bigger base (M8b)
def sign(r, x, y, w, locked):
    """The sign at the plot's back edge: a SurfaceGui on a board, sized in STUDS (it shrinks with distance like the world)."""
    h = 132
    R(r, "Post L (fence post brown)", x + 18, y + h - 6, 12, 60, "#8B5A36", r=1, sw=2)
    R(r, "Post R", x + w - 30, y + h - 6, 12, 60, "#8B5A36", r=1, sw=2)
    f = F(r, "Sign (SurfaceGui in studs; %s)" % ("locked until rebirth 1" if locked else "unlocked"), x, y, w, h)
    R(f, "Board (white + stud tile)", 0, 0, w, h, WHITE, sw=3, studded=True, shadow=4)
    R(f, "Header (plate blue)", 0, 0, w, 34, COL["blue"], r=[4, 4, 0, 0], studded=True)
    hr = row(f, "Title", 0, 0, w, 34, gap=6)
    I(hr, "ph/base", 28); T(hr, "BIGGER BASE", size=18)
    T(f, "+10 BOSS SPOTS", 0, 40, 16, INK, w=w, align="center", ol=False)
    rr = row(f, "Prices", 0, 66, w, 30, gap=6)
    if locked:
        I(rr, "a/locked", 24); T(rr, "REBIRTH 1", size=14, color=INK)
    else:
        I(rr, "a/cash", 26); T(rr, "$2.5B", size=18, color=COL["green"])
    T(rr, "OR", size=14, color=INK, weight="Bold", ol=False)
    gc = row(rr, "Robux chip (shop gold)", None, None, None, 28, pad=[0, 8, 0, 8], fill=COL["gold"], stroke=INK, strokeWeight=2,
             strokeAlign="outside", cornerRadius=4, sizingH="hug")
    T(gc, "R$ 599", size=16, color=INK)
    T(f, "Kept through rebirth", 0, 102, 14, INK, w=w, align="center", ol=False, weight="Bold")
    return f


def base_sign(r, c, locked=False):
    world_bg(r, c, horizon=0.56)
    W, H = c.W, c.H
    fy = H * 0.58
    for i in range(14):
        R(r, "FencePost", 40 + i * (W - 80) / 13.0, fy - 26, 10, 40, "#8B5A36", r=1, sw=2)
    R(r, "FenceRail", 30, fy - 18, W - 60, 8, "#DDA75E", r=1, sw=2)
    R(r, "FenceRail", 30, fy - 2, W - 60, 8, "#DDA75E", r=1, sw=2)
    sw_ = 260 if c.kind != "small" else 330
    sx = (W - sw_) / 2 + (0 if c.kind != "desktop" else -60)
    sign(r, sx, fy - 150, sw_, locked)
    ex_tag(r, sx + sw_ - 20, fy - 30, "PRICES EXAMPLE")
    I(r, "c/z3_t3", 70, W * 0.20, H * 0.66, name="ImageLabel/REFERENCE a placed boss (render)")
    I(r, "c/z2_t4", 70, W * 0.56, H * 0.70, name="ImageLabel/REFERENCE a placed boss (render)")
    hud(r, c, book_badge=None)
    if c.kind == "desktop":
        prompt(r, "Prompt (keyboard: E; gamepad shows X)", sx + sw_ + 20, fy - 40, 200, "E", "BIGGER BASE")
    else:
        prompt(r, "Prompt (touch: the action's icon on the ink plate; under the sign, clear of the Huss button)", sx + (sw_ - 184) / 2, fy + 22, 184,
               None, "BIGGER BASE", icon="ph/base")
    ann(r, "behind the fence: the 34 studs of terraces, closed until bought", W * 0.30, H - 44, W * 0.4, color=INK, size=11)


def base_panel(r, c, locked=False):
    """What the prompt (or the sign) opens: what it adds and both routes. Cash is greyed with its reason until rebirth 1; Robux is open."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    sz = {"phone": (660, 320), "small": (516, 284), "desktop": (780, 440)}
    f, pw, ph = modal(r, c, "BIGGER BASE", "ph/base", sizes=sz)
    lw = {"phone": 250, "small": 170, "desktop": 320}[c.kind]
    lh = ph - 54 - 10
    pic_ = F(f, "PLACEHOLDER picture: a capture of the expanded plot (example B), taken once M8b is built", 10, 54, lw, lh)
    R(pic_, "Block (neutral placeholder)", 0, 0, lw, lh, "#E4E8EE", r=3, sw=3)
    T(pic_, "Expanded plot", 0, lh / 2 - 24, 14, INK, w=lw, align="center", ol=False, weight="Bold", name="ANNOTATION/name")
    ann(pic_, "capture of the real plot (example B, 27 spots), taken after M8b's build", 8, lh / 2 - 2, lw - 16)
    rx = 10 + lw + 12
    rw = pw - rx - 10
    y = 54
    wh = 76 if not small else 70
    wl = F(f, "What it adds (white well)", rx, y, rw, wh)
    R(wl, "Well", 0, 0, rw, wh, WHITE, sw=2)
    body(wl, "+10 boss spots (27 in all) on terraces at the back of your plot. Kept through rebirth." if not small else
         "+10 boss spots (27 in all) at the back of your plot. Kept on rebirth.", 8, 6, rw - 16, size=14 if not big else 16)
    y += wh + 8
    if locked:
        lr = row(f, "Locked line (on the studs)", rx, y, rw, 26, gap=6, main="min")
        I(lr, "a/locked", 24); T(lr, "CASH: AFTER REBIRTH 1", size=14)
    else:
        T(f, "WITH CASH", rx, y + 2, 14, name="TextLabel/Route 1")
    y += 28
    bh = 48 if not small else 44
    button(f, "BuyCash (green; disabled with its reason while locked)", rx, y, rw, bh, "green",
           [("i", "a/cash", 28), ("t", "$2.5B", 18)] if not locked else [("i", "a/locked", 24), ("t", "REBIRTH 1 FIRST", 16)],
           state="disabled" if locked else "default")
    ex_tag(f, rx + rw - 70, y - 8)
    y += bh + 8
    T(f, "WITH ROBUX, RIGHT NOW", rx, y, 14, name="TextLabel/Route 2")
    y += 22
    button(f, "BuyRobux (shop gold: Robux)", rx, y, rw, min(bh, ph - y - 8), "gold", [("t", "R$ 599", 18)])
    ex_tag(f, rx + rw - 70, y - 8)
    if big:
        keycap(f, rx + rw - 30, y + 26, "A")


def shop_v2(r, c, owned=False):
    """The live shop (Ui/Shop) with the new BIGGER BASE pass card beside Extra Spots. Gold header (the shop's), cards in the kit's manner."""
    screen(r, c)
    small, big = c.kind == "small", c.kind == "desktop"
    sz = {"phone": (720, 338), "small": (516, 284), "desktop": (900, 500)}
    f, pw, ph = modal(r, c, "SHOP", "a/shop", head="gold", sizes=sz)
    T(f, "PASSES: BOUGHT ONCE, KEPT THROUGH REBIRTH" if not small else "PASSES: KEPT THROUGH REBIRTH", 12, 54, 16 if not small else 14,
      name="TextLabel/Section (on the studs)")
    cards = [("EXTRA\nSPOTS", "a/extraSpots", "+2 boss spots.", "R$ 249", False),
             ("BIGGER\nBASE", "ph/base", "+10 spots on terraces at the back of your plot. Opens at once, no rebirth needed.", "R$ 599", True),
             ("AUTO\nPUNCH", "a/autoPunch", "The bag punches itself while you stand on its pad.", "OWNED", False)]
    n = 3 if not small else 2
    cw = (pw - 20 - 10 * (n - 1) - 12) / n
    ch = ph - 84 - 6 + (40 if not big else 0)
    area = F(f, "Cards (ScrollingFrame)", 0, 74, pw - 12, ph - 80, clip=True)
    for i in range(n):
        nm, ic, txt, price, new = cards[i]
        cx = 10 + i * (cw + 10)
        cf = kcard(area, "Card/" + nm.replace("\n", " "), cx, 12, cw, ch)
        isz = 60 if not small else 48
        I(cf, ic, isz, 10, 8, name="ImageLabel/" + ("PLACEHOLDER: new icon" if ic.startswith("ph/") else "Icon"))
        T(cf, nm, isz + 18, 12, 20 if not small else 16, name="TextLabel/Name")
        wy = isz + 16
        bh = 48 if not small else 44
        wh = ch - wy - bh - (16 if big else 56)
        wl = F(cf, "Body (white well)", 10, wy, cw - 20, wh)
        R(wl, "Well", 0, 0, cw - 20, wh, WHITE, sw=2)
        body(wl, txt, 8, 6, cw - 36, size=14 if not big else 16)
        by_ = wy + wh + 8
        if price == "OWNED" or (new and owned):
            button(cf, "Owned (disabled, Done check)", 10, by_, cw - 20, bh, "white", [("i", "a/done", 26), ("t", "OWNED", 18)], state="disabled")
        else:
            button(cf, "Buy (shop gold: Robux)", 10, by_, cw - 20, bh, "gold", [("t", price, 18)])
        if new:
            ex_tag(cf, cw - 80, by_ - 10)
            if not owned: red_badge(area, cx + cw - 40, 2, "NEW")
    R(f, "ScrollBar (white thumb on ink track, as live)", pw - 12, 84, 6, ph - 94, INK, r=3)
    R(f, "ScrollThumb", pw - 12, 84, 6, (ph - 94) * 0.35, WHITE, r=3, sw=1)


# ------------------------------------------------------------------------------------------ notes
def notes_frame(x, y):
    k.set_scale(1.0)
    bb.FLOOR["on"] = False
    f = node("frame", None, "99 Notes", x, y, 1280, 560, fill="#E9ECF3", clip=True)
    node("text", f, "Title", 32, 24, None, None, text="M8 SCREENS  NOTES (gui-designer, 2026-12-02)", fontFamily=FONT, fontStyle="Black",
         fontSize=26, fill=INK)
    col1 = ("WHAT THIS IS\n- Mockups for the M8 planning session. Nothing is built; no spec exists yet for perks, stars, fusion, bag milestones or "
            "the bigger base.\n- Every number with a pink EXAMPLE note is a placeholder for the game-designer (perk table, star odds, fusion "
            "size and income, milestones, prices).\n- Cream squares are labelled placeholder slots for NEW icons (to generate in Higgsfield, "
            "board 04 style).\n\nBUILT FROM\n- The live screens: Ui/Rebirth (headline band, power bar, three columns, white REBIRTH), Ui/BossPanel, "
            "Ui/BagPanel (M5 P5), Ui/Shop (gold header, pass cards).\n- The kit: panel, buttons and states, chips, wells, the prompt, Kit.Badge, "
            "the hit star.\n- Real renders: Frost Byte, bosses on pads, bag looks (bags_row.png).\n")
    col2 = ("NEW ICONS NEEDED (placeholders)\n- STAR MARK (or option B: reuse the rebirth star icon)\n- PERKS (the strip), one per perk "
            "(3 drawn)\n- FUSION (the machine, the FUSE button)\n- FUSED MARK\n- COMBO\n- BIGGER BASE (the sign, prompt, shop card)\n\n"
            "OPEN QUESTIONS: see README.md beside these PNGs.\n\nCHECKED\n- 640 x 300 frames in real px: text 14 px or more, touch targets 44 px.\n"
            "- Desktop frames show the keyboard glyph; gamepad shows the platform glyph in the same place.\nUNVERIFIED: nothing is built.\n")
    node("text", f, "Col1", 32, 76, 600, None, text=col1, fontFamily=FONT, fontStyle="Bold", fontSize=15, fill=INK, textAutoResize="height")
    node("text", f, "Col2", 660, 76, 590, None, text=col2, fontFamily=FONT, fontStyle="Bold", fontSize=15, fill=INK, textAutoResize="height")


def build_page():
    add("page.rename", name="M8 screens")
    init_stud()
    PITCH = 860
    rows = [
        ("P1 Perk pick", perk_pick, "PERKS: pick one of three after a rebirth (and on join while picks are owed). X = later."),
        ("P2 Perks owed on join", perks_owed, "PERKS: on join with picks owed: a strip (not a modal) + the REBIRTH tile's badge."),
        ("P3 Rebirth with perks and star odds", rebirth_v2, "REBIRTH (live screen) + YOUR PERKS + STAR BOSS CHANCE; YOU GET lists +1 perk pick."),
        ("S1 Star on the pad label", star_pads, "STARS: the world level label over a placed boss: normal, option A (new mark), option B (rebirth star)."),
        ("S2 Boss panel Star", boss_panel_star, "STARS: the boss panel for a Star boss: mark + name, STAR tag, x2 beside the income."),
        ("F1 Fusion confirm", fusion_confirm, "FUSION: the confirm at the machine: 3 in, 1 out, YOU LOSE / YOU GET, CANCEL / FUSE (orange)."),
        ("F2 Fusion result", fusion_result, "FUSION: the result moment: the fused boss pops out, then goes on your head to carry home."),
        ("G1 Bag panel milestones", bag_panel_v2, "BAG UPGRADES: the bag panel with a POWER MILESTONES well (best Power, next look, combo)."),
        ("B1 Bigger base sign", lambda r, c: base_sign(r, c, locked=(c.kind == "small")),
         "BIGGER BASE: the sign and prompt at the plot's back edge (640 x 300 shows the locked state)."),
        ("B2 Bigger base panel", lambda r, c: base_panel(r, c, locked=(c.kind == "small")),
         "BIGGER BASE: what the prompt opens: both routes (640 x 300 shows cash locked until rebirth 1)."),
        ("B3 Shop card", lambda r, c: shop_v2(r, c, owned=(c.kind == "desktop")),
         "BIGGER BASE: the new pass card in the Shop (desktop shows it OWNED)."),
    ]
    for i, (nm, fn, lab) in enumerate(rows):
        y = 60 + i * PITCH
        for kind, x in zip(("phone", "small", "desktop"), bb.COLS):
            c = Cv(kind)
            r = root("%s - %s" % (nm, bb.CANVAS[kind]), c, x, y, "%s  %s" % (lab, bb.CANVAS[kind].upper()))
            fn(r, c)
    y = 60 + len(rows) * PITCH
    c = Cv("phone"); r = root("B1b Bigger base sign locked - phone 874x402", c, 0, y, "BIGGER BASE: the sign, locked until rebirth 1 (Robux still open).  PHONE 874X402")
    base_sign(r, c, locked=True)
    c = Cv("phone"); r = root("B2b Bigger base panel locked - phone 874x402", c, bb.COLS[1], y, "BIGGER BASE: the panel, locked (cash greyed with its reason).  PHONE 874X402")
    base_panel(r, c, locked=True)
    notes_frame(0, y + PITCH)
    add("page.select", index=0)


if __name__ == "__main__":
    build_page()
    json.dump(k.cmds, open(sys.argv[1], "w"))
    print(len(k.cmds), "commands")
