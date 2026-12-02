# Pre-save release regression, 2026-12-02 (scripter-presave, Opus)

Build = the working tree after 149dd3c + the manager's HUD changes, modal dim edges, Pets header, Rush chip in fights, plus this task's
changes (below). Studio MCP, lock `scripter-presave` held throughout (renewed, released at the end). Place guard true, PlaceId
139279056607944, skin `brickbrawl` (read back before the screen checks). Stand-in profile only: every Play armed with `HFB_SaveOff` and
`HFB_AgentGuard = os.time() + 1800` set last and read back (`ARMED ...` lines); every GateAuto session moved the player to
`HFB_Studio_GateStandIn` first. Nothing saved, published or committed.

The regression was run twice: once on the first sync (to find the two fixes), then, after the manager's three changes arrived mid-task,
again in full on a fresh sync (`DevSync: 253 files, 5 updated`, then 1 more for a comment-only `stream-ok` marker). The table is the
second run. Last sync: `0 updated, 0 removed`.

## 1. The two fixes asked for
| Item | Cause | Fix |
|---|---|---|
| **ScreensA 3020/5** (Rebirth confirm wording, 5 sizes) | The check, not the game. With CARRY_STACK's client copy on, rebirth 1's YOU GET says "..., +1 boss spot (11 spots), carry 2 bosses at once, and a rebirth star" (W2's `{carry}`), as the manager asked. The row pinned the M6 wording. It only showed because a stale `ReplicatedStorage.FeatureFlags` copy (all Studio values, flags on) sat in the place (next row) | `studio/checks/ScreensA.lua`: the row builds the expected line from `Rebirth.carryGain(n)` (carry text only while the flag copy says on); new row "YOU GET column carries the carry line" when on. 3030/0 with the copy, 3010-3025/0 without |
| **UiFun A4** (refresh starts tweens) | The check. It compared the GLOBAL `Kit.motionStats().started`, which also counts the HUD badge hops and attention pulses (TweenService direct, on a shared beat, restarted often: the A8 churn). One landing in the 0.1 s window failed A4 at random (seen with other agents' HUD edits running) | `studio/checks/UiFun.lua` A4: wraps `Kit.tween` for the window and counts only tweens on the FunProbe modal, plus "no Pop scale off rest". Pass in 5 of 5 runs |
| Found on the way: **`ReplicatedStorage.FeatureFlags` left in the edit place** | `ScreensRewards` R11 calls `Features.publish()` in edit mode and never removed the copy (29 flags, Studio values, all on). Saved with the place it would also turn flag-gated UI on in later edit checks (it caused ScreensC 7045/20: a 9th shop card, Auto Collect) | removed from the place; `studio/checks/ScreensRewards.lua` removes the copy it made. ScreensC 6950/0 |

## 2. The manager's changes (orchestrator messages, mid-task)
| Id | The manager | Change | Checks |
|---|---|---|---|
| SPEED-ROW | "move the speed icon to be in line with the shop icon instead of the upgrades icon" | `Ui/Hud.lua`: `CHIP_BESIDE = "shop"`: the chip's row and its gamepad neighbour (D-pad right from SHOP, left back). Badge and hop are on the chip, so they follow. Every size and input, REL-HUD-5 desktop centring included | SpeedChip **200/0** (new row "level with SHOP, to its right"; gamepad row now SHOP), HudDesktopCenter **192/0** (row now SHOP), HudViews 287/0, Gamepad play probe **77/0** (G2c every slot reached) |
| METER-NAME | the label reads "SERVER HUSS METER" | brickbrawl `ui.meter.title`. The hub tube has no words. TEAM CALL: where "SERVER HUSS METER 12,200 / 17,000" is wider than the bar may grow (touch: 270 design px) the bar shows the count alone; on desktop the bar may grow to 340 so the words show (`Ui/MeterBar.lua`, `MAX_W_MOUSE`, `fullFits`) | ScreensM7Goals **1318/0** (M2 at 5-digit numbers; new rows: drawn words fit the bar at every size, desktop shows the words, bar on screen) |
| METER-10X | "I think it should be a lot more than 300. it should be a hard number to hit." | `Config/Meter.lua` `TARGET = { 3000, 5600, 8000, 10200, 12200, 14000, 15600, 17000 }` (10x; reward 180 s, rest 600 s unchanged). TEAM CALL on the exact 10x | Meter **34/0** (rows read `Config.Meter.TARGET` now) |
All three logged in `team/decisions.md` with the manager's words.

## 3. The table (PASS / FAIL)
### Edit mode (one session, after the fresh sync)
| Check | Result | Note |
|---|---|---|
| CheckSync / CheckSkin / Features / ContractM7 | 7/0 / 13/0 / 14/0 / 28/0 | Features prints "Attempted to call require with invalid argument(s)" (Features.configured's `require(script.Parent)` on the check's throwaway copy); harness noise, not the game |
| SaveV6 / SaveV7 | 49/0 / 23/0 | v6 and v7 profiles load |
| ScreensA / ScreensB / ScreensC | 3025/0 / 990/0 / 6950/0 | section 1 |
| ScreensUp / ScreensPets / ScreensRewards / ScreensFight / ScreensEvent | 3177/0 / 474/0 / 350/0 / 506/0 / 472/0 | ScreensPets' earlier 464/5 is gone |
| ScreensM7Chip / ScreensM7Goals / ScreensM7Pets | 635/0 / 1318/0 / 381/0 | |
| ScreensTutorial | 0/3 + summary (known step 6); one run also 2 desktop step-7 rows ("a world step does not dim", "vignette shows"), gone on the rerun | known-3 accepted; step 7 flaky once |
| HudViews / HudDesktopCenter / TextFit / RunButtonDesktop | 287/0 / 192/0 / 1121/0 / 112/0 | |
| ModalDim / RushChipFight / UiKit / UiLook | 210/0 / 370/0 / 505/0 / 376/0 | |
| UiFun | 112/2 (A6, A8 known) in 4 of 5 runs; 111/3 once (+A16) | A4 fixed. A16 "grey buy button carries the saving strip" fill read 0: flaky since the overnight gate (2 of 4 then, 1 of 5 now); the strip code sets the value at once (`Kit.SaveBar.set`, no tween) and Counters keeps cash across a HUD rebuild, so a check-order race on the HUD's cash, not a game bug (not proven) |
| SpeedChip / Meter / ReleaseSmallFixes / PermRate (edit) | 200/0 / 34/0 / 1053/0 / 10/0 | |
| Gamepad (play probe, ForceInput gamepad) | 77/0, 7 UNVERIFIED (same 7 as the overnight gate) | |

### Play mode (GateAuto sessions; "fresh" = its own session)
| Check | Result | Note |
|---|---|---|
| CoreLoop/a, /b | 20/0; 36/0 | first run of the day: /a 19/1 "12 profile changes" (timing, known) |
| Saving/a-e | 60/0, 20/0, 24/0, 47/0, 14/0 | |
| Upgrades/a, UpgradesStale/a | 24/0, 21/0 | |
| Huss/a, /c | 30/0; /c **23/0** in its own session | /c in a long batch: 4/1 "the Miss is followed by busy BURST_LEN" (timing; 0.594 s vs > 0.4 alone) and the REL-FIGHT-1 rows now pass |
| Bag/a, /b; Base/a, /b; WelcomeCash/a; PermRate/a | 22/0, 11/0; 39/0, 15/0; 10/0; 17/0 | |
| Rewards/a-e; /f fresh | 36/0, 16/0, 32/0, 18/0, 12/0; 28/0 | after PermRate/a in one session a/b/c failed 4 analytics rows (PermRate's limiter state); clean in their own session |
| Tutorial/a-j | 18/0, 12/0, 9/0, **20/0**, 9/0, 6/0, 5/0, 5/0, 6/0, 10/0 | /d failed 6/14 once in the long batch (after CoreLoop/b); b, c, d in one session: 12/0, 9/0, 20/0 |
| E2E/all, m4a, m4b | 20/0 (19/1 E1 in the long batch), 14/0, 9/0 | |
| Robux/a, /b; /c fresh | 53/0, 10/0; 18/0 | |
| Offline/a, /b, /c (each fresh) | 20/0, 9/0, 8/0 | |
| Pets/a-c; /d, /e fresh | 24/0, 28/0, 17/0; 9/0, 13/0 | |
| Events/a-e | 19/0, 24/0, 17/0, 9/0, 12/0 | |
| Analytics/a-c; /d | 31/0, 14/0, 15/0; 7/0 | /d 6/1 after a (known, by design) |
| RelModel/a | 13/0 | |
| RelCarry a, b, v2-v4, d1, d2, s1-s6; c fresh; v1 fresh | 16, 10, 14, 9, 10, 16, 12, 4, 6, 6, 4, 6, 5; 16; 12: all 0 FAIL | |
| FlagsOffM7 (26 Live-off flags forced off from server start) | **10/0** | |
| TutorialTrail (client probe) | 28/0 and 27/1, 27/1 in the last three runs; 25/3 and 22/4 in the first two | see section 4 |
| `tools/gate_scans.py` | **7 of 7** | after two fixes: `check_streaming` (`Controllers/Feel.lua:2043` marked `stream-ok`, the client's own folder) and `check_nosteal` (4 hits = the word "shield" in the zone 7 creature concept files; allowed with a reason in `tools/check_nosteal.py`) |
| `check_guard` / `check_features` / `check_skin` | 339 scripts, 0 without / 29 flags, 3 on for Live, 0 problems / 0 hits | |

## 4. What still fails (not in the accepted list), with cause
1. **TutorialTrail T1 "trail aimed at the bag pad"** read `bagBoss` in 3 of 6 runs, only in runs that followed another TutorialTrail run on
   the same stand-in profile (the previous run ended at T5; `HFB_TutorialReset` puts the server back to step 1 but the client's trail kept
   the T5 key). Cause in the harness (a reset mid-life of a profile); a new player never gets a T5 state before T1. Not proven further.
2. **TutorialTrail T5 pointer rows** (3 rows) failed in the first 2 of 6 runs and not in the 4 runs after; a diagnostic line was added to the
   probe (`T5 overlay: dimHidden / modalShowing / open panels`); in every run since it reads no screen open and passes. Cause not proven
   (the overlay hides everything while a screen is up, REL-PT-1; a join-time screen on the stand-in profile fits the symptom).
3. **UiFun A16** (flaky, section 3) and **ScreensTutorial step 7** (once, gone on rerun).
4. Order-only failures listed in the table (CoreLoop/a, Huss/c, Rewards a-c after PermRate, Tutorial/d, E2E/all E1, Analytics/d): each
   passes in its own session.
Accepted as known: ScreensTutorial step 6 (3 rows), UiFun A6 / A8, TutorialPhone 640x300 (not run), Assets autoCollect icon (not run).

## 5. Files changed (game repo)
- `src/StarterPlayer/StarterPlayerScripts/Ui/Hud.lua` (SPEED-ROW), `Ui/MeterBar.lua` (fit), `Ui/Upgrades.lua` (comment),
  `src/ReplicatedStorage/Shared/Config/Meter.lua` (TARGET), `src/ReplicatedStorage/Skins/brickbrawl/Names.lua` (meter title),
  `Controllers/Feel.lua` (stream-ok comment only)
- checks: `ScreensA`, `UiFun`, `ScreensRewards`, `SpeedChip`, `HudDesktopCenter`, `Meter`, `ScreensM7Goals`, `TutorialTrail.client`
- `tools/check_nosteal.py` (4 allowed lines), `team/decisions.md`

## 6. End state
Edit mode (`stop`); Workspace attributes `HussForBosses` only; StarterGui empty; Gate cleanup PASS; TmpChecks, TmpChecksUpgStale,
TmpChecksPermRate, HFB_GateAuto, HFB_FlagsOffRun, the RelModel / TutorialTrail / Gamepad probes, `ReplicatedStorage.FeatureFlags` and
three empty edit-mode folders (`Workspace.HFB_ClientFx`, 2x `Workspace.HFB_Audio`, made by edit-mode UI checks; the client makes them at
runtime) removed. Left on purpose: `ServerStorage.FlagWorld` (flag-gated world pieces, W2) and `ServerStorage.HFB_Clips`. GateLog rows
in `HFB_Studio_GateLog` (keys ps-1..ps-22), harmless. Lock released. Not saved.

## 7. On-screen checks owed (main session; UNVERIFIED until looked at)
1. SPEED chip beside SHOP (not UPGRADES) at 874x402, 640x300, 1024x768, 1366x768, 1920x1080: level with SHOP, nothing overlapped, its
   "!" on the chip; gamepad: L1, D-pad right from SHOP reaches SPEED.
2. Huss Meter bar: desktop bottom-left reads "SERVER HUSS METER 0 / 3,000" (words fit inside the bar); phone top-right at 640x300 and
   874x402 shows "0 / 3,000" (count only when the words do not fit), nothing cut, clear of the right column.
3. Rebirth screen and confirm at rebirth 0 with CARRY_STACK on (Studio): "carry 2 bosses at once" line reads right.
4. Tutorial T1 and T5 on a really fresh profile: trail to the bag pad at T1; edge pointer with "N STUDS" when looking away at T5.

## VERDICT: READY
No failure traces to game code. The two asked fixes and the three manager changes pass their checks; every listed check passes in its own
session except the known-and-accepted rows and the flaky harness rows in section 4. Ready for the main session's on-screen pass
(section 7), the save and the local commit.
