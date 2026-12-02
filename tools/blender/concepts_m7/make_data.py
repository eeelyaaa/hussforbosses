"""Writes the concept voxel data for the M7 look boards (art-director, 2026-12-02), in build_boss's JSON format so the
modeler can start from the manager's pick: python tools/blender/concepts_m7/make_data.py
Coordinates are cube indices: x across (mirror: x -> -x-1), y depth (front = -y), z up from the feet.
CONCEPT DATA: no groups beyond Body/Fists, no pivots checked, no triangle budget; the modeler rebuilds to the rig."""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))

def bx(x0, y0, z0, x1, y1, z1, c, g="Body", m=True, **k):
    f = {"box": [x0, y0, z0, x1, y1, z1], "g": g, "c": c if isinstance(c, list) else [c]}
    if m: f["mirror"] = True
    if g == "FistR": f["mirror_group"] = "FistL"
    f.update(k); return f

def paint(x0, y0, z0, x1, y1, z1, c, m=True):
    return bx(x0, y0, z0, x1, y1, z1, c, m=m, paint=True)

def seg(a, b, r, c, g="Body", m=True):
    f = {"seg": list(a) + list(b) + [r], "g": g, "c": c if isinstance(c, list) else [c]}
    if m: f["mirror"] = True
    if g == "FistR": f["mirror_group"] = "FistL"
    return f

def cyl(ax, c1, c2, r, lo, hi, c, g="Body"):
    return {"cyl": [ax, c1, c2, r, lo, hi], "g": g, "c": c if isinstance(c, list) else [c]}

FACE = {"white": "#F2F5F8", "ink": "#14151C", "mouth": "#6E1E2E", "pink": "#F197BA"}
GROUPS = {"Body": {"pivot": [0, 0, 0]}, "FistL": {"pivot": [0, 0, 0]}, "FistR": {"pivot": [0, 0, 0]}}

# ---------------------------------------------------------------- A. Grumble Hill: a piece of zone 1 that wakes up
A = {"_doc": "M7 giant, look A (CONCEPT): Grumble Hill. A stepped, flat-topped hill of zone 1 (grass ledges, dirt and "
     "slate-cliff sides) on two stumpy slate legs, a tree on its top, two huge slate-cliff fists with grass on the "
     "knuckles. Face on the middle step; eyes lit. Colours are zone 1's (style guide 3, World: zones).",
     "id": "concept_giant_a", "cube": 0.7, "groups": GROUPS, "glow": ["eye"],
     "palette": dict(FACE, grass="#A9D86B", grass2="#9CCF5C", lime="#8FD13B", dirt="#7A4B33", dirt2="#86543A",
                     dirt3="#6C4230", slate="#5C6BA8", slate2="#52609A", slate3="#6878B4", leaf="#3F8A3F",
                     leaf2="#4E9C47", trunk="#B5563C", flower="#FF7FB6", eye="#FFF0A6"),
     "fills": []}
