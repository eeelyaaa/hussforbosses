"""M5 models builder (M5-B-1): the punching-bag boss z1_t0 and the voxel guide arrow. Headless:
  blender -b --factory-startup --python tools/blender/build_m5.py -- [z1_t0 arrow] [--no-export]
Reads tools/blender/bosses/<id>.json (the art-director's block-outs, copied unchanged), uses build_boss.py as a library, and
writes, per model, assets-src/models/<id>_atlas.fbx (z1_t0) / assets-src/models/arrow_voxel.fbx (arrow): atlas route only, one
mesh per moving group, one material. ONE new shared atlas assets-src/models/m5-atlas.png (256x256, 32 px cells) with its own
registry tools/blender/m5_atlas_cells.json. The boss atlas and the pet atlas and their registries are never touched.
Also writes <id>.groups.json and, for z1_t0, studio/data/z1_t0.groups.lua. Conventions as the bosses: 1 unit = 1 stud, origin =
middle of the feet (arrow: the tip), Blender (x,y,z) -> Roblox (-x,z,y), front = Blender -y (Roblox -Z)."""
import bpy, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
OUT = os.path.join(B.REPO, "assets-src", "models")
ATLAS_PNG = os.path.join(OUT, "m5-atlas.png")
REG_PATH = os.path.join(B.HERE, "m5_atlas_cells.json")
LUA = os.path.join(B.REPO, "studio", "data")
FBX = {"z1_t0": "z1_t0_atlas.fbx", "arrow": "arrow_voxel.fbx"}
MAX_TRIS = 2000

def registry(hexes):
    reg = json.load(open(REG_PATH)) if os.path.exists(REG_PATH) else {}
    for h in hexes:
        h = h.upper()
        if h not in reg: reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "m5 atlas full"
    json.dump(reg, open(REG_PATH, "w"), indent=1, sort_keys=True)
    return reg

def write_atlas(reg):
    old = B.OUT; B.OUT = OUT
    try: im = B.write_atlas(reg)          # saves boss-atlas.png in OUT (a NEW file there, not the boss atlas path)
    finally: B.OUT = old
    stray = os.path.join(OUT, "boss-atlas.png")
    im.filepath_raw = ATLAS_PNG; im.save()
    return im

def run(cid, export, clear=True):
    data = B.load(os.path.join(B.HERE, "bosses", cid + ".json"))
    if clear: B.clear_scene()
    cube = data["cube"]; pal = data["palette"]
    vox = B.voxelize(data); fs = B.faces(vox)
    reg = registry([pal[k] for k in pal])
    im = write_atlas_safe(reg)
    am = B.material_atlas(im); am.name = "m5-atlas"
    objs = []
    for g in data["groups"]:
        gf = [(g_, r, di, c, reg[pal[r].upper()]) for g_, r, di, c in fs if g_ == g]
        if not gf: continue
        ob = B.build_mesh(g, gf, cube); ob.data.materials.append(am); objs.append(ob)
    bb = [min(k[i] for k in vox) for i in range(3)] + [max(k[i] for k in vox) + 1 for i in range(3)]
    size = [round((bb[i + 3] - bb[i]) * cube, 3) for i in range(3)]
    rep = {"id": cid, "cube": cube, "cubes": len(vox), "bbox_cubes": bb, "tris": sum(B.tris(o) for o in objs),
           "meshes": [(o.name, B.tris(o)) for o in objs], "size_studs_roblox_xyz": [size[0], size[2], size[1]],
           "tris_no_seam_faces": len(B.faces(vox, keep_seams=False)) * 2,
           "model_pivot": "arrow: the tip (bottom centre)" if cid == "arrow" else "middle of the feet; front = Roblox -Z"}
    assert rep["tris"] <= MAX_TRIS, "%s over budget: %d" % (cid, rep["tris"])
    gp = {}
    for g, v in data["groups"].items():
        px, py, pz = [c * cube for c in v["pivot"]]
        gp[g] = {"pivot_cubes_blender": v["pivot"], "pivot_studs_blender": [round(px, 4), round(py, 4), round(pz, 4)],
                 "pivot_studs_roblox_offset_from_model_pivot": [round(-px, 4), round(pz, 4), round(py, 4)]}
    rep["groups"] = gp
    if export:
        B.export_fbx(os.path.join(OUT, FBX[cid]), objs)
        js = json.dumps(rep, indent=1)
        json.dump(rep, open(os.path.join(OUT, cid + ".groups.json"), "w"), indent=1)
        if cid == "z1_t0":
            with open(os.path.join(LUA, "z1_t0.groups.lua"), "w") as f:
                f.write('if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end\n--[==[\n' + js + "\n]==]\n")
    return rep, objs

def write_atlas_safe(reg):
    """B.write_atlas saves to <B.OUT>/boss-atlas.png: point it at a scratch dir so the real boss atlas is never written."""
    import tempfile
    tmp = tempfile.mkdtemp()
    old = B.OUT; B.OUT = tmp
    try: im = B.write_atlas(reg)
    finally: B.OUT = old
    im.filepath_raw = ATLAS_PNG; im.save()
    return im

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = [a for a in argv if not a.startswith("--")] or ["z1_t0", "arrow"]
    for cid in ids:
        rep, _ = run(cid, "--no-export" not in argv)
        print("M5 %s tris=%d (no-seam %d) cubes=%d size(RobloxXYZ)=%s meshes=%s" % (cid, rep["tris"], rep["tris_no_seam_faces"], rep["cubes"], rep["size_studs_roblox_xyz"], rep["meshes"]))
