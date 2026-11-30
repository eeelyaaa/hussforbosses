"""M6-KIT-1b: the map decoration kit, redone round and smooth (direction A), headless Blender.
Run: D:/Games/steamapps/common/Blender/blender.exe -b --factory-startup --python tools/blender/kit_m6b.py [-- only=Name,Name] [-- noscenes]
Spec: team/requirements/m6-map-build-spec.md section 2 (names, boxes, pivots, tags unchanged) + TEAM CALL M6-KIT1b in decisions.md
(smooth shading, rounder silhouettes, about 12,000 triangles for one of each).  kit_m6.py (the first pass) is left as it was.
Pieces are modelled in ROBLOX space (X right, Y up, Z; a critter's front is -Z), fitted to the spec's box (1 unit = 1 stud,
origin = box centre), then stored in Blender as (-X, Z, Y) and exported with the M5 / KIT-1 FBX settings so they land at Roblox
(X, Y, Z).  One white material, no UVs, no vertex colour, no texture: colour comes from MeshPart.Color as the spec says.
Organic pieces are metaball clusters (overlapping spheres merged into ONE surface, no interior faces), cut flat where they
stand, decimated to a triangle target, then smooth shaded with hard edges only above a per-piece angle.
Writes assets-src/models/m6/kit_b/<Piece>.fbx + kit_report.json and assets-src/renders/m6/kit_b/*.png (pieces, sheets, scenes)."""
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets-src", "models", "m6", "kit_b")
REN = os.path.join(ROOT, "assets-src", "renders", "m6", "kit_b")
PI = math.pi
LIGHT = False   # kit_c: the three repeated pieces re-exported lighter (see kit_c_main at the end); kit_b output is unchanged
BLOB_A_C = 296; BLOB_B_C = 296
R2B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))   # Roblox (x, y, z) -> Blender (-x, z, y); det +1

# ---------------------------------------------------------------- raw mesh helpers (Roblox space)
class Mesh:
    def __init__(s): s.v = []; s.t = []
    def vert(s, p): s.v.append((float(p[0]), float(p[1]), float(p[2]))); return len(s.v) - 1
    def tri(s, a, b, c): s.t.append((a, b, c))
    def quad(s, a, b, c, d): s.tri(a, b, c); s.tri(a, c, d)
    def merge(s, o):
        off = len(s.v); s.v += o.v; s.t += [(a + off, b + off, c + off) for a, b, c in o.t]

def rv(r, y, a, cx=0.0, cz=0.0): return (cx + r * math.sin(a), y, cz + r * math.cos(a))

def lathe(profile, segs, scallop=0, phase=0.0, rng=None, jit=0.0):
    """profile: (r, y, amp); ring radius r * (1 + amp * sin(scallop * a + phase))."""
    m = Mesh(); rings = []
    for (r, y, amp) in profile:
        if r <= 1e-6: rings.append(m.vert((0, y, 0)))
        else:
            ring = []
            for i in range(segs):
                a = 2 * PI * i / segs
                rr = r * (1 + amp * math.sin(scallop * a + phase)) * (1 + (jit * (rng.random() - 0.5) if rng else 0))
                ring.append(m.vert(rv(rr, y, a)))
            rings.append(ring)
    for k in range(len(rings) - 1):
        A, B = rings[k], rings[k + 1]
        for i in range(segs):
            j = (i + 1) % segs
            if isinstance(A, int): m.tri(A, B[j], B[i])
            elif isinstance(B, int): m.tri(A[i], A[j], B)
            else: m.quad(A[i], A[j], B[j], B[i])
    return m

def sweep(path, rfun, segs, cap_start=False, cap_end=True):
    """rfun(i, k) -> radius of ring i, vertex k."""
    P = [Vector(p) for p in path]; n = len(P); T = []
    for i in range(n):
        t = (P[1] - P[0]) if i == 0 else ((P[-1] - P[-2]) if i == n - 1 else (P[i + 1] - P[i - 1]))
        T.append(t.normalized())
    ref = Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0))
    u = (ref - T[0] * ref.dot(T[0])).normalized()
    m = Mesh(); rings = []
    for i in range(n):
        if i > 0: u = (u - T[i] * u.dot(T[i])).normalized()
        v = T[i].cross(u); ring = []
        for k in range(segs):
            a = 2 * PI * k / segs
            ring.append(m.vert(P[i] + (u * math.cos(a) + v * math.sin(a)) * rfun(i, k)))
        rings.append(ring)
    for i in range(n - 1):
        A, B = rings[i], rings[i + 1]
        for k in range(segs):
            j = (k + 1) % segs
            m.quad(A[k], A[j], B[j], B[k])
    if cap_end:
        R = rings[-1]; c = m.vert(P[-1] + T[-1] * rfun(n - 1, 0) * 0.35)
        for k in range(segs): m.tri(R[k], R[(k + 1) % segs], c)
    if cap_start:
        R = rings[0]; c = m.vert(P[0] - T[0] * rfun(0, 0) * 0.35)
        for k in range(segs): m.tri(R[(k + 1) % segs], R[k], c)
    return m

def grid_sheet(G, thick=None):
    """G: rows x cols of points. One-sided sheet (thick None) or a closed shell offset along the sheet normal by -thick."""
    m = Mesh(); R = len(G); C = len(G[0])
    T = [[m.vert(p) for p in row] for row in G]
    for r in range(R - 1):
        for c in range(C - 1): m.quad(T[r][c], T[r][c + 1], T[r + 1][c + 1], T[r + 1][c])
    if thick is None: return m
    def nrm(r, c):
        a = Vector(G[min(r + 1, R - 1)][c]) - Vector(G[max(r - 1, 0)][c])
        b = Vector(G[r][min(c + 1, C - 1)]) - Vector(G[r][max(c - 1, 0)])
        n = b.cross(a)
        return n.normalized() if n.length > 1e-9 else Vector((0, 1, 0))
    B = [[m.vert(Vector(G[r][c]) - nrm(r, c) * thick) for c in range(C)] for r in range(R)]
    for r in range(R - 1):
        for c in range(C - 1): m.quad(B[r][c], B[r + 1][c], B[r + 1][c + 1], B[r][c + 1])
    for r in range(R - 1):
        m.quad(T[r][0], T[r + 1][0], B[r + 1][0], B[r][0]); m.quad(T[r][C - 1], B[r][C - 1], B[r + 1][C - 1], T[r + 1][C - 1])
    for c in range(C - 1):
        m.quad(T[0][c], B[0][c], B[0][c + 1], T[0][c + 1]); m.quad(T[R - 1][c], T[R - 1][c + 1], B[R - 1][c + 1], B[R - 1][c])
    return m

def voxel_bm(cells, cs):
    """Greedy-merged cube faces (the bosses' language). Coplanar merges leave T-junctions, which the check counts as
    boundary edges; a fully welded version cost 3 to 4 times the triangles (bird 920), so the critters stay greedy."""
    return mesh_bm(voxel_mesh(cells, cs))

def voxel_mesh(cells, cs=1.0):
    S = set(cells); m = Mesh(); cache = {}
    def weld(q):
        k = tuple(q)
        if k not in cache: cache[k] = m.vert([c * cs for c in q])
        return cache[k]
    for axis, sg in [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]:
        u, v = [(1, 2), (2, 0), (0, 1)][axis]
        sl = {}
        for c in S:
            n = list(c); n[axis] += sg
            if tuple(n) not in S: sl.setdefault(c[axis], set()).add((c[u], c[v]))
        for s, mask in sl.items():
            used = set()
            for (cu, cv) in sorted(mask):
                if (cu, cv) in used: continue
                lv = 1
                while (cu, cv + lv) in mask and (cu, cv + lv) not in used: lv += 1
                lu = 1
                while all(((cu + lu, cv + k) in mask and (cu + lu, cv + k) not in used) for k in range(lv)): lu += 1
                for a in range(lu):
                    for b in range(lv): used.add((cu + a, cv + b))
                plane = s + (1 if sg > 0 else 0)
                def pt(uu, vv):
                    q = [0, 0, 0]; q[axis] = plane; q[u] = uu; q[v] = vv
                    return weld(q)
                p00, p10, p11, p01 = pt(cu, cv), pt(cu + lu, cv), pt(cu + lu, cv + lv), pt(cu, cv + lv)
                if sg > 0: m.quad(p00, p10, p11, p01)
                else: m.quad(p00, p01, p11, p10)
    return m

def boxes_to_cells(boxes, minus=()):
    cells = set()
    for (x0, x1, y0, y1, z0, z1) in boxes:
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1): cells.add((x, y, z))
    for c in minus: cells.discard(c)
    return cells

def mirror_x(boxes, W):
    return boxes + [(W - b[1], W - b[0], b[2], b[3], b[4], b[5]) for b in boxes]

# ---------------------------------------------------------------- bmesh pipeline
def link(ob): bpy.context.scene.collection.objects.link(ob)

def mesh_bm(m):
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in m.v]
    for t in m.t:
        try: bm.faces.new([vs[i] for i in t])
        except ValueError: pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    return bm

_mbn = [0]
def meta(balls, res, thresh=0.6, stiff=2.0):
    """balls: (x, y, z, radius) in Roblox space; one metaball family -> one merged surface."""
    _mbn[0] += 1
    mb = bpy.data.metaballs.new("kmb%03d" % _mbn[0]); mb.resolution = res; mb.render_resolution = res; mb.threshold = thresh
    for b in balls:
        e = mb.elements.new(); e.co = (b[0], b[1], b[2]); e.radius = b[3]; e.stiffness = b[4] if len(b) > 4 else stiff
    ob = bpy.data.objects.new("KMB%03d" % _mbn[0], mb); link(ob)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob); bpy.data.metaballs.remove(mb)
    bm = bmesh.new(); bm.from_mesh(me); bpy.data.meshes.remove(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    comps = components(bm)
    if len(comps) > 1:
        comps.sort(key=len)
        bmesh.ops.delete(bm, geom=[f for c in comps[:-1] for f in c], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    return bm

def bounds(bm):
    xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]; zs = [v.co.z for v in bm.verts]
    return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))

def cut_bottom(bm, y, closed):
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, y, 0), plane_no=(0, 1, 0), clear_inner=True, dist=1e-4)
    if closed:
        edges = [e for e in bm.edges if e.is_boundary]
        bmesh.ops.holes_fill(bm, edges=edges, sides=0)

def decimate(bm, target):
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    n = len(bm.faces)
    if n <= target: return bm
    me = bpy.data.meshes.new("dtmp"); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("dtmp", me); link(ob)
    md = ob.modifiers.new("d", "DECIMATE"); md.decimate_type = "COLLAPSE"; md.ratio = target / n; md.use_collapse_triangulate = True
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
    out = bmesh.new(); out.from_mesh(me2); bpy.data.meshes.remove(me2)
    return out

