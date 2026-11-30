"""M6-KE (kit_e): stud-textured stepped hills + the cash pile, headless Blender.
Run: D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6e.py [-- norender] [-- hills|cash]
The manager (2026-11-30): "hills should have stud texture" and "Let's make a little cash model or something for the pile of cash".

1. Hills. Hill_Step / Mound_Step are rebuilt from kit_m6d's terraces (same tiers, levels, flat top, box, pivot, axes), WITHOUT the
   geometry studs (the texture carries the studs), and WITH one UV layer: a box projection per face (every face is axis-aligned), in
   units of the stud tile, so the existing group-owned stud maps (Tokens.stud: colour-baked 134322499090979, 4 x 4 studs per 256 tile;
   normal 95643445290942) draw a stud every `pitch` nominal studs. The UV grid starts at the box's min corner, and the horizontal pitch
   divides the 3-stud design cell, so every ledge edge falls on a stud boundary. A MeshPart is stretched per axis by the builds, so the
   pitch is set per axis for the box family that uses the mesh (TEAM CALL M6-KE-2):
     Hill_Step    band 1 hub hills and the zone mountains (36 x ~70 x 28, 40 x 57..65 x 30..40): pitch x,z 1.5, y 1.0 (nominal) -> ~1.5-2.3 studs
     Hill_Step_W  band 2 + lane's-end hills (90 x 50 x 60): pitch x,z 1.5, y 2.5 -> 3.75 / 3.5 / 3.0 studs (two studs a design cell)
     Mound_Step   wall-top mounds 12 x 3.5 x 6 (1:1) and the dunes: pitch 1 on every axis -> the walls' 1 stud
   Same material `Kit_White`, colour from MeshPart.Color / SurfaceAppearance.Color (see verification/m6-kit-e.md).
2. Cash pile. CashPile_S / _M / _B: banded bill stacks + loose bills + coins, voxel boxes UV'd into cells of the EXISTING group-owned
   m6b atlas (assets-src/models/m6/b/m6b-atlas.png = image 107484821578647, cells read from tools/blender/m6b_atlas_cells.json):
   nothing new to upload. Origin = bbox centre, long axis along Roblox Z (the side pads are 3 x 8).
Writes assets-src/models/m6/kit_e/*.fbx + kit_e_report.json, renders into assets-src/renders/m6/hill_step/ and .../cash/."""
import bpy, bmesh, math, os, sys, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "kit_m6d.py"), encoding="utf-8").read()
_src = _src[:_src.rstrip().rfind("\nmain()")]          # kit_m6d's terraces + kit_m6b's helpers, without running either main()
_g = {"__file__": os.path.join(HERE, "kit_m6d.py"), "__name__": "kit_m6d"}
exec(compile(_src, "kit_m6d.py", "exec"), _g)
D = type("D", (), _g)
K = D.K
ROOT = K.ROOT
OUT_E = os.path.join(ROOT, "assets-src", "models", "m6", "kit_e")
REN_H = os.path.join(ROOT, "assets-src", "renders", "m6", "hill_step")
REN_C = os.path.join(ROOT, "assets-src", "renders", "m6", "cash")
STUD_PNG = os.path.join(ROOT, "assets-src", "stud", "stud-color-baked-256.png")
ATLAS_PNG = os.path.join(ROOT, "assets-src", "models", "m6", "b", "m6b-atlas.png")
REG = json.load(open(os.path.join(HERE, "m6b_atlas_cells.json")))
TILE = 4.0                      # studs per stud-tile (Tokens.stud.studsPerTile; the 256 png holds 4 x 4 studs)

