"""Zone 7 theme vignettes (concept): the gate from the lane, ground, a landmark and a few props per theme, built to the
world rules (studded boxes on a 1-stud grid, stepped and flat-topped; growing things smooth and low-poly).
blender -b --factory-startup --python tools/blender/concepts_m7/render_zone7.py -- OUTDIR"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib as L

LANE, KERB = "#9AA3B2", "#F2F4F7"
out = os.path.join(L.outdir(), "zone7")
S = L.mat_stud
def B(n, size, c, col, neon=False): return L.box(n, size, c, S(col, neon=neon))
def Sm(n, size, c, col, neon=False): return L.box(n, size, c, L.mat_smooth(col, neon=neon, emit=1.6))

def common(g1, g2, sky="#8CC8FF"):
    L.ground(300, g1, centre=(0, 60))
    B("lane", (20, 200, 1), (0, 60, 0.0), LANE)
    B("kerbL", (1, 200, 1.2), (-10.5, 60, 0.1), KERB); B("kerbR", (1, 200, 1.2), (10.5, 60, 0.1), KERB)
    # the gate: 4 x 4 pillars 16 tall, lintel 36 across, striped in 4-stud bands of the two ground colours
    for x in (-16, 16):
        for k in range(4):
            B("pil", (4, 4, 4), (x, 40, 2 + k * 4), g1 if k % 2 == 0 else g2)
    for k in range(9):
        B("lin", (4, 4, 4), (-16 + k * 4, 40, 18), g2 if k % 2 == 0 else g1)
    L.plane_image("sign", os.path.join(out, "gate_sign.png"), (0, 37.9, 18), 22, 5.5)

def dino():
    L.clear(); L.setup(1600, 900, sky="#9CCFF5")
    g1, g2, bone, leaf, tar, amber = "#CDBF7E", "#93AE5A", "#EFE6CF", "#3E7D3A", "#4A3A3E", "#F2A93A"
    common(g1, g2)
    # stepped fern hills either side (flat tops, studded)
    for sx in (-1, 1):
        for k, (w, d, h) in enumerate(((40, 40, 6), (30, 30, 6), (18, 18, 6))):
            B("hill", (w, d, h), (sx * 48, 80, h / 2 + k * 6), g2 if k % 2 else g1)
    # ribcage arch over the lane, beyond the gate: ribs as stepped bone boxes
    for j in range(5):
        y = 70 + j * 7
        for t in range(13):
            a = math.pi * t / 12
            x, z = -22 * math.cos(a), 26 * math.sin(a)
            B("rib", (3, 2, 3), (round(x), y, round(z) + 1), bone)
    B("spine", (3, 34, 3), (0, 84, 28), bone)
    # stepped skull cliff at the far end
    for k, w in enumerate((44, 38, 30)):
        B("skull", (w, 14, 10), (0, 150, 5 + k * 10), bone)
    B("eyeL", (8, 1, 7), (-8, 142.6, 18), tar); B("eyeR", (8, 1, 7), (8, 142.6, 18), tar)
    for x in range(-12, 13, 4): B("tooth", (2, 1, 3), (x, 142.6, 9), bone)
    # tar pool with amber cubes, ferns (smooth, low-poly kit)
    B("tar", (12, 10, 0.4), (-26, 30, 0.2), tar)
    for x, y in ((-28, 29), (-23, 32)): Sm("amber", (1.2, 1.2, 1.2), (x, y, 0.8), amber, True)
    for x, y in ((24, 22), (-22, 14), (30, 46), (-34, 50)):
        for r in range(5):
            o = L.box("frond", (0.6, 7, 0.3), (x, y, 2.2), L.mat_smooth(leaf)); o.rotation_euler = (math.radians(40), 0, math.radians(r * 72))
    L.camera((0, 60, 12), 0, 9, 95, lens=40)
    L.render(os.path.join(out, "vignette_dino.png"))

def candy():
    L.clear(); L.setup(1600, 900, sky="#A9D8FF")
    g1, g2, wafer, gum, berry, pink = "#F7D6E6", "#BDEBD9", "#E8B57A", "#7ED36A", "#8A4B6E", "#FF5FA2"
    common(g1, g2)
    for sx, col in ((-1, gum), (1, pink)):
        for k, w in enumerate((36, 26, 16)):
            B("gumdrop", (w, w, 6), (sx * 46, 82, 3 + k * 6), col)
        B("sugar", (8, 8, 1), (sx * 46, 82, 18.5), "#FFFFFF")
    # wafer walls along the far side, stepped
    for x in range(-40, 41, 10):
        B("wafer", (10, 4, 14 + (abs(x) // 10) % 2 * 4), (x, 130, 7), wafer)
    # syrup river: flat plates
    B("syrup", (60, 8, 0.4), (0, 104, 0.2), "#C9773A")
    # lollipops (smooth kit pieces)
    for x, y, c in ((24, 20, pink), (-24, 24, "#6BC7F0"), (32, 52, "#FFB347")):
        Sm("stick", (0.6, 0.6, 9), (x, y, 4.5), "#FFFFFF"); Sm("pop", (5, 1.2, 5), (x, y, 10), c)
    L.camera((0, 60, 12), 0, 9, 95, lens=40)
    L.render(os.path.join(out, "vignette_candy.png"))

def grid():
    L.clear(); L.setup(1600, 900, sky="#1A1838", world_strength=0.4, sun_energy=0.9)
    g1, g2, cab, cyan, deep, mag = "#2B2A4A", "#3B3A66", "#8C8FB8", "#4FE3E0", "#1C1B33", "#FF4FD8"
    common(g1, g2)
    for x in range(-60, 61, 12):
        if abs(x) > 11: Sm("lineX", (0.4, 200, 0.12), (x, 60, 0.06), cyan, True)
    for y in range(-40, 161, 12):
        Sm("lineY", (120, 0.4, 0.12), (0, y, 0.06), cyan, True)
    for x, h in ((-40, 22), (-28, 30), (28, 26), (42, 34), (-12, 18), (14, 20)):
        y = 110 + (abs(x) % 7)
        B("cab", (8, 8, h), (x, y, h / 2), cab)
        Sm("screen", (6, 0.3, 5), (x, y - 4.1, h - 5), mag if x % 2 else cyan, True)
    L.camera((0, 60, 12), 0, 9, 95, lens=40)
    L.render(os.path.join(out, "vignette_grid.png"))

def fern():
    d = L.load(os.path.join(L.HERE, "concept_munchfern.json"))
    od = os.path.join(L.outdir(), "creature")
    L.clear(); L.setup(1100, 900); L.ground(60, "#CDBF7E")
    L.voxels(d, "fern", height=5.0); L.avatar((5, -3, 0))
    L.camera((1.5, 0, 2.8), 28, 12, 20, lens=50)
    L.render(os.path.join(od, "munchfern_hero.png"))
    # lineup: the 38's nearest neighbours by idea (Chomp Frog: chomps; Bloom Stag: flowers; Prickle Gecko: green spikes)
    L.clear(); L.setup(1100, 900); L.ground(80, "#CDBF7E")
    L.voxels(d, "fern", loc=(0, 0, 0), height=5.0)
    L.voxels(L.boss("z1_t1"), "frog", loc=(-7, 0, 0), height=4.0)
    L.voxels(L.boss("z2_t3"), "gecko", loc=(7, 0, 0), height=6.5)
    L.camera((0, 0, 3), 15, 10, 30, lens=50)
    L.render(os.path.join(od, "munchfern_lineup.png"))
    L.clear(); L.setup(600, 700, transparent=True)
    L.voxels(d, "fern", height=5.0, silhouette=True)
    L.camera((0, 0, 2.5), 0, 0, 30, lens=50, ortho=7)
    L.render(os.path.join(od, "munchfern_sil.png"))

dino(); candy(); grid(); fern()
