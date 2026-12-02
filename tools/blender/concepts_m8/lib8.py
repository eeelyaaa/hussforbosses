"""M8 look boards (art-director, 2026-12-02): helpers on top of concepts_m7/lib.py. Concept only: nothing here exports a
model or touches an atlas. 1 Blender unit = 1 stud; a creature's front = Blender -y; z up."""
import bpy, sys, os, math, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "concepts_m7"))
import lib as L
B = L.B
TIER = ["#A9B2BD", "#5DBB2F", "#2E8BFF", "#9B4DFF", "#FF9F1A", "#FF3D7F"]
TIERW = ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC"]
PAD, KERB, GREEN, GRASS, STAR, GOLD = "#C9CED8", "#F2F4F7", "#2FB341", "#A9D86B", "#FFE36E", "#FFC21A"
FOOT = json.load(open(os.path.join(HERE, "footprints.json"))) if os.path.exists(os.path.join(HERE, "footprints.json")) else {}
MAXW = 9.5          # studs: widest a placed boss may be (spots are 8 wide on a 10-stud pitch: two neighbours keep 0.5 apart)
LADDER = [4.0, 5.3, 6.5, 7.5, 8.3, 9.0]      # ladder 1 (recommended): target height on a base spot per tier
LADDER_BOLD = [3.5, 4.5, 5.5, 7.0, 8.5, 10.0]
TODAY = 6.0         # Config.Carry.MAX_HEIGHT: what Controllers/Base.showPlaced scales to today
NAT = [4.0, 5.3, 6.8, 8.3, 10.9, 14.0]       # Skins/brickbrawl/Models heightStuds per tier (zone size)

def today_h(tier): return min(NAT[tier - 1], TODAY)

def fit_h(bid, target):
    """Height after the footprint rule: never wider or deeper than MAXW."""
    w, d, _ = FOOT[bid]
    return min(target, MAXW / w, MAXW / d)

_m = {}
def clear():
    L.clear(); _m.clear()

def mat_cube(hexc, glow=False, rough=1.0, metal=0.0, emit=2.2, tint=None, tint_f=0.0):
    key = (hexc, glow, rough, metal, emit, tint, tint_f)
    if key in _m: return _m[key]
    m = bpy.data.materials.new("c8" + hexc); m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = L._edge_image(hexc); t.interpolation = "Closest"
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if glow:
        nt.links.new(t.outputs["Color"], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = emit
    _m[key] = m
    return m

def recolor(hexc, fn):
    r, g, b = B.hex_rgb(hexc)
    r, g, b = fn(r, g, b)
    return "#%02X%02X%02X" % tuple(max(0, min(255, int(round(c * 255)))) for c in (r, g, b))

def gold_map(r, g, b):
    """The creature cast in gold: keep each cube's light/dark, swap its hue for a gold ramp."""
    l = 0.3 * r + 0.59 * g + 0.11 * b
    lo, mid, hi = (0.45, 0.24, 0.02), (1.0, 0.76, 0.10), (1.0, 0.96, 0.62)
    if l < 0.5:
        k = l / 0.5; return tuple(lo[i] + (mid[i] - lo[i]) * k for i in range(3))
    k = (l - 0.5) / 0.5; return tuple(mid[i] + (hi[i] - mid[i]) * k for i in range(3))

def voxels(data, name, loc=(0, 0, 0), height=None, rotz=0.0, glow_keys=None, rough=1.0, metal=0.0, cmap=None, keep=()):
    """As lib.voxels, with a material step (rough, metal) and an optional colour map (keep: palette keys left alone)."""
    vox = B.voxelize(data); fs = B.faces(vox, keep_seams=False)
    pal = data["palette"]; glow = set(glow_keys or [])
    zs = [k[2] for k in vox]; z0, z1 = min(zs), max(zs) + 1
    xs = [k[0] for k in vox]; ys = [k[1] for k in vox]
    cx, cy = (min(xs) + max(xs) + 1) / 2.0, (min(ys) + max(ys) + 1) / 2.0
    s = height / (z1 - z0)
    verts, vmap, polys, pmat = [], {}, [], []
    roles = sorted(set(r for _, r, _, _ in fs)); ridx = {r: i for i, r in enumerate(roles)}
    def vid(p):
        if p not in vmap: vmap[p] = len(verts); verts.append(p)
        return vmap[p]
    for g, role, di, (x, y, z) in fs:
        polys.append([vid((x + dx - cx, y + dy - cy, z + dz - z0)) for dx, dy, dz in B.DIRS[di][1]]); pmat.append(ridx[role])
    me = bpy.data.meshes.new(name)
    me.from_pydata([(a * s, b * s, c * s) for a, b, c in verts], [], polys); me.update()
    uv = me.uv_layers.new()
    for poly in me.polygons:
        for k, li in enumerate(poly.loop_indices): uv.data[li].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][k]
    for r in roles:
        c = pal[r]
        if cmap and r not in keep and r not in glow: c = recolor(c, cmap)
        me.materials.append(mat_cube(c, glow=r in glow, rough=rough, metal=metal))
    for poly, mi in zip(me.polygons, pmat): poly.material_index = mi
    ob = L._link(name, me); ob.location = loc; ob.rotation_euler = (0, 0, math.radians(rotz))
    return ob

