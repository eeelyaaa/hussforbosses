# M5-B-2: the Bag Brute (z1_t0) in the game (animator-vfx, 2026-11-29)

The manager's G8: "there should be a boss that looks like a punching bag". Look sheet `requirements/m5-bag-boss-look.md`, import `verification/m5-model-import.md`.
Studio lock `animator-b2` held for two batches (setup + checks) and released after each. Nothing run on the manager's profile; the checks stand a clone 800 studs up.

## What changed
| File | Change |
|---|---|
| `Skins/brickbrawl/Models.lua`, `Skins/stub/Models.lua` | `creatures.z1_t0` is a real row: `Boss_z1_t0`, body type 5, `standIn = false`, H 4.05, six groups (Body, Upper, Head, Sig, FistL, FistR) with the import's mesh ids, atlas 113112061048743 (stub: same keys, ids 0). `M.arrow` NOT touched (W1-FIX wires it) |
| `Skins/*/Icons.lua` | `portraitZ1T0` = 110849410048143 (stub 0) |
| `Skins/*/Effects.lua` | `tierFx[0]` (the Starter chip grey) so anything indexing `tierFx[tier]` (Feel numbers and confetti, BossFx strike cubes) meets no nil for tier 0 |
| `studio/SetupBosses.lua` | z1_t0 in `BOSSES` (zone 1 Fixed pad, shares the Chomp Frog's BossAnchor: the pad is only the template's home), 4 wiring checks (mesh ids = Models row, white, atlas, H), the z1_t1 fallback source no longer picks `z1_t0_atlas` |
| `Shared/Moves/_geo.lua` (z1_t0 row only) | `lie` 0.36 -> 0.28, `back` 0.333 -> 0.34, MEASURED (comment in the file) |
| `Shared/Moves/sig/z1_t0.lua` (new) | Swing Slam `attack` 0.45 s and `lastHeart` 1.0 s, `guard` / `idle` / `halfIdle` (the pendulum), `hitBig` + `staggered`, `defeat` |
| `Ui/BossPanel.lua` | Starter chip and colour for tier 0; the creature's portrait (`portraitZ<zone>T<tier>`, any creature whose id is not 0) on the picture plate |
| `Ui/Confirm.lua`, `Ui/FightOverlay.lua`, `Controllers/PlacedLod.lua`, `Controllers/Feel.lua` (reveal card tier word), `Controllers/BossFx.lua` (`RING_RATE[tier] or 0`) | the tier-0 case |
| `studio/BuildReviewLine.lua` | seven bosses (the Bag Brute sorts first, zone 1); the "six found" check is "seven found" |
| `studio/checks/BagBoss.lua` (new), `StandIns.lua`, `ContractM5.lua` G1 | the checks below; StandIns is 30 stand-ins and 37 creatures again, ContractM5 G1 asserts the real row |
| `team/assets.md` | the six meshes and the atlas; portrait marked wired |

