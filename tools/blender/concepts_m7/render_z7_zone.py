"""P2-ART zone 7 mockup (concept, art-director 2026-12-02): a to-scale blockout of the lane end, gate 7, the Big Stomp
throat, the room, the landmarks and the moved Big Bag, theme A Dino Studs (PROVISIONAL). Headless:
  blender -b --factory-startup --python tools/blender/concepts_m7/render_z7_zone.py -- OUTDIR
Writes OUTDIR/zone7/z7_plan_raw.png (top-down ortho, lane up; compose_z7.py turns and annotates it), z7_view_gate.png,
z7_view_laneend.png, z7_view_aerial.png.
Frame: local X = world X - 206 (Zones.LANE.origin.X), local Y = world Z - 1436 (Zones.gateZ(7)), z = world Y. Every number
is from Config.Zones (M5.REGION, Z7) and the M5 design table: throat 0..30, room 30..200 and 92 wide, lane stripe 36,
walls 32, bay u 103..127 abs(v) 46..62 on the left (odd zone), hero B behind the right wall at u 160 abs(v) 60, end wall
at Y 198..200 (world 1634..1636), Big Bag plinth Y 220..260 (world 1656..1696), its hills at Y 324 and 444.
Built things are studded boxes on the 1-stud grid; ferns are smooth low-poly; creatures are plain cubes (the concepts)."""
import sys, os, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib as L

out = os.path.join(L.outdir(), "zone7")
os.makedirs(out, exist_ok=True)
S = L.mat_stud
G1, G2, BONE, LEAF, TAR, AMBER = "#CDBF7E", "#93AE5A", "#EFE6CF", "#3E7D3A", "#4A3A3E", "#F2A93A"
LANE, KERB, INK, ALARM = "#9AA3B2", "#F2F4F7", "#101820", "#FF6A00"
Z6G, Z6G2, Z6WALL, Z6ROCK, Z6STAR = "#5566C4", "#7A63D6", "#2C3A78", "#B9C0D4", "#FFE36E"
LEG, LEG2 = "#8A8F6E", "#7A7F60"


def bx(n, x0, x1, y0, y1, z0, z1, col, neon=False):
    return L.box(n, (x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), S(col, neon=neon))


def cube_box(n, x0, x1, y0, y1, z0, z1, col):
    """creature-style (cubes with edges, no studs): one edge cell per stud"""
    return L.box(n, (x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), L.mat_cube(col))


def sm(n, size, c, col, neon=False, rot=(0, 0, 0)):
    o = L.box(n, size, c, L.mat_smooth(col, neon=neon, emit=1.8))
    o.rotation_euler = tuple(math.radians(a) for a in rot)
    return o


def h(x, y):
    return ((int(x) * 73856093) ^ (int(y) * 19349663)) & 0xFFFF


def fern(x, y, s=1.0):
    for r in range(6):
        sm("frond", (0.8 * s, 8 * s, 0.3), (x, y, 2.4 * s), LEAF if r % 2 else "#4E9C47", rot=(38, 0, r * 60 + 15))
    sm("fernc", (1.2 * s, 1.2 * s, 3 * s), (x, y, 1.5 * s), "#357B40")