# ================================================================= hills
def hill_body(which):
    """kit_m6d's tiers and levels, body only (no studs). Returns (bm in Roblox space fitted to the box, box, grid, top rect)."""
    if which == "Hill_Step":
        rects = D.rects
        T1 = rects((0, 12, 0, 10), minus=[(0, 2, 0, 3), (9, 12, 8, 10), (5, 8, 0, 1)])
        T2 = rects((1, 11, 1, 9), (2, 9, 9, 10), minus=[(1, 3, 6, 9)])
        T3 = rects((2, 10, 2, 8), (3, 8, 8, 9), minus=[(9, 10, 2, 5)])
        T4 = rects((3, 9, 3, 8), (9, 10, 5, 8), minus=[(3, 4, 6, 8)])
        T5 = rects((4, 8, 3, 7))
        tiers = [T1, T2, T3, T4, T5]; levels = [0.0, 3.0, 5.8, 8.3, 10.4, 12.0]; box = (36, 36, 30); grid = (12, 10)
    else:
        rects = D.rects
        T1 = rects((0, 8, 0, 4), minus=[(0, 1, 3, 4), (7, 8, 0, 1)])
        T2 = rects((1, 7, 1, 4), minus=[(6, 7, 3, 4)])
        T3 = rects((2, 5, 1, 3))
        tiers = [T1, T2, T3]; levels = [0.0, 1.3, 2.5, 3.5]; box = (12, 3.5, 6); grid = (8, 4)
    bm, h = D.terraced(tiers, levels)
    lo, hi = K.bounds(bm)
    assert abs(hi[1] - levels[-1]) < 1e-6 and abs(lo[1]) < 1e-6
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    K.fit(bm, box)
    t = tiers[-1]; tx = [c[0] for c in t]; tz = [c[1] for c in t]
    return bm, box, grid, (min(tx), max(tx) + 1, min(tz), max(tz) + 1)

def box_uv(bm, box, pitch, origin=None):
    """Planar UV per face by its dominant normal axis (Roblox space), 1 UV unit = one stud tile = TILE * pitch nominal studs.
    origin: the UV zero point (default the box's min corner)."""
    px, py, pz = pitch
    o = origin or (-box[0] / 2, -box[1] / 2, -box[2] / 2)
    uv = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    bm.normal_update()
    for f in bm.faces:
        n = f.normal; ax = max(range(3), key=lambda i: abs(n[i]))
        for l in f.loops:
            x, y, z = l.vert.co.x - o[0], l.vert.co.y - o[1], l.vert.co.z - o[2]
            if ax == 1: u, v = x / (px * TILE), z / (pz * TILE)
            elif ax == 0: u, v = z / (pz * TILE), y / (py * TILE)
            else: u, v = x / (px * TILE), y / (py * TILE)
            l[uv].uv = (u, v)

def finish_uv(name, bm, sharp=20):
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

HILLS = [  # (piece, body, pitch x, y, z in nominal studs, uses)
    ("Hill_Step", "Hill_Step", (1.5, 1.0, 1.5), "band 1 hub hills, zone 1-6 mountains"),
    ("Hill_Step_W", "Hill_Step", (1.5, 2.5, 1.5), "band 2 Mid hills and the lane's-end hills (90 x 50 x 60)"),
    ("Mound_Step", "Mound_Step", (1.0, 1.0, 1.0), "wall-top mounds 12 x 3.5 x 6, zone 2 dunes"),
]
# for the pitch test only (not exported): 1:1 on the tall hill, and a coarse band 2 variant
TEST_HILLS = [("Hill_Step_1to1", "Hill_Step", (0.75, 0.55, 0.75)), ("Hill_Step_W7", "Hill_Step", (3.0, 5.0, 3.0))]

def build_hill(piece, body, pitch):
    bm, box, grid, trect = hill_body(body)
    box_uv(bm, box, pitch)
    return finish_uv(piece, bm), box, grid, trect

def uv_report(me):
    bm = bmesh.new(); bm.from_mesh(me)
    uv = bm.loops.layers.uv.active
    us = [l[uv].uv.x for f in bm.faces for l in f.loops]; vs = [l[uv].uv.y for f in bm.faces for l in f.loops]
    # stretch check: UV area / 3D area per face, per dominant axis (must be constant per axis = uniform studs on the nominal box)
    ratios = {}
    for f in bm.faces:
        a3 = f.calc_area()
        if a3 < 1e-9: continue
        ls = [l[uv].uv for l in f.loops]
        a2 = abs((ls[1] - ls[0]).cross(ls[2] - ls[0])) / 2
        ax = max(range(3), key=lambda i: abs(f.normal[i]))
        ratios.setdefault(ax, set()).add(round(a2 / a3, 5))
    bm.free()
    return dict(uv_layers=len(me.uv_layers), u=[round(min(us), 3), round(max(us), 3)], v=[round(min(vs), 3), round(max(vs), 3)],
                uv_per_area_by_blender_axis={str(k): sorted(v) for k, v in ratios.items()})

