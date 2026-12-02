"""Bag 7 board renders (concept): bags 1-6 rebuilt from studio/BuildBags.lua and Skins/brickbrawl/Dressing.lua rows,
then three bag 7 options. blender -b --factory-startup --python tools/blender/concepts_m7/render_bags.py -- OUTDIR"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib as L

RED, INK, BLUE, PAD = "#E02A2A", "#101820", "#1F6FD6", "#C9CED8"
# Dressing.lua bag rows (height, body, cap, base, d1, d2, body transparency)
ROWS = [dict(h=8, body="#E02A2A", cap="#F2F4F7", base="#E02A2A", d1="#F2F4F7", d2="#F2F4F7", t=0),
        dict(h=8, body="#F0DFA0", cap="#D9B36A", base="#D9B36A", d1="#C8643C", d2="#C8643C", t=0),
        dict(h=9, body="#8A5A3C", cap="#A87452", base="#A87452", d1="#5E5560", d2="#5E5560", t=0),
        dict(h=9, body="#9FD8F5", cap="#F1F6FB", base="#F1F6FB", d1="#5AA9E0", d2="#5AA9E0", t=0.2),
        dict(h=10, body="#3E3842", cap="#8C7B80", base="#8C7B80", d1="#FF8A1F", d2="#FF8A1F", t=0),
        dict(h=10, body="#7A63D6", cap="#B9C0D4", base="#B9C0D4", d1="#FFE36E", d2="#FFE36E", t=0)]
SEVEN = {"dino": dict(name="7A Fossil Bag", h=11, body="#EFE6CF", cap="#4A3A3E", base="#4A3A3E", d1="#F2A93A", crown="#EFE6CF", glow=True),
         "candy": dict(name="7B Gumdrop Bag", h=11, body="#BDEBD9", cap="#8A4B6E", base="#8A4B6E", d1="#FFFFFF", crown="#FF5FA2", glow=False),
         "grid": dict(name="7C Grid Bag", h=11, body="#2B2A4A", cap="#3B3A66", base="#3B3A66", d1="#4FE3E0", crown="#4FE3E0", glow=True)}

def sm(c, neon=False): return L.mat_stud(c, neon=neon)

def bag(t, R, ox, seven=None):
    """t: tier 1..7. Origin: the plot ground under the bag's axis at x = ox."""
    L.box("plinth", (6, 6, 1), (ox, 0, 0.5), sm(PAD))
    L.box("post", (1, 1, 16), (ox + 0, 3.5, 8), sm(BLUE))
    L.box("beam", (1, 4.5, 1), (ox, 1.75, 15.5), sm(BLUE))
    H = R["h"]; u = (H - 4) / 2; cy = 8.0; y0 = cy - H / 2
    tr = R.get("t", 0)
    def slab(y, h, w, c, neon=False):
        m = L.mat_stud(c, neon=neon, alpha=1 - tr if tr else 1.0)
        return L.box("slab", (w, w, h), (ox, 0, y0 + y + h / 2), m)
    slab(0, 1, 3, R["base"]); slab(1, u, 4, R["body"]); slab(1 + u, 2, 4, RED); slab(3 + u, u, 4, R["body"]); slab(3 + 2 * u, 1, 3, R["cap"])
    top = cy + H / 2
    def cube(x, y, z, sx, sy, sz, c, neon=False): L.box("d", (sx, sy, sz), (ox + x, y, z), sm(c, neon))
    if t == 2: cube(0.5, -2, y0 + 1 + u / 2 + 0.5, 2, 1, 2, R["d1"])
    elif t == 3:
        cube(0, 0, y0 + 1 + u / 2, 5, 5, 1, R["d1"]); cube(0, 0, y0 + 3 + u + u / 2, 5, 5, 1, R["d1"])
    elif t == 4:
        cube(-1, 0, top + 0.5, 1, 1, 1, R["d1"]); cube(1, 1, top + 0.5, 1, 1, 1, R["d1"]); cube(0, -1, top + 0.5, 1, 1, 1, R["d1"])
    elif t == 5:
        cube(-0.5, -2, cy, 1, 1, H - 3, R["d1"], True); cube(2, 0, cy, 1, 1, H - 3, R["d1"], True)
    elif t == 6:
        cube(-1, -2, y0 + 2.5, 1, 1, 1, R["d1"], True); cube(2, 1, y0 + 7, 1, 1, 1, R["d1"], True)
        for a, b in ((-3, -3), (-3, 3), (3, -3), (3, 3)): cube(a, b, cy + 1, 1, 1, 1, R["d2"], True)
    elif t == 7:
        S = seven
        if S is SEVEN["dino"]:   # amber cubes set in the bone, bone plates for a crown
            for x, y, z in ((-1, -2, y0 + 2.5), (1.5, -2, y0 + 8.5), (2, 1, y0 + 4.5), (-2, 0.5, y0 + 8)):
                cube(x, y, z, 1, 1, 1, S["d1"], True)
        elif S is SEVEN["candy"]:  # icing drips from the upper slab's top edge
            for x, hh in ((-1.5, 1.5), (0.5, 2.5), (1.5, 1)):
                cube(x, -2, top - 1 - hh / 2, 1, 0.4, hh, S["d1"])
            for y, hh in ((-0.5, 2), (1.5, 1)):
                cube(2, y, top - 1 - hh / 2, 0.4, 1, hh, S["d1"])
        else:                    # Neon seams down the slabs
            cube(-1, -2, cy, 1, 0.3, H - 2, S["d1"], True); cube(1, -2, cy, 1, 0.3, H - 2, S["d1"], True)
            cube(2, 0, cy, 0.3, 1, H - 2, S["d1"], True)
        # the crown: four tall corner plates and four short edge plates on the cap (none in the chain's column)
        neon = S is SEVEN["grid"]
        for a, b in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
            cube(a, b, top + 1, 1, 1, 2, S["crown"], neon)
            if S is SEVEN["dino"]: cube(a, b, top + 2.5, 1, 1, 1, S["d1"], True)   # amber tips
        for a, b in ((0, -1), (0, 1), (-1, 0), (1, 0)): cube(a, b, top + 0.5, 1, 1, 1, S["crown"], neon)
    # chain from the beam down to the cap
    zt, zb = 15.0, top
    n = max(1, round((zt - zb) / 1.5)); h = (zt - zb) / n
    for k in range(n): L.box("chain", (0.8, 0.8, h * 0.9), (ox, 0, zt - (k + 0.5) * h), L.mat_smooth(INK))

