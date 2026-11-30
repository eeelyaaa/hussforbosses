"""M6-KIT-1: the map decoration kit (27 low-poly meshes + the ripple tile), headless Blender.
Run: D:/Games/steamapps/common/Blender/blender.exe -b --python tools/blender/kit_m6.py [-- only=Name,Name]
Spec: team/requirements/m6-map-build-spec.md section 2.  Pieces are modelled in ROBLOX space (X right, Y up, Z), fitted to the
spec's box (1 unit = 1 stud, origin = box centre), then stored in Blender as (-X, Z, Y) which the FBX route
(axis_forward -Z, axis_up Y, as the M5 models) lands back at Roblox (X, Y, Z).  One white material, flat faces, no UVs/colour.
Writes assets-src/models/m6/kit/<Piece>.fbx, ripple.png, kit_report.json and assets-src/renders/m6/kit/*.png."""
import bpy, math, os, sys, json, random, struct, zlib
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets-src", "models", "m6", "kit")
REN = os.path.join(ROOT, "assets-src", "renders", "m6", "kit")
PI = math.pi

# ---------------------------------------------------------------- mesh helpers
class Mesh:
    def __init__(s): s.v = []; s.t = []
    def vert(s, p): s.v.append((float(p[0]), float(p[1]), float(p[2]))); return len(s.v) - 1
    def tri(s, a, b, c): s.t.append((a, b, c))
    def quad(s, a, b, c, d): s.tri(a, b, c); s.tri(a, c, d)
    def merge(s, o):
        off = len(s.v); s.v += o.v; s.t += [(a + off, b + off, c + off) for a, b, c in o.t]
    def vol(s, ref=(0, 0, 0)):
        r = Vector(ref); tot = 0.0
        for a, b, c in s.t:
            A = Vector(s.v[a]) - r; B = Vector(s.v[b]) - r; C = Vector(s.v[c]) - r
            tot += A.dot(B.cross(C)) / 6.0
        return tot

def rv(r, y, a, cx=0.0, cz=0.0): return (cx + r * math.sin(a), y, cz + r * math.cos(a))

def lathe(profile, segs, rng, jr=0.0, jy=0.0, cap_top=False):
    m = Mesh(); rings = []
    for (r, y) in profile:
        if r <= 1e-6: rings.append(m.vert((0, y, 0)))
        else:
            ring = []
            for i in range(segs):
                a = 2 * PI * i / segs
                rr = r * (1 + jr * (rng.random() - 0.5)); yy = y + jy * (rng.random() - 0.5)
                ring.append(m.vert(rv(rr, yy, a)))
            rings.append(ring)
    for k in range(len(rings) - 1):
        A, B = rings[k], rings[k + 1]
        for i in range(segs):
            j = (i + 1) % segs
            if isinstance(B, int): m.tri(A[i], A[j], B)
            else: m.quad(A[i], A[j], B[j], B[i])
    if cap_top and isinstance(rings[-1], list):
        R = rings[-1]
        for i in range(1, segs - 1): m.tri(R[0], R[i], R[i + 1])
    return m

def torus(R, r, segs, minor):
    m = Mesh(); rings = []
    for k in range(minor):
        phi = 2 * PI * k / minor
        rr = R + r * math.cos(phi); yy = r * math.sin(phi)
        rings.append([m.vert(rv(rr, yy, 2 * PI * i / segs)) for i in range(segs)])
    for k in range(minor):
        A, B = rings[k], rings[(k + 1) % minor]
        for i in range(segs):
            j = (i + 1) % segs
            m.quad(A[i], A[j], B[j], B[i])
    return m

def dome(ax, az, outline, hfunc, segs, rhos, rng, jr=0.0, jy=0.0):
    m = Mesh(); rings = []
    for ri, rho in enumerate(rhos):
        ring = []
        for i in range(segs):
            a = 2 * PI * i / segs
            R = outline(a) * rho
            if ri > 0: R *= (1 + jr * (rng.random() - 0.5))
            x = ax * R * math.sin(a); z = az * R * math.cos(a)
            y = 0.0 if ri == 0 else hfunc(x, z) * (1 + jy * (rng.random() - 0.5))
            ring.append(m.vert((x, y, z)))
        rings.append(ring)
    apex = m.vert((0, hfunc(0, 0), 0))
    for k in range(len(rings) - 1):
        A, B = rings[k], rings[k + 1]
        for i in range(segs):
            j = (i + 1) % segs
            m.quad(A[i], A[j], B[j], B[i])
    A = rings[-1]
    for i in range(segs): m.tri(A[i], A[(i + 1) % segs], apex)
    return m