F = A["fills"]
F += [bx(4, -6, 0, 12, 5, 6, ["slate", "slate2", "slate3"]),             # legs
      bx(4, -8, 0, 12, -6, 3, ["slate2", "slate"]),                       # toes
      bx(0, -12, 6, 18, 12, 15, ["slate", "slate2", "slate3"]),          # step 1: slate cliff
      bx(0, -12, 15, 18, 12, 17, ["grass", "grass2", "lime"]),           # its grass top
      bx(0, -10, 17, 15, 10, 25, ["dirt", "dirt2", "dirt3"]),            # step 2: dirt
      bx(0, -10, 25, 15, 10, 27, ["grass", "grass2", "lime"]),
      bx(0, -8, 27, 11, 7, 31, ["dirt", "dirt2", "dirt3"]),              # step 3
      bx(0, -8, 31, 11, 7, 33, ["grass", "grass2", "lime"]),
      # the tree on top (cubes, like the zone 1 trees seen from far)
      bx(0, -1, 33, 1, 1, 37, "trunk"),
      bx(0, -4, 37, 4, 3, 40, ["leaf", "leaf2"]), bx(0, -3, 40, 3, 2, 42, ["leaf", "leaf2"]),
      # face on step 2's front (y = -10)
      paint(0, -10, 17, 7, -9, 21, "mouth"),
      paint(0, -10, 17, 6, -9, 18, "pink"),
      paint(1, -10, 20, 2, -9, 21, "white"), paint(3, -10, 20, 4, -9, 21, "white"), paint(5, -10, 20, 6, -9, 21, "white"),
      paint(2, -10, 17, 3, -9, 18, "white"), paint(5, -10, 17, 6, -9, 18, "white"),
      paint(2, -10, 21, 7, -9, 24, "eye"), paint(2, -10, 21, 4, -9, 23, "ink"),
      bx(1, -11, 24, 8, -10, 25, ["slate2"]), bx(1, -11, 23, 3, -10, 24, ["slate2"]),   # angry stepped brow
      # arms and fists: slate cliff blocks, grass on top
      seg((15, -1, 22), (22, -5, 14), 2.6, ["slate", "slate2"]),
      bx(19, -12, 3, 29, -1, 13, ["slate", "slate2", "slate3"], g="FistR"),
      bx(19, -12, 13, 29, -1, 14, ["grass", "grass2"], g="FistR"),
      paint(19, -12, 5, 29, -11, 6, "slate2"), paint(19, -12, 8, 29, -11, 9, "slate2"),
      # flowers on the ledges
      bx(8, -12, 17, 9, -11, 18, "flower"), bx(14, -9, 17, 15, -8, 18, "flower"), bx(4, -8, 33, 5, -7, 34, "flower"),
      bx(11, -10, 27, 12, -9, 28, "flower", m=False), bx(-9, -6, 33, -8, -5, 34, "flower", m=False)]

# ---------------------------------------------------------------- B. Thunder Hippo
B = {"_doc": "M7 giant, look B (CONCEPT): Thunder Hippo. A barrel-bodied hippo standing up, a huge square head that is "
     "mostly open mouth with two big lower tusk-teeth, tiny ears and eyes on bumps, pink belly, round padded fists. "
     "Lilac-grey: a colour no boss uses.", "id": "concept_giant_b", "cube": 0.7, "groups": GROUPS, "glow": ["eye"],
     "palette": dict(FACE, h1="#9A8FB0", h2="#8E83A6", h3="#A69CBB", belly="#F2B3C1", belly2="#EBA4B4",
                     nail="#F4EAD2", dark="#6E6488", eye="#FFF0A6"),
     "fills": []}
F = B["fills"]
F += [bx(3, -6, 0, 11, 5, 7, ["h1", "h2", "h3"]), bx(3, -7, 0, 11, -6, 2, "nail"),
      cyl("z", 0, 0, 13, 7, 24, ["h1", "h2", "h3"]),
      cyl("z", 0, 0, 12, 24, 26, ["h1", "h2"]),
      bx(0, -14, 9, 8, -10, 22, ["belly", "belly2"]),                    # belly plate on the front
      # head: wide box, upper jaw and lower jaw, open mouth
      bx(0, -9, 26, 11, 7, 36, ["h1", "h2", "h3"]),
      bx(0, -17, 31, 11, -9, 36, ["h1", "h2", "h3"]),                    # upper jaw / snout
      bx(0, -16, 25, 10, -9, 28, ["h1", "h2"]),                          # lower jaw
      bx(0, -16, 28, 10, -10, 31, "mouth"),                              # mouth inside
      bx(0, -15, 28, 7, -10, 29, "pink"),                                # tongue
      bx(2, -17, 28, 4, -15, 31, "white"), bx(7, -17, 28, 9, -15, 30, "white"),   # tusk-teeth up from the jaw
      bx(1, -18, 30, 10, -17, 31, "white"),                              # top teeth row
      paint(2, -18, 30, 3, -17, 31, "mouth"), paint(5, -18, 30, 6, -17, 31, "mouth"), paint(8, -18, 30, 9, -17, 31, "mouth"),
      bx(1, -17, 34, 4, -15, 36, "dark"),                                # nostrils
      bx(3, -9, 36, 8, -5, 39, ["h1", "h3"]),                            # eye bumps
      paint(3, -9, 36, 8, -8, 39, "eye"), paint(3, -9, 36, 5, -8, 38, "ink"),
      bx(3, -10, 39, 9, -8, 40, "dark"), bx(3, -10, 38, 5, -8, 39, "dark"),        # brow
      bx(8, -2, 36, 10, 1, 38, ["h2"]), paint(8, -2, 36, 10, -1, 38, "belly"),     # little ears
      seg((12, 0, 21), (15, -3, 13), 3.2, ["h1", "h2"]),
      {"ball": [17.5, -5.5, 10.5, 5.4], "g": "FistR", "c": ["h2", "h1", "h3"], "mirror": True, "mirror_group": "FistL"},
      bx(13, -11, 8, 22, -9, 14, ["belly", "belly2"], g="FistR")]   # pink knuckle pads

