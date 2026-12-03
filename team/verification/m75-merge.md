# M75-MERGE: W2 merge run (scripter `scripter-m75merge`, opus, 2026-12-02 night)

**Status: DONE.** The tree parses and loads. Every check on the list ran. Every FAIL is either fixed or listed below as known.

Studio turns (lock `scripter-m75merge`):
- **Turn 1** (22:13:45 to 22:24:56): edit mode only. It stopped at the usage limit.
- **Turn 2** (23:03:16 to 23:53:35): edit mode, then about 45 play sessions, one fresh session per batch.

Both turns started in mode `stop`, with no other agent's check still printing. The place was not saved and nothing was committed. Changes are in the game repo only, except the vault note.

## The manager's profile (proof)
- **Backup.** Taken before the first play batch with `HFB_ProfileGuard=backup`, tag `m75merge_2026-12-02`, to `HFB_Studio_ProfileBackups/player_28683760_m75merge_2026-12-02` (backup UpdatedTime 1796281877048).
- **Live record at the start:** UpdatedTime **1796273904519** (v7, power 12,725, cash 1,404,578.2, 3 bosses).
- **After the last cleanup:** UpdatedTime **1796273904519**, unchanged. `ProfileGuard verify` printed "PASS live equals the backup".
- **Every play session** ran on `HFB_Studio_GateStandIn`. The play script first checked that SaveOff, AgentGuard and no ForceSkin were set, and stopped otherwise. The server line read `skin=brickbrawl` in every session.