def sweep(path, radii, segs, rng=None, cap_start=False, cap_end=True, jr=0.0):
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
            r = radii[i] * (1 + (jr * (rng.random() - 0.5) if rng else 0))
            ring.append(m.vert(P[i] + (u * math.cos(a) + v * math.sin(a)) * r))
        rings.append(ring)
    for i in range(n - 1):
        A, B = rings[i], rings[i + 1]
        for k in range(segs):
            j = (k + 1) % segs
            m.quad(A[k], A[j], B[j], B[k])
    if cap_end:
        R = rings[-1]
        for k in range(1, segs - 1): m.tri(R[0], R[k], R[k + 1])
    if cap_start:
        R = rings[0]
        for k in range(1, segs - 1): m.tri(R[0], R[k + 1], R[k])
    return m

def box_mesh(x0, x1, y0, y1, z0, z1, bottom=True):
    m = Mesh()
    p = lambda x, y, z: m.vert((x, y, z))
    a, b, c, d = p(x0, y0, z0), p(x1, y0, z0), p(x1, y0, z1), p(x0, y0, z1)
    e, f, g, h = p(x0, y1, z0), p(x1, y1, z0), p(x1, y1, z1), p(x0, y1, z1)
    m.quad(e, h, g, f); m.quad(d, c, g, h); m.quad(a, e, f, b); m.quad(b, f, g, c); m.quad(a, d, h, e)
    if bottom: m.quad(a, b, c, d)
    return m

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

def boxes_to_cells(boxes):
    cells = set()
    for (x0, x1, y0, y1, z0, z1) in boxes:
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1): cells.add((x, y, z))
    return cells

def fit(m, box):
    xs = [v[0] for v in m.v]; ys = [v[1] for v in m.v]; zs = [v[2] for v in m.v]
    lo = (min(xs), min(ys), min(zs)); hi = (max(xs), max(ys), max(zs))
    m.v = [tuple(((v[i] - (lo[i] + hi[i]) / 2) * (box[i] / (hi[i] - lo[i]))) for i in range(3)) for v in m.v]
    return m

# ---------------------------------------------------------------- the 27 pieces (Roblox space)
def blob_a(rng):
    outline = lambda a: 1 + 0.07 * math.sin(3 * a + 1.0)
    h = lambda x, z: 6.0 * max(0.0, 1 - (math.hypot(x, z) / 4.3) ** 2) ** 0.62
    return dome(4, 4, outline, h, 10, [1.0, 0.90, 0.74, 0.54, 0.30], rng, jr=0.07, jy=0.06)

def blob_b(rng):
    lobes = [(-2.7, 0.3, 3.3, 5.0), (0.0, -1.7, 3.6, 6.0), (2.7, 0.6, 3.0, 4.6)]
    def outline(a):
        dx, dz = math.sin(a), math.cos(a); best = 0
        for cx, cz, R, _ in lobes:
            dc = dx * cx + dz * cz; disc = dc * dc - (cx * cx + cz * cz) + R * R
            if disc > 0: best = max(best, dc + math.sqrt(disc))
        return best
    def h(x, z):
        return max(H * max(0.0, 1 - (math.hypot(x - cx, z - cz) / R) ** 2) ** 0.5 for cx, cz, R, H in lobes)
    return dome(1, 1, outline, h, 18, [1.0, 0.82, 0.58, 0.32], rng, jr=0.04, jy=0.04)

def cone_tier(rng):
    prof = [(4.0, 0), (2.2, 4.2), (3.2, 4.2), (1.7, 8.2), (2.3, 8.2), (0, 12)]
    return lathe(prof, 8, rng, jr=0.10, jy=0.15)

def frond_fan(rng):
    m = Mesh()
    for k in range(8):
        ang = 2 * PI * k / 8 + (rng.random() - 0.5) * 0.18; L = 7.0 * (0.9 + 0.2 * rng.random())
        f = Vector((math.sin(ang), 0, math.cos(ang))); s = f.cross(Vector((0, 1, 0)))
        st = []
        for t, w in [(0.10, 0.7), (0.38, 1.7), (0.65, 1.5), (0.88, 0.8)]:
            d = L * t; y = 0.8 + 6 * t - 7.5 * t * t
            P = f * d + Vector((0, y, 0))
            st.append((m.vert(P - s * w - Vector((0, 0.25, 0))), m.vert(P + Vector((0, 0.3, 0))), m.vert(P + s * w - Vector((0, 0.25, 0)))))
        tip = m.vert(f * L + Vector((0, 0.8 + 6 - 7.5 - 0.1, 0)))
        for i in range(3):
            A, B = st[i], st[i + 1]
            m.quad(A[0], A[1], B[1], B[0]); m.quad(A[1], A[2], B[2], B[1])
        A = st[3]; m.tri(A[0], A[1], tip); m.tri(A[1], A[2], tip)
    return m

def trunk_curve(rng):
    ys = [0, 2.4, 4.8, 7.2, 9.6, 12]; rad = [1.25, 1.05, 0.95, 0.9, 0.85, 0.8]
    path = [(0, y, 2.5 * (y / 12.0) ** 1.6) for y in ys]
    return sweep(path, rad, 6, rng, cap_end=True, jr=0.06)

