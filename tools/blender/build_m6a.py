"""M6-CR-M1 builder: creature batch A (11 models). Headless:
  blender -b --factory-startup --python tools/blender/build_m6a.py -- [id ...] [--no-export] [--render] [--sheet]
Uses build_boss.py as a library, unchanged, with its atlas size set to 512 at run time (16 x 16 cells of 32 px) and its own
append-only registry tools/blender/m6a_atlas_cells.json. Atlas route only: per creature one mesh per moving group
(<Group>), written to assets-src/models/m6/a/<id>_atlas.fbx. Groups listed under "neon" in the spec go to a second file
<id>_neon.fbx as <Group>_Neon meshes (the cubes whose colour role is a neon role; they are left out of the main meshes so
nothing is drawn twice). Also <id>.groups.json (triangles, size, pivots, components). Absolute paths only."""
import bpy, json, os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
B.ATLAS = 512
REPO = B.REPO
OUT = os.path.join(REPO, "assets-src", "models", "m6", "a")
REND = os.path.join(REPO, "assets-src", "renders", "m6", "a")
REG = os.path.join(B.HERE, "m6a_atlas_cells.json")
ATLAS_PNG = os.path.join(OUT, "m6a-atlas.png")
IDS = ["z1_t6", "z1_t4", "sp_champ", "z2_t3", "z1_t2", "z2_t1", "z1_t3", "z1_t5", "z2_t4", "z2_t5", "z2_t6"]
NAMES = {"z1_t2": "Bop Bunny", "z1_t3": "Bumble Brute", "z1_t4": "Headbutt Ram", "z1_t5": "Timber Bear", "z1_t6": "Bloom Stag",
         "z2_t1": "Roll Beetle", "z2_t3": "Prickle Gecko", "z2_t4": "Thump Camel", "z2_t5": "Dune Cobra", "z2_t6": "Sun Sphinx",
         "sp_champ": "Champ Roo"}
TARGET = {"z1_t2": 6500, "z1_t3": 8000, "z1_t4": 9500, "z1_t5": 11000, "z1_t6": 13000, "z2_t1": 5000, "z2_t3": 8000,
          "z2_t4": 9500, "z2_t5": 11000, "z2_t6": 13000, "sp_champ": 11000}
CAP = {"z1_t2": 9600, "z1_t3": 11200, "z1_t4": 10300, "z1_t5": 18000, "z1_t6": 14000, "z2_t1": 6600, "z2_t3": 11200,
       "z2_t4": 10300, "z2_t5": 18000, "z2_t6": 14000, "sp_champ": 18000}
TIERH = {"z1_t2": 5.3, "z1_t3": 6.8, "z1_t4": 8.3, "z1_t5": 10.9, "z1_t6": 14, "z2_t1": 4, "z2_t3": 6.8, "z2_t4": 8.3,
         "z2_t5": 10.9, "z2_t6": 14, "sp_champ": 9}


def load(cid):
    return B.load(os.path.join(B.HERE, "bosses", cid + ".json"))


def registry():
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    for cid in IDS:
        d = load(cid)
        for h in d["palette"].values():
            h = h.upper()
            if h not in reg:
                reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "m6a atlas full"
    json.dump(reg, open(REG, "w"), indent=1, sort_keys=True)
    return reg


def atlas_image(reg):
    import tempfile
    tmp = tempfile.mkdtemp()
    old = B.OUT; B.OUT = tmp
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
    used = set(f(v) for p in me.polygons for v in p.vertices)
    return len(used)


def build(cid, reg, im, clear=True):
    data = load(cid)
    if clear:
        B.clear_scene()
        im = atlas_image(reg)
    cube = data["cube"]; pal = data["palette"]; neon = set(data.get("neon", []))
    vox = B.voxelize(data); fs = B.faces(vox)
    am = B.material_atlas(im); am.name = "m6a-atlas"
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
    outer = sum(1 for k, v in vox.items() if any(vox.get((k[0] + d[0][0], k[1] + d[0][1], k[2] + d[0][2])) is None for d in B.DIRS))
    rep = {"id": cid, "name": NAMES[cid], "cube": cube, "cubes": len(vox), "bbox_cubes": bb,
           "tris": tm + tn, "tris_main": tm, "tris_neon": tn, "target": TARGET[cid], "hard_cap": CAP[cid],
           "meshes": [(o.name, B.tris(o), components(o)) for o in main], "neon_meshes": [(o.name, B.tris(o)) for o in nobs],
           "size_studs_roblox_xyz": [size[0], size[2], size[1]], "tier_height_studs": TIERH[cid],
           "neon_share_of_surface_cubes": round(sum(1 for k, v in vox.items() if v[1] in neon) / max(1, outer), 4),
           "pivot_rule": "Blender (x,y,z) -> Roblox (-x,z,y); model origin = middle of the feet, front = Blender -y (Roblox -Z); group pivots are numbers here, not in the FBX"}
    gp = {}
    for g, v in data["groups"].items():
        px, py, pz = [c * cube for c in v["pivot"]]
        gp[g] = {"pivot_cubes_blender": v["pivot"], "pivot_studs_blender": [round(px, 4), round(py, 4), round(pz, 4)],
                 "pivot_studs_roblox_offset_from_model_pivot": [round(-px, 4), round(pz, 4), round(py, 4)],
                 "pivot_fraction_of_tier_height_roblox": [round(-px / TIERH[cid], 3), round(pz / TIERH[cid], 3), round(py / TIERH[cid], 3)]}
    rep["groups"] = gp
    return rep, main, nobs


