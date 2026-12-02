"""Builds m8-look.figcraft (art-director, 2026-12-02) without the figcraft MCP, by the CLI route in
vault/roblox-docs/figcraft-mcp.md:  python build_figcraft.py script.json ; figcraft-cli run script.json --out ../m8-look.figcraft
One page per board; every board is a top-level frame holding its PNG and an editable title. Rebuilding replaces the file.
The PNGs come from tools/blender/concepts_m8/ (render_*8.py in headless Blender, then compose8.py)."""
import json, os, sys
from PIL import Image
LOOK = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/").rsplit("/", 1)[0] + "/"
cmds = []
def add(command, **params):
    name = "n%d" % len(cmds); cmds.append({"command": command, "as": name, "params": params}); return {"$ref": name}
BOARDS = [("1a Rarity size", "board_1a_rarity_size.png", "1a. Rarity on base spots: the size ladder and the 17-spot fit check"),
          ("1b Rarity treatments", "board_1b_rarity_treatments.png", "1b. Rarity on base spots: four 'cooler' treatments"),
          ("1c Rarity recommended", "board_1c_rarity_recommended.png", "1c. Rarity on base spots: the recommendation, and the phone view"),
          ("2 Star bosses", "board_2_star_bosses.png", "2. Star bosses: three looks"),
          ("3 Fusion machine", "board_3_fusion_machine.png", "3. The fusion machine: three concepts"),
          ("4 Bag upgrades", "board_4_bag_upgrades.png", "4. Bag upgrades: examples (spec not written)")]
for i, (pg, fn, label) in enumerate(BOARDS):
    if i == 0: add("page.rename", name=pg)
    else:
        add("page.add", name=pg); add("page.select", index=i)
    w, h = Image.open(LOOK + fn).size
    fr = add("node.create", type="frame", name="M8 / " + pg, select=False, x=0, y=0, width=w, height=h + 60, props={"fill": "#EAEEF3", "clip": True})
    add("node.create", type="text", name="Label", select=False, parent=fr, x=16, y=14, text=label,
        props={"fontFamily": "Montserrat", "fontStyle": "Black", "fontSize": 28, "fill": "#101820"})
    add("image.place", parent=fr, path=LOOK + fn, x=0, y=60, width=w, height=h, name="Board PNG")
add("page.select", index=0)
json.dump(cmds, open(sys.argv[1], "w"), indent=1); print(len(cmds), "commands")