def build():
    L.clear()
    # ---------------- zone 6's room tail (Y -90..-2), the space zone
    bx("z6floor", -46, 46, -100, -2, -1, 0, Z6G)
    for k in range(-96, -4, 16):
        bx("z6cell", -46, -18, k, k + 8, -0.96, 0.04, Z6G2); bx("z6cell", 18, 46, k + 8, k + 16, -0.96, 0.04, Z6G2)
    for sx in (-1, 1):
        bx("z6wall", min(sx * 46, sx * 48), max(sx * 46, sx * 48), -100, -2, 0, 32, Z6WALL)
        bx("z6band", min(sx * 45.6, sx * 46), max(sx * 45.6, sx * 46), -100, -2, 9, 11, Z6ROCK)
    for (x, y) in ((-34, -60), (32, -30), (-30, -20)):
        bx("rock", x - 3, x + 3, y - 3, y + 3, 0, 3, Z6ROCK)
    for (x, y) in ((-40, -80), (38, -70), (-38, -12)):
        sm("star", (1.2, 1.2, 1.2), (x, y, 1.0), Z6STAR, neon=True)
    # ---------------- lane stripe (zone 6 tail through the throat and the room to the new end wall)
    bx("lane", -18, 18, -100, 198, -0.9, 0.1, LANE)
    for sx in (-1, 1):
        bx("kerb", min(sx * 18, sx * 19), max(sx * 18, sx * 19), -100, 198, -0.9, 0.3, KERB)
    for y in range(-90, 196, 24):
        if not (-4 < y < 32):
            bx("arrow", -1, 1, y, y + 6, 0.1, 0.2, "#FFD84A")
    # ---------------- the old end wall, cracked open (Y -2..0): bricks 4 x 4, a jagged hole round gate 7
    for x in range(-48, 48, 2):
        for z in range(0, 32, 2):
            cx, cz = x + 1, z + 1
            j = (h(x, z) % 5) - 2                                 # -2..2 studs of jag
            half = 27 - abs(cz - 13) * 0.55 + j * 1.5             # widest at mid height
            top = 29 - abs(cx) * 0.35 + j                         # a stepped V reaching near the top in the middle
            if abs(cx) < half and cz < top:
                continue
            edge = abs(cx) < half + 3 and cz < top + 3            # bricks on the break stick out a little
            bx("endwall", x, x + 2, -2 - (0.6 if edge and h(z, x) % 3 == 0 else 0), 0, z, z + 2, Z6WALL)
            if edge and h(x + 7, z + 3) % 6 == 0:                  # amber light in the crack, on the break's bricks
                bx("crackglow", x + 0.5, x + 1.5, -2.9, -2.7, z, z + 2, AMBER, neon=True)
    for (x, y, sx, sz) in ((-30, -8, 4, 2), (-25, -12, 2, 2), (27, -9, 4, 2), (22, -14, 2, 2), (-34, -5, 4, 4),
                           (31, -4, 4, 4), (-28, 4, 4, 2), (29, 6, 2, 2)):
        bx("rubble", x, x + sx, y, y + 2, 0, sz, Z6WALL)
    # ---------------- gate 7 (the standard arch, striped in the zone's two grounds)
    for sx in (-1, 1):
        for k in range(4):
            bx("pillar", sx * 20 - 2, sx * 20 + 2, -2, 2, k * 4, k * 4 + 4, G1 if k % 2 == 0 else G2)
    for k in range(11):
        bx("lintel", -22 + k * 4, -18 + k * 4, -2, 2, 16, 20, G2 if k % 2 == 0 else G1)
    # ---------------- the throat (Y 0..30): walls, floor, three Big Stomp prints
    bx("throatfloor", -18, 18, 0, 30, -1, -0.95, G1)
    for sx in (-1, 1):
        bx("throatwall", min(sx * 18, sx * 48), max(sx * 18, sx * 48), 0, 30, 0, 32, TAR)
        bx("throatband", min(sx * 18, sx * 17.6), max(sx * 18, sx * 17.6), 0, 30, 9, 11, BONE)
        bx("throatcap", min(sx * 18, sx * 20.6), max(sx * 18, sx * 20.6), 0, 30, 32, 33, BONE)
    prints = ((-18, -6, 1, 9), (-6, 6, 11, 19), (6, 18, 21, 29))
    for i, (x0, x1, y0, y1) in enumerate(prints):
        for k, yy in enumerate(range(y0, y1)):
            pass
        bx("printrim", x0, x1, y0, y1, 0.1, 0.25, INK)
        for j in range(int(x1 - x0)):
            if j % 2 == 0:
                bx("stripe", x0 + j, x0 + j + 1, y0, y0 + 1, 0.25, 0.3, ALARM); bx("stripe", x0 + j, x0 + j + 1, y1 - 1, y1, 0.25, 0.3, ALARM)
        bx("print", x0 + 1, x1 - 1, y0 + 1, y1 - 1, 0.25, 0.35, TAR)
        cx = (x0 + x1) / 2
        for t in (-3, 0, 3):
            bx("toe", cx + t - 1, cx + t + 1, y1 - 3, y1 - 1.4, 0.35, 0.45, "#3A2E32")
        bx("heel", cx - 3, cx + 3, y0 + 1.6, y1 - 3.4, 0.35, 0.45, "#3A2E32")
    # the foot coming down over print 2 (its shadow on the pad), the leg rising out of view
    FX, FY = -12, -10   # the foot over print 1 (x -18..-6, y 1..9)
    sm("shadow", (11, 7, 0.05), (FX, 5, 0.5), "#20181A")
    cube_box("foot", FX - 6, FX + 6, 1, 9, 7, 11, LEG)
    for t in (-4, 0, 4):
        cube_box("toe", FX + t - 1.5, FX + t + 1.5, -1, 1, 7, 9.5, LEG2); cube_box("nail", FX + t - 1, FX + t + 1, -2, -1, 7, 8.5, "#3A2E32")
    cube_box("leg", FX - 4, FX + 4, 2, 8, 11, 90, LEG)
    cube_box("legband", FX - 4.05, FX + 4.05, 1.95, 8.05, 22, 24, LEG2)
    # ---------------- the room (Y 30..200)
    bx("floor", -46, 46, 30, 200, -1, 0, G1)
    for (x0, x1, y0, y1) in ((-46, -24, 40, 70), (24, 46, 80, 120), (-46, -26, 150, 190), (22, 46, 168, 196)):
        bx("ground2", x0, x1, y0, y1, -0.96, 0.04, G2)
    for sx in (-1, 1):
        for (y0, y1) in (((30, 103), (127, 200)) if sx < 0 else ((30, 200),)):
            bx("wall", min(sx * 46, sx * 48), max(sx * 46, sx * 48), y0, y1, 0, 32, TAR)
            bx("band", min(sx * 45.6, sx * 46), max(sx * 45.6, sx * 46), y0, y1, 9, 11, BONE)
            bx("cap", min(sx * 46, sx * 48.6), max(sx * 46, sx * 48.6), y0, y1, 32, 33, BONE)
            for y in range(y0 + 4, y1 - 4, 16):
                bx("merlon", min(sx * 46, sx * 48.6), max(sx * 46, sx * 48.6), y, y + 6, 33, 35, BONE)
    bx("endwall7", -48, 48, 198, 200, 0, 32, TAR)
    bx("endband", -48, 48, 197.6, 198, 9, 11, BONE)
    bx("endcap", -48, 48, 198, 200.6, 32, 33, BONE)
    # the bay (left, u 103..127, 16 deep) and hero A: a ribcage arch over it, 56 to 58 tall
    bx("bayfloor", -62, -46, 103, 127, -1, 0, G2)
    bx("bayback", -64, -62, 101, 129, 0, 32, TAR)
    for (y0, y1) in ((101, 103), (127, 129)):
        bx("bayside", -64, -46, y0, y1, 0, 32, TAR)
    for j, y in enumerate(range(104, 127, 5)):
        for t in range(41):
            a = math.pi * t / 40
            x = -54 - 16 * math.cos(a)
            z = 4 + 52 * math.sin(a)
            bx("rib", round(x) - 1.5, round(x) + 1.5, y, y + 2, round(z) - 1.5, round(z) + 1.5, BONE)
    bx("spine", -56, -52, 101, 130, 55, 58, BONE)
    for y in range(102, 129, 5):
        bx("vert", -57, -51, y, y + 2, 54, 58, "#E3D8BC")
    # hero B: a stepped skull cliff behind the right wall (u 160, abs(v) 60), 72 tall, facing the gate
    for k, (w, d, z0, z1, col) in enumerate(((44, 34, 0, 16, G2), (38, 30, 16, 28, LEAF), (24, 22, 28, 38, BONE),
                                             (36, 28, 38, 58, BONE), (32, 26, 58, 66, BONE), (22, 20, 66, 72, BONE))):
        bx("skull", 60 - w / 2, 60 + w / 2, 160 - d / 2, 160 + d / 2, z0, z1, col)
    for sx in (-1, 1):
        bx("socket", 60 + sx * 8 - 5, 60 + sx * 8 + 5, 145.6, 146.2, 44, 54, TAR)
        bx("socketglow", 60 + sx * 8 - 2, 60 + sx * 8 + 2, 145.2, 145.6, 47, 51, AMBER, neon=True)
    bx("nose", 58, 62, 145.6, 146.2, 39, 43, TAR)
    for x in range(50, 70, 4):
        bx("tooth", x, x + 2, 148.4, 149.4, 32, 39, BONE)
    bx("jawgap", 48, 72, 148.6, 149, 30, 32, TAR)
    # stepped fern hills behind both side walls, and the far hills (the Big Bag's, moved)
    for sx in (-1, 1):
        for (yc, w) in ((50, 40), (150, 46), (200, 34)) if sx < 0 else ((60, 36), (110, 40), (210, 40)):
            for k, (ww, hh) in enumerate(((w, 14), (w - 10, 12), (w - 20, 10))):
                x0 = sx * (60 + (w - ww) / 2)
                bx("hill", min(x0, x0 + sx * ww * 0.9), max(x0, x0 + sx * ww * 0.9), yc - ww / 2, yc + ww / 2,
                   sum(q[1] for q in ((w, 14), (w - 10, 12), (w - 20, 10))[:k]),
                   sum(q[1] for q in ((w, 14), (w - 10, 12), (w - 20, 10))[:k + 1]), G2 if k % 2 == 0 else LEAF)
    for (yc, w, hh) in ((324, 120, 60), (444, 160, 90)):
        for k in range(4):
            ww = w - k * w / 5
            bx("farhill", -ww / 2, ww / 2, yc - ww / 3, yc + ww / 3, k * hh / 4, (k + 1) * hh / 4, G2 if k % 2 == 0 else LEAF)
    bx("outerground", -260, 260, 200, 520, -1.2, -0.2, G2)
    bx("outerground2", -260, -48, -100, 200, -1.2, -0.2, G2)
    bx("outerground3", 48, 260, -100, 200, -1.2, -0.2, G2)
    # ---------------- the Big Bag, moved 200 studs (plinth Y 220..260): the BuildSkyline parts, shifted
    def bb(n, x0, x1, u0, u1, y0, y1, col):
        bx(n, x0 - 206, x1 - 206, y0 + 220, y1 + 220, u0, u1, col)
    bb("Plinth", 186, 244, -1, 4, 0, 40, "#C9CED8")
    bb("Post", 232, 240, 4, 104, 16, 24, "#1F6FD6")
    bb("Beam", 198, 240, 104, 112, 16, 24, "#1F6FD6")
    for i, u in enumerate((100, 94, 88)):
        bb("Chain", 204, 208, u, u + 4, 18, 22, INK)
    bb("BagTop", 198, 214, 84, 88, 12, 28, KERB)
    bb("BagUpper", 195, 217, 70, 84, 9, 31, "#E02A2A")
    bb("BagSeam", 195, 217, 62, 70, 9, 31, "#C92424")
    bb("BagLower", 195, 217, 48, 62, 9, 31, "#E02A2A")
    bb("BagBase", 198, 214, 44, 48, 12, 28, "#E02A2A")
    bb("Brace", 224, 232, 96, 104, 16, 24, "#1F6FD6")
    bb("PostCap", 232, 240, 112, 116, 16, 24, KERB)
    # ---------------- shoulder dressing (outside the lane, against the walls: keep-outs stay small)
    for (x, y, s) in ((-40, 38, 1.2), (40, 44, 1.0), (-38, 92, 1.3), (39, 140, 1.2), (-40, 180, 1.1), (40, 188, 1.3),
                      (-28, 34, 0.8), (30, 70, 0.9), (-36, 132, 0.9), (34, 100, 0.8)):
        fern(x, y, s)
    for (x0, x1, y0, y1, cubes) in ((-44, -30, 60, 72, ((-40, 64), (-35, 69))), (28, 42, 150, 160, ((32, 153), (38, 157))),
                                    (26, 40, 34, 42, ((30, 38),))):
        bx("tarpool", x0, x1, y0, y1, 0, 0.4, TAR)
        for (cx, cy) in cubes:
            sm("amber", (1.4, 1.4, 1.4), (cx, cy, 1.0), AMBER, neon=True)
    for (x, y) in ((-42, 116), (41, 76), (42, 176)):
        for k in range(4):
            a = k * 0.5
            bx("bonepile", x - 3 + k, x + 3 - k, y - 2, y + 2, k * 1.0, k * 1.0 + 1, BONE)
    # ---------------- roaming creatures (the concepts at true size)
    for (cid, x, y, rz) in (("concept_z7_t1", -10, 62, 15), ("concept_z7_t1b", 24, 52, -20), ("concept_z7_t4", 12, 100, -10),
                            ("concept_z7_t2", -18, 120, 20), ("concept_z7_t5", -22, 160, 25), ("concept_z7_t4b", 26, 176, -30),
                            ("concept_z7_t3b", 6, 146, 0)):
        L.voxels(L.load(os.path.join(L.HERE, cid + ".json")), cid, loc=(x, y, 0), rotz=rz)


