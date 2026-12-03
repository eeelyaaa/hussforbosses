"""M7.5 wave 0 builder (modeler-3d, 2026-12-02): Zone 7's ten creatures and the weekly special Rascal Ringtail. Headless:
  python tools/blender/m75_specs.py        (first: writes tools/blender/bosses/<id>.json from the approved concept data)
  D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/build_m75.py -- [id ...] [--no-export]
Same route as batches B and C (build_m6c.py, unchanged): build_boss.py used as a library, UNCHANGED, atlas route only, a 512
atlas (16 x 16 cells of 32 px) with its OWN append-only registry tools/blender/m75_atlas_cells.json and its own PNG
assets-src/models/m7/m75-atlas.png. The m7 atlas (m7-atlas.png, 256, 64 cells) is the giant's and already uploaded
(texture 78242115033255): its 64 cells cannot hold these 79 colours and growing it would move the giant's UVs, so this batch
gets its own atlas, as each M6 batch did (TEAM CALL M75-MOD-1). It never writes atlas_cells.json, boss-atlas.png,
m7_atlas_cells.json, m7-atlas.png or any m5/m6 registry or atlas.
Per creature, into assets-src/models/m7/: <id>_atlas.fbx (one mesh per moving group, named as the group), <id>_neon.fbx
(<Group>_Neon meshes: the amber Neon cubes, atlas UVs as batch C) when the creature has Neon, and <id>.groups.json
(triangles, size, body type, tier height H, pivots). Checks and renders: verify_m75.py."""
import bpy, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
B.ATLAS = 512
REPO = B.REPO
OUT = os.path.join(REPO, "assets-src", "models", "m7")
REG = os.path.join(B.HERE, "m75_atlas_cells.json")
ATLAS_PNG = os.path.join(OUT, "m75-atlas.png")
IDS = ["z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap"]
NAMES = {"z7_t1": "Nip Raptor", "z7_t1b": "Munch Fern", "z7_t2": "Bonk Dome", "z7_t2b": "Swoop Ptero", "z7_t3": "Club Tail",
         "z7_t3b": "Sail Back", "z7_t4": "Triple Horn", "z7_t4b": "Spike Stego", "z7_t5": "Tower Neck", "z7_t6": "Rumble Rex",
         "sp_scrap": "Rascal Ringtail"}
TIER = {"z7_t1": "Common", "z7_t1b": "Common", "z7_t2": "Uncommon", "z7_t2b": "Uncommon", "z7_t3": "Rare", "z7_t3b": "Rare",
        "z7_t4": "Epic", "z7_t4b": "Epic", "z7_t5": "Legendary", "z7_t6": "Mythic", "sp_scrap": "Special (earns like a Rare)"}
# body types: the brief's table (1 biped, 2 squat, 3 tailed striker, 4 charger, 5 rearing swayer, 6 flyer, 7 floater)
BODY = {"z7_t1": 1, "z7_t1b": 2, "z7_t2": 4, "z7_t2b": 6, "z7_t3": 3, "z7_t3b": 1, "z7_t4": 4, "z7_t4b": 3, "z7_t5": 5,
        "z7_t6": 1, "sp_scrap": 1}
BODYNAME = {1: "biped", 2: "squat", 3: "tailed striker", 4: "charger", 5: "rearing swayer", 6: "flyer", 7: "floater"}
# triangle target / hard cap and tier height H: batches A to C's table (m6-creatures-b.md s0.1-0.7, build_m6c.py); the panda
# earns like a Rare, so it gets the Rare row (cube 0.26 as drawn). Legendary uses batch C's 14,000 cap (stricter than A's 18,000).
TT = {"Common": (5000, 6600, 4.0), "Uncommon": (6500, 9600, 5.3), "Rare": (8000, 11200, 6.8), "Epic": (9500, 10300, 8.3),
      "Legendary": (11000, 14000, 10.9), "Mythic": (13000, 14000, 14.0)}
ROW = {cid: TT["Rare" if cid == "sp_scrap" else TIER[cid]] for cid in IDS}
TARGET = {c: r[0] for c, r in ROW.items()}
CAP = {c: r[1] for c, r in ROW.items()}
TIERH = {c: r[2] for c, r in ROW.items()}
GLOWCAP = {"Common": .03, "Uncommon": .03, "Rare": .06, "Epic": .06, "Legendary": .10, "Mythic": .15}
FISTS = ("FistL", "FistR")


def load(cid):
    return B.load(os.path.join(B.HERE, "bosses", cid + ".json"))


def registry():
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    for cid in IDS:
        p = os.path.join(B.HERE, "bosses", cid + ".json")
        if not os.path.exists(p):
            continue
        for h in load(cid)["palette"].values():
            h = h.upper()
            if h not in reg:
                reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "m75 atlas full"
    json.dump(reg, open(REG, "w"), indent=1, sort_keys=True)
    return reg


def atlas_image(reg):
    import tempfile
    tmp = tempfile.mkdtemp()
    old = B.OUT; B.OUT = tmp          # write_atlas saves to B.OUT/boss-atlas.png: point it at a temp dir, never the shared one
    try:
        im = B.write_atlas(reg)
    finally:
        B.OUT = old
    os.makedirs(OUT, exist_ok=True)
    im.filepath_raw = ATLAS_PNG; im.save()
    return im


