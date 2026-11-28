"""M3-39 portraits of the built bosses for the UI wells. Headless:
  blender -b --factory-startup --python tools/blender/render_portraits.py -- OUTDIR [id ...]
One angle (az 24, el 10, as the sheet), transparent background, no ground, bbox framed with a fixed margin,
square. Writes <id>_portrait.png (256) and <id>_portrait@2x.png (512). Never exports FBX; models unchanged."""
import bpy, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boss as B
import render_boss as R
import render_six as S
from mathutils import Vector

def one(cid, outdir, px, suffix):
    B.clear_scene()
    R.setup_render(px, px)
    sc = bpy.context.scene
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filter_size = 1.0
    data, rep, names = S.build(cid)
    bpy.data.objects.remove(bpy.data.objects["Plane"])
    sun = bpy.data.objects["sun"]; sun.data.energy = 3.6
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.3
    # frame: world-space bbox of all meshes seen from the camera direction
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
    co.location = tgt + d * 100
    co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    R.render(os.path.join(outdir, "%s_portrait%s.png" % (cid, suffix)))

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    outdir = argv[0]; os.makedirs(outdir, exist_ok=True)
    for cid in (argv[1:] or S.ORDER):
        one(cid, outdir, 256, ""); one(cid, outdir, 512, "@2x")