# ================================================================= cash pile
def cell_uv(hexc):
    i = REG[hexc.upper()]; n = 16; C = 32; A = 512
    col, row = i % n, i // n
    u0, u1 = (col * C + 6) / A, (col * C + C - 6) / A          # inside the cell's 2 px darker edge
    v1 = 1 - (row * C + 6) / A; v0 = 1 - (row * C + C - 6) / A
    return ((u0 + u1) / 2, (v0 + v1) / 2), (u0, v0, u1, v1)

BILL_TOP = "#8CD07A"     # pale bill green: the top face (reads against the pad's #2FB341)
BILL_SIDE = "#4CAE56"    # bill green: the stacked edges
BILL_DARK = "#2F7A55"    # dark edge line between layers
PAPER = "#F2F5F8"        # the paper band (white)
PAPER_D = "#E8E2D0"      # band ends (cream)
GOLD = "#F2C230"; GOLD_D = "#D9A520"
CASH_HEX = [BILL_TOP, BILL_SIDE, BILL_DARK, PAPER, PAPER_D, GOLD, GOLD_D]

class Pile:
    """Quads with a flat atlas colour each, in Roblox space."""
    def __init__(s): s.v = []; s.q = []      # q: (i0, i1, i2, i3, hex)
    def vert(s, p): s.v.append(tuple(float(c) for c in p)); return len(s.v) - 1
    def box(s, cx, cz, y0, y1, w, l, yaw, cols, bottom=False, tilt=None):
        """cols: dict top/side/(front, back, left, right overrides). w along X, l along Z, yaw in degrees about Y, tilt=(axis, deg) about the centre."""
        r = math.radians(yaw); c, sn = math.cos(r), math.sin(r)
        def P(x, y, z):
            p = Vector((x, y - (y0 + y1) / 2, z))
            if tilt:
                p = Matrix.Rotation(math.radians(tilt[1]), 3, tilt[0]) @ p
            x, y, z = p.x, p.y + (y0 + y1) / 2, p.z
            return s.vert((cx + x * c + z * sn, y, cz - x * sn + z * c))
        hw, hl = w / 2, l / 2
        b = [P(-hw, y0, -hl), P(hw, y0, -hl), P(hw, y0, hl), P(-hw, y0, hl)]
        t = [P(-hw, y1, -hl), P(hw, y1, -hl), P(hw, y1, hl), P(-hw, y1, hl)]
        top = cols.get("top"); side = cols.get("side")
        s.q.append((t[0], t[3], t[2], t[1], top))                                  # +Y
        if bottom: s.q.append((b[0], b[1], b[2], b[3], cols.get("bottom", side)))
        s.q.append((b[0], t[0], t[1], b[1], cols.get("back", side)))              # -Z
        s.q.append((b[1], t[1], t[2], b[2], cols.get("right", side)))             # +X
        s.q.append((b[2], t[2], t[3], b[3], cols.get("front", side)))             # +Z
        s.q.append((b[3], t[3], t[0], b[0], cols.get("left", side)))              # -X
    def prism(s, cx, cz, y0, y1, r, n, top, side, yaw=0.0):
        a0 = math.radians(yaw)
        lo = [s.vert((cx + r * math.cos(a0 + 2 * math.pi * k / n), y0, cz + r * math.sin(a0 + 2 * math.pi * k / n))) for k in range(n)]
        hi = [s.vert((cx + r * math.cos(a0 + 2 * math.pi * k / n), y1, cz + r * math.sin(a0 + 2 * math.pi * k / n))) for k in range(n)]
        ctr = s.vert((cx, y1, cz))
        for k in range(n):
            j = (k + 1) % n
            s.q.append((lo[k], hi[k], hi[j], lo[j], side))
            s.q.append((ctr, hi[j], hi[k], hi[k], top))        # a triangle (degenerate quad collapsed at build)

LAYER = 0.30          # one bundle of bills
BW, BL = 1.25, 2.7    # a bill bundle's footprint (studs), long along Z