def components(bm):
    bm.faces.ensure_lookup_table(); seen = set(); comps = []
    for f in bm.faces:
        if f.index in seen: continue
        stack = [f]; seen.add(f.index); comp = []
        while stack:
            g = stack.pop(); comp.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen: seen.add(h.index); stack.append(h)
        comps.append(comp)
    return comps

def fix_normals(bm, sheet_axis=None):
    bm.faces.index_update()
    for comp in components(bm):
        bmesh.ops.recalc_face_normals(bm, faces=comp)
        closed = all(not e.is_boundary for f in comp for e in f.edges)
        if not closed and sheet_axis is not None:
            ax = Vector(sheet_axis); s = sum(f.normal.dot(ax) * f.calc_area() for f in comp)
            if s < 0: bmesh.ops.reverse_faces(bm, faces=comp)

def fit(bm, box):
    lo, hi = bounds(bm)
    for v in bm.verts:
        v.co = Vector(tuple((v.co[i] - (lo[i] + hi[i]) / 2) * (box[i] / (hi[i] - lo[i])) for i in range(3)))

def finish(name, bm, box, target=None, cut=None, sharp=60, sheet_axis=None, snap_open=False, keep_largest=None, relax=0):
    """cut: (y, 'open'|'closed') in the builder's own units before fitting."""
    if keep_largest is None: keep_largest = target is not None
    if cut: cut_bottom(bm, cut[0], cut[1] == "closed")
    if target: bm = decimate(bm, target)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    if relax:   # kit_c: Laplacian relax after the decimator so the few triangles left read as round, not faceted (fit() restores the box)
        for _ in range(relax):
            bmesh.ops.smooth_vert(bm, verts=bm.verts[:], factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    if cut and snap_open:
        for v in bm.verts:
            if v.is_boundary: v.co.y = cut[0]
    if keep_largest:
        comps = components(bm)
        if len(comps) > 1:
            comps.sort(key=len)
            bmesh.ops.delete(bm, geom=[f for c in comps[:-1] for f in c], context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    if loose: bmesh.ops.delete(bm, geom=loose, context="VERTS")
    fix_normals(bm, sheet_axis)
    fit(bm, box)
    bm.transform(R2B)
    bm.normal_update()
    thr = math.radians(sharp)
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2:
            try: ang = e.calc_face_angle()
            except ValueError: ang = 0
            e.smooth = ang < thr
        else: e.smooth = False if len(e.link_faces) > 2 else True
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    mat = bpy.data.materials.get("Kit_White") or bpy.data.materials.new("Kit_White")
    mat.diffuse_color = (1, 1, 1, 1)
    me.materials.append(mat)
    return me

# ---------------------------------------------------------------- the 27 pieces (Roblox space; each returns finish(...))
def blob_a(nm, box, rng):
    balls = [(0, 2.3, 0, 3.1)]
    for i in range(7):
        a = 2 * PI * i / 7 + 0.3; r = 3.05 + 0.3 * rng.random()
        balls.append((r * math.sin(a), 1.75 + 0.6 * (i % 2), r * math.cos(a), 2.2 + 0.2 * rng.random()))
    for i in range(5):
        a = 2 * PI * i / 5 + 0.9; r = 1.85 + 0.2 * rng.random()
        balls.append((r * math.sin(a), 3.55 + 0.3 * (i % 2), r * math.cos(a), 2.15))
    balls.append((0.25, 4.35, -0.15, 2.15))
    bm = meta(balls, (0.2 if LIGHT else 0.1), thresh=0.6)
    lo, hi = bounds(bm)
    return finish(nm, bm, box, target=(BLOB_A_C if LIGHT else 680), cut=(lo[1] + 0.75, "closed"), sharp=(160 if LIGHT else 75), relax=(0 if LIGHT else 0))

def blob_b(nm, box, rng):
    balls = []
    for (cx, cz, h, s) in [(-3.0, 0.4, 2.3, 0.92), (0.0, -0.3, 2.8, 1.08), (3.0, 0.5, 2.2, 0.88)]:
        balls.append((cx, h, cz, 2.7 * s))
        for i in range(5):
            a = 2 * PI * i / 5 + cx
            balls.append((cx + 1.7 * s * math.sin(a), h - 0.45 * s + 0.35 * (i % 2), cz + 1.7 * s * math.cos(a), 2.0 * s))
        balls.append((cx + 0.3, h + 1.35 * s, cz - 0.2, 2.0 * s))
    bm = meta(balls, (0.22 if LIGHT else 0.11))
    lo, hi = bounds(bm)
    return finish(nm, bm, box, target=(BLOB_B_C if LIGHT else 700), cut=(lo[1] + 0.5, "closed"), sharp=(160 if LIGHT else 75), relax=(0 if LIGHT else 0))

def cone_tier(nm, box, rng):
    prof = [(0, 1.1, 0), (3.6, 0.15, 0.06), (4.0, 0.55, 0.07), (3.7, 1.0, 0.06), (2.9, 2.6, 0.03), (2.15, 4.15, 0.0),
            (3.05, 3.75, 0.06), (3.25, 4.3, 0.07), (2.9, 4.75, 0.06), (2.2, 6.3, 0.03), (1.55, 7.85, 0.0),
            (2.25, 7.5, 0.07), (2.4, 8.05, 0.07), (2.1, 8.5, 0.05), (1.3, 10.1, 0.03), (0.55, 11.4, 0.0), (0, 12.0, 0)]
    m = lathe(prof, 18, scallop=6, phase=0.4)
    return finish(nm, mesh_bm(m), box, cut=None, sharp=48)

def frond_fan(nm, box, rng):
    m = Mesh(); N = 7
    for k in range(N):
        ang = 2 * PI * k / N + (rng.random() - 0.5) * 0.25; L = 6.6 * (0.92 + 0.14 * rng.random())
        f = Vector((math.sin(ang), 0, math.cos(ang))); s = f.cross(Vector((0, 1, 0)))
        G = []; rows = 11
        for i in range(rows):
            t = 0.13 + 0.87 * i / (rows - 1)
            w = 1.35 * math.sin(PI * min(1.0, t ** 0.85)) + 0.08
            if i == rows - 1: w = 0.06
            zig = 1.0 + (0.22 if i % 2 == 0 else -0.12) * (1 if 0 < i < rows - 1 else 0)
            y = 0.9 + 3.0 * t - 4.4 * t * t
            P = f * (L * t) + Vector((0, y, 0))
            we = w * zig
            G.append([P - s * we + Vector((0, -0.45 * we, 0)), P - s * (0.5 * w) + Vector((0, -0.06 * w, 0)), P + Vector((0, 0.16 * w, 0)),
                      P + s * (0.5 * w) + Vector((0, -0.06 * w, 0)), P + s * we + Vector((0, -0.45 * we, 0))])
        m.merge(grid_sheet(G))
    m.merge(lathe([(0, 0.35, 0), (0.75, 0.55, 0), (0.85, 0.95, 0), (0.55, 1.35, 0), (0, 1.5, 0)], 8))
    return finish(nm, mesh_bm(m), box, sharp=70, sheet_axis=(0, 1, 0))

def trunk_curve(nm, box, rng):
    path = []; radii = []; nseg = 8; H = 12.0
    for sgi in range(nseg):
        y0 = H * sgi / nseg; L = H / nseg; tap = 1.0 - 0.22 * (sgi / (nseg - 1))
        for (fy, rr) in [(0.0, 1.13), (0.45, 1.05), (0.93, 0.93)]:
            y = y0 + L * fy
            path.append((0, y, 2.5 * (y / H) ** 1.6)); radii.append(rr * tap * (1.12 if sgi == 0 and fy == 0 else 1.0))
    path.append((0, H, 2.5)); radii.append(0.93 * 0.78)
    m = sweep(path, lambda i, k: radii[i], 8, cap_end=True)
    return finish(nm, mesh_bm(m), box, sharp=40)

def tuft(nm, box, rng):
    m = Mesh(); N = 8
    for k in range(N):
        a = 2 * PI * k / N + (rng.random() - 0.5) * 0.5
        f = Vector((math.sin(a), 0, math.cos(a))); s = Vector((math.cos(a), 0, -math.sin(a)))
        hgt = 1.5 * (0.7 + 0.6 * rng.random()); lean = 0.45 + 0.55 * rng.random()
        G = []
        for (t, w) in [(0.0, 0.36), (0.3, 0.34), (0.62, 0.24), (0.85, 0.12), (1.0, 0.02)]:
            P = f * (0.1 + lean * t * t) + Vector((0, hgt * t, 0))
            G.append([P - s * w + f * 0.06, P - f * 0.05 + Vector((0, 0.03, 0)), P + s * w + f * 0.06])
        m.merge(grid_sheet(G))
    return finish(nm, mesh_bm(m), box, sharp=80, sheet_axis=None)

def flower_heads(nm, box, rng):
    """Five blossoms, each ONE closed surface: five round cupped petals (5 vertices a petal, notched between) around a
    raised dome centre, on a short stem.  Heads tilt out and toward the front (-Z) so they read from the lane."""
    m = Mesh()
    pos = [(-1.3, -0.55, 0.62), (0.15, -0.7, 0.85), (1.4, -0.45, 0.6), (-0.6, 0.72, 0.75), (0.95, 0.75, 0.52)]
    for fi, (x, z, h) in enumerate(pos):
        out = Vector((x * 0.3, 1.0, z * 0.2 - 0.45)).normalized()
        c = Vector((x, h, z)) + Vector((out.x, 0, out.z)) * 0.25
        m.merge(sweep([(x, 0, z), tuple(c - out * 0.02)] if LIGHT else [(x, 0, z), (x + (c.x - x) * 0.5, h * 0.5, z + (c.z - z) * 0.5), tuple(c - out * 0.12)], lambda i, k: 0.08, 4, cap_end=False))
        e1 = Vector((1, 0, 0)); e1 = (e1 - out * e1.dot(out)).normalized(); e2 = out.cross(e1)
        S = 20; ro = rng.random() * 2 * PI + PI / 20; R = 0.7
        def lobe(a): return 0.5 + 0.5 * abs(math.cos(2.5 * (a - ro))) ** 0.3       # round lobes, sharp notches
        def P(a, r, up): return c + (e1 * math.cos(a) + e2 * math.sin(a)) * r + out * up
        A = [2 * PI * q / S for q in range(S)]
        if LIGHT:   # kit_c (KIT-1c, third build, hand-built): per head a 20-vertex rosette rim (each petal: notch, shoulder, tip,
            # shoulder, sampled on kit_b's own lobe curve and cup heights), petals cut to the centre so the 5 notch vertices are
            # the dome's base ring; dome = base ring + 1 ring (offset 36 deg) + apex; thin closed underside fanned to one point.
            # top 15 + dome 15 + underside 20 + 4-sided stem 8 = 58 tris a head, 290 for the five heads.
            D = PI / 5; SH = math.radians(30)   # shoulders 30 deg off the tip: wide round petals that nearly touch (21 deg read as a pinwheel)
            N = [m.vert(P(ro + D + 2 * D * k, 0.27, 0.10)) for k in range(5)]        # notch k sits between tip k and tip k+1
            T, S1, S2 = [], [], []
            for k in range(5):
                t = ro + 2 * D * k
                T.append(m.vert(P(t, R, 0.08 + 0.16)))
                for (lst, a) in ((S1, t - SH), (S2, t + SH)):
                    lst.append(m.vert(P(a, 0.63, 0.21)))
            B = [m.vert(P(ro + 2 * D * k, 0.19, 0.24)) for k in range(5)]           # dome ring 2, over the petal tips
            ap = m.vert(c + out * 0.30); bo = m.vert(c - out * 0.10)
            rim = []
            for k in range(5): rim += [N[k - 1], S1[k], T[k], S2[k]]
            for k in range(5):
                m.tri(N[k - 1], S1[k], T[k]); m.tri(N[k - 1], T[k], N[k]); m.tri(N[k], T[k], S2[k])   # petal k
                m.tri(N[k - 1], B[k], N[k]); m.tri(B[k], B[(k + 1) % 5], N[k]); m.tri(B[k], ap, B[(k + 1) % 5])   # dome
            for q in range(20): m.tri(rim[q], bo, rim[(q + 1) % 20])                 # underside
            continue
        ap = m.vert(c + out * 0.3)
        ring_c = [m.vert(P(a, 0.2, 0.22)) for a in A]                  # dome rim
        ring_d = [m.vert(P(a, 0.27, 0.08)) for a in A]                 # dip at the petal roots
        ring_r = [m.vert(P(a, R * lobe(a), 0.08 + 0.16 * lobe(a) ** 2)) for a in A]   # cupped petal rim
        bo = m.vert(c - out * 0.1)                                                     # underside apex
        for q in range(S):
            j = (q + 1) % S
            m.tri(ring_c[q], ring_c[j], ap)
            m.quad(ring_d[q], ring_d[j], ring_c[j], ring_c[q])
            m.quad(ring_r[q], ring_r[j], ring_d[j], ring_d[q])
            m.tri(ring_r[j], ring_r[q], bo)
    return finish(nm, mesh_bm(m), box, sharp=(55 if LIGHT else 50))

def cactus(nm, box, rng):
    balls = []
    for i in range(13):
        y = 0.6 + 8.4 * i / 12; balls.append((0, y, 0, 2.2))
    for (sx, y0, h, dx) in [(1, 3.9, 3.3, 2.45), (-1, 2.8, 2.7, 2.4)]:
        for i in range(6): balls.append((sx * (0.8 + (dx - 0.8) * i / 5), y0, 0, 1.35))
        for i in range(1, 8): balls.append((sx * dx, y0 + h * i / 7, 0, 1.35))
    bm = meta(balls, 0.07)
    for v in bm.verts:
        a = math.atan2(v.co.x, v.co.z)
        if abs(v.co.x) < 1.35 and v.co.y > 0.3:
            k = 1 + 0.05 * math.cos(8 * a); v.co.x *= k; v.co.z *= k
    lo, hi = bounds(bm)
    return finish(nm, bm, box, target=520, cut=(lo[1] + 0.5, "open"), sharp=70, snap_open=True)

def dead_tree(nm, box, rng):
    balls = []
    def chain(pts, r0, r1, n):
        for i in range(n + 1):
            t = i / n
            # catmull-ish: linear between control points
            seg = t * (len(pts) - 1); j = min(int(seg), len(pts) - 2); u = seg - j
            p = [pts[j][q] * (1 - u) + pts[j + 1][q] * u for q in range(3)]
            balls.append((p[0], p[1], p[2], r0 + (r1 - r0) * t))
    chain([(0, 0.2, 0), (0.25, 3.0, 0.1), (-0.1, 5.5, 0.25), (0.05, 7.2, 0.2)], 1.65, 1.05, 16)
    chain([(0, 5.6, 0.25), (-1.4, 7.3, 0.4), (-2.5, 9.3, 0.2), (-3.2, 11.6, 0.0)], 1.0, 0.38, 14)
    chain([(0.1, 6.7, 0.2), (1.4, 8.1, 0.7), (2.5, 9.6, 1.4), (3.3, 11.2, 1.9)], 1.0, 0.38, 14)
    chain([(0, 4.2, 0.2), (0.3, 5.5, -1.3), (0.4, 6.8, -2.4), (0.25, 8.1, -3.0)], 0.9, 0.36, 12)
    chain([(-2.5, 9.3, 0.2), (-3.4, 9.9, -0.6)], 0.5, 0.33, 4)
    chain([(2.5, 9.6, 1.4), (3.6, 9.8, 0.8)], 0.5, 0.33, 4)
    chain([(0.0, 0.3, 0), (1.5, 0.0, 0.3)], 1.0, 0.6, 4); chain([(0.0, 0.3, 0), (-1.2, 0.0, -0.9)], 1.0, 0.6, 4)
    bm = meta(balls, 0.07)
    lo, hi = bounds(bm)
    return finish(nm, bm, box, target=520, cut=(lo[1] + 0.35, "open"), sharp=75, snap_open=True)

def vine_hang(nm, box, rng):
    m = Mesh()
    for si, (cx, length, zph) in enumerate([(-1.45, 12.0, 0.0), (0.05, 9.4, 2.0), (1.5, 7.0, 4.0)]):
        n = 9; path = []
        for i in range(n + 1):
            y = 11.55 - (length - 0.45) * i / n
            path.append((cx + 0.22 * math.sin(i * 1.1 + zph), y, 0.25 * math.sin(i * 0.8 + zph)))
        m.merge(sweep(path, lambda i, k: 0.09 * (1 - 0.4 * i / n), 4, cap_end=True))
        nl = int(length / 0.8)
        for li in range(nl):
            t = 0.07 + 0.93 * (li + 0.6) / (nl + 0.3); y = 12.0 - length * t
            i = t * n; j = min(int(i), n - 1); u = i - j
            P = Vector(path[j]) * (1 - u) + Vector(path[j + 1]) * u
            side = 1 if li % 2 == 0 else -1
            sz = (1.25 - 0.4 * t) * (0.9 + 0.2 * rng.random())
            d = Vector((side * 0.8, -0.55, 0.15 * side)).normalized()
            sd = Vector((0, 0, 1)).cross(d).normalized()
            base = P + d * 0.12
            rim = []
            for q in range(7):
                b = 2 * PI * q / 7
                rr = 0.5 * sz * (1 + math.cos(b)); ww = 0.36 * sz * math.sin(b)
                rim.append(base + d * rr + sd * ww + Vector((0, 0, 0.12 * sz * math.sin(b) ** 2 + 0.05)))
            cv = m.vert(base + d * 0.5 * sz + Vector((0, 0, 0.12)))
            ids = [m.vert(p) for p in rim]
            for q in range(7): m.tri(ids[q], ids[(q + 1) % 7], cv)
    # a leafy lip at the top that hides where the strands hang from
    for (cx, w) in [(-1.45, 0.68), (0.05, 0.68), (1.5, 0.66)]:
        m.merge(lathe([(0, 11.55, 0), (w, 11.7, 0.1), (w * 0.95, 12.05, 0.1), (0, 12.25, 0)], 7, scallop=3))
        m.v[-1] = m.v[-1]
    for i in range(len(m.v)):
        pass
    return finish(nm, mesh_bm(m), box, sharp=70, sheet_axis=(0, 0, 1))

def rock_a(nm, box, rng):
    balls = [(0, 1.6, 0, 3.4), (1.2, 1.2, 0.6, 2.6), (-1.0, 1.4, -0.7, 2.7), (0.3, 2.6, -0.2, 2.4), (-0.8, 1.0, 1.0, 2.2)]
    bm = meta(balls, 0.1)
    lo, hi = bounds(bm)
    return finish(nm, bm, box, target=130, cut=(lo[1] + 0.45, "closed"), sharp=24)

def rock_b(nm, box, rng):
    balls = [(0, 1.5, 0, 3.8), (2.2, 1.3, 0.4, 3.0), (-2.1, 1.2, -0.3, 3.1), (0.5, 2.7, -0.2, 2.9), (-0.9, 2.3, 0.5, 2.7), (2.6, 1.0, -0.6, 2.4)]
    bm = meta(balls, 0.1)
    lo, hi = bounds(bm)
    return finish(nm, bm, box, target=190, cut=(lo[1] + 0.5, "open"), sharp=24, snap_open=True)

def shard(m, cx, cz, h, r, lx, lz, rot):
    A = []; B = []
    up = Vector((lx, 1, lz)).normalized()
    for i in range(6):
        a = 2 * PI * i / 6 + rot
        p = Vector(rv(r, 0, a, cx, cz))
        A.append(m.vert(p)); B.append(m.vert(p + up * (h * 0.72) + Vector((0, 0, 0)) * 0))
    tip = m.vert(Vector((cx, 0, cz)) + up * h)
    for i in range(6):
        j = (i + 1) % 6
        m.quad(A[i], A[j], B[j], B[i]); m.tri(B[i], B[j], tip)

def crystal(nm, box, rng):
    m = Mesh()
    shard(m, 0, 0, 8.0, 0.95, 0.0, 0.0, 0.2)
    shard(m, -1.55, 0.45, 5.4, 0.62, -0.28, 0.08, 0.7)
    shard(m, 1.5, -0.35, 4.4, 0.58, 0.3, -0.1, 0.4)
    shard(m, 0.35, 1.5, 3.2, 0.5, 0.05, 0.35, 0.9)
    shard(m, -0.6, -1.45, 3.7, 0.5, -0.1, -0.3, 0.1)
    return finish(nm, mesh_bm(m), box, sharp=20)

def hill_mound(nm, box, rng):
    balls = [(0, 0.2, 0, 7.0), (-4.0, 0.0, 1.2, 5.6), (4.2, -0.3, -0.8, 5.4), (1.5, 1.5, 2.0, 4.6), (-2.0, 1.1, -2.4, 4.8),
             (6.5, -1.0, 2.0, 4.0), (-6.4, -1.0, -1.6, 4.0)]
    bm = meta(balls, 0.16)
    return finish(nm, bm, box, target=520, cut=(-0.6, "open"), sharp=80, snap_open=True)

def mountain_flat(nm, box, rng):
    keys = [(-40, 0), (-33, 15), (-27, 28), (-13, 15), (2, 40), (14, 22), (22, 17), (33, 25), (40, 0)]
    def top(x):
        for i in range(len(keys) - 1):
            (x0, y0), (x1, y1) = keys[i], keys[i + 1]
            if x0 <= x <= x1:
                u = (x - x0) / (x1 - x0)
                if i == 0 or i == len(keys) - 2: u = u ** 0.85 if i == 0 else 1 - (1 - u) ** 0.85
                return y0 + (y1 - y0) * (0.5 - 0.5 * math.cos(PI * u))
        return 0
    D = 6.0; NC = 42; ts = [0, 0.25, 0.5, 0.7, 0.85, 0.95, 1.0]
    m = Mesh(); F = []; Bk = []
    for c in range(NC + 1):
        x = -40 + 80 * c / NC; tp = top(x)
        if c == 0 or c == NC:
            v = m.vert((x, 0, 0)); F.append([v] * len(ts)); Bk.append([v, v]); continue
        env = min(1.0, tp / 10.0)
        col = []
        for t in ts:
            ridge = 0.72 + 0.28 * math.cos(x * 0.42 + 1.3 * t) * (1 - 0.5 * t)
            z = D * env * (max(0.0, 1 - t * t)) ** 0.55 * ridge
            col.append(m.vert((x, tp * t, z)))
        F.append(col); Bk.append([m.vert((x, 0, 0)), col[-1]])
    for c in range(NC):
        A, B = F[c], F[c + 1]
        for r in range(len(ts) - 1):
            if A[r] == A[r + 1]: m.tri(A[r], B[r + 1], B[r])
            elif B[r] == B[r + 1]: m.tri(A[r], A[r + 1], B[r])
            else: m.quad(A[r], A[r + 1], B[r + 1], B[r])
        a, b = Bk[c], Bk[c + 1]
        if a[0] == a[1]: m.tri(a[0], b[0], b[1])
        elif b[0] == b[1]: m.tri(a[0], b[0], a[1])
        else: m.quad(a[0], b[0], b[1], a[1])
    bm = mesh_bm(m)
    return finish(nm, bm, box, sharp=55)

def arch(nm, box, rng):
    n = 16; path = []
    for k in range(n + 1):
        a = PI * k / n
        path.append((-6.5 * math.cos(a), 10.5 * math.sin(a), 0))
    def r(i, k):
        a = 2 * PI * k / 8
        se = (abs(math.cos(a)) ** 3 + abs(math.sin(a)) ** 3) ** (-1 / 3)
        return 1.5 * se * (1 + 0.04 * math.sin(i * 1.7 + k))
    m = sweep(path, r, 8, cap_end=False)
    return finish(nm, mesh_bm(m), box, sharp=55)

def bunting_run(nm, box, rng):
    m = Mesh(); N = 16
    yt = lambda x: 2.85 - 1.1 * 4 * (x / 12.0) * (1 - x / 12.0)
    m.merge(sweep([(12.0 * i / N, yt(12.0 * i / N), 0) for i in range(N + 1)], lambda i, k: 0.1, 5, cap_start=True, cap_end=True))
    for fx in (1.0, 5.0, 9.0):
        G = []
        for r, f in enumerate([0.0, 0.3, 0.6, 0.85, 1.0]):
            w = 0.85 * (1 - f ** 1.15) + 0.03
            zb = 0.16 * math.sin(PI * f * 0.95)
            G.append([(fx - w, yt(fx - w) - 0.09 - 2.0 * f, zb - 0.05), (fx, yt(fx) - 0.09 - 2.0 * f, zb + 0.04), (fx + w, yt(fx + w) - 0.09 - 2.0 * f, zb - 0.05)])
        m.merge(grid_sheet(G))
    return finish(nm, mesh_bm(m), box, sharp=70, sheet_axis=(0, 0, 1))

def rope_swag(nm, box, rng):
    N = 24
    path = [(-6 + 12 * (i / N), 2.2 - 1.9 * 4 * (i / N) * (1 - i / N), 0) for i in range(N + 1)]
    m = sweep(path, lambda i, k: 0.27 * (1 + 0.13 * math.cos(3 * (2 * PI * k / 8) + 1.05 * i)), 8, cap_start=True, cap_end=True)
    return finish(nm, mesh_bm(m), box, sharp=70)

def cloth_banner(nm, box, rng):
    G = []; cols = [-3, -2, -1, 0, 1, 2, 3]; rows = 10
    for r in range(rows):
        s = r / (rows - 1); row = []
        for x in cols:
            yb = 1.9 * (1 - abs(x) / 3.0)
            y = 8 - (8 - yb) * s
            z = 0.32 * math.sin(1.9 * x + 0.5) * s ** 0.8 + 0.25 * s * s
            xx = x * (1 - 0.06 * s)
            row.append((xx, y, z))
        G.append(row)
    m = grid_sheet(G)
    return finish(nm, mesh_bm(m), box, sharp=70, sheet_axis=(0, 0, 1))

def awning_round(nm, box, rng):
    m = Mesh(); P = 2.16; W = 1.2
    for k in range(6):
        x0 = -6 + P * k; xs = [x0, x0 + W / 2, x0 + W]
        G = []
        for i in range(9):
            ph = 0.5 * PI * i / 8
            y = 0.75 + 2.25 * math.cos(ph); z = -4.5 + 9.0 * math.sin(ph)
            nrm = Vector((0, math.cos(ph) * 9.0, math.sin(ph) * 2.25)).normalized()
            G.append([Vector((x, y, z)) + nrm * (0.14 if j == 1 else 0.0) for j, x in enumerate(xs)])
        for (yy, inset) in [(0.42, 0.0), (0.18, 0.12)]:
            G.append([Vector((xs[0] + inset, yy, 4.5)), Vector((xs[1], yy, 4.5 + 0.14)), Vector((xs[2] - inset, yy, 4.5))])
        G.append([Vector((xs[1] - 0.2, 0.0, 4.5)), Vector((xs[1], 0.0, 4.6)), Vector((xs[1] + 0.2, 0.0, 4.5))])
        m.merge(grid_sheet([[tuple(p) for p in row] for row in G], thick=0.12))
    return finish(nm, mesh_bm(m), box, sharp=60)

def tyre(nm, box, rng):
    m = Mesh(); S, Mn = 16, 7; rings = []
    for k in range(Mn):
        phi = 2 * PI * k / Mn
        rr = 1.0 + 0.5 * math.cos(phi); yy = 0.5 * math.sin(phi)
        rings.append([m.vert(rv(rr, yy, 2 * PI * i / S)) for i in range(S)])
    for k in range(Mn):
        A, B = rings[k], rings[(k + 1) % Mn]
        for i in range(S):
            j = (i + 1) % S; m.quad(A[i], A[j], B[j], B[i])
    return finish(nm, mesh_bm(m), box, sharp=70)

def boat(nm, box, rng):
    xs = [-5, -4.2, -2.8, -1.0, 0.8, 2.5, 3.8, 4.6]
    ws = [1.55, 1.85, 2.0, 2.0, 1.92, 1.6, 1.05, 0.5]
    gs = [2.45, 2.3, 2.2, 2.15, 2.2, 2.35, 2.6, 2.85]
    ks = [0.55, 0.25, 0.05, 0.0, 0.0, 0.1, 0.35, 0.8]
    tip = (5.0, 3.0, 0.0); t = 0.2
    def prof(i, inner):
        w, g, k = ws[i], gs[i], ks[i]
        if inner: w = max(0.05, w - t); k += t
        return [(-w, g), (-w * 0.97, k + (g - k) * 0.62), (-w * 0.8, k + (g - k) * 0.25), (0, k), (w * 0.8, k + (g - k) * 0.25), (w * 0.97, k + (g - k) * 0.62), (w, g)]
    m = Mesh(); n = len(xs); NP = 7
    O = [[m.vert((xs[i], y, z)) for (z, y) in prof(i, False)] for i in range(n)]
    I = [[m.vert((xs[i] + (t if i == 0 else 0), y, z)) for (z, y) in prof(i, True)] for i in range(n)]
    To = m.vert(tip); Ti = m.vert((tip[0] - 0.45, tip[1] - 0.1, 0))
    for i in range(n - 1):
        for p in range(NP - 1):
            m.quad(O[i][p], O[i + 1][p], O[i + 1][p + 1], O[i][p + 1])
            m.quad(I[i][p], I[i][p + 1], I[i + 1][p + 1], I[i + 1][p])
    for p in range(NP - 1):
        m.tri(O[n - 1][p], To, O[n - 1][p + 1]); m.tri(I[n - 1][p], I[n - 1][p + 1], Ti)
    for p in range(1, NP - 2): m.tri(O[0][0], O[0][p], O[0][p + 1]); m.tri(I[0][0], I[0][p + 1], I[0][p])
    m.tri(O[0][0], O[0][NP - 2], O[0][NP - 1]); m.tri(I[0][0], I[0][NP - 1], I[0][NP - 2])
    for i in range(n - 1):
        m.quad(O[i][NP - 1], O[i + 1][NP - 1], I[i + 1][NP - 1], I[i][NP - 1])
        m.quad(O[i][0], I[i][0], I[i + 1][0], O[i + 1][0])
    m.quad(O[n - 1][NP - 1], To, Ti, I[n - 1][NP - 1]); m.quad(O[n - 1][0], I[n - 1][0], Ti, To)
    m.quad(O[0][0], O[0][NP - 1], I[0][NP - 1], I[0][0])
    for (xa, xb) in [(-2.1, -1.4), (1.0, 1.7)]:
        hw = 1.58
        b = Mesh(); p = lambda x, y, z: b.vert((x, y, z))
        a0, a1, a2, a3 = p(xa, 1.25, -hw), p(xb, 1.25, -hw), p(xb, 1.25, hw), p(xa, 1.25, hw)
        c0, c1, c2, c3 = p(xa, 1.55, -hw), p(xb, 1.55, -hw), p(xb, 1.55, hw), p(xa, 1.55, hw)
        b.quad(c0, c3, c2, c1); b.quad(a0, a1, a2, a3); b.quad(a0, c0, c1, a1); b.quad(a3, a2, c2, c3)
        m.merge(b)
    return finish(nm, mesh_bm(m), box, sharp=42)

def skull_panel(nm, box, rng):
    rows = ["..######..", ".########.", "##########", "##..##..##", "##..##..##", "##########",
            ".###..###.", "..######..", "..#.##.#..", "..######.."]
    cells = [(c, 9 - r, 0) for r, row in enumerate(rows) for c, ch in enumerate(row) if ch == "#"]
    return finish(nm, voxel_bm(cells, 1.0), box, sharp=30)

def critter_bird(nm, box, rng):
    b = [(4, 7, 2, 5, 4, 10), (4, 7, 5, 7, 1, 4), (5, 6, 5, 5, 0, 0),
         (0, 3, 4, 4, 5, 9), (0, 1, 5, 5, 6, 8), (8, 11, 4, 4, 5, 9), (10, 11, 5, 5, 6, 8),
         (4, 7, 4, 4, 11, 13), (3, 8, 4, 4, 13, 13), (4, 4, 0, 1, 7, 7), (7, 7, 0, 1, 7, 7)]
    cells = boxes_to_cells(b, minus=[(4, 6, 2), (7, 6, 2)])
    return finish(nm, voxel_bm(cells, 0.1), box, sharp=30)

def critter_butterfly(nm, box, rng):
    b = [(5, 6, 0, 1, 2, 9), (5, 5, 1, 1, 1, 1), (4, 4, 1, 1, 0, 1), (6, 6, 1, 1, 1, 1), (7, 7, 1, 1, 0, 1)]
    wing = [(1, 3, 0, 0, 2, 2), (0, 4, 0, 0, 3, 5), (1, 4, 0, 0, 6, 6), (2, 4, 0, 0, 7, 8), (3, 4, 0, 0, 9, 9)]
    b += wing + [(11 - w[1], 11 - w[0], w[2], w[3], w[4], w[5]) for w in wing]
    return finish(nm, voxel_bm(boxes_to_cells(b), 0.1), box, sharp=30)

def critter_crab(nm, box, rng):
    left = [(1, 2, 3, 4, 2, 4), (0, 3, 2, 4, 0, 1)]
    for z in (5, 7, 9): left += [(2, 2, 1, 1, z, z), (1, 1, 1, 1, z, z), (1, 1, 0, 0, z, z), (0, 0, 0, 0, z, z)]
    b = [(3, 12, 1, 4, 3, 10), (4, 11, 5, 5, 4, 9), (5, 5, 6, 7, 4, 4), (10, 10, 6, 7, 4, 4)] + mirror_x(left, 15)
    minus = [(1, 4, 0), (2, 4, 0), (13, 4, 0), (14, 4, 0), (3, 4, 3), (12, 4, 3), (3, 1, 3), (12, 1, 3), (3, 4, 10), (12, 4, 10), (3, 1, 10), (12, 1, 10)]
    return finish(nm, voxel_bm(boxes_to_cells(b, minus), 0.1), box, sharp=30)

def critter_fish(nm, box, rng):
    b = [(2, 9, 1, 4, 1, 2), (3, 8, 1, 4, 0, 0), (3, 8, 1, 4, 3, 3), (3, 8, 0, 0, 1, 2), (5, 7, 5, 5, 1, 2), (0, 1, 2, 3, 1, 2),
         (1, 1, 1, 4, 1, 2), (10, 10, 2, 3, 1, 2), (11, 13, 1, 4, 1, 2), (12, 13, 0, 0, 1, 2), (12, 13, 5, 5, 1, 2)]
    return finish(nm, voxel_bm(boxes_to_cells(b, minus=[(3, 3, 0), (3, 3, 3)]), 0.1), box, sharp=30)

# name, builder, box, seed, DS, render colour (a plausible Roblox colour for the piece's main use)
PIECES = [
 ("Blob_A", blob_a, (8, 6, 8), 1, False, (0.36, 0.70, 0.22)),
 ("Blob_B", blob_b, (10, 6, 8), 2, False, (0.28, 0.62, 0.24)),
 ("Cone_Tier", cone_tier, (8, 12, 8), 3, False, (0.16, 0.50, 0.30)),
 ("Frond_Fan", frond_fan, (14, 4, 14), 4, True, (0.30, 0.68, 0.22)),
 ("Trunk_Curve", trunk_curve, (2.5, 12, 5), 5, False, (0.58, 0.40, 0.24)),
 ("Tuft", tuft, (2, 2, 2), 6, True, (0.40, 0.74, 0.20)),
 ("Flower_Heads", flower_heads, (4, 1.5, 3), 7, False, (0.98, 0.45, 0.68)),
 ("Cactus", cactus, (5, 10, 3), 8, False, (0.30, 0.62, 0.30)),
 ("Dead_Tree", dead_tree, (7, 12, 6), 9, False, (0.45, 0.35, 0.28)),
 ("Vine_Hang", vine_hang, (4, 12, 1.5), 10, True, (0.28, 0.64, 0.22)),
 ("Rock_A", rock_a, (5, 4, 5), 11, False, (0.62, 0.62, 0.64)),
 ("Rock_B", rock_b, (8, 5, 6), 12, False, (0.56, 0.56, 0.60)),
 ("Crystal", crystal, (5, 8, 4), 13, False, (0.55, 0.80, 0.98)),
 ("Hill_Mound", hill_mound, (40, 16, 30), 14, False, (0.42, 0.72, 0.28)),
 ("Mountain_Flat", mountain_flat, (80, 40, 6), 15, False, (0.58, 0.66, 0.82)),
 ("Arch", arch, (16, 12, 3), 16, False, (0.86, 0.66, 0.44)),
 ("Bunting_Run", bunting_run, (12, 3, 0.4), 17, True, (0.95, 0.40, 0.55)),
 ("Rope_Swag", rope_swag, (12, 2.5, 0.6), 18, False, (0.79, 0.64, 0.42)),
 ("Cloth_Banner", cloth_banner, (6, 8, 1), 19, True, (0.85, 0.20, 0.22)),
 ("Awning_Round", awning_round, (12, 3, 9), 20, False, (0.92, 0.22, 0.25)),
 ("Tyre", tyre, (3, 1, 3), 21, False, (0.17, 0.15, 0.18)),
 ("Boat", boat, (10, 3, 4), 22, False, (0.62, 0.42, 0.26)),
 ("Skull_Panel", skull_panel, (10, 10, 1), 23, False, (0.92, 0.90, 0.82)),
 ("Critter_Bird", critter_bird, (1.2, 1, 1.6), 24, False, (0.30, 0.55, 0.95)),
 ("Critter_Butterfly", critter_butterfly, (1.2, 0.2, 1), 25, True, (0.98, 0.62, 0.15)),
 ("Critter_Crab", critter_crab, (1.6, 0.8, 1.2), 26, False, (0.92, 0.30, 0.22)),
 ("Critter_Fish", critter_fish, (1.4, 0.6, 0.4), 27, False, (0.98, 0.66, 0.18)),
]

# ---------------------------------------------------------------- checks (on the final Blender mesh, reported in Roblox axes)
def check(name, me, box):
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bm.verts.ensure_lookup_table()
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    loose_v = sum(1 for v in bm.verts if not v.link_faces); loose_e = sum(1 for e in bm.edges if not e.link_faces)
    xs = [-v.co.x for v in bm.verts]; ys = [v.co.z for v in bm.verts]; zs = [v.co.y for v in bm.verts]
    size = [round(max(c) - min(c), 3) for c in (xs, ys, zs)]
    centre = [round((max(c) + min(c)) / 2, 4) for c in (xs, ys, zs)]
    nonman = sum(1 for e in bm.edges if len(e.link_faces) > 2)
    boundary = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    degen = sum(1 for f in bm.faces if f.calc_area() < 1e-8)
    keys = set(); dup = 0
    for f in bm.faces:
        k = tuple(sorted(v.index for v in f.verts))
        if k in keys: dup += 1
        keys.add(k)
    directed = {}; flipped = 0
    for f in bm.faces:
        vs = [v.index for v in f.verts]
        for i in range(len(vs)):
            d = (vs[i], vs[(i + 1) % len(vs)])
            if d in directed: flipped += 1
            directed[d] = 1
    comps = components(bm)
    closed_comps = []
    for c in comps:
        if all(not e.is_boundary for f in c for e in f.edges):
            closed_comps.append((len(closed_comps) + 1000 * comps.index(c), comps.index(c), BVHTree.FromPolygons([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in c])))
    inside = 0
    if len(comps) > 1 and closed_comps:
        ray = Vector((0.3127, 0.8719, 0.3767)).normalized()
        for ci, c in enumerate(comps):
            for f in c:
                o = f.calc_center_median()
                for (_k, own, tree) in closed_comps:
                    if own == ci: continue
                    hits = 0; org = o.copy(); guard = 0
                    while guard < 64:
                        h = tree.ray_cast(org, ray, 1000)
                        if h[0] is None: break
                        if (h[0] - o).length > 1e-5: hits += 1
                        org = h[0] + ray * 1e-4; guard += 1
                    if hits % 2 == 1: inside += 1; break
    vol = 0.0
    for f in bm.faces:
        vs = [v.co for v in f.verts]
        for i in range(1, len(vs) - 1): vol += vs[0].dot(vs[i].cross(vs[i + 1])) / 6.0
    bm.free()
    return dict(piece=name, tris=tris, size=size, box=list(box), centre=centre, loose_verts=loose_v, loose_edges=loose_e,
                components=len(comps), closed_components=len(closed_comps), boundary_edges=boundary, edges_gt2=nonman,
                degenerate=degen, dup_faces=dup, inconsistent_edges=flipped, faces_inside_other_parts=inside, vol=round(vol, 2))

# ---------------------------------------------------------------- export
def export(ob, path):
    for o in bpy.data.objects: o.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z", axis_up="Y", use_mesh_modifiers=True, mesh_smooth_type="OFF", bake_anim=False,
        add_leaf_bones=False, path_mode="COPY", embed_textures=False)

# ---------------------------------------------------------------- rendering
MATS = {}
def colmat(col):
    key = tuple(round(c, 3) for c in col)
    if key not in MATS:
        mt = bpy.data.materials.new("C%d" % len(MATS)); mt.diffuse_color = (col[0], col[1], col[2], 1)
        mt.roughness = 1.0; mt.metallic = 0.0; MATS[key] = mt
    return MATS[key]

def setup_scene(w, h, sky=(0.62, 0.80, 0.97), outline=False):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"; sc.render.resolution_x = w; sc.render.resolution_y = h; sc.render.resolution_percentage = 100
    sc.render.film_transparent = False; sc.display.render_aa = "16"
    sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "MATERIAL"; sh.show_object_outline = outline
    sh.show_shadows = True; sh.shadow_intensity = 0.45; sh.show_specular_highlight = False; sh.show_cavity = False
    sh.background_type = "WORLD"; sh.show_backface_culling = False
    sc.display.light_direction = (0.45, -0.35, 0.82); sc.display.shadow_shift = 0.05; sc.display.shadow_focus = 0.0
    if not sc.world: sc.world = bpy.data.worlds.new("W")
    sc.world.color = sky
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"
    return sc

def clear_scene():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)

