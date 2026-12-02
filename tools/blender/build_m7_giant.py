"""M7 W0-MOD builder: the giant (sp_giant). Headless:
  D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/build_m7_giant.py -- [--no-export] [--render]
Same route as the M6 batches (build_m6a.py): build_boss.py used as a library, UNCHANGED, atlas route only, with the giant's
OWN append-only registry tools/blender/m7_atlas_cells.json and its own atlas PNG assets-src/models/m7/m7-atlas.png.
It never writes atlas_cells.json, boss-atlas.png or any m5/m6 registry or atlas (the 36 creatures are untouched).
Writes assets-src/models/m7/sp_giant_atlas.fbx (Body, FistL, FistR, Sig), sp_giant_neon.fbx (Body_Neon: the eyes, the only
glow) and sp_giant.groups.json (triangles, size, pivots). --render writes the check renders to assets-src/renders/m7/giant/."""
import bpy, json, os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
B.ATLAS = 256
REPO = B.REPO
OUT = os.path.join(REPO, "assets-src", "models", "m7")
REND = os.path.join(REPO, "assets-src", "renders", "m7", "giant")
REG = os.path.join(B.HERE, "m7_atlas_cells.json")
ATLAS_PNG = os.path.join(OUT, "m7-atlas.png")
CID = "sp_giant"
CEILING = 12000
STANDING_H = 28.0


def load():
    return B.load(os.path.join(B.HERE, "bosses", CID + ".json"))


def registry(data):
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    for h in data["palette"].values():
        h = h.upper()
        if h not in reg:
            reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "m7 atlas full"
    json.dump(reg, open(REG, "w"), indent=1, sort_keys=True)
    return reg


def atlas_image(reg):
    import tempfile
    tmp = tempfile.mkdtemp()
    old = B.OUT; B.OUT = tmp           # write_atlas saves to B.OUT/boss-atlas.png: point it at a temp dir, never the shared one
    try:
        im = B.write_atlas(reg)
    finally:
        B.OUT = old
    os.makedirs(OUT, exist_ok=True)
    im.filepath_raw = ATLAS_PNG; im.save()
    return im


def build(data, reg, im):
    cube = data["cube"]; pal = data["palette"]; neon = set(data.get("neon", []))
    vox = B.voxelize(data); fs = B.faces(vox)
    am = B.material_atlas(im); am.name = "m7-atlas"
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
    grass_top = max(k[2] for k, v in vox.items() if v[0] == "Body") + 1
    rep = {"id": CID, "name": "Grumble Hill (look A, provisional)", "cube": cube, "cubes": len(vox), "bbox_cubes": bb,
           "tris": tm + tn, "tris_main": tm, "tris_neon": tn, "ceiling": CEILING, "under_ceiling": tm + tn <= CEILING,
           "meshes": [(o.name, B.tris(o)) for o in main], "neon_meshes": [(o.name, B.tris(o)) for o in nobs],
           "size_studs_roblox_xyz": [size[0], size[2], size[1]],
           "height_studs_to_top_grass": round(grass_top * cube, 2), "height_studs_with_tree": size[2],
           "palette_cells": {k: reg[v.upper()] for k, v in pal.items()},
           "pivot_rule": "Blender (x,y,z) -> Roblox (-x,z,y); model origin = middle of the feet, front = Blender -y (Roblox -Z); group pivots are numbers here, not in the FBX"}
    gp = {}
    for g, v in data["groups"].items():
        px, py, pz = [c * cube for c in v["pivot"]]
        gp[g] = {"pivot_cubes_blender": v["pivot"], "pivot_studs_blender": [round(px, 4), round(py, 4), round(pz, 4)],
                 "pivot_studs_roblox_offset_from_model_pivot": [round(-px, 4), round(pz, 4), round(py, 4)]}
    rep["groups"] = gp
    return rep, main, nobs


def export(rep, main, nobs):
    os.makedirs(OUT, exist_ok=True)
    B.export_fbx(os.path.join(OUT, CID + "_atlas.fbx"), main)
    if nobs:
        B.export_fbx(os.path.join(OUT, CID + "_neon.fbx"), nobs)
    json.dump(rep, open(os.path.join(OUT, CID + ".groups.json"), "w"), indent=1)


