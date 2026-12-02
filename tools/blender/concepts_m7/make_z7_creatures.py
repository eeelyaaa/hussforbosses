"""P2-ART (art-director, 2026-12-02): concept voxel data for Zone 7's ten creatures (theme A, Dino Studs, PROVISIONAL)
and the red panda special, in build_boss's JSON format, written next to this script as concept_<id>.json.
  python tools/blender/concepts_m7/make_z7_creatures.py          (plain python, no Blender)
Reuses the M6 spec helper (tools/blender/m6a_specs.Cr: box / seg / ball / cyl / path / face) but saves HERE, never into
tools/blender/bosses/ and never touches the atlas. Coordinates as every boss: cube indices, x across centred (+x is the
FistL side; mirror x -> -x-1), y depth (front = -y), z up, feet at z 0.
CONCEPT DATA: silhouette, colours, groups and rough pivots are the art-director's; the modeler-3d rebuilds cube by cube
to the rig, the triangle budget and the guard and impact renders (style guide s5). Sheets: requirements/m7-zone7-creatures.md."""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from m6a_specs import Cr, S  # noqa: E402  (pure python; its own main is guarded)


class C7(Cr):
    def save(s):
        d = s.d
        d["_doc"] = d["_doc"] + " CONCEPT (P2-ART, 2026-12-02), tools/blender/concepts_m7/make_z7_creatures.py."
        if not d["neon"]:
            d.pop("neon")
        p = os.path.join(HERE, d["id"] + ".json")
        json.dump(d, open(p, "w"), indent=0)
        return p


def groups(c, *gp):
    for g, p in gp:
        c.grp(g, p)


# ----------------------------------------------------------------------------------------------- tier 1 Common (0.20)
def nip_raptor():
    c = C7("concept_z7_t1", 0.20, 21, "Nip Raptor (z7_t1, Common, zone 7 anchor, biped with legs): small, leaning "
           "forward, long stiff tail, big head; mustard with fern-green bands.")
    c.pal(m1="#E0AE3E", m2="#D19E32", m3="#EBBE55", st="#3E7D3A", st2="#35703A", bel="#EFE6CF", claw="#F4EAD2")
    mus = S(("m1", 3), ("m2", 2), ("m3", 1))
    groups(c, ("Body", (0, 0, 0)), ("LegL", (3, 1, 8)), ("LegR", (-3, 1, 8)), ("Head", (0, -5, 14)),
           ("FistL", (4, -6, 11)), ("FistR", (-4, -6, 11)))
    c.box("Body", 0, -5, 7, 4, 6, 13, mus, m=True)
    c.box("Body", 0, -7, 8, 3, -5, 13, mus, m=True)
    c.box("Body", 0, -7, 12, 3, -4, 15, mus, m=True)
    c.seg("Body", (0, 5, 10.5), (0, 13, 12), 2.4, mus)
    c.seg("Body", (0, 13, 12), (0, 21, 13), 1.5, mus)
    c.seg("Body", (0, 21, 13), (0, 25, 13.5), 0.9, mus)
    c.box("Body", 0, -7, 7, 3, 4, 9, "bel", m=True, paint=True)
    for y in (-2, 2, 6, 10, 14, 18, 22):
        c.box("Body", -5, y, 11, 5, y + 1, 16, ["st", "st2"], paint=True)
    c.box("LegL", 2, -1, 4, 5, 4, 9, mus, m=True, mg="LegR")
    c.box("LegL", 2, 1, 1, 5, 4, 5, mus, m=True, mg="LegR")
    c.box("LegL", 1, -3, 0, 5, 3, 1, "m2", m=True, mg="LegR")
    for x in (1, 3):
        c.box("LegL", x, -4, 0, x + 1, -3, 1, "claw", m=True, mg="LegR")
    c.box("Head", 0, -14, 13, 4, -5, 20, mus, m=True)
    c.box("Head", 0, -12, 20, 3, -6, 21, mus, m=True)
    c.box("Head", 0, -12, 20, 1, -6, 21, ["st"], m=True, paint=True)
    c.face("Head", -14, 1, 16, 3, 13, 15, pupil="v")
    c.seg("FistL", (3, -6, 11), (4, -8, 10), 1.0, mus, m=True, mg="FistR")
    c.box("FistL", 3, -12, 7, 7, -8, 11, mus, m=True, mg="FistR")
    c.box("FistL", 3, -9, 7, 7, -8, 11, "st", m=True, mg="FistR", paint=True)
    return c


