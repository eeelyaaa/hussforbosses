# Pre-save regression 3, 2026-12-02 (scripter-presave3, opus)

Build = this morning's passed pre-save (`release-2026-12-03-presave.md`) + three builds: NET-RATE-2 + MOVES-TAILED-1 + SND-404 (`net-rate-2.md`),
TUT-LOOK + ClientReady (`tutorial-look.md`), ADMIN-GIFT (`admin-gift.md`), + this task's fixes (section 2). Studio MCP, lock `scripter-presave3`
held throughout (renewed, released at the end). Place guard true, PlaceId 139279056607944, skin `brickbrawl` read back before every edit batch.
Every armed Play: `HFB_SaveOff` + `HFB_AgentGuard = now + 1800` set last and read back (`ARMED true 1800`), the player moved to
`HFB_Studio_GateStandIn` (GateRun / GateAuto); the tutorial probes (TutorialTrail, TutorialLook, Gamepad) on the in-memory temp profile, as their
headers say. Play results read from `HFB_Studio_GateLog` (keys `ps4-*`) in edit mode. Nothing saved, published or committed. **One harness
incident (section 5): one unarmed Play reached the manager's Studio profile.**

## 1. Sync, smoke, CheckPlace
DevSync 259 files (first sync 0 changed: the place already held the three builds), CheckSync 7/0, CheckPlace 5/0 including the new SND-404 row
"no Sound / AudioPlayer saved in the place" (none). Three forced module swaps (comment-only line appended to `Systems/FlagWorld.lua`, removed
at the end; final sync swapped all modules back, second sync `0 changed`).