def stack(p, cx, cz, n, yaw=0.0, y0=0.0):
    """n bundles; each bundle's sides alternate bill green with a thin dark line under it; paper band round the middle."""
    y = y0
    for k in range(n):
        # one bundle = one band of side quads; bundles alternate bill green / dark green so the layers read; only the top bundle has a top
        sc = BILL_SIDE if k % 2 == 0 else BILL_DARK
        p.box(cx, cz, y, y + LAYER, BW, BL, yaw, {"top": BILL_TOP if k == n - 1 else None, "side": sc}, bottom=False)
        y += LAYER
    # paper band across the bundle's middle: 0.05 proud on the sides and the top
    p.box(cx, cz, y0, y + 0.05, BW + 0.1, 0.55, yaw, {"top": PAPER, "side": PAPER, "front": PAPER_D, "back": PAPER_D})
    # the bill's printed mark either side of the band: a dark flat quad 0.04 above the top (2 tris each, no sides)
    r = math.radians(yaw)
    for dz in (-0.82, 0.82):
        p.box(cx + dz * math.sin(r), cz + dz * math.cos(r), y, y + 0.04, 0.62, 0.62, yaw, {"top": BILL_DARK, "side": None})
    return y

def coin(p, cx, cz, y0, n=1):
    for k in range(n):
        p.prism(cx, cz, y0 + k * 0.18, y0 + k * 0.18 + 0.16, 0.5, 8, GOLD, GOLD_D, yaw=22.5 + 11 * k)
    return y0 + n * 0.18

def loose_bill(p, cx, cz, y0, yaw, tilt=None):
    p.box(cx, cz, y0, y0 + 0.07, BW, BL, yaw, {"top": BILL_TOP, "side": BILL_SIDE}, bottom=True, tilt=tilt)

def cash_pile(size):
    """S: 2 stacks + 1 coin; M: 3 stacks + loose bill + coins; B: 4 stacks (one turned) + 2 loose bills + 2 coin piles.
    The stacks keep their place from size to size (the pile grows by adding, not by moving)."""
    p = Pile()
    if size == "S":
        stack(p, -0.7, -1.45, 2)
        stack(p, 0.7, -1.35, 1)
        coin(p, 0.6, 1.2, 0.0, 2)
        coin(p, -0.55, 1.6, 0.0, 1)
    elif size == "M":
        stack(p, -0.7, -1.45, 4)
        stack(p, 0.7, -1.35, 2)
        stack(p, -0.68, 1.5, 3)
        loose_bill(p, 0.7, 1.55, 0.0, yaw=-6)            # a loose bill flat on the pad
        coin(p, 0.72, 1.2, 0.07, 2)                       # coins on it
    else:
        top1 = stack(p, -0.7, -1.45, 6)
        stack(p, 0.7, -1.35, 4)
        stack(p, -0.68, 1.5, 5)
        stack(p, 0.64, 1.6, 3, yaw=-9)                    # the turned stack
        loose_bill(p, -0.5, -1.4, top1 + 0.05, yaw=12)    # a loose bill thrown on the tallest stack (on its band), turned
        coin(p, 0.6, -3.35, 0.0, 3)
        coin(p, -0.7, 3.4, 0.0, 2)
    return p

def pile_mesh(name, p):
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in p.v]
    uv_of = {}
    faces = []
    for (a, b, c, d, hexc) in p.q:
        if hexc is None: continue
        idx = [a, b, c, d] if d != c else [a, b, c]
        if len(set(idx)) < 3: continue
        try: f = bm.faces.new([vs[i] for i in idx])
        except ValueError: continue
        faces.append((f, hexc))
    uv = bm.loops.layers.uv.new("UVMap")
    for f, hexc in faces:
        ctr, (u0, v0, u1, v1) = cell_uv(hexc)
        cs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        for k, l in enumerate(f.loops): l[uv].uv = cs[k % 4]
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    lo, hi = K.bounds(bm)
    ctr = Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2))
    for v in bm.verts: v.co -= ctr                     # origin = bbox centre (kit convention)
    size = [round(hi[i] - lo[i], 3) for i in range(3)]
    bm.transform(K.R2B); bm.normal_update()
    for f in bm.faces: f.smooth = False
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    return me, size

def atlas_material():
    m = bpy.data.materials.get("m6b-atlas")
    if m: return m
    im = bpy.data.images.load(ATLAS_PNG, check_existing=True)
    m = bpy.data.materials.new("m6b-atlas"); m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im; t.interpolation = "Closest"
    bsdf = m.node_tree.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = 1.0
    m.node_tree.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    return m

