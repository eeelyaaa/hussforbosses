"""Re-imports every batch B FBX and checks it numerically:
  blender -b --factory-startup --python tools/blender/verify_m6b.py
Per creature: mesh names vs the spec's group list, triangles (main + neon) vs the cap, height and width in studs (Roblox axes),
model origin (feet middle at x 0, y 0, z 0 min, front = Blender -y), each group's pivot inside its mesh box (within 3 cubes).
Writes assets-src/models/m6/b/verify.json and prints one line per creature."""
import bpy, os, sys, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_m6b as M
from mathutils import Vector

EXPECT = {"z3_t1": ["Body", "Head", "Sig", "FistL", "FistR"], "z3_t2": ["Body", "Head", "WingL", "WingR", "FistL", "FistR", "Sig"],
          "z3_t4": ["Legs", "Body", "Head", "Sig", "FistL", "FistR"], "z3_t5": ["Body", "Head", "Sig", "FistL", "FistR"],
          "z3_t6": ["Legs", "Body", "Head", "FistL", "FistR", "FistL2", "FistR2"], "z4_t1": ["Body", "Head", "Sig", "FistL", "FistR"],
          "z4_t2": ["Body", "Head", "Sig", "FistL", "FistR"], "z4_t3": ["Body", "Head", "FistL", "FistR", "TailA", "TailB"],
          "z4_t5": ["Body", "LegL", "LegR", "Head", "Sig", "FistL", "FistR"], "z4_t6": ["Body", "Head", "WingL", "WingR", "FistL", "FistR"]}
NEONX = {"z3_t5": ["Sig_Neon"], "z3_t6": ["Body_Neon", "FistL_Neon", "FistR_Neon"], "z4_t5": ["Sig_Neon"],
         "z4_t6": ["WingL_Neon1", "WingL_Neon2", "WingL_Neon3", "WingR_Neon1", "WingR_Neon2", "WingR_Neon3"]}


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
    names = sorted(o.name.split(".")[0] for o in main); nnames = sorted(o.name.split(".")[0] for o in neon)
    lo, hi = box(main + neon)
    data = M.load(cid)
    cube = data["cube"]
    bad = []
    for g, v in data["groups"].items():
        ob = [o for o in main if o.name.split(".")[0] == g]
        if not ob:
            bad.append(g + ":missing"); continue
        l, h = box(ob)
        p = [c * cube for c in v["pivot"]]
        slack = 3 * cube
        if any(p[i] < l[i] - slack or p[i] > h[i] + slack for i in range(3)):
            bad.append("%s:pivot outside box by >3 cubes" % g)
    r = {"names_ok": names == sorted(EXPECT[cid]), "names": names, "neon_names": nnames, "neon_ok": nnames == sorted(NEONX.get(cid, [])),
         "tris_main": tri(main), "tris_neon": tri(neon), "tris": tri(main) + tri(neon), "cap": M.CAP[cid], "target": M.TARGET[cid],
         "under_cap": tri(main) + tri(neon) <= M.CAP[cid],
         "height_studs": round(hi[2] - lo[2], 2), "tier_H": M.TIERH[cid],
         "width_x_studs": round(hi[0] - lo[0], 2), "depth_y_studs": round(hi[1] - lo[1], 2),
         "feet_z_min": round(lo[2], 3), "centre_x": round((lo[0] + hi[0]) / 2, 3), "front_y_min": round(lo[1], 2), "back_y_max": round(hi[1], 2),
         "pivot_problems": bad}
    res[cid] = r
    print("VERIFY", cid, json.dumps(r))
json.dump(res, open(os.path.join(M.OUT, "verify.json"), "w"), indent=1)