def cam_look(frm, to, lens=35, ortho=None):
    cam = bpy.data.cameras.new("C"); cam.clip_end = 3000; cam.clip_start = 0.1
    if ortho: cam.type = "ORTHO"; cam.ortho_scale = ortho
    else: cam.lens = lens
    co = bpy.data.objects.new("C", cam); link(co); bpy.context.scene.camera = co
    f = Vector((-frm[0], frm[2], frm[1])); t = Vector((-to[0], to[2], to[1]))
    co.location = f; co.rotation_euler = (t - f).to_track_quat("-Z", "Y").to_euler()
    return co

def render(path):
    bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)

MESHES = {}; BOX = {}
def place(piece, X, Yb, Z, sx, sy, sz, yaw, col, hang=False, sink=0.3):
    me = MESHES[piece]; bx = BOX[piece]
    ob = bpy.data.objects.new(piece, me); link(ob)
    ob.data = me
    ob.material_slots[0].link = "OBJECT"; ob.material_slots[0].material = colmat(col)
    ob.scale = (sx / bx[0], sz / bx[2], sy / bx[1])
    yc = (Yb - sy / 2) if hang else (Yb - sink + sy / 2)
    ob.location = (-X, Z, yc); ob.rotation_euler = (0, 0, math.radians(yaw))
    return ob