# ================================================================= render helpers (Workbench TEXTURE mode)
import numpy as np
_TEX = {}
def tinted_mat(col, interp="Linear"):
    """The baked stud colour map multiplied by an sRGB colour (what SurfaceAppearance.Color / MaterialVariant x Color give)."""
    key = ("stud",) + tuple(round(c, 3) for c in col) + (interp,)
    if key in _TEX: return _TEX[key]
    base = bpy.data.images.load(STUD_PNG, check_existing=True)
    a = np.array(base.pixels[:], dtype=np.float32).reshape(base.size[1], base.size[0], 4)
    a[..., 0] *= col[0]; a[..., 1] *= col[1]; a[..., 2] *= col[2]
    im = bpy.data.images.new("stud_%d" % len(_TEX), base.size[0], base.size[1], alpha=False)
    im.pixels = a.ravel().tolist(); im.pack()
    m = bpy.data.materials.new("S%d" % len(_TEX)); m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im; t.interpolation = interp
    m.node_tree.links.new(t.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    _TEX[key] = m; return m

def flat_mat(col):
    key = ("flat",) + tuple(round(c, 3) for c in col)
    if key in _TEX: return _TEX[key]
    im = bpy.data.images.new("f_%d" % len(_TEX), 4, 4, alpha=False)
    im.pixels = [col[0], col[1], col[2], 1.0] * 16; im.pack()
    m = bpy.data.materials.new("F%d" % len(_TEX)); m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im
    m.node_tree.links.new(t.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    _TEX[key] = m; return m

def scene(w, h, sky=(0.66, 0.82, 0.97)):
    K.clear_scene(); sc = K.setup_scene(w, h, sky=sky, outline=False)
    sc.display.shading.color_type = "TEXTURE"
    sc.view_settings.exposure = 0.4          # Workbench draws textures at ~0.76 of their value (measured); back to ~1
    return sc

def uvbox(x0, x1, y0, y1, z0, z1, mat, pitch=1.0, bottom=False):
    """A box in Roblox space with stud UVs at `pitch` studs (world-aligned, like the engine's 1-stud legacy studs)."""
    bm = bmesh.new()
    P = [bm.verts.new((x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    def V(i, j, k): return P[i * 4 + j * 2 + k]
    fs = [(V(0, 1, 0), V(0, 1, 1), V(1, 1, 1), V(1, 1, 0)),
          (V(0, 0, 0), V(1, 0, 0), V(1, 1, 0), V(0, 1, 0)), (V(1, 0, 1), V(0, 0, 1), V(0, 1, 1), V(1, 1, 1)),
          (V(1, 0, 0), V(1, 0, 1), V(1, 1, 1), V(1, 1, 0)), (V(0, 0, 1), V(0, 0, 0), V(0, 1, 0), V(0, 1, 1))]
    if bottom: fs.append((V(0, 0, 0), V(0, 0, 1), V(1, 0, 1), V(1, 0, 0)))
    for f in fs: bm.faces.new(f)
    box_uv(bm, (0, 0, 0), (pitch, pitch, pitch), origin=(0, 0, 0))
    bm.transform(K.R2B)
    me = bpy.data.meshes.new("ub"); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    ob = bpy.data.objects.new("ub", me); K.link(ob); return ob

def put_mesh(me, box, X, Yb, Z, sx, sy, sz, yaw, mat, sink=0.3):
    ob = bpy.data.objects.new(me.name, me); K.link(ob)
    if not ob.material_slots: me.materials.append(mat)
    ob.material_slots[0].link = "OBJECT"; ob.material_slots[0].material = mat
    ob.scale = (sx / box[0], sz / box[2], sy / box[1])
    ob.location = (-X, Z, Yb - sink + sy / 2); ob.rotation_euler = (0, 0, math.radians(yaw))
    return ob

def cam(frm, to, fov_v=70, w=844, h=390):
    """Roblox camera: FieldOfView is vertical (70 by default)."""
    co = K.cam_look(frm, to, lens=35)
    co.data.sensor_fit = "VERTICAL"; co.data.angle_y = math.radians(fov_v)
    return co

def stitch(rows, out):
    D.stitch(rows, out, None, None)

def caption(path, text, w, h):
    D.caption_tile(path, text, w, h)

def avatar(X, Z, Y0=0.0):
    parts = [(-1, 0, 0, 2, -0.5, 0.5, (0.20, 0.30, 0.55)), (0, 1, 0, 2, -0.5, 0.5, (0.20, 0.30, 0.55)),
             (-1, 1, 2, 4, -0.5, 0.5, (0.15, 0.55, 0.85)), (-2, -1, 2, 4, -0.5, 0.5, (0.98, 0.80, 0.25)),
             (1, 2, 2, 4, -0.5, 0.5, (0.98, 0.80, 0.25)), (-0.6, 0.6, 4, 5.2, -0.6, 0.6, (0.98, 0.80, 0.25))]
    for (a, b, c, d, e, f, col) in parts: uvbox(X + a, X + b, Y0 + c, Y0 + d, Z + e, Z + f, flat_mat(col), bottom=True)

GRASS = (0.42, 0.80, 0.25)       # z.capA-like (#6CCB3F, measured 0.4235, 0.796, 0.247 in the place)
SAND = (0.90, 0.78, 0.52)
WALL = (0.70, 0.30, 0.22); GROUND = (0.36, 0.66, 0.24); LANE = (0.72, 0.74, 0.86)
CASHPAD = (0x2F / 255, 0xB3 / 255, 0x41 / 255)

# ================================================================= the hill sheet
def hill_tile(path, meshes, piece, box, sx, sy, sz, col, dist, yaw=35, el=8.0, wall=True, w=844, h=390, extra=None):
    """A phone-sized frame (844 x 390, FOV 70 vertical) of one hill at its real box, `dist` studs from the camera, with a studded
    wall (1-stud texture, the stand-in for the engine's legacy studs) in the foreground at 30 studs for the stud-size comparison."""
    scene(w, h)
    uvbox(-600, 600, -1, -0.3, -600, 600, tinted_mat(GROUND), pitch=1.0)
    put_mesh(meshes[piece], box, 0, -1 + 0.3, 0, sx, sy, sz, yaw, tinted_mat(col))
    if extra: extra()
    # camera on the -Z side at `dist` from the hill centre, eye `el` studs up (+ looking at the hill's mid height)
    cz = -dist; cx = dist * 0.12
    if wall:
        wz = cz + 30; wx0 = cx - 34
        uvbox(wx0, wx0 + 22, -0.3, 14, wz, wz + 4, tinted_mat(WALL), pitch=1.0)
        uvbox(wx0, wx0 + 22, 14, 15, wz - 0.4, wz + 4.4, tinted_mat(GRASS), pitch=1.0)
    cam((cx, el, cz), (0, sy * 0.45, 0))
    K.render(path)

def hill_sheet(meshes):
    os.makedirs(REN_H, exist_ok=True)
    B = (36, 36, 30); M = (12, 3.5, 6)
    rows = []
    specs = [
        ("b1", "Hill_Step", B, (36, 73, 28), 90, "band 1 hub hill 36x73x28\nHill_Step, ~90 studs\n(wall in front at 30)"),
        ("zn", "Hill_Step", B, (40, 65, 30), 110, "zone mountain 40x65x30\nHill_Step, ~110 studs"),
        ("b2", "Hill_Step_W", B, (90, 50, 60), 220, "band 2 hill 90x50x60\nHill_Step_W (~3.5), ~220 studs"),
        ("b2near", "Hill_Step_W", B, (90, 50, 60), 120, "band 2 hill 90x50x60\nHill_Step_W (~3.5), ~120 studs"),
    ]
    for key, piece, box, (sx, sy, sz), dist, cap in specs:
        row = []
        cp = os.path.join(REN_H, "stud_cap_%s.png" % key); caption(cp, cap + "\ncols: grass / sand / grass high", 844, 390); row.append(cp)
        for cn, col in (("grass", GRASS), ("sand", SAND)):
            p = os.path.join(REN_H, "stud_%s_%s.png" % (key, cn)); hill_tile(p, meshes, piece, box, sx, sy, sz, col, dist); row.append(p)
        p = os.path.join(REN_H, "stud_%s_high.png" % key); hill_tile(p, meshes, piece, box, sx, sy, sz, GRASS, dist * 0.8, el=sy * 1.1, wall=False); row.append(p)
        rows.append(row)
    # mounds on a wall top (12 x 3.5 x 6) and the dune (14 x 2.5 x 5, as the recommended call stands it), close
    row = []
    cp = os.path.join(REN_H, "stud_cap_mound.png"); caption(cp, "Mound_Step 12x3.5x6 on a wall cap,\n1:1 studs; dune 14x2.5x5 (sand)\ncols: grass / sand dune / grass high", 844, 390); row.append(cp)
    def mound_tile(path, col, piece_box, el, dist, dune=False):
        scene(844, 390)
        uvbox(-200, 200, -1, -0.3, -200, 200, tinted_mat(GROUND if not dune else SAND), pitch=1.0)
        if not dune:
            uvbox(-30, 30, -0.3, 14, -3, 3, tinted_mat(WALL), pitch=1.0)               # the wall, cap at 14
            uvbox(-30, 30, 14, 15, -3.4, 3.4, tinted_mat(GRASS), pitch=1.0)
            for i, x in enumerate((-12, 6)):
                put_mesh(meshes["Mound_Step"], M, x, 15, 0, 12, 3.5, 6, 0 if i == 0 else 180, tinted_mat(GRASS))
            cam((8, 15 + el, -dist), (0, 14, 0))
        else:
            uvbox(-30, 30, -0.3, 14, 3, 7, tinted_mat(SAND), pitch=1.0)
            put_mesh(meshes["Mound_Step"], M, -6, -0.7, 0.5, 14, 2.5, 5, 0, tinted_mat(SAND))
            put_mesh(meshes["Mound_Step"], M, 10, -0.7, 0.5, 14, 2.5, 3, 0, tinted_mat(SAND))
            cam((3, 4.5, -16), (2, 0.6, 1.0))
        K.render(path)
    for (nm, col, el, dist, dune) in (("mound_grass", GRASS, 4, 34, False), ("dune_sand", SAND, 0, 28, True), ("mound_high", GRASS, 14, 26, False)):
        p = os.path.join(REN_H, "stud_%s.png" % nm); mound_tile(p, col, M, el, dist, dune); row.append(p)
    rows.append(row)
    stitch(rows, os.path.join(REN_H, "hill_stud_sheet.png"))
    # pitch test: 1:1 vs the chosen pitch on the zone mountain at 110, and the coarse band 2 variant at 220
    rows = []
    for key, piece, (sx, sy, sz), dist, cap in (
            ("pt_zone_1to1", "Hill_Step_1to1", (40, 65, 30), 110, "zone mountain at 110\n1:1 studs (~0.8-1)"),
            ("pt_zone_2", "Hill_Step", (40, 65, 30), 110, "zone mountain at 110\nchosen: ~1.7-2 studs"),
            ("pt_b2_35", "Hill_Step_W", (90, 50, 60), 220, "band 2 at 220\nchosen: ~3.5 studs"),
            ("pt_b2_7", "Hill_Step_W7", (90, 50, 60), 220, "band 2 at 220\ncoarse: ~7 studs")):
        p = os.path.join(REN_H, "%s.png" % key); hill_tile(p, meshes, piece, B, sx, sy, sz, GRASS, dist)
        rows.append(p)
    caps = []
    for i, t in enumerate(("zone: 1:1 at 110", "zone: chosen ~2 at 110", "band 2: chosen ~3.5 at 220", "band 2: coarse ~7 at 220")):
        cp = os.path.join(REN_H, "pt_cap%d.png" % i); caption(cp, t, 844, 390); caps.append(cp)
    stitch([caps[:2], rows[:2], caps[2:], rows[2:]], os.path.join(REN_H, "hill_stud_pitch_test.png"))

# ================================================================= the cash sheet
def cash_tile(path, meshes, sizes, dist, el_deg, w=844, h=390, back=False, az=0):
    """The player's camera: behind and above, looking down `el_deg`, `dist` studs from the pad. A 16 x 16 green stud plate, the
    3 x 1 x 8 cash pad, a figure-sized block (the avatar, 5.2 tall) beside it."""
    scene(w, h)
    uvbox(-40, 40, -1, 0, -40, 40, tinted_mat(GROUND), pitch=1.0)
    am = atlas_material()
    xs = [-6, 0, 6] if len(sizes) == 3 else [0]
    for x, sz in zip(xs, sizes):
        pw, pd = (3, 8) if not back else (8, 3)
        uvbox(x - pw / 2, x + pw / 2, 0, 1, -pd / 2, pd / 2, flat_mat(CASHPAD), pitch=1.0)
        me, size = meshes["CashPile_" + sz]
        ob = bpy.data.objects.new(me.name, me); K.link(ob)
        ob.location = (-x, 0, 1 + size[1] / 2); ob.rotation_euler = (0, 0, math.radians(90 if back else 0))
    avatar(10 if len(sizes) == 3 else -4, 2)
    a = math.radians(az); e = math.radians(el_deg)
    tx, ty, tz = (0, 1.5, 0)
    frm = (tx + dist * math.cos(e) * math.sin(a), ty + dist * math.sin(e), tz - dist * math.cos(e) * math.cos(a))
    cam(frm, (tx, ty, tz))
    K.render(path)

def cash_sheet(meshes):
    os.makedirs(REN_C, exist_ok=True)
    rows = []
    for (dist, el, az) in ((15, 30, 20), (30, 28, 25), (60, 25, 15)):
        row = []
        cp = os.path.join(REN_C, "cap_%d.png" % dist); caption(cp, "player camera %d studs\nbehind + above (el %d)\nS / M / B on 3x8 pads, avatar 5.2" % (dist, el), 844, 390); row.append(cp)
        p = os.path.join(REN_C, "cash_SMB_%d.png" % dist); cash_tile(p, meshes, ["S", "M", "B"], dist, el, az=az); row.append(p)
        p = os.path.join(REN_C, "cash_B_%d_side.png" % dist); cash_tile(p, meshes, ["B"], dist * 0.6, el, az=70); row.append(p)
        rows.append(row)
    stitch(rows, os.path.join(REN_C, "cash_sheet.png"))
    # close-up of each size for the look
    for sz in ("S", "M", "B"):
        cash_tile(os.path.join(REN_C, "cash_%s_close.png" % sz), meshes, [sz], 9, 35, az=30)

# ================================================================= main
def main():
    os.makedirs(OUT_E, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = []
    meshes = {}
    what = "all"
    if "hills" in sys.argv: what = "hills"
    if "cash" in sys.argv: what = "cash"
    if what in ("all", "hills"):
        for piece, body, pitch, uses in HILLS:
            me, box, grid, trect = build_hill(piece, body, pitch)
            meshes[piece] = me
            r = K.check(piece, me, box); r["uses"] = uses; r["pitch_nominal_studs_xyz"] = pitch; r["uv"] = uv_report(me)
            r["top_rect_design"] = trect; r["grid"] = grid
            report.append(r)
            ob = bpy.data.objects.new(piece, me); K.link(ob)
            K.export(ob, os.path.join(OUT_E, piece + ".fbx")); bpy.data.objects.remove(ob)
            print("KITE", json.dumps(r))
        for piece, body, pitch in TEST_HILLS:
            me, box, grid, trect = build_hill(piece, body, pitch); meshes[piece] = me
    if what in ("all", "cash"):
        am = atlas_material()
        for sz in ("S", "M", "B"):
            name = "CashPile_" + sz
            me, size = pile_mesh(name, cash_pile(sz)); me.materials.append(am)
            meshes[name] = (me, size)
            r = K.check(name, me, tuple(size)); r["size_studs"] = size; r["atlas"] = "m6b-atlas.png (image 107484821578647)"
            r["cells"] = {h: REG[h.upper()] for h in CASH_HEX}
            report.append(r)
            ob = bpy.data.objects.new(name, me); K.link(ob)
            K.export(ob, os.path.join(OUT_E, name + ".fbx")); bpy.data.objects.remove(ob)
            print("KITE", json.dumps(r))
    json.dump(report, open(os.path.join(OUT_E, "kit_e_report_%s.json" % what), "w"), indent=1)
    if "norender" in sys.argv: return
    if what in ("all", "hills"): hill_sheet(meshes)
    if what in ("all", "cash"): cash_sheet(meshes)
    print("KITE done")

main()
