"""M6-HS (kit_d): stud-style background hills, headless Blender.
Run: D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6d.py [-- norender]
The manager (2026-11-30): "remodel the hills in backgrounds to be stud style ... it doesn't work well with the assets on top of them".
Two new kit pieces, Hill_Mound in kit_b is left untouched:
  Hill_Step  : a terraced hill of stacked brick slabs (5 tiers, rectilinear outlines with notches and offsets, flat top tier at the
               box top over the centre), large square studs on the tier ledges (not on the top tier, so props stand on a real flat top).
  Mound_Step : the same language for the small wall-top mounds and the zone 2 dunes (3 tiers).
Same conventions as kit_m6b.py (whose helpers are loaded from it, so fit, R2B, check, export and the Workbench look are identical):
modelled in Roblox space, fitted to the box with the origin at the box centre, stored as (-X, Z, Y), one white `Kit_White` material,
no UVs, no vertex colour, no texture: colour from MeshPart.Color. Hard-edged (flat) shading: a brick is not smooth.
Writes assets-src/models/m6/kit_d/<Piece>.fbx + kit_d_report.json and assets-src/renders/m6/hill_step/*.png (+ hill_step_sheet.png)."""
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "kit_m6b.py"), encoding="utf-8").read()
_src = _src[:_src.rstrip().rfind("\nmain()")]          # load kit_m6b's helpers and PIECES without running its main()
_g = {"__file__": os.path.join(HERE, "kit_m6b.py"), "__name__": "kit_m6b"}
exec(compile(_src, "kit_m6b.py", "exec"), _g)
K = type("K", (), _g)
OUT_D = os.path.join(K.ROOT, "assets-src", "models", "m6", "kit_d")
REN_D = os.path.join(K.ROOT, "assets-src", "renders", "m6", "hill_step")

# ---------------------------------------------------------------- terraced solid from nested tiers (a heightfield over a cell grid)
def rects(*rs, minus=()):
    s = set()
    for (x0, x1, z0, z1) in rs:
        for x in range(x0, x1):
            for z in range(z0, z1): s.add((x, z))
    for (x0, x1, z0, z1) in minus:
        for x in range(x0, x1):
            for z in range(z0, z1): s.discard((x, z))
    return s

def terraced(tiers, levels):
    """tiers: list of cell sets, each inside the one below; levels: heights [0, y1, y2, ...] (tier k spans levels[k]..levels[k+1]).
    Returns a bmesh: top faces + walls, fully welded (walls split at every level so no T-junctions), coplanar faces dissolved,
    triangulated. Bottom open."""
    for k in range(1, len(tiers)): tiers[k] = tiers[k] & tiers[k - 1]          # a tier never overhangs the one below
    h = {}
    for k, cells in enumerate(tiers):
        for c in cells: h[c] = levels[k + 1]
    m = K.Mesh(); cache = {}
    def V(x, y, z):
        key = (round(x, 5), round(y, 5), round(z, 5))
        if key not in cache: cache[key] = m.vert((x, y, z))
        return cache[key]
    for (x, z), y in h.items():
        m.quad(V(x, y, z), V(x, y, z + 1), V(x + 1, y, z + 1), V(x + 1, y, z))     # top, normal +Y
        for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            yn = h.get((x + dx, z + dz), 0.0)
            if yn >= y: continue
            ls = [l for l in levels if yn < l < y]
            ys = [yn] + ls + [y]
            for i in range(len(ys) - 1):
                a, b = ys[i], ys[i + 1]
                if dx == 1:  m.quad(V(x + 1, a, z), V(x + 1, b, z), V(x + 1, b, z + 1), V(x + 1, a, z + 1))
                if dx == -1: m.quad(V(x, a, z + 1), V(x, b, z + 1), V(x, b, z), V(x, a, z))
                if dz == 1:  m.quad(V(x + 1, a, z + 1), V(x + 1, b, z + 1), V(x, b, z + 1), V(x, a, z + 1))
                if dz == -1: m.quad(V(x, a, z), V(x, b, z), V(x + 1, b, z), V(x + 1, a, z))
    bm = K.mesh_bm(m)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), use_dissolve_boundaries=False, verts=bm.verts[:], edges=bm.edges[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    return bm, h

def stud_boxes(m, h, levels, top_level, picks, size, sh, sink):
    """Open-bottom square studs (4 sides + top = 10 tris) centred on the chosen ledge cells, sunk `sink` into the ledge."""
    for (x, z) in picks:
        y = h[(x, z)]; assert y < top_level
        cx, cz = x + 0.5, z + 0.5; r = size / 2
        y0, y1 = y - sink, y + sh
        p = [(cx - r, cz - r), (cx + r, cz - r), (cx + r, cz + r), (cx - r, cz + r)]
        lo = [m.vert((px, y0, pz)) for (px, pz) in p]; hi = [m.vert((px, y1, pz)) for (px, pz) in p]
        m.quad(hi[0], hi[3], hi[2], hi[1])                       # top (+Y)
        for i in range(4):
            j = (i + 1) % 4
            m.quad(lo[i], hi[i], hi[j], lo[j])                   # sides, outward

def ledge_cells(h, top_level):
    """Cells whose top is a ledge (not the top tier) and that sit on the hill's outer side of their step (a neighbour is lower)."""
    out = []
    for (x, z), y in h.items():
        if y >= top_level: continue
        if any(h.get((x + dx, z + dz), 0.0) < y for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1))): out.append((x, z))
    return out