def tuft(rng):
    m = Mesh()
    for k in range(5):
        a = 2 * PI * k / 5 + (rng.random() - 0.5) * 0.3
        f = Vector((math.sin(a), 0, math.cos(a))); s = Vector((math.cos(a), 0, -math.sin(a)))
        hgt = 1.9 * (0.85 + 0.3 * rng.random())
        Lb = m.vert(f * 0.12 - s * 0.25); Rb = m.vert(f * 0.12 + s * 0.25)
        Lm = m.vert(f * 0.38 - s * 0.17 + Vector((0, hgt * 0.55, 0))); Rm = m.vert(f * 0.38 + s * 0.17 + Vector((0, hgt * 0.55, 0)))
        tip = m.vert(f * 0.85 + Vector((0, hgt, 0)))
        m.quad(Lb, Rb, Rm, Lm); m.tri(Lm, Rm, tip)
    return m

def flower_heads(rng):
    m = Mesh()
    pos = [(-1.5, -0.8, .8), (-0.5, 0.9, 1.0), (0.9, -0.9, .75), (1.7, 0.7, 1.05), (0.2, -0.1, .9), (-1.8, 0.8, .7)]
    for (x, z, h) in pos:
        m.merge(sweep([(x, 0, z), (x, h, z)], [0.06, 0.05], 3, cap_end=False))
        ring = []; ro = rng.random() * 2
        for i in range(10):
            a = 2 * PI * i / 10 + ro; r = 0.52 if i % 2 == 0 else 0.30
            ring.append(m.vert(rv(r, h - (0.07 if i % 2 == 0 else 0.0), a, x, z)))
        apex = m.vert((x, h + 0.13, z))
        for i in range(10): m.tri(ring[i], ring[(i + 1) % 10], apex)
    return m

def cactus(rng):
    m = lathe([(1.5, 0), (1.5, 8.3), (0.9, 9.5), (0, 10)], 8, rng, jr=0.05, jy=0.1)
    for sgn, y0 in [(1, 4.0), (-1, 3.0)]:
        path = [(sgn * 1.2, y0, 0), (sgn * 2.0, y0 + .2, 0), (sgn * 2.4, y0 + 1.3, 0), (sgn * 2.4, y0 + 3.3, 0)]
        m.merge(sweep(path, [0.55, 0.55, 0.55, 0.45], 6, rng, cap_end=True))
    return m

def dead_tree(rng):
    m = sweep([(0, 0, 0), (0.2, 2.5, 0.1), (-0.1, 5, 0.3), (0.1, 7.0, 0.2)], [0.95, 0.8, 0.65, 0.5], 5, rng, cap_end=True, jr=0.05)
    br = [([(0, 5.8, 0.3), (-1.4, 7.4, 0.4), (-2.6, 9.4, 0.2), (-3.4, 12, 0.0)], [0.5, 0.4, 0.28, 0.05]),
          ([(0.1, 6.6, 0.2), (1.5, 8.2, 0.8), (2.6, 9.6, 1.6), (3.5, 11.4, 2.0)], [0.5, 0.4, 0.28, 0.05]),
          ([(0, 4.2, 0.2), (0.3, 5.6, -1.5), (0.4, 6.8, -2.6), (0.3, 8.2, -3.3)], [0.45, 0.35, 0.25, 0.05])]
    for p, r in br: m.merge(sweep(p, r, 5, rng, cap_end=True))
    return m

def vine_hang(rng):
    m = Mesh(); W = [0.5, 0.9, 0.4, 0.8, 0.35, 0.6, 0.2]
    for (cx, top, length, zph) in [(-1.5, 12.0, 12.0, 0.0), (0.0, 12.0, 9.5, 2.0), (1.5, 12.0, 7.0, 4.0)]:
        st = []
        for i in range(7):
            y = top - length * i / 6.0; z = 0.5 * math.sin(i * 0.9 + zph); x = cx + 0.18 * math.sin(i * 1.3 + zph)
            st.append((m.vert((x - W[i] / 2, y, z)), m.vert((x + W[i] / 2, y, z))))
        tip = m.vert((cx, top - length - 0.6, 0.5 * math.sin(7 * 0.9 + zph)))
        for i in range(6): m.quad(st[i][0], st[i][1], st[i + 1][1], st[i + 1][0])
        m.tri(st[6][0], st[6][1], tip)
    return m

def rock_a(rng): return lathe([(2.5, 0), (2.45, 1.7), (1.5, 3.7)], 8, rng, jr=0.30, jy=0.45, cap_top=True)
def rock_b(rng): return lathe([(4.0, 0), (4.0, 1.4), (3.3, 3.4), (2.0, 5.0)], 10, rng, jr=0.28, jy=0.5, cap_top=True)

