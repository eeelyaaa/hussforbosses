"""M8 BASE-RARITY-2 concept renders: the six approved bosses (one per tier) on real base spots (8 x 8 x 1, 10-stud pitch,
8 x 3 cash pad on the aisle side). blender -b --factory-startup --python tools/blender/concepts_m8/render_rarity8.py -- [OUTDIR] [only]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib8 as M
L = M.L
BOSSES = [("z1_t1", "ChompFrog", []), ("z2_t2", "SnapScorpion", []), ("z3_t3", "BitShark", []),
          ("z4_t4", "FrostByte", []), ("z5_t5", "EmberDrake", ["lava"]), ("z6_t6", "StarGolem", ["star", "core"])]
SHINE = [(1.0, 0.0), (1.0, 0.0), (0.45, 0.0), (0.28, 0.0), (0.30, 0.45), (0.16, 0.7)]   # (roughness, metallic) per tier
out = M.outdir()
only = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
LAB = os.path.join(L.REPO, "team", "requirements", "m7-look", "rarity", "labels")

def heights(mode):
    if mode == "today": return [M.today_h(t) for t in range(1, 7)]
    lad = M.LADDER_BOLD if mode == "bold" else M.LADDER
    return [M.fit_h(b[0], lad[i]) for i, b in enumerate(BOSSES)]

def aura(x, base, h, tier, n):
    obs = []
    for k in range(n):
        a = 2 * math.pi * k / n + 0.4
        r = 4.3 + 0.5 * (k % 2)
        obs.append(M.cube((x + r * math.cos(a), r * math.sin(a) * 0.9, base + 1.0 + (h - 1.0) * ((k * 5) % n) / n), 0.55, M.TIER[tier], emit=2.0, rot=20 * k))
    return obs

def scene(name, size="ladder", shine=False, pad=None, outline=False, top=False, plates=False, w=1800, h=760, cam=None):
    M.clear(); L.setup(w, h); M.sky()
    L.ground(260, M.GRASS, centre=(25, 0))
    hs = heights(size); masks_o, masks_g = {}, {}
    for i, (bid, nm, glow) in enumerate(BOSSES):
        x = i * 10.0
        rim = M.TIER[i] if pad else M.KERB
        neon = bool(pad == "glow" and i >= 3)
        for o in M.spot(x, 0, rim=rim, neon=neon): masks_g[o] = M.TIER[i]
        ro, me = SHINE[i] if shine else (1.0, 0.0)
        ob = M.voxels(L.boss(bid), "b%d" % i, loc=(x, 0, 1.0), height=hs[i], glow_keys=glow, rough=ro, metal=me)
        if outline: masks_o[ob] = M.TIER[i]
        if top and i >= 4:
            for o in aura(x, 1.0, hs[i], i, 6 if i == 4 else 12): masks_g[o] = M.TIER[i]
        if top and i == 5:      # Mythic only: a ring of tier cubes turning on the rim and sparkle squares rising
            for k in range(8):
                a = 2 * math.pi * k / 8
                masks_g[M.cube((x + 4.6 * math.cos(a), 4.6 * math.sin(a), 1.5), 0.7, M.TIER[5], emit=2.4, rot=45)] = M.TIER[5]
            for k, (dx, dy, dz) in enumerate(((-2.5, -3, 10.5), (2.8, -2, 11.6), (0.5, 1, 12.6), (-1.5, 2, 13.8), (3.2, 2.5, 9.6), (-3.4, 0, 12.0))):
                masks_g[M.cube((x + dx, dy, dz), 0.32, "#FFFFFF", emit=3.0, rot=45)] = "#FFD0E2"
        if plates:
            img = os.path.join(LAB, "%s_tier.png" % nm)
            L.plane_image("plate", img, (x, -0.5, 1.0 + hs[i] + 1.7), 5.0, 5.0 * 250 / 520, face_dir=(-0.35, -1, 0))
    L.avatar((-8, -9, 0))
    if cam: cam()
    else: L.camera((20.5, 0, 4.6), 20, 22, 88, lens=50)
    L.render(os.path.join(out, name + ".png"))
    if masks_o: M.mask_pass(os.path.join(out, name + "_mo.png"), masks_o)
    if masks_g: M.mask_pass(os.path.join(out, name + "_mg.png"), masks_g)

JOBS = {
    "size_today": lambda: scene("size_today", size="today"),
    "size_ladder": lambda: scene("size_ladder"),
    "size_bold": lambda: scene("size_bold", size="bold"),
    "t_shine": lambda: scene("t_shine", shine=True),
    "t_outline": lambda: scene("t_outline", outline=True),
    "t_pad": lambda: scene("t_pad", pad="glow"),
    "t_top": lambda: scene("t_top", top=True),
    "combo": lambda: scene("combo", shine=True, pad="glow", top=True, plates=True),
    "combo_noplate": lambda: scene("combo_noplate", shine=True, pad="glow", top=True),
}
def shine_close():
    M.clear(); L.setup(1500, 700); M.sky(); L.ground(160, M.GRASS, centre=(15, 0))
    for i, (ti, sh) in enumerate(((3, False), (3, True), (5, False), (5, True))):
        bid, nm, glow = BOSSES[ti]; x = i * 10.0
        M.spot(x, 0)
        ro, me = SHINE[ti] if sh else (1.0, 0.0)
        M.voxels(L.boss(bid), "b%d" % i, loc=(x, 0, 1.0), height=M.LADDER[ti], glow_keys=glow, rough=ro, metal=me)
    L.camera((14, 0, 5.0), 14, 12, 66, lens=50)
    L.render(os.path.join(out, "shine_close.png"))
JOBS["shine_close"] = shine_close
for k, fn in JOBS.items():
    if not only or k in only: fn()