def finish_flat(name, bm, box, sharp=20):
    """kit_m6b.finish without the normal recalculation (the builder winds every face outward by construction) and without decimation."""
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    K.fit(bm, box)
    bm.transform(K.R2B); bm.normal_update()
    thr = math.radians(sharp)
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2:
            try: ang = e.calc_face_angle()
            except ValueError: ang = 0
            e.smooth = ang < thr
        else: e.smooth = True
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    mat = bpy.data.materials.get("Kit_White") or bpy.data.materials.new("Kit_White")
    mat.diffuse_color = (1, 1, 1, 1); me.materials.append(mat)
    return me

def build_piece(name, box, grid, tiers, levels, stud_pick, size, sh, sink=0.06):
    bm_hill, h = terraced(tiers, levels)
    top = levels[-1]
    picks = stud_pick(sorted(ledge_cells(h, top)), h)
    ms = K.Mesh(); stud_boxes(ms, h, levels, top, picks, size, sh, sink)
    # merge: studs go in as their own (open-bottom) components
    sb = K.mesh_bm(ms)
    tmp = bpy.data.meshes.new("t"); sb.to_mesh(tmp); sb.free(); bm_hill.from_mesh(tmp); bpy.data.meshes.remove(tmp)
    # design-space bounds must be the grid box (studs never rise above the top tier, never pass the footprint)
    lo, hi = K.bounds(bm_hill)
    assert abs(hi[1] - top) < 1e-6 and abs(lo[1]) < 1e-6, (lo, hi)   # box top = the top tier, box bottom = the ground (studs stay inside)
    fp = [c for c in h]; xs = [c[0] for c in fp]; zs = [c[1] for c in fp]
    design = dict(grid=grid, footprint=(min(xs), max(xs) + 1, min(zs), max(zs) + 1), top_cells=len(tiers[-1]), studs=len(picks))
    top_cells = tiers[-1]
    tx = [c[0] for c in top_cells]; tz = [c[1] for c in top_cells]
    design["top_rect_design"] = (min(tx), max(tx) + 1, min(tz), max(tz) + 1)
    return finish_flat(name, bm_hill, box), design, h

