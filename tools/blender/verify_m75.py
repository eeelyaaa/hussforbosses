"""M7.5 wave 0: re-imports every Zone 7 / Rascal Ringtail FBX, checks it numerically and renders the check pictures. Headless:
  D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/verify_m75.py -- [id ...] [--no-render]
Per creature (from the FBX files, not the builder's objects):
  names     mesh names == the groups.json meshes (and the <Group>_Neon pieces); every group in the spec has a mesh
  tris      triangles (main + neon) == groups.json, and under the hard cap
  pivots    groups.json pivots == the spec's cube pivots x cube; each pivot inside its group's mesh box (3 cubes slack)
  ground    lowest vertex of the model at z 0 (|z| < 0.001), nothing below; the groups that touch the ground listed
  clean     no loose vertices or edges, no duplicate vertices, no duplicate or zero-area faces, one material per mesh
  uvs       every UV inside 0..1; each face's four UVs inside ONE 32 px cell of m75-atlas.png, and that cell is one of the
            creature's palette cells (no stray cell, no sampling across a cell edge)
  origin    model centred on x (feet middle), front = Blender -y
Writes assets-src/models/m7/m75_verify.json. Renders (unless --no-render), with the FBX meshes and the atlas PNG on disk,
into team/verification/m75-creature-models/renders/: <id>_front.png (the concept front camera) and <id>_34.png (three-quarter,
the concept hero angle), and lineup.png (all eleven at true size with an avatar, the concept lineup camera)."""
import bpy, os, sys, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_m75 as M
import build_boss as B
from mathutils import Vector

sys.path.insert(0, os.path.join(B.HERE, "concepts_m7"))
import lib as L

VER = os.path.join(B.REPO, "team", "verification", "m75-creature-models")
REND = os.path.join(VER, "renders")
GROUND = "#CDBF7E"
EPS = 1e-3