def rbox(x0, x1, y0, y1, z0, z1, col):
    me = bpy.data.meshes.new("b")
    v = [(-x, z, y) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    me.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    me.update(); me.materials.append(colmat(col))
    ob = bpy.data.objects.new("b", me); link(ob); return ob

def studs(x0, x1, z0, z1, y, col, face="top", step=1.0):
    """Roblox-like studs: top (on a floor at height y, over x0..x1, z0..z1) or front (+Z face at z=y, over x0..x1, y-range z0..z1)."""
    bm = bmesh.new()
    nx = int(round((x1 - x0) / step)); nz = int(round((z1 - z0) / step))
    for i in range(nx):
        for j in range(nz):
            a = x0 + step * (i + 0.5); b = z0 + step * (j + 0.5)
            res = bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=0.3, radius2=0.3, depth=0.2)
            if face == "top": loc = Vector((-a, b, y + 0.1)); rot = Matrix.Identity(3)
            else: loc = Vector((-a, y + 0.1, b)); rot = Matrix.Rotation(-PI / 2, 3, "X")
            for vv in res["verts"]: vv.co = rot @ vv.co + loc
    me = bpy.data.meshes.new("studs"); bm.to_mesh(me); bm.free(); me.materials.append(colmat(col))
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new("studs", me); link(ob); return ob

