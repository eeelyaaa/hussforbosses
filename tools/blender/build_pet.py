"""Pet builder (M3-F9-2). Headless:
  blender -b --factory-startup --python tools/blender/build_pet.py -- [pet_id ...] [--no-export]
Reads team/requirements/m3-pets-look/pet_<id>.json (art-director block-outs, unchanged), uses build_boss.py as a library
and writes, per pet, assets-src/models/pets/<id>.fbx (atlas route only: one mesh per moving group, one material),
<id>.groups.json, studio/data/<id>.groups.lua, and ONE shared atlas assets-src/pet-atlas.png with its own registry
tools/blender/pet_atlas_cells.json (append-only). The boss atlas and its registry are never touched.
Neon parts are cut into their own meshes: cubes coloured flame/flameCore (duck) go to group SigFlame, and the panda's
ring is the whole Sig. The report flags them neon=true for the Studio setup.
Same conventions as the bosses: 1 Blender unit = 1 stud, origin = middle of the feet, Blender (x,y,z) -> Roblox (-x,z,y), front = -y."""
import bpy, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B

LOOK = os.path.join(B.REPO, "team", "requirements", "m3-pets-look")
OUT = os.path.join(B.REPO, "assets-src", "models", "pets")
ATLAS_PNG = os.path.join(B.REPO, "assets-src", "pet-atlas.png")
REG_PATH = os.path.join(B.HERE, "pet_atlas_cells.json")
LUA = os.path.join(B.REPO, "studio", "data")
IDS = ["pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault"]
NEON_ROLES = {"flame": "SigFlame", "flameCore": "SigFlame"}   # role -> neon group split off Sig
NEON_GROUPS = {"SigFlame": "zoomFlame", "Sig": None}           # Sig is neon only on the panda (see neon_groups)
MAX_TRIS = 1800

def registry(hexes):
    reg = json.load(open(REG_PATH)) if os.path.exists(REG_PATH) else {}
    for h in hexes:
        h = h.upper()
        if h not in reg: reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "pet atlas full"
    json.dump(reg, open(REG_PATH, "w"), indent=1, sort_keys=True)
    return reg

def write_atlas(reg):
    """B.write_atlas with the pet path and name (that function is hard-wired to the boss atlas)."""
    old = B.OUT
    B.OUT = os.path.dirname(ATLAS_PNG)
    try:
        im = B.write_atlas(reg)
    finally:
        B.OUT = old
    # B.write_atlas saved as boss-atlas.png in assets-src: move it to pet-atlas.png and remove the stray file
    stray = os.path.join(os.path.dirname(ATLAS_PNG), "boss-atlas.png")
    im.filepath_raw = ATLAS_PNG; im.save()
    if os.path.exists(stray): os.remove(stray)
    return im

def build_pet(data, export=True):
    cube = data["cube"]; pal = data["palette"]
    vox = B.voxelize(data)
    # split the neon cubes into their own group (same pivot as Sig)
    for k, (g, role) in list(vox.items()):
        if role in NEON_ROLES: vox[k] = (NEON_ROLES[role], role)
    groups = dict(data["groups"])
    if any(g == "SigFlame" for g, _ in vox.values()): groups["SigFlame"] = dict(groups["Sig"])
    fs = B.faces(vox)
    reg = registry([pal[k] for k in pal])
    im = write_atlas(reg)
    am = B.material_atlas(im)
    objs = []
    for g in groups:
        gf = [(g_, r, di, c, reg[pal[r].upper()]) for g_, r, di, c in fs if g_ == g]
        if not gf: continue
        ob = B.build_mesh(g, gf, cube); ob.data.materials.append(am); objs.append(ob)
    bb = [min(k[i] for k in vox) for i in range(3)] + [max(k[i] for k in vox) + 1 for i in range(3)]
    size = [round((bb[i + 3] - bb[i]) * cube, 3) for i in range(3)]
    neon = []
    if "SigFlame" in groups: neon.append("SigFlame")
    if data["id"] == "pet_focus": neon.append("Sig")
    rep = {"id": data["id"], "cube": cube, "cubes": len(vox), "bbox_cubes": bb,
           "tris": sum(B.tris(o) for o in objs), "meshes": [(o.name, B.tris(o)) for o in objs],
           "neon_meshes": neon, "size_studs_roblox_xyz": [size[0], size[2], size[1]],
           "model_pivot": "middle of the feet (floaters: middle of the base); front = Roblox -Z"}
    assert rep["tris"] <= MAX_TRIS, "%s over budget: %d" % (data["id"], rep["tris"])
    gp = {}
    for g, v in groups.items():
        px, py, pz = [c * cube for c in v["pivot"]]
        gp[g] = {"pivot_cubes_blender": v["pivot"], "pivot_studs_blender": [round(px, 4), round(py, 4), round(pz, 4)],
                 "pivot_studs_roblox_offset_from_model_pivot": [round(-px, 4), round(pz, 4), round(py, 4)]}
    rep["groups"] = gp
    if export:
        os.makedirs(OUT, exist_ok=True)
        B.export_fbx(os.path.join(OUT, data["id"] + ".fbx"), objs)
        js = json.dumps(rep, indent=1)
        json.dump(rep, open(os.path.join(OUT, data["id"] + ".groups.json"), "w"), indent=1)
        with open(os.path.join(LUA, data["id"] + ".groups.lua"), "w") as f:
            f.write('if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end\n--[==[\n' + js + "\n]==]\n")
    return rep, objs

def load_pet(pid):
    return B.load(os.path.join(LOOK, pid + ".json"))

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = [a for a in argv if not a.startswith("--")] or IDS
    for pid in ids:
        B.clear_scene()
        rep, _ = build_pet(load_pet(pid), export="--no-export" not in argv)
        print("PET %s tris=%d size(RobloxXYZ)=%s meshes=%s neon=%s" % (pid, rep["tris"], rep["size_studs_roblox_xyz"], rep["meshes"], rep["neon_meshes"]))