# ---------------------------------------------------------------- C. Castle Clobber
C = {"_doc": "M7 giant, look C (CONCEPT): Castle Clobber. A brick watchtower that walked off a wall: battlements for a "
     "crown, a window slit with two lit eyes, a gate for a mouth with square teeth, stone block fists, ivy. "
     "Hub-wall brick colours.", "id": "concept_giant_c", "cube": 0.7, "groups": GROUPS, "glow": ["eye"],
     "palette": dict(FACE, b1="#B5563C", b2="#C46748", b3="#A44C35", cream="#E8D9B0", cream2="#DCCB9E",
                     stone="#8C93A3", stone2="#7D8495", stone3="#9AA1B0", ivy="#3F8A3F", ivy2="#55A04A",
                     slit="#2A2230", eye="#FFF0A6"),
     "fills": []}
F = C["fills"]
F += [bx(3, -5, 0, 10, 5, 8, ["stone", "stone2", "stone3"]),
      bx(0, -9, 8, 11, 9, 31, ["b1", "b2", "b3"]),
      bx(0, -10, 8, 12, 10, 10, ["cream", "cream2"]),                    # base course
      bx(0, -10, 18, 12, 10, 19, ["cream", "cream2"]),                   # band
      bx(0, -10, 31, 12, 10, 33, ["cream", "cream2"]),                   # battlement walk
      bx(9, -10, 33, 12, -7, 37, ["b1", "b2"]), bx(9, 7, 33, 12, 10, 37, ["b1", "b2"]),
      bx(3, -10, 33, 6, -8, 37, ["b1", "b2"]), bx(9, -2, 33, 12, 2, 37, ["b1", "b2"]),
      bx(0, -2, 33, 1, 2, 36, ["b1", "b2"]),
      bx(0, -10, 33, 1, -8, 37, ["b1", "b2"]),
      # window slit with lit eyes
      paint(0, -9, 23, 8, -8, 27, "slit"),
      paint(2, -9, 24, 6, -8, 27, "eye"), paint(2, -9, 24, 4, -8, 26, "ink"),
      bx(0, -10, 27, 9, -9, 28, ["cream"]), bx(0, -10, 26, 3, -9, 27, ["cream"]),   # stepped angry brow ledge
      # gate mouth with square teeth
      paint(0, -9, 11, 5, -8, 17, "mouth"), paint(0, -9, 16, 4, -8, 17, "mouth"),
      paint(0, -9, 11, 4, -8, 12, "pink"),
      paint(0, -9, 16, 1, -8, 17, "white"), paint(2, -9, 16, 3, -8, 17, "white"), paint(4, -9, 15, 5, -8, 17, "white"),
      paint(1, -9, 11, 2, -8, 12, "white"), paint(3, -9, 11, 4, -8, 13, "white"),
      # arms and fists
      bx(11, -3, 20, 15, 3, 28, ["b1", "b2", "b3"]),
      seg((14, -1, 21), (16, -4, 15), 2.4, ["b1", "b2"]),
      bx(13, -10, 5, 23, 1, 15, ["stone", "stone2", "stone3"], g="FistR"),
      paint(13, -10, 7, 23, -9, 8, "stone2"), paint(13, -10, 11, 23, -9, 12, "stone2"),
      # ivy
      bx(-12, -10, 10, -11, -9, 22, ["ivy", "ivy2"], m=False), bx(-11, -10, 19, -9, -9, 21, ["ivy", "ivy2"], m=False),
      bx(8, -10, 28, 10, -9, 31, ["ivy", "ivy2"], m=False), bx(10, -10, 21, 11, -9, 31, ["ivy", "ivy2"], m=False)]

