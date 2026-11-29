# M5 wave 0 gate (G0), scripter-g0 (opus), 2026-11-28
Spec: `requirements/m5-plan.md` row G0, `verification/m5-c1-contract.md` run list. Studio lock `scripter-g0` (18:17-~19:00,
then cut off by a usage limit; re-acquired 19:52, released 21:12). Repo: the game repo only. Nothing committed.

**Result: PASS with one known FAIL routed** (FightCamera on the real ultrawide Studio viewport, owner M5-F-2 in W1) and the
known Assets ownership row (main session's W3 re-import). Every other row passes; the manager's profile is byte-for-byte as before.

## The manager's profile (STANDING RULE: never wipe or reset it)
- Backed up BEFORE anything ran: `HFB_Studio_Players/player_28683760` -> `HFB_Studio_ProfileBackups/player_28683760_g0`
  (new `studio/checks/ProfileGuard.lua`, mode `backup`, deep-equal read-back PASS). Before: **v3, Power 636.7, cash $1,918**,
  1 boss (z1_t2 L1 spot 1), zones beaten [1], pets cash/zoom/power, 9 flags.
- 19:53 after the cut-off: `ProfileGuard verify` PASS (live equals the backup exactly; no play session had run yet).
- Every play call runs on the **stand-in store** (new `studio/checks/StandIn.lua`, called first by `GateRun`): `HFB_SaveOff`
  set in edit mode before play, so the join at play start never reads or writes the real record; StandIn leaves that temp
  session (no write), points `Config.Data.STORE_BASE` at `GateStandIn` and joins again (a real saved record, so leave/rejoin
  checks work). Saving/SkinCheck3 move to `PlayersCheck` and come back to `GateStandIn`, never to `Players`.

## Sync and syntax (edit mode)
| Run | Result |
|---|---|
| Full sync (src mtimes settled: last C-1 write 18:07, mine 18:16) | 165 files, 30 updated, 162 modules swapped; a second sync 0 updated |
| Syntax pass: `loadstring` on every synced script | 165 / 165 compile, 0 failed |

## Edit-mode checks
| Check | Result | First failing line / note |
|---|---|---|
| ContractM5 | **56 / 0** | |
| CheckSkin parts 1 (no arm) | 13 / 0 | |
| StandIns | 11 / 0 | |
| CheckSync | 7 / 0 | |
| BoughtScan | 2 / 0 | |
| Assets | 1 / 1 | known M4 F12: 58 ids owned by the manager's user (re-import under the group is the main session's W3 item); every id loads |
| TextFit | **529 / 0** | the P45 fail (Pets DescWell at 640x300) fixed, below |
| HudViews | 286/1 then **287/0** alone | first run: `small phone 640x300: a tap release with the hint on pulses the perfect band` (a 0.04 s wait while other checks ran async; transient) |
| UiLook 346/0, UiKit 505/0, ScreensUp 1836/0, ScreensPets 380/0, ScreensA 1975/0, ScreensB 990/0, ScreensC 4929/0 | PASS | |
| Feel 54/0, BossFx 105/0, ZoneLighting 32/0, PerfectFloat 74/0 | PASS | |
| World 30/0, Plots8 20/0, HazardWay 32/0 | PASS | on the M4 layout (M5_LAYOUT false) |
| AudioM4 | 56 / 6 -> fixed, re-run below | `id 0: all 83 keys play nothing ...`: tier A ids are wired now (M5-ICW); the id-0 block ran on the live skin |
| AudioM4 (after the fix) | **62 / 0** | |
| ScreensEvent | 354 / 2, after the fix **356 / 0** | `phone 874x402: E10 banner clear of the Huss button in a fight [(224,134)-(584,176) vs (582,152)-(798,368)]` (and 640x300): measured mid arrival pop (1.06) |
| TextFit after the EventBanner fix | 529 / 0 | |