## Results (pass / fail; E = edit mode, P = play session number in order)
| Check | Session | Result |
|---|---|---|
| Parse sweep (`loadstring`, with negative controls) / require sweep (Shared + ServerScriptService) | E1, E2 | 275 scripts 0 bad / 175 modules 0 fail; repeated after every sync, 0 bad |
| ScreensM75, ScreensA, ScreensB, ScreensM7Goals, ScreensM7Pets, ScreensM7Chip, ScreensUp, TextFit, CheckSkin | E1 | 692/0, **3030/0**, 990/0, 1261/0, 369/0, 631/0, 3177/0, 1121/0, 13/0 |
| ScreensFight | E1 | 505/**1**: F11, the TIME! stamp at 640x300. Known since `run-button-desktop.md` and timing-dependent (gui-designer's file). Not from W2 |
| NoticeStuds x5 viewports | E1 | 291/18 at the first three viewports (two check bugs) -> **309/0 x5** |
| ScreensEvent, FightHeader, ScreensC, ScreensW5, UiLook | E1, E2 | 472/0, 1029/0, 6950/0, 126/0, 376/0 |
| UiFun | E2 | 112/**2**/1 UNVERIFIED. A6 is the `Heartbeat` in `Kit.lua:3351`, which is in HEAD, so not from W2. A8 is badge hop timing in edit mode. Both pre-existing, left FAIL |
| Z7Moves | E2 | 143/9 (SETUP's run) -> 146/6 (exact `_atlas` lookup) -> **148/4**. The 4 left are the E2 walk cycles (below) |
| M75Feel, MovesM6, FightBackFx, Feel, FeelM6, M7Feel, GiantFeel | E2 | 28/0, 437/1 -> **438/0** (G1 rebase), 380/0, 81/0, 60/0, 24/0, 31/0 |
| Zone7Tables, ContractM75, Features, StandIns, Z7Setup, WorldZ7, BossFx | E2 | 40/2 -> **42/0** (D1/D3 rebase), 37/0/0 pending, 14/0, 17/0, 103/0, 50/0 (run twice: the ten templates in ZONE7, then after M1), 105/0 |
| Stomp (incl. new **B6**: a carrier at 80 studs/s inside the print at foot-down is hit, tolerance 3) | E2 | 26/0 |
| PreSaveFlagWorld (new), plain / proof | E2 | 3/0 / **8/0**. The proof put back 5 pieces, 43 held parts and 18 shifted parts; 8113 Workspace parts identical; `_held` gone |
| Meter, Accept7 (edit), SaveV6, SaveV7 (ZONE7 off) | E2 | 34/0, 29/0, 49/0, 23/0. The first run with SaveOff still armed gave temp profiles; rerun with SaveOff off in edit mode |
| AudioM75, AudioM7, AudioM4, AudioM5, AudioM6 (after Sounds.lua was final) | E2 | 80/0, 52/0, 62/0, 47/0, 59/0. First runs: 19 FAIL plus an error / 16 / 1. The checks were written for ids 0; rebased (below) |
| The 37 uploaded sound ids: owner + load | E2 | **37/37** `Group:432262304`, AssetType 3 (Audio), PreloadAsync Success, 0 pending |
| Repo tools: check_features, check_guard, gate_scans, check_analytics, check_skin | - | 0 problems; 389/0; **7/7** (was 4/7); 0; 0 hits |
| RedPanda a, b, c | P1-P5 | 19/0, 14/0; c 11/1 -> **12/0** (12a rebase) |
| Rotation a; AutoCollect a, b | P6-P8 | 22/0; 19/0, 10/0 |
| Bag7; Bag a, b | P9-P10 | 21/0; 22/0, 11/0 (GateData has no `Bag/c` call) |
| **Rebirth a, b, c** | P11 | **19/0** (1,999,999 refused 'power'; exactly 2M accepted by the server), 7/0, 8/0 |
| **StompPlay b** (b10 with the clock fix), StompPlay a | P12-P13 | **17/0** (b10 PASS: `Clock.offset()` 0; client minus server 0.007 s median over 38 echoes), 9/0 |
| Stampede a | P14-P15 | 17/1, then 16/2. Measured-walk tolerance rows only: a2 0.63 then 25.1 vs 27 ±1.5; a7 61.5 vs 56.25 ±2.5. Server speeds are exact (a4 45, a6 56.25, a8 80). The new L1 rows a2b and a2c pass. FLAKY, left FAIL |
| Stampede b, c | P16-P17 | 12/0, 17/0 |
| Hazards a, b, c (ZONE7 off) | P18 | 28/0, 26/0, 9/0. The old GateRun counted "hook left armed HFB_Flag_ZONE7" and cleared the hook after a: runner fix |
| Base a (incl. **L3** row), b (ZONE7 off, fixed GateRun) | P19 | 40/0, 15/0, with no armed-hook FAIL |
| Huss a, c; Offline a, b, c; Analytics c (c9b EnteredZone7); Saving a, b, c; Training c | P20-P24 | 30/0, 23/0; 20/0, 9/0, 8/0; 20/0; 60/0, 20/0, 24/0; 14/0 |
| Underdog a; Accept7 play | P25-P27 | 19/0; 10/1 -> **11/0** (P5 rebase) |
| BoardPower (play, then removed) | P28-P29 | Client failed 2 the first time (the stand-in seam had no signal) -> **server 0 / client 0 fails** |
| Gamepad | P30 | 77/0 (7 UNVERIFIED: G7a, G7h, G3.starter, G8c, G8d, G9a, G9b) |
| Regressions from REQUIRED[1]: FirstSession all, Pets c, Robux a, b, c, E2EG3 all | P31-P33 | 13/0, 17/0, 53/0, 10/0, 18/0, 22/0 |
| **Flag-off proof, Live flag set** (29 hooks = Live values): FlagsOffM7 incl. O10 client half; RedPanda off | P34-P35 | **23/0**; 8/1 -> **9/0** (setup row rebase) |
| FlagWorld a | P35, P43-P44 | W7a-c PASS under the Live set. W3a/W4a need Studio defaults: 16/1 -> **17/0** (W4a rebase) |
| Six-zone regressions, Live flag set: ZoneGoals a; Rewards a-f (incl. **d7 f11b**); Upgrades a; Events a, s, s2, b, c, d, e, r; Curves m5 | P36-P42 | 24/0; 36/0, 16/0, 32/0, 18/0, 12/0, 29/0; 24/0; 19/0, 6/0, 10/0, 24/0, 17/0, 9/0, 12/0, r 7/1 -> alone **8/0** (order effect after e); 27/0 |

## Edits (file: what and why)
**Game code (`src/`)**
- `Systems/Bag.lua`: `local features = ...` first. Defect 1, "Ambiguous syntax".
- `Config/Features.lua`: the Studio listener in `publish()` disconnects when its module is gone. Defect 2, the `require(script.Parent)` noise. Listeners left by instances from before the fix keep printing until Studio restarts.
- `Systems/Zones.lua`, `Shared/Net.lua`, `Controllers/Clock.lua`: `Zones.Clock = { serverTime, offset }`; the client uses `offset` only (M75-CLK-1).
- `Systems/Base.lua`, `Controllers/Base.lua`: precious uses `Ids.isSpecial` (defect 6). `Base.trySell(player, sure)` refuses a carried special without `sure` (L3).
- `Ui/Confirm.lua`: the carried sale sends `{ sure = true }` (L3, in the same sync as the server line).
- `Shared/Ids.lua`: PANDA-JOIN line uncommented (defect 5).
- `Skins/brickbrawl/Models.lua`, `Skins/stub/Models.lua`: `bags[7]` = `Bag_Fossil` / `Bag_t7_stub`.
- `Systems/FlagWorld.lua` (M1):
  - `show()` writes its undo record on the parts: `FW_HeldFrom` (path), `FW_ShiftFrom` (CFrame), `FW_TagAdded`.
  - `hide()` clears them.
  - New `FlagWorld.reconcile()`, called first in `start()`. It puts shown pieces back, unholds held parts, unshifts and untags. It warns only if it found something.
- `Systems/Carry.lua` (L1): `fightZone` comes from the fight's roamer id; the Stampede starts only for zone 7.
- `Systems/Hazards.lua`, `Config/Hazards.lua` (L2, TEAM CALL M75-HZ-5): hazard 7's tolerance is capped at `STOMP.tol_max = 3`.
- `Shared/Moves/sig/z7_t2.lua`, `z7_t4.lua`: the last key of the charger gloat brings Head to rest. Z7Moves F asks every overlay to end at rest; it is the same key time and ease, numbers only.
- `Controllers/PandaMoves.lua`: the `stream-ok` marker. The lookup is re-read on every event; check_streaming flagged it.

**Checks and tools**
- `checks/ScreensA.lua`: the top-bag row follows `tierMax()`; a new BAG7-off row (defect 4).
- `checks/Rewards.lua`: new f11b.
- `checks/Base.lua`: new L3 row.
- `checks/Stomp.lua`: new B6.
- `checks/PreSaveFlagWorld.lua`: new.
- `checks/Z7Moves.lua`: `realGroups` looks up the exact `<id>_atlas`.
- `checks/NoticeStuds.lua`: two check bugs. The underdog wording has no "the" (the live `Names` string). The plate's own Studs alpha is judged, because `Kit.studAudit` walks descendants only.
- Rebased to the state W2 itself made, same intent (TEAM CALL M75-MERGE-1):
  - `MovesM6` G1: 38 -> 50 real rows.
  - `Zone7Tables` D1/D3: real rows and `sp_scrap`.
  - `Accept7` A11 (PANDA-JOIN) and P5 (real templates held in ServerStorage).
  - `RedPanda` setup row in phase off, and 12a (sweep 1 s -> 3 s: pads fill in whole seconds, so a 1 s sweep left no whole second for the panda; measured 0 runs, 3 empty skips).
  - `FlagWorld` W4a: the ZONE7 world stays shown in Studio.
- `checks/AudioM75.lua`, `AudioM7.lua`: "render state" is a zero-id fixture, plus a live-skin row (TEAM CALL M75-MERGE-2). The rattle speed allows the subtle variation step.
- `checks/AudioM4.lua`: stompSlam, stompNear and rexCollapse are covered elsewhere (AudioM75); they shake only.
- `checks/BoardPower.client.lua`: the stand-in seam's change triggers `NameBoards.apply`, as the Player attribute signal does for real players.
- `checks/CheckLib.lua`, `checks/GateRun.lua`: the runner's own flag hooks (the Live set) are kept, not counted, and restored between calls (TEAM CALL M75-MERGE-3).
- `tools/check_nosteal.py`: allows "shield" in Triple Horn's move file; it is a pose, not the mechanic.

**Team files**
- `team/assets.md`: the 78 M7.5 mesh ids and the 37 sound ids (check_assets).
- `team/release-readiness.md`: row 5b, the pre-save check.
- `team/decisions.md`: the M75-MERGE section.

## Still FAIL or NOT RUN (and why)
- **Z7Moves E2 walk cycles: design, for the animator.**
  - The lowest foot over 0.02 H, and plant share under 40%: z7_t3 0.068 H / 22 of 96; z7_t4b 0.044 H / 24; z7_t5 0.043 H / 30; z7_t2 0.125 H / 0 of 96.
  - z7_t2 never plants. Its `_geo7` feet value or its charger walk does not fit this model.
  - A move-table change beyond a small number; not mine.
- **Stampede a2 / a7:** measured-walk tolerance flakes (above). Server speeds are exact.
- **ScreensFight F11 and UiFun A6 / A8:** pre-existing, not W2 (above).
- **MovesM6Real (play probe):** NOT RUN. Its installer ran in edit mode by mistake and was removed; it is a play-only regression of M6 moves.
- **Tier 5/6 aura rows** for Tower Neck and Rumble Rex: not added. Not checked against a contract row.
- **Two-device and published-only items** (audit list 1-8, BoardPower 3): `two-device-checklist`.

## Lines for others
- **Main session.** Before ANY Save to Roblox, run `checks/PreSaveFlagWorld.lua` (release-readiness 5b). If ZONE7 is left on in edit mode for the manager's morning, it reads DO NOT SAVE until switched off. The server reconcile also covers a slip.
- **Animator.** The Z7Moves E2 numbers above.
- **gui-designer.** ScreensFight F11.
- **Vault.** Note `vault/inbox/notes/2026-12-02-checks-written-for-a-state-the-wave-changes.md`.

## On-screen checks owed (UNVERIFIED until the main session looks; gathered from every owner's list)
**874x402 phone**
1. Zone 7 strip and odds panel (`HFB_ZoneCardShow = "7:first"`, ZONE7 on).
2. Chip "ZONE 7: 25M" / READY.
3. Rebirth card's YOU KEEP line.
4. Rebirth screen at Power 1.5M (no button, "Reach 2M") and at 2M (button, badge).
5. Chip at 2.2M reads "ZONE 6: 2.5M".
6. Boss panel for z7_t6, z7_t1b and the panda: runner line, real-model portraits.
7. Rewards NEXT WEEK showing the panda.
8. Bag panel at Strength 33: "FOSSIL BAG TIER 7 / 7".
9. STAMPEDE! / PACK LOST plates.
10. Notices `underdog`, `meterFull`, `titanBeaten:3:z3_t5`, `titanGone:3:z3_t5` on studs; a blue info toast; a two-line underdog.
11. Plot boards' Power row, both faces, and from 40 studs; a 20-character name; a free plot blank.
12. Zone 7 throat: shadow grows before the foot, the foot lands as it fills, order gate side -> room side.
13. The pack runs behind a carrier and scatters with PACK LOST.
14. The ten signature fights; Rex's pile and glove wave.
15. Panda Big Scary, then dash, slap and home (`HFB_PandaEvery = 5`); the pad empties and cash rises.

**640x300 small phone**
16. The same strip, chip, rebirth card (may scroll), notices and board row.
17. ScreensFight F11 stamp vs hold bar.

**Any size / edit mode**
18. ZONE7 off shows today's screens: six rows, no Fossil Bag, COMING SOON.
19. Z7Templates beside an R15 avatar: size, colours, amber neon, feet on the floor, panda mitts and tail.
20. The Fossil Bag look (`m75-bag7-look.md`).
21. The Live build's zone 6 end wall is whole and no zone 7 shows.

**Gamepad emulator**
22. L1 / D-pad reaches Rebirth, the Boss panel buttons and Rewards.
23. The Huss button on a gamepad (G8d).

**Two devices**
24. Another player's Power on their board.
25. Both devices see the same stomp moment.

**By ear**
26. The 37 new sounds (they load and are group-owned; nobody has heard them in the game).