def export(cid, rep, main, nobs):
    os.makedirs(OUT, exist_ok=True)
    B.export_fbx(os.path.join(OUT, cid + "_atlas.fbx"), main)
    if nobs:
        B.export_fbx(os.path.join(OUT, cid + "_neon.fbx"), nobs)
    json.dump(rep, open(os.path.join(OUT, cid + ".groups.json"), "w"), indent=1)


# ---- renders ---------------------------------------------------------------------------------------------------
def ortho_cam(objs, az_deg=24, el_deg=10, margin=1.10):
    from mathutils import Vector
    sc = bpy.context.scene
    az, el = math.radians(az_deg), math.radians(el_deg)
    d = Vector((-math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    right = d.cross(Vector((0, 0, 1))).normalized(); up = right.cross(d).normalized()
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    xs = [p.dot(right) for p in pts]; ys = [p.dot(up) for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    span = max(max(xs) - min(xs), max(ys) - min(ys)) * margin
    tgt = right * cx + up * cy + d * (sum(p.dot(d) for p in pts) / len(pts))
    cam = bpy.data.cameras.new("oc"); cam.type = "ORTHO"; cam.ortho_scale = span
    co = bpy.data.objects.new("oc", cam); sc.collection.objects.link(co)
    co.location = tgt + d * 100; co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); sc.camera = co
    return span, right, up


def portrait(cid, reg, px, path, az=24, el=10, pose=None):
    import render_boss as R
    B.clear_scene(); R.setup_render(px, px)
    sc = bpy.context.scene; sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"; sc.render.filter_size = 1.0
    im = atlas_image(reg)
    rep, main, nobs = build(cid, reg, im, clear=False)
    bpy.data.objects.remove(bpy.data.objects["Plane"])
    bpy.data.objects["sun"].data.energy = 3.6
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.3
    span, right, up = ortho_cam(main + nobs, az, el)
    R.render(path)
    # face share: Head group width across the frame, measured as its bbox projected on the camera right axis
    from mathutils import Vector
    share = None
    for o in main:
        if o.name == "Head":
            pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
            xs = [p.dot(right) for p in pts]
            share = round((max(xs) - min(xs)) / span, 3)
    return rep, share


def rgba(path):
    import numpy as np
    im = bpy.data.images.load(path)
    return np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)


def sheet(reg):
    import numpy as np
    os.makedirs(REND, exist_ok=True)
    tiles = []
    for cid in IDS:
        tiles.append(rgba(os.path.join(REND, cid + "@2x.png")))
    def shrink(a, n):
        h, w = a.shape[:2]; k = h // n
        return a.reshape(n, k, n, k, 4).mean(axis=(1, 3))
    T = 256
    bg = np.array([0.82, 0.90, 0.78, 1.0], dtype=np.float32)
    def comp(a, size):
        s = shrink(a, size) if a.shape[0] != size else a
        al = s[..., 3:4]
        out = s[..., :3] * al + bg[:3] * (1 - al)
        return np.concatenate([out, np.ones((size, size, 1), dtype=np.float32)], axis=-1)
    def sil(a, size):
        s = shrink(a, size)
        al = s[..., 3:4]
        out = np.zeros_like(s[..., :3]) * al + bg[:3] * (1 - al)
        return np.concatenate([out, np.ones((size, size, 1), dtype=np.float32)], axis=-1)
    cols = 4; rows = 3
    pad = 8
    W = cols * (T + pad) + pad; H = rows * (T + 64 + pad) + pad
    C = np.ones((H, W, 4), dtype=np.float32) * bg
    for i, a in enumerate(tiles):
        r, c = divmod(i, cols)
        x0 = pad + c * (T + pad); y0 = pad + r * (T + 64 + pad)
        t = comp(a, T)
        s = sil(a, 64)
        # rows are bottom-up in Blender images: put row r from the top
        yy = H - y0 - T
        C[yy:yy + T, x0:x0 + T] = t
        yy2 = H - y0 - T - 64
        C[yy2:yy2 + 64, x0:x0 + 64] = s
    out = bpy.data.images.new("sheet", W, H, alpha=False)
    out.pixels = C.ravel()
    out.filepath_raw = os.path.join(REND, "m6a_render_sheet.png"); out.file_format = "PNG"; out.save()


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = [a for a in argv if not a.startswith("--")] or IDS
    reg = registry()
    if "--render" in argv:
        os.makedirs(REND, exist_ok=True)
        for cid in ids:
            rep, share = portrait(cid, reg, 512, os.path.join(REND, cid + "@2x.png"))
            portrait(cid, reg, 128, os.path.join(REND, cid + "_icon.png"))
            print("RENDER %s face_share=%s" % (cid, share))
    if "--sheet" in argv:
        sheet(reg)
    if "--render" not in argv and "--sheet" not in argv:
        for cid in ids:
            rep, main, nobs = build(cid, reg, None)
            if "--no-export" not in argv:
                export(cid, rep, main, nobs)
            print("M6A %s tris=%d (main %d neon %d) target=%d cap=%d cubes=%d size(RobloxXYZ)=%s want H=%s meshes=%s neon=%s share=%s" % (
                cid, rep["tris"], rep["tris_main"], rep["tris_neon"], rep["target"], rep["hard_cap"], rep["cubes"],
                rep["size_studs_roblox_xyz"], rep["tier_height_studs"], rep["meshes"], rep["neon_meshes"], rep["neon_share_of_surface_cubes"]))
