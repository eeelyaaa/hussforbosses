"""Builds m7-zone7.figcraft (P2-ART, art-director 2026-12-02) without the figcraft MCP, by the CLI route in
vault/roblox-docs/figcraft-mcp.md ("Fastest route for a large mockup"):
  python build_figcraft.py script.json
  figcraft-cli run script.json --out ../m7-zone7.figcraft
Three pages: Overview (the creatures overview and the zone plan), Creatures (eleven sheets), Zone 7 (plan, two views,
aerial). Every board is a top-level frame holding its exported PNG and an editable title. Rebuilding replaces the file,
so edits made in the FigCraft app are lost. The PNGs come from tools/blender/concepts_m7/compose_z7.py."""
import json, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/")
LOOK = HERE.rsplit("/", 2)[0] + "/"          # requirements/m7-look/
CR, ZN = LOOK + "creatures/", LOOK + "zone7/"
cmds = []


def add(command, **params):
    name = "n%d" % len(cmds)
    cmds.append({"command": command, "as": name, "params": params})
    return {"$ref": name}


def page(name, index):
    if index == 0: add("page.rename", name=name)
    else:
        add("page.add", name=name); add("page.select", index=index)


def board(name, path, x, y, label):
    w, h = Image.open(path).size
    fr = add("node.create", type="frame", name=name, select=False, x=x, y=y, width=w, height=h + 60,
             props={"fill": "#EAEEF3", "clip": True})
    add("node.create", type="text", name="Label", select=False, parent=fr, x=16, y=14, text=label,
        props={"fontFamily": "Montserrat", "fontStyle": "Black", "fontSize": 28, "fill": "#101820"})
    add("image.place", parent=fr, path=path, x=0, y=60, width=w, height=h, name="Board PNG")
    return w, h + 60


CREATURES = [("z7_t1", "Nip Raptor", "Common"), ("z7_t1b", "Munch Fern", "Common, second"), ("z7_t2", "Bonk Dome", "Uncommon"),
             ("z7_t2b", "Swoop Ptero", "Uncommon, second"), ("z7_t3", "Club Tail", "Rare"), ("z7_t3b", "Sail Back", "Rare, second"),
             ("z7_t4", "Triple Horn", "Epic"), ("z7_t4b", "Spike Stego", "Epic, second"), ("z7_t5", "Tower Neck", "Legendary"),
             ("z7_t6", "Rumble Rex", "Mythic"), ("sp_scrap", "Rascal Ringtail", "Special, the red panda")]

page("Overview", 0)
w, h = board("Z7 / Creatures overview", CR + "board_overview.png", 0, 0, "Zone 7 creatures + the red panda (theme A Dino Studs, PROVISIONAL)")
board("Z7 / Zone plan", ZN + "board_plan.png", w + 120, 0, "Zone 7 top-down plan, to scale")

page("Creatures", 1)
for k, (cid, name, tier) in enumerate(CREATURES):
    board("Z7 / Creature / %s %s" % (cid, name), CR + "board_%s.png" % cid, (k % 3) * 1720, (k // 3) * 1280,
          "%s  ·  %s  ·  %s" % (name, cid, tier))

page("Zone 7", 2)
x = 0
for (nm, fn, lb) in (("Z7 / Zone plan", "board_plan.png", "Top-down plan, to scale"),
                     ("Z7 / View from the gate", "board_view_gate.png", "From gate 7 into the room"),
                     ("Z7 / Lane end cracks open", "board_view_laneend.png", "Zone 6's end wall broken open on gate 7"),
                     ("Z7 / Aerial", "z7_view_aerial.png", "Aerial, for orientation (not a game camera)")):
    w, h = board(nm, ZN + fn, x, 0, lb)
    x += w + 120
add("page.select", index=0)
json.dump(cmds, open(sys.argv[1], "w"), indent=1)
print(len(cmds), "commands")