def stud_box(x0, x1, y0, y1, z0, z1, col, top=True, front=False):
    rbox(x0, x1, y0, y1, z0, z1, col)
    if top: studs(x0, x1, z0, z1, y1, tuple(c * 0.97 for c in col))
    if front: studs(x0, x1, y0, y1, z1, tuple(c * 0.97 for c in col), face="front")

def avatar(X, Z, yaw=0):
    parts = [(-1, 0, 0, 2, -0.5, 0.5, (0.20, 0.30, 0.55)), (0, 1, 0, 2, -0.5, 0.5, (0.20, 0.30, 0.55)),
             (-1, 1, 2, 4, -0.5, 0.5, (0.15, 0.55, 0.85)), (-2, -1, 2, 4, -0.5, 0.5, (0.98, 0.80, 0.25)),
             (1, 2, 2, 4, -0.5, 0.5, (0.98, 0.80, 0.25)), (-0.6, 0.6, 4, 5.2, -0.6, 0.6, (0.98, 0.80, 0.25))]
    for (a, b, c, d, e, f, col) in parts: rbox(X + a, X + b, c, d, Z + e, Z + f, col)

GRASS = (0.38, 0.72, 0.26); GRASS2 = (0.33, 0.66, 0.22); LEAF = (0.33, 0.68, 0.22); LEAF2 = (0.22, 0.56, 0.24)
WALL = (0.70, 0.30, 0.22); DIRT = (0.55, 0.36, 0.22); WOOD = (0.50, 0.32, 0.20); SAND = (0.93, 0.82, 0.58)
STONE = (0.62, 0.62, 0.66); WATER = (0.25, 0.70, 0.90); WHITE = (0.96, 0.96, 0.96); RED = (0.90, 0.20, 0.22)
PINK = (0.98, 0.48, 0.70); YEL = (0.99, 0.84, 0.20); LANE = (0.72, 0.74, 0.86)