def components(ob):
    me = ob.data
    par = list(range(len(me.vertices)))
    def f(a):
        while par[a] != a:
            par[a] = par[par[a]]; a = par[a]
        return a
    for p in me.polygons:
        vs = p.vertices
        for v in vs[1:]:
            par[f(v)] = f(vs[0])
    return len(set(f(v) for p in me.polygons for v in p.vertices))


def build(cid, reg, im=None, clear=True):
    data = load(cid)
    if clear:
        B.clear_scene()
        im = atlas_image(reg)
    cube = data["cube"]; pal = data["palette"]; neon = set(data.get("neon", []))
    vox = B.voxelize(data); fs = B.faces(vox)
    am = B.material_atlas(im); am.name = "m75-atlas"
    main, nobs = [], []
    for g in data["groups"]:
        gf = [(g_, r, di, c, reg[pal[r].upper()]) for g_, r, di, c in fs if g_ == g and r not in neon]
        nf = [(g_, r, di, c, reg[pal[r].upper()]) for g_, r, di, c in fs if g_ == g and r in neon]
        if gf:
            ob = B.build_mesh(g, gf, cube); ob.data.materials.append(am); main.append(ob)
        if nf:
            ob = B.build_mesh(g + "_Neon", nf, cube); ob.data.materials.append(am); nobs.append(ob)
    bb = [min(k[i] for k in vox) for i in range(3)] + [max(k[i] for k in vox) + 1 for i in range(3)]
    size = [round((bb[i + 3] - bb[i]) * cube, 2) for i in range(3)]
    tm = sum(B.tris(o) for o in main); tn = sum(B.tris(o) for o in nobs)
    outer = [k for k in vox if any(vox.get((k[0] + d[0][0], k[1] + d[0][1], k[2] + d[0][2])) is None for d in B.DIRS)]
    nshare = round(sum(1 for k in outer if vox[k][1] in neon) / max(1, len(outer)), 4)
    tier = TIER[cid]
    rep = {"id": cid, "name": NAMES[cid], "tier": tier, "body_type": BODY[cid], "body_type_name": BODYNAME[BODY[cid]],
           "cube": cube, "cubes": len(vox), "bbox_cubes": bb,
           "tris": tm + tn, "tris_main": tm, "tris_neon": tn, "target": TARGET[cid], "hard_cap": CAP[cid],
           "meshes": [(o.name, B.tris(o), components(o)) for o in main], "neon_meshes": [(o.name, B.tris(o)) for o in nobs],
           "size_studs_roblox_xyz": [size[0], size[2], size[1]], "height_studs_built": size[2],
           "tier_height_studs": TIERH[cid], "H": TIERH[cid],
           "neon_share_of_surface_cubes": nshare, "glow_cap": GLOWCAP["Rare" if cid == "sp_scrap" else tier],
           "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
           "palette_cells": {k: reg[v.upper()] for k, v in pal.items()},
           "pivot_rule": "Blender (x,y,z) -> Roblox (-x,z,y); model origin = middle of the feet, front = Blender -y (Roblox -Z); group pivots are numbers here, not in the FBX"}
    gp = {}
    H = TIERH[cid]
    for g, v in data["groups"].items():
        px, py, pz = [c * cube for c in v["pivot"]]
        gp[g] = {"pivot_cubes_blender": v["pivot"], "pivot_studs_blender": [round(px, 4), round(py, 4), round(pz, 4)],
                 "pivot_studs_roblox_offset_from_model_pivot": [round(-px, 4), round(pz, 4), round(py, 4)],
                 "pivot_fraction_of_tier_height_roblox": [round(-px / H, 3), round(pz / H, 3), round(py / H, 3)]}
    rep["groups"] = gp
    return rep, main, nobs


def export(cid, rep, main, nobs):
    os.makedirs(OUT, exist_ok=True)
    B.export_fbx(os.path.join(OUT, cid + "_atlas.fbx"), main)
    np_ = os.path.join(OUT, cid + "_neon.fbx")
    if nobs:
        B.export_fbx(np_, nobs)
    elif os.path.exists(np_):
        os.remove(np_)
    json.dump(rep, open(os.path.join(OUT, cid + ".groups.json"), "w"), indent=1)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = [a for a in argv if not a.startswith("--")] or IDS
    reg = registry()
    for cid in ids:
        rep, main, nobs = build(cid, reg)
        if "--no-export" not in argv:
            export(cid, rep, main, nobs)
        print("M75 %s tris=%d (main %d neon %d) target=%d cap=%d cubes=%d size(RobloxXYZ)=%s H=%s meshes=%s neon=%s share=%s/%s" % (
            cid, rep["tris"], rep["tris_main"], rep["tris_neon"], rep["target"], rep["hard_cap"], rep["cubes"],
            rep["size_studs_roblox_xyz"], rep["tier_height_studs"], rep["meshes"], rep["neon_meshes"],
            rep["neon_share_of_surface_cubes"], rep["glow_cap"]))
