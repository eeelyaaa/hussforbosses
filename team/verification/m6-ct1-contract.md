# M6-CT-1 evidence: the M6 contract (tech-lead, 2026-11-29)

Spec: `requirements/m6-contract.md`. Code only: no Studio lock, no sync, nothing ran in Studio (rule 3). Every Luau file was
re-read for syntax; `check_skin.py` lexes every file (strings, comments, bracket balance) and passed.

## What changed (the game repo)
See `m6-contract.md` section 7 for the list. In short: the day-7 special `Ids.SPECIAL = "sp_champ"` (parse 1/4, rarity
`special`, not in CREATURES / ROLLABLE, in ALL_CREATURES, own portrait key), save v5 with a no-op `steps[4]`, GD-1's Config
blocks (`Rewards.DAY7` behind `LIVE = false`, `Feel.HIT_WEIGHT` / `BAG_HIT` / `BAG_CHAIN` / `INFO_M6`), `Audio.AREA` +
`KEYS_M6`, `UiScreens.HUD_COLUMNS` (= Hud's locals), `Shared/Weights.lua` (complete, not a stub), the skin keys in both skins
(Names, Tokens `#12B5A0`, Models stand-in, Icons `portraitSpChamp = 0`, Sounds `m6` with the 16 uploaded ids and the two store
music ids 9046515443 / 9046513297), four client hooks, two grown payloads in a separate Net block. Session and Shop untouched.

## Repo scans (rule 7), 2026-11-29, all exit 0
| Scan | Result |
|---|---|
| `check_guard.py` | 180 studio scripts, 0 without the guard |
| `check_skin.py` | 159 files, 0 hits, 0 files that do not lex (names read: creatures 38) |
| `check_streaming.py` | 0 unmarked lookups |
| `check_labels.py` | 2 BillboardGui creations, 0 problems |
| `check_nosteal.py` | 424 files, 0 hits |
| `check_assets.py` | 298 ids in the skin, 298 recorded (the two store ids added to `assets.md`, own section) |
| `check_analytics.py` | 0 problems |
| hooks, code vs `test-hooks.md` (python one-off) | 70 hooks in `TestHooks.HOOKS`, every one in the doc; the 4 M6 hooks in both |

## Gate runs for G1 (edit mode, after the sync, studio lock)
| Run | Expected |
|---|---|
| `checks/ContractM6.lua` | **42 PASS, 0 FAIL** (A1-A6, B1-B5, C1-C11, D1-D7, E1-E7, F1-F4, G1-G2). B4 reads `DAY7.LIVE`: false until D7-1, then the special card |
| `checks/ContractM5.lua` | as at M5 close (E1/E5/E7 now version-relative). **D9, F3, F4 go red when D7-1 flips DAY7.LIVE** by design: D7-1 moves them |
| `checks/StandIns.lua` | as before + 1 row: "30 zone stand-ins + 1 special"; the special resolves at 9 studs; D: 31 templates while the special is a stand-in |
| `studio/SetupBosses.lua` | "30 zone templates (+ 1 special)", 0 failed (needs Boss_z4_t4 on zone 4's Fixed pad, as every zone-4 stand-in) |
| `checks/Saving.lua` phase c, `checks/MigrateV3.lua` | pass on v5 (version-relative) |
| `CheckSkin.lua` | shape diff brickbrawl vs stub empty (every new key in both) |
| `checks/Assets.lua` | **would FAIL "every id belongs to the group" on the two store music ids** until the patch below lands |

## Patch wanted in `studio/checks/Assets.lua` (OWN-1's in W1; G1 applies if OWN-1 doesn't)
Skin rows with `store = true` hold Creator Store ids referenced by the game (music, blocker 4), not group uploads: list them,
load-test them, but don't count them as "not owned". In `walk`, pass the row's store flag down and keep those ids apart:
```lua
local storeIds = {}
local function walk(t, path, idContext, seen, store)
	if seen[t] then return end
	seen[t] = true
	local st = store or t.store == true
	for k, v in pairs(t) do
		local p = path .. "." .. tostring(k)
		if type(v) == "number" then
			local ctxId = idContext or isIdKey(k)
			if v >= 1e6 and v == math.floor(v) then
				if not ids[v] then ids[v] = p; table.insert(order, v) end
				if st then storeIds[v] = true end
			elseif v == 0 and ctxId then
				table.insert(zeros, p)
			end
		elseif type(v) == "table" then
			walk(v, p, idContext or k == "ids", seen, st)
		end
	end
end
-- in the loop:  if not owned and not storeIds[id] then table.insert(notOwned, ...) end
-- and print one line: ("Assets: STORE %d referenced Creator Store ids (not group-owned by design): %s")
```

## On-screen list for the orchestrator
Nothing of CT-1 is visible on its own: every block is inert until its W1 owner lands. The special exists only as data (a
stand-in row of Frost Byte at 9 studs) until D7-1 grants it. Hooks to use in the W1 looks: `HFB_Day7Show card|claim` (Rewards
screen, UI-1), `HFB_HitWeight 1` then `4` in a fight (FE-1 / AU-1), `HFB_BagChain 1` then `6` at the bag, `HFB_MusicArea
hub|lane` (AU-1).

## UNVERIFIED
- ContractM6 has not run (no Studio in this task): the 42 rows are expected, not seen. G1 runs it first.
- That a real v4 server answers `newer` for a v5 record is shown in pure code (`Migrations.run` refuses, E4) and by reading
  `Session.lua:626`; not run against a DataStore.
- The two store music ids loading in this experience (G1's in-place test).
