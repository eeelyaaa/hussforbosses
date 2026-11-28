"""Assets scan (M3 gate row G10, M4 integration 2026-11-28): every asset id in the brickbrawl skin is recorded in team/assets.md.

Run from anywhere:  python tools/check_assets.py      (exit 1 when an id is missing from assets.md)

Reads src/ReplicatedStorage/Skins/brickbrawl/*.lua; a whole number of 8+ digits is an asset id. Prints each id that team/assets.md does
not mention, and the count of ids that are recorded. The Studio half (every id loads, every id belongs to the group) is
studio/checks/Assets.lua.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIN = ROOT / "src" / "ReplicatedStorage" / "Skins" / "brickbrawl"
ASSETS = ROOT / "team" / "assets.md"
ID = re.compile(r"(?<![\w.])(\d{8,})(?![\w.])")

doc = ASSETS.read_text(encoding="utf-8")
found = {}
for p in sorted(SKIN.glob("*.lua")):
    for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
        code = line.split("--")[0]
        for m in ID.finditer(code):
            found.setdefault(m.group(1), f"{p.name}:{i}")
missing = [(v, where) for v, where in sorted(found.items(), key=lambda x: x[1]) if v not in doc]
for v, where in missing:
    print(f"NOT IN assets.md {where}: {v}")
print(f"check_assets: {len(found)} ids in the skin, {len(found) - len(missing)} recorded in team/assets.md, {len(missing)} missing")
sys.exit(1 if missing else 0)