def tree(X, Z, trunkH, piece, s, col, yaw):
    rbox(X - 1, X + 1, 0, trunkH, Z - 1, Z + 1, DIRT)
    bx = BOX[piece]
    place(piece, X, trunkH - 1.2, Z, bx[0] * s, bx[1] * s, bx[2] * s, yaw, col)

def scene_meadow(path):
    clear_scene(); setup_scene(1600, 900)
    rbox(-30, 30, -0.2, 0, -14, 22, GRASS); studs(-30, 30, -14, 22, 0, GRASS2)
    rbox(-30, 30, 0, 16, -16, -14, WALL); studs(-30, 30, 0, 16, -14, (0.66, 0.27, 0.20), face="front")
    rbox(-30, 30, 16, 17, -16, -13.6, GRASS)
    for i, x in enumerate([-24, -14, -3, 9, 21]):
        place("Vine_Hang", x, 16.6, -13.4, 4, 7 + 3 * (i % 2), 1.5, 0, LEAF if i % 2 else LEAF2, hang=True)
    tree(-20, -9, 6, "Blob_A", 1.0, LEAF, 10)
    tree(-8, -10, 7, "Blob_B", 1.15, LEAF2, 37)
    tree(16, -9, 5, "Blob_A", 0.8, LEAF2, 74)
    rbox(5.5, 6.5, 0, 2, -10.5, -9.5, DIRT); place("Cone_Tier", 6, 1.2, -10, 7, 11, 7, 20, (0.16, 0.50, 0.30))
    place("Blob_B", -14, 0, -6, 5, 3, 4, 15, LEAF); place("Blob_A", 2, 0, -6.5, 3.5, 2.6, 3.5, 60, LEAF2)
    place("Blob_B", 22, 0, -5, 6, 3.4, 4.6, 120, LEAF)
    place("Rock_A", -3, 0, -3, 3, 2.4, 3, 30, STONE); place("Rock_A", 11, 0, -4, 2, 1.6, 2, 140, STONE)
    for i, (x, z, c) in enumerate([(-17, -2, PINK), (-10, -1, YEL), (-4, 1.5, WHITE), (5, -2, PINK), (13, 0, YEL), (19, -1, WHITE)]):
        place("Flower_Heads", x, 0, z, 4, 1.5, 3, 37 * i, c)
    for i in range(14):
        place("Tuft", -26 + 4 * i, 0, 2 + 3 * math.sin(i * 1.7), 2, 2, 2, 37 * i, (0.36, 0.70, 0.20))
    rbox(-6, 6, -0.2, 0.05, 4, 22, LANE); studs(-6, 6, 4, 22, 0.05, (0.70, 0.72, 0.84))
    avatar(-1, 9)
    place("Critter_Bird", -12, 17.2, -14.5, 1.2, 1, 1.6, 30, WHITE); place("Critter_Bird", 4, 12, -4, 1.2, 1, 1.6, 120, (0.3, 0.5, 0.95))
    place("Critter_Butterfly", -5, 3.5, 2, 1.2, 0.2, 1, 40, (0.98, 0.62, 0.15)); place("Critter_Butterfly", 9, 2.5, 1, 1.2, 0.2, 1, -30, PINK)
    cam_look((4, 11, 34), (0, 5, -6), lens=30); render(path)

def scene_plot(path):
    clear_scene(); setup_scene(1600, 900)
    rbox(-22, 22, -0.2, 0, -14, 20, GRASS); studs(-22, 22, -14, 20, 0, GRASS2)
    rbox(-22, 22, 0, 12, -16, -14, WALL); studs(-22, 22, 0, 12, -14, (0.66, 0.27, 0.20), face="front")
    stud_box(6, 8, 0, 11, -2, 0, WOOD)                 # gallows post
    rbox(-2, 8, 10, 11, -2, 0, WOOD)                    # arm
    place("Awning_Round", 2, 9.6, -1, 12, 3, 9, 0, RED, sink=0)
    place("Awning_Round", 3, 9.6, -1, 12, 3, 9, 0, WHITE, sink=0)
    rbox(-1, 1, 3, 9.6, -2, 0, RED)                     # stand-in bag
    for i in range(9):                                  # picket fence
        x = -20 + 2.5 * i; rbox(x - 0.4, x + 0.4, 0, 3.2, -10.2, -9.8, WHITE)
    rbox(-20.5, 0.5, 2.0, 2.4, -10.3, -9.7, WHITE)
    place("Bunting_Run", -14, 4.2, -9.8, 12, 3, 0.4, 0, PINK, hang=True)
    place("Bunting_Run", -14, 3.9, -9.8, 12, 3, 0.4, 180, YEL, hang=True)
    place("Flower_Heads", -17, 0, -8, 4, 1.5, 3, 10, PINK); place("Flower_Heads", -11, 0, -8.3, 4, 1.5, 3, 47, WHITE)
    place("Flower_Heads", -5, 0, -8, 4, 1.5, 3, 84, YEL)
    place("Blob_B", -8, 0, -11.8, 6, 3.2, 3.6, 0, LEAF); place("Blob_A", -18, 0, -12, 4, 2.8, 3.6, 30, LEAF2)
    tree(-16, 2, 6, "Blob_A", 1.05, LEAF, 25)
    rbox(-14.6, -14.4, 2.2, 5.6, 1.9, 2.1, (0.8, 0.65, 0.42))
    place("Tyre", -14.5, 2.2, 2, 3, 1, 3, 0, (0.17, 0.15, 0.18), hang=True); bpy.context.object
    for o in bpy.data.objects:
        if o.name.startswith("Tyre"): o.rotation_euler = (PI / 2, 0, 0)
    for i in range(6): place("Tuft", -6 + 3.3 * i, 0, 6 + 2 * math.sin(i), 2, 2, 2, 50 * i, (0.36, 0.70, 0.20))
    place("Critter_Bird", -11.2, 2.4, -10, 1.2, 1, 1.6, 200, (0.3, 0.55, 0.95), sink=0)
    place("Critter_Butterfly", -6, 4.5, -4, 1.2, 0.2, 1, 30, (0.98, 0.62, 0.15))
    avatar(0, 5)
    cam_look((-3, 9, 26), (-4, 4, -4), lens=30); render(path)

