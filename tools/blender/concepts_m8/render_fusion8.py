"""M8 fusion machine: three concepts in the hub (Brick Brawl stud parts), a player carrying a boss toward each for scale; three go in,
one comes out. The creatures are the real Chomp Frog (z1_t1); what a fused boss IS is not specced, so the bigger frog is a stand-in.
blender -b --factory-startup --python tools/blender/concepts_m8/render_fusion8.py -- [OUTDIR]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib8 as M
L = M.L
out = M.outdir()
RED, BLUE, INK, LANE, YEL, WALL, DARK, STEEL = "#E02A2A", "#1F6FD6", "#101820", "#9AA3B2", "#FFD84A", "#B5563C", "#3E4654", "#DDE3EA"
masks = {}
def s(size, c, col, rz=0.0): return L.box("p", size, c, L.mat_stud(col), rotz=rz)
def sm(size, c, col): return L.box("p", size, c, L.mat_smooth(col))
def n(size, c, col, emit=0.25):
    o = L.box("n", size, c, L.mat_smooth(col, neon=True, emit=emit)); masks[o] = col; return o
def glass(size, c, col="#9FD8F5", a=0.32): return L.box("g", size, c, L.mat_stud(col, alpha=a))
def frog(x, y, z, h, rz=0.0): return M.voxels(L.boss("z1_t1"), "frog", loc=(x, y, z), height=h, rotz=rz)
def label(name, c, w, face=(0, -1, 0)):
    from PIL_size import SIZE
    pw, ph = SIZE[name]; L.plane_image("lab", M.text_png(name), c, w, w * ph / pw, face_dir=face)
def carrier(x, y):
    L.avatar((x, y, 0)); frog(x, y, 5.7, 4.0)
def belt(x0, x1, y, z=0.25):
    s((abs(x1 - x0), 3, 0.5), ((x0 + x1) / 2, y, z), LANE)
    k = x0 + 1.5
    while k < x1 - 0.5:
        s((0.8, 1.6, 0.56), (k, y, z), YEL); k += 3
def stage(w=1500, h=900):
    M.clear(); masks.clear(); L.setup(w, h); M.sky(); L.ground(300, M.GRASS)
    s((120, 2, 16), (0, 22, 8), WALL); s((120, 2.2, 1), (0, 22, 16.5), M.GRASS)
def in_pad(x, y, k, loaded=True):
    s((5, 5, 1), (x, y, 0.5), M.KERB); s((4, 4, 1.1), (x, y, 0.55), M.PAD)
    label("n%d" % k, (x, y - 2.7, 1.9), 1.5)
    if loaded: frog(x, y, 1.1, 3.2)
def out_spot(x, y):
    for o in M.spot(x, y, rim=YEL, neon=True, cash=False, three_sided=False): masks[o] = YEL
    frog(x, y, 1.0, 6.5)
    for dx, dy, dz in ((-3.5, -3, 4), (3.5, -2.5, 6.5), (2.5, 2.5, 8.5), (-3, 2, 7.5)):
        for o in M.star((x + dx, y + dy, dz), 0.9): masks[o] = M.STAR
    label("out", (x, y - 4.6, 2.2), 3.4)
def done(name, cam):
    cam(); L.render(os.path.join(out, name + ".png")); M.mask_pass(os.path.join(out, name + "_mg.png"), dict(masks))

# ---- A. THE BIG SQUEEZE: a giant glove on a gantry presses three bosses into one on an anvil ----
def concept_a():
    stage()
    s((14, 12, 1), (0, 2, 0.5), M.PAD); s((14, 1, 1.06), (0, -3.5, 0.53), YEL); s((14, 1, 1.06), (0, 7.5, 0.53), YEL)
    s((8, 8, 2), (0, 2, 2.0), DARK); n((6, 6, 0.2), (0, 2, 3.1), M.STAR)
    for x in (-6, 6): s((2, 2, 19), (x, 2, 10.5), BLUE)
    s((16, 3, 3), (0, 2, 21.5), BLUE)
    sm((2, 2, 4), (0, 2, 18), STEEL)
    s((5, 5, 2), (0, 2, 15), M.KERB)                      # cuff
    s((7, 7, 6), (0, 2, 11), RED); s((2, 4, 3), (-4.5, 2, 11.5), RED)   # fist and thumb
    s((7.1, 7.1, 0.5), (0, 2, 9.5), "#B81F1F")
    label("fusion", (0, 0.4, 21.5), 9)
    belt(-26, -7, 2); belt(7, 13, 2)
    for k, x in enumerate((-23, -17, -11)): in_pad(x, -3, k + 1, loaded=k < 2)
    for x in (-23, -17, -11): s((2, 2, 0.5), (x, -0.2, 0.25), YEL)      # the step from a pad onto the belt
    out_spot(18, 2)
    # the red button post
    s((1, 1, 3), (9, -5, 1.5), BLUE); s((2, 2, 1), (9, -5, 3.5), M.PAD); n((1.2, 1.2, 0.6), (9, -5, 4.3), RED, emit=0.3)
    carrier(-30, -7)
    done("fusion_a", lambda: L.camera((-7.5, 2, 8), 18, 15, 84, lens=50))

# ---- B. THE FUSION RING: a small boxing ring; three corners take a boss each, the fused one lands in the middle ----
def concept_b():
    stage()
    s((18, 18, 1.5), (0, 2, 0.75), RED); s((17, 17, 0.5), (0, 2, 1.75), M.KERB)
    cols = (RED, BLUE, M.KERB, BLUE)
    for i, (cx, cy) in enumerate(((-8, -6), (8, -6), (8, 10), (-8, 10))):
        s((1, 1, 5), (cx, cy, 4.5), cols[i]); s((1.4, 1.4, 0.6), (cx, cy, 7.3), YEL)
    for z, col in ((3.4, RED), (4.6, M.KERB), (5.8, BLUE)):
        for (cx, cy, sx, sy) in ((0, 10, 16, 0.3), (-8, 2, 0.3, 16), (8, 2, 0.3, 16), (-5.5, -6, 5, 0.3), (5.5, -6, 5, 0.3)):   # the front rope is open for the steps
            sm((sx, sy, 0.3), (cx, cy, z), col)
    for k, (cx, cy) in enumerate(((-5.5, -3), (5.5, -3), (5.5, 7.5))):
        for o in M.spot(cx, cy, cash=False) if False else []: pass
        s((4, 4, 0.3), (cx, cy, 2.15), BLUE); s((3, 3, 0.34), (cx, cy, 2.17), M.PAD)
        label("n%d" % (k + 1), (cx, cy - 2.2, 2.9), 1.3)
        if k < 2: frog(cx, cy, 2.3, 3.2, rz=(-40 if cx < 0 else 40))
    n((6, 6, 0.3), (0, 3, 2.15), M.STAR); s((5, 5, 0.34), (0, 3, 2.17), M.PAD)
    g = glass((5, 5, 12), (0, 3, 8.3), M.STAR, 0.16)
    frog(0, 3, 2.35, 6.5)
    for dx, dy, dz in ((-3, -1, 6), (3, 0, 9), (2, 3, 12), (-2.5, 3, 10.5), (0, -1.5, 13)):
        for o in M.star((dx, 3 + dy, dz), 0.9): masks[o] = M.STAR
    label("out", (0, -0.3, 2.9), 2.6)
    s((6, 2, 0.7), (0, -8, 0.35), LANE); s((6, 1.5, 1.4), (0, -7.0, 0.7), LANE)       # steps
    s((1, 1, 6), (13, -6, 3), BLUE); s((3, 1, 3), (13, -6, 7), YEL); sm((1.2, 1.2, 1.2), (13, -6.9, 6.6), INK)   # the bell post
    s((12, 1, 3.4), (0, 12.5, 12), BLUE); s((1, 1, 12), (-5, 12.5, 6), M.KERB); s((1, 1, 12), (5, 12.5, 6), M.KERB)
    label("fusion", (0, 11.9, 12), 9)
    carrier(-12, -13)
    done("fusion_b", lambda: L.camera((0, 1, 6.0), 16, 24, 74, lens=50))

# ---- C. THE BOSS MIXER: three doors in, a glass tank where the cubes spin, a chute out ----
def concept_c():
    stage()
    s((16, 10, 4), (0, 4, 2), BLUE); s((16.2, 10.2, 1), (0, 4, 3.5), YEL)
    for k, x in enumerate((-5, 0, 5)):
        sm((3.4, 0.4, 3.2), (x, -1.1, 1.6), INK)
        s((4.2, 0.6, 0.6), (x, -1.2, 3.5), RED); s((0.5, 0.6, 3.4), (x - 2.0, -1.2, 1.7), RED); s((0.5, 0.6, 3.4), (x + 2.0, -1.2, 1.7), RED)
        s((4, 4, 0.5), (x, -3.6, 0.25), M.KERB)
        label("n%d" % (k + 1), (x, -1.6, 4.9), 1.5)
        if k < 2: frog(x, -3.4, 0.5, 3.0)
    glass((11, 8, 9), (0, 4, 8.5))
    for q in range(16):
        a = q * 0.9; r = 3.2
        n((0.9, 0.9, 0.9), (r * math.cos(a) * 1.2, 4 + r * math.sin(a) * 0.8, 4.8 + q * 0.5), ("#3ABE23", "#ECCF97", M.STAR)[q % 3], emit=0.8)
    s((12, 9, 1), (0, 4, 13.5), RED); s((3, 3, 3), (3, 5, 15.5), LANE); n((2, 2, 0.6), (3, 5, 17.3), M.STAR)
    s((1.5, 1.5, 6), (-9.5, 0, 3), LANE); sm((1.6, 1.6, 1.6), (-9.5, 0, 6.6), RED)                      # the lever
    s((6, 4, 3), (11, 4, 2.5), LANE); s((4, 4, 0.5), (15.5, 4, 1.4), LANE); n((0.6, 3, 2), (8.3, 4, 2.6), M.STAR, emit=0.3)
    out_spot(20, 2)
    s((12, 0.6, 3.2), (0, -0.7, 14.2), RED)
    label("fusion", (0, -1.1, 14.2), 9)
    carrier(-12, -11)
    done("fusion_c", lambda: L.camera((3, 2, 6.5), 16, 16, 68, lens=50))

only = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
for k, fn in (("a", concept_a), ("b", concept_b), ("c", concept_c)):
    if not only or k in only: fn()
