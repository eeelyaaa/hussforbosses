"""M7 look boards (art-director, W0-ART, 2026-12-02): shared helpers for concept renders. Concept only: nothing here
exports a model, writes the boss atlas or touches atlas_cells.json (build_boss.build_all is never called; only its pure
voxelize/faces functions are used). Headless:
  blender -b --factory-startup --python tools/blender/concepts_m7/<script>.py -- <outdir>
1 Blender unit = 1 stud; front of a creature = Blender -y; z up."""
import bpy, sys, os, math, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_boss as B
from mathutils import Vector

REPO = B.REPO
STUD_OVERLAY = os.path.join(REPO, "team", "pack", "style", "stud-ui-overlay-64.png")
_mats = {}

def lin(hexc):
    return tuple(B.srgb_to_lin(c) for c in B.hex_rgb(hexc))

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()

def setup(w, h, sky="#8CC8FF", transparent=False, sun_energy=3.2, sun_rot=(50, 10, -35), world_strength=0.95):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.film_transparent = transparent
    sc.view_settings.view_transform = "Standard"
    wd = bpy.data.worlds.new("w"); wd.use_nodes = True
    bg = wd.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = lin(sky) + (1,)
    bg.inputs["Strength"].default_value = world_strength
    sc.world = wd
    sun = bpy.data.lights.new("sun", "SUN"); sun.energy = sun_energy; sun.angle = math.radians(12)
    so = bpy.data.objects.new("sun", sun); sc.collection.objects.link(so)
    so.rotation_euler = tuple(math.radians(a) for a in sun_rot)
    try:
        sc.eevee.use_shadows = True
    except Exception:
        pass

