"""M8 BASE-RARITY-2: one whole plot at 17 spots (pack/base-layout: 50 x 92, spots 8 x 8 on a 10-stud pitch, cash pads 8 x 3 one stud
off the spot) filled with the WIDEST creature of each tier side by side: the fit check from above and the phone view from the entrance.
blender -b --factory-startup --python tools/blender/concepts_m8/render_plot8.py -- [OUTDIR]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib8 as M
L = M.L
out = M.outdir()
SHINE = [(1.0, 0.0), (1.0, 0.0), (0.45, 0.0), (0.28, 0.0), (0.30, 0.45), (0.16, 0.7)]
# spot -> (centre x, y, facing rotz, cash dir, creature, tier)
LEFT, RIGHT, BACK = 90, -90, 0
SPOTS = {1: (5, 22, LEFT, (1, 0), "z1_t1"), 2: (45, 22, RIGHT, (-1, 0), "z5_t2"), 3: (5, 32, LEFT, (1, 0), "z5_t2"), 4: (45, 32, RIGHT, (-1, 0), "z6_t3"),
         5: (5, 42, LEFT, (1, 0), "z3_t3"), 6: (45, 42, RIGHT, (-1, 0), "z5_t4"), 7: (5, 52, LEFT, (1, 0), "z4_t4"), 8: (45, 52, RIGHT, (-1, 0), "z6_t4"),
         9: (5, 62, LEFT, (1, 0), "z5_t5"), 10: (45, 62, RIGHT, (-1, 0), "z3_t5"), 11: (5, 72, LEFT, (1, 0), "z5_t5"), 12: (45, 72, RIGHT, (-1, 0), "z5_t6"),
         13: (25, 86, BACK, (0, -1), "z6_t6"), 14: (15, 86, BACK, (0, -1), "z3_t6"), 15: (35, 86, BACK, (0, -1), "z5_t6"), 16: (5, 86, BACK, (0, -1), "z3_t6"),
         17: (45, 86, BACK, (0, -1), "z4_t6")}
GLOW = {"z5_t5": ["lava"], "z6_t6": ["star", "core"]}

def plot(mode):
    M.clear()
    L.ground(400, M.GRASS, centre=(25, 46))
    # the fence (kerb white, 3 tall, posts every 4, two rails), entrance x 19..31 in the front
    fm = L.mat_smooth(M.KERB)
    def rail(x0, y0, x1, y1):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; sx, sy = abs(x1 - x0) + 0.4, abs(y1 - y0) + 0.4
        for z in (1.2, 2.4): L.box("rail", (sx, sy, 0.4), (cx, cy, z), fm)
        n = int(max(abs(x1 - x0), abs(y1 - y0)) // 4)
        for k in range(n + 1):
            t = k / max(n, 1); L.box("post", (1, 1, 3), (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 1.5), fm)
    rail(0, 0, 19, 0); rail(31, 0, 50, 0); rail(0, 0, 0, 92); rail(50, 0, 50, 92); rail(0, 92, 50, 92)
    masks = {}; foot = []
    for k, (x, y, rz, cd, bid) in SPOTS.items():
        tier = int(bid[-1])
        if mode == "today":
            h = M.today_h(tier); M.spot(x, y, cash_dir=cd)
            M.voxels(L.boss(bid), "b%d" % k, loc=(x, y, 1.0), height=h, rotz=rz, glow_keys=GLOW.get(bid, []))
        else:
            h = M.fit_h(bid, M.LADDER[tier - 1])
            for o in M.spot(x, y, rim=M.TIER[tier - 1], neon=tier >= 4, cash_dir=cd): masks[o] = M.TIER[tier - 1]
            ro, me = SHINE[tier - 1]
            M.voxels(L.boss(bid), "b%d" % k, loc=(x, y, 1.0), height=h, rotz=rz, glow_keys=GLOW.get(bid, []), rough=ro, metal=me)
            if tier >= 5:
                n = 6 if tier == 5 else 12
                for q in range(n):
                    a = 2 * math.pi * q / n + 0.4
                    masks[M.cube((x + 4.4 * math.cos(a), y + 4.4 * math.sin(a), 2.0 + (h - 1.0) * ((q * 5) % n) / n), 0.55, M.TIER[tier - 1], emit=2.0, rot=20 * q)] = M.TIER[tier - 1]
        w, d, _ = M.FOOT[bid]; foot.append((k, bid, tier, round(h, 2), round(w * h, 2), round(d * h, 2)))
    return masks, foot

for mode in ("today", "new"):
    masks, foot = plot(mode)
    # the phone view: 874 x 402 at 2x, a 70 degree camera behind a player standing in the entrance
    L.setup(1748, 804); M.sky()
    L.avatar((25, 3, 0))
    M.phone_camera((25, -8.5, 11.5), (25, 30, 0.0))
    L.render(os.path.join(out, "plot_phone_%s.png" % mode))
    if masks: M.mask_pass(os.path.join(out, "plot_phone_%s_mg.png" % mode), masks)
    if mode == "new":
        import bpy
        bpy.data.objects.remove(bpy.context.scene.camera)
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1100, 1980
        L.camera((25, 46, 0), 0, 89.99, 300, ortho=99)
        L.render(os.path.join(out, "plot_top_new.png"))
        import json
        json.dump(foot, open(os.path.join(out, "plot_footprints.json"), "w"))
