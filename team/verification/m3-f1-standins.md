# M3-F1-2 stand-ins for the 30 unmodelled creatures (scripter, 2026-11-28)

Spec: `requirements/m3-replan.md` section 2 (TEAM CALL M3-R1, option d) and the row in section 4. Status: code done; Studio checks UNVERIFIED (gate).

## What changed
- `src/ReplicatedStorage/Skins/brickbrawl/Models.lua`, `Skins/stub/Models.lua`: the six rows gain `standIn = false`; a loop adds 30 rows (`standIn = true`, `baseId = z<a>_t<a>`, `scale`, model / bodyType / groups / textureId of the base, `heightStuds` = the tier's). Same keys in both skins.
- `src/ReplicatedStorage/Shared/Skin.lua`: `Skin.creature(id)` (resolved row, scale 1 for the six, nil for a bad id) and `Skin.standInIds()`.
- `studio/SetupBosses.lua`: after the six, builds `ServerStorage.BossStandIns.Boss_<id>` (30 scaled clones, `H` = tier height, attributes CreatureId / BaseId / StandIn, no HFB_Boss tag), with a per-id bounding-height check.
- `studio/checks/StandIns.lua` (new).
- Names: all 36 ids have names in both skins (brickbrawl's from the brief, stub's = ids). None missing.

## Not mine, still to wire (listed for the owners)
Drawing a stand-in on the client (`BossVisuals.templateFor` currently falls back to the nearest-tier template of the zone, unscaled) and the spawn path must use `Skin.creature(id)`: clone base template, `ScaleTo(scale)`, `H` = heightStuds. M3-F5-3 owns BossVisuals.

## Repo scans (run by me)
- `python tools/check_guard.py`: 96 studio scripts, 0 without the guard.
- `python tools/check_skin.py`: 0 hits, 0 files that do not lex.
- No Luau parser installed: syntax is UNVERIFIED until the gate runs (the loop in Models.lua is under `local M: any`).

## Gate runs (exact; edit mode, studio lock held, python tools/devsync.py running)
1. `require(game.ServerStorage.DevSync:Clone())()` (sync src/)
2. `require(game.ServerStorage.DevSync:Clone()).run("SetupBosses.lua")`: expect `SetupBosses: PASS, 0 failed` incl. 30 `stand-in ...` lines and "30 templates built".
3. `require(game.ServerStorage.DevSync:Clone()).run("CheckSkin.lua")`: shape diff brickbrawl vs stub empty (set `HFB_CheckSkinNoArm = true` first to skip the play arm).
4. `require(game.ServerStorage.DevSync:Clone()).run("checks/StandIns.lua")`: expect `StandIns: PASS`: 36 rows resolve, 30 standIn, shape equal, resolver, 30 templates within 2% of base x scale, joint offsets / H equal the base's (BossMoves fractions of H valid), INFO line comparing tier heights with the style guide.
Evidence of the run goes here: UNVERIFIED.
