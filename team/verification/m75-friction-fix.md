# M75-FRICTION-FIX: friction findings F1, F2, F3, F5 and M75-FR-5's BossFx row (scripter, opus, 2026-12-03)

Spec: `requirements/m75-friction-pass.md` (F1, F2, F3, F5; rulings M75-FR-1 and M75-FR-5), `requirements/m75-w2-common.md`.
Lock id `scripter-m75friction`. One Studio turn, 00:08 to 00:29 PST (lease renewed four times). Game repo base 7fa99e9; nothing committed.

## What changed
| File | Change |
|---|---|
| `src/ReplicatedStorage/Shared/Config/ZoneGoals.lua` | `ZONE_PAST_REBIRTH = 1.5`; `nextGoal`: once Power >= the next rebirth's requirement, a zone more than 1.5x that requirement yields the rebirth goal (M75-FR-1). The one rule. |
| `src/StarterPlayer/StarterPlayerScripts/Ui/ZoneGoal.lua` | `ZoneGoal.goal` calls `Config.ZoneGoals.nextGoal(p, r, Config.Zones.count())` and renames `target -> need`, `rebirth -> n`. The client's own loop is gone (no second copy). |
| `src/StarterPlayer/StarterPlayerScripts/Ui/Rebirth.lua` | `zoneLine`: zone 7 beaten -> `zoneBeaten` (unchanged); zone 6 beaten -> `zoneNotBeaten` filled with `{zone}` and `{n}` (= `specialLevelCap({ zone }, zone)`, 20); otherwise nil (no line). Still nil with ZONE7 off. |
| `src/StarterPlayer/StarterPlayerScripts/Ui/DropConfirm.lua` | Appends `confirm.dropPackLine` after the Titan / bought line when origin is "fight" and `LocalPlayer.Stampede == true`. `DropConfirm._stampede` (check override), `DropConfirm.text` (the card's words, for checks). |
| `src/ReplicatedStorage/Skins/brickbrawl/Names.lua` | `ui.rebirth.zoneNotBeaten = "Beat Zone {zone} once: specials go to level {n}"`; `ui.confirm.dropPackLine = "\n\nYour raptor pack runs off. It won't come back for this carry."`; `events.underdog = "UNDERDOG! {player} beat {creature}, {x}x stronger!"` |
| `src/ReplicatedStorage/Skins/stub/Names.lua` | `confirm.dropPackLine = "dropPackLine"`. `zoneNotBeaten` and `underdog` keep their key names (the stub's values are its keys). |
| `studio/checks/ZoneGoals.lua` | Rows fr0..fr8 (below). |
| `studio/checks/ScreensM7Goals.lua` | Z2 rebased (ZONE7 on, run 1 at zone 6's Power -> REBIRTH at 2M; zone 7 at 25M is now asserted at run 2, 22M); four friction rows; client = server parity on 126 rows. |
| `studio/checks/ScreensM75.lua` | N rows for the three new words; G rebased (run 1 -> REBIRTH, run 2 at 22M -> ZONE 7); R rebased (no line for {} and {1..5}; "Beat Zone 7 once..." for {1..6}; kept line for {7}); new D rows (F3 card at five sizes); O3 adds {1..6} with ZONE7 off -> no line. Also fixed its hook restore (below). |
| `studio/checks/NoticeStuds.lua` | Expected underdog text rebased to "UNDERDOG! A player beat Cannon Turtle, 3.5x stronger!". |
| `studio/checks/BossFx.lua` | Section 2b: the M75-FR-5 rows (8). |

## F1 rows (M75-FR-1), server rule, play mode (ZoneGoals a)
- fr0 `ZONE_PAST_REBIRTH` = 1.5.
- fr1 (3M, 0 rebirths, 7 zones) -> REBIRTH 1 at 2M. fr2 (2.2M, 0, 7) -> zone 6 at 2.5M. fr3 (22M, 1, 7) -> zone 7 at 25M. fr4 (26M, 1, 7) -> REBIRTH 2 at 20M.
- fr5 boundaries: exactly 2.5M run 1 -> REBIRTH; 19.99M run 2 (rebirth not ready) -> zone 7; 2M - 1 run 1 -> zone 6.
- fr6 **six zones read exactly as today**: runs 1 to 3 x 48 boundary Powers (0, 1, 1e15; every zone threshold, every rebirth requirement of runs 1 to 3 and 1.25x / 1.5x of each, 25M; each -1 / exact / +1) = 144 rows, each compared to the spec 6.1 rule kept in the check as the reference: **0 diffs**.
- fr7 flag ZONE7 forced OFF (the Live shape): `count()` 6 and `nextGoal` with the default count = the spec 6.1 rule on all 144 rows: 0 diffs.
- fr8 flag ZONE7 forced ON: `count()` 7 and the default count gives fr1..fr4.
- Client side (ScreensM7Goals, edit mode): the same four rows through `ZoneGoal.goal`, and `ZoneGoal.goal` = `Config.ZoneGoals.nextGoal` on 21 Powers x runs 1 to 3 x ZONE7 on / off (126 rows): 0 mismatches.

## Results (Studio MCP, edit mode unless marked; first runs, after one sync)
| Check | Result |
|---|---|
| ZoneGoals a (PLAY, stand-in profile, Studio flags; includes fr0..fr8) | **33 / 0** |
| ScreensM7Goals (5 viewports) | **1291 / 0** |
| ScreensM75 (5 viewports; incl. D rows at 640x300) | **764 / 0** (and again after the hook-restore fix: 764 / 0) |
| ScreensA (incl. the Rebirth rows) | **3030 / 0**, smallest text 14.0 px |
| NoticeStuds (5 viewports; underdog plate 340 design px wide at every size) | **1545 / 0** |
| BossFx (incl. 8 M75-FR-5 rows) | **113 / 0** |
| TextFit | **1121 / 0** (56 screens, 1275 labels) |
| CheckSkin (part 1, `HFB_CheckSkinNoArm`: nothing armed) | **13 / 0** |
| FlagsOffM7 (PLAY, every flag hook at its Live value before Play) | **23 / 0** |
| Z7Moves (coordinator's add: FEET.z7_t2 = LegL/LegR) | **152 / 0** (expected 152 / 0) |
| MovesM6 (move regressions after `_z7.lua` / `sig/z7_t2.lua`) | **438 / 0** |
| MovesM6Real (PLAY, real-play probe, batches A, B, C: 30 walking creatures of zones 1-6, one fresh session each, Live flag set) | **60/0, 60/0, 60/0 = 180 / 0** |
| `tools/check_skin.py` | 0 hits (259 files) |
| `tools/check_features.py` | 29 flags, 13 on for Live, 0 problems (ZONE7, RED_PANDA, BAG7 Live = false) |
| `tools/gate_scans.py` | PASS, 7 of 7 scans clean |
| `tools/check_guard.py` | 389 studio scripts, 0 without the guard |

MovesM6Real was installed by hand through `run_code` with the installer's exact steps and `ONLY` = "A" / "B" / "C" (the installer file hardcodes "C2"; I did not edit it). The play script listened on the probe's RemoteEvent and waited for `M6PROBE-DONE` (about 100 s per batch).

## Flag-off proof
- No new flag. ZONE7, RED_PANDA, BAG7 stay `Live = false` (check_features).
- F1: with six zones (ZONE7 off, the Live shape) every chip goal equals the old rule on 144 boundary rows, server and client (fr6, fr7, the 126-row parity). `ZONE_GOALS` is Live and does not change for players.
- F2: `Rebirth.zoneLine` returns nil whenever ZONE7 is off, also with zone 6 beaten (ScreensM75 O3, new row).
- F3: the line needs `Player.Stampede == true`, which only zone 7's Stampede sets; with no Stampede the card is today's (ScreensM75 D row).
- F5: wording on the shipped UNDERDOG notice (UNDERDOG is Live): **unflagged, rides the next publish**. F2's words are on a ZONE7-only line, so they reach players only when ZONE7 flips.

## Profile and place
- Backup before any Play: `HFB_Studio_ProfileBackups/player_28683760_m75friction_2026-12-03` (ProfileGuard PASS, deep-equal).
- Every play session: `HFB_SaveOff` + `HFB_AgentGuard` armed in their own call as the last edit step, read back (`ARMED true 1800`), re-read in the first lines of the play script (`GUARD OK in play` in all five sessions); stand-in profile (`StandIn: OK HFB_Studio_GateStandIn`).
- `HFB_Studio_Players/player_28683760` UpdatedTime **1796273904519 before the first Play and after cleanup: unchanged**; ProfileGuard verify: PASS live equals the backup.
- End state: Workspace attributes `HussForBosses` only; mode stop; no `ServerStorage.TmpChecks` (Gate cleanup PASS), no `HFB_SkinCheck`; StarterGui 0, SoundService 0; the MovesM6 probe and `HFB_LiveSafetyProbe` removed.
- The boss lab was not touched and broke no check: `Workspace.ReviewLine` (18 children), `HFB_ReviewLineDriver`, `HFB_ReviewLine` (StarterPlayerScripts) and `HFB_ReviewLineGuard` (ServerScriptService) are still in place. Play sessions printed "Roam: 19 roamers ... 0 keep-outs" under the Live flag set (22 roamers, 3 keep-outs with Studio flags): not a failure of any row.
- No Save to Roblox. No commit.

## Found and fixed in a check (stale row, not game code)
`ScreensM75` restored its flag hooks with `for name, was in pairs(hookWas)`, and `hookWas` held nils, so after every run the place kept `HFB_Flag_ZONE7`, `HFB_Flag_BAG7`, `HFB_Flag_RED_PANDA` = "off" (seen after my first run; it would make later Studio sessions six-zone without anyone setting it). Now a fixed list of the three names; re-run: 764 / 0 and only `HFB_AgentGuard` (DevSync's own) left, which cleanup removes.

## NOT RUN
- No gamepad emulator or device look (no computer use for a subagent). Nothing in this task adds an action: `docs/controls.md` unchanged.
- The friction file's `m75-rebirth-2m.md` "inline rows" are past evidence and were not rewritten; the live check rows that asserted run 1 -> zone 7 (ScreensM7Goals Z2, ScreensM75 G) are rebased above. `Zone7Tables` C11 / B8 already agree with the new rule ((20M, 1, 7) -> zone 7; (25M, 1, 7) -> rebirth 2) and were not run here.

## On-screen checks owed (main session; UNVERIFIED until looked at)
1. ZONE7 on (Studio default), 874x402 and 640x300: set Power 3M, rebirths 0 (HFB_SetPower). The bottom-right chip reads "REBIRTH at 2,000,000" (or its compact "REBIRTH: 2M"), whole, never "ZONE 7". At 2.2M it reads "ZONE 6 ...".
2. Same, rebirths 1 and Power 22M: the chip reads "ZONE 7 at 25,000,000" / "ZONE 7: 25M"; at 26M "REBIRTH ..." with 20M.
3. Rebirth screen, ZONE7 on, at 640x300: a profile with zonesBeaten {1} has no zone line in YOU KEEP; with zone 6 beaten the last line reads "Beat Zone 7 once: specials go to level 20", whole and inside the well.
4. DROP card in a Stampede at 640x300 and 874x402 (carry a zone 7 Titan with the pack, press DROP / G / gamepad Y): the text ends "Your raptor pack runs off. It won't come back for this carry." under the Titan line; nothing overlaps CANCEL / HOLD TO DROP.
5. An UNDERDOG win (or HFB event show): the stud plate reads "UNDERDOG! <name> beat <creature>, 2.5x stronger!" on one plate at 640x300.
6. M75-FR-5: a roaming Tower Neck and Rumble Rex show the standing aura in the tier 5 / tier 6 colours (already owed in M75-ONSCREEN).
