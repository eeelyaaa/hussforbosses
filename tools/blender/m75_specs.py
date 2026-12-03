"""M7.5 wave 0 (modeler-3d, 2026-12-02): spec writer for Zone 7's ten creatures and the weekly special Rascal Ringtail.
  python tools/blender/m75_specs.py [id ...]          (plain python, no Blender)
Reads the APPROVED concept data tools/blender/concepts_m7/concept_<id>.json (art-director P2-ART; the manager approved the
looks as drawn, decisions.md M7-Z7-OK, 2026-12-02) and writes tools/blender/bosses/<id>.json in the builder format.
The approval is "as drawn", so the cubes, colours and group names are copied unchanged; the edits are the id, the doc line
and the rig fixes in PATCHES below (pivot numbers only, one function per id, logged in team/verification/m75-creature-models.md),
so the concept files stay the art-director's.
Coordinates as every boss: cube indices, x across centred (+x is the FistL side), front = -y, z up, feet at z 0."""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "concepts_m7")
OUTD = os.path.join(HERE, "bosses")
IDS = ["z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap"]

def _hips(z):
    """rear-leg hip pivots down to the seam with the body (the concept's rough pivot sat 2.6 to 3.2 cubes above the leg's top,
    so a leg swing would slide the leg's top along the belly; batches A to C put hips at the seam or within 1.5 cubes of it,
    e.g. z1_t4, z5_t3). Pivot numbers only: no cube changes (TEAM CALL M75-MOD-2)."""
    def f(d):
        for g in ("LegL", "LegR"):
            d["groups"][g]["pivot"][2] = z
    return f


# id -> function(data) -> None. Rig numbers only; the look (cubes, colours) is exactly the approved concept.
PATCHES = {"z7_t4": _hips(10), "z7_t4b": _hips(7), "z7_t5": _hips(9)}


def make(cid):
    d = json.load(open(os.path.join(SRC, "concept_%s.json" % cid)))
    d["id"] = cid
    d["_doc"] = (d.get("_doc", "").split(" CONCEPT (")[0] +
                 " APPROVED as drawn (M7-Z7-OK, 2026-12-02); copied from concepts_m7/concept_%s.json by "
                 "tools/blender/m75_specs.py (M7.5 wave 0)." % cid)
    if cid in PATCHES:
        PATCHES[cid](d)
    os.makedirs(OUTD, exist_ok=True)
    p = os.path.join(OUTD, cid + ".json")
    json.dump(d, open(p, "w"), indent=0)
    return p, len(d["fills"])


if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if not a.startswith("-")] or IDS
    for cid in ids:
        p, n = make(cid)
        print("wrote", p, n, "fills")