# ---------------------------------------------------------------- the two pieces
def hill_step():
    """12 x 10 cells, 12 units tall (designed at 3 studs a cell, 3 studs a unit: box 36 x 36 x 30). Five tiers."""
    # chunky, offset terraces: notches at least 2 cells, some sides drop two tiers sheer, others step every tier
    T1 = rects((0, 12, 0, 10), minus=[(0, 2, 0, 3), (9, 12, 8, 10), (5, 8, 0, 1)])
    T2 = rects((1, 11, 1, 9), (2, 9, 9, 10), minus=[(1, 3, 6, 9)])
    T3 = rects((2, 10, 2, 8), (3, 8, 8, 9), minus=[(9, 10, 2, 5)])
    T4 = rects((3, 9, 3, 8), (9, 10, 5, 8), minus=[(3, 4, 6, 8)])
    T5 = rects((4, 8, 3, 7))                                   # the flat top: 4 x 4 cells over the centre (6, 5)
    tiers = [T1, T2, T3, T4, T5]
    levels = [0.0, 3.0, 5.8, 8.3, 10.4, 12.0]
    def pick(cells, h):
        # every other cell along each ledge, by a fixed parity, a cap per tier so the budget holds
        out = []; per = {}
        for (x, z) in cells:
            y = h[(x, z)]
            if (x + 2 * z) % 3 != 0: continue
            per.setdefault(y, []).append((x, z))
        caps = {3.0: 6, 5.8: 5, 8.3: 3, 10.4: 2}
        for y, cs in per.items():
            out += cs[:caps.get(y, 0)]
        return out
    return build_piece("Hill_Step", (36, 36, 30), (12, 10), tiers, levels, pick, size=0.8, sh=0.4)

def mound_step():
    """8 x 4 cells, 3 tiers (designed at 1.5 studs a cell along X: box 12 x 3.5 x 6)."""
    T1 = rects((0, 8, 0, 4), minus=[(0, 1, 3, 4), (7, 8, 0, 1)])
    T2 = rects((1, 7, 1, 4), minus=[(6, 7, 3, 4)])
    T3 = rects((2, 5, 1, 3))
    tiers = [T1, T2, T3]
    levels = [0.0, 1.3, 2.5, 3.5]
    def pick(cells, h):
        return [c for c in cells if (c[0] + c[1]) % 3 == 0][:5]
    return build_piece("Mound_Step", (12, 3.5, 6), (8, 4), tiers, levels, pick, size=0.5, sh=0.22, sink=0.04)

# ---------------------------------------------------------------- rendering (Workbench, as the kit sheets)
GRASS_Z = (0.36, 0.70, 0.26)       # grass green (capA-like)
SAND_Z = (0.90, 0.78, 0.52)        # sand
TRUNK = (0.50, 0.33, 0.20); LEAF = (0.33, 0.68, 0.22); GROUND = (0.80, 0.82, 0.78)

def put(meshname, me, X, Yb, Z, sx, sy, sz, yaw, col):
    ob = bpy.data.objects.new(meshname, me); K.link(ob)
    ob.material_slots[0].link = "OBJECT"; ob.material_slots[0].material = K.colmat(col)
    dims = K.BOX[meshname]
    ob.scale = (sx / dims[0], sz / dims[2], sy / dims[1])
    ob.location = (-X, Z, Yb - 0.3 + sy / 2); ob.rotation_euler = (0, 0, math.radians(yaw))
    return ob

def tree_on(X, Z, top, s=1.0):
    """The zone build's TOP-TREE x3 (trunk 6 x 12 x 6 from top-1, Blob_A 24 x 18 x 24 at top+10), as F.mesh places it."""
    K.rbox(X - 3 * s, X + 3 * s, top - 1, top + 11 * s, Z - 3 * s, Z + 3 * s, TRUNK)
    put("Blob_A", K.MESHES["Blob_A"], X, top + 10 * s, Z, 24 * s, 18 * s, 24 * s, 0, LEAF)

def label3d(text, X, Y, Z, size, face_dir):
    tx = bpy.data.curves.new("t", "FONT"); tx.body = text; tx.size = size; tx.align_x = "CENTER"
    to = bpy.data.objects.new("t", tx); to.data.materials.append(K.colmat((0.08, 0.08, 0.1))); K.link(to)
    to.location = (-X, Z, Y); to.rotation_euler = (PI2, 0, math.radians(face_dir))
    return to
PI2 = math.pi / 2