out = os.path.join(L.outdir(), "bags")
# row: 1..6 and the three 7s
L.clear(); L.setup(2400, 760)
L.ground(220, "#A9D86B", centre=(40, 0))
xs = []
for t in range(1, 7):
    x = (t - 1) * 8.5; bag(t, ROWS[t - 1], x); xs.append(x)
for i, key in enumerate(("dino", "candy", "grid")):
    x = 6 * 8.5 + 4 + i * 9.5; bag(7, SEVEN[key], x, SEVEN[key]); xs.append(x)
L.avatar((-6, -3, 0))
L.camera(((xs[0] + xs[-1]) / 2 - 3, 0, 8), 6, 5, 118, lens=50)
L.render(os.path.join(out, "bags_row.png"))
# single bag 7 renders for the zone 7 board, and bag 6 vs 7A close
for key in SEVEN:
    L.clear(); L.setup(520, 760); L.ground(40, "#A9D86B")
    bag(7, SEVEN[key], 0, SEVEN[key])
    L.camera((0, 0, 8.5), 25, 10, 38, lens=50)
    L.render(os.path.join(L.outdir(), "zone7", "bag7_%s.png" % key))
L.clear(); L.setup(1000, 760); L.ground(60, "#A9D86B")
bag(6, ROWS[5], -5); bag(7, SEVEN["dino"], 5, SEVEN["dino"]); L.avatar((-12, -4, 0))
L.camera((-1, 0, 8), 18, 8, 48, lens=50)
L.render(os.path.join(out, "bag6_vs_7A.png"))
