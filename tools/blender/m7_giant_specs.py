"""M7 W0-MOD spec generator: the giant (sp_giant), look A "Grumble Hill" (PROVISIONAL until the manager picks).
  python tools/blender/m7_giant_specs.py          (plain python, no Blender) -> tools/blender/bosses/sp_giant.json
Rebuilt from tools/blender/concepts_m7/concept_giant_a.json (art-director, requirements/m7-giant-look.md) to the rig:
groups Body (three steps, legs, face), FistL / FistR (arm + fist, swing at the shoulder), Sig (the tree, sways at its foot).
The geometry is made here as a voxel grid (so notches can be carved out of the steps), then written as build_boss fills
(boxes; colour lists picked per cube by build_boss's hash, as every boss). No `mirror` flags: both sides are written out,
and the notches and grass overhangs are deliberately not symmetric (a hill, not a cake).
Coordinates are cube indices: x across (Blender +x = the creature's left), y depth (front = -y), z up, feet at z 0.
Cube 0.7 studs; 41 cubes tall = 28.7 studs with the tree (the top step's grass at 21 studs; the tree is part of the
silhouette the look was drawn with)."""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "bosses", "sp_giant.json")

PAL = {"white": "#F2F5F8", "ink": "#14151C", "mouth": "#6E1E2E", "pink": "#F197BA",
       "grass": "#A9D86B", "grass2": "#9CCF5C", "lime": "#8FD13B", "dirt": "#7A4B33", "dirt2": "#86543A",
       "dirt3": "#6C4230", "slate": "#5C6BA8", "slate2": "#52609A", "slate3": "#6878B4", "leaf": "#3F8A3F",
       "leaf2": "#4E9C47", "trunk": "#B5563C", "flower": "#FF7FB6", "eye": "#FFF0A6"}
GRASS = ("grass", "grass", "grass2", "lime")
DIRT = ("dirt", "dirt2", "dirt3")
CLIFF = ("slate", "slate2", "slate3")
LEAF = ("leaf", "leaf2")

V = {}  # (x, y, z) -> (group, colours tuple)


def put(x, y, z, g, c, over=True):
    if over or (x, y, z) not in V:
        V[(x, y, z)] = (g, c if isinstance(c, tuple) else (c,))


def box(x0, y0, z0, x1, y1, z1, g, c, over=True):
    for x in range(x0, x1):
        for y in range(y0, y1):
            for z in range(z0, z1):
                put(x, y, z, g, c, over)


def cut(x0, y0, z0, x1, y1, z1):
    for x in range(x0, x1):
        for y in range(y0, y1):
            for z in range(z0, z1):
                V.pop((x, y, z), None)


def paint(x0, y0, z0, x1, y1, z1, c):
    for x in range(x0, x1):
        for y in range(y0, y1):
            for z in range(z0, z1):
                if (x, y, z) in V:
                    V[(x, y, z)] = (V[(x, y, z)][0], c if isinstance(c, tuple) else (c,))


def seg(a, b, r, g, c, keep=None):
    """capsule cut flat at the ends, cubes added only where empty (an arm never eats the body)"""
    import math
    d = [b[i] - a[i] for i in range(3)]; L2 = sum(t * t for t in d)
    R = int(math.ceil(r)) + 1
    for x in range(int(min(a[0], b[0])) - R, int(max(a[0], b[0])) + R + 1):
        for y in range(int(min(a[1], b[1])) - R, int(max(a[1], b[1])) + R + 1):
            for z in range(int(min(a[2], b[2])) - R, int(max(a[2], b[2])) + R + 1):
                w = (x + .5 - a[0], y + .5 - a[1], z + .5 - a[2])
                t = sum(p * q for p, q in zip(w, d)) / L2
                if keep and not keep(x, z):
                    continue
                if 0 <= t <= 1 and sum((p - t * q) ** 2 for p, q in zip(w, d)) <= r * r:
                    put(x, y, z, g, c, over=False)


# ---- the three steps: (x half-width, y front, y back, z bottom, z grass bottom, z top) -------------------------------
STEPS = [  # cliff step, dirt step, dirt step
    (15, -11, 10, 5, 13, 15, CLIFF),
    (13, -9, 9, 15, 22, 24, DIRT),
    (9, -7, 6, 24, 28, 30, DIRT),
]
for hw, y0, y1, zb, zg, zt, side in STEPS:
    box(-hw, y0, zb, hw, y1, zg, "Body", side)
    box(-hw, y0, zg, hw, y1, zt, "Body", GRASS)

# legs and toes (stumpy slate)
for sx in (1, -1):
    xa, xb = (3, 10) if sx > 0 else (-10, -3)
    box(xa, -4, 0, xb, 3, 5, "Body", CLIFF)
    box(xa, -6, 0, xb, -4, 2, "Body", CLIFF)
    paint(xa, -6, 1, xb, -4, 2, "slate2")

