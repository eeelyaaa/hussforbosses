"""Giant look board renders (concept). blender -b --factory-startup --python tools/blender/concepts_m7/render_giants.py -- OUTDIR
Per look: <id>_hero.png (3/4, beside Star Golem at its Mythic 14 studs and an avatar), <id>_front.png,
<id>_sil.png (black silhouette, transparent), <id>_teaser.png (black, lit eyes, transparent, low front view)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib as L

out = os.path.join(L.outdir(), "giant")
GIANT_H = 28.0   # about twice a Mythic (14 studs, style guide 5)
for gid in ("concept_giant_a", "concept_giant_b", "concept_giant_c"):
    data = L.load(os.path.join(L.HERE, gid + ".json"))
    # hero
    L.clear(); L.setup(1400, 900)
    L.ground(160, "#A9D86B")
    g, h = L.voxels(data, "giant", loc=(0, 0, 0), height=GIANT_H, rotz=0)
    L.voxels(L.boss("z6_t6"), "golem", loc=(-34, -4, 0), height=14.0, glow_keys=["star", "core"])
    L.avatar((-20, -14, 0))
    L.camera((-10, -4, 11), 24, 12, 92, lens=50)
    L.render(os.path.join(out, gid + "_hero.png"))
    # front, 3/4 from the other side
    L.clear(); L.setup(900, 900)
    L.ground(120, "#A9D86B")
    L.voxels(data, "giant", height=GIANT_H)
    L.camera((0, 0, 14), -30, 8, 70, lens=50)
    L.render(os.path.join(out, gid + "_front.png"))
    # silhouette (the 64 px test) and teaser cut-out: black, eyes lit
    L.clear(); L.setup(700, 800, transparent=True)
    L.voxels(data, "giant", height=GIANT_H, silhouette=True)
    L.camera((0, 0, 14), 0, 0, 80, lens=50, ortho=34)
    L.render(os.path.join(out, gid + "_sil.png"))
    L.clear(); L.setup(900, 900, transparent=True)
    L.voxels(data, "giant", height=GIANT_H, silhouette=True)
    L.camera((0, 0, 17), 0, -6, 90, lens=50, ortho=36)
    L.render(os.path.join(out, gid + "_teaser.png"))