def munch_fern():
    c = C7("concept_z7_t1b", 0.20, 22, "Munch Fern (z7_t1b, Common, squat, P2-ART2 at Common size): a prehistoric "
           "snapping plant. Clam trap head on a stalk, cream spike-teeth, leaf fists, root-ball feet. Not an animal.")
    c.pal(fern="#3E8E4A", fern2="#4FA052", fern3="#357B40", trap="#C23B5A", trap2="#AE3350", inside="#F6C6D2",
          spike="#F2EAD0", stalk="#6C9A3A", stalk2="#5E8A32", root="#5A4636", root2="#4A3A2E", moss="#B7C96A")
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, 2, 9)), ("Sig", (0, 2, 13)), ("FistL", (2, 0, 7)), ("FistR", (-2, 0, 7)))
    c.cyl("Body", "z", 0, 0, 3.8, 0, 3, ["root", "root2"])
    c.cyl("Body", "z", 0, 0, 4.5, 3, 4, ["moss"])
    c.box("Body", 2, -5, 0, 4, -3, 1, "root2", m=True)
    c.cyl("Body", "z", 0, 0, 1.8, 4, 9, ["stalk", "stalk2"])
    c.seg("Body", (0, 2, 7), (-3, 6, 14), 0.8, ["fern2", "fern3"])
    c.seg("Body", (0, 2, 7), (3, 6, 13), 0.8, ["fern2", "fern3"])
    c.box("Head", 0, -6, 8, 5, 3, 11, ["trap", "trap2"], m=True)
    c.box("Head", 0, -6, 10, 5, 0, 11, "inside", m=True, paint=True)
    c.box("Head", 0, 1, 11, 4, 3, 14, ["fern", "fern3"], m=True)
    c.box("Sig", 0, -7, 13, 5, 2, 17, ["trap", "trap2"], m=True)
    c.box("Sig", 0, -7, 13, 5, 0, 14, "inside", m=True, paint=True)
    c.box("Sig", 0, -7, 17, 4, 1, 18, ["fern", "fern2"], m=True)
    for x in (0, 2, 4):
        c.box("Head", x, -7, 10, x + 1, -6, 12, "spike", m=True)
    for x in (1, 3):
        c.box("Sig", x, -8, 12, x + 1, -7, 14, "spike", m=True)
    c.box("Sig", 1, -6, 18, 4, -3, 21, "white", m=True)
    c.box("Sig", 1, -6, 18, 2, -5, 20, "ink", m=True, paint=True)
    c.box("Sig", 1, -7, 21, 5, -5, 22, "fern3", m=True)
    c.box("Sig", 1, -7, 20, 2, -6, 21, "fern3", m=True)
    c.seg("FistL", (1.5, 0, 6.5), (5, -1, 7), 1.0, ["fern", "fern2"], m=True, mg="FistR")
    c.box("FistL", 4, -4, 4, 8, 0, 9, ["fern", "fern2", "fern3"], m=True, mg="FistR")
    c.box("FistL", 4, -4, 6, 8, -3, 7, "stalk", m=True, mg="FistR", paint=True)
    return c