def camera(target, az_deg, elev_deg, dist, lens=50, ortho=None):
    cam = bpy.data.cameras.new("cam"); cam.lens = lens
    if ortho:
        cam.type = "ORTHO"; cam.ortho_scale = ortho
    cam.clip_end = 5000
    co = bpy.data.objects.new("cam", cam); bpy.context.scene.collection.objects.link(co)
    az, el = math.radians(az_deg), math.radians(elev_deg)
    pos = Vector((-math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * dist + Vector(target)
    co.location = pos
    co.rotation_euler = (Vector(target) - pos).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = co
    return co

def render(path):
    path = os.path.abspath(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("WROTE", path)

# ---- materials --------------------------------------------------------------------------------------------------
def _edge_image(hexc):
    """16 px cell, one flat colour with a 1 px edge 12% darker: the boss-atlas look (cube edges read)."""
    key = "img" + hexc
    if key in _mats: return _mats[key]
    n = 16
    im = bpy.data.images.new(key, n, n, alpha=False)
    r, g, b = B.hex_rgb(hexc)
    e = (r * 0.82, g * 0.82, b * 0.82)
    px = []
    for y in range(n):
        for x in range(n):
            c = e if (x == 0 or y == 0 or x == n - 1 or y == n - 1) else (r, g, b)
            px += [c[0], c[1], c[2], 1.0]
    im.pixels.foreach_set(px)
    im.update(); im.pack()
    im.colorspace_settings.name = "sRGB"
    _mats[key] = im
    return im

def mat_cube(hexc, glow=False, flat_black=False):
    key = ("cube", hexc, glow, flat_black)
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new("c" + hexc + ("g" if glow else ""))
    m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 1.0
    if flat_black:
        bsdf.inputs["Base Color"].default_value = (0, 0, 0, 1)
        bsdf.inputs["Specular IOR Level"].default_value = 0.0
    else:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = _edge_image(hexc); t.interpolation = "Closest"
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
        if glow:
            nt.links.new(t.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 2.2
    _mats[key] = m
    return m

def mat_stud(hexc, neon=False, alpha=1.0):
    """Flat colour with the UI stud overlay tiled once per stud (UVs are in studs)."""
    key = ("stud", hexc, neon, alpha)
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new("s" + hexc)
    m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.85
    col = lin(hexc) + (1,)
    if neon:
        bsdf.inputs["Base Color"].default_value = col
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = 1.1
    else:
        img = bpy.data.images.load(STUD_OVERLAY, check_existing=True)
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; t.interpolation = "Linear"
        mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MIX"
        mix.inputs["A"].default_value = col
        nt.links.new(t.outputs["Alpha"], mix.inputs["Factor"])
        nt.links.new(t.outputs["Color"], mix.inputs["B"])
        nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    if alpha < 1:
        bsdf.inputs["Alpha"].default_value = alpha
        try: m.surface_render_method = "BLENDED"
        except Exception: pass
    _mats[key] = m
    return m

def mat_smooth(hexc, neon=False, alpha=1.0, emit=2.5):
    key = ("sm", hexc, neon, alpha, emit)
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new("m" + hexc); m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = lin(hexc) + (1,)
    bsdf.inputs["Roughness"].default_value = 0.9
    if neon:
        bsdf.inputs["Emission Color"].default_value = lin(hexc) + (1,)
        bsdf.inputs["Emission Strength"].default_value = emit
    if alpha < 1:
        bsdf.inputs["Alpha"].default_value = alpha
        try: m.surface_render_method = "BLENDED"
        except Exception: pass
    _mats[key] = m
    return m

def mat_image(path, unlit=True):
    key = ("img", path)
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new(os.path.basename(path)); m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type != "OUTPUT_MATERIAL": nt.nodes.remove(n)
    out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(path); t.interpolation = "Linear"
    em = nt.nodes.new("ShaderNodeEmission"); tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(t.outputs["Color"], em.inputs["Color"])
    nt.links.new(t.outputs["Alpha"], mix.inputs["Fac"])
    nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    try: m.surface_render_method = "BLENDED"
    except Exception: pass
    _mats[key] = m
    return m

# ---- geometry ---------------------------------------------------------------------------------------------------
def _link(name, me):
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob

def box(name, size, centre, mat, rotz=0.0):
    """An axis-aligned box (studs). UVs per face in studs, so a stud material tiles one stud per stud."""
    sx, sy, sz = size
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    v = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz), (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); me.update()
    uv = me.uv_layers.new()
    for poly in me.polygons:
        n = poly.normal
        ax = 0 if abs(n.x) > 0.5 else (1 if abs(n.y) > 0.5 else 2)
        a, b = [i for i in range(3) if i != ax]
        for li in poly.loop_indices:
            p = v[me.loops[li].vertex_index]
            uv.data[li].uv = (p[a] + size[a] / 2, p[b] + size[b] / 2)
    me.materials.append(mat)
    ob = _link(name, me); ob.location = centre; ob.rotation_euler = (0, 0, math.radians(rotz))
    return ob

def plane_image(name, path, centre, width, height, face_dir=(0, -1, 0), tilt=0.0):
    """A world-sized plate (a SurfaceGui/BillboardGui sized in studs): it shrinks with distance like the world."""
    me = bpy.data.meshes.new(name)
    w, h = width / 2, height / 2
    me.from_pydata([(-w, 0, -h), (w, 0, -h), (w, 0, h), (-w, 0, h)], [], [(0, 1, 2, 3)]); me.update()
    uv = me.uv_layers.new()
    for li, c in zip(range(4), [(0, 0), (1, 0), (1, 1), (0, 1)]): uv.data[li].uv = c
    me.materials.append(mat_image(path))
    ob = _link(name, me); ob.location = centre
    d = Vector(face_dir).normalized()
    ob.rotation_euler = (math.radians(tilt), 0, math.atan2(d.x, -d.y))
    return ob

def voxels(data, name, loc=(0, 0, 0), height=None, rotz=0.0, silhouette=False, glow_keys=None, hide_groups=()):
    """Builds a creature from build_boss JSON data (pure voxelize, no atlas). height: scale so the model is this many
    studs tall. glow_keys: palette keys drawn Neon. Returns (object, height in studs)."""
    vox = B.voxelize(data)
    if hide_groups:
        vox = {k: v for k, v in vox.items() if v[0] not in hide_groups}
    fs = B.faces(vox, keep_seams=False)
    pal = data["palette"]; glow = set(glow_keys if glow_keys is not None else data.get("glow", data.get("neon", [])))
    zs = [k[2] for k in vox]; z0, z1 = min(zs), max(zs) + 1
    cube = data["cube"]
    s = cube if height is None else height / (z1 - z0)
    verts, vmap, polys, pmat = [], {}, [], []
    roles = sorted(set(r for _, r, _, _ in fs)); ridx = {r: i for i, r in enumerate(roles)}
    def vid(p):
        if p not in vmap: vmap[p] = len(verts); verts.append(p)
        return vmap[p]
    for g, role, di, (x, y, z) in fs:
        polys.append([vid((x + dx, y + dy, z + dz - z0)) for dx, dy, dz in B.DIRS[di][1]]); pmat.append(ridx[role])
    me = bpy.data.meshes.new(name)
    me.from_pydata([(a * s, b * s, c * s) for a, b, c in verts], [], polys); me.update()
    uv = me.uv_layers.new()
    for poly in me.polygons:
        for k, li in enumerate(poly.loop_indices): uv.data[li].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][k]
    for r in roles:
        if silhouette:
            me.materials.append(mat_cube("#FFFFFF", glow=True) if r in glow else mat_cube("#000000", flat_black=True))
        else:
            me.materials.append(mat_cube(pal[r], glow=r in glow))
    for poly, mi in zip(me.polygons, pmat): poly.material_index = mi
    ob = _link(name, me); ob.location = loc; ob.rotation_euler = (0, 0, math.radians(rotz))
    return ob, (z1 - z0) * s

def avatar(loc, rotz=0.0):
    """An R15-sized block avatar (about 5.2 studs) for scale."""
    x, y, z = loc; parts = []
    def bx(n, size, c, hexc): parts.append(box(n, size, (x + c[0], y + c[1], z + c[2]), mat_smooth(hexc)))
    bx("legs", (1.6, 1.0, 2.0), (0, 0, 1.0), "#2B4DA0")
    bx("torso", (2.0, 1.0, 2.0), (0, 0, 3.0), "#4B97D8")
    bx("head", (1.2, 1.2, 1.2), (0, 0, 4.6), "#F5CD30")
    bx("armL", (1.0, 1.0, 2.0), (-1.5, 0, 3.0), "#F5CD30"); bx("armR", (1.0, 1.0, 2.0), (1.5, 0, 3.0), "#F5CD30")
    return parts

def ground(size, hexc, z=0.0, centre=(0, 0)):
    return box("ground", (size, size, 1), (centre[0], centre[1], z - 0.5), mat_stud(hexc))

def load(path):
    return json.load(open(path))

def boss(id_):
    return load(os.path.join(REPO, "tools", "blender", "bosses", id_ + ".json"))

def outdir():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return os.path.abspath(a[0]) if a else os.path.join(REPO, "team", "requirements", "m7-look")
