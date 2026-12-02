# M7-HUD: the manager's HUD changes (gui-m7hud, 2026-12-02)
Their words: "these seem a little distracting to just permanently be there. get rid of the permanent titan hour event chip. it should just do a brief on
screen notification when titan hour starts. move huss meter to one of the corners. out of the way of the middle of screen. move the zone goal chip to
bottom right I think." Then, on the hours list: "Put it in Rewards".

## What changed (src)
| Thing | Now |
|---|---|
| Event chip (`Ui/EventChip`) | **Gone in every state.** The module stays as the calendar's model + the list (`buildRows`, `rows`, `view`, `giantNow`, `unseen`). `owns()` false, `padFace()` nil, `snapshot().root` nil. |
| Notifications (`Ui/EventBanner`) | `titanHourStart` / `rushWeekendStart` = the 4 s notice plates, `giantHere` = the brief plate (all existing); then gone. `chipOwns` is false again, so a live Titan / Rare Rush shows the small **M6 timer banner** as in the released game (CALENDAR on or off). The giant is not a timer chip any more (`activeKinds` skips it). |
| Huss Meter (`Ui/MeterBar`) | **Touch (phone, tablet, console): top right**, at the top edge level with the counters, its right edge on the right margin, stepping left of any right-column / Sell tile it would touch, and of the top slot's things (short words, then under them). **Mouse (desktop): bottom left**, left margin, bottom edge. No longer hidden by a banner / notice / toast. Still hidden in a fight, in the tutorial, away from a bag / plot. |
| Zone goal chip (`Ui/ZoneGoal`) | **Bottom right**, bottom row of the HUD frame: right edge on the jump button's keep-out edge (touch) or the right margin (mouse), then **just left of the Huss button's holder** (the holder reaches only 34 px above the bottom edge, so the row cannot pass under it; measured: it overlapped at every size). Words: full "ZONE 4 at 2,500", else "ZONE 4: 2.5K", else "ZONE 4"; measured to the text, never truncated, no "...". No longer hides for a banner / notice. Hides in a fight and in the tutorial. |
| Hours list | Reachable from **Rewards**: a third tab, EVENTS (`Ui/Rewards`, flag CALENDAR), in the tab bar (DAILY | [PLAYTIME] | EVENTS; with PLAYTIME off the bar is DAILY | EVENTS). The red "!" sits on that tab until opened once (`EventChip.unseen`, the same CalendarSeen flag and Profile.Seen send). Gamepad: D-pad left / right walk the tabs, B closes. Scrolls inside the modal. |
| Names | `ui.calendar.tabEvents`, `ui.zoneGoal.nextCompact / rebirthCompact` (both skins). |
| Hud.lua | no change needed (placements are in the two modules). |

## Measured placements (design px, from ScreensM7Goals INFO lines; root frame)
| Size | Zone chip | Meter | Huss holder | Jump keep-out / thumb |
|---|---|---|---|---|
| 874x402 touch | (615,362)-(754,394) before the fix; now left of holder.x0 582 | (675,10)-(858,34) top right | (582,152)-(798,368) | (760,288)-(874,402) / (0,252)-(150,402) |
| 640x300 touch | (343,369)-(519,401) | (618,14)-(858,38) top right | (525,149)-(761,385) | (718,253)-(874,409) / (0,204)-(205,409) |
| 1024x768 touch | left of holder x0 599 | (674,8)-(857,32) top right | (599,405)-(815,621) | (777,558)-(874,655) / (0,527)-(128,655) |
| 1280x720 mouse | left of holder x0 884 | (16,623)-(199,647) bottom left | (884,405)-(1100,621) | n/a |
| 1920x1080 mouse | left of holder x0 918 | bottom left | (918,405)-(1134,621) | n/a |

