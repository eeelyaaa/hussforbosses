# M3 gate run (M3-50): G1 to G22, and the performance fixes (scripter-perfgate, 2026-11-28)

## UPDATE: the gate close at M4 integration (scripter-integ2, 2026-11-28 09:07-10:20; evidence `verification/m4-integration.md`)
The table below is the 07:4x run, kept as it was. Re-run of every failing call, each alone in a fresh session, after a sync that swapped every module:
**19 PASS, 1 FAIL, 2 UNVERIFIED of 22.**
| Row | Now | What changed |
|---|---|---|
| G2 | **PASS** | Bag/b 11/0, Base/b 15/0, Rebirth/a 19/0, Curves/a 5/0 (stale checks, M4-INT-1); FightCamera a 8/0, a2 8/0, b 8/0, b2 8/0 (probe ported to the roaming anchor; the camera now follows its framing for 1.2 s, M4-INT-4); check_streaming 0 (Audio.lua fixed, M4-INT-2) |
| G9 | **PASS** | ScreensA 2167/0, ScreensC 4927/0 (the old ScreensA row opened the real Pets screen and left it open; that blocked the offer); StudLookCheck 6/0 (smooth list as the builders make it) |
| G10 | **FAIL (ownership)** | NEW `checks/Assets.lua` + `tools/check_assets.py`: all 151 ids load and are in `assets.md`; 58 (7 pets, 5 creatures' meshes) are owned by the manager's user, not the group. Ids 0 listed (15 icons incl. 7 pet portraits; 83 m4 sounds) |
| G15 | **PASS** | Feel 54/0: the 13.67-stud peak was Feel's own camera base drifting in float32 on a still camera (M4-INT-3); BossFx 106/0 incl. Titan rows |
| G21 | UNVERIFIED | paper row; the measurable items mapped to their checks in `m4-integration.md` section 3 |
| G22 | UNVERIFIED | stud look at distance and quality is drawn by the GPU: eyes only (OS7); StudLookCheck 6/0 is the scripted half |
| G1, G3-G8, G11-G14, G16-G20 | PASS | as below; G20 re-measured with the M4 load in `m4-integration.md` section 6 |
Studio MCP, `studio` lock `scripter-perfgate`. Wiring: `studio/checks/Gate.lua` (modes `install`, `edit` + `HFB_GateOnly`, `summary3`, `cleanup`), `GateData.lua` (`PLAY` +6 calls, `EDIT` +12 checks, `ROWS3` = G1..G22), `GateRun.lua` (`globals` per call), `tools/gate_scans.py` (+`check_nosteal`). Every check below ran in THIS session on a sync of 07:4x (everyone's files at that time: Feel, Hud, Kit, Audio, BossFx, Net, TestHooks were being edited by other agents, see "What can move").
Result of `summary3`: **16 PASS, 3 FAIL, 3 UNVERIFIED rows of 22** (96 check calls, 13,279 PASS lines, 48 FAIL lines). A FAIL names the first failing line and the owning file; none was fixed here except wiring.

## The 22 rows
| Row | Status | Detail (checks) |
|---|---|---|
| G1 release huss | PASS | Huss a 30/0, b 23/0, c 22/0, d 17/0, e 6/0, e2 6/0; NoDelay 10/0; exploit review `audits/m3-06-exploit-review.md` 0 must-fix |
| G2 M1 + M2 rows still pass | **FAIL** | 7 failing calls, listed below this table (a stale ring-era check, two number/key expectations, the fight camera and its probe, one streaming scan in Audio.lua) |
| G3 hub | PASS | `BuildHub` re-run 21/0 (the hub was rebuilt in the place; the shadow rule applies). Jump over a wall: m3-12-hub.md, a play test not re-run |
| G4 plots | PASS | `Plots8` 20/0 |
| G5, G6 world | PASS | `World` 30/0 (ZFIGHT 0 pairs on 5,645 boxes; budget 5,700 <= 6,000) |
| G7 hazards | PASS | Hazards a/b/c 28/26/9, `HazardWay` 32/0 |
| G8 models | PASS | `StandIns` 10/0, `CheckSkin` 13/0, `MovesM2Real` 53/54/28, `FrogMoves` 15/0 |
| G9 stud look, UI | **FAIL** | `ScreensA` 2162/5: `Hud.open(pets) with no screen registered answers false` at 5 viewports (the Pets screen is registered now; the check's expectation is stale; owner `studio/checks/ScreensA.lua`). `ScreensC` 4717/10: `the offer appears after the screens close (controller -> Ui/StarterOffer.show)` and `the offer shows` at 5 viewports (owner `Ui/StarterOffer.lua` / `Controllers/Shop.lua`, files edited 07:4x). Passing: `UiLook` 346/0, `UiKit` 495/0, `HudViews` 262/0, `ScreensB` 990/0, `ScreensUp` 1776/0, `ScreensPets` 415/0, `check_labels` clean |
| G10 assets load | UNVERIFIED | no scripted check exists (the planned `Assets` check was never written; M3-45 inventory not run) |
| G11 run times | PASS | `Plots8`, `Hazards/c`; HubMeasure run times are M3-43's (not re-run) |
| G12 boss moves | PASS | `MovesM3` 179/0, 179/0, 13/0 |
| G13 rarity mix | PASS | `Zones/a` 8/0, `Roam/a` 19/0 |
| G14 roaming | PASS | Roam a/b/c 19/12/25, `RoamClient` probe 19/0 (after the roamer pool) |
| G15 auras | **FAIL** | `BossFx` 105/0 PASS but `Feel` 48/3: `the peak stays under the cap (13.671 <= 2.509 studs)`, `stacked big events come to rest within 1.5 s [never]`, `the still camera is exactly the owner's again` (owner `Controllers/Feel.lua` + `Config/Feel.lua`, both written 07:42 by another agent; reproduced twice) |
| G16 cash upgrades | PASS | Training a/b/c 22/24/14 |
| G17 pets | PASS | Pets a/b/c 24/27/17, `PetsClient` probe 36/0 |
| G18 no stealing | PASS | `check_nosteal` 0 hits, `Saving/c` 24/0, `Robux/b` 10/0 |
| G19 skin check | PASS | `CheckSkin` 13/0, `SkinCheck3` save 5/0 then load 7/0 (back to back), stub CoreLoop a/b 20/0 and 36/0, `check_skin` 0 hits |
| G20 performance | PASS | numbers below |
| G21 section 13 settled | UNVERIFIED | paper row, the orchestrator reads the files |
| G22 stud look vs grey part, StudDistance | UNVERIFIED | no StudDistance script exists; screenshot pair is on-screen row OS7 (main session) |

### G2 failing lines (each alone in a fresh session unless noted)
| Call | PASS / FAIL | First failing line, owner |
|---|---|---|
| `Bag/b` | 10 / 15 | `S2 an auto Good with no pass and no toggle refused 'pass'` ... the ring-era auto path (Punch.Report); the release huss replaced it (M3-07 "fix expectations that were the ring's"): `studio/checks/Bag.lua` phase b is stale. Auto Punch is covered by `Huss/d` 17/0 |
| `Base/b` | 13 / 1 | `2x Cash doubles it: $80 for the same 10 s; Base.State income 8/s`: `Systems/Income` or the check's number after the Boosts/pets change (`studio/checks/Base.lua`, `Systems/Income.lua`) |
| `Rebirth/a` | 17 / 2 | `kept exactly: version, boughtCash, zonesBeaten {1,2}, 3 tickets, starterPackGiven, purchases, nextUid, leftAt, flags, settings` + the dependent warnings line: a save key added since (M4 events/titan fields) is not in `Config.Rebirth` KEPT/RESET or the check's list (`Config/Rebirth.lua`, `studio/checks/Rebirth.lua`) |
| `Curves/a-good10` | 4 / 1 | `Power a second, Speed 10, good within 5% of paper 3.67` (the paper is the ring's; the release huss changed the number): `studio/checks/Curves.lua` expectation |
| `FightCamera/a` | 5 / 5 | `M126/zneg-near-face FAIL real 2208x487 box ... boss box corners outside the viewport by WorldToViewportPoint`: the fight camera frames a close boss badly at the phone aspect (`Config/FightCamera.lua`, `Controllers/Fight.lua`; a camera look, needs the main session's eyes) |
| `FightCamera/b` | 0 / 5 | `M126/xneg-side-near FAIL the fight did not start (pressed at 4.2 from the boss centre, 4.2 from the ring centre)`: the probe presses at spots the roam client (range from `Roam.range`) no longer starts a fight from; the probe is a pad-era script (`FightCameraProbe.client.lua`, `GateRun` special `fightcamera`) |
| `scan:check_streaming` | 0 / 1 | `ONE-SHOT STREAMED LOOKUP Controllers/Audio.lua:271 and :1465: workspace:FindFirstChild("HFB_Audio")` (needs the `-- stream-ok:` marker; owner `Controllers/Audio.lua`, scripter-sound's file) |
Also not run: `PlayStop` (S15 Play-stop save), `ClientPunch` fight, `HubMeasure`, `Offline` rows beyond a/b. `Saving/a` showed one flaky FAIL (`a/ForceSave hook` 58/1) and passed on the rerun (59/0).
Same-session lesson: the first full run was ONE play session (60 calls, 895 s) and produced false FAILs in Huss a to e2, BurstValues/b, NoDelay, CoreLoop/a, Roam/a, Robux/c, FirstSession (state leaks between checks: closed anchors, rate gaps, hooks). Every row above is from a rerun in its own fresh session; the single-session run is not used.

## Performance (G20): 136 placed bosses, 8 plots, phone profile = `HFB_FxQuality 1` + `Pets.seam.setPhone(true)`
Studio desktop, one focused client (60 fps frames, mean dt 16.67 ms). Triangle, draw-call and shadow numbers carry to phones; FPS does not.
| Line | Target | Before (same session, `HFB_PerfLod = off`) | After | Verdict |
|---|---|---|---|---|
| Scene triangles, 136 placed, phone | <= 300k | 765,404 | **214,570** | PASS (desktop profile 779,872 -> 229,038) |
| Shadow draw calls, plots view, phone | <= 120 | 158 (M3-41; not re-measured: an unfocused Studio window reports 0) | **73** (desktop 196 -> 126) | PASS phone; desktop 126 is over by 6 (the desktop profile has 28 pets and FxQuality 3) |
| Scene draw calls | <= 150 | 60 / 66 | 54 / 60 | PASS |
| Client scripts per frame | <= 2 ms | 1.92 ms (phone, plots) | 0.89 ms | PASS (BossMoves 0.77 -> 0.15) |
| Casting parts in the world | small | 5,733 of 5,878 world parts | 963 | done (see below) |
| Roamer pool | no Clone/Destroy a roll | created and destroyed each time | `pooled` / `reused` counted in `BossVisuals.roamStats` | RoamClient 19/0 |
The brief's "8 carried" is not drawn by the game (`Carry.State` goes to the owner only), so the probe now makes one carried clone (the owner's); `HFB_PerfCarried = 8` brings back the M3-41 worst case. With 8 carried the shadow calls are 141 (phone) / 167 (desktop): the 8 carried bosses are 47 calls on their own (diagnosis windows `diag_*` in the probe: carried 47, placed 12, the rest 110 is the world and the avatar at the plots).
What the budget is (`Config/Perf.lua`, `Controllers/PlacedLod.lua`): the player's own plot always full detail; others full within 70 studs and at most 8 (nearest first), then body groups only (Head, Fists, Sig not drawn) up to 16 within 130 studs, everything else one tier-coloured block; at most 10 casting bosses, within 55 studs, body groups only. Result at the full hub: full 25 (17 own + 8), body 16, block 95. Roamers: shadow on every part within 35 studs, body groups to 60, none beyond.
Look risk (art-director to judge): far plots show a coloured block per boss, a near boss from another player shows no head or fists past 70 studs. The numbers are in `Config.Perf.PLACED`.

## Changed
`src/ReplicatedStorage/Shared/Config/Perf.lua` (new), `src/StarterPlayer/StarterPlayerScripts/Controllers/PlacedLod.lua` (new), `Base.lua` (3 lines), `BossVisuals.lua` (pool, roamer shadows, stats), `studio/lib/WallKit.lua` (`WK.shadowOff`, applied in `K.mk`), `studio/ApplyShadows.lua` (new: the same rule on a built place; run, 5,733 -> 963 casters, hub wall Body parts still cast), `studio/checks/Perf136.client.lua`, `Gate.lua`, `GateData.lua`, `GateRun.lua`, `tools/gate_scans.py`, `tools/check_nosteal.py` (allowed lines for the gate's own words), `team/test-hooks.md`. In the place (not saved): `ApplyShadows` and a `BuildHub` re-run. Not re-run: `BuildPlots`, `BuildZones` (the shadow rule is in `K.mk` for the next run; `ApplyShadows` gave the place the same result; `World` 30/0 and ZFIGHT 0 after).

## What can move, and what was not seen
- Other agents (animator-titan, scripter-sound, gui, events) were editing `Feel`, `Hud`, `Kit`, `Audio`, `BossFx`, `Net`, `TestHooks` while this ran; the sync at 07:4x carried their half-done files. The FAILs in G9 (ScreensC offer) and G15 (Feel) are theirs and may close on their next save.
- My first lease expired at 20 minutes while I worked and another agent (scripter-events) held `studio` for a stretch before I queued again; I stopped, re-queued, and renewed to 60 minutes after that. Perf run 4 of 6 and RoamClient's first start overlapped that window; both were repeated under the lock.
- Not seen: FPS, memory and heat on a phone; shadow draw calls with an unfocused window (0); the look of the LOD (OS4 for the placed bosses at the hub, main session); `HubMeasure` times; `PlayStop`; `StudDistance`; `Assets` loading.