def shard(cx, cz, h, r, lx, lz, sides=5, rot=0.0):
    m = Mesh(); A = []; B = []
    for i in range(sides):
        a = 2 * PI * i / sides + rot
        A.append(m.vert(rv(r, 0, a, cx, cz))); B.append(m.vert(rv(r * 1.05, h * 0.62, a, cx + lx * h * 0.3, cz + lz * h * 0.3)))
    tip = m.vert((cx + lx * h, h, cz + lz * h))
    for i in range(sides):
        j = (i + 1) % sides
        m.quad(A[i], A[j], B[j], B[i]); m.tri(B[i], B[j], tip)
    return m

def crystal(rng):
    m = shard(0, 0, 8.0, 1.1, 0.0, 0.0, rot=0.2)
    m.merge(shard(-1.6, 0.7, 5.5, 0.9, -0.12, 0.05, rot=0.9)); m.merge(shard(1.5, -0.6, 4.2, 0.85, 0.15, -0.05, rot=0.5))
    return m

def hill_mound(rng):
    outline = lambda a: 1 + 0.06 * math.sin(2 * a + 0.5) + 0.04 * math.sin(5 * a)
    def h(x, z):
        rho = math.hypot(x / 20.0, z / 15.0)
        return 16 * max(0.0, 1 - rho * rho) ** 0.55 * (1 + 0.10 * math.sin(x * 0.35 + 1) * math.cos(z * 0.4))
    return dome(20, 15, outline, h, 12, [1.0, 0.9, 0.74, 0.52, 0.27], rng, jr=0.05, jy=0.05)

def mountain_flat(rng):
    """Three-peak silhouette, same outline front (z 0) and back (z -6) so it reads as three peaks from either side;
    16 tris = 5 front + 5 back + 3 slope quads (the two outer slopes and the tall peak's left face)."""
    m = Mesh()
    pts = [(-40, 0), (40, 0), (33, 25), (22, 17), (2, 40), (-13, 15), (-27, 28)]   # BL BR p3 v2 p2 v1 p1
    F = [m.vert((x, y, 0)) for x, y in pts]; B = [m.vert((x, y, -6)) for x, y in pts]
    BL, BR, p3, v2, p2, v1, p1 = range(7)
    for t in [(BL, BR, v2), (BL, v2, v1), (BL, v1, p1), (v1, v2, p2), (v2, BR, p3)]:
        m.tri(F[t[0]], F[t[1]], F[t[2]]); m.tri(B[t[0]], B[t[2]], B[t[1]])
    m.quad(F[BL], B[BL], B[p1], F[p1]); m.quad(F[p3], B[p3], B[BR], F[BR]); m.quad(F[p2], B[p2], B[v1], F[v1])
    return m

def arch(rng):
    m = Mesh(); n = 10; zf, zb = 1.5, -1.5
    pts = lambda rx, ry, z: [m.vert((-rx * math.cos(PI * k / n), ry * math.sin(PI * k / n), z)) for k in range(n + 1)]
    Of, If_, Ob, Ib = pts(8, 12, zf), pts(5, 9, zf), pts(8, 12, zb), pts(5, 9, zb)
    for k in range(n):
        m.quad(Of[k], If_[k], If_[k + 1], Of[k + 1]); m.quad(Ob[k], Ob[k + 1], Ib[k + 1], Ib[k])
        m.quad(Ob[k], Of[k], Of[k + 1], Ob[k + 1]); m.quad(Ib[k], Ib[k + 1], If_[k + 1], If_[k])
    m.quad(Ob[0], Ib[0], If_[0], Of[0]); m.quad(Ob[n], Of[n], If_[n], Ib[n])
    return m

def bunting_run(rng):
    m = Mesh(); N = 8
    ytop = lambda x: 2.9 - 1.1 * 4 * (x / 12.0) * (1 - x / 12.0)
    st = []
    for i in range(N + 1):
        x = 12.0 * i / N
        st.append((m.vert((x, ytop(x), -0.2)), m.vert((x, ytop(x) - 0.2, -0.2))))
    for i in range(N): m.quad(st[i][0], st[i][1], st[i + 1][1], st[i + 1][0])
    for fx in (1.0, 5.0, 9.0):
        a = m.vert((fx - 0.7, ytop(fx - 0.7) - 0.2, -0.2)); b = m.vert((fx + 0.7, ytop(fx + 0.7) - 0.2, -0.2))
        tip = m.vert((fx, ytop(fx) - 2.0, 0.2)); m.tri(a, tip, b)
    return m

def rope_swag(rng):
    path = [(-6 + 12 * u, 2.2 - 1.9 * 4 * u * (1 - u), 0) for u in (0, .25, .5, .75, 1)]
    return sweep(path, [0.3] * 5, 6, rng, cap_start=True, cap_end=True)

