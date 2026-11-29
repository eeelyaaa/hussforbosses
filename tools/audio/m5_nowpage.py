"""m5_nowpage.py (M5-S-1): the first section of the M5 listening page, "Now in the game": the 29 uploaded M4 sounds with their asset ids
(team/verification/m5-uploads.md). Run from the game repo root with the ro-team venv python. Writes assets-src/audio/m5/candidates/000a..000d.
Listen-only slots (no pick buttons); the manager says which keys to change."""
import json, os, re, shutil
ROOT = "assets-src/audio/m5/candidates"
rows = re.findall(r"\| assets-src/audio/m4/final/(\w+?)_1\.wav \| [^|]+\| (\d+) \|", open("team/verification/m5-uploads.md", encoding="utf-8").read())
ids = dict(rows); order = [k for k, _ in rows]
assert len(order) == 29, len(order)
meas = json.load(open("assets-src/audio/m4/measurements.json"))
GROUPS = [
 ("000a now_in_game_hits_and_fights", order[0:10], "Hits, hearts, fights, defeat (from the M4 set)"),
 ("000b now_in_game_cash_ui_pets", order[10:19], "Upgrades, cash, UI, pet"),
 ("000c now_in_game_place_events_boss", order[19:28], "Placing, carry, Titan and Rush, announcement, zone 1 boss body and voice"),
 ("000d now_in_game_ambience", order[28:29], "Hub ambience bed (looped in the game; moderation result of the upload not confirmed)"),
]
for name, keys, title in GROUPS:
    d = os.path.join(ROOT, name); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    cands = []
    for i, k in enumerate(keys):
        src = "assets-src/audio/m4/final/%s_1.wav" % k; shutil.copy(src, os.path.join(d, k + ".wav"))
        m = meas["final/%s_1" % k]
        cands.append({"label": str(order.index(k) + 1), "file": k + ".wav", "source": "%s  |  Roblox audio asset id %s" % (k, ids[k]),
            "length": "%.2f s" % m["length_s"], "notes": "peak %.1f dBFS; LUFS %s; tail %s" % (m["peak_dbfs"], m["lufs_integrated"], "CUT" if m["tail_cut_hard"] else "clean")})
    json.dump({"listen_only": True, "event": "NOW IN THE GAME (uploaded 2026-11-28, nobody has heard these yet): " + title,
        "feel": "judge each: too loud, too long, wrong character? Reply with the key names to change",
        "question": "Nothing to pick. Name any key that sounds wrong (and in what way) and the team re-renders it.", "candidates": cands},
        open(os.path.join(d, "candidates.json"), "w"), indent=1)
print("wrote", len(order), "sounds in", len(GROUPS), "sections")
