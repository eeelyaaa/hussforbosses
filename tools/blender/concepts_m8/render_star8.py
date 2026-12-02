"""M8 star bosses (variant = "star", double income): three looks for the star version of a real boss (Bit Shark, z3_t3), beside the
normal one, on base spots and in a zone fight ring (12 x 12 pad, 1-stud kerb-white ring). blender -b ... render_star8.py -- [OUTDIR]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib8 as M
L = M.L
out = M.outdir()
BID = "z3_t3"; RARE = M.TIER[2]

def look(kind, x, y, h, base, ring=False):
    masks = {}
    d = L.boss(BID)
    if kind == "B":
        M.voxels(d, "boss", loc=(x, y, base), height=h, cmap=M.gold_map, keep=("ink", "mouth", "pink", "white"), rough=0.3, metal=0.55)
    else:
        M.voxels(d, "boss", loc=(x, y, base), height=h)
    if kind == "A":       # three voxel stars turning over the head
        for dx, dz, s in ((0, 1.9, 2.4), (-2.3, 0.9, 1.3), (2.3, 0.9, 1.3)):
            for o in M.star((x + dx, y, base + h + dz), s * h / 6.5): masks[o] = M.STAR
    if kind == "C":       # star sparkles rising around it (small voxel stars and squares)
        for k, (dx, dy, dz, s) in enumerate(((-3.2, -2.5, 0.25, 1.0), (3.3, -2, 0.55, 0.8), (-2.8, 1.5, 0.8, 0.7), (3.0, 2, 0.95, 0.9), (0.3, -3.4, 0.12, 0.7), (-0.6, 2.8, 1.12, 0.6))):
            f = h / 6.5
            for o in M.star((x + dx * f, y + dy * f, base + h * dz), s * f * 1.35): masks[o] = M.STAR
    return masks

def pads():
    M.clear(); L.setup(1800, 800); M.sky(); L.ground(260, M.GRASS, centre=(15, 0)); masks = {}
    for i, kind in enumerate(("N", "A", "B", "C")):
        x = i * 10.0
        if kind == "C":
            for o in M.spot(x, 0, rim=M.STAR, neon=True, top=M.STAR): masks[o] = M.STAR
            for o in M.star((x, 0, 1.03), 5.6, hexc="#FFFFFF", face="z", neon=False, depth=0.06): pass
        else:
            M.spot(x, 0, rim=RARE)
        masks.update(look(kind, x, 0, M.LADDER[2], 1.0))
    L.avatar((-8, -9, 0))
    L.camera((13.5, 0, 4.5), 18, 20, 68, lens=50)
    L.render(os.path.join(out, "star_pads.png")); M.mask_pass(os.path.join(out, "star_pads_mg.png"), masks)

def rings():
    M.clear(); L.setup(1800, 800); M.sky(); L.ground(300, M.GRASS, centre=(24, 0)); masks = {}
    for i, kind in enumerate(("N", "A", "B", "C")):
        x = i * 16.0
        gold = kind == "C"
        L.box("pad", (10, 10, 1), (x, 0, 0.5), L.mat_stud(M.PAD))
        for cx, cy, sx, sy in ((0, -5.5, 12, 1), (0, 5.5, 12, 1), (-5.5, 0, 1, 10), (5.5, 0, 1, 10)):
            o = L.box("ring", (sx, sy, 1), (x + cx, cy, 0.5), L.mat_smooth(M.STAR, neon=True, emit=0.12) if gold else L.mat_stud(M.KERB))
            if gold: masks[o] = M.STAR
        masks.update(look(kind, x, 1.0, 6.8, 1.0, ring=True))
        L.avatar((x - 7.5, -7.5, 0))
    L.camera((22, 0, 4.5), 16, 20, 100, lens=50)
    L.render(os.path.join(out, "star_rings.png")); M.mask_pass(os.path.join(out, "star_rings_mg.png"), masks)

def close():
    for kind in ("N", "A", "B", "C"):
        M.clear(); L.setup(700, 760); M.sky(); L.ground(80, M.GRASS); masks = {}
        if kind == "C":
            for o in M.spot(0, 0, rim=M.STAR, neon=True, top=M.STAR): masks[o] = M.STAR
            M.star((0, 0, 1.03), 5.6, hexc="#FFFFFF", face="z", neon=False, depth=0.06)
        else: M.spot(0, 0, rim=RARE)
        masks.update(look(kind, 0, 0, M.LADDER[2], 1.0))
        L.camera((0, 0, 5.0), 24, 16, 30, lens=50)
        L.render(os.path.join(out, "star_close_%s.png" % kind))
        if masks: M.mask_pass(os.path.join(out, "star_close_%s_mg.png" % kind), masks)
pads(); rings(); close()
