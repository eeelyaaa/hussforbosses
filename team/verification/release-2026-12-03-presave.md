# Pre-save release regression, 2026-12-03 (scripter-presave2, opus)

Build = `42c70a9` + the uncommitted work since: TUT-TRAIL-FIX, M7-NO-TOO-STRONG, LOCKED-SPOTS, the meter reward chip, COULD-HAVE
(`Shop.CouldHave`), the real giant model (Models rows, SetupBosses `Boss_sp_giant`, Head joint), plus this task's changes (section 1).
Studio MCP, lock `scripter-presave2` held throughout (renewed every ~15 min, released at the end). Place guard true, PlaceId
139279056607944, skin `brickbrawl` read back before and after every edit batch. Stand-in profile only: every Play armed with `HFB_SaveOff`
and `HFB_AgentGuard = os.time() + 1800` set last and read back (`ARMED ...` lines); GateRun / M7 sessions moved the player to
`HFB_Studio_GateStandIn` first; the TutorialTrail and Gamepad probes ran on the in-memory temp profile (`HFB_SaveOff`, no StandIn swap: see 3).
Nothing saved, published or committed.

One fresh session: one DevSync (`255 files`, every module swapped), then the four forced module swaps listed in section 4 (comment-only
edits of `Systems/FlagWorld.lua`, to get fresh modules). Every `src/` file compiles (`loadstring` of all 255 synced scripts: 0 bad), and
every changed `studio/` script compiles. Last sync: `0 changed`.

## 1. Fixes made
| Item | Cause | Fix | Check |
|---|---|---|---|
| **Live safety: the giant's template was in Workspace for every Live player** (section 2) | `studio/SetupBosses` builds `Boss_sp_giant` on Z1's Fixed pad (Workspace, Persistent, opaque, CanQuery) like every boss template, regardless of GIANT | `Systems/FlagWorld.lua`: new "specials' world templates" rule: a template whose special has a flag (`Config.Specials.ROWS[id].flag`, so `sp_giant` -> GIANT, later `sp_scrap` -> RED_PANDA) is moved to `ServerStorage.HFB_FlagTemplates` at server start while its flag is off, and back to its old parent when the flag turns on (Studio hooks). `Main.server.lua`: FlagWorld starts FIRST (before Session), so no joining client ever receives it. The saved place keeps the template on the pad (needed when GIANT is on) | FlagsOffM7 O9 / O10a (play, 26 flags off): server none in Workspace, held 1; client: no model, none tagged, no template taken. TplToggle 5/0 (GIANT off at runtime: held; on again: back on its pad, no empty folder). Control run with flags as Studio: model 1, tagged 1, template taken (the probe is not blind) |
| `FlagsOffM7` covered only the server | the brief's list (no meter, no chip, no zone goal, no could-have line, `Shop.CouldHave` refuses, no FlagWorld, no carry stack) had no client rows | new rows O9-O11 + client probe `studio/checks/LiveSafetyProbe.client.lua` (reports through `Profile.TestReport liveSafety`; fires the real `Shop.CouldHave` remote) | FlagsOffM7 **21/0** (first run 20/1: O10b read `built`, which is "build() ran" even with the flag off; the row now reads the root frame) |
| TutorialTrail probe T1 / T5 rows | harness, not the trail: (a) the daily Rewards pop-up fires for the join's first profile BEFORE StandIn moves the player and `HFB_TutorialReset` resets it, so a screen is up and hides the trail and pointer (REL-PT-1); a real new player's pop-up is held by the server during the tutorial (TUT-FIX-2). (b) A StandIn swap after the client already shows a later step leaves the client trail on that step's key (`bagBoss`) | probe closes a screen open at the join and says so (`T1 harness: ...`); the probe is run on the in-memory temp profile WITHOUT the StandIn swap (its header's own setup) | TutorialTrail **59/0 twice** (T1, T5, T5 wandered, past the gate, T8 from the zone, T8 walking with a boss 38 samples, rebuild, clear) |
| `tools/sync_group_data.py` deleted `studio/data` | hand source list missing m6/b, m6/c, m7; `unlink` of every data file first | sources = every `*.groups.json` under `assets-src/models` (any depth); duplicate names stop it; `--check` dry run; **refuses without `--write`**. Not a quick fix to make it write: `--check` says 26 data files differ from their sources (batches B/C in studio/data are hand-made pivot-only copies; z2_t2's source JSON is a newer build than the data the imported model was set up with). Writing would change SetupBosses pivots: modeler-3d decides per file | run without flags: `REFUSED`, exit 1; `--check`: 48 sources, 26 to write, 0 to remove; `studio/data` unchanged |

No game code failed a check. Nothing else changed in `src/`.

## 2. Live safety (every M7 flag off; FlagsOffM7 + LiveSafetyProbe, 26 Live-off flags forced off from the server's start)
**The giant template.** Before this task: `Workspace.Zones.Z1.Pads.Fixed.Boss_sp_giant`, at (233, 15.3, 275.6), 36.4 x 28.7 x 14.7 studs,
feet on the pad in zone 1, Persistent, 4 opaque MeshParts + Body_Neon (CanCollide false, CanTouch false, CanQuery TRUE on Body/Fists/Sig).
Built by SetupBosses whatever the flag, so it replicated to EVERY Live client with GIANT off: the meshes and atlas downloaded, drawn (a 28-stud
giant standing in zone 1) until the client's `BossVisuals` captured it and `padHide` set `LocalTransparencyModifier = 1` (the first seconds
of a join), raycasts could hit it, and the client kept a template clone. Not reachable (no collision), not fightable (O3: no roamer,
`Fight.Start z1_giant` = 'bad'). **Now: absent.** The server moves it to `ServerStorage.HFB_FlagTemplates` before any start() yields; no Live
client receives it, so its triangles, memory and download do not reach Live players (O9 / O10a). With GIANT on (Studio, and Live at its
release) nothing changes: it stays on its pad and is hidden by the client as every template is.
| Row | Result |
|---|---|
| O1 / O1b the 26 Live-off flags off on the server and in the client copy | PASS |
| O2 Events.State has no M7 key; O3 / O3b no giant roamer even after `GiantForce start`, `Fight.Start z1_giant` = 'bad' | PASS |
| O4 / O4b no `ReplicatedStorage.HussMeter`, a paid release counts nothing; O5 `Profile.Seen calendar` = 'off'; O6 no M7 analytics | PASS |
| O7 stand-in profile live (core loop); O8 / O11 `Offers.askCouldHave` 'off' for both pets, nothing pending | PASS |
| **O9** no giant model/template in Workspace, held in ServerStorage; **O9b** no `Workspace.FlagWorld`; **O9c** no `CarryLimit` | PASS |
| **O10a** client: no giant model, none tagged `HFB_Boss`, no template taken | PASS |
| **O10b** client: meter bar, zone-goal chip, event chip: no root frame, nothing shown, no `HussMeterBar` / `ZoneGoalChip` in PlayerGui | PASS |
| **O10c** could-have line and bonus chips off; **O10f** the real `Shop.CouldHave` remote answers `{ ok = false, reason = "off" }` | PASS |
| **O10d** no FlagWorld / HussMeter / CarryLimit on the client; **O10e** every Live-off flag false in the client copy | PASS |
Unflagged on purpose and exercised: LOCKED-SPOTS (LockedSpots 45/0), the trail fix (TutorialTrail 59/0 x2), no TOO STRONG (ScreensM7Goals
1261/0, ZoneGoals/a 24/0, grep: no TOO_STRONG / tooStrong / "TOO STRONG" in src or studio).