# ---------------------------------------------------------------- P2-ART2: Munch Fern (a carnivorous plant)
D = {"_doc": "P2-ART2 (CONCEPT): Munch Fern, a giant prehistoric snapping plant. A clam-shaped trap head on a thick "
     "stalk, rows of cream spike-teeth on the trap's rims, two broad leaf fists, a root-ball pot of tar-dark earth "
     "for feet. Not an animal: no boss, special or pet is a plant.", "id": "concept_munchfern", "cube": 0.26,
     "groups": GROUPS, "glow": [],
     "palette": dict(FACE, fern="#3E8E4A", fern2="#4FA052", fern3="#357B40", trap="#C23B5A", trap2="#AE3350",
                     inside="#F6C6D2", spike="#F2EAD0", stalk="#6C9A3A", stalk2="#5E8A32", root="#5A4636",
                     root2="#4A3A2E", moss="#B7C96A"),
     "fills": []}
F = D["fills"]
F += [cyl("z", 0, 0, 5.5, 0, 4, ["root", "root2"]),                   # root ball
      cyl("z", 0, 0, 6.5, 4, 5, ["moss"]),
      bx(3, -7, 0, 6, -4, 2, ["root2"]), bx(-6, 3, 0, -3, 6, 2, ["root2"], m=False),     # roots poking out
      cyl("z", 0, 0, 2.6, 5, 13, ["stalk", "stalk2"]),                   # stalk
      # trap: upper and lower lobes, open like a clam toward the front
      bx(0, -8, 13, 7, 4, 16, ["trap", "trap2"]),                        # lower lobe
      bx(0, -8, 16, 7, -1, 17, ["inside"]),
      bx(0, -9, 20, 7, 3, 25, ["trap", "trap2"]),                        # upper lobe
      bx(0, -8, 19, 7, -1, 20, ["inside"]),
      bx(0, 1, 16, 6, 4, 20, ["fern", "fern3"]),                         # hinge
      bx(0, -9, 25, 6, 2, 26, ["fern", "fern2"]),                        # green top of the trap
      # spike teeth on both rims
      bx(0, -9, 17, 1, -8, 18, "spike"), bx(2, -9, 17, 3, -8, 18, "spike"), bx(4, -9, 17, 5, -8, 18, "spike"), bx(6, -9, 16, 7, -8, 18, "spike"),
      bx(1, -10, 19, 2, -9, 20, "spike"), bx(3, -10, 19, 4, -9, 20, "spike"), bx(5, -10, 19, 6, -9, 20, "spike"),
      # eyes on top of the upper lobe, angry brow
      bx(1, -7, 26, 5, -4, 29, ["white"]), paint(1, -7, 26, 3, -6, 28, "ink"),
      bx(1, -8, 29, 6, -6, 30, ["fern3"]), bx(1, -8, 28, 3, -6, 29, ["fern3"]),
      # leaf arms ending in broad leaf fists
      seg((2, 0, 10), (8, -2, 11), 1.4, ["fern", "fern2"]),
      bx(7, -6, 7, 13, 1, 14, ["fern", "fern2", "fern3"], g="FistR"),
      paint(7, -6, 10, 13, -5, 11, "stalk"),
      # fronds behind
      seg((0, 3, 12), (-5, 7, 20), 1.0, ["fern2", "fern3"], m=False), seg((0, 3, 12), (5, 8, 18), 1.0, ["fern2", "fern3"], m=False)]

for d in (A, B, C, D):
    p = os.path.join(HERE, d["id"] + ".json")
    json.dump(d, open(p, "w"), indent=1)
    print("wrote", p)