# ----------------------------------------------------------------------------------------------- tier 2 Uncommon (0.22)
def bonk_dome():
    c = C7("concept_z7_t2", 0.22, 26, "Bonk Dome (z7_t2, Uncommon, charger): a thick round bone dome of a skull like "
           "a helmet, short arms with big fists; violet with a bone dome.")
    c.pal(v1="#8A6CB8", v2="#7C5FA9", v3="#9878C4", bel="#D9C8EE", dome="#EFE6CF", dome2="#E3D8BC", frk="#4A3A3E",
          knob="#CDBF7E", beak="#4A3A3E")
    vio = S(("v1", 3), ("v2", 2), ("v3", 1))
    groups(c, ("Body", (0, 0, 0)), ("LegL", (3, 1, 8)), ("LegR", (-3, 1, 8)), ("Head", (0, -4, 16)),
           ("FistL", (6, -3, 13)), ("FistR", (-6, -3, 13)))
    c.box("LegL", 2, -1, 2, 6, 4, 9, vio, m=True, mg="LegR")
    c.box("LegL", 1, -3, 0, 6, 4, 2, "v2", m=True, mg="LegR")
    for x in (1, 4):
        c.box("LegL", x, -4, 0, x + 1, -3, 1, "dome", m=True, mg="LegR")
    c.box("Body", 0, -4, 8, 6, 7, 17, vio, m=True)
    c.box("Body", 0, -4, 9, 4, -3, 16, "bel", m=True, paint=True)
    c.seg("Body", (0, 7, 11), (0, 13, 9), 2.2, vio)
    c.seg("Body", (0, 13, 9), (0, 18, 7), 1.3, vio)
    c.box("Head", 0, -6, 14, 3, -3, 18, vio, m=True)
    c.box("Head", 0, -13, 12, 5, -5, 19, vio, m=True)
    c.ball("Head", 0, -9, 21, 5.6, S(("dome", 3), ("dome2", 1)))
    for (x, y, z) in ((1, -12, 22), (3, -8, 25), (4, -5, 21), (0, -6, 25), (2, -11, 19)):
        c.box("Head", x, y, z, x + 1, y + 2, z + 1, "frk", m=True, paint=True)
    for (y, z) in ((-12, 16), (-8, 16), (-5, 17)):
        c.box("Head", 5, y, z, 6, y + 1, z + 1, "knob", m=True)
    c.face("Head", -13, 1, 14, 0, 0, 0, pupil="v", brow=False)
    c.box("Head", 0, -15, 14, 3, -13, 15, "beak", m=True)
    c.box("Head", 0, -14, 12, 2, -13, 13, "beak", m=True)
    c.box("Head", 0, -14, 13, 2, -13, 14, "pink", m=True)
    c.box("FistL", 6, -3, 12, 7, -1, 14, vio, m=True, mg="FistR")
    c.box("FistL", 6, -8, 9, 10, -3, 13, ["v1", "v2"], m=True, mg="FistR")
    c.box("FistL", 6, -9, 9, 10, -8, 13, "bel", m=True, mg="FistR")
    return c