def spot(x, y, rim=KERB, neon=False, top=PAD, cash=True, cash_dir=(0, -1), three_sided=True):
    """A real base spot: 8 x 8 x 1 pad stone with a 1-stud rim; its 8 x 3 cash pad on the aisle side (cash_dir)."""
    objs = []
    L.box("spot", (6, 6, 1), (x, y, 0.5), L.mat_stud(top))
    dx, dy = cash_dir
    for cx, cy, sx, sy in ((0, -3.5, 8, 1), (0, 3.5, 8, 1), (-3.5, 0, 1, 6), (3.5, 0, 1, 6)):
        aisle = (cx * dx + cy * dy) > 0
        col = KERB if (aisle and three_sided and rim != KERB) else rim
        isneon = neon and col != KERB
        o = L.box("rim", (sx, sy, 1), (x + cx, y + cy, 0.5), L.mat_smooth(col, neon=True, emit=0.12) if isneon else L.mat_stud(col))
        if isneon: objs.append(o)
    if cash:
        size = (8, 3, 0.6) if dx == 0 else (3, 8, 0.6)
        L.box("cash", size, (x + dx * 6.5, y + dy * 6.5, 0.3), L.mat_stud(GREEN))
    return objs

def cube(loc, s, hexc, emit=2.0, rot=0.0):
    return L.box("fx", (s, s, s), loc, L.mat_smooth(hexc, neon=True, emit=emit), rotz=rot)

def star(loc, size, hexc=STAR, emit=1.8, face="y", neon=True, depth=None):
    """A voxel five-point star, 7 x 7 cells, built of cubes. face 'y': stands upright facing -y; 'z': lies flat."""
    rows = ["...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", ".#...#."]
    c = size / 7.0; objs = []; dp = depth or c
    mat = L.mat_smooth(hexc, neon=True, emit=emit) if neon else L.mat_stud(hexc)
    for r, row in enumerate(rows):
        for q, ch in enumerate(row):
            if ch != "#": continue
            u, v = (q - 3) * c, (3 - r) * c
            if face == "y": objs.append(L.box("star", (c, dp, c), (loc[0] + u, loc[1], loc[2] + v), mat))
            else: objs.append(L.box("star", (c, c, dp), (loc[0] + u, loc[1] + v, loc[2]), mat))
    return objs

def mask_pass(path, colors):
    """A second render of the same view: the objects in colors {object: hex} as flat colour, everything else a holdout
    (so what stands in front still hides them). compose8.py turns it into an outline or a glow."""
    sc = bpy.context.scene
    hold = bpy.data.materials.new("hold"); hold.use_nodes = True
    nt = hold.node_tree
    for n in list(nt.nodes):
        if n.type != "OUTPUT_MATERIAL": nt.nodes.remove(n)
    out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
    h = nt.nodes.new("ShaderNodeHoldout"); nt.links.new(h.outputs[0], out.inputs["Surface"])
    saved = []
    for ob in sc.objects:
        if ob.type != "MESH": continue
        saved.append((ob, [s.material for s in ob.material_slots]))
        if ob in colors:
            m = bpy.data.materials.new("flat"); m.use_nodes = True
            nt2 = m.node_tree
            for n in list(nt2.nodes):
                if n.type != "OUTPUT_MATERIAL": nt2.nodes.remove(n)
            o2 = [n for n in nt2.nodes if n.type == "OUTPUT_MATERIAL"][0]
            e = nt2.nodes.new("ShaderNodeEmission"); e.inputs["Color"].default_value = L.lin(colors[ob]) + (1,)
            nt2.links.new(e.outputs[0], o2.inputs["Surface"])
            for s in ob.material_slots: s.material = m
        else:
            for s in ob.material_slots: s.material = hold
    ft = sc.render.film_transparent; sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    L.render(path)
    sc.render.film_transparent = ft
    for ob, mats in saved:
        for s, m in zip(ob.material_slots, mats): s.material = m

def phone_camera(pos, target, vfov=70.0):
    cam = bpy.data.cameras.new("cam"); cam.sensor_fit = "VERTICAL"; cam.angle_y = math.radians(vfov); cam.clip_end = 5000
    co = bpy.data.objects.new("cam", cam); bpy.context.scene.collection.objects.link(co)
    from mathutils import Vector
    co.location = pos
    co.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = co
    return co

def sky():
    """A simple sky gradient in the world (white horizon, blue above, grass-green below) so glossy cubes have something to reflect."""
    wd = bpy.context.scene.world; nt = wd.node_tree
    bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); ramp = nt.nodes.new("ShaderNodeValToRGB")
    mp = nt.nodes.new("ShaderNodeMapRange"); mp.inputs["From Min"].default_value = -1; mp.inputs["From Max"].default_value = 1
    nt.links.new(tc.outputs["Generated"], sep.inputs[0]); nt.links.new(sep.outputs["Z"], mp.inputs["Value"]); nt.links.new(mp.outputs[0], ramp.inputs[0])
    e = ramp.color_ramp.elements
    e[0].position = 0.42; e[0].color = L.lin("#8FC46A") + (1,)
    e[1].position = 0.5; e[1].color = L.lin("#F4FAFF") + (1,)
    z = ramp.color_ramp.elements.new(0.85); z.color = L.lin("#6FB4FF") + (1,)
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])

def text_png(name):
    return os.path.join(L.REPO, "team", "requirements", "m8-look", "renders", "labels", name + ".png")

def outdir():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return os.path.abspath(a[0]) if a else os.path.join(L.REPO, "team", "requirements", "m8-look", "renders")
