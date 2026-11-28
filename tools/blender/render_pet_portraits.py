"""M3-F9-2 pet portraits, same framing as render_portraits.py (ortho, az 24, el 10, bbox + 10% margin, transparent,
256 and 512). Headless:
  blender -b --factory-startup --python tools/blender/render_pet_portraits.py -- OUTDIR [pet_id ...]
Writes <id>_portrait.png and <id>_portrait@2x.png. Hamster door opened 35 deg about its hinge (shows the green).
Never exports FBX; writes the pet atlas only (same pixels)."""
import bpy, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B, build_pet as P, render_boss as R
from mathutils import Matrix, Vector

def one(pid, outdir, px, suffix):
    B.clear_scene(); R.setup_render(px, px)
    sc = bpy.context.scene; sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"; sc.render.filter_size = 1.0
    data = P.load_pet(pid)
    rep, objs = P.build_pet(data, export=False)
    names = {o.name: o for o in objs}
    bpy.data.objects.remove(bpy.data.objects["Plane"])
    bpy.data.objects["sun"].data.energy = 3.6
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.3
    if pid == "pet_vault" and "Sig" in names:
        o = names["Sig"]; p = Vector([c * data["cube"] for c in data["groups"]["Sig"]["pivot"]])
        o.matrix_world = Matrix.Translation(p) @ Matrix.Rotation(math.radians(35), 4, "Z") @ Matrix.Translation(-p) @ o.matrix_world
    az, el = math.radians(24), math.radians(10)
    d = Vector((-math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    right = d.cross(Vector((0, 0, 1))).normalized(); up = right.cross(d).normalized()
    pts = [o.matrix_world @ Vector(c) for o in names.values() for c in o.bound_box]
    xs = [p.dot(right) for p in pts]; ys = [p.dot(up) for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    span = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.10
    tgt = right * cx + up * cy + d * (sum(p.dot(d) for p in pts) / len(pts))
    cam = bpy.data.cameras.new("oc"); cam.type = "ORTHO"; cam.ortho_scale = span
    co = bpy.data.objects.new("oc", cam); sc.collection.objects.link(co)
    co.location = tgt + d * 100; co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); sc.camera = co
    R.render(os.path.join(outdir, "%s_portrait%s.png" % (pid, suffix)))

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    outdir = argv[0]; os.makedirs(outdir, exist_ok=True)
    for pid in (argv[1:] or P.IDS):
        one(pid, outdir, 256, ""); one(pid, outdir, 512, "@2x")