def swoop_ptero():
    c = C7("concept_z7_t2b", 0.22, 24, "Swoop Ptero (z7_t2b, Uncommon, flyer): wide angular wings, a long crest "
           "behind the head, a long beak; sky blue with an amber crest.")
    c.pal(s1="#5E9AD6", s2="#5088C8", s3="#6CA8E0", bel="#EFE6CF", mem="#CFE6F5", mem2="#B8D8EE", crest="#F2A93A",
          crest2="#E0952A", beak="#F4EAD2", claw="#4A3A3E")
    sky = S(("s1", 3), ("s2", 2), ("s3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, -1, 14)), ("WingL", (3, 1, 14)), ("WingR", (-3, 1, 14)),
           ("FistL", (9, -1, 19)), ("FistR", (-9, -1, 19)))
    c.box("Body", 1, -1, 2, 3, 2, 6, sky, m=True)
    c.box("Body", 1, -3, 0, 4, 2, 2, "claw", m=True)
    c.box("Body", 0, -3, 5, 4, 4, 15, sky, m=True)
    c.box("Body", 0, -3, 6, 3, -2, 14, "bel", m=True, paint=True)
    c.box("Head", 0, -7, 14, 3, 1, 20, sky, m=True)
    c.box("Head", 0, 0, 18, 1, 6, 20, "crest", m=True)
    c.box("Head", 0, 4, 20, 1, 9, 22, "crest", m=True)
    c.box("Head", 0, 7, 22, 1, 11, 24, "crest2", m=True)
    c.box("Head", 0, -15, 16, 2, -7, 17, "beak", m=True)
    c.box("Head", 0, -13, 14, 1, -7, 15, "beak", m=True)
    c.box("Head", 0, -12, 15, 1, -7, 16, "pink", m=True)
    c.face("Head", -7, 0, 17, 0, 0, 0, pupil="dot")
    for (x0, x1, z0, z1) in ((3, 8, 11, 20), (8, 12, 12, 21), (12, 16, 14, 22), (16, 20, 16, 23), (20, 23, 19, 23)):
        c.box("WingL", x0, 0, z0, x1, 2, z1, ["mem", "mem2"], m=True, mg="WingR")
    c.box("WingL", 3, -1, 20, 21, 1, 22, sky, m=True, mg="WingR")
    c.box("FistL", 7, -5, 17, 11, -1, 23, ["s1", "s2"], m=True, mg="FistR")
    c.box("FistL", 7, -6, 18, 8, -5, 20, "claw", m=True, mg="FistR")
    c.box("FistL", 9, -6, 18, 10, -5, 20, "claw", m=True, mg="FistR")
    return c


# ----------------------------------------------------------------------------------------------- tier 3 Rare (0.26)
def club_tail():
    c = C7("concept_z7_t3", 0.26, 25, "Club Tail (z7_t3, Rare, tailed striker): low, an armoured back of square bone "
           "plates, a brick club on the tail; charcoal with bone plates and a rust band on the club.")
    c.pal(c1="#5A4A4E", c2="#4E4044", c3="#66565A", pl="#EFE6CF", pl2="#E3D8BC", club="#3A2E32", band="#B5563C")
    ch = S(("c1", 3), ("c2", 2), ("c3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, -7, 8)), ("FistL", (7, -5, 8)), ("FistR", (-7, -5, 8)),
           ("LegL", (6, 8, 6)), ("LegR", (-6, 8, 6)), ("TailA", (0, 11, 10)), ("TailB", (0, 17, 15)))
    c.box("Body", 0, -6, 4, 8, 11, 12, ch, m=True)
    c.box("Body", 0, -5, 12, 7, 10, 13, ch, m=True)
    for yy in (-5, -2, 1, 4, 7):
        for xx in (0, 3):
            c.box("Body", xx, yy, 13, xx + 2, yy + 2, 14, ["pl", "pl2"], m=True)
        c.box("Body", 8, yy, 8, 9, yy + 2, 11, ["pl", "pl2"], m=True)
        c.box("Body", 8, yy, 11, 10, yy + 1, 12, "pl", m=True)
    c.box("LegL", 5, 6, 0, 8, 10, 5, ch, m=True, mg="LegR")
    c.box("FistL", 5, -5, 3, 8, -2, 7, ch, m=True, mg="FistR")
    c.box("FistL", 6, -11, 0, 11, -4, 6, ["c1", "c2"], m=True, mg="FistR")
    for x in (6, 8, 10):
        c.box("FistL", x, -12, 0, x + 1, -11, 2, "pl", m=True, mg="FistR")
    c.box("Head", 0, -13, 4, 4, -6, 10, ch, m=True)
    c.box("Head", 0, -14, 10, 5, -8, 11, ["pl", "pl2"], m=True)
    c.face("Head", -13, 1, 6, 3, 4, 6, pupil="v", brow=False)
    c.box("Head", 2, -14, 9, 4, -13, 10, "ink", m=True)
    c.box("Head", 1, -14, 8, 2, -13, 9, "ink", m=True)
    c.seg("TailA", (0, 11, 9), (0, 17, 15), 2.6, ch)
    c.box("TailA", 1, 12, 12, 3, 14, 13, "pl", m=True)
    c.seg("TailB", (0, 17, 15), (0, 19, 20), 2.0, ch)
    c.box("TailB", 0, 17, 19, 4, 24, 25, "club", m=True)
    c.box("TailB", 4, 18, 20, 5, 23, 24, "pl", m=True)
    c.box("TailB", 0, 18, 25, 3, 23, 26, "pl", m=True)
    c.box("TailB", 0, 17, 19, 4, 18, 25, "band", m=True, paint=True)
    return c


def sail_back():
    c = C7("concept_z7_t3b", 0.26, 29, "Sail Back (z7_t3b, Rare, biped with legs): a tall fan sail down the spine "
           "that flashes before each attack; slate blue with an amber-and-orange sail.", neon=["sg"])
    c.pal(b1="#4C6DB0", b2="#4262A3", b3="#5878BC", bel="#EFE6CF", s1="#F2A93A", s2="#E8833A", sp="#4A3A3E",
          sg="#FFC45A")
    bl = S(("b1", 3), ("b2", 2), ("b3", 1))
    groups(c, ("Body", (0, 0, 0)), ("LegL", (3, 1, 8)), ("LegR", (-3, 1, 8)), ("Head", (0, -3, 16)),
           ("Sig", (0, 2, 17)), ("FistL", (5, -2, 14)), ("FistR", (-5, -2, 14)))
    c.box("LegL", 2, -1, 3, 6, 4, 9, bl, m=True, mg="LegR")
    c.box("LegL", 2, 0, 1, 5, 3, 3, bl, m=True, mg="LegR")
    c.box("LegL", 1, -3, 0, 6, 3, 1, "b2", m=True, mg="LegR")
    for x in (1, 4):
        c.box("LegL", x, -4, 0, x + 1, -3, 1, "bel", m=True, mg="LegR")
    c.box("Body", 0, -4, 8, 5, 6, 17, bl, m=True)
    c.box("Body", 0, -4, 9, 4, -3, 16, "bel", m=True, paint=True)
    c.seg("Body", (0, 6, 10), (0, 13, 6), 2.2, bl)
    c.seg("Body", (0, 13, 6), (0, 19, 3), 1.3, bl)
    c.box("Head", 0, -11, 14, 4, -3, 20, bl, m=True)
    c.face("Head", -11, 1, 16, 3, 14, 16, pupil="v")
    cols = [(-3, -1, 22), (-1, 1, 26), (1, 3, 29), (3, 5, 28), (5, 7, 24)]
    for i, (y0, y1, top) in enumerate(cols):
        c.box("Sig", 0, y0, 17, 1, y1, top, "s1" if i % 2 == 0 else "s2", m=True)
        c.box("Sig", 0, y0, top - 1, 1, y1, top, "sg", m=True, paint=True)
    for y in (-1, 2, 5):
        c.box("Sig", 0, y, 17, 1, y + 1, 28, "sp", m=True, paint=True)
    c.seg("FistL", (5, -2, 14), (6, -5, 12), 1.1, bl, m=True, mg="FistR")
    c.box("FistL", 5, -10, 9, 10, -5, 14, ["b1", "b3"], m=True, mg="FistR")
    c.box("FistL", 5, -10, 13, 10, -9, 14, "bel", m=True, mg="FistR")
    return c


# ----------------------------------------------------------------------------------------------- tier 4 Epic (0.26)
def triple_horn():
    c = C7("concept_z7_t4", 0.26, 30, "Triple Horn (z7_t4, Epic, charger): a frill like a shield with amber spots, "
           "three bone horns, a hooked beak; rose with a bone frill.")
    c.pal(r1="#C46F8F", r2="#B5637F", r3="#D07E9C", bel="#F2D9E2", fr="#EFE6CF", fr2="#E3D8BC", rim="#4A3A3E",
          horn="#F4EAD2", beak="#4A3A3E", spot="#F2A93A")
    ro = S(("r1", 3), ("r2", 2), ("r3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, -6, 14)), ("FistL", (6, -3, 12)), ("FistR", (-6, -3, 12)),
           ("LegL", (6, 12, 12)), ("LegR", (-6, 12, 12)))
    c.box("Body", 0, -4, 8, 8, 16, 20, ro, m=True)
    c.box("Body", 0, -2, 20, 7, 13, 22, ro, m=True)
    c.box("Body", 0, -4, 8, 6, 16, 10, "bel", m=True, paint=True)
    c.seg("Body", (0, 16, 14), (0, 24, 10), 2.4, ro)
    c.seg("Body", (0, 24, 10), (0, 28, 8), 1.2, ro)
    c.box("LegL", 4, 10, 0, 8, 15, 10, ro, m=True, mg="LegR")
    c.box("FistL", 5, -3, 4, 8, 1, 12, ro, m=True, mg="FistR")
    c.box("FistL", 4, -6, 0, 10, 2, 5, ["r1", "r2"], m=True, mg="FistR")
    for x in (4, 6, 8):
        c.box("FistL", x, -7, 0, x + 1, -6, 2, "horn", m=True, mg="FistR")
    c.box("Head", 0, -14, 7, 5, -4, 17, ro, m=True)
    c.box("Head", 0, -5, 12, 11, -3, 26, ["fr", "fr2"], m=True)
    c.box("Head", 0, -5, 26, 9, -3, 28, ["fr", "fr2"], m=True)
    c.box("Head", 0, -5, 28, 6, -3, 30, ["fr", "fr2"], m=True)
    for (x0, x1, z0, z1) in ((11, 12, 13, 26), (9, 11, 26, 27), (9, 10, 27, 29), (6, 9, 29, 30), (0, 6, 30, 31)):
        c.box("Head", x0, -5, z0, x1, -3, z1, "rim", m=True)
    for (x, z) in ((7, 20), (3, 24), (8, 14)):
        c.box("Head", x, -5, z, x + 2, -4, z + 2, "spot", m=True, paint=True)
    c.seg("Head", (3.5, -13, 16), (4.5, -21, 22), 1.1, "horn", m=True)
    c.seg("Head", (0, -14, 11), (0, -17, 14), 1.0, "horn")
    c.face("Head", -14, 1, 12, 0, 0, 0, pupil="v")
    c.box("Head", 0, -16, 9, 3, -14, 11, "beak", m=True)
    c.box("Head", 0, -15, 7, 2, -14, 8, "beak", m=True)
    c.box("Head", 0, -15, 8, 2, -14, 9, "pink", m=True)
    return c


def spike_stego():
    c = C7("concept_z7_t4b", 0.26, 29, "Spike Stego (z7_t4b, Epic, tailed striker): a double row of upright bone plates "
           "with amber tips that rattle like dominoes, four tail spikes; forest green.", neon=["tip"])
    c.pal(g1="#3F7F4E", g2="#357045", g3="#4A8E58", bel="#CDE3B8", pl="#EFE6CF", pl2="#E3D8BC", tip="#F7B548",
          sp="#F4EAD2")
    gr = S(("g1", 3), ("g2", 2), ("g3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, -9, 10)), ("FistL", (6, -4, 9)), ("FistR", (-6, -4, 9)),
           ("LegL", (6, 10, 10)), ("LegR", (-6, 10, 10)), ("TailA", (0, 14, 13)), ("TailB", (0, 21, 15)))
    c.box("Body", 0, -6, 6, 7, 14, 16, gr, m=True)
    c.box("Body", 0, -3, 16, 6, 11, 19, gr, m=True)
    c.box("Body", 0, 0, 19, 5, 8, 20, gr, m=True)
    c.box("Body", 0, -6, 6, 6, 14, 8, "bel", m=True, paint=True)
    for (y, h) in ((-5, 3), (-2, 5), (1, 8), (4, 9), (7, 7), (10, 4)):
        c.box("Body", 1, y, 16, 2, y + 2, 19 + h, ["pl", "pl2"], m=True)
        c.box("Body", 1, y, 18 + h, 2, y + 2, 19 + h, "tip", m=True, paint=True)
    c.box("LegL", 4, 8, 0, 7, 13, 7, gr, m=True, mg="LegR")
    c.box("FistL", 4, -5, 3, 7, -2, 8, gr, m=True, mg="FistR")
    c.box("FistL", 4, -9, 0, 9, -2, 5, ["g1", "g2"], m=True, mg="FistR")
    for x in (4, 6, 8):
        c.box("FistL", x, -10, 0, x + 1, -9, 2, "sp", m=True, mg="FistR")
    c.box("Head", 0, -14, 6, 3, -6, 12, gr, m=True)
    c.face("Head", -14, 0, 8, 2, 6, 8, pupil="dot")
    c.seg("TailA", (0, 14, 12), (0, 21, 15), 2.4, gr)
    c.seg("TailB", (0, 21, 15), (0, 27, 18), 1.7, gr)
    for (y, x0) in ((23, 1), (26, 1)):
        c.box("TailB", x0, y, 18, x0 + 1, y + 1, 21, "sp", m=True)
        c.box("TailB", x0 + 1, y, 20, x0 + 2, y + 1, 23, "sp", m=True)
        c.box("TailB", x0 + 1, y, 22, x0 + 2, y + 1, 23, "tip", m=True, paint=True)
    return c


# ----------------------------------------------------------------------------------------------- tier 5, 6
def tower_neck():
    c = C7("concept_z7_t5", 0.30, 36, "Tower Neck (z7_t5, Legendary, rearing swayer): a very long neck, a small "
           "head high above the fight, pillar legs with block feet; teal with navy spots and an amber ridge.",
           neon=["amb"])
    c.pal(t1="#2E8C8A", t2="#287C7A", t3="#3A9C98", bel="#EFE6CF", spt="#24506E", amb="#F7B548")
    te = S(("t1", 3), ("t2", 2), ("t3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Upper", (0, -6, 16)), ("Head", (0, -11, 30)), ("FistL", (6, -4, 12)),
           ("FistR", (-6, -4, 12)), ("LegL", (6, 12, 12)), ("LegR", (-6, 12, 12)))
    c.box("Body", 0, -6, 8, 9, 14, 19, te, m=True)
    c.box("Body", 0, -4, 19, 8, 12, 21, te, m=True)
    c.box("Body", 0, -6, 8, 7, 14, 10, "bel", m=True, paint=True)
    for (y, z) in ((-2, 12), (4, 15), (9, 11), (2, 9), (11, 16)):
        c.box("Body", 8, y, z, 9, y + 2, z + 2, "spt", m=True, paint=True)
    c.seg("Body", (0, 14, 14), (0, 24, 10), 3.0, te)
    c.seg("Body", (0, 24, 10), (0, 32, 6), 1.8, te)
    c.seg("Body", (0, 32, 6), (0, 37, 4), 1.0, te)
    for y in (-2, 3, 8):
        c.box("Body", 0, y, 21, 1, y + 2, 22, "amb", m=True)
    c.box("LegL", 5, 9, 0, 9, 14, 9, te, m=True, mg="LegR")
    c.box("LegL", 4, 8, 0, 10, 15, 2, "t2", m=True, mg="LegR")
    c.box("FistL", 5, -5, 6, 9, -1, 12, te, m=True, mg="FistR")
    c.box("FistL", 4, -8, 0, 11, 1, 6, ["t1", "t2"], m=True, mg="FistR")
    for x in (4, 6, 8, 10):
        c.box("FistL", x, -9, 0, x + 1, -8, 2, "bel", m=True, mg="FistR")
    c.seg("Upper", (0, -4, 17), (0, -7, 24), 3.0, te)
    c.seg("Upper", (0, -7, 24), (0, -9, 31), 2.4, te)
    for (y, z) in ((-5, 23), (-7, 27)):
        c.box("Upper", 2, y, z, 3, y + 2, z + 2, "spt", m=True, paint=True)
    c.box("Upper", 0, -6, 25, 1, -5, 26, "amb", m=True)
    c.box("Head", 0, -15, 30, 3, -7, 36, te, m=True)
    c.face("Head", -15, 0, 32, 2, 30, 32, pupil="dot")
    return c


def rumble_rex():
    c = C7("concept_z7_t6", 0.40, 37, "Rumble Rex (z7_t6, Mythic, biped): a huge head and tail, tiny arms in "
           "oversized red boxing gloves, amber Neon back spikes; burnt orange with dark bands.", neon=["amb"])
    c.pal(x1="#D2692E", x2="#C25C26", x3="#DE7838", bel="#F2DDB0", st="#6B3A24", glv="#E02A2A", glv2="#C92424",
          cuff="#FFFFFF", amb="#F7B548", claw="#F4EAD2")
    org = S(("x1", 3), ("x2", 2), ("x3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, -3, 23)), ("FistL", (6, -5, 19)), ("FistR", (-6, -5, 19)),
           ("LegL", (5, 1, 13)), ("LegR", (-5, 1, 13)))
    c.box("LegL", 3, -3, 7, 9, 6, 15, org, m=True, mg="LegR")
    c.box("LegL", 4, 0, 2, 8, 5, 8, org, m=True, mg="LegR")
    c.box("LegL", 3, -5, 0, 9, 5, 2, "x2", m=True, mg="LegR")
    for x in (3, 5, 7):
        c.box("LegL", x, -6, 0, x + 1, -5, 1, "claw", m=True, mg="LegR")
    c.box("Body", 0, -5, 12, 7, 9, 25, org, m=True)
    c.box("Body", 0, -7, 15, 5, -5, 23, org, m=True)
    c.box("Body", 0, -7, 13, 4, -4, 24, "bel", m=True, paint=True)
    c.seg("Body", (0, 9, 17), (0, 20, 13), 4.2, org)
    c.seg("Body", (0, 20, 13), (0, 30, 9), 2.8, org)
    c.seg("Body", (0, 30, 9), (0, 38, 6), 1.6, org)
    for y in (2, 6, 10, 14, 18, 22, 26, 30):
        c.box("Body", -8, y, 14, 8, y + 1, 30, "st", paint=True)
    c.box("Body", 0, -6, 22, 5, 0, 28, org, m=True)
    c.box("Head", 0, -19, 22, 7, -2, 35, org, m=True)
    c.box("Head", 0, -16, 35, 5, -5, 36, org, m=True)
    c.box("Head", 0, -18, 21, 6, -4, 22, "x2", m=True)
    c.box("Head", 7, -12, 26, 8, -4, 33, "st", m=True, paint=True)
    c.face("Head", -19, 2, 29, 6, 22, 28, pupil="v", fangs=True)
    for (y, z) in ((-14, 36), (-9, 36), (-3, 28), (1, 25), (5, 25)):
        c.box("Body" if y > -2 else "Head", 0, y, z, 1, y + 2, z + 2, "amb", m=True)
    c.seg("FistL", (6, -6, 19), (7, -9, 17), 1.0, org, m=True, mg="FistR")
    c.box("FistL", 6, -14, 13, 11, -8, 19, ["glv", "glv2"], m=True, mg="FistR")
    c.box("FistL", 6, -9, 13, 11, -8, 19, "cuff", m=True, mg="FistR", paint=True)
    c.box("FistL", 5, -12, 15, 6, -10, 17, "glv", m=True, mg="FistR")
    return c


# ----------------------------------------------------------------------------------------------- the red panda special
def rascal_ringtail():
    c = C7("concept_sp_scrap", 0.26, 23, "Rascal Ringtail (sp_scrap, day-7 special, the runner; biped with the "
           "tailed striker's tail groups): small round russet body, oversized taped cream mitts, a thick ringed tail as "
           "long as the body, round ears, a pale face mask, dark legs. A scrappy kid boxer: no clothes, no staff.")
    c.pal(r1="#B5482A", r2="#A63F24", r3="#C45532", dk="#3A2A26", dk2="#46332D", msk="#F2E6CF", ring="#E8C9A0",
          mit="#F4EAD2", mit2="#E9DCC0", tape="#6B4A35")
    rus = S(("r1", 3), ("r2", 2), ("r3", 1))
    groups(c, ("Body", (0, 0, 0)), ("Head", (0, -1, 13)), ("FistL", (4, -1, 10)), ("FistR", (-4, -1, 10)),
           ("TailA", (1, 4, 7)), ("TailB", (5, 8, 8)))
    c.box("Body", 1, -2, 0, 4, 2, 5, ["dk", "dk2"], m=True)
    c.box("Body", 1, -4, 0, 4, 2, 1, "dk", m=True)
    c.ball("Body", 0, 0.5, 9, 4.6, rus)
    c.box("Body", 0, -5, 6, 3, -2, 12, "dk", m=True, paint=True)
    c.box("Head", 0, -5, 12, 5, 4, 19, rus, m=True)
    c.box("Head", 0, -4, 19, 4, 3, 20, rus, m=True)
    c.box("Head", 5, -4, 13, 6, 1, 16, "msk", m=True)
    c.box("Head", 3, -1, 20, 6, 2, 23, "r2", m=True)
    c.box("Head", 4, -1, 20, 5, 0, 22, "msk", m=True, paint=True)
    c.box("Head", 5, -1, 22, 6, 2, 23, "dk", m=True, paint=True)
    c.face("Head", -5, 1, 15, 0, 0, 0, pupil="v")
    c.box("Head", 3, -5, 12, 4, -4, 15, "r2", m=True, paint=True)
    c.box("Head", 0, -6, 12, 3, -5, 15, "msk", m=True)
    c.box("Head", 0, -6, 12, 2, -5, 14, "mouth", m=True, paint=True)
    c.box("Head", 1, -6, 13, 2, -5, 14, "white", m=True, paint=True)
    c.box("Head", 0, -7, 14, 1, -6, 15, "ink", m=True)
    c.box("Head", 4, -5, 19, 5, -4, 20, "msk", m=True)
    c.seg("FistL", (4, -1, 11), (5, -4, 10), 1.0, ["dk", "dk2"], m=True, mg="FistR")
    c.box("FistL", 4, -9, 6, 9, -3, 12, ["mit", "mit2"], m=True, mg="FistR")
    c.box("FistL", 4, -9, 8, 9, -3, 9, "tape", m=True, mg="FistR", paint=True)
    c.box("FistL", 4, -4, 6, 9, -3, 12, "tape", m=True, mg="FistR", paint=True)
    # the tail curls out to the FistL side and up, so the rings show beside the body from the front and the 3/4
    c.path("TailA", [(1, 4, 7), (5, 8, 8)], [2.6, 2.6], ["r1", "ring"], step=1.4)
    c.path("TailB", [(5, 8, 8), (8, 9, 12), (8.5, 8, 18), (7, 6, 22)], [2.6, 2.5, 2.3, 1.7], ["r2", "ring"], step=1.5)
    return c


ALL = [nip_raptor, munch_fern, bonk_dome, swoop_ptero, club_tail, sail_back, triple_horn, spike_stego, tower_neck,
       rumble_rex, rascal_ringtail]

if __name__ == "__main__":
    for f in ALL:
        cr = f()
        p = cr.save()
        print("wrote", os.path.basename(p), len(cr.d["fills"]), "fills")