## Fixes (each minimal, with its cause)
| Fix | Owner task | Cause |
|---|---|---|
| `Ui/Pets.lua`: DescWell height = `Kit.measure(desc, TY.small, cw - 10, true).Y + 4` (widest of all pets), card height grows by the same | M5-P45 (TextFit fail) | a fixed 40 px well; at 640x300 the text floor needs 40 + |
| `studio/checks/PetsClient.client.lua` step 7: only records of the probe's fake owners | M4 gate F9 / M5-P126 | the account's real pet passes put the local player's own pets in the records; `fakes[r.owner]` was nil (line 266) |
| `tools/check_nosteal.py`: ALLOWED `tools/audio/m5_build.py` + `earshot shield/block` only | M5-S-1 | earshot's library category name in a candidate's file path, not the mechanic; the scan is now 0 hits |
| `studio/checks/AudioM4.lua`: the id-0 block uses the skin's table with every id 0 | M4-05 / M5-ICW | tier A ids are real now |
| `studio/checks/ScreensEvent.lua` E10 fight row prints both rects | (diagnosis) | the row had no detail |
| `Ui/EventBanner.lua`: the small banner's right limit leaves 11 design px for the arrival pop | M4-F10-2 (banner) | the pop scales 340 px to 360 about its centre, 2 px onto the Huss button at phone sizes |
| `studio/checks/Saving.lua`, `SkinCheck3.lua`: "restored" rows assert the store the phase started on | M2-09 / M5 G0 norm | they asserted `HFB_Studio_Players`, which the stand-in norm never returns to |
| `studio/checks/Events.lua` S2: each rush start pairs with the first end after it (+ lives in the line) | M4-F10-1 | a rush already running when the window opened (stand-in record with zones beaten) shifted `ends[i]` by one |
| `studio/checks/GateRun.lua` + `GateData.lua`: `fresh = true` on NoDelay/a, FirstSession/all, Huss b..e2 (run only as a session's first call) | M5 G0 | they fail after other calls in one server, pass alone |
| New `studio/checks/MigrateV3.lua` (+ GateData row `MigrateV3/savingC`), `studio/checks/GateAuto.server.lua` (+ `probe`/`run` modes) | M5 G0 | the real v3 -> v4 step on the manager's record shape; batches without the MCP's 60 s / output limits |
| New `studio/checks/ProfileGuard.lua`, `studio/checks/StandIn.lua`; `Gate.lua` installs StandIn, `GateRun.lua` calls it first | G0 (the norm) | the standing rule |

## Repo scans
`tools/gate_scans.py` 6 of 6 clean (guard 139, skin 0 hits, labels 0, streaming 0, nosteal 0, assets 193/193).

## Play: smoke and the M2-M4 gate list (GateRun, stand-in profile, one fresh session per batch)
| Run | Result | First failing line / note |
|---|---|---|
| Play start smoke (probes installed, `M5_LAYOUT` false) | server 0 errors; 3 warnings are the installed probes' TestReports | client counted at the final smoke after cleanup |
| CoreLoop/a | 19 / 1 | `authority: steps 1-4 (12 profile changes, each with a server-side cause)` (known M4 transient; re-run below) |
| CoreLoop/b 36/0, Refusals/a 19/0, Refusals/b 32/0, BurstValues/a 32/0 | PASS | |
| BurstValues/b 29/0, Punch2 a/b/c 2/0 each, Bag a 22/0 b 11/0, Zones a 8/0 c 6/0, Hazards a 28/0 b 26/0 c 9/0, WalkSpeed 11/0, Base a 37/0 b 15/0, Upgrades 18/0, Offline a 20/0 b 9/0, **Rebirth a 19/0 b 7/0 c 8/0** (on the stand-in), Policy 16/0, Robux a 53/0 b 10/0 c 18/0, Spin 21/0, MovesM2Real/z4z6 53/0 | PASS | |
| NoDelay/a | 7/3 in batch, **10/0** alone | first: `enough mixed play: >= 10 fight releases and >= 4 hearts lost` (in the batch after BurstValues/b: the client probe was still busy) |
| FirstSession/all | 24/9 in batch, **33/0** alone | first: `16 the Starter Pack offer was sent once, after the upgrade` (ran after Robux/Spin in one session: their offer state) |
| Saving a / b / c, SkinCheck3/save (first pass) | 58/2, 19/1, 23/1, 4/1 | `restored: normal store` asserted `HFB_Studio_Players`: the rows now assert "the store it started on" (the stand-in); `a/ForceSave hook` flaky as at M3/M4 |
| Saving/a, Saving/b (after the row fix) | **60/0, 20/0** | |
| Saving/c (after the row fix; v1 -> v4 and v2 -> v4 through the real steps, the stand-in newer version and its step put back) 24/0, SkinCheck3/save 5/0, MovesM2Real z2 28/0 z5 28/0 z3 28/0, FrogMoves 15/0, Curves/a-good10 5/0 | PASS | |
| FightCamera a 6/2, b 8/0, a2 6/2, b2 6/2 | **FAIL (known, M4 G2)** | `M126/zneg-near-face FAIL real 1367x478 box[0.42,0.26,0.67,1.06] ... boss box corners outside the viewport`: the real Studio viewport is ultrawide (aspect 2.86); phone and 1280x720 pass. Owner **M5-F-2** (FightCamera ultrawide fix, W1) |
| Saving/d 42/0 (v4 keys: fresh, round trip, claims, rebirth reset, clamps, lock, size), Roam a 19/0 b 12/0 c 25/0, **Pets a 24/0, b 28/0, c 17/0, d 8/0** (b and c owed since P126: run on the stand-in, c6's rebirth included) | PASS | |
| Huss/a 30/0; Huss b, c, d, e, e2 in one session after Huss/a | 20/3, 4/1, 5/12, 2/4, 2/4 | first: `Huss/b double (two downs, no up): the second refused 'holding'` -> `seq` refusals cascade; each passes **alone**: b 23/0, c 22/0, d 17/0, e 6/0 (e2 below). Cause: cross-call state in one server; GateData now marks them `fresh` (GateRun starts a new session for them) |
| Huss/e2 6/0 (fresh), Training a 22/0 b 24/0 c 14/0, MovesM3 z1-3 179/0 z4-6 179/0 global 13/0, Events a 15/0 s 6/0 b 24/0 c 17/0 d 9/0 e 12/0 | PASS | |
| Events/s2 | 9 / 1 | `S2 each rush lasts LIFE (1 s)` (a 1 s timer row; re-run alone below) |
| **E2E all 20/0, m4a 14/0, m4b 9/0** (the scripted end-to-end player, real client, on the stand-in record across three sessions) | PASS | |
| SyncTest 60 2/0, 30 2/0, 15 2/0 | PASS | |
| **MigrateV3/savingC** (new): Saving/c in the same session, then the REAL v3 -> v4 step on a copy of the manager's own v3 record in the check store | **9/0** (+ Saving/c's 24 rows, no FAIL) | the real `steps[3]` is in place after Saving/c (the C-1 fix holds); every v3 value kept; tutorialDone/14/pad cash set (FirstBossPlaced); zonesSeen = [1]; written back valid |
| PlaytestBugs (P1, P2, P6; real client walking zones 1 and 6) | **27/0** | P2: 13 tags, 20 mode/offset changes in 10 s; P6: 954 aura-pad frames, worst offset 0.05 studs |
| PetsClient probe (fixed) | **36/0**, `PETSPROBE-DONE fails=0` | the M4 F9 error at line 266 is gone |
| CoreLoop/a (alone) 20/0; Events/s2 after the fix 10/0 | PASS | |
| RoamClient probe (owed since P126) | **19/0**, `DONE fails=0` (48 s) | |
| Stub skin (CheckSkin part 2): CoreLoop/a stub 20/0, b stub 36/0; SkinCheck3 save 5/0 then load 7/0 back to back | PASS | a first load 4/3 ran long after the save: MigrateV3 had removed the check-store record (`rawRemove`); save then load again passed |
| **Final smoke after cleanup** (no probes but the client log probe; `M5_LAYOUT` false; current world) | **server 0 errors 0 warnings, client err 0 warn 0**, `[HFB] server up`, `[HFB] client up`, no `failed to start` | the only warnings are the client log probe's own TestReports |

## End state
- Play stopped (`get_studio_mode` = stop). Gate cleanup PASS (TmpChecks, TmpChecksTraining, every probe, HFB_GateAuto, the
  PlaytestBugs/PetsClient/RoamClient probes and the client log probe removed); **0 `HFB_` attributes**; marker true.
- **The manager's profile: before v3 Power 636.7, cash $1,918, 1 boss; after (21:11, `ProfileGuard verify`) identical, PASS
  (deep equal, every key; leftAt unchanged: it was never loaded). Not restored because nothing ever wrote it.**
- Left in the Studio DataStores (Studio env only, harmless): `HFB_Studio_ProfileBackups/player_28683760_g0` (the backup),
  `HFB_Studio_GateStandIn` (the gate's stand-in record), `HFB_Studio_GateLog` (row logs).
- Place **not saved** (File > Save is the main session's); it holds the 21:0x sync. Lock released 21:12; no background loop.
- Scans after the last edit: `gate_scans.py` 6/6 clean, check_guard 142/0.

## What wave 1 must know
**Hot spots**
- The stand-in norm: every play check starts with `HFB_SaveOff = true` in edit mode and `TmpChecks.StandIn` (GateRun does it);
  a check that asserts the store name must compare with the store it started on. `GateAuto` runs long batches.
- Order-dependent checks: Huss b..e2, NoDelay/a, FirstSession/all only pass as the first call of a session (`fresh`).
- `Systems/Fight` (F-1) changes `Fight.Heart.why`: Refusals/a "stall rule" rows, Huss, NoDelay ("hearts lost"), Punch2/c,
  E2E E4/E5 and SyncTest read the M4 fight; run them with `HFB_FightAttack = false` once F-1 lands (plan).
- FightCamera a/a2/b2 FAIL on the real Studio viewport (1367x478 today, 2208x487 at M4): F-2's ultrawide fix.
- AudioM4's id-0 block now uses a zeroed table; S-2's M5 rows should check the wired ids load (Assets does today).
- Assets: 58 user-owned ids (main session W3 re-import).
- The v3 -> v4 migration of the manager's own record passes (MigrateV3); keep that row in G1/G2.

**Checks and build scripts that hard-code the old zone positions (gate Z = 236 + 120 (n - 1), room 120 deep, 76 wide)** and will
break or build the wrong world when `Config.Zones.M5_LAYOUT` flips (update to `Config.Zones.gateZ(n)` / `REGION`):
| File:line | What |
|---|---|
| `studio/BuildHazards.lua:149`, `:288` | `local z0 = 236 + 120 * (n - 1)` (hazard throat origin; Z-1 owns) |
| `studio/BuildStrip.lua:7-11, 100-112, 165-173` | lane ext 300..380, `z0 = 236 + 120 (n-1)`, `g0 = 380` for zone 2, `Lane .. z0 + 120`, pad walk check `236..956` (Z-1) |
| `studio/BuildSlice.lua:89-90, 93, 118-120` | zone 1 ground Z 236..380, lane 236..300, log crossing Z 248, boss pad X 233 Z 276 (Z-1) |
| `studio/BuildZones.lua:95` | `assert(FA.GATE_STEP == REG.ROOM_END)`: holds for M5 (`Zones.M5` ROOM_END 200, GATE_STEP 200); the rest of BuildZones reads Config |
| `studio/BuildHub.lua:121-182, 228, 266, 431` | hub depth to Z 236 (the gate wall): unchanged by M5 (gate 1 stays at 236), listed so nobody moves it |
| `studio/checks/PlaytestBugs.client.lua:36, 62-66, 320` | `LANE_X, GATE_FIRST, GATE_STEP = 206, 236, 120`; walk legs at z0 + 15..95 |
| `studio/checks/Curves.lua:277` | walk distance `200 + 120 * (z - 1) + 20 * k` (the economy curve's walk) |
| `studio/checks/HubMeasure.lua:14`, `GreyboxMeasure.lua:10` | gate exit `Vector3.new(206, 3, 234)` (gate 1, unchanged; walk-time targets change with 200-stud rooms) |
| `studio/checks/ContractM5.lua:129-131` (row D7) | asserts the place is still on the M4 bounds: flips to FAIL by design when Z-2 sets `M5_LAYOUT = true`; update D7 then |
| `studio/checks/World.lua:34`, `BuildExtras.lua:43`, `BuildZones.lua:94` | read `FA.GATE_FIRST + FA.GATE_STEP` (follow Config; fine) |
| `src/.../Systems/Roam.lua:152`, `Controllers/BossVisuals.lua:73`, `Controllers/Feel.lua:1445`, `Controllers/ZoneLighting.lua:67` | read Config (follow the flip; fine) |
Not found hard-coded: HazardWay, Hazards, E2E, FirstSession, Roam, RoamClient, Events, Zones read world parts or Config.

## On-screen checks for the main session (UNVERIFIED until looked at)
1. Pets screen at 640x300: every card's description whole inside its white well (taller cards now), buttons below it.
2. A Titan or Rare Rush banner during a fight at 874x402 and 640x300: the small banner's pop never touches the Huss button.