def load_fbx(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def nm(o):
    return o.name.split(".")[0]


def wverts(o):
    mw = o.matrix_world
    return [mw @ v.co for v in o.data.vertices]


def box(objs):
    pts = [p for o in objs for p in wverts(o)]
    return [min(p[i] for p in pts) for i in range(3)], [max(p[i] for p in pts) for i in range(3)]


def tri(objs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)


def clean(o):
    me = o.data
    used = set(v for p in me.polygons for v in p.vertices)
    fedges = set(e for p in me.polygons for e in p.edge_keys)
    co = [tuple(round(c, 5) for c in p) for p in wverts(o)]
    dupv = len(co) - len(set(co))
    fk = [tuple(sorted(co[v] for v in p.vertices)) for p in me.polygons]
    return {"loose_verts": len(me.vertices) - len(used), "loose_edges": sum(1 for e in me.edges if e.key not in fedges),
            "dup_verts": dupv, "dup_faces": len(fk) - len(set(fk)), "zero_area_faces": sum(1 for p in me.polygons if p.area < 1e-8),
            "materials": len(me.materials), "pieces": M.components(o)}


def uv_check(o, allowed):
    me = o.data
    if not me.uv_layers:
        return {"has_uv": False}
    uv = me.uv_layers[0].data
    n = B.ATLAS // B.CELL
    out_range, cross, stray = 0, 0, set()
    for p in me.polygons:
        cells = set()
        for li in p.loop_indices:
            u, v = uv[li].uv
            if not (-1e-6 <= u <= 1 + 1e-6 and -1e-6 <= v <= 1 + 1e-6):
                out_range += 1
            col = int(math.floor(u * B.ATLAS / B.CELL)); row = int(math.floor((1 - v) * B.ATLAS / B.CELL))
            cells.add(row * n + col)
        if len(cells) != 1:
            cross += 1
        c = next(iter(cells))
        if c not in allowed:
            stray.add(c)
    return {"has_uv": True, "uv_out_of_range": out_range, "faces_across_cells": cross, "stray_cells": sorted(stray)}


def check(cid, reg):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rep = json.load(open(os.path.join(M.OUT, cid + ".groups.json")))
    data = M.load(cid); cube = data["cube"]
    main = load_fbx(os.path.join(M.OUT, cid + "_atlas.fbx"))
    nf = os.path.join(M.OUT, cid + "_neon.fbx")
    neon = load_fbx(nf) if os.path.exists(nf) else []
    names = sorted(nm(o) for o in main); nnames = sorted(nm(o) for o in neon)
    want = sorted(m[0] for m in rep["meshes"]); nwant = sorted(m[0] for m in rep["neon_meshes"])
    spec_groups = sorted(data["groups"])
    problems = []
    if names != want: problems.append("mesh names %s != json %s" % (names, want))
    if nnames != nwant: problems.append("neon names %s != json %s" % (nnames, nwant))
    if sorted(set(names)) != spec_groups: problems.append("groups with a mesh %s != spec groups %s" % (names, spec_groups))
    if sorted(rep["groups"]) != spec_groups: problems.append("json groups != spec groups")
    t = tri(main) + tri(neon)
    if t != rep["tris"]: problems.append("tris %d != json %d" % (t, rep["tris"]))
    if t > M.CAP[cid]: problems.append("tris %d over cap %d" % (t, M.CAP[cid]))
    per = {nm(o): tri([o]) for o in main + neon}
    for m in rep["meshes"] + rep["neon_meshes"]:
        if per.get(m[0]) != m[1]: problems.append("%s tris %s != json %s" % (m[0], per.get(m[0]), m[1]))
    # pivots
    piv = {}
    for g, v in data["groups"].items():
        p = [c * cube for c in v["pivot"]]
        js = rep["groups"][g]["pivot_studs_blender"]
        if any(abs(p[i] - js[i]) > 1e-3 for i in range(3)): problems.append("%s pivot json %s != spec %s" % (g, js, p))
        ob = [o for o in main + neon if nm(o).split("_")[0] == g]
        l, h = box(ob); sl = 3 * cube + EPS
        # Body's pivot is the model pivot (middle of the feet) by the pivot rule, so it may sit below a body that rides on legs
        inside = g == "Body" or all(l[i] - sl <= p[i] <= h[i] + sl for i in range(3))
        if not inside: problems.append("%s pivot outside its box by > 3 cubes" % g)
        piv[g] = {"pivot_studs_blender": [round(c, 3) for c in p], "inside_box": inside}
    # ground, origin
    lo, hi = box(main + neon)
    ground_groups = sorted(set(nm(o) for o in main + neon if min(p.z for p in wverts(o)) < EPS))
    if abs(lo[2]) > EPS: problems.append("lowest vertex z %.4f (want 0)" % lo[2])
    bl, bh = box([o for o in main if nm(o) == "Body"])   # the body is centred; a tail curled to one side (the panda) is not
    if abs((bl[0] + bh[0]) / 2) > cube * 0.51: problems.append("Body not centred on x")
    # clean + uvs
    allowed = set(rep["palette_cells"].values())
    cl = {nm(o): clean(o) for o in main + neon}
    uvs = {nm(o): uv_check(o, allowed) for o in main + neon}
    for k, c in cl.items():
        for f in ("loose_verts", "loose_edges", "dup_verts", "dup_faces", "zero_area_faces"):
            if c[f]: problems.append("%s %s=%d" % (k, f, c[f]))
        if c["materials"] != 1: problems.append("%s has %d materials" % (k, c["materials"]))
        if c["pieces"] > 1 and not k.endswith("_Neon"):   # Neon pieces are separate spots (spikes, tips) by design
            problems.append("%s in %d loose pieces" % (k, c["pieces"]))
    for k, u in uvs.items():
        if not u["has_uv"]: problems.append("%s has no UVs" % k)
        elif u["uv_out_of_range"] or u["faces_across_cells"] or u["stray_cells"]: problems.append("%s uv %s" % (k, u))
    r = {"id": cid, "name": M.NAMES[cid], "ok": not problems, "problems": problems,
         "meshes": names, "neon_meshes": nnames, "tris": t, "tris_main": tri(main), "tris_neon": tri(neon),
         "target": M.TARGET[cid], "cap": M.CAP[cid], "body_type": M.BODY[cid], "H": M.TIERH[cid],
         "height_studs": round(hi[2] - lo[2], 3), "width_x": round(hi[0] - lo[0], 3), "depth_y": round(hi[1] - lo[1], 3),
         "lowest_z": round(lo[2], 4), "centre_x": round((lo[0] + hi[0]) / 2, 3), "front_y": round(lo[1], 3), "back_y": round(hi[1], 3),
         "ground_groups": ground_groups, "pivots": piv, "clean": cl, "uvs": uvs}
    return r, main, neon


# ---- renders ------------------------------------------------------------------------------------------------------
def atlas_mat(emit=False):
    im = bpy.data.images.load(M.ATLAS_PNG, check_existing=True)
    m = bpy.data.materials.new("chk_atlas" + ("_neon" if emit else ""))
    m.use_nodes = True; nt = m.node_tree
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = im; tx.interpolation = "Closest"
    bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = 1.0
    nt.links.new(tx.outputs["Color"], bs.inputs["Base Color"])
    if emit:
        nt.links.new(tx.outputs["Color"], bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = 2.2
    return m


def dress(main, neon, loc=(0, 0, 0), rotz=0.0):
    ma, mn = atlas_mat(), atlas_mat(True)
    for o in main + neon:
        o.data.materials.clear(); o.data.materials.append(mn if o in neon else ma)
        o.matrix_world = (Matrix_T(loc) @ Matrix_R(rotz)) @ o.matrix_world


def Matrix_T(loc):
    from mathutils import Matrix
    return Matrix.Translation(Vector(loc))


def Matrix_R(deg):
    from mathutils import Matrix
    return Matrix.Rotation(math.radians(deg), 4, "Z")


def import_dressed(cid, loc=(0, 0, 0), rotz=0.0):
    main = load_fbx(os.path.join(M.OUT, cid + "_atlas.fbx"))
    nf = os.path.join(M.OUT, cid + "_neon.fbx")
    neon = load_fbx(nf) if os.path.exists(nf) else []
    dress(main, neon, loc, rotz)
    return main, neon


def renders(cid, r):
    stats = json.load(open(os.path.join(B.REPO, "team", "requirements", "m7-look", "creatures", "concept_%s_stats.json" % cid)))
    H = stats["height_studs"]; span = max(H, stats["depth_studs"], stats["width_studs"])
    # front: the concept's front camera exactly (transparent, az -20, el 6, ortho span*1.25+0.6)
    L.clear(); L.setup(900, 900, transparent=True)
    import_dressed(cid)
    L.camera((0, 0, H * 0.5), -20, 6, 100, lens=50, ortho=span * 1.25 + 0.6)
    L.render(os.path.join(REND, cid + "_front.png"))
    # three-quarter: the concept hero's angle (az 32, el 12), on the zone ground, with the avatar for scale
    L.clear(); L.setup(1000, 900)
    L.ground(80, GROUND)
    import_dressed(cid)
    L.avatar((span * 0.55 + 2.5, -2, 0))
    L.camera((span * 0.18, 0, H * 0.45), 32, 12, span * 2.3 + 9, lens=50)
    L.render(os.path.join(REND, cid + "_34.png"))
    # back three-quarter (tails, sails, plates; not on the concept sheet's two views but on its board)
    L.clear(); L.setup(900, 900, transparent=True)
    import_dressed(cid)
    L.camera((0, 0, H * 0.5), 145, 14, 100, lens=50, ortho=span * 1.25 + 0.6)
    L.render(os.path.join(REND, cid + "_back.png"))


def lineup(ids):
    L.clear(); L.setup(2400, 900)
    L.ground(220, GROUND, centre=(40, 10))
    L.avatar((-6, 0, 0))
    x = 0.0
    for cid in ids:
        st = json.load(open(os.path.join(B.REPO, "team", "requirements", "m7-look", "creatures", "concept_%s_stats.json" % cid)))
        w = max(st["width_studs"], 3.0)
        x += w / 2 + 1.5
        import_dressed(cid, loc=(x, 0, 0), rotz=-25)
        x += w / 2 + 1.5
    L.camera((x / 2 - 4, 0, 5), 18, 9, x * 1.45 + 12, lens=50)
    L.render(os.path.join(REND, "lineup.png"))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ids = [a for a in argv if not a.startswith("--")] or M.IDS
    reg = json.load(open(M.REG))
    vp = os.path.join(M.OUT, "m75_verify.json")
    res = json.load(open(vp)) if os.path.exists(vp) else {}
    for cid in ids:
        r, main, neon = check(cid, reg)
        res[cid] = r
        print("VERIFY %s ok=%s tris=%d/%d groups=%s neon=%s H=%s h=%.2f lowest=%.4f ground=%s problems=%s" % (
            cid, r["ok"], r["tris"], r["cap"], r["meshes"], r["neon_meshes"], r["H"], r["height_studs"], r["lowest_z"],
            r["ground_groups"], r["problems"]))
    json.dump(res, open(vp, "w"), indent=1)
    if "--no-render" not in argv:
        os.makedirs(REND, exist_ok=True)
        for cid in ids:
            renders(cid, res[cid])
        if set(ids) == set(M.IDS):
            lineup(M.IDS)
