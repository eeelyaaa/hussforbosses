"""P2-ART creature renders (concept, art-director 2026-12-02). Headless:
  blender -b --factory-startup --python tools/blender/concepts_m7/render_z7_creatures.py -- OUTDIR [id ...]
Per creature, at its true tier size (cube size from its data): <id>_hero.png (3/4 on the Dino Studs ground with an
avatar), <id>_front.png (front, transparent), <id>_sil.png (solid black 3/4 silhouette, transparent), and
<id>_stats.json (height, cubes, outside faces, glow share). Then lineup.png (all eleven, tier order) and three
neighbour renders against the nearest of the 38 existing creatures and the pets (originality check)."""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib as L
import build_boss as B

out = os.path.join(L.outdir(), "creatures")
os.makedirs(out, exist_ok=True)
GROUND = "#CDBF7E"
IDS = ["concept_z7_t1", "concept_z7_t1b", "concept_z7_t2", "concept_z7_t2b", "concept_z7_t3", "concept_z7_t3b",
       "concept_z7_t4", "concept_z7_t4b", "concept_z7_t5", "concept_z7_t6", "concept_sp_scrap"]
args = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
only = [a for a in args if not a.startswith("-")] or IDS
skip_lineups = "--no-lineups" in args


def data(i):
    return L.load(os.path.join(L.HERE, i + ".json"))


def stats(d):
    vox = B.voxelize(d)
    fs = B.faces(vox, keep_seams=False)
    xs = [k[0] for k in vox]; ys = [k[1] for k in vox]; zs = [k[2] for k in vox]
    glow = set(d.get("neon", []))
    outside = {(x, y, z) for _, _, _, (x, y, z) in fs}
    gl = sum(1 for k in outside if vox[k][1] in glow)
    c = d["cube"]
    return {"id": d["id"], "cube": c, "cubes": len(vox), "height_cubes": max(zs) + 1 - min(zs),
            "height_studs": round((max(zs) + 1 - min(zs)) * c, 2), "width_studs": round((max(xs) + 1 - min(xs)) * c, 2),
            "depth_studs": round((max(ys) + 1 - min(ys)) * c, 2), "outside_faces": len(fs), "tris_unmerged": 2 * len(fs),
            "glow_share_outside": round(gl / max(1, len(outside)), 3)}


for i in only:
    d = data(i)
    st = stats(d)
    json.dump(st, open(os.path.join(out, i + "_stats.json"), "w"), indent=1)
    H = st["height_studs"]; span = max(H, st["depth_studs"], st["width_studs"])
    # hero: 3/4 front-left, avatar on its right for scale
    L.clear(); L.setup(1000, 900)
    L.ground(80, GROUND)
    L.voxels(d, "cr")
    L.avatar((span * 0.55 + 2.5, -2, 0))
    L.camera((span * 0.18, 0, H * 0.45), 32, 12, span * 2.3 + 9, lens=50)
    L.render(os.path.join(out, i + "_hero.png"))
    # front (transparent), slight 3/4 from the right
    L.clear(); L.setup(900, 900, transparent=True)
    L.voxels(d, "cr")
    L.camera((0, 0, H * 0.5), -20, 6, 100, lens=50, ortho=span * 1.25 + 0.6)
    L.render(os.path.join(out, i + "_front.png"))
    # silhouette: solid black, no glow, 3/4
    L.clear(); L.setup(800, 800, transparent=True)
    L.voxels(d, "cr", silhouette=True, glow_keys=[])
    L.camera((0, 0, H * 0.5), -35 if i == "concept_sp_scrap" else 35, 4, 100, lens=50, ortho=span * 1.2 + 0.4)  # the panda: tail side
    L.render(os.path.join(out, i + "_sil.png"))

if not skip_lineups:
    # all eleven in tier order at true size, an avatar first
    L.clear(); L.setup(2400, 900)
    L.ground(220, GROUND, centre=(40, 10))
    L.avatar((-6, 0, 0))
    x = 0.0
    for i in IDS:
        d = data(i); st = json.load(open(os.path.join(out, i + "_stats.json")))
        w = max(st["width_studs"], 3.0)
        x += w / 2 + 1.5
        L.voxels(d, i, loc=(x, 0, 0), rotz=-25)
        x += w / 2 + 1.5
    L.camera((x / 2 - 4, 0, 5), 18, 9, x * 1.45 + 12, lens=50)
    L.render(os.path.join(out, "lineup.png"))

    REQ = os.path.join(B.REPO, "team", "requirements", "m3-pets-look")
    def old(id_):
        return L.boss(id_) if not id_.startswith("pet_") else L.load(os.path.join(REQ, id_ + ".json"))
    rows = {
        "neighbours_a": ["concept_z7_t1", "z2_t3", "z5_t1", "concept_z7_t6", "z5_t5", "concept_z7_t4b"],
        "neighbours_b": ["concept_z7_t2", "z1_t4", "concept_z7_t4", "z5_t3", "concept_z7_t3", "z3_t5"],
        "neighbours_c": ["concept_sp_scrap", "sp_champ", "pet_brawler", "concept_z7_t2b", "z3_t2", "z5_t2",
                         "concept_z7_t5", "z2_t5"],
    }
    for name, ids in rows.items():
        L.clear(); L.setup(2200, 800)
        L.ground(240, GROUND, centre=(40, 10))
        x = 0.0
        for id_ in ids:
            d = data(id_) if id_.startswith("concept_") else old(id_)
            vox = B.voxelize(d); xs = [k[0] for k in vox]
            w = max((max(xs) + 1 - min(xs)) * d["cube"], 3.0)
            x += w / 2 + 1.5
            L.voxels(d, id_, loc=(x, 0, 0), rotz=-25)
            x += w / 2 + 1.5
        L.camera((x / 2 - 1, 0, 4), 18, 9, x * 1.45 + 10, lens=50)
        L.render(os.path.join(out, name + ".png"))
print("DONE")
