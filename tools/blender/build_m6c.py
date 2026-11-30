"""M6-CR-M3 builder: creature batch C (10 models, zones 5 and 6). Headless:
  blender -b --factory-startup --python tools/blender/build_m6c.py -- [id ...] [--no-export] [--render] [--sheet]
As batch B (build_m6b.py, unchanged): build_boss.py as a library with a 512 atlas (16 x 16 cells of 32 px) and its own
append-only registry tools/blender/m6c_atlas_cells.json. Per creature one mesh per moving group (<Group>) in
assets-src/models/m6/c/<id>_atlas.fbx; cubes of neon roles go to <id>_neon.fbx as <Group>_Neon meshes. Cinder Newt's ember
roles emb1..emb5 are untextured (white material, no UV) and become Body_Neon1..3 / TailB_Neon1..2 (batch C spec s0.12).
--render writes, per creature, into assets-src/renders/m6/c/: <id>@2x.png (512, transparent, az 24 el 10), <id>_icon.png (128),
<id>_nofist.png (512, FistL/FistR hidden, for the second silhouette), <id>_floor.png (on the zone floor colour at the play
camera az 0 el 30) and <id>_look.png (the four pictures side by side, for looking). --sheet builds m6c_render_sheet.png.
Absolute paths only."""
import bpy, json, os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
B.ATLAS = 512
REPO = B.REPO
OUT = os.path.join(REPO, "assets-src", "models", "m6", "c")
REND = os.path.join(REPO, "assets-src", "renders", "m6", "c")
REG = os.path.join(B.HERE, "m6c_atlas_cells.json")
ATLAS_PNG = os.path.join(OUT, "m6c-atlas.png")
IDS = ["z5_t1", "z5_t2", "z5_t3", "z5_t4", "z5_t6", "z6_t1", "z6_t2", "z6_t3", "z6_t4", "z6_t5"]
NAMES = {"z5_t1": "Cinder Newt", "z5_t2": "Ash Bat", "z5_t3": "Coal Boar", "z5_t4": "Molten Gorilla", "z5_t6": "Magma Hydra",
         "z6_t1": "Moon Mite", "z6_t2": "Orbit Jelly", "z6_t3": "Comet Hound", "z6_t4": "Nebula Ray", "z6_t5": "Void Mantis"}
TARGET = {"z5_t1": 5000, "z5_t2": 6500, "z5_t3": 8000, "z5_t4": 9500, "z5_t6": 13000, "z6_t1": 5000, "z6_t2": 6500,
          "z6_t3": 8000, "z6_t4": 9500, "z6_t5": 11000}
CAP = {"z5_t1": 6600, "z5_t2": 9600, "z5_t3": 11200, "z5_t4": 10300, "z5_t6": 14000, "z6_t1": 6600, "z6_t2": 9600,
       "z6_t3": 11200, "z6_t4": 10300, "z6_t5": 14000}
TIERH = {"z5_t1": 4, "z5_t2": 5.3, "z5_t3": 6.8, "z5_t4": 8.3, "z5_t6": 14, "z6_t1": 4, "z6_t2": 5.3, "z6_t3": 6.8,
         "z6_t4": 8.3, "z6_t5": 10.9}
GLOWCAP = {"z5_t1": .03, "z5_t2": .03, "z5_t3": .06, "z5_t4": .06, "z5_t6": .15, "z6_t1": .03, "z6_t2": .03, "z6_t3": .06,
           "z6_t4": .06, "z6_t5": .10}
FLOOR = {"5": "#34303A", "6": "#3A4A9A"}
# untextured Neon roles -> (mesh name, render colour); the FBX gets a white material, BossFx steps the colour
UNTEX = {"z5_t1": {"emb1": ("Body_Neon1", "#FFC21A"), "emb2": ("Body_Neon2", "#FFC21A"), "emb3": ("Body_Neon3", "#FFC21A"),
                   "emb4": ("TailB_Neon1", "#FFC21A"), "emb5": ("TailB_Neon2", "#FFC21A")}}
FISTS = ("FistL", "FistR", "FistL2", "FistR2")


def load(cid):
    return B.load(os.path.join(B.HERE, "bosses", cid + ".json"))


