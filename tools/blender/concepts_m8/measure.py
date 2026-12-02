"""M8 look: footprint of every boss model per stud of height (pure voxelize, no export). blender -b --factory-startup --python measure.py"""
import sys, os, glob, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "concepts_m7"))
import lib as L
res = {}
for p in sorted(glob.glob(os.path.join(L.REPO, "tools", "blender", "bosses", "z*_t*.json"))):
    d = L.load(p); vox = L.B.voxelize(d)
    xs = [k[0] for k in vox]; ys = [k[1] for k in vox]; zs = [k[2] for k in vox]
    w, dp, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1, max(zs) - min(zs) + 1
    res[os.path.basename(p)[:-5]] = (round(w / h, 3), round(dp / h, 3), h)
json.dump(res, open(os.path.join(HERE, "footprints.json"), "w"), indent=1)
print("DONE", len(res))
