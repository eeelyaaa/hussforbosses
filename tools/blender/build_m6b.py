"""M6-CR-M2 builder: creature batch B (10 models, zones 3 and 4). Headless:
  blender -b --factory-startup --python tools/blender/build_m6b.py -- [id ...] [--no-export] [--render] [--sheet]
As batch A (build_m6a.py, unchanged): build_boss.py as a library with a 512 atlas (16 x 16 cells of 32 px) and its own
append-only registry tools/blender/m6b_atlas_cells.json. Per creature one mesh per moving group (<Group>) in
assets-src/models/m6/b/<id>_atlas.fbx; cubes of neon roles go to <id>_neon.fbx as <Group>_Neon meshes. The owl's tip roles
aur1..aur3 are untextured (white material, no UV) and become <Group>_Neon1..3 (batch B spec s0.11); the portrait colours them.
Also <id>.groups.json. Absolute paths only."""
import bpy, json, os, sys, math, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
B.ATLAS = 512
REPO = B.REPO
OUT = os.path.join(REPO, "assets-src", "models", "m6", "b")
REND = os.path.join(REPO, "assets-src", "renders", "m6", "b")
REG = os.path.join(B.HERE, "m6b_atlas_cells.json")
ATLAS_PNG = os.path.join(OUT, "m6b-atlas.png")
IDS = ["z3_t1", "z3_t2", "z3_t4", "z3_t5", "z3_t6", "z4_t1", "z4_t2", "z4_t3", "z4_t5", "z4_t6"]
NAMES = {"z3_t1": "Pinch Crab", "z3_t2": "Plunder Parrot", "z3_t4": "Tangle Squid", "z3_t5": "Cannon Turtle",
         "z3_t6": "Tidal Kraken", "z4_t1": "Waddle Penguin", "z4_t2": "Tusk Walrus", "z4_t3": "Flurry Fox",
         "z4_t5": "Glacier Mammoth", "z4_t6": "Aurora Owl"}
TARGET = {"z3_t1": 5000, "z3_t2": 6500, "z3_t4": 9500, "z3_t5": 11000, "z3_t6": 13000, "z4_t1": 5000, "z4_t2": 6500,
          "z4_t3": 8000, "z4_t5": 11000, "z4_t6": 13000}
CAP = {"z3_t1": 6600, "z3_t2": 9600, "z3_t4": 10300, "z3_t5": 18000, "z3_t6": 14000, "z4_t1": 6600, "z4_t2": 9600,
       "z4_t3": 11200, "z4_t5": 18000, "z4_t6": 14000}
TIERH = {"z3_t1": 4, "z3_t2": 5.3, "z3_t4": 8.3, "z3_t5": 10.9, "z3_t6": 14, "z4_t1": 4, "z4_t2": 5.3, "z4_t3": 6.8,
         "z4_t5": 10.9, "z4_t6": 14}
UNTEX = {"z4_t6": {"aur1": "#2EE88A", "aur2": "#FF4FC8", "aur3": "#B58CFF"}}


def load(cid):
    return B.load(os.path.join(B.HERE, "bosses", cid + ".json"))


def registry():
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    for cid in IDS:
        d = load(cid)
        for r, h in d["palette"].items():
            if r in UNTEX.get(cid, {}):
                continue
            h = h.upper()
            if h not in reg:
                reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "m6b atlas full"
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
    return len(set(f(v) for p in me.polygons for v in p.vertices))


def build(cid, reg, im, clear=True, render=False):
    data = load(cid)
    if clear:
        B.clear_scene()
        im = atlas_image(reg)
    cube = data["cube"]; pal = data["palette"]; neon = set(data.get("neon", []))
    untex = UNTEX.get(cid, {})
    vox = B.voxelize(data); fs = B.faces(vox)
    am = B.material_atlas(im); am.name = "m6b-atlas"
    main, nobs = [], []
    for g in data["groups"]:
        gf = [(g_, r, di, c, reg[pal[r].upper()]) for g_, r, di, c in fs if g_ == g and r not in neon]
        if gf:
            ob = B.build_mesh(g, gf, cube); ob.data.materials.append(am); main.append(ob)
        names = {}
        for g_, r, di, c in fs:
            if g_ == g and r in neon:
                if r in untex:
                    nm = g + "_Neon" + re.search(r"(\d)$", r).group(1)
                    names.setdefault(nm, []).append((g_, r, di, c, None))
                else:
                    names.setdefault(g + "_Neon", []).append((g_, r, di, c, reg[pal[r].upper()]))
        for nm in sorted(names):
            nf = names[nm]
            ob = B.build_mesh(nm, nf, cube)
            if nf[0][1] in untex:
                hexc = untex[nf[0][1]] if render else "#FFFFFF"
                ob.data.materials.append(B.material_flat("Neon", hexc))
            else:
                ob.data.materials.append(am)
            nobs.append(ob)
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


def portrait(cid, reg, px, path, az=24, el=10):
    import render_boss as R
    B.clear_scene(); R.setup_render(px, px)
    sc = bpy.context.scene; sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"; sc.render.filter_size = 1.0
    im = atlas_image(reg)
    rep, main, nobs = build(cid, reg, im, clear=False, render=True)
    bpy.data.objects.remove(bpy.data.objects["Plane"])
    bpy.data.objects["sun"].data.energy = 3.6
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.3
    span, right, up = ortho_cam(main + nobs, az, el)
    R.render(path)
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


def sheet():
    """tiles + 64 px black silhouettes (labels are added afterwards by tools/blender/label_sheet_m6b.py, plain Python + Pillow)"""
    import numpy as np
    os.makedirs(REND, exist_ok=True)
    tiles = [rgba(os.path.join(REND, cid + "@2x.png")) for cid in IDS]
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
    cols = 5; rows = 2; pad = 8; LAB = 22
    W = cols * (T + pad) + pad; H = rows * (T + 64 + LAB + pad) + pad
    C = np.ones((H, W, 4), dtype=np.float32) * bg
    for i, a in enumerate(tiles):
        r, c = divmod(i, cols)
        x0 = pad + c * (T + pad); y0 = pad + r * (T + 64 + LAB + pad)
        yy = H - y0 - T
        C[yy:yy + T, x0:x0 + T] = comp(a, T)
        yy2 = H - y0 - T - LAB - 64
        C[yy2:yy2 + 64, x0:x0 + 64] = sil(a, 64)
    out = bpy.data.images.new("sheet", W, H, alpha=False)
    out.pixels = C.ravel()
    out.filepath_raw = os.path.join(REND, "m6b_render_sheet.png"); out.file_format = "PNG"; out.save()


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
        sheet()
    if "--render" not in argv and "--sheet" not in argv:
        for cid in ids:
            rep, main, nobs = build(cid, reg, None)
            if "--no-export" not in argv:
                export(cid, rep, main, nobs)
            print("M6B %s tris=%d (main %d neon %d) target=%d cap=%d cubes=%d size(RobloxXYZ)=%s want H=%s meshes=%s neon=%s share=%s" % (
                cid, rep["tris"], rep["tris_main"], rep["tris_neon"], rep["target"], rep["hard_cap"], rep["cubes"],
                rep["size_studs_roblox_xyz"], rep["tier_height_studs"], rep["meshes"], rep["neon_meshes"], rep["neon_share_of_surface_cubes"]))