## The Swing Slam (what the player sees)
- Wind-up (0 to 0.15 attack-s, played over the server's 0.6 to 1.4 s): the bag rocks back 25 degrees, the head 6 more, the gloves pull back 0.08 H and out 0.03 H, the hook whips FORWARD 40 degrees (net about vertical against the rear tilt); the last 0.05 shudders (bag 25 +- 2, hook +- 8, the base shakes 3 degrees via the derived `windup`). The red tell, "!" and ring are F-4's.
- Strike: the base hops forward 0.25 H, the bag swings through to 15 degrees forward, the head nods 12, FistL lands at 0.21 s (impact), FistR 0.06 s later (`impact2At` 0.27, the one-two), the hook lashes back 25 then settles. `strike` = FistL (BossFx bursts at that glove).
- Guard: the whole bag rocks 6 degrees each way on a 1.0 s sine on the rim of its base (lifted by the rim's drop so the low side only touches the pad), the hook swings 10 degrees the other way, the gloves bob 0.03 H twice a swing. Idle is the same on 2.4 s (the "bag that was just hit"), halfIdle half of it.
- Hit big: the swayer's with the gloves dropping 0.10 H (0.20 H put a glove corner 0.28 studs into the pad); stagger = `Lib.stagger` of it.
- Defeat: wobble, the gloves flop out to the sides, the hook swings off and falls 0.25 H, the bag tips back 85 degrees in four steps and thuds (lie 0.28), hops, everything back to rest by 0.8 s.
- Walk: the swayer's slither; carry: the swayer's carryRock (dips 0.22 studs, the carry gap is 0.5).

## MEASURED (Studio play mode, 800 studs up, lowest corner of any part vs the pad)
| Finding | Number | Fix |
|---|---|---|
| Mesh reach behind the feet (Blender, the FBX) | 1.08 studs = 0.267 H | `lie` 0.28 (0.266 + 0.01) |
| The 85 degree flop sank the base mid-fall (depth ~ sin angle, lift linear) | -0.16 studs at 47 degrees | defeat flop keyed at 30 / 55 / 75 / 85 degrees with the lift of each |
| The Back-eased return from the hop dipped the base | about -0.24 studs | Body returns on Quad, the rest on Back |
| The swayer's 0.02 H "dip" in the wind-up | -0.08 studs | no dip (the base is on the pad) |
| hitBig at the 0.15 key (6 degrees forward, no lift) | -0.113 studs (-0.028 H) | Body p.y 0.03 at that key: now -0.023 |
| hitBig / stagger with the swayer's gloves drop 0.20 H | glove -0.276 studs | drop 0.10 H |
| Guard sway as a bare Body tilt of 6 degrees | rim 0.11 studs into the pad | the lean carries the rim lift |
Final: every loop and move >= -0.058 studs (-0.014 H) except `carryRock` -0.225 (the carry gap is 0.5): rule is -0.03 H (0.12 studs).

## Checks run (all green unless noted)
1. `SetupBosses.lua` after the sync: **PASS, 0 failed** (z1_t0: groups, 5 Motor6Ds, pivots, Persistent, feet on the pad, mesh ids = Models row, white, atlas, H). Bounding box 3.78 x 4.05 x 2.70.
2. `checks/BagBoss.lua` edit mode: **0 failed** (46 rows: Models and stub shape, portrait key, never rolled, template, pivots / H equal `_geo`, 22 moves + 4 derived resolve, `Moves.check` of set and signature, Swing Slam timings, Sig keyed at all 208 Head keys, loop lifts). Play mode: part 1 **0 failed** (loops guard idle halfIdle walk carryRock, hits, gloat, notice, enrageRoar, pad1 to pad4), part 2 **0 failed** (attack, lastHeart, windup 1.0 + strike, windup + staggered, defeat).
3. `checks/StandIns.lua`: **12 passed, 0 failed** (30 stand-ins again, z1_t0 real, all 37 `Skin.creature` resolve). `checks/ContractM5.lua`: 55 PASS, 1 FAIL = **D2 (Fight.ATTACK other keys), not B-2's** (F-1 / W1-FIX Config.Fight). `CheckSkin.lua`: part 1 parts A, C, D, E pass; **B FAILS on 11 `Dressing.hazards.*` keys the stub lacks (HZ-1's `Dressing.lua`), nothing from Models / Icons / Effects**; part 2 was armed and DISARMED again.
4. `checks/FightBackFx.lua` edit mode: 0 failures; play mode for z1_t0 (and z3_t3 as the control): all rows PASS except **"1.4 s wind-up: pose within a frame of its peak at the strike" (at strike 0.249 from the held pose, limit 0.159)**; the 0.6 and 1.0 s rows pass (0.204 vs 0.409; 0.107 vs 0.470). Cause: the harness compares every Motor6D, and the bag's `guard` loop moves joints (hook counter-swing, glove bob) under the held wind-up where the other bosses' guards move only Body. Not a timing fault: the wind-up ends 1.417 s after it starts. UNVERIFIED as a visual problem: the hook keeps swinging a little while the bag is wound up (intended chain feel); if the orchestrator wants it still, a `suppressBase` on the derived windup is a one-line change in `Moves/init.lua` (W1-FIX's area).
5. Repo scans: `check_guard`, `check_skin` (0 hits), `check_streaming`, `check_labels`, `check_nosteal`, `check_assets` (232 ids, 0 missing): all 0.

## The eight tier-0 call sites (contract "Owed")
| Site | Result |
|---|---|
| `Systems/Roam.lua` band | already handles tier 0 (Z-2) |
| `Systems/Events.lua` 367 | no change needed: tier 0 never equals `BEATEN_TIER`, a Titan is never a Starter |
| `Controllers/Audio.lua` 720 | no change needed: `CFG.TIER_VOICE[0]`, `TIER_ATTACK[0]` are `or 1`, every `>= tier` test is false for 0 |
| `Controllers/BossFx.lua` 945 | fixed: `ringRateOf` no row for tier 0 (and `tierFx[0]` in the skins); the aura / attack paths are tier-gated |
| `Controllers/BossVisuals.lua` 382 and the tag chip (W1-FIX's file) | PATCH WANTED below |
| `Ui/BossPanel.lua`, `Ui/Confirm.lua` | fixed |
| `Ui/EventBanner.lua` (ZC-1's file) | PATCH WANTED below |
Also fixed (found while reading): `Ui/FightOverlay.lua` (chip word and colour), `Controllers/PlacedLod.lua`, `Controllers/Feel.lua` reveal card.

## Patches wanted in files I may not edit (G2 applies)
1. `Controllers/BossVisuals.lua` (W1-FIX, around line 447 and 467): the world tag's rarity chip reads `Names.tiers.<tier>` and `C.tier[tier]`, so for the Bag Brute it is a blank white chip. Use `local starter = tier == 0`; `tierWord = if starter then Skin.get("Names.rarity.starter") else Skin.get("Names.tiers." .. tier)`; fill `if starter then C.rarity.starter else C.tier[tier]`; the same for the `dot` at 488 and the three `burst(... C.tier[tierOf(rec.c)] ...)` calls (tier 0 gives nil -> white, harmless).
2. `Ui/EventBanner.lua` line about 360 (ZC-1): `Kit.RarityTag(row, { tier = tier })` clamps tier 0 to COMMON; a Titan is never the Starter, so only needed if the banner ever names z1_t0: `if tier == 0 then Kit.Chip(row, { name = "Rarity", fill = C.rarity.starter, text = string.upper(N.rarity.starter), textColor = C.ink }) else ... end`.
3. `Controllers/Fight.lua` line 381 (W1-FIX): `tier and Skin.get("Names.tiers." .. tier)` is nil for tier 0 (FightOverlay now falls back to the Starter word itself, so no visible fault).
4. `Ui/Kit.lua` (frozen): `Kit.RarityTag` could take tier 0 itself and make my two inline chips unnecessary.

## G2 runs (expected)
- Sync, `run("SetupBosses.lua")` -> `SetupBosses: PASS, 0 failed`; `run("BuildReviewLine.lua")` -> 7 bosses.
- `run("checks/BagBoss.lua")` -> `edit mode PASS, 0 failed`. Play mode: `_G.BAG_PART = 1` then `2` (copy the file into a ModuleScript under ServerStorage first: the loader refuses play mode) -> `play part 1, 0 failed`, `play part 2, 0 failed`.
- `checks/StandIns.lua` 12 / 0, `checks/ContractM5.lua` (D2 fails: not mine), `checks/FightBackFx.lua` with `_G.FB_ONLY = { "z1_t0" }` (one row, the 1.4 s one, see above).
- Re-run `checks/MovesM3.lua` for the six (z1_t0 is not in its list); I did not run it.

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300; `HFB_FxShow` on the client, standing on the review line, the Bag Brute is the leftmost model)
1. `z1_t0:walk`, `z1_t0:turn`, `z1_t0:pad1` to `pad4` (the review line driver also loops guard, idle, hits, gloat, defeat on its own): it reads as a red punching bag with a white cap, blue gloves, an angry face; the bag rocks on its base, the hook swings against it, the gloves bob; no part under the floor.
2. `z1_t0:fightWindup` (hold) then `z1_t0:fightHit`: the Swing Slam: rears back 25, the hook whips forward and rattles, the red "!" and ring show (size of "!" against a 4 stud boss), then the swing through with two gloves one after the other. `z1_t0:fightCounter`, `z1_t0:fightUnwind`.
3. The review line's own defeat loop (or a real win): wobble, gloves flop out, the hook falls, tips back and thuds, no part through the floor; then a real carry (no FxShow name): it stands on the head with a gap, gloves not through the avatar.
4. Placed on a pad (a real win and place): idle pendulum, the Starter chip grey on the boss panel, the portrait on the panel's picture plate (is the 200 px plate crowded?), the confirm card chip.
5. Real fight: `HFB_SetPower 10`, fight the roaming Bag Brute (zone 1, second anchor): FightOverlay chip says Starter in grey; its world tag chip is blank until patch 1 lands.
6. UNVERIFIED on screen (nobody has looked): everything above. Not measured: frame cost of the seventh template (6 groups, 1,940 triangles: smaller than every other boss).
