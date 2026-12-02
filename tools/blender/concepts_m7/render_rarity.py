"""Base rarity treatments (concept). Run compose.py labels first, then:
blender -b --factory-startup --python tools/blender/concepts_m7/render_rarity.py -- OUTDIR
Six approved bosses (one per tier) on real-size spots (8 x 8, 1 tall, 2 apart) with cash pads (8 x 3) on the aisle side.
Plates are world-sized planes (4 studs wide), as a BillboardGui sized in studs would be."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib as L

BOSSES = [("z1_t1", "Chomp Frog", 4.0, []), ("z2_t2", "Snap Scorpion", 5.0, []), ("z3_t3", "Bit Shark", 6.5, []),
          ("z4_t4", "Frost Byte", 8.0, []), ("z5_t5", "Ember Drake", 9.0, ["lava"]), ("z6_t6", "Star Golem", 9.0, ["star", "core"])]
TIER = ["#A9B2BD", "#5DBB2F", "#2E8BFF", "#9B4DFF", "#FF9F1A", "#FF3D7F"]
PAD, KERB, GREEN, GREEN_LIP = "#C9CED8", "#F2F4F7", "#2FB341", "#22812F"
STEPS = [0, 1, 1, 2, 2, 3]
out = os.path.join(L.outdir(), "rarity")
LAB = os.path.join(out, "labels")

def scene(mode, far=False):
    L.clear(); L.setup(1800 if not far else 1200, 760 if not far else 700)
    L.ground(220, "#A9D86B", centre=(25, 0))
    for i, (bid, name, h, glow) in enumerate(BOSSES):
        x = i * 10.0
        rim = TIER[i] if mode in ("B", "AB") else KERB
        L.box("spot", (6, 6, 1), (x, 0, 0.5), L.mat_stud(PAD))
        for cx, cy, sx, sy in ((x, -3.5, 8, 1), (x, 3.5, 8, 1), (x - 3.5, 0, 1, 6), (x + 3.5, 0, 1, 6)):
            L.box("rim", (sx, sy, 1), (cx, cy, 0.5), L.mat_stud(rim))
        base = 1.0
        if mode == "C":
            for k in range(STEPS[i]):
                w = 7 - k * 1.5
                L.box("step", (w, w, 0.75), (x, 0, base + 0.375), L.mat_stud(TIER[i])); base += 0.75
        if mode in ("B", "AB") and i >= 4:   # the existing aura rule: the rim throws a tier cube (a still frame of it)
            for k, (dx, dy, dz) in enumerate(((-3.5, -3.5, 2.2), (3.5, 3.5, 3.4), (3.5, -3.5, 1.4))):
                L.box("aura", (0.6, 0.6, 0.6), (x + dx, dy, dz), L.mat_smooth(TIER[i], neon=True, emit=1.5))
        # cash pad on the aisle side
        L.box("cash", (8, 3, 0.6), (x, -5.5, 0.3), L.mat_stud(GREEN))
        L.voxels(L.boss(bid), "b%d" % i, loc=(x, 0, base), height=h, glow_keys=glow)
        style = "tier" if mode in ("A", "AB") else "now"
        img = os.path.join(LAB, "%s_%s.png" % (name.replace(" ", ""), style))
        L.plane_image("plate", img, (x, -0.5, base + h + 1.6), 4.4, 4.4 * 250 / 520, face_dir=(-0.35, -1, 0))
    L.avatar((-7, -9, 0))
    if far:
        L.camera((25, 0, 3), 20, 18, 120, lens=50)
    else:
        L.camera((25, 0, 4), 20, 24, 92, lens=50)

for m in ("A", "B", "C", "AB"):
    scene(m); L.render(os.path.join(out, "row_%s.png" % m))
scene("AB", far=True); L.render(os.path.join(out, "row_AB_far.png"))