def registry():
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    for cid in IDS:
        p = os.path.join(B.HERE, "bosses", cid + ".json")
        if not os.path.exists(p):
            continue
        d = load(cid)
        for r, h in d["palette"].items():
            if r in UNTEX.get(cid, {}):
                continue
            h = h.upper()
            if h not in reg:
                reg[h] = len(reg)
    assert len(reg) <= (B.ATLAS // B.CELL) ** 2, "m6c atlas full"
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
    am = B.material_atlas(im); am.name = "m6c-atlas"
    main, nobs = [], []
    for g in data["groups"]:
        gf = [(g_, r, di, c, reg[pal[r].upper()]) for g_, r, di, c in fs if g_ == g and r not in neon]
        if gf:
            ob = B.build_mesh(g, gf, cube); ob.data.materials.append(am); main.append(ob)
        names = {}
        for g_, r, di, c in fs:
            if g_ == g and r in neon:
                if r in untex:
                    names.setdefault(untex[r][0], []).append((g_, r, di, c, None))
                else:
                    names.setdefault(g + "_Neon", []).append((g_, r, di, c, reg[pal[r].upper()]))
        for nm in sorted(names):
            nf = names[nm]
            ob = B.build_mesh(nm, nf, cube)
            if nf[0][1] in untex:
                ob.data.materials.append(B.material_flat("Neon", untex[nf[0][1]][1] if render else "#FFFFFF"))
            else:
                ob.data.materials.append(am)
            nobs.append(ob)
    bb = [min(k[i] for k in vox) for i in range(3)] + [max(k[i] for k in vox) + 1 for i in range(3)]
    size = [round((bb[i + 3] - bb[i]) * cube, 2) for i in range(3)]
    tm = sum(B.tris(o) for o in main); tn = sum(B.tris(o) for o in nobs)
    outer = sum(1 for k, v in vox.items() if any(vox.get((k[0] + d[0][0], k[1] + d[0][1], k[2] + d[0][2])) is None for d in B.DIRS))
    nshare = round(sum(1 for k, v in vox.items() if v[1] in neon and
                       any(vox.get((k[0] + d[0][0], k[1] + d[0][1], k[2] + d[0][2])) is None for d in B.DIRS)) / max(1, outer), 4)
    rep = {"id": cid, "name": NAMES[cid], "cube": cube, "cubes": len(vox), "bbox_cubes": bb,
           "tris": tm + tn, "tris_main": tm, "tris_neon": tn, "target": TARGET[cid], "hard_cap": CAP[cid],
           "meshes": [(o.name, B.tris(o), components(o)) for o in main], "neon_meshes": [(o.name, B.tris(o)) for o in nobs],
           "size_studs_roblox_xyz": [size[0], size[2], size[1]], "tier_height_studs": TIERH[cid],
           "neon_share_of_surface_cubes": nshare, "glow_cap": GLOWCAP[cid],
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
    np_ = os.path.join(OUT, cid + "_neon.fbx")
    if nobs:
        B.export_fbx(np_, nobs)
    elif os.path.exists(np_):
        os.remove(np_)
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
    co.data.clip_end = 400
    return span, right, up


def portrait(cid, reg, px, path, az=24, el=10, nofist=False, floor=False, frame_all=True):
    import render_boss as R
    B.clear_scene(); R.setup_render(px, px)
    sc = bpy.context.scene; sc.render.filter_size = 1.0
    sc.render.film_transparent = not floor
    sc.render.image_settings.color_mode = "RGBA"
    im = atlas_image(reg)
    rep, main, nobs = build(cid, reg, im, clear=False, render=True)
    plane = bpy.data.objects["Plane"]
    frame = main + nobs
    if nofist:
        drop = [o for o in main + nobs if o.name.split("_")[0] in FISTS]
        main = [o for o in main if o not in drop]; nobs = [o for o in nobs if o not in drop]
        for o in drop:
            bpy.data.objects.remove(o)
        frame = main + nobs
    if floor:
        plane.scale = (20, 20, 1); plane.location.z = -0.002
        plane.data.materials.clear(); plane.data.materials.append(B.material_flat("floor", FLOOR[cid[1]]))
        sc.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.25, 0.27, 0.33, 1)
    else:
        bpy.data.objects.remove(plane)
    bpy.data.objects["sun"].data.energy = 3.6
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.3
    span, right, up = ortho_cam(frame, az, el, margin=1.25 if floor else 1.10)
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
    a = np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)
    bpy.data.images.remove(im)
    return a


def hexf(h):
    import numpy as np
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5)], dtype=np.float32)


def shrink(a, n):
    h = a.shape[0]; k = h // n
    return a.reshape(n, k, n, k, 4).mean(axis=(1, 3))


def comp(a, size, bg):
    import numpy as np
    s = shrink(a, size) if a.shape[0] != size else a
    al = s[..., 3:4]
    out = s[..., :3] * al + bg[:3] * (1 - al)
    return np.concatenate([out, np.ones((size, size, 1), dtype=np.float32)], axis=-1)


def sil(a, size, bg):
    import numpy as np
    s = shrink(a, size)
    al = s[..., 3:4]
    out = bg[:3] * (1 - al)
    return np.concatenate([out, np.ones((size, size, 1), dtype=np.float32)], axis=-1)


