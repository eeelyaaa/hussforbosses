"""M5-B-1 renders. Headless:
  blender -b --factory-startup --python tools/blender/render_m5.py -- [portrait|sheet|all]
portrait: assets-src/renders/z1_t0.png (256) and z1_t0@2x.png (512), the boss-portrait framing of render_portraits.py
          (ortho, az 24, el 10, bbox + 10% margin, transparent). Also arrow.png / arrow@2x.png.
sheet:    assets-src/renders/m5_models_sheet.png: bag boss front / 3-4 beside Chomp Frog (same scale), bag side, arrow front / 3-4.
Never exports FBX. Chomp Frog is drawn with flat per-role materials (boss atlas never touched)."""
import bpy, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B, build_m5 as M, render_boss as R
from mathutils import Vector
RENDERS = os.path.join(B.REPO, "assets-src", "renders")

def flat_model(cid, offset=(0, 0, 0), prefix=None):
    data = B.load(os.path.join(B.HERE, "bosses", cid + ".json"))
    vox = B.voxelize(data); fs = B.faces(vox); pal = data["palette"]; objs = []
    for r in pal:
        gf = [(g, r_, di, c, None) for g, r_, di, c in fs if r_ == r]
        if not gf: continue
        ob = B.build_mesh((prefix or cid) + "_" + r, gf, data["cube"]); ob.data.materials.append(B.material_flat("f_" + r, pal[r])); ob.location = offset; objs.append(ob)
    return objs

def atlas_model(cid, offset=(0, 0, 0)):
    rep, objs = M.run(cid, False, clear=False)
    for o in objs: o.location = offset
    return objs

def ortho_cam(objs, az_deg=24, el_deg=10, margin=1.10):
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

def portrait(cid, outname, px, suffix):
    B.clear_scene(); R.setup_render(px, px)
    sc = bpy.context.scene; sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"; sc.render.filter_size = 1.0
    objs = atlas_model(cid)
    bpy.data.objects.remove(bpy.data.objects["Plane"])
    bpy.data.objects["sun"].data.energy = 3.6
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.3
    ortho_cam(objs, 24 if cid != "arrow" else 28, 10 if cid != "arrow" else 12)
    R.render(os.path.join(RENDERS, outname + suffix + ".png"))

def panel(models, az, el, path, w=560, h=520, target=(0, 0, 2.0), dist=17, lens=60):
    B.clear_scene(); R.setup_render(w, h)
    for cid, kind, off in models:
        (atlas_model if kind == "atlas" else flat_model)(cid, off)
    R.camera(az, el, dist, target, lens=lens)
    R.render(path)

def sheet():
    import numpy as np
    tmp = os.path.join(B.REPO, "assets-src", "renders", "_m5_tmp"); os.makedirs(tmp, exist_ok=True)
    bag = ("z1_t0", "atlas"); frog = ("z1_t1", "flat")
    P = []
    p = os.path.join(tmp, "a.png"); panel([bag + ((-2.4, 0, 0),), frog + ((3.2, 0, 0),)], 0, 8, p, dist=19, target=(0.4, 0, 2.0)); P.append(p)
    p = os.path.join(tmp, "b.png"); panel([bag + ((-2.4, 0, 0),), frog + ((3.2, 0, 0),)], 28, 14, p, dist=19, target=(0.4, 0, 2.0)); P.append(p)
    p = os.path.join(tmp, "c.png"); panel([bag + ((0, 0, 0),)], 90, 6, p, dist=15, target=(0, 0, 2.0)); P.append(p)
    p = os.path.join(tmp, "d.png"); panel([("arrow", "atlas", (0, 0, 0.3)), bag + ((-4, 0, 0),)], 0, 8, p, dist=19, target=(-1.2, 0, 2.4)); P.append(p)
    p = os.path.join(tmp, "e.png"); panel([("arrow", "atlas", (0, 0, 0.3))], 28, 14, p, dist=13, target=(0, 0, 3.0)); P.append(p)
    B.clear_scene()
    ims = []
    for q in P:
        im = bpy.data.images.load(q); ims.append(np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4))
    row = lambda xs: np.concatenate([np.concatenate([x, np.ones((x.shape[0], 8, 4), dtype=np.float32)], axis=1) for x in xs], axis=1)
    r1 = row(ims[:3]); r2 = row(ims[3:]); W = r1.shape[1]
    r2 = np.concatenate([r2, np.ones((r2.shape[0], W - r2.shape[1], 4), dtype=np.float32)], axis=1)
    C = np.concatenate([r2, np.ones((8, W, 4), dtype=np.float32), r1], axis=0)  # rows are bottom-up: r1 ends on top
    out = bpy.data.images.new("sheet", C.shape[1], C.shape[0]); out.pixels = C.ravel()
    out.filepath_raw = os.path.join(RENDERS, "m5_models_sheet.png"); out.file_format = "PNG"; out.save()
    for q in P: os.remove(q)
    os.rmdir(tmp)

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["all"]
    if argv[0] in ("portrait", "all"):
        for cid, name in (("z1_t0", "z1_t0"), ("arrow", "arrow")):
            portrait(cid, name, 256, ""); portrait(cid, name, 512, "@2x")
    if argv[0] in ("sheet", "all"): sheet()