def tile(path, cfg, col, view, w=900, h=640):
    """cfg: dict(sx, sy, sz, yaw, tree). Hill_Mound on the left, Hill_Step (or Mound_Step) on the right, as seen from the camera."""
    K.clear_scene(); sc = K.setup_scene(w, h, sky=(0.66, 0.82, 0.97), outline=False)
    sx, sy, sz = cfg["sx"], cfg["sy"], cfg["sz"]; new = cfg.get("new", "Hill_Step")
    span = max(sx, sz)
    gap = span * 0.8
    # in Roblox space: the camera looks along +Z (from -Z) for "lane", along -X (from +X) for "side"
    if view == "lane":
        posA, posB = (gap, 0), (-gap, 0)       # A old (left as seen: Roblox +X is screen-left looking along +Z), B new
    else:
        posA, posB = (0, gap), (0, -gap)
    K.rbox(-span * 3, span * 3, -0.6, -0.3, -span * 3, span * 3, GROUND)
    for (piece, (X, Z)) in (("Hill_Mound", posA), (new, posB)):
        put(piece, K.MESHES[piece], X, cfg.get("yb", -1), Z, sx, sy, sz, cfg["yaw"] + (35 if view == "lane" else 0), col)   # lane: turned 35 so two walls show, as a hill beside the lane does
        if cfg.get("tree"): tree_on(X, Z, cfg.get("yb", -1) + sy, s=cfg.get("ts", 1.0))   # nominal box top, as the builds use it
    top = sy + (29 * cfg.get("ts", 1.0) if cfg.get("tree") else 0)
    fov = 2 * math.atan(18 / 35)
    wide = 2 * gap + span
    dist = max(wide * 0.62, top * 0.75) / math.tan(fov / 2) * 1.05 * cfg.get("zoom", 1.0)
    eye = cfg.get("eye", 6.0)
    if view == "lane":
        frm = (dist * 0.1, eye, -dist); to = (0, top * 0.45, 0)
    elif view == "high":
        frm = (dist * 0.35, top * 0.5 + dist * 0.55, -dist * 0.85); to = (0, sy * 0.7, 0)
    else:
        frm = (dist, max(eye, top * 0.42), 0); to = (0, top * 0.42, 0)
    K.cam_look(frm, to, lens=35)
    K.render(path)

def stitch(paths_grid, out, labels_rows, labels_cols):
    """numpy-stitch rendered tiles into one sheet (rows x cols) with a thin white gap; row/col captions drawn by a tiny label tile."""
    import numpy as np
    imgs = [[bpy.data.images.load(p) for p in row] for row in paths_grid]
    th, tw = imgs[0][0].size[1], imgs[0][0].size[0]
    R, C = len(imgs), len(imgs[0]); g = 8
    H = R * th + (R + 1) * g; W = C * tw + (C + 1) * g
    canvas = np.ones((H, W, 4), dtype=np.float32)
    for r in range(R):
        for c in range(C):
            im = imgs[r][c]; a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
            y0 = H - (r + 1) * (th + g); x0 = g + c * (tw + g)
            canvas[y0:y0 + th, x0:x0 + tw] = a
    o = bpy.data.images.new("sheet", W, H, alpha=True); o.pixels = canvas.ravel().tolist()
    o.filepath_raw = out; o.file_format = "PNG"; o.save()

def caption_tile(path, text, w=900, h=640):
    K.clear_scene(); sc = K.setup_scene(w, h, sky=(0.97, 0.97, 0.97))
    cam = bpy.data.cameras.new("C"); cam.type = "ORTHO"; cam.ortho_scale = 100
    co = bpy.data.objects.new("C", cam); K.link(co); sc.camera = co; co.location = (0, -50, 0); co.rotation_euler = (PI2, 0, 0)
    lines = text.split("\n"); n = len(lines)
    for i, ln in enumerate(lines):
        tx = bpy.data.curves.new("t", "FONT"); tx.body = ln; tx.size = 5.2 if i == 0 else 3.6; tx.align_x = "CENTER"
        to = bpy.data.objects.new("t", tx); to.data.materials.append(K.colmat((0.08, 0.08, 0.1))); K.link(to)
        to.location = (0, 0, (n / 2 - i) * 6.5 - 3); to.rotation_euler = (PI2, 0, 0)
    sc.display.shading.light = "FLAT"
    K.render(path)

