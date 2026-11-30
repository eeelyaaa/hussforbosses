"""Re-imports every batch C FBX and checks it numerically:
  blender -b --factory-startup --python tools/blender/verify_m6c.py
Per creature: mesh names vs the spec's group list (and the Neon pieces), triangles (main + neon) vs the cap, height and width in
studs (Roblox axes), model origin (feet middle at x 0, z 0 min, front = Blender -y), each group's pivot inside its mesh box
(within 3 cubes), loose pieces per mesh, and whether the untextured Neon pieces carry no UVs.
Writes assets-src/models/m6/c/verify.json and prints one line per creature."""
import bpy, os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_m6c as M
from mathutils import Vector

EXPECT = {"z5_t1": ["Body", "Head", "FistL", "FistR", "TailA", "TailB"],
          "z5_t2": ["Body", "Head", "Sig", "WingL", "WingR", "FistL", "FistR"],
          "z5_t3": ["Body", "Sig", "Head", "FistL", "FistR", "LegL", "LegR"],
          "z5_t4": ["Body", "Head", "FistL", "FistR"],
          "z5_t6": ["Body", "Upper", "Head", "FistL", "FistR"],
          "z6_t1": ["Body", "Head", "Sig", "FistL", "FistR"],
          "z6_t2": ["Legs", "Body", "Head", "Sig", "FistL", "FistR"],
          "z6_t3": ["Body", "Head", "FistL", "FistR", "TailA", "TailB"],
          "z6_t4": ["Body", "Upper", "Head", "FistL", "FistR"],
          "z6_t5": ["Body", "LegL", "LegR", "Head", "Sig", "FistL", "FistR"]}
NEONX = {"z5_t1": ["Body_Neon1", "Body_Neon2", "Body_Neon3", "TailB_Neon1", "TailB_Neon2"], "z5_t2": ["Body_Neon"],
         "z5_t3": ["Body_Neon"], "z5_t4": ["Body_Neon", "Head_Neon", "FistL_Neon", "FistR_Neon"],
         "z5_t6": ["Body_Neon", "Head_Neon", "FistL_Neon", "FistR_Neon"], "z6_t1": ["Sig_Neon"], "z6_t2": ["Head_Neon"],
         "z6_t3": ["Body_Neon", "TailA_Neon", "TailB_Neon"], "z6_t4": ["Upper_Neon"], "z6_t5": ["Body_Neon", "Head_Neon"]}
UNTEX = {"z5_t1": ["Body_Neon1", "Body_Neon2", "Body_Neon3", "TailB_Neon1", "TailB_Neon2"]}


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def box(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    return [min(p[i] for p in pts) for i in range(3)], [max(p[i] for p in pts) for i in range(3)]


res = {}
for cid in M.IDS:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main = load(os.path.join(M.OUT, cid + "_atlas.fbx"))
    nfile = os.path.join(M.OUT, cid + "_neon.fbx")
    neon = load(nfile) if os.path.exists(nfile) else []
    tri = lambda os_: sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in os_)
    nm = lambda o: o.name.split(".")[0]
    names = sorted(nm(o) for o in main); nnames = sorted(nm(o) for o in neon)
    lo, hi = box(main + neon)
    data = M.load(cid)
    cube = data["cube"]
    bad = []
    for g, v in data["groups"].items():
        ob = [o for o in main if nm(o) == g]
        if not ob:
            bad.append(g + ":missing"); continue
        l, h = box(ob)
        p = [c * cube for c in v["pivot"]]
        slack = 3 * cube
        if any(p[i] < l[i] - slack or p[i] > h[i] + slack for i in range(3)):
            bad.append("%s:pivot outside box by >3 cubes" % g)
    untex_ok = all((not o.data.uv_layers) for o in neon if nm(o) in UNTEX.get(cid, [])) and \
        all(o.data.uv_layers for o in neon if nm(o) not in UNTEX.get(cid, []))
    r = {"names_ok": names == sorted(EXPECT[cid]), "names": names, "neon_names": nnames, "neon_ok": nnames == sorted(NEONX.get(cid, [])),
         "untextured_neon_ok": untex_ok,
         "tris_main": tri(main), "tris_neon": tri(neon), "tris": tri(main) + tri(neon), "cap": M.CAP[cid], "target": M.TARGET[cid],
         "under_cap": tri(main) + tri(neon) <= M.CAP[cid],
         "height_studs": round(hi[2] - lo[2], 2), "tier_H": M.TIERH[cid],
         "width_x_studs": round(hi[0] - lo[0], 2), "depth_y_studs": round(hi[1] - lo[1], 2),
         "feet_z_min": round(lo[2], 3), "centre_x": round((lo[0] + hi[0]) / 2, 3), "front_y_min": round(lo[1], 2), "back_y_max": round(hi[1], 2),
         "loose_pieces": {nm(o): M.components(o) for o in main if M.components(o) > 1},
         "pivot_problems": bad}
    res[cid] = r
    print("VERIFY", cid, json.dumps(r))
json.dump(res, open(os.path.join(M.OUT, "verify.json"), "w"), indent=1)