# ---- breaking the cake: stepped corners, recessed cliff/dirt slabs under the grass (the grass hangs over), drips -----
# corners: (step index, x sign, y sign, depth 1 or 2). Depth 2 = a two-cube stair down the corner, full height.
CORNERS = [(0, 1, -1, 2), (0, -1, -1, 1), (0, 1, 1, 1), (0, -1, 1, 2),
           (1, 1, -1, 1), (1, -1, -1, 2), (1, 1, 1, 2), (1, -1, 1, 1),
           (2, 1, -1, 2), (2, -1, -1, 1), (2, 1, 1, 1), (2, -1, 1, 1)]
for si, sx, sy, dep in CORNERS:
    hw, y0, y1, zb, zg, zt, _ = STEPS[si]
    xe = hw - 1 if sx > 0 else -hw          # the corner column's x
    ye = y0 if sy < 0 else y1 - 1
    for k in range(dep):                     # stair: (k, dep-1-k) cubes in from the corner
        for i in range(dep - k):
            cut(xe - sx * k, ye - sy * i, zb, xe - sx * k + 1, ye - sy * i + 1, zt)

# recessed slabs: the cliff/dirt side steps in by one cube under a run of grass, so the grass ledge hangs one cube
# over it. (step, face, from, to, height of the recess from the grass down). face: "f" front (-y), "b" back, "l" +x, "r" -x
RECESS = [(0, "f", -15, -11, 3), (0, "f", 11, 15, 4), (0, "f", -3, 3, 2), (0, "b", -8, 1, 3), (0, "b", 6, 13, 5),
          (0, "l", -8, -2, 4), (0, "l", 4, 9, 2), (0, "r", -6, 1, 3), (0, "r", 5, 10, 5),
          (1, "f", -12, -9, 3), (1, "f", 9, 12, 2), (1, "b", -6, 2, 3), (1, "l", -5, 1, 2), (1, "l", 3, 7, 4),
          (1, "r", -7, -2, 3), (1, "r", 2, 6, 2),
          (2, "f", -8, -5, 2), (2, "f", 5, 8, 2), (2, "b", -4, 3, 2), (2, "l", -4, 2, 2), (2, "r", -2, 4, 2)]
for si, face, a, b, h in RECESS:
    hw, y0, y1, zb, zg, zt, _ = STEPS[si]
    z0 = max(zb, zg - h)
    if face == "f": cut(a, y0, z0, b, y0 + 1, zg)
    elif face == "b": cut(a, y1 - 1, z0, b, y1, zg)
    elif face == "l": cut(hw - 1, a, z0, hw, b, zg)
    else: cut(-hw, a, z0, -hw + 1, b, zg)

# grass drips: grass cubes running 1 to 2 cubes down the cliff/dirt face in places (paint only, adds nothing)
DRIPS = [(0, "f", -9, 2), (0, "f", -8, 1), (0, "f", 6, 2), (0, "f", 9, 1), (0, "l", 0, 2), (0, "r", -8, 1), (0, "r", 3, 2),
         (0, "b", 3, 1), (1, "f", -7, 1), (1, "f", 8, 1), (1, "l", 8, 2), (1, "r", 7, 1), (2, "l", 4, 1), (2, "r", -5, 1)]
for si, face, at, n in DRIPS:
    hw, y0, y1, zb, zg, zt, _ = STEPS[si]
    if face == "f": paint(at, y0, zg - n, at + 1, y0 + 1, zg, GRASS)
    elif face == "b": paint(at, y1 - 1, zg - n, at + 1, y1, zg, GRASS)
    elif face == "l": paint(hw - 1, at, zg - n, hw, at + 1, zg, GRASS)
    else: paint(-hw, at, zg - n, -hw + 1, at + 1, zg, GRASS)

# slate rock showing low on the dirt steps (the hill's bones), and a darker strata line on the cliff
paint(-13, -9, 15, 13, 9, 16, ("slate", "slate2", "dirt3"))
paint(-15, -11, 8, 15, 10, 9, ("slate2", "slate2", "slate"))

# ---- face on the middle step's front (y = -9) ------------------------------------------------------------------------
FY = -9
paint(-7, FY, 15, 7, FY + 1, 19, "mouth")                # open mouth, 14 x 4 (rows z15..18)
paint(-6, FY, 15, 6, FY + 1, 16, "pink")                 # tongue on the bottom row
for x in (-6, -4, -2, 1, 3, 5):                          # top row of square white teeth
    paint(x, FY, 18, x + 1, FY + 1, 19, "white")
for x in (-5, 4):                                        # two bottom teeth
    paint(x, FY, 15, x + 1, FY + 1, 16, "white")