def cloth_banner(rng):
    m = Mesh(); ys = [8, 6, 4, 2.5]; st = []
    for i, y in enumerate(ys):
        z = 0.45 * math.sin(i * 1.1)
        st.append((m.vert((-3, y, z)), m.vert((0, y, z + 0.25 * math.cos(i * 1.7))), m.vert((3, y, z))))
    for i in range(3):
        A, B = st[i], st[i + 1]
        m.quad(A[0], A[1], B[1], B[0]); m.quad(A[1], A[2], B[2], B[1])
    Lb = m.vert((-3, 0, 0.1)); Rb = m.vert((3, 0, 0.1)); N = m.vert((0, 2.0, -0.05))
    A = st[3]; m.tri(A[0], Lb, N); m.tri(A[0], N, A[1]); m.tri(A[1], N, A[2]); m.tri(A[2], N, Rb)
    return m

def awning_round(rng):
    m = Mesh()
    for i in range(6):
        x0 = -6.0 + 2.2 * i; x1 = x0 + 1.0
        top = []; und = []
        for k in range(4):
            ph = PI * k / 4.0
            top.append((m.vert((x0, 3.0 * math.sin(ph), -4.5 * math.cos(ph))), m.vert((x1, 3.0 * math.sin(ph), -4.5 * math.cos(ph)))))
            und.append((m.vert((x0, 2.85 * math.sin(ph), -4.35 * math.cos(ph))), m.vert((x1, 2.85 * math.sin(ph), -4.35 * math.cos(ph)))))
        tipv = m.vert((x0 + 0.5, 0.0, 4.5))          # the scallop point at the front
        for k in range(3):
            A, B = top[k], top[k + 1]; m.quad(A[0], B[0], B[1], A[1])
        m.tri(top[3][0], tipv, top[3][1])
        for k in range(3):
            A, B = und[k], und[k + 1]; m.quad(A[0], A[1], B[1], B[0])
        m.tri(und[3][0], und[3][1], tipv)
        m.quad(top[0][0], top[0][1], und[0][1], und[0][0])
    return m

def tyre(rng): return torus(1.0, 0.5, 12, 4)

def boat(rng):
    xs = [-5, -2.5, 0, 2.5]; ws = [1.9, 2.0, 1.9, 1.3]; gs = [2.4, 2.2, 2.2, 2.5]; ks = [0.4, 0.0, 0.0, 0.5]
    tipo = (5, 3.0, 0); tipi = (4.45, 2.85, 0); t = 0.22
    def prof(i, inner):
        w, g, k = ws[i], gs[i], ks[i]
        if inner: w -= t; k += t
        return [(-w, g), (-w * 0.85, g * 0.45 + k * 0.55), (0, k), (w * 0.85, g * 0.45 + k * 0.55), (w, g)]
    m = Mesh()
    O = [[m.vert((xs[i], y, z)) for (z, y) in prof(i, False)] for i in range(4)]
    I = [[m.vert((xs[i] + (0.28 if i == 0 else 0), y, z)) for (z, y) in prof(i, True)] for i in range(4)]
    To, Ti = m.vert(tipo), m.vert(tipi)
    for i in range(3):
        for p in range(4):
            m.quad(O[i][p], O[i + 1][p], O[i + 1][p + 1], O[i][p + 1])
            m.quad(I[i][p], I[i][p + 1], I[i + 1][p + 1], I[i + 1][p])
    for p in range(4):
        m.tri(O[3][p], To, O[3][p + 1]); m.tri(I[3][p], I[3][p + 1], Ti)
    for p in range(1, 4): m.tri(O[0][0], O[0][p], O[0][p + 1]); m.tri(I[0][0], I[0][p + 1], I[0][p])
    for i in range(3):
        m.quad(O[i][4], O[i + 1][4], I[i + 1][4], I[i][4])
        m.quad(O[i][0], I[i][0], I[i + 1][0], O[i + 1][0])
    m.quad(O[3][4], To, Ti, I[3][4]); m.quad(O[3][0], I[3][0], Ti, To)
    m.quad(O[0][0], O[0][4], I[0][4], I[0][0])
    for (x0, x1) in [(-1.7, -1.0), (1.2, 1.9)]:
        m.merge(box_mesh(x0, x1, 1.2, 1.5, -1.75, 1.75, bottom=False))
    return m

def skull_panel(rng):
    rows = ["..######..", ".########.", "##########", "##..##..##", "##..##..##", "##########",
            ".###..###.", "..######..", "..#.##.#..", "..######.."]
    cells = [(c, 9 - r, 0) for r, row in enumerate(rows) for c, ch in enumerate(row) if ch == "#"]
    return voxel_mesh(cells, 1.0)

def critter_bird(rng):
    b = [(1, 4, 0, 2, 0, 5), (2, 3, 3, 4, 4, 6), (2, 3, 3, 3, 7, 7), (0, 0, 0, 2, 2, 4), (5, 5, 0, 2, 2, 4)]
    return voxel_mesh(boxes_to_cells(b), 0.2)