## 3. The table (PASS / FAIL)
### Edit mode (after the fresh sync; skin brickbrawl read back after every batch)
| Check | Result | Note |
|---|---|---|
| CheckSync / CheckSkin / Features / ContractM7 | 7/0 / 13/0 / 14/0 / 28/0 | CheckSkin run with `HFB_CheckSkinNoArm` (see section 4); Features prints the known "require with invalid argument(s)" harness noise |
| SaveV6 / SaveV7 | 49/0 / 23/0 | |
| ScreensA / ScreensB / ScreensC | 3025/0 / 990/0 / 6950/0 | |
| ScreensUp / ScreensPets / ScreensRewards / ScreensFight / ScreensEvent | 3177/0 / 474/0 / 350/0 / 506/0 / 472/0 | |
| ScreensM7Chip / ScreensM7Goals / ScreensM7Pets | 635/0 / **1261/0** / 381/0 | Goals: the TOO STRONG block is one row now (no-too-strong) and the meter reward chip rows are in |
| ScreensTutorial | 6008/3 | known step 6 (3 rows), accepted |
| HudViews / HudDesktopCenter / TextFit / RunButtonDesktop | 287/0 / 192/0 / 1121/0 / 112/0 | |
| ModalDim / RushChipFight / UiKit / UiLook | 210/0 / 370/0 / 505/0 / 376/0 | |
| UiFun | 112/2 | A6, A8 known; A16 passed |
| SpeedChip / Meter / ReleaseSmallFixes / PermRate (edit) | 200/0 / 34/0 / 1053/0 / 10/0 | |
| **LockedSpots** / **CouldHave** (edit) | 45/0 / 149/0 | |
| Calendar / GiantFeel (edit) / M7Feel (edit) | 49/0 / 31/0 / 24/0 | |
| **StandIns** | **13/0** | z1_t0 row and the giant template row pass |
| **SetupBosses** (rebuilds every boss from BossScratch) | **894 PASS, 0 FAIL** | `sp_giant` from `BossScratch.sp_giant_atlas`, empty Head joint at rest, 36.40 x 28.70 x 14.70, H 28, feet 0.000 from the pad |
| AudioM4 / M5 / M6 / M7 | 62/0 / 47/0 / 59/0 / 51/0 | on fresh modules, brickbrawl (section 4) |
| Accept7 (edit) / ReleaseUi / Feel / FeelM6 / RelModelEdit | 29/0 / 430/0 / 78/0 / 60/0 / 8/0 | |
| TutorialPhone | 268/2, 265/2, **270/0** | flaky: 640x300 pointer right/above (run 1), tablet target-left (run 2, fresh modules), clean (run 3). Known order-dependent row (overnight gate); not the trail fix (pointer is `Ui/Tutorial`, unchanged) |
| Assets | 1/1 | known: `Icons.autoCollect` 77865582015880 is user-owned, not the group's (accepted list) |
| Gamepad (play probe, ForceInput gamepad, temp profile) | **78/0**, 7 UNVERIFIED (as before) | |