def save_png(C, path):
    H, W = C.shape[:2]
    out = bpy.data.images.new(os.path.basename(path), W, H, alpha=False)
    out.pixels = C.ravel()
    out.filepath_raw = path; out.file_format = "PNG"; out.save()
    bpy.data.images.remove(out)


LIGHT = None


def look(cid):
    """portrait on the zone floor colour | floor render | 64 px silhouette (fists) x4 | 64 px silhouette (no fists) x4"""
    import numpy as np
    light = np.array([0.86, 0.86, 0.86, 1.0], dtype=np.float32)
    fl = np.concatenate([hexf(FLOOR[cid[1]]), [1.0]]).astype(np.float32)
    a = rgba(os.path.join(REND, cid + "@2x.png")); b = rgba(os.path.join(REND, cid + "_nofist.png"))
    f = rgba(os.path.join(REND, cid + "_floor.png"))
    s1 = np.kron(sil(a, 64, light), np.ones((4, 4, 1), dtype=np.float32))
    s2 = np.kron(sil(b, 64, light), np.ones((4, 4, 1), dtype=np.float32))
    W = 512 * 2 + 256 + 8 * 3
    C = np.ones((512, W, 4), dtype=np.float32) * light
    C[:, :512] = comp(a, 512, fl)
    C[:, 520:1032] = f
    C[256:, 1040:1296] = s1
    C[:256, 1040:1296] = s2
    save_png(C, os.path.join(REND, cid + "_look.png"))


def sheet():
    """ten tiles (3/4 front on the zone floor colour), under each: label row, then the two 64 px silhouettes (fists shown,
    fists hidden) and the play-camera floor render (labels are added afterwards by label_sheet_m6c.py, Pillow)"""
    import numpy as np
    os.makedirs(REND, exist_ok=True)
    bg = np.array([0.86, 0.86, 0.86, 1.0], dtype=np.float32)
    T = 256; pad = 8; LAB = 22; LOW = 120
    cols, rows = 5, 2
    W = cols * (T + pad) + pad; H = rows * (T + LAB + LOW + pad) + pad
    C = np.ones((H, W, 4), dtype=np.float32) * bg
    for i, cid in enumerate(IDS):
        r, c = divmod(i, cols)
        fl = np.concatenate([hexf(FLOOR[cid[1]]), [1.0]]).astype(np.float32)
        a = rgba(os.path.join(REND, cid + "@2x.png")); b = rgba(os.path.join(REND, cid + "_nofist.png"))
        f = rgba(os.path.join(REND, cid + "_floor.png"))
        x0 = pad + c * (T + pad); y0 = pad + r * (T + LAB + LOW + pad)
        yy = H - y0 - T
        C[yy:yy + T, x0:x0 + T] = comp(a, T, fl)
        ylow = H - y0 - T - LAB - LOW
        C[ylow + LOW - 64:ylow + LOW, x0:x0 + 64] = sil(a, 64, bg)
        C[ylow + LOW - 64:ylow + LOW, x0 + 68:x0 + 132] = sil(b, 64, bg)
        fs = shrink(f, 128)[4:124, 4:124]
        C[ylow:ylow + LOW, x0 + T - LOW:x0 + T] = fs
    save_png(C, os.path.join(REND, "m6c_render_sheet.png"))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = [a for a in argv if not a.startswith("--")] or IDS
    reg = registry()
    if "--render" in argv:
        os.makedirs(REND, exist_ok=True)
        for cid in ids:
            rep, share = portrait(cid, reg, 512, os.path.join(REND, cid + "@2x.png"))
            portrait(cid, reg, 128, os.path.join(REND, cid + "_icon.png"))
            portrait(cid, reg, 512, os.path.join(REND, cid + "_nofist.png"), nofist=True)
            portrait(cid, reg, 512, os.path.join(REND, cid + "_floor.png"), az=0, el=30, floor=True)
            look(cid)
            print("RENDER %s face_share=%s" % (cid, share))
    if "--sheet" in argv:
        sheet()
    if "--render" not in argv and "--sheet" not in argv:
        for cid in ids:
            rep, main, nobs = build(cid, reg, None)
            if "--no-export" not in argv:
                export(cid, rep, main, nobs)
            print("M6C %s tris=%d (main %d neon %d) target=%d cap=%d cubes=%d size(RobloxXYZ)=%s want H=%s meshes=%s neon=%s share=%s/%s" % (
                cid, rep["tris"], rep["tris_main"], rep["tris_neon"], rep["target"], rep["hard_cap"], rep["cubes"],
                rep["size_studs_roblox_xyz"], rep["tier_height_studs"], rep["meshes"], rep["neon_meshes"],
                rep["neon_share_of_surface_cubes"], rep["glow_cap"]))