def scene_pirate(path):
    clear_scene(); setup_scene(1600, 900)
    rbox(-26, 26, -0.2, 0, -14, 22, SAND); studs(-26, 26, -14, 22, 0, (0.90, 0.79, 0.55))
    rbox(-26, 26, 0, 16, -16, -14, (0.48, 0.30, 0.20)); studs(-26, 26, 0, 16, -14, (0.45, 0.28, 0.18), face="front")
    rbox(4, 26, 0.0, 0.25, -6, 14, WATER)
    place("Skull_Panel", -6, 8.5, -13.5, 6, 6, 1, 0, WHITE, sink=0)
    place("Cloth_Banner", -18, 14, -13.3, 4, 7, 1, 0, RED, hang=True); place("Cloth_Banner", 6, 14, -13.3, 4, 7, 1, 0, RED, hang=True)
    rbox(-14, -13, 0, 15, -14, -13, WOOD); rbox(1, 2, 0, 15, -14, -13, WOOD)
    place("Rope_Swag", -6, 14.2, -13.0, 14, 2.5, 0.6, 0, (0.79, 0.64, 0.42), hang=True)
    for (x, z, yaw) in [(-20, -6, 0), (-9, -8, 160)]:
        place("Trunk_Curve", x, 0, z, 2.5, 12, 5, yaw, (0.58, 0.40, 0.24))
        c = math.radians(yaw)
        place("Frond_Fan", x + 1.25 * math.sin(c), 10.8, z + 1.25 * math.cos(c), 14, 4, 14, yaw + 10, (0.30, 0.68, 0.22))
    place("Boat", 14, 0.25, 4, 10, 3, 4, 25, (0.62, 0.42, 0.26), sink=0.6)
    place("Rock_B", -2, 0, -9, 6, 4, 4.5, 40, STONE); place("Rock_A", 3, 0, -10, 3, 2.2, 3, 0, STONE)
    place("Critter_Crab", -4, 0, 2, 1.6, 0.8, 1.2, 20, RED, sink=0); place("Critter_Crab", -15, 0, 4, 1.6, 0.8, 1.2, -40, RED, sink=0)
    place("Critter_Fish", 10, 2.4, -1, 1.4, 0.6, 0.4, 30, (0.98, 0.66, 0.18), sink=0)
    place("Critter_Bird", 0, 18, -4, 1.2, 1, 1.6, 60, WHITE); place("Critter_Bird", 9, 19, -8, 1.2, 1, 1.6, 100, WHITE)
    for i in range(5): place("Tuft", 3.6 + 0.2 * i, 0.2, -4 + 3 * i, 2, 3.2, 2, 40 * i, (0.36, 0.66, 0.24))
    place("Tyre", 12, 10, -13.6, 3, 1, 3, 0, WHITE, hang=True)
    for o in bpy.data.objects:
        if o.name.startswith("Tyre"): o.rotation_euler = (PI / 2, 0, 0)
    place("Flower_Heads", -12, 0, 1, 4, 1.5, 3, 0, (0.98, 0.85, 0.75))
    avatar(-6, 8)
    cam_look((-2, 11, 32), (-2, 5, -6), lens=30); render(path)

def scene_far(path):
    clear_scene(); setup_scene(1600, 900)
    rbox(-80, 80, -0.2, 0, -90, 30, SAND)
    place("Mountain_Flat", -30, 0, -80, 80, 40, 6, 0, (0.58, 0.66, 0.82)); place("Mountain_Flat", 45, 0, -86, 80, 32, 6, 0, (0.66, 0.72, 0.88))
    place("Hill_Mound", -30, 0, -40, 40, 16, 30, 0, (0.86, 0.66, 0.44)); place("Hill_Mound", 20, 0, -48, 46, 12, 30, 70, (0.82, 0.62, 0.42))
    place("Arch", 0, 0, -18, 16, 12, 3, 0, (0.86, 0.60, 0.40))
    place("Cactus", -14, 0, -8, 5, 10, 3, 20, (0.30, 0.62, 0.30)); place("Cactus", 14, 0, -4, 4, 7, 2.4, 160, (0.30, 0.62, 0.30))
    place("Dead_Tree", 24, 0, -14, 7, 12, 6, 0, (0.45, 0.35, 0.28))
    place("Crystal", -24, 0, -4, 5, 8, 4, 30, (0.55, 0.80, 0.98)); place("Crystal", -20, 0, 0, 3, 5, 2.4, 120, (0.75, 0.55, 0.98))
    place("Rock_B", 6, 0, -6, 8, 5, 6, 30, (0.80, 0.56, 0.38)); place("Rock_A", 10, 0, 2, 4, 3, 4, 70, (0.80, 0.56, 0.38))
    place("Rock_A", -6, 2.5, 0, 3, 2.4, 3, 0, (0.75, 0.55, 0.98), sink=-2.5)
    place("Tuft", -8, 0, 6, 2, 2, 2, 0, (0.80, 0.70, 0.30)); place("Tuft", 4, 0, 7, 2, 2, 2, 50, (0.80, 0.70, 0.30))
    avatar(-2, 10)
    cam_look((0, 14, 40), (0, 8, -20), lens=28); render(path)

def render_piece(name, ds, col, path, el_deg=22, az_deg=38):
    clear_scene(); sc = setup_scene(720, 720, sky=(0.86, 0.90, 0.95), outline=True)
    me = MESHES[name]; ob = bpy.data.objects.new(name, me); link(ob)
    ob.material_slots[0].link = "OBJECT"; ob.material_slots[0].material = colmat(col)
    dims = ob.dimensions; diam = math.sqrt(dims.x ** 2 + dims.y ** 2 + dims.z ** 2)
    cam = bpy.data.cameras.new("C"); cam.type = "ORTHO"; cam.ortho_scale = diam * 1.05; cam.clip_end = 3000
    co = bpy.data.objects.new("C", cam); link(co); sc.camera = co
    az, el = math.radians(az_deg), math.radians(el_deg)
    d = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    co.location = d * 200; co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    render(path)

def render_sheet(items, path, row_limit, px_w, label_size):
    clear_scene(); sc = setup_scene(px_w, 100, sky=(0.86, 0.90, 0.95), outline=True)
    rows = []; cur = []; w = 0
    for it in items:
        bx = BOX[it[0]]
        if cur and w + bx[0] + 2 > row_limit: rows.append(cur); cur = []; w = 0
        cur.append(it); w += bx[0] + 2
    rows.append(cur)
    y_cursor = 0.0; maxw = 0
    black = colmat((0.1, 0.1, 0.12)); bar = (1.0, 0.55, 0.1)
    def label(text, x, z):
        tx = bpy.data.curves.new("t", "FONT"); tx.body = text; tx.size = label_size; tx.align_x = "CENTER"
        to = bpy.data.objects.new("t", tx); to.data.materials.append(black); link(to)
        to.rotation_euler = (PI / 2, 0, 0); to.location = (x, -30, z)
    for ri, r in enumerate(rows):
        rh = max(BOX[it[0]][1] for it in r)
        if ri == 0: rh = max(rh, 5)
        x = 0.0
        if ri == 0:
            b = rbox(-0.8, 0, 0, 5, 0, 1, bar); b.location = (0, 0, -(y_cursor + rh))
            label("5 studs", 0.4, -(y_cursor + rh) - label_size * 1.3 - 24 * math.tan(math.radians(12))); x = 2.5
        for (name, col) in r:
            bx = BOX[name]
            o = bpy.data.objects.new(name, MESHES[name]); link(o)
            o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = colmat(col)
            o.rotation_euler = (0, 0, math.radians(0 if name == "Mountain_Flat" else 30))
            o.location = (x + bx[0] / 2, 0, -(y_cursor + rh) + bx[1] / 2)
            label(name.replace("Critter_", "C_"), x + bx[0] / 2, -(y_cursor + rh) - label_size * 1.3 - 24 * math.tan(math.radians(12)))
            x += bx[0] + 2
        maxw = max(maxw, x); y_cursor += rh + label_size * 3.2 + 24 * math.tan(math.radians(12))
    cw, ch = maxw + 2, y_cursor + 1
    sc.render.resolution_y = int(px_w * ch / cw)
    cam = bpy.data.cameras.new("C"); cam.type = "ORTHO"; cam.ortho_scale = cw; cam.clip_end = 3000
    co = bpy.data.objects.new("C", cam); link(co); sc.camera = co
    c = Vector((cw / 2 - 1.0, 0, -ch / 2 + 0.5)); el = math.radians(12); fwd = Vector((0, math.cos(el), -math.sin(el)))
    co.location = c - fwd * 300; co.rotation_euler = (math.radians(90) - el, 0, 0)
    render(path)