def critter_butterfly(rng):
    m = Mesh()
    b0, b1, b2, b3 = m.vert((-0.07, 0, -0.5)), m.vert((0.07, 0, -0.5)), m.vert((0.07, 0, 0.5)), m.vert((-0.07, 0, 0.5))
    m.quad(b0, b3, b2, b1)
    l = [m.vert((-0.07, 0.02, -0.1)), m.vert((-0.6, 0.2, -0.4)), m.vert((-0.55, 0.2, 0.3)), m.vert((-0.07, 0.02, 0.2))]
    r = [m.vert((0.07, 0.02, -0.1)), m.vert((0.6, 0.2, -0.4)), m.vert((0.55, 0.2, 0.3)), m.vert((0.07, 0.02, 0.2))]
    m.quad(l[0], l[3], l[2], l[1]); m.quad(r[0], r[1], r[2], r[3])
    return m

def critter_crab(rng):
    b = [(1, 6, 0, 1, 0, 4), (2, 2, 2, 3, 4, 4), (5, 5, 2, 3, 4, 4), (0, 0, 0, 1, 3, 5), (7, 7, 0, 1, 3, 5)]
    return voxel_mesh(boxes_to_cells(b), 0.2)

def critter_fish(rng):
    b = [(1, 4, 0, 2, 0, 1), (5, 6, 1, 1, 0, 1), (0, 0, 0, 2, 0, 0)]
    return voxel_mesh(boxes_to_cells(b), 0.2)

# name, builder, box, cap, seed, DS, render colour
PIECES = [
 ("Blob_A", blob_a, (8, 6, 8), 120, 1, False, (0.42, 0.72, 0.28)),
 ("Blob_B", blob_b, (10, 6, 8), 160, 2, False, (0.36, 0.66, 0.30)),
 ("Cone_Tier", cone_tier, (8, 12, 8), 120, 3, False, (0.22, 0.52, 0.30)),
 ("Frond_Fan", frond_fan, (14, 4, 14), 160, 4, True, (0.30, 0.68, 0.30)),
 ("Trunk_Curve", trunk_curve, (2.5, 12, 5), 80, 5, False, (0.55, 0.38, 0.22)),
 ("Tuft", tuft, (2, 2, 2), 24, 6, True, (0.45, 0.75, 0.25)),
 ("Flower_Heads", flower_heads, (4, 1.5, 3), 96, 7, False, (0.95, 0.45, 0.65)),
 ("Cactus", cactus, (5, 10, 3), 140, 8, False, (0.35, 0.65, 0.35)),
 ("Dead_Tree", dead_tree, (7, 12, 6), 160, 9, False, (0.45, 0.36, 0.30)),
 ("Vine_Hang", vine_hang, (4, 12, 1.5), 64, 10, True, (0.30, 0.65, 0.28)),
 ("Rock_A", rock_a, (5, 4, 5), 48, 11, False, (0.62, 0.62, 0.60)),
 ("Rock_B", rock_b, (8, 5, 6), 80, 12, False, (0.58, 0.58, 0.58)),
 ("Crystal", crystal, (5, 8, 4), 60, 13, False, (0.55, 0.78, 0.95)),
 ("Hill_Mound", hill_mound, (40, 16, 30), 120, 14, False, (0.45, 0.70, 0.30)),
 ("Mountain_Flat", mountain_flat, (80, 40, 6), 16, 15, False, (0.55, 0.60, 0.75)),
 ("Arch", arch, (16, 12, 3), 100, 16, False, (0.85, 0.70, 0.45)),
 ("Bunting_Run", bunting_run, (12, 3, 0.4), 40, 17, True, (0.90, 0.35, 0.45)),
 ("Rope_Swag", rope_swag, (12, 2.5, 0.6), 60, 18, False, (0.80, 0.65, 0.40)),
 ("Cloth_Banner", cloth_banner, (6, 8, 1), 32, 19, True, (0.85, 0.30, 0.30)),
 ("Awning_Round", awning_round, (12, 3, 9), 96, 20, False, (0.90, 0.30, 0.35)),
 ("Tyre", tyre, (3, 1, 3), 96, 21, False, (0.25, 0.25, 0.27)),
 ("Boat", boat, (10, 3, 4), 140, 22, False, (0.65, 0.45, 0.28)),
 ("Skull_Panel", skull_panel, (10, 10, 1), 300, 23, False, (0.90, 0.88, 0.80)),
 ("Critter_Bird", critter_bird, (1.2, 1, 1.6), 60, 24, False, (0.35, 0.55, 0.90)),
 ("Critter_Butterfly", critter_butterfly, (1.2, 0.2, 1), 8, 25, True, (0.95, 0.60, 0.20)),
 ("Critter_Crab", critter_crab, (1.6, 0.8, 1.2), 80, 26, False, (0.90, 0.35, 0.25)),
 ("Critter_Fish", critter_fish, (1.4, 0.6, 0.4), 40, 27, False, (0.95, 0.65, 0.20)),
]