### Play mode
| Check | Result | Note |
|---|---|---|
| **FlagsOffM7** (26 Live-off flags off from server start) + LiveSafetyProbe | **21/0** | section 2 |
| TplToggle (inline: GIANT off / on at runtime) | 5/0 | |
| CoreLoop/a, /b | 19/1 in the batch ("12 profile changes", known first-run timing); **20/0 fresh**; /b 36/0 | |
| Saving/a-e | 60/0, 20/0, 24/0, 47/0, 14/0 | |
| Upgrades/a, UpgradesStale/a | 24/0, 21/0 | |
| Huss/a; Huss/c fresh | 30/0; 23/0 | |
| Bag/a, /b; Base/a, /b; WelcomeCash/a; PermRate/a fresh | 22/0, 11/0; 39/0, 15/0; 10/0; 17/0 | |
| Rewards/a-e; /f fresh | 36/0, 16/0, 32/0, 18/0, 12/0; 28/0 | |
| Tutorial/a-j (one session) | 18/0, 12/0, 9/0, 20/0, 9/0, 6/0, 5/0, 5/0, 6/0, 10/0 | |
| E2E/all, m4a, m4b | 20/0, 14/0, 9/0 | |
| Robux/a, /b; /c fresh | 53/0, 10/0; 18/0 | |
| Offline/a, /b, /c (each fresh) | 20/0, 9/0, 8/0 | |
| Pets/a-c; /d, /e fresh | 24/0, 28/0, 17/0; **8/1 then 9/0**; 13/0 | Pets/d d2 once: the first State after `Passes.refetch` owned fewer passes than the last (Roblox's real pass answers arriving one by one); Pets code unchanged; clean on rerun |
| Events/a-e | 19/0, 24/0, 17/0, 9/0, 12/0 | |
| Analytics/a-c; /d fresh | 31/0, 14/0, 15/0; 7/0 | |
| RelModel/a (client probe installed) | 13/0 | 8/5 in a batch without the probe (harness) |
| RelCarry a, b, v2-v4, d1, d2, s1-s6; c fresh; v1 fresh | 16, 10, 14, 9, 10, 16, 12, 4, 6, 6, 4, 6, 5; 16; 12: all 0 FAIL | |
| **GiantA a / b / c / d** (each fresh) | 21/0 / 15/0 / 10/0 / 11/0 | with the real model and the template rule |
| **GiantFeel** play / **M7Feel** play | 11/0 / 5/0 | |
| **CarryStack a / b / c / d / e** (each fresh) | 24/0 / 13/0 / 19/0 / 14/0 / 12/0 | |
| **ZoneGoals/a** / **Underdog/a** | **24/0** / 19/0 | ZoneGoals one row fewer than W2 (a5 removed with TOO STRONG) |
| **PetPrompts a / b** / **CouldHave a** | 27/0 / 13/0 / **32/0** | |
| **Accept7** play / **Rotation/a** / **FlagWorld/a** | 11/0 / 22/0 / 14/0 | |
| **TutorialTrail** probe (T1, T5, T8; temp profile) | **59/0, 59/0** | section 1 (first two runs with the StandIn swap: 55/4, 60/1, harness) |
### Repo scans
| Scan | Result |
|---|---|
| `tools/gate_scans.py` | **7 of 7** clean |
| `check_guard` / `check_features` / `check_skin` / `check_streaming` / `check_analytics` / `check_labels` / `check_nosteal` / `check_assets` | 344 scripts 0 without / 29 flags, 3 on for Live, 0 problems / 0 hits / 0 / 0 / 0 / 0 hits / 565 of 565 recorded |

## 4. Harness notes (not game failures)
1. **My mistake, caught and redone:** the first edit pass ran `CheckSkin` without `HFB_CheckSkinNoArm`; it ARMS `HFB_ForceSkin = stub` at its end.
   Modules loaded after that loaded the stub skin: AudioM4 13/8 (+error), AudioM5 17/16, AudioM7 44/7 then 29/22, StandIns 12/1. Cleared the hook,
   removed `ServerStorage.HFB_SkinCheck`, forced a fresh module swap, and re-ran EVERY edit check above on brickbrawl (the table is that rerun).
2. Edit-mode `require` caches across checks (team/CLAUDE.md M1-01b); a fresh swap needs a src change. Four comment-only edits of
   `Systems/FlagWorld.lua` were used for that (they are in the diff).
3. Order-only / flaky rows seen today: CoreLoop/a first run, Pets/d d2 (1 of 2), TutorialPhone (2 of 3), UiFun A6/A8 (known). Each passes on its own run.
4. `run_script_in_play_mode` returns every log line (30-70 KB): today's play sessions ran through a temporary `ServerScriptService.HFB_PresaveRunner`
   (and `HFB_GateAuto` for batches) that wrote only PASS/FAIL/summary rows to `HFB_Studio_GateLog` (keys `ps3-*`), read from edit mode. Both removed.

## 5. Files changed by this task (game repo)
- `src/ServerScriptService/Systems/FlagWorld.lua` (specials' templates held while their flag is off; `FlagWorld.applyTemplates`, `FlagWorld.heldTemplates`)
- `src/ServerScriptService/Main.server.lua` (FlagWorld starts first)
- `studio/checks/FlagsOffM7.lua` (O9-O11), `studio/checks/LiveSafetyProbe.client.lua` (new), `studio/checks/TutorialTrail.client.lua` (join-time screen)
- `tools/sync_group_data.py` (source list, `--check`, refuses without `--write`)
- `team/audits/m7-security.md` (addendum: `Shop.CouldHave`, `Shop.openAt`), `team/verification/m7-part-one-gate.md`, this file, `team/decisions.md`,
  `team/lessons.md`, `team/board.md`

## 6. End state
Edit mode (`stop`). Workspace attributes `HussForBosses` only. StarterGui empty. No `TmpChecks`, `TmpChecksUpgStale`, `TmpChecksPermRate`,
`HFB_GateAuto`, `HFB_PresaveRunner`, probes (pad, RelModel, TutorialTrail, LiveSafety, gate probes), `ReplicatedStorage.FeatureFlags`,
`Workspace.FlagWorld` or `ServerStorage.HFB_FlagTemplates`. Removed check leftovers: `Workspace.AudioM4Check`, `AudioM4Pet`, `AudioM5Check`,
empty `HFB_Audio` / `HFB_ClientFx`, and the check result StringValues in ServerStorage (`HudViewsResult`, `HudDesktopCenterResult`,
`RunButtonDesktopResult`, `SpeedChipResult`, `SmallFixReport`). `Boss_sp_giant` is on Z1's Fixed pad in the place (rebuilt by SetupBosses, as
the save needs it). Left as found: `ServerStorage.Folder` holding one Sound `F` (rbxassetid 127740860120528; origin not established,
server-only, never replicated), `ServerStorage.FlagWorld`, `HFB_Clips`, the scratch folders. Last sync `0 changed`. Lock released. Not saved.

## 7. On-screen checks owed (main session; UNVERIFIED until looked at)
1. Join with every M7 flag off (`HFB_Flag_<NAME> = off` for the 26 Live-off flags in edit mode, then Play): walk to zone 1's far end: no giant, no
   28-stud shape for even a moment at the join; no meter, no zone chip, no could-have line.
2. Tutorial on a really fresh profile (phone 874x402 and 640x300): trail to the bag pad at T1, edge pointer with "N STUDS" at T5 when looking
   away, T8 walking with the Bag Brute: dashes only ahead, all yellow over ink, flat, none under the feet (from `tutorial-trail-fix.md`).
3. Locked spots (`locked-spots.md` items 1-7) and the could-have line (`m7-could-have.md` items 1-6), the meter reward chip.
4. The giant in zone 1 with GIANT + BOSS_HOURS on (`m7-model-import.md` camera lines 1-6).

## VERDICT: READY
No failure traces to game code. The one Live-safety gap (the giant template replicating to Live players with GIANT off) is fixed and proven
from the client. Every listed check passes in its own run except the accepted rows (ScreensTutorial step 6, UiFun A6/A8, Assets autoCollect icon)
and the flaky rows in section 4. Ready for the main session's on-screen pass (section 7), the save and the local commit.