for sx in (1, -1):                                       # eyes 4 x 3, lit; pupils 2 x 2 inner-lower (ink, not lit)
    xa = 1 if sx > 0 else -5
    paint(xa, FY, 19, xa + 4, FY + 1, 22, "eye")
    pa = 1 if sx > 0 else -3
    paint(pa, FY, 19, pa + 2, FY + 1, 21, "ink")
    # stepped angry brow, one cube proud: high at the outside, low at the middle
    xo = (0, 6) if sx > 0 else (-6, 0)
    box(xo[0], FY - 1, 22, xo[1], FY, 23, "Body", ("slate2",))
    xi = (0, 2) if sx > 0 else (-2, 0)
    box(xi[0], FY - 1, 21, xi[1], FY, 22, "Body", ("slate2",))

# flowers on the ledges (zone 1's pink), single cubes
for p in [(8, -11, 15), (-12, -10, 15), (14, -2, 15), (-14, 5, 15), (5, -8, 24), (-10, -6, 24), (11, 4, 24),
          (4, -6, 30), (-7, 3, 30), (-3, -6, 30)]:
    if (p[0], p[1], p[2] - 1) in V:
        put(*p, "Body", "flower")

# ---- Sig: the tree on top (trunk foot at z 30) -----------------------------------------------------------------------
box(-1, -1, 30, 1, 1, 35, "Sig", "trunk")
box(-4, -4, 35, 4, 3, 38, "Sig", LEAF)
box(-3, -3, 38, 3, 2, 40, "Sig", LEAF)
box(-1, -2, 40, 2, 1, 41, "Sig", LEAF)
cut(-4, -4, 35, -3, -3, 38); cut(3, 2, 35, 4, 3, 38); cut(3, -4, 37, 4, -3, 38)     # nibble the canopy corners

# ---- arms and fists (FistL = +x, the creature's left; FistR mirrors it) ------------------------------------------------
for sx, g in ((1, "FistL"), (-1, "FistR")):
    def X(a, b):  # x range [a, b) on the +x side mirrored to the -x side
        return (a, b) if sx > 0 else (-b, -a)
    xa, xb = X(16, 26)
    box(xa, -10, 3, xb, -2, 11, g, CLIFF)                 # the fist: 10 wide x 8 deep x 8 tall slate cliff
    box(xa, -10, 11, xb, -2, 13, g, GRASS)                # grass on the knuckles
    paint(xa, -10, 5, xb, -9, 6, "slate2"); paint(xa, -10, 8, xb, -9, 9, "slate2")   # finger lines on the front
    # notches on the fist's outer corners (it is a rock, not a crate)
    c0 = X(25, 26); cut(c0[0], -10, 3, c0[1], -9, 13)
    c1 = X(16, 17); cut(c1[0], -3, 3, c1[1], -2, 6)
    k0 = X(19, 22); paint(k0[0], -10, 12, k0[1], -9, 13, "slate")  # rock showing through the knuckle grass
    # the arm: a short slate capsule from the shoulder (step 2's side) down to the fist's top
    seg((sx * 13.0, -1.0, 20.0), (sx * 21.0, -5.5, 11.5), 2.4, g, ("slate", "slate2"),
        keep=lambda x, z, sx=sx: (x >= 13 if sx > 0 else x < -13) and (z >= 15 or (x >= 15 if sx > 0 else x < -15)))  # never fills the body's notches

# ---- write fills: rectangles of one group and colour list per z layer ------------------------------------------------
def fills():
    out = []
    zs = sorted(set(k[2] for k in V))
    for z in zs:
        left = {(x, y): V[(x, y, z_)] for (x, y, z_) in V if z_ == z}
        while left:
            (x0, y0) = min(left, key=lambda p: (p[1], p[0]))
            key = left[(x0, y0)]
            w = 1
            while left.get((x0 + w, y0)) == key: w += 1
            h = 1
            while all(left.get((x0 + i, y0 + h)) == key for i in range(w)): h += 1
            # grow upward in z too when the whole rectangle repeats (fewer fills, same cubes)
            for i in range(w):
                for j in range(h): del left[(x0 + i, y0 + j)]
            out.append({"g": key[0], "box": [x0, y0, z, x0 + w, y0 + h, z + 1], "c": list(key[1])})
    return out


GROUPS = {"Body": {"pivot": [0, 0, 0]},                 # model pivot: middle of the feet
          "FistL": {"pivot": [13, -1, 20]},             # the shoulder (arm root at step 2's side)
          "FistR": {"pivot": [-13, -1, 20]},
          "Sig": {"pivot": [0, 0, 30]}}                 # the trunk's foot on the top step

if __name__ == "__main__":
    data = {"_doc": "The giant (sp_giant), look A Grumble Hill (PROVISIONAL until the manager picks), "
                    "requirements/m7-giant-look.md. Generated by tools/blender/m7_giant_specs.py (M7 W0-MOD, 2026-12-02).",
            "id": "sp_giant", "cube": 0.7, "height_cubes": 41, "palette": PAL, "groups": GROUPS,
            "fills": fills(), "neon": ["eye"]}
    json.dump(data, open(OUT, "w"), indent=0)
    print("wrote", OUT, len(V), "cubes", len(data["fills"]), "fills")