# ---------------------------------------------------------------- checks
def check(name, m, box, cap):
    n = len(m.t); used = set(i for t in m.t for i in t)
    loose = len(m.v) - len(used)
    par = list(range(len(m.v)))
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for a, b, c in m.t: par[f(a)] = f(b); par[f(b)] = f(c)
    comps = len(set(f(i) for i in used))
    keys = {}; dup = 0
    for t in m.t:
        k = tuple(sorted(t)); dup += keys.get(k, 0); keys[k] = 1
    degen = 0
    for a, b, c in m.t:
        A, B, C = Vector(m.v[a]), Vector(m.v[b]), Vector(m.v[c])
        if (B - A).cross(C - A).length < 1e-9: degen += 1
    edges = {}
    for a, b, c in m.t:
        for e in ((a, b), (b, c), (c, a)):
            k = tuple(sorted(e)); edges[k] = edges.get(k, 0) + 1
    nonman = sum(1 for v in edges.values() if v > 2)
    xs = [v[0] for v in m.v]; ys = [v[1] for v in m.v]; zs = [v[2] for v in m.v]
    size = [round(max(c) - min(c), 3) for c in (xs, ys, zs)]
    return dict(piece=name, tris=n, cap=cap, size=size, box=list(box), loose_verts=loose, components=comps, dup_faces=dup,
                degenerate=degen, edges_gt2=nonman, vol_sign=round(m.vol(), 2))

# ---------------------------------------------------------------- ripple tile
def write_ripple(path):
    W = 128; px = bytearray(W * W * 4)
    segs = []
    for (x0, y) in [(10, 20), (66, 62), (22, 104)]:
        P = [(x0, y + 7), (x0 + 24, y), (x0 + 48, y + 7)]
        segs += [(P[0], P[1]), (P[1], P[2])]
    def dist(p, a, b):
        ax, ay = a; bx, by = b; dx, dy = bx - ax, by - ay
        t = max(0, min(1, ((p[0] - ax) * dx + (p[1] - ay) * dy) / (dx * dx + dy * dy)))
        return math.hypot(p[0] - (ax + t * dx), p[1] - (ay + t * dy))
    for yy in range(W):
        for xx in range(W):
            if any(dist((xx + 0.5, yy + 0.5), a, b) <= 3.0 for a, b in segs):
                i = (yy * W + xx) * 4; px[i:i + 4] = bytes((255, 255, 255, 140))
    raw = b"".join(b"\x00" + bytes(px[y * W * 4:(y + 1) * W * 4]) for y in range(W))
    def chunk(t, d): c = struct.pack(">I", len(d)) + t + d; return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, W, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    open(path, "wb").write(png)

# ---------------------------------------------------------------- blender side
def to_blender(m, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(-v[0], v[2], v[1]) for v in m.v], [], [tuple(t) for t in m.t])
    me.update()
    for p in me.polygons: p.use_smooth = False
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.get("Kit_White") or bpy.data.materials.new("Kit_White")
    mat.diffuse_color = (1, 1, 1, 1)
    ob.data.materials.append(mat)
    return ob

def export(ob, path):
    for o in bpy.data.objects: o.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z", axis_up="Y", use_mesh_modifiers=True, mesh_smooth_type="FACE", bake_anim=False,
        add_leaf_bones=False, path_mode="COPY", embed_textures=False)

def setup_scene(w, h):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"; sc.render.resolution_x = w; sc.render.resolution_y = h; sc.render.film_transparent = False
    sc.display.render_aa = "8"
    sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "MATERIAL"; sh.show_object_outline = True
    sh.background_type = "WORLD"
    if not sc.world: sc.world = bpy.data.worlds.new("W")
    sc.world.color = (0.80, 0.88, 0.95)
    sc.render.image_settings.file_format = "PNG"
    return sc

def make_cam(ortho):
    cam = bpy.data.cameras.new("C"); cam.type = "ORTHO"; cam.ortho_scale = ortho; cam.clip_end = 2000; cam.clip_start = 0.1
    co = bpy.data.objects.new("C", cam); bpy.context.scene.collection.objects.link(co); bpy.context.scene.camera = co
    return co

def colour_mat(name, col):
    mat = bpy.data.materials.new(name); mat.diffuse_color = (col[0], col[1], col[2], 1); return mat

def render_piece(ob, name, ds, col, path):
    sc = setup_scene(720, 720); sc.display.shading.show_backface_culling = (not ds)
    ob.data.materials[0] = colour_mat("R_" + name, col)
    dims = ob.dimensions; diam = math.sqrt(dims.x ** 2 + dims.y ** 2 + dims.z ** 2)
    cam = make_cam(diam * 1.08)
    az, el = math.radians(38), math.radians(24)
    d = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    cam.location = d * 100; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam); ob.data.materials[0] = bpy.data.materials["Kit_White"]