def main():
    os.makedirs(OUT_D, exist_ok=True); os.makedirs(REN_D, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # the old piece and Blob_A from kit_m6b, exactly as kit_b builds them
    for (name, fn, box, seed, ds, col) in K.PIECES:
        if name in ("Hill_Mound", "Blob_A"):
            K.LIGHT = (name == "Blob_A")                       # Blob_A as shipped (kit_c), Hill_Mound as shipped (kit_b)
            _g["LIGHT"] = K.LIGHT
            K.MESHES[name] = fn(name, box, random.Random(seed * 7919)); K.BOX[name] = box
    report = []
    for (fn) in (hill_step, mound_step):
        me, design, h = fn()
        name = me.name
        box = (36, 36, 30) if name == "Hill_Step" else (12, 3.5, 6)
        K.MESHES[name] = me; K.BOX[name] = box
        r = K.check(name, me, box); r["design"] = design
        gx, gz = design["grid"]; t = design["top_rect_design"]
        r["top_flat_fraction_x"] = round((t[1] - t[0]) / gx, 3); r["top_flat_fraction_z"] = round((t[3] - t[2]) / gz, 3)
        r["top_flat_box_units"] = [round((t[1] - t[0]) / gx * box[0], 2), round((t[3] - t[2]) / gz * box[2], 2)]
        r["top_covers_centre"] = (t[0] <= gx / 2 <= t[1]) and (t[2] <= gz / 2 <= t[3])
        report.append(r)
        ob = bpy.data.objects.new(name, me); K.link(ob)
        K.export(ob, os.path.join(OUT_D, name + ".fbx")); bpy.data.objects.remove(ob)
        print("KITD", json.dumps(r))
    json.dump(report, open(os.path.join(OUT_D, "kit_d_report.json"), "w"), indent=1)
    if "norender" in sys.argv: return
    if "preview" in sys.argv:    # quick look at the new pieces alone (kit-sheet style, 4 angles), for iterating
        for nm in ("Hill_Step", "Mound_Step"):
            for (el, az) in ((22, 38), (22, 218), (60, 120), (5, 0)):
                K.render_piece(nm, None, GRASS_Z, os.path.join(REN_D, "pv_%s_%d_%d.png" % (nm, el, az)), el_deg=el, az_deg=az)
        return
    cfgs = [
        ("sky1", dict(sx=36, sy=73, sz=28, yaw=0, tree=True, ts=1.0), "band 1 hub hill 36 x 73 x 28 + tree"),
        ("zone", dict(sx=40, sy=61, sz=60, yaw=0, tree=True), "zone mountain 40 x 61 x 60 + tree"),
        ("band2", dict(sx=90, sy=50, sz=60, yaw=0, tree=False), "band 2 hill 90 x 50 x 60"),
        ("mound", dict(sx=12, sy=3.5, sz=6, yaw=0, tree=False, new="Mound_Step", eye=2.0, yb=-1, zoom=0.8), "wall-top mound 12 x 3.5 x 6 (Mound_Step)"),
        ("dune", dict(sx=5, sy=2.5, sz=14, yaw=0, tree=False, new="Mound_Step", eye=4.0, yb=-1, zoom=0.8), "zone 2 dune 5 x 2.5 x 14 (Mound_Step)"),
    ]
    grid = []
    for (key, cfg, cap) in cfgs:
        row = []
        cp = os.path.join(REN_D, "cap_%s.png" % key)
        caption_tile(cp, cap + "\nLEFT Hill_Mound (old)   RIGHT new\ncols: grass lane / grass side /\nsand lane / sand side")
        row.append(cp)
        for (cn, col) in (("grass", GRASS_Z), ("sand", SAND_Z)):
            for view in ("lane", "side"):
                p = os.path.join(REN_D, "%s_%s_%s.png" % (key, cn, view)); tile(p, cfg, col, view); row.append(p)
        grid.append(row)
        if key in ("sky1", "band2"):
            tile(os.path.join(REN_D, "%s_grass_high.png" % key), cfg, GRASS_Z, "high")
    stitch(grid, os.path.join(REN_D, "hill_step_sheet.png"), None, None)
    print("KITD done")

main()