def render_all():
    # plan: top-down ortho, lane up. Image 1600 x 2400 covers X -110..110, Y -50..280 (7.27 px a stud)
    build()
    L.setup(1600, 2400, sun_energy=3.0, sun_rot=(30, 10, -40))
    L.camera((0, 115, 0), 0, 89.9, 600, lens=50, ortho=330)
    L.render(os.path.join(out, "z7_plan_raw.png"))
    # the view from the gate into the room (player's camera, a little above and behind the avatar)
    build()
    L.setup(1600, 900, sun_energy=3.2)
    L.avatar((3, 12, 0))
    L.camera((4, 120, 8), 0, 2.4, 118, lens=22)
    L.render(os.path.join(out, "z7_view_gate.png"))
    # the lane end from zone 6: the wall cracked open on gate 7
    build()
    L.setup(1600, 900, sun_energy=3.2)
    L.avatar((5, -42, 0))
    L.camera((0, 40, 13), 0, 1.0, 102, lens=24)
    L.render(os.path.join(out, "z7_view_laneend.png"))
    # aerial
    build()
    L.setup(1600, 900, sun_energy=3.2)
    L.camera((0, 110, 6), 32, 30, 360, lens=40)
    L.render(os.path.join(out, "z7_view_aerial.png"))


render_all()
print("DONE")