def render_sheet(items, path, row_limit, px_w, label_size):
    """One scale for every piece; elevation view, each piece turned 30 degrees; avatar-height bar (5 studs) at the left of row 1."""
    sc = setup_scene(px_w, 100)
    rows = []; cur = []; w = 0
    for it in items:
        if cur and w + it[2][0] + 2 > row_limit: rows.append(cur); cur = []; w = 0
        cur.append(it); w += it[2][0] + 2
    rows.append(cur)
    y_cursor = 0.0; maxw = 0
    black = colour_mat("lbl", (0.1, 0.1, 0.12)); bar = colour_mat("bar", (1.0, 0.55, 0.1))
    def label(text, x, z):
        tx = bpy.data.curves.new("t", "FONT"); tx.body = text; tx.size = label_size; tx.align_x = "CENTER"
        to = bpy.data.objects.new("t", tx); to.data.materials.append(black); sc.collection.objects.link(to)
        to.rotation_euler = (PI / 2, 0, 0); to.location = (x, -0.5, z)
    for ri, r in enumerate(rows):
        rh = max(it[2][1] for it in r)
        if ri == 0: rh = max(rh, 5)
        x = 0.0
        if ri == 0:
            bm = bpy.data.meshes.new("bar")
            bm.from_pydata([(0, 0, 0), (0.8, 0, 0), (0.8, 0, 5), (0, 0, 5), (0, 1, 0), (0.8, 1, 0), (0.8, 1, 5), (0, 1, 5)], [],
                           [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (3, 2, 6, 7), (1, 5, 6, 2), (0, 3, 7, 4)])
            bm.materials.append(bar); b = bpy.data.objects.new("bar", bm); sc.collection.objects.link(b)
            b.location = (0, 0, -(y_cursor + rh)); label("5 studs", 0.4, -(y_cursor + rh) - label_size * 1.3)
            x = 2.5
        for (name, m, box, ds, col) in r:
            me = bpy.data.meshes.new(name)
            me.from_pydata([(-v[0], v[2], v[1]) for v in m.v], [], [tuple(t) for t in m.t]); me.update()
            for p in me.polygons: p.use_smooth = False
            me.materials.append(colour_mat("S_" + name, col))
            o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
            o.rotation_euler = (0, 0, math.radians(180 if name == "Mountain_Flat" else 30))
            o.location = (x + box[0] / 2, 0, -(y_cursor + rh) + box[1] / 2)
            label(name.replace("Critter_", "C_"), x + box[0] / 2, -(y_cursor + rh) - label_size * 1.3)
            x += box[0] + 2
        maxw = max(maxw, x); y_cursor += rh + label_size * 3.2
    cw, ch = maxw + 2, y_cursor + 1
    sc.render.resolution_y = int(px_w * ch / cw)
    sc.display.shading.show_backface_culling = False
    cam = make_cam(cw); co = Vector((cw / 2 - 1.0, 0, -ch / 2 + 0.5))
    el = math.radians(10); fwd = Vector((0, math.cos(el), -math.sin(el)))
    cam.location = co - fwd * 300; cam.rotation_euler = (math.radians(90) - el, 0, 0)
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)

def main():
    only = None
    for a in sys.argv:
        if a.startswith("only="): only = a[5:].split(",")
    os.makedirs(OUT, exist_ok=True); os.makedirs(REN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    write_ripple(os.path.join(OUT, "ripple.png"))
    report = []; built = []
    for (name, fn, box, cap, seed, ds, col) in PIECES:
        if only and name not in only: continue
        m = fn(random.Random(seed * 7919)); fit(m, box)
        r = check(name, m, box, cap); r["ds"] = ds; report.append(r)
        ob = to_blender(m, name)
        export(ob, os.path.join(OUT, name + ".fbx"))
        render_piece(ob, name, ds, col, os.path.join(REN, name + ".png"))
        bpy.data.objects.remove(ob)
        built.append((name, m, box, ds, col))
        print("KIT", name, r["tris"], "/", cap, r["size"], "vol", r["vol_sign"], "comp", r["components"], "dup", r["dup_faces"], "gt2", r["edges_gt2"])
    if not only:
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        render_sheet(built, os.path.join(REN, "sheet_all.png"), 130, 3200, 1.2)
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        det = [b for b in built if b[0] not in ("Hill_Mound", "Mountain_Flat", "Arch")]
        render_sheet(det, os.path.join(REN, "sheet_detail.png"), 60, 3200, 0.55)
        json.dump(report, open(os.path.join(OUT, "kit_report.json"), "w"), indent=1)
        print("TOTAL tris", sum(r["tris"] for r in report), "pieces", len(report))
main()
