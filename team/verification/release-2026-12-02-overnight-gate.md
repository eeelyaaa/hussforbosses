# Overnight integration regression gate, 2026-12-02 (scripter-gate, Opus)

Build = the working tree after tonight's fixes (REL-MODEL-1, REL-HUD-5, REL-UPG-3 + handshake, LOAD-1, TUT-ZONE1, BUG-PERM-1, NET-RATE-1,
PACE-3) plus this gate's own fixes (below). Studio MCP, `studio` lock `scripter-gate` held throughout (renewed every 10 to 15 min,
released at the end). Place guard true, PlaceId 139279056607944. Nothing saved, published or committed.

**Profile rule.** Stand-in profile only. `HFB_SaveOff = true` and `HFB_AgentGuard = now + 1800` were set as the LAST edit-mode step
(the earlier agent's guard value was cleared with every other `HFB_` attribute first) and read back in the same call before every Play
(the `ARMED ...` line of each session). Every GateRun session moved the player to the stand-in store first (`StandIn: OK
HFB_Studio_GateStandIn/player_28683760 ... notSaving:temp`). The manager's profile was never loaded. PlayStop was NOT run for that reason
(it writes the test player's normal Studio record; see "Not run").

**End state.** Edit mode; Workspace attributes `HussForBosses` only; TmpChecks, TmpChecksData, TmpChecksTraining, TmpChecksUpgStale,
TmpChecksPermRate, HFB_GateAuto, every client probe (gate probes, HFB_RelModelProbe, HFB_PadProbe, CarryVisible, TutorialTrail,
HFB_LoadProbe) and HFB_ZoneWalkTmp removed (`Gate: PASS nothing of the gate is left in the place`). The place holds the synced code
(DevSync 229 files, 0 updated on the last sync). GateLog rows left in `HFB_Studio_GateLog` (Studio store, keys og-*), harmless.

## GATE: FAIL

No failure traces to tonight's fixes. What still fails is (a) check rows that pin numbers from EARLIER approved changes and were never
re-baselined (REL-FIGHT-1 of 11-30, REL-BOSS-3 and PACE-2 of 12-01; this gate was told to update only tonight's numbers), (b) known
older UI rows, (c) one intended PACE-3 slowdown whose band needs the paper model re-run, (d) one cause not proven, and (e) PlayStop not
run. Each is listed with its cause below. The orchestrator decides whether these count as "already known" for the bug-fix rule.

## 1. Sync, syntax, scans, flags
| Item | Result |
|---|---|
| DevSync | 229 files (2 updated at the first sync after this gate's edits, 225 modules swapped); last sync 0 updated |
| Syntax: `loadstring` of every synced script | **229 / 229 compile** |
| check_guard | 310 studio scripts, 0 without the guard |
| check_skin | 0 hits |
| check_labels | 0 problems |
| check_streaming | first run **1 hit** (`Controllers/TutorialTrail.lua:98`, the client's own arrow): marked `stream-ok` (re-read on every ray); now 0 |
| check_nosteal, check_assets, check_analytics | 0 hits; 559/559; 0 problems |
| gate_scans | **7 of 7 clean** |
| Flags (`check_features.py` + `checks/Features.lua`) | 25 flags, 3 on for Live (AUTO_COLLECT, LEADERBOARDS, PLAYTIME_REWARDS, each "gate passed"), 0 problems; Features 14/0. LOAD-1 and the ClientReady handshake have no flag and ship on (`Config.Loading.NEEDS_HANDSHAKE = true`, `Main.client` starts `Controllers/ClientReady` last, `Systems/ClientReady` starts from `Systems/`) |
| Save checks | SaveV6 **49/0**, SaveV7 **23/0** (v6 and v7 profiles load); `Schema.VERSION = 7`, unchanged tonight (Data diff: one line in Session.lua, `resendProfile`); nothing writes a newer schema |

## 2. Check expectations updated (tonight's approved numbers only)
| File | Rows | Decision |
|---|---|---|
| `studio/checks/Bag.lua` | Strength cost row (L6 4,900, L15 960,000, L30 6.5B, L31 12B, L35 120B, total 273,592,573,850); rule `2700 x 1.8^(L-5)`; the L5 -> 6 buy at $4,900; the whole-table buy at $273,592,573,850 | PACE-3 |
| `studio/checks/Upgrades.lua` | paper rows 30 x 1.33^(L-1) (30 .. 5,087); total 20,411 from `Config.Upgrades.COST_GROWTH`; Chomp Frog $30/$40/$53; Base.State nextCost 40; the bought-cash row (spend $40 of $60 -> $20) | PACE-3 |
| `studio/checks/ContractM5.lua` | D11 pad $200 (`PAD_WELCOME_CASH == 200`) | PACE-3 (PACE-3-2) |
| `studio/checks/Training.lua` | D 3.1 totals mult 750.3B, cash 37.3B | PACE-3 |
| `studio/checks/Tutorial.lua` | d3/d4 labels $200; NEW row d6b: at T12 cash >= `Config.Bag.STRENGTH_COST[2]` (spec section 7) | PACE-3 |
| `studio/checks/ScreensA.lua` | boss panel price at level 3: $53 (was $51) | PACE-3 |
| `studio/checks/Rewards.lua` | f1 day-7 special table (tier-4 incomes 8/72/540/4,400/35K/240K; upgrade 240 .. 7.2M; sell 160 .. 4.8M); f20 $72/s | PACE-3 |
| `studio/checks/Curves.lua` | config read-back incomes (z2 9, z3 68, z4 540, z5 4,400, z6 30,000, z6_t6 1.8M); the model's SCOST, mult and cash costs; boss cost growth from Config (was the literal 1.3). Time bands NOT re-baselined (section 5) | PACE-3 |
| `studio/checks/Leaderboards.lua` | A2: `LEADERBOARDS.Live == true` (released in the 12-01 evening build, e62ec45; it is the committed, published flag) | the evening release (build-state 20:21) |
| NET-RATE-1 rates | already updated by scripter-permrate (Huss 20, Rewards InviteReport 8, Training Buy 12); all pass | NET-RATE-1 |

Not updated (not tonight's numbers): BurstValues, Huss/c, FightClock/b, E2EM5, E2EG3 (section 5). `tools/m5_design_numbers.py` and
`tools/ptr_econ.py` (PACE-3 section 7) not touched.

## 3. Fixes made (game code, smallest change, each with a check)
| Id | File | What | Check |
|---|---|---|---|
| PACE-3-W | `src/ServerScriptService/Systems/Base.lua` (tryPlace, ~line 390) | The first-pad welcome covers ANY first zone 1 boss: `max(PAD_WELCOME_CASH, Config.Upgrades.COST(base, 1) + Config.Bag.STRENGTH_COST[2])`. Zone 1 only, so a crate or later-zone first boss never mints more than $200 (z1_t6 tops out at $1,950). Once per account as before | NEW `studio/checks/WelcomeCash.lua` (play, Gate MODULES + GateData `WelcomeCash/a`): **10/0** (W1 Bag Brute 200, W2 Chomp Frog 200, W3 z1_t3 270 and T11+T12 affordable, W4 z1_t6 1,950, W5 z3_t1 200, W6 second place $0). W3 and W4 assert amounts the old flat $200 cannot give (not run against the old code); Tutorial/d with d6b 20/0 |
| GATE-SKIN-1 | `src/ReplicatedStorage/Skins/stub/Names.lua` | The stub skin lacked LOAD-1's `loading` strings (CheckSkin B "same key shape: 1 difference") | CheckSkin 12/1 -> **13/0** |
| GATE-UI-1 | `src/StarterPlayer/StarterPlayerScripts/Ui/Kit.lua` (badgeHop) | The hop counter counts live hops each call (hopTokens is weak-keyed: a badge dropped without Destroy left `stats.hops` high for good; after six, no badge hopped for the session) | UiFun A8 still fails (section 5); the counter itself no longer leaks |
| GATE-UI-2 | `src/ReplicatedStorage/Shared/Config/UiFun.lua` | `BADGE.MAX_HOPS` 6 -> 7 (the SPEED chip's "!" is a 7th badge; cosmetic; the orchestrator's open call) | as above |
| GATE-UI-3 | `src/StarterPlayer/StarterPlayerScripts/Ui/FightOverlay.lua` (fit) | `fit()` returns when the plate's row has lost its children (a HUD destroyed without `FightOverlay.destroy()`): the TutorialFixes lead "FightOverlay.lua:258 attempt to index nil with 'Padding'" | TutorialFixes: errored once in a batch before; **29/0** three times after (alone and after Features + PlaytimeRewards) |
| GATE-STREAM-1 | `Controllers/TutorialTrail.lua:98` | `-- stream-ok` marker (comment only) | check_streaming 0 |

Check-file repair: `studio/checks/ReleaseSmallFixes.lua` S3 "the catcher is the top object at the tile" (`GetGuiObjectsAtPosition`, 3 to
10 FAILs a run in edit mode while one tap switches screens on screen, seen by the main session 20:19) replaced by "the catcher draws above
the tile (tree draw order)": in the one Sibling-ZIndex ScreenGui the catcher's branch must have a higher ZIndex than the tile's where the
two branches part, and the catcher and its ancestors must be visible. ReleaseSmallFixes **1053/0** (was 1023/0 or 1020/3 to 999/16).
Gate harness: `Gate.lua` MODULES + `GateData.lua` PLAY gained WelcomeCash/a, RelModel/a, UpgradesStale/a, PermRate/a (the last three
need their edit-mode installers first, noted on the rows).

## 4. The table (counts are PASS / FAIL; "alone" = rerun in its own fresh session)
### Edit mode
| Check | Result | Note |
|---|---|---|
| CheckSync, CheckSkin, Refusals/live, BoughtScan, HudViews, PerfectFloat | 7/0, 13/0 (after GATE-SKIN-1), 6/0, 2/0, 287/0, 74/0 | |
| ScreensA, ScreensB, ScreensC | 3025/0 (after the $53 row), 990/0, 6948/0 | |
| BuildHub, BuildPlots, SetStreamingModes, BuildBags, World, Plots8, HazardWay, StandIns | 25/0, 30/0, 6/0, 16/0, 39/0, 20/0, 32/0, 13/0 | |
| Feel, BossFx, ZoneLighting, UiKit, UiLook, ScreensPets, ScreensEvent | 62/0, 105/0, 32/0, 505/0, 376/0, 434/0, 472/0 | |
| AudioM4 | 57/5 in the batch, 61/1 rerun, **62/0 right after a sync** | order: a stale emitter folder / pools from earlier edit checks |
| Assets | 1/1 | `Icons.autoCollect` 77865582015880 user-owned: ICON-AC decided "no change needed" |
| ContractM5, FightBackFx, ScreensFight, AudioM5, TextFit | 56/0, 380/0, 506/0, 47/0, 1121/0 | |
| UiFun | 111/3, 112/2, 111/3 | **A6** known (Kit Heartbeat); **A8** fails (section 5); **A16** "grey buy button carries the saving strip" failed 2 of 4 runs (flaky, not investigated) |
| ScreensRewards, ScreensZoneCard, BagBoss, ScreensW5, WorldHub | 250/0, 872/0, 46/0, 126/0, 25/0 | |
| ScreensUp | 3172/5 in batch, **3177/0 after a sync** | the 5 known order-dependent badge rows |
| ScreensTutorial | 0/3 (+ summary) | the 3 step-6 "red hit flash edge stays undimmed" rows: **older**, recorded as known in the 14:41 build (build-state) and identical in the evening gate; untouched by tonight's code (TUT-ZONE1 did not touch the dim) |
| Features, PlaytimeRewards, RewardsBadge, ScreensPlaytime, AutoCollectFeedback, PowerCounter | 14/0, 45/0, 13/0, 400/0, 22/0, 11/0 | |
| TutorialFixes | errored once in the batch, then **29/0** x3 | GATE-UI-3 |
| Leaderboards, LeaderboardsUi, SpeedChip, ScreensM6, ContractM6 | 63/0 (after A2), 31/0, 195/0, 389/0, 42/0 | |
| TutorialPhone | 0/3 (2 rows + summary) | 640x300 "pointer right / above on the correct edge": both land on the bottom edge because the right column, the top banner and counters fill the other edges in a HUD that earlier edit checks filled with tiles; gui-tut5 ran it 270/0 on fresh modules tonight. Order-dependent; not re-proven fresh here (no src change left to force a module swap). On-screen look listed |
| ReleaseSmallFixes | **1053/0** | S3 row repaired (section 3) |
| HudDesktopCenter, UpgradesStaleUi, RelModelEdit | **192/0, 25/0, 8/0** | tonight's |
| PermRate (edit), PermProbe | **10/0**, probe ran (all 9 ids PreloadAsync Success, group-owned; same as scripter-permrate) | tonight's |

### Play mode (GateAuto, one session per batch; `fresh` calls each in their own)
| Check | Result | Note |
|---|---|---|
| CoreLoop/a, /b | 20/0; /b 10/15 after /a in one session, **36/0 alone** | order |
| Refusals/a, /b | 19/0, 34/0 | |
| BurstValues/a, /b | **26/4** (alone too), **12/7** | stale since REL-FIGHT-1 (11-30: damage x (1/r)^2.5 above r 1): the r > 1 burst counts and the fights after a loss's cooldown. Not tonight's number |
| NoDelay/a, Punch2/a-c | 10/0, 2/0 x3 | |
| Bag/a, /b | 19/3 -> **22/0** after the PACE-3 rows; 11/0 | |
| Zones/a, /c, /e; Hazards/a-c; WalkSpeed/a | 9/0, 6/0, 13/0; 28/0, 26/0, 9/0; 11/0 | |
| Base/a, /b; Upgrades/a | 39/0, 15/0; **24/0** (PACE-3 rows) | |
| Offline/a-c; Rebirth/a-c; Policy/a | 20/0, 9/0, 8/0; 19/0, 7/0, 8/0; 16/0 | |
| Robux/a, /b, /c; Spin/a | 53/0, 10/0; /c 15/3 in batch, **18/0 alone**; 21/0 | order (Starter Pack offer already sent this session) |
| FirstSession/all | 13/0 | |
| Saving/a-e | /a 59/1 in batch, **60/0 alone**; 20/0, 24/0, 47/0, 14/0 | order |
| SkinCheck3/save, MovesM2Real (z4z6, z2, z5, z3), FrogMoves | 5/0; 53/0, 28/0, 28/0, 28/0; 15/0 | |
| Curves/a-good10, Curves/m5 | 5/0; **26/1** | m5: "income at 120 min 16.6M/s under the band [18.3M, 60.8M]": PACE-3's intended slowdown (z6 x0.6); the band is the old paper run (section 5) |
| FightCamera/a, b, a2, b2 | 10/0 x4 | |
| Roam/a-c; Pets/a-e | 30/0, 12/0, 34/0; 24/0, 28/0, 17/0, 9/0, 13/0 | |
| Huss/a, b, c, d, e, e2 | 30/0, 23/0, **20/2**, 17/0, 6/0, 6/0 | /c Hard rows ("a tap deals 20"): stale since REL-FIGHT-1 (Hard = r > 1) |
| Training/a-c | 23/0, 24/0, 14/0 | PACE-3 totals |
| MovesM3/z1-3, z4-6, global | 177/2 in batch (z3_t3 yaw 330 vs 330 limit), **179/0 alone**; 179/0; 13/0 | timing |
| Events/a-e, s, s2, r | 19/0, 24/0, 17/0, 9/0, 12/0; s 5/1 and s2 8/2 in batch, **6/0 and 10/0 alone**; r 8/0 | order |
| E2E/all, m4a, m4b | 20/0, 14/0, 9/0 | |
| SyncTest/60, 30, 15; MigrateV3/savingC | 2/0 x3; 9/0 | |
| FightBack/a-e | 16/0, 14/0, 24/0, 18/0, 18/0, 18/0 | |
| FightClock/p, a, b, c, d, n | 9/0, 8/0, **4/1**, 7/0, 7/0, 8/0 | /b "r 4 perfect wins before the clock": stale since REL-FIGHT-1 (a perfect player now loses on the clock from r 2.5) |
| FightBackClient/a | 25/5 first, **30/0 alone** | flaky (probe timing) |
| FightBackFx z1z2, z3z4, z5z6, z1t0 | 418/0, 418/0, 418/0, 402/0 | |
| Fairness/four, /w1 | **6/0** (418 s), **9/0** (731 s) | |
| E2EM5/all | **23/1** twice | M10a "the Bag Brute is back 8.1-8.8 s after the win (10 s)": since REL-BOSS-3 (respawn timing, 12-01 afternoon), not tonight |
| Rewards/a-e, f | 36/0, 16/0, 32/0, 18/0, 12/0; f 26/2 -> **28/0** (PACE-3 rows) | |
| Tutorial/a-j | 18/0, 12/0, 9/0, **20/0** (with d6b), 9/0, 6/0, 5/0, 5/0, 6/0, 10/0 | |
| Analytics/a-d | 31/0, 14/0, 15/0; d 6/1 after a, **7/0 alone** | by design: d audits the session, and a/b inject "boom" send failures |
| E2EG3/all | **20/2** | N6 "a new roll 3.0 s later" (REL-BOSS-3, 3 s respawn) and N9 rebirth at Power 1M (PACE-2's 1M first threshold): stale since the 12-01 builds, not tonight |
| E2EG5/all | 13/0 | |
| RelCarry a, b, c, v1-v4, d1, d2, s1-s6 | 16/0, 10/0, 16/0, 12/0, 14/0, 9/0, 10/0, 16/0, 12/0, 4/0, 6/0, 6/0, 4/0, 6/0, 5/0 | all pass at walk 36 |
| BossLock/a, /t | 22/0, 11/0 | |
| WelcomeCash/a (new), RelModel/a, UpgradesStale/a, PermRate/a | **10/0, 13/0, 21/0, 17/0** | tonight's |
| Stub list: CoreLoop/a stub, /b stub, SkinCheck3/load | /a 19/1 twice in GateAuto, **20/0 alone**; /b 36/0; load **6/1** after a fresh save | /a: "12 profile changes" vs 11, timing. load: "a save under the stub writes the same record" FAILS; cause not proven (likely a field that moves with time in a v7 record, e.g. playtime; the strip only drops lock/leftAt/spots/carry) |
| CarryVisible (server + client probe) | **55/0** (SRV fails=0, CLIENT fails=0) | |
| TutorialTrail (play probe) | **28/0** | |
| Gamepad (play probe) | **77/0**, 7 UNVERIFIED (G7a, G7h, G3.starter, G8c, G8d, G9a, G9b) | |
| ZoneWalk walk {1,2,3}, {4,5,6} | **3/0, 3/0** (6.0 s a leg at 36, 17.9 s and 17.8 s) | |
| Loading screen (LOAD-1, a client probe through Profile.TestReport) | check 1 **PASS**: Force ready + Delay 6: shown, bar 70 -> 99 -> 100, gone at 6.9 s, `HFB_LoadingDone` true, no warning. check 2 **PASS**: Force hold + Timeout 5: gone at 5.7 s with "[HFB] Loading: timed out after 5 s (ready=false hud=true)". check 4 **PASS** (real signal, no hooks): `HFB_ClientReady` at 2.56 s, gone at 2.90 s, no timeout. Not run: the `HFB_ClientReadyProgress 0.5` half of check 4, check 3 (input), check 5 (sizes) | note: in check 1 the screen appeared 1.8 s after the probe (both ReplicatedFirst) started; 0.28 s in checks 2 and 4 |

## 5. Remaining failures and their causes
1. **BurstValues/a 4, /b 7; Huss/c 2; FightClock/b 1** (14 rows): written before REL-FIGHT-1 (11-30, decisions.md): damage x (1/r)^2.5 above the
   boss's Power. They need a game-designer/scripter re-baseline against REL-FIGHT-1's numbers; this gate did not touch them (not tonight's).
2. **E2EM5 M10a, E2EG3 N6 + N9** (3 rows): REL-BOSS-3's 3 s respawn and PACE-2's 1M first rebirth (12-01 builds, both published). Re-baseline.
3. **Curves/m5 "income at 120 min"** (1 row): PACE-3's intended slowdown; the band is the old paper model. Fix: update
   `tools/m5_design_numbers.py` (E_SCOST, M5_INCT, E_UP mult/cash) per PACE-3 section 7, re-run it, replace M5_ECON's bands. Game-designer.
4. **SkinCheck3/load "a save under the stub writes the same record"** (1 row): cause not proven. Not from tonight's skin change (the stub's
   new `loading` strings are not saved). Next step: print the differing keys of `strip(rec)` vs `strip(rec2)`.
5. **UiFun A8** (1 row): with the cap at 7 and the counter fixed, the Rebirth badge is still stopped about every frame during the
   check (a `still` badge path: 208 `badgeStop` calls on Tile_rebirth's badge in one run) while Upgrades' hops; Alerts.reset clears
   `openedOnce`, so a stale hooked Alerts loop from an earlier edit-mode module instance is the likely source. Not proven; cosmetic.
6. **UiFun A6** (known, Kit Heartbeat), **A16** (flaky 2 of 4).
7. **ScreensTutorial step 6, 3 rows**: older (14:41 build), identical, a visual call (whether the red hit flash edge may be dimmed).
8. **TutorialPhone 640x300, 2 pointer rows**: order-dependent in a long edit session; on-screen look listed.
9. **Assets autoCollect**: user-owned icon; ICON-AC "no change needed".
10. **PlayStop: NOT RUN = FAIL.** Its play step writes the test player's normal Studio record (`HFB_Studio_Players/player_28683760`,
    the manager's Studio profile), which the standing profile rule forbids. Needs a stand-in version of the check (point STORE_BASE at a
    check store) before it can run under this rule.

## 6. UNVERIFIED
- Everything on screen (section 7). Gamepad's 7 UNVERIFIED rows. A real controller.
- Live only: REL-MODEL-1's real join race on a slow phone; REL-UPG-3 on a returning phone player; BUG-PERM-1's live error counts and the
  grant (the re-upload list in `perm-and-rate.md`); NET-RATE-1's `remoteRate` ServerIssue count; the loading screen on a slow phone.
- LOAD-1 check 3 (input blocked), check 4's progress half, check 5 (sizes).
- WelcomeCash against the old code (rows W3/W4 cannot pass a flat $200, not executed on it).
- Two players: the TUT-ZONE1 trail when another player takes the tutorial boss.

## 7. On-screen checks for the orchestrator (one pass, merged from rejoin-model-bug, hud-desktop-centered, upgrades-stale-levels,
loading-screen, tutorial-gotoboss, perm-and-rate and this gate; stand-in profile, `HFB_SaveOff` + `HFB_AgentGuard` set last)
**Desktop, Studio window (mouse), 1280x720 / 1366x768 / 1920x1080 / 2560x1440 where marked**
1. Join (fresh, `HFB_TutorialReset`): the loading screen shows from the start, glove, line, bar fills, "Ready!", fades on its own in a
   few seconds; nothing is clickable under it; the HUD is there after. (Bar may jump from about a quarter to full at the end: judge it.)
2. HUD at all four sizes: left block and right column on their edges, the left block's middle at the screen's middle height, the right
   column a little above it; nothing over the Power/cash counters, the Huss button and ring, the bottom-centre prompts; with the Roblox
   player list and chat open they do not cover REWARDS or SHOP; a "!" on SHOP/REWARDS/SPEED follows its tile; in a fight the slots hide
   and nothing else moves.
3. Tutorial T1 and T5: the yellow/ink dash trail on the ground to the bag pad and then to the boss through the zone 1 gate; reads on the
   pale floors and the hub checker; stops short of the boss; does not look like the dropped lane chevrons. Look away: the edge pointer with
   "N STUDS". T8 carrying: the trail home does not lead through the log's path.
4. T9 to T12 with the Bag Brute or Chomp Frog: the pad shows $200; at T11 the boss UPGRADE is affordable; at T12 Upgrades > Strength
   BUY is green and buys.
5. Upgrades on join: open at once: every row shows the saved level; maxed rows show MAX, no green button; Steady Hands / Hearts /
   Strength Multiplier buy on the first tap. Force the old bug: client command bar
   `require(game.Players.LocalPlayer.PlayerScripts.Ui.Upgrades)._resetAsk()`, open UPGRADES: rows correct themselves; a tap on a
   track above level 1 says "Updated. Tap again." (never "Cash pack prices were refreshed."). SPEED chip opens at Run Speed, right level.
6. Rejoin with placed bosses (Leave/Play again): every pad shows the creature its label names (no neighbour, no "all dragons/gorillas").
7. Place a boss, open its panel, mash UPGRADE 10+ times with cash for many: levels climb one at a time in order, no dead taps, no
   `[HFB]` warnings; Output shows `boss_upgrade` economy once per 15 s, not per tap.
8. Bag pad: mash HUSS (click, F) 10 s: small shake on busy taps, punches land at the one-huss pace, no stuck bar.
9. Win a fight, keep tapping HUSS in the ring: no new fight on the beaten boss, no errors; walk to another boss: first press starts it.
10. Rewards > INVITE twice fast: prompt opens; no `[HFB-Analytics] custom ServerIssue` remoteRate line.
11. One tap on another HUD tile with a screen open switches screens (the repaired S3 row; seen at 20:19, look once more at 1366x768).
12. UPGRADES and REBIRTH "!" badges hop together (UiFun A8, cosmetic).

**Phone, Studio device emulator 874x402 (iPhone) and 640x300 (small phone)**
13. HUD exactly as before tonight (touch layout unchanged).
14. Loading screen inside the screen, nothing clipped, text >= 14 px, glove shows.
15. Tutorial T5 at both sizes: dashes visible; the distance text beside the edge pointer readable and clear of banner, tiles, thumbstick.
    At 640x300 turn the camera so the boss is to the right and then above: is the pointer on a sensible edge (TutorialPhone's two rows put it
    on the bottom edge in a full HUD)?
16. Upgrades on join (item 5) and the boss UPGRADE mash (item 7) on the phone.
17. The step-6 fight (T6) red hit flash at the screen edge: is it dimmed, and does that matter (ScreensTutorial's 3 rows)?

**Tablet emulator (1024x768 / iPad)**
18. Loading screen; tutorial trail at T1 and T5; HUD unchanged.

**Gamepad (Studio controller emulator; a real controller if one is plugged in)**
19. Loading screen with a gamepad; UPGRADE with A pressed fast (item 7); L1 menu, D-pad, A, B; the 7 Gamepad UNVERIFIED rows (Skip in
    the HUD menu at T5+, the Starter Pack opening, the Huss button on a gamepad, text size from a sofa at 1920x1080).

**Live only (after the manager publishes):** the error report for 100565015513028 / 108300744517076 / 107079293119205 and `remoteRate`;
a returning player on a phone rejoining twice (Upgrades right on first open; pads right).