def main():
    if "kit=c" in sys.argv: return kit_c_main()
    only = None; scenes = True
    for a in sys.argv:
        if a.startswith("only="): only = a[5:].split(",")
        if a == "noscenes": scenes = False
    os.makedirs(OUT, exist_ok=True); os.makedirs(REN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = []; built = []
    for (name, fn, box, seed, ds, col) in PIECES:
        if only and name not in only: continue
        me = fn(name, box, random.Random(seed * 7919))
        MESHES[name] = me; BOX[name] = box
        r = check(name, me, box); r["ds"] = ds; report.append(r)
        ob = bpy.data.objects.new(name, me); link(ob)
        export(ob, os.path.join(OUT, name + ".fbx"))
        bpy.data.objects.remove(ob)
        built.append((name, col))
        print("KIT", json.dumps(r))
    for (name, col) in built:
        ds = [p[4] for p in PIECES if p[0] == name][0]
        render_piece(name, ds, col, os.path.join(REN, name + ".png"))
        if name in ("Blob_A", "Blob_B", "Cone_Tier", "Frond_Fan", "Awning_Round", "Critter_Bird", "Critter_Butterfly"):
            render_piece(name, ds, col, os.path.join(REN, name + "_below.png"), el_deg=-18, az_deg=20)
    if not only:
        render_sheet(built, os.path.join(REN, "sheet_all.png"), 130, 3200, 1.2)
        det = [b for b in built if b[0] not in ("Hill_Mound", "Mountain_Flat", "Arch")]
        render_sheet(det, os.path.join(REN, "sheet_detail.png"), 60, 3200, 0.55)
        json.dump(report, open(os.path.join(OUT, "kit_report.json"), "w"), indent=1)
        print("TOTAL tris", sum(r["tris"] for r in report), "pieces", len(report))
    if scenes and (not only or len(MESHES) == len(PIECES)):
        scene_meadow(os.path.join(REN, "scene_1_meadow_tree_row.png"))
        scene_plot(os.path.join(REN, "scene_2_plot_corner.png"))
        scene_pirate(os.path.join(REN, "scene_3_pirate_beach.png"))
        scene_far(os.path.join(REN, "scene_4_far_shapes.png"))
# ---------------------------------------------------------------- M6-KIT-1c: Flower_Heads, Blob_A, Blob_B re-exported lighter
# Run: blender -b --factory-startup --python tools/blender/kit_m6b.py -- kit=c
# Builds the three pieces twice with the same boxes and seeds: LIGHT=False (the kit_b mesh, for the numeric and visual comparison, not
# exported) and LIGHT=True (exported to kit_c).  Same box, same fit-to-centre pivot, same R2B orientation, same FBX settings.
C_NAMES = ("Flower_Heads", "Blob_A", "Blob_B")
OUT_C = os.path.join(ROOT, "assets-src", "models", "m6", "kit_c")
REN_C = os.path.join(ROOT, "assets-src", "renders", "m6", "kit_c")

def b_front_label(text, x, z, size):
    tx = bpy.data.curves.new("t", "FONT"); tx.body = text; tx.size = size; tx.align_x = "CENTER"
    to = bpy.data.objects.new("t", tx); to.data.materials.append(colmat((0.1, 0.1, 0.12))); link(to)
    to.rotation_euler = (PI / 2, 0, 0); to.location = (x, -40, z)

def pair_tile(name, dist, path, el_deg=14, lens=28):
    """kit_b piece on the left, kit_c piece on the right (as seen), same perspective camera, `dist` studs away."""
    clear_scene(); sc = setup_scene(900, 560, sky=(0.86, 0.90, 0.95), outline=True)
    bx = BOX[name]; col = [p[5] for p in PIECES if p[0] == name][0]
    gap = bx[0] * 0.65
    for (mn, xx) in ((name + "_b", gap), (name, -gap)):
        ob = bpy.data.objects.new(mn, MESHES[mn]); link(ob)
        ob.material_slots[0].link = "OBJECT"; ob.material_slots[0].material = colmat(col)
        ob.location = (-xx, 0, bx[1] / 2); ob.rotation_euler = (0, 0, math.radians(30))
    rbox(-gap * 2.6, gap * 2.6, -0.4, 0, -bx[2], bx[2], GRASS)
    el = math.radians(el_deg); frm = (0, bx[1] / 2 + dist * math.sin(el), -dist * math.cos(el))   # Roblox (x, y, z): camera on the -Z side, the lane side the heads tilt toward
    cam_look((frm[0], frm[1], frm[2]), (0, bx[1] / 2, 0), lens=lens)
    render(path)

def emat(col, emit=False):
    """A node material for EEVEE (colmat only sets the viewport colour Workbench uses)."""
    mt = bpy.data.materials.new("E"); mt.use_nodes = True; nt = mt.node_tree
    bs = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
    bs.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1); bs.inputs["Roughness"].default_value = 0.85
    if emit:
        bs.inputs["Emission Color"].default_value = (col[0], col[1], col[2], 1); bs.inputs["Emission Strength"].default_value = 1.0
    mt.diffuse_color = (col[0], col[1], col[2], 1)
    return mt

def srgb(h):
    def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(lin(int(h[i:i + 2], 16)) for i in (0, 2, 4))

def flower_compare(path):
    """flower_compare.png: kit_b (left) and kit_c (right), same camera, pink #FF7EB6 on green, EEVEE with a sun from above and sky
    ambient; Roblox-like camera (70 deg vertical FOV) pitched 30 deg down; top panel close (7 studs), bottom panel 20 studs."""
    import numpy as np
    pink = emat(srgb("FF7EB6")); grass = emat(srgb("4CA43C")); ink = emat((0.0, 0.0, 0.0), emit=True); paper = emat((1, 1, 1), emit=True)
    panels = []
    for (dist, tag) in ((7.0, "close, 7 studs"), (20.0, "about 20 studs")):
        clear_scene(); sc = bpy.context.scene
        sc.render.engine = "BLENDER_EEVEE"; sc.render.resolution_x = 1200; sc.render.resolution_y = 700; sc.render.resolution_percentage = 100
        sc.render.film_transparent = False; sc.view_settings.view_transform = "Standard"; sc.render.image_settings.file_format = "PNG"
        if not sc.world: sc.world = bpy.data.worlds.new("W")
        sc.world.use_nodes = True; bg = sc.world.node_tree.nodes["Background"]
        bg.inputs["Color"].default_value = (0.55, 0.70, 0.95, 1); bg.inputs["Strength"].default_value = 0.9
        sun = bpy.data.lights.new("S", "SUN"); sun.energy = 3.2; sun.angle = math.radians(3)
        so = bpy.data.objects.new("S", sun); link(so); so.rotation_euler = (math.radians(20), math.radians(-12), 0)
        g = rbox(-60, 60, -0.5, 0, -40, 60, (0, 0, 0)); g.data.materials[0] = grass
        for (mn, X, lab) in (("Flower_Heads_b", 3.2, "kit_b  680 tris"), ("Flower_Heads", -3.2, "NEW kit_c  %d tris" % len(MESHES["Flower_Heads"].polygons))):
            ob = bpy.data.objects.new(mn, MESHES[mn]); link(ob)
            ob.material_slots[0].link = "OBJECT"; ob.material_slots[0].material = pink
            ob.location = (-X, 0, 0.75)                     # Roblox (X, 0.75, 0): box centre, bottom on the ground
        el = math.radians(30); frm = (0, 0.75 + dist * math.sin(el), -dist * math.cos(el))
        co = cam_look(frm, (0, 0.75, 0)); co.data.sensor_fit = "VERTICAL"; co.data.angle_y = math.radians(70)
        def text(body, lx, ly, size, mat):
            tx = bpy.data.curves.new("t", "FONT"); tx.body = body; tx.size = size; tx.align_x = "CENTER"
            to = bpy.data.objects.new("t", tx); to.data.materials.append(mat); link(to)
            to.parent = co; to.location = (lx, ly, -2.0)
        h = 2.0 * math.tan(math.radians(35)); w = h * 1200 / 700
        text("kit_b (680 tris)", -w * 0.25, h * 0.40, 0.085, ink); text("NEW kit_c (%d tris)" % len(MESHES["Flower_Heads"].polygons), w * 0.25, h * 0.40, 0.085, ink)
        text(tag + ", camera 30 deg down", 0, -h * 0.45, 0.06, ink)
        p = os.path.join(REN_C, "_cmp_%d.png" % int(dist)); render(p); panels.append(p)
    arrs = []
    for p in panels:
        im = bpy.data.images.load(p); a = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32); im.pixels.foreach_get(a)
        arrs.append(a.reshape(im.size[1], im.size[0], 4)); W, H = im.size; bpy.data.images.remove(im); os.remove(p)
    sep = np.ones((8, W, 4), dtype=np.float32)
    full = np.concatenate([arrs[1], sep, arrs[0]], axis=0)          # images are stored bottom-up: close panel ends on top
    out = bpy.data.images.new("cmp", W, full.shape[0], alpha=True); out.pixels.foreach_set(full.ravel())
    out.filepath_raw = path; out.file_format = "PNG"; out.save()

def kit_c_main():
    global LIGHT
    os.makedirs(OUT_C, exist_ok=True); os.makedirs(REN_C, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rows = []; names = C_NAMES
    for a in sys.argv:
        if a.startswith("only="): names = tuple(n for n in a[5:].split(",") if n in C_NAMES)   # e.g. only=Flower_Heads: other kit_c files untouched
    for (name, fn, box, seed, ds, col) in PIECES:
        if name not in names: continue
        LIGHT = False; mb = fn(name, box, random.Random(seed * 7919)); mb.name = name + "_b"
        LIGHT = True; mc = fn(name, box, random.Random(seed * 7919))
        MESHES[name + "_b"] = mb; MESHES[name] = mc; BOX[name] = box; BOX[name + "_b"] = box
        rb = check(name, mb, box); rc = check(name, mc, box)
        ob = bpy.data.objects.new(name, mc); link(ob)
        export(ob, os.path.join(OUT_C, name + ".fbx")); bpy.data.objects.remove(ob)
        rows.append((name, rb, rc))
        print("KITC", json.dumps(dict(piece=name, b=rb, c=rc)))
    rp = os.path.join(OUT_C, "kit_c_report.json"); old = json.load(open(rp)) if os.path.exists(rp) else []
    new = {n: dict(piece=n, kit_b=b, kit_c=c) for (n, b, c) in rows}
    json.dump([new.pop(o["piece"], o) for o in old] + list(new.values()), open(rp, "w"), indent=1)
    # comparison tiles: each piece, close and about 20 studs
    near = {"Flower_Heads": 6.4, "Blob_A": 12.8, "Blob_B": 16.0}
    if "Flower_Heads" not in names:
        for (name, _b, _c) in rows:
            pair_tile(name, near[name], os.path.join(REN_C, "tile_%s_close.png" % name), lens=24)
            pair_tile(name, 20.0, os.path.join(REN_C, "tile_%s_20.png" % name))
        return
    flower_compare(os.path.join(REN_C, "flower_compare.png"))
    pair_tile("Flower_Heads", 6.4, os.path.join(REN_C, "tile_Flower_Heads_high.png"), el_deg=50, lens=24)
    for (name, _b, _c) in rows:
        pair_tile(name, near[name], os.path.join(REN_C, "tile_%s_close.png" % name), lens=24)
        pair_tile(name, 20.0, os.path.join(REN_C, "tile_%s_20.png" % name))
    # a flower bed row: kit_b row behind, kit_c row in front (same colours, same placements), a stud-wall stand-in and the 5-stud avatar
    clear_scene(); sc = setup_scene(1600, 700, sky=(0.62, 0.80, 0.97), outline=False)
    rbox(-18, 18, -0.6, 0, -9, 6, GRASS); rbox(-18, 18, 0, 3, 5.6, 6.6, WALL)
    cols = [PINK, YEL, WHITE, PINK, YEL, WHITE, PINK]
    for i, c in enumerate(cols):
        place("Flower_Heads_b", -12 + i * 4, 0, 1.5, 4, 1.5, 3, 37 * i, c)
        place("Flower_Heads", -12 + i * 4, 0, -4, 4, 1.5, 3, 37 * i, c)
    avatar(-15, -7)
    cam_look((0, 7, -24), (0, 0.5, -1), lens=35); render(os.path.join(REN_C, "flower_bed_row.png"))
    cam_look((-4, 6, -12), (0, 0.5, -1), lens=35); render(os.path.join(REN_C, "flower_bed_row_20.png"))
    bpy.context.scene.camera = None
    print("KITC done")

main()