## Checks (Studio edit mode, studio lock, DevSync after sync; Studio MCP answered)
| Check | Result |
|---|---|
| ScreensM7Chip (rewritten: no chip at any of 8 states x CALENDAR on/off; live Titan / Rare Rush keep the M6 banner; start notifications appear with words and are gone within 8 s; model, formats, list rows) | **635 / 0** (4 sizes) |
| ScreensM7Goals (new corners, overlap rows against Huss holder, hold bar, counters, tiles, jump and thumb keep-outs, Titan banner, notice; no truncation / ellipsis at 5 sizes incl. 640x300, 1920x1080; wording chain; Z/M/R/B/T unchanged rows) | **1256 / 0** (5 sizes) |
| ScreensRewards (+ R11: EVENTS tab off/on, "!", rows, studs, text cut, 44 px, gamepad links) | **350 / 0** |
| ScreensEvent | 472 / 0 |
| HudViews / HudDesktopCenter | 287 / 0, 192 / 0 |
| TextFit | 1121 / 0 (56 screens) |
| CheckSkin | 13 / 0 |
| ScreensM7Pets | 381 / 0 |
| ScreensFight | **505 / 1** on the first run: F11 "TIME! stamp clear of the Huss button and the bar" at 640x300 (stamp (384,132)-(548,178) vs bar x 533). Not in any file I touched (FightOverlay's stamp); passed 506/0 in the pet-tiles and merge evidence. Two later runs in the same Studio session failed 15-17 stud-tile rows (0 of N studded) at desktop, with and without my changes (a stash test): session state, not code. Needs a fresh-session re-run by the orchestrator. |
| E2E/m4a (Titan banner) | **UNVERIFIED (play check, not run)**: updated to expect the small timer banner (`bv`) and no chip (`cv`/`co` false). |
| FlagsOffM7 | **UNVERIFIED (play check, not run)**: the module errors if loaded in edit mode ("Requested module experienced an error while loading"); no change of mine touches its rows. |

## On-screen checks for the orchestrator (computer use; UNVERIFIED until looked at)
1. 874x402 phone, at a bag, ZONE_GOALS + HUSS_METER on: the **zone chip** is at the bottom, just left of the Huss ring, full text "ZONE 2 at 250", not cut; the **meter** is top right, clear of the right column. Nothing at top centre.
2. 640x300 phone: same; the zone chip's whole text readable at the 14 px floor; meter top right beside the right column (and Sell, when at the base).
3. 1024x768 tablet: same as 1. 1280x720 and 1920x1080 desktop (mouse): zone chip bottom right left of the Huss button, **meter bottom left**; the Roblox player list (top right) is clear.
4. Force a Titan Hour start (`EventStart` hook / calendar offset) on 874x402: a white notice for about 4 s at the top, then nothing; no chip afterwards at any time (idle, Titan Hour running, Boss Hour running, Rush Weekend).
5. A live Titan: the small orange timer chip at the top as in the released M6 game. During a Boss Hour: no timer chip, only the start plate.
6. Rewards screen on 640x300 and 874x402: tab bar DAILY | EVENTS (| PLAYTIME when on) with the red "!" on EVENTS before the first open; tap EVENTS: the list scrolls inside the modal, rows one line each; gamepad: D-pad right from DAILY lands on EVENTS, B closes.
7. A thumbstick drag and the jump button on a real phone: the zone chip never sits under either.

## Play checks and the F11 diagnosis (scripter-hudcheck, 2026-12-02; one DevSync, stand-in profile, lock released, Studio left in edit mode, Workspace attributes `HussForBosses` only)
| Check | Result |
|---|---|
| E2E/all (run first: m4a reads its saved record) | **20 / 0** |
| E2E/m4a | **14 / 0**: E11 passes on the small M6 timer banner ("TITAN ZONE 1 1:55", `bv` true, `cv`/`co` false); the start notice shows as `notice:titanSoon` then `big:titanHere` and is gone; no chip at any sample |
| FlagsOffM7 (26 Live-off flags forced off) | **10 / 0** |
| CoreLoop a / b | **20 / 0 / 36 / 0** (a needs a wiped stand-in: see harness notes) |
| ScreensFight (3 fresh runs, each after a sync) | **506 / 0, 506 / 0, 506 / 0** |

**F11 cause: session state, not code.** `Skin` reads `HFB_ForceSkin` once at module load. An earlier check in the same edit session (CheckSkin part 2) had left `HFB_ForceSkin = "stub"` set when the modules were swapped, so `Skin` loaded as `stub` and stayed that way: DevSync swaps modules only when a file changed (`changed > 0`), so clearing the attribute and syncing again did NOT reload it. With the stub skin the counters were wider (the plate was pushed right, stamp centre x 466 instead of ~437, so x1 548 over the bar's x0 533), and every stud-tile row read "0 of N" (the stub has no stud tile), which is also the "15-17 stud-tile rows fail at desktop in a reused session" (14-17 rows: F8 stud tile, F11 clock drawn, F7 beat swell, clock-clear at 640x300). Proved: `require(Skin).Id` was `stub` with the attribute already nil; after clearing it and forcing a swap (a one-line touch of `Skin.lua` synced, then reverted and synced) `Id` was `brickbrawl` and ScreensFight went 492/14 -> 506/0. No game or check file needed a change; the FightOverlay stamp code is as committed. Side note: `STAMP_NARROW_BELOW = 720` compares against root width in design px, and every phone/tablet root is 874 wide, so the narrow 124 px stamp never applies on a real screen; the stamp is 164 at 640x300 and still clear (x 404-568 would overlap the bar only when the counters push the plate 49+ px, which the real skin does not). Tested both 720 and 900: both 506/0 on the real skin, so left at 720 (no change).
Rule for the next session: after CheckSkin, a stub arm, or any `HFB_ForceSkin`, clear the attribute AND make a file change (or touch a src file) so the sync swaps the modules, then check `require(Skin).Id` before screen checks.

Harness notes (this run): play checks need `HFB_SaveOff = true` and `HFB_AgentGuard = os.time() + 1800` (a NUMBER, `true` gives a temp profile that never saves: E1/E10 then fail), set last in edit mode, and each play script starts with `require(TmpChecks.StandIn)()`. E2E leaves two placed bosses in the stand-in store, so CoreLoop/a (its authority row) failed 19/1 "spots changed with no place or collect" until the stand-in was wiped (`HFB_Wipe` once in a play call, then a fresh play). FlagsOffM7 is not in Gate's module list; installed by hand as a wrapped ModuleScript. Gate `cleanup` removed TmpChecks and probes.

## METER-REWARD: the reward chip beside the Server Huss Meter (gui-meterreward, 2026-12-02)
The manager: "have it show on the right of it what it gives." Chip "2x POWER 3 MIN" built from `Config.Meter.REWARD` (`Names.ui.meter.reward`, boost name from `ui.boosts`), white chip, kept while resting, hidden with the bar. Files: `Ui/MeterBar.lua`, `Names.lua` (brickbrawl, stub), `studio/checks/ScreensM7Goals.lua` (debug INFO line only).
Where: desktop (bottom left): RIGHT of the bar, as asked. Touch (top right): the bar's right edge is the margin, so the chip is on the bar's LEFT (TEAM CALL in decisions.md); the bar's words shrink first, then the chip is left out.
| Check (brickbrawl skin, after clearing HFB_ForceSkin and forcing a module swap) | Result |
|---|---|
| ScreensM7Goals (5 sizes) | 1261 / 0 |
| TextFit | 1121 / 0 |
| CheckSkin | 13 / 0 |
| HudViews | 287 / 0 |
Chip shown: 874x402, 1024x768, 1280x720, 1920x1080. **Not shown at 640x300 in the test scene**: the test's Titan small banner (x 491-575) leaves no room left of the 167 px count-only bar. Without a live Titan banner the room is larger (UNVERIFIED on screen).
Note: first runs read the stub skin (CheckSkin had left `HFB_ForceSkin = stub`): 91 false fails; fixed per the lesson above (clear attribute, touch Skin.lua, sync, revert).
On-screen checks: 874x402 touch: chip left of the bar, same row, "2x POWER 3 MIN" whole, clear of the counters and right column; 640x300 without a Titan: chip present or absent cleanly; 1280x720 mouse: chip right of the bar at the bottom left, clear of the Huss area; while RESTING the chip stays.