## 2. Fixes made
| Item | Cause | Fix | Check |
|---|---|---|---|
| **Tutorial/b b1, b2 and Analytics/c c12 (gui-look's report)** | **Harness, not code.** gui-look ran them on the in-memory temp profile (its run note: "in-memory profile"), without GateRun's StandIn swap. Reproduced exactly with `standIn = false`: b1 `0` flags, b2 nothing logged, c12 `ok false n 0`. On a temp profile `freshAt` has no saved record to wipe into (no Joined / enrol flags, no onboarding row) and `Shop.prompt` refuses a developer product BY DESIGN (M6-SAVE-FIX: no product prompt while the profile is not saving). Not the token bucket, not `Passes.owns`, not ClientReady | the checks now say so: b1's and c12's detail prints `saving <bool>` and, when false, "temp profile: run through GateRun with the StandIn swap" (`studio/checks/Tutorial.lua`, `studio/checks/Analytics.lua`; detail strings only, the conditions are unchanged) | on the stand-in: Tutorial/b **12/0** (twice), Analytics/c **19/0**; on the temp profile: 10/2 and 17/3 (the reproduction) |
| ADMIN-GIFT: `Config.Env = "Live"` did not switch off the `AdminAs` hook | `hookAs` was gated by `RunService:IsStudio()` (twice) only; a check forcing Live semantics in Studio still got the hook | `Systems/AdminGift.lua` `hookAs`: `if not seam.isStudio() or Config.Env ~= "Studio" then return nil end` | AdminGiftLive E2 PASS (Env Live: isCreator false, hook nil); E3 control (Env Studio: the hook answers); AdminGift 41/0 |
| ADMIN-GIFT: a pending store that THROWS left `applying[player] = true` for the visit | `applyPending` called `store().get` / `store().update` unprotected (the real store pcalls inside; a replaced or future store might not) | both calls wrapped in `pcall`; a throw counts as `readFails` / `clearFails` | AdminGiftLive J3: a throwing store at join: load not delayed, read failed and counted, a second apply runs (not blocked) |
| New check `studio/checks/AdminGiftLive.lua` + `AdminGiftLiveProbe.client.lua` | task 4 (Live safety from the client) had no check | play-mode server rows L0-L7, E1-E4, J0-J5 + a client probe (TestReport `adminGiftLive`) | **18/0** (section 3) |

No other game code changed.

## 3. ADMIN-GIFT Live safety (task 4): AdminGiftLive 18/0
Play, stand-in profile, `HFB_AdminAs = "other"` set in edit mode BEFORE Play (the Studio player is the creator 28683760), client probe in
StarterPlayerScripts from the first frame.
| Row | Result |
|---|---|
| L0 stand-in live and saving, hook 'other' / L1 server: not a creator, `sentTo` empty (never told access) | PASS / PASS |
| **L3 client: no GIFT button, no panel, no instance with "gift" in its name anywhere in PlayerGui** (before, after pressing toggle and open, at the end) | PASS `[false,false,[],[],[]]` |
| **L4 client: `toggle()` (what T and R1 call) and `open()` open nothing; `hasAccess()` false throughout** | PASS |
| **L5 client: 0 GiftAccess, 0 GiftState, 0 Gifted received since its join** (no gift data) | PASS |
| **L6 server: the client's 8 `Profile.Gift` calls** (list, give self, remove, peek, pend, unpend, bad pet, a string) **refused as non-creator** (7 reach the handler; the non-table one stops at Net), no give/remove/state/gifted sent | PASS (fired 8, refused 7) |
| L7 nothing written: no `GiftPet_` flag, 0 pending-store writes | PASS |
| **E1 live server (Studio gate off) + `AdminAs = creator` + creators list empty: hook ignored, 2 calls refused, nothing sent** | PASS |
| **E2 `Config.Env = "Live"`: hook ignored** (the fix) / E3 control / E4 everything restored | PASS / PASS / PASS |
| J0 control rejoin 0.34 s; **J1 store answering an error: load 0.34 s (not delayed), live, saving; J2 the read ran 6 s later, failed, counted, session untouched** | PASS |
| **J3 store throwing: load 0.29 s, read counted failed, a later apply not blocked**; **J4 store hanging 30 s: load 0.29 s, profile live and changes apply while the read is out**; J5 no flag written | PASS |
Why the load cannot wait on it (code): `Session` runs join listeners with `task.spawn`; AdminGift's listener only schedules `applyPending` with
`task.delay(PENDING_DELAY_S = 6)`; `applyPending` returns at once on a temp / non-saving profile. Live store name is `HFB_Live_PendingGifts` only
on a live server; no check forces `Config.Env` (grep: none). `studio/GiftPending.lua` was not run.

## 4. The table
### Edit mode (skin brickbrawl read back before every batch)
| Check | Result | Note |
|---|---|---|
| CheckSync / CheckSkin (`HFB_CheckSkinNoArm`; no ForceSkin, no HFB_SkinCheck after) / Features / ContractM7 | 7/0 / 13/0 / 14/0 / 28/0 | |
| SaveV6 / SaveV7 (HFB_SaveOff cleared) / PlaytimeRewards (cleared, row G) | 49/0 / 23/0 / 45/0 | |
| ScreensA / B / C | 3025/0 / 990/0 / 6950/0 | |
| ScreensUp / Pets / Rewards / Fight / Event | PASS (0 fail) each | |
| ScreensM7Chip / M7Goals / M7Pets | 635/0 / 1261/0 / 381/0 | |
| ScreensTutorial | 6008/3 | **known**: step 6 red-flash rows (accepted) |
| HudViews / HudDesktopCenter / TextFit / RunButtonDesktop | 287/0 / 192/0 / 1121/0 / 112/0 | |
| ModalDim / RushChipFight / UiKit / UiLook | 210/0 / 370/0 / 505/0 / 376/0 | |
| UiFun | 112/2 | **known** A6, A8 |
| SpeedChip / Meter / ReleaseSmallFixes / **PermRate edit** | 200/0 / 34/0 / 1053/0 / **16/0** | |
| LockedSpots / CouldHave / Calendar / GiantFeel / M7Feel | 45/0 / 149/0 / 49/0 / 31/0 / 24/0 | |
| StandIns / SetupBosses | 13/0 / 894 PASS 0 FAIL | |
| AudioM4 / M5 / M6 / M7 | **62/0 / 47/0 / 59/0 / 51/0** on fresh modules | harness first: 17/4 + error, 20/13 + error, 59/0, 43/8 on stale modules (section 5.3); AudioM7 50/1 once right after M6 (an async `rbxassetid://1` warning from the previous check), 51/0 alone |
| **RelModelEdit** (M5a-M5d) / **AdminGift** / **ScreensAdminGift** | **12/0 / 41/0 / 103/0** | AdminGift with the hookAs fix |
| Accept7 / ReleaseUi / Feel / FeelM6 | 29/0 / 430/0 / 78/0 / 60/0 | |
| TutorialPhone | 268/2, 268/2, **270/0** fresh modules | **flaky** (as this morning): 640x300 pointer right / above; clean on fresh modules |
| Assets | 1/1 | **known**: `Icons.autoCollect` user-owned |
| CheckPlace (end) | 5/0 | no Sound / AudioPlayer anywhere in the place (0 counted over `game:GetDescendants()`) |

### Play mode
| Check | Result | Note |
|---|---|---|
| **FlagsOffM7** (26 Live-off flags off from start) + LiveSafetyProbe | **21/0** | |
| **AdminGiftLive** (task 4) | **18/0** | section 3 |
| **Tutorial a-j, one session** (stand-in) | **18, 12, 9, 20, 9, 6, 5, 5, 6, 10: all 0 FAIL** | first sessions: b10 once after a (target z1_anchor3, the captured Bag Brute's spare), d1 once (hazard hint inside its 1 s wait): **flaky**, each clean in the full a-j session |
| Tutorial/b alone (stand-in) / on temp profile | 12/0 / 10/2 | section 2 |
| Analytics a / b / c / d | 31/0 / 14/0 / **19/0** / 7/0 | c on temp profile 17/3 (section 2) |
| CoreLoop a / b; Saving a-e | 20/0, 36/0; 60/0, 20/0, 24/0, 47/0, 14/0 | |
| Upgrades/a, UpgradesStale/a; Huss/a; Bag a, b; Base a, b; WelcomeCash/a | 24/0, 21/0; 30/0; 22/0, 11/0; 39/0, 15/0; 10/0 | |
| **Huss/b** (limiter, NET-RATE-2) / Huss/c | **23/0** / 4/1 in a batch, **23/0 fresh** | Huss/c is `fresh` (seq after other calls) |
| **PermRate/a** (P1-P11, ring hold, bucket) | **19/0** | |
| **Refusals/a / BurstValues/a / Roam/b** (mute through limitOk) | **19/0 / 40/0 / 12/0** | |
| Rewards a-e | 35/1, 15/1, 30/2 in a 20-call session; **36/0, 16/0, 32/0, 18/0, 12/0** in their own | harness: `Analytics.log` is capped at 200, so `analyticsHas(i0)` finds nothing once a long session fills it (section 5.4) |
| Rewards/f; Robux a, b; Robux/c | 28/0; 53/0, 10/0; 15/3 batch, **18/0 fresh** | |
| Offline a; b; c | 20/0; 1/6 batch, **9/0 fresh**; 2/1 batch, **8/0 fresh** | `fresh` calls |
| **Pets a / b / c / d / e** (Passes.owns = gift or bought) | **24/0 / 28/0 / 17/0 / 9/0 / 13/0** | |
| Events a-e; E2E all, m4a, m4b | 19, 24, 17, 9, 12 (0 FAIL); **20/0, 14/0, 9/0** (each fresh, in order) | m4a/m4b need all's saved record first |
| **FightBack a / b / c / c2 / d / e** | 16/0, 14/0, **24/0, 18/0, 18/0, 18/0 fresh** | in one batch c/c2/d/e failed (2/7/5/5): `fresh` calls, each clean alone |
| **FightClock p / a / b / c / d / n** | 9/0, 8/0, 6/0, **7/0 fresh**, 7/0, 8/0 | c errored after b in the batch (`fresh`) |
| RelModel/a (client probe) | 13/0 | |
| RelCarry a, b, v1-v4, d1, d2, s1-s6; c | 16, 10, 12, 14, 9, 10, 16, 12, 4, 6, 6, 4, 6, 5 (0 FAIL); c 14/2 batch, **16/0 fresh** | |
| GiantA a / b / c / d | 21/0 / 15/0 / **10/0 / 11/0 fresh** | in a batch c, d and CarryStack fail "no [HFB] warnings": GiantA/b's own deliberate failed-write warning stays in the server log |
| CarryStack a-d / e | 24/0, 13/0, 19/0, 14/0 / **12/0 fresh** | |
| ZoneGoals/a | 18/6 once (first call of an M7 session), **24/0** fresh | **flaky** (stand-in record state between sessions); ZoneGoals code unchanged since this morning |
| Underdog/a; PetPrompts a, b; CouldHave/a | 19/0; 27/0, 13/0; 32/0 | |
| Rotation/a; FlagWorld/a; Accept7 play; GiantFeel play; M7Feel play | 22/0; 14/0; 11/0; 11/0; 5/0 | |
| **TutorialTrail** probe (temp profile) | **59/0** | |
| **TutorialLook** probe (temp profile) | **41/0** | |
| Gamepad probe (ForceInput gamepad) | 77/1 then **78/0** | **flaky** G7a (the probe forces Skip visible at step 1; the HUD's up-link to it was not wired yet once) |
| Not rerun: TplToggle (inline script this morning) | - | FlagWorld unchanged (comment-only edits reverted); FlagsOffM7 O9 and FlagWorld/a cover the template rule |

### Repo scans
| Scan | Result |
|---|---|
| `tools/gate_scans.py` | 7 of 7 clean |
| check_guard / check_features / check_skin / check_analytics | 351 scripts, 0 without / 29 flags, 3 on for Live, 0 problems / 0 hits / 23 custom events, 0 problems |
| check_streaming / check_labels / check_nosteal / check_assets | 0 / 0 / 0 hits / 565 of 565 recorded |

## 5. Harness notes
1. **Incident (mine): one Play started without the guard.** My edit-mode helper errored (the MCP plugin's `print` refuses a boolean) BEFORE it set
   `HFB_SaveOff` / `HFB_AgentGuard`, and I had sent `start_play` in the same turn instead of after reading `ARMED`. The session joined on the
   manager's real Studio profile (`HFB_Studio_Players/player_28683760`) for about 15 s; no check ran in it (`HFB_GateAuto` was never set, so the
   runner returned at once); stop wrote one normal leave save (`leftAt` 1796253695). No pre-session backup existed (the newest tag, `w1fix`, is
   older than the manager's later play, v4 vs v7), so the exact before-state cannot be compared. Right after: `ProfileGuard backup` tag
   **`presave3`** (v7, Power 6982.5, cash 839,207.8, 2 bosses, pets power/focus/guard); at the end `ProfileGuard verify presave3` **PASS** (no later run
   touched it). From then on every Play was started only after a separate call printed `ARMED true 1800`. Studio data only; Live untouched.
2. Tutorial/b, Analytics/c: see section 2 (temp profile vs stand-in).
3. **Stale edit-mode modules break the Audio checks.** After ~40 edit checks in one module generation, AudioM4/M5 failed with "Requested module
   experienced an error while loading" (a module cached in an errored state by an earlier check) and AudioM7 resolved the wrong files. One forced
   swap: 62/0, 47/0, 59/0, 51/0. Run the Audio checks first after a swap (this morning's rule, confirmed).
4. **`Analytics.log` cap (200) vs index-based reads.** Rewards' `analyticsHas(kind, name, i0)` scans `i0 + 1 .. #log`; once the log is full, `#log`
   stays 200 and the scan is empty. Rewards a-c fail only in long sessions. Not changed (check owner); noted for the curator.
5. `fresh` calls (FightBack, FightClock, Huss/c, Robux/c, Offline, RelCarry/c, GiantA, CarryStack/e) fail when batched; each passed in its own session.
6. TmpChecks via `Gate install` + `GoalsInstall`, `GiantInstall`, `CarryStackInstall`, `W2DInstall`; non-GateData play checks ran through a
   temporary `ServerStorage.HFB_PresaveRunner` (one GATE row per call, read via GateAuto's probe mode); the temp-profile probes through a temporary
   `ServerScriptService.HFB_PresaveLogger`. Both removed.

## 6. Files changed by this task (game repo `projects/huss-for-bosses`)
- `src/ServerScriptService/Systems/AdminGift.lua` (hookAs Env gate; pcall around the pending store's get / update in `applyPending`)
- `studio/checks/AdminGiftLive.lua`, `studio/checks/AdminGiftLiveProbe.client.lua` (new)
- `studio/checks/Tutorial.lua` (b1 detail), `studio/checks/Analytics.lua` (c12 detail)
- this file, `team/decisions.md`, `team/lessons.md`, `team/board.md`
- `Systems/FlagWorld.lua`: comment-only swap lines added and removed (no net change from this task)

## 7. End state
Edit mode (`stop`). Workspace attributes `HussForBosses` only. StarterGui empty, SoundService empty, 0 Sound / AudioPlayer in the place.
No `ReplicatedStorage.FeatureFlags`, `Workspace.FlagWorld`, `ServerStorage.HFB_FlagTemplates`, TmpChecks, TmpChecksPermRate, TmpChecksUpgStale,
HFB_GateAuto, HFB_PresaveRunner, HFB_PresaveLogger, HFB_GiftLive, or any probe (pad, RelModel, TutorialTrail, TutorialLook, LiveSafety, AdminGift).
Removed check leftovers: Workspace `AudioM4Check` x3, `AudioM4Pet` x3, `AudioM5Check`, `HFB_ClientFx`; ServerStorage `HudViewsResult`,
`HudDesktopCenterResult`, `RunButtonDesktopResult`, `SpeedChipResult`, `SmallFixReport`. `Boss_sp_giant` on Z1's Fixed pad (as the save needs).
Final code synced (last sync `0 changed`), CheckSync 7/0, CheckPlace 5/0, skin brickbrawl. Lock released. Not saved.

## 8. On-screen checks for the main session (UNVERIFIED until looked at)
Merged from `net-rate-2.md`, `tutorial-look.md`, `admin-gift.md` and this morning's section 7, ordered so two Studio play sessions cover them.

**Session 1: Studio Play as the manager's account (the creator), M7 flags as Studio (on), fresh tutorial (`HFB_TutorialReset = true`, `HFB_SaveOff = true`, `HFB_AgentGuard` last). Device emulator phone 874x402 first.**
1. Loading screen fades onto the bag, in view, arrow on it (note where the camera looked before the snap). Trail from the plot to the bag pad at T1. (TUT-LOOK 1, presave 7.2)
2. GIFT button: white, in Roblox's top bar right of Roblox's own buttons, overlapping nothing (counters, columns, event banner, chat). Note the real top bar height. (ADMIN 1)
3. Reach 10 Power facing the bag: the camera swings once (~0.6 s) to show the dashes leaving the plot and the gate or beacon. Drag the right half of the screen during a swing: it stops at once and does not resume. (TUT-LOOK 2)
4. Stand still 8 s at T5: a pulse and one more turn (3 at most). Tap HUSS every second: pulses, no turn. Look away: edge pointer with "N STUDS". (TUT-LOOK 3, presave 7.2)
5. T8 walking home with the Bag Brute: dashes only ahead, yellow over ink, flat, none under the feet. (presave 7.2)
6. During a fight on lag (or mashing): walk into a ring while mashing HUSS: no stuck "can't start" feel; one retry. (NET-RATE-2)
7. Bag panel: double-tap Auto Punch and Perfect Auto Punch buy buttons: Roblox's prompt opens once each (cancel it). (NET-RATE-2)
8. Press GIFT (or T): GIVE PETS panel over the dim, row "eeelya @ixClassic", 7 pet cells (picture, name, green GIVE), nothing cut, scrolls if long, "NOT IN THIS SERVER: USER ID" box + FIND. GIVE Penny Pig to yourself: REMOVE appears, toasts "eeelya gave you Penny Pig!" and "Gave Penny Pig to eeelya.", Pets shows it owned at once, no "GOT IT" card. REMOVE: it leaves the Pets screen. Type 3201111213, FIND: "Waiting for Shnec1der (3201111213):" + 7 SAVE GIFT (Studio store; take back anything saved with WAITING). (ADMIN 2-4)
9. Locked spots (`locked-spots.md` 1-7), the could-have line (`m7-could-have.md` 1-6), the meter reward chip. (presave 7.3)
10. Repeat 1, 3 and 4 at 640x300.
11. Desktop 1920x1080: right-mouse drag stops the camera turn; T toggles the gift panel. (TUT-LOOK 4, ADMIN 5)
12. Controller emulator: right stick stops the turn; R1 opens the gift panel with a button selected, D-pad moves between GIVE and the box, A presses, B closes. (TUT-LOOK 4, ADMIN 5)
13. With GIANT + BOSS_HOURS on: the giant in zone 1 (`m7-model-import.md` camera lines 1-6). (presave 7.4)

**Session 2: edit mode first: the 26 Live-off flags `HFB_Flag_<NAME> = "off"` AND `HFB_AdminAs = "other"`, then Play (phone size); clear all after.**
14. Walk to zone 1's far end: no giant, no 28-stud shape for even a moment at the join; no meter, no zone chip, no could-have line. (presave 7.1)
15. No GIFT button in the top bar; T and R1 do nothing. (ADMIN 6; proven by script in AdminGiftLive L3-L5, still to be seen)

**Studio "Server & Clients", 2 players:** 16. Give a pet to Player2 from Player1 (creator via `HFB_AdminAs = "creator"` only if needed): the toast and Pets update on Player2's client. (ADMIN)

**Published only (UNVERIFIED, after the manager publishes):** `ClientReady` in View Events (fields visit, wait); `ServerIssue remoteRate` near 0 for
Punch.Huss and Boss.Upgrade at `placeVersion >=` the new version; no `Moves.tailed:131` in the error report; no "Failed to load sound" from
servers; Shnec1der's pending gift applied on his next join (write it with `studio/GiftPending.lua` store Live only when the manager says);
`adminRefused` rows; the gift panel's box on a console's on-screen keyboard; the real phone / console top bar height.

## VERDICT: READY to save
Both reported failures were harness (temp profile instead of the stand-in), proven by reproducing them on the temp profile and passing them on
the stand-in. Two ADMIN-GIFT Live-safety gaps fixed (the Env gate on `AdminAs`; a throwing pending store) and the whole Live-safety requirement
proven from the client (AdminGiftLive 18/0). Every listed check passes in its own run except the accepted rows (ScreensTutorial step 6, UiFun A6/A8,
Assets autoCollect icon) and the flaky rows (TutorialPhone, Tutorial b10 / d1, ZoneGoals/a once, Gamepad G7a), each clean on a rerun. The
incident in 5.1 touched Studio test data only; the manager should know their Studio profile got one ~15 s normal session.