# ---- check renders (the real built meshes with the atlas, not the concept materials) --------------------------------
def renders(data, reg):
    sys.path.insert(0, os.path.join(B.HERE, "concepts_m7"))
    import lib as L
    from mathutils import Matrix, Vector
    os.makedirs(REND, exist_ok=True)

    def scene(w, h, transparent=False):
        L.clear(); L.setup(w, h, transparent=transparent)
        im = atlas_image(reg)
        rep, main, nobs = build(data, reg, im)
        for o in nobs:   # eyes: emissive copy of the atlas material (Neon in Roblox)
            m = o.data.materials[0].copy(); nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
            t = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
            nt.links.new(t.outputs["Color"], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = 2.2
            o.data.materials[0] = m
        return main, nobs

    def scaled(objs, h):  # objects scaled about the model origin to h studs tall (with the tree)
        top = max((o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box)
        s = h / top
        for o in objs: o.scale = (s, s, s)

    # hero: same camera and neighbours as concepts_m7/render_giants.py (Star Golem at 14, an avatar)
    main, nobs = scene(1400, 900)
    L.ground(160, "#A9D86B")
    L.voxels(L.boss("z6_t6"), "golem", loc=(-34, -4, 0), height=14.0, glow_keys=["star", "core"])
    L.avatar((-20, -14, 0))
    L.camera((-10, -4, 11), 24, 12, 92, lens=50)
    L.render(os.path.join(REND, "sp_giant_hero.png"))
    # turnaround at 28 studs standing (the model's own size), avatar for scale
    for name, az, el in (("front", 0, 6), ("left34", -40, 14), ("side", 90, 4), ("back", 180, 8), ("top", 20, 62)):
        main, nobs = scene(1000, 1000)
        L.ground(140, "#A9D86B"); L.avatar((-18, -10, 0))
        L.camera((-3, 0, 13), az, el, 82, lens=50)
        L.render(os.path.join(REND, "sp_giant_%s.png" % name))
    # pose test: fists raised about the shoulders (slam wind-up), tree bent about its foot
    main, nobs = scene(1000, 1000)
    L.ground(140, "#A9D86B")
    cube = data["cube"]
    def rot(ob, piv, axis, deg):
        p = Vector([c * cube for c in piv])
        ob.matrix_world = Matrix.Translation(p) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-p) @ ob.matrix_world
    obs = {o.name: o for o in main + nobs}
    rot(obs["FistL"], data["groups"]["FistL"]["pivot"], "X", -70)
    rot(obs["FistR"], data["groups"]["FistR"]["pivot"], "X", -70)
    rot(obs["Sig"], data["groups"]["Sig"]["pivot"], "Y", 18)
    L.camera((0, 0, 15), -30, 8, 90, lens=50)
    L.render(os.path.join(REND, "sp_giant_pose.png"))
    # silhouettes: black, lit eyes (64 px test + teaser cut-out), from the concept helper on the same data
    L.clear(); L.setup(700, 800, transparent=True)
    L.voxels(data, "giant", height=STANDING_H, silhouette=True)
    L.camera((0, 0, 14), 0, 0, 80, lens=50, ortho=42)
    L.render(os.path.join(REND, "sp_giant_sil.png"))
    L.clear(); L.setup(900, 900, transparent=True)
    L.voxels(data, "giant", height=STANDING_H, silhouette=True)
    L.camera((0, 0, 17), 0, -6, 90, lens=50, ortho=42)
    L.render(os.path.join(REND, "sp_giant_teaser.png"))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    data = load()
    B.clear_scene()
    reg = registry(data)
    im = atlas_image(reg)
    rep, main, nobs = build(data, reg, im)
    if "--no-export" not in argv:
        export(rep, main, nobs)
    print("REPORT " + json.dumps(rep))
    print("TRIS %s total=%d (main %d, neon %d) ceiling %d  size studs (Roblox X,Y,Z)=%s"
          % (CID, rep["tris"], rep["tris_main"], rep["tris_neon"], CEILING, rep["size_studs_roblox_xyz"]))
    if "--render" in argv:
        renders(data, reg)
