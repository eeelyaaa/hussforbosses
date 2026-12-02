"""M8 bag upgrades (the spec is NOT written: the three steps and their milestones are examples). Today's Starter Bag (1) and Lava
Bag (5), rebuilt as concepts_m7/render_bags.py does from the Dressing rows, each beside three upgrade steps.
blender -b --factory-startup --python tools/blender/concepts_m8/render_bags8.py -- [OUTDIR]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib8 as M
L = M.L
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "concepts_m7", "render_bags.py")).read().split("\nout = ")[0]
ns = {"__file__": os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "concepts_m7", "render_bags.py")}
exec(src, ns)
bag, ROWS = ns["bag"], ns["ROWS"]
STEPS = [None, ("#C8773A", False), ("#DDE3EA", False), ("#FFC21A", True)]   # none, bronze, steel, gold
masks = {}
def upgrade(level, R, ox):
    if not level: return
    col, gold = STEPS[level]
    H = R["h"]; u = (H - 4) / 2; y0 = 8.0 - H / 2; top = 8.0 + H / 2
    def b(size, c, neon=False, colr=None):
        o = L.box("u", size, (ox + c[0], c[1], c[2]), L.mat_smooth(colr or col, neon=True, emit=0.4) if neon else L.mat_stud(colr or col))
        if neon: masks[o] = colr or col
    for z in (y0 + 1 + u, y0 + 3 + u): b((4.6, 4.6, 0.5), (0, 0, z))               # a band on each edge of the red band
    if level >= 2:
        for a, c in ((-2.3, -2.3), (2.3, -2.3), (-2.3, 2.3), (2.3, 2.3)): b((0.7, 0.7, 2.0), (a, c, y0 + 2 + u))   # corner straps on the red band
        b((3.6, 3.6, 0.5), (0, 0, y0 + 0.25)); b((3.6, 3.6, 0.5), (0, 0, top - 0.25))
    if level >= 3:
        for a, c in ((-1.5, -1.5), (1.5, -1.5), (-1.5, 1.5), (1.5, 1.5)): b((1, 1, 1.5), (a, c, top + 0.75))       # crown points on the cap
        for o in M.star((ox, -2.45, y0 + 2 + u), 1.9, depth=0.4): masks[o] = M.STAR
out = M.outdir()
M.clear(); L.setup(2400, 800); M.sky(); L.ground(260, "#A9D86B", centre=(34, 0))
xs = []
for g, t in enumerate((1, 5)):
    for lv in range(4):
        x = g * 38 + lv * 9.0; bag(t, ROWS[t - 1], x); upgrade(lv, ROWS[t - 1], x); xs.append(x)
L.avatar((-7, -3, 0))
L.camera((sum(xs) / len(xs) - 2, 0, 8), 8, 6, 112, lens=50)
L.render(os.path.join(out, "bags_upgrades.png")); M.mask_pass(os.path.join(out, "bags_upgrades_mg.png"), masks)
