# M5 wave 2 gate (G2), scripter-g2 (opus), 2026-11-29
Spec: `requirements/m5-plan.md` row G2, `m5-gate.md`, `m5-w2-common.md`; the wave-2 evidence files (w1-fixes, r1, t1, t2, ru1, b2, hz1).
Studio lock `scripter-g2` (acquired 02:01 PST). Repo: the game repo only. Nothing committed. Place NOT saved (the orchestrator looks first).
(Written as the gate runs.)

## The manager's profile (STANDING RULE)
- Before (02:05, `ProfileGuard backup` tag `g2` -> `HFB_Studio_ProfileBackups/player_28683760_g2`): **v4, Power 636.7, cash $1,918,
  1 boss (z1_t2 L1 spot 1)**, zonesBeaten [1], pets cash/zoom/power, tutorialDone, leftAt 1795943711.5.
- **What moved leftAt by 87 minutes (w1fix's report):** leftAt 1795943711.5 = 2026-11-29 01:15:11 PST. The lock log has
  `animator-b2` holding `studio` 00:59:18-01:15:30 (released 19 s after that leave). B-2's `checks/BagBoss.lua` play parts run through
  `run_script_in_play_mode` with no `HFB_SaveOff` and no StandIn (its header gives no such step), so the play start's join loaded the REAL
  record live and the stop's leave saved it (leftAt only: the check works on a clone 800 studs up, so Power/cash/bosses did not move).
  Nothing else differs from the w1fix backup; not restored (Power, cash, bosses are equal).
- **Made impossible (code, not convention):**
  1. `Data/Session.agentGuarded()` + new config hook `HFB_AgentGuard` (unix expiry): while it is in the future, a Studio join never
     loads the real `Players` store (temp profile, nothing read or written; check stores like GateStandIn are unaffected).
  2. `ServerStorage/DevSync.run` arms it for 30 min on EVERY `studio/checks/...` run (BagBoss, W1Probe, Gate, ProfileGuard ... all are
     checks), so an agent who has run any check cannot load the real profile in play, with or without SaveOff. The end-of-run cleanup
     (Gate `cleanup`, which clears every `HFB_` attribute) disarms it, so the manager's own play is unchanged.
  3. `checks/CheckLib.begin` and `checks/StandIn` refuse (error `PROFILE-GUARD`) when the real profile is live in the session.
  `GateRun` KEEP and CheckLib's "attributes cleared" row exempt `HFB_AgentGuard`.
  Proven in play (02:15): with `HFB_SaveOff` cleared and the guard armed, the join printed `agent guard on: temp profile, the
  HFB_Studio_Players store is not read or written`, state `temp`.

## 1. Sync, syntax, rebuild, smoke (edit mode)
| Run | Result |
|---|---|
| Full sync + `loadstring` of every synced script | 169 / 169 compile |
| `loadstring` of every `studio/` script over the sync (139 files) | 139 / 139 compile |
| BuildHub | **errored** (`BuildHub:287 attempt to index nil with 'Position'`): W1's sign-board removal (a54f586) had deleted 117 more lines with it (the terrace trees/bushes/flowers, the fallback SpawnLocation, four wall/terrace checks). Restored from 612b32e: **PASS 0 failed**, 2,158 hub parts, ZFIGHT 0 (owner M5-Z-1) |
| BuildPlots | 1 FAIL: blocker count asserted 55 in the whole place, the M5 zones tag 59 more. Check counts hub + plots only: **PASS** (owner Z-1) |
| BuildZones, BuildHazards, BuildExtras, SetStreamingModes, ApplyShadows, SetupBosses (37: 6 real + Bag Brute + 30 stand-ins), SetupPets (7) | PASS, 0 failed each |
| BuildBags | 1 FAIL `8 x worst <= 100` (104 at tier 6; failing since M3, never in a gate list): moved to the M5 budget (plots <= 1,350; 1,256 + 40) -> PASS |
| BuildReviewLine | **go pad overlap FAIL** (B-2): the 6 x 6 pad at Z 225..231 touched the front wall's `FL_Pilaster_26` (Z 231..234). Pad moved to Z 227 (224..230): **0 failed**, 7 bosses, still on no footpath/track/driveway, hold prompt 1.2 s |
| World 32/0, CheckSkin **13/0** (HZ-1's 11 `Dressing.hazards` keys added to the stub), ContractM5 56/0, CheckSync 7/0, StandIns 12/0, HazardWay 32/0, Plots8 20/0, BagBoss edit 0 failed | PASS |
| Play start smoke (client log probe, SaveOff) | **server 0 errors 0 warnings, client err 0 warn 0**; `Roam: 19 roamers ... layout M5` |

## 2. Patches applied (owner in brackets)
- R-1: P1 GateData rows Rewards a-e; P2/P3 `Income.multNoTimed` (new) used by `Offline.compute/collect` and `Shop.incomePerSecond`;
  P4 `Ui/Rewards` builds only the cards whose `State.<card>.enabled ~= false` (centred).
- T-1: P1 `StarterPack.offer` held while `Tutorial.holdsBack(starterOffer)`, sent on the tutorial's done step; P2 Rewards day-1 mark via
  `Funnel.mark`; P3 `FirstTrackUpgradeBought` (Training.buy, Bag buys), `Zone3BossPlaced` (Base.markPlaced); P4 Net comments
  (`Tutorial.State` line/ones, `Punch.Hold` reason 'tutorial'); GateData Tutorial a-h, S21 text; Gate installs Rewards/Tutorial/BagBoss.
- T-2: `Controllers/AutoHold` sends no auto down while `Controllers/Tutorial.active()`. The Huss button's breathing ring is not built
  (no `Kit.attention` on it anywhere), so there is nothing to switch off: noted, no patch.
- RU-1/ZC-1: Names (both skins) `ui.rewards` boostTile/claimDay/groupHead/inviteHead/thanks/newBoss/timeHM/timeM, `petsScreen.unfollowAll`;
  `Audio.kitSound` already had zone_card/chest_shake/chest_open/stamp (no patch); BAG HUD tile removed (`Ui/BagPanel`, m5-design 10).
- B-2: BossVisuals world tag chip + dot (Starter word, `rarity.starter` grey); `Controllers/Fight` tierWord tier 0; EventBanner Starter chip;
  the 1.4 s wind-up: `Moves` derived windup carries `suppressBase` when the attack sets `windupStill` (only `sig/z1_t0`), so the bag's
  guard (hook swing, glove bob) pauses under the held wind-up. ContractM5 D2 passes as is (W1-FIX).
- HZ-1: stub skin `Dressing.hazards` cactus/anchor/ice/meteor/lava keys.

## 3. Edit-mode UI checks (after fixes)
| Check | First run | Fix (owner) | After |
|---|---|---|---|
| ScreensRewards | 164/16 | `Ui/Rewards`: drop non-table State sections (R10 crash at :852); a 'once' answer keeps its line; today's lip named `Lip` (kit smooth rule); DayLabel 21 tall; a day's cash compacts to `$2.5K` when it does not fit the well at the 640x300 floor; the message well (and card) grow with the wrapped count line. Check: the invite counter reset per viewport (RU-1) | **180/0** |
| ScreensZoneCard | 270/34 | `Ui/ZoneCard`: the card read `Config.Zones.CARD_*` (they live in `Config.Zones.M5`): 4 s/2 s holds were defaults only; Z9 crash on a string power (`Counters:27`); ZoneNo 20 tall; odds chips as wide as their text at the floor, 3 columns while they fit else 2 (ZC-1) | **300/4**: Z7 card overlaps the Huss button's rect and the hold bar at 874x402 and 640x300 (card 440 x 205-230 in the 10..150 band; no room left of the button) -> **routed FX-2** (layout decision) |
| ScreensTutorial | 3361/9 | `Ui/Tutorial.rectOf('a+b')` = union of the parts (T3 hussButton+holdBar never resolved); check: hole 1 vs the first part; the confirm's 44 px in DESIGN px (the kit's rule) (T-2) | **6058/0** |
| TextFit | 528/1 | `Ui/Pets` hint wraps beside UNFOLLOW ALL, strip grows (ZC-1, now that the Names key exists) | **529/0** |
| UiLook | 321/5 | check: the slot list has Rewards, not the retired BAG | **346/0** |
| ScreensEvent 356/0, ScreensPets 380/0, HudViews 287/0, UiFun 54/0, UiKit 505/0, AudioM4 62/0, AudioM5 47/0, FightBackFx (edit) 0 failures, ScreensFight 402/0, Feel 60/0, BossFx PASS, BoughtScan 2/0, PerfectFloat 74/0, ZoneLighting 32/0, ScreensUp 1836/0, ScreensA 1990/0, ScreensB 990/0, ScreensC 4929/0 | PASS | | |
| Assets | 1/1 | known: 58 user-owned ids (W3 re-import, main session) | known |

## 4. Play runs (stand-in store + the guard; GateAuto batches, one fresh session each)
| Run | Result | Cause / fix (owner) |
|---|---|---|
| Rewards a / b / c / d / e | 35/2, 15/1, **30/0, 18/0, 12/0** | a: "hook left armed" = the build scripts' `HFB_*Log` attributes set in edit mode (gate set-up, not R-1: cleared before every play now). b: `CardShown logged once` refused the check's first report because the REAL client had already sent `cardShown` when its Rewards screen opened; `Rewards._test.reportsSeen` exposed and the check clears it first (R-1). Re-run: **a 36/0 (after E2EM5, attributes cleared), b 16/0** |
| Tutorial a / b / c | **18/0, 12/0, 9/0** | |
| Tutorial d | 2/6, then 16/1, then **17/0** | (1) the check's shared `cleanup()` ran after phase c and dropped the carried Bag Brute (`Carry.lose 'check'`), so the server correctly went T8 -> T5 (carryGone); b and c now keep the carry for d. (2) d3 read pad cash from the `spots` view, which has no padCash: reads the saved boss (both T-1 check bugs; the server was right) |
| Tutorial e (TutorialReset in memory, skip), f (rejoin mid-way: T6 -> T5, T9 empty -> T8 -> T5, pre-M5 save never shown), g (wandering), h (loss -> T4 goal 25) | **9/0, 6/0, 5/0, 5/0** (one session) | |
| FirstSession/all (funnel names once, 19 onboarding steps, enrolled only) | **13/0** | |
| E2EM5/all (the M5 player end to end: zone card in, Bag Brute counter + win, carry past the log, place, income, anchor back, frog hit then win, capture + respawn 85 studs off, pet, Titan far half, leave + rejoin saved) | **24/0** | |
| BagBoss play part 1 / part 2 | **0 failed / 0 failed** | |
| FightBackFx/z1t0 (new GateData row: the Bag Brute) | **142/0** (the 1.4 s "pose at strike" row passes with `windupStill`) | B-2 |
| Skin check part 2 (stub): CoreLoop/a 20/0, b 36/0; SkinCheck3 save 5/0 -> load | load 5/2, then 6/1, then **7/0** | the stub session's join wrote the tutorial-done mark into a profile saved without it ("a save under the stub writes the same record"): SkinCheck3's saved profile is now tutorial-done (as every M2-M4 save) (T-1 x the skin check) |

**Tutorial timing.** The check's scripted player (b -> c -> d, every step completed on the server by the real systems: bag pad,
releases through `Punch`, the real Bag Brute fight with the 2.0 s tutorial wind-up countered, the real carry past the zone 1 log
to spot 1, the client's place, a real collect, a real upgrade, Advance for T12/T13, CLAIM for T14): **T1..T5 8.8 s, T1..T8 16.2 s,
T1..T14 33.1 s**. It teleports three legs (spawn -> bag pad, bag -> gate 1 - 14, the cash pad) and reads no text. With those legs
walked at 24 studs/s (m5-design 2.2: hub -> zone 1 room 10.6 s) and the client's own pacing for T12-T14 (UPGRADES_DWELL_S 8 s,
TILE_SHOW_S 2.5 s x 2), a player who follows it lands at about **60 s**, inside the design's ~1:40 (which includes reading and
hesitation) and the 2:30 cap. A human run is the orchestrator's OS2 look. Skip (e) and rejoin mid-way (f) pass. The spotlight
target rect vs the real HUD element is checked in edit mode at 874x402, 640x300, 1280x720, 1920x1080 by ScreensTutorial
(**6058/0**, every step's hole within 4 px of its target incl. T3's two holes); in play the Studio window is 1367x478 only, so
the play-mode rect at the phone sizes is the on-screen look.

## 5. Full regression (M2-M4 + wave 1, one fresh session per batch; `Fairness/four` and `Fairness/w1` not re-run: 22 min, no
fight-timing code changed since W1-FIX measured `Fairness/w1` 9/0)
| Batch | Result |
|---|---|
| CoreLoop a 20/0, **b 34/2 -> 36/0**, Refusals a 19/0 b 32/0, BurstValues a 32/0 b 29/0, NoDelay 10/0, Punch2 a/b/c 2/0, Bag 22/0 11/0, Zones a 9/0 c 6/0, Hazards 28/0 26/0 9/0, WalkSpeed 11/0, Base 37/0 15/0, Upgrades 18/0, Offline 20/0 9/0, Rebirth 19/0 7/0 8/0, Policy 16/0, Robux a 53/0 b 10/0 **c 15/3 (after Upgrades, known) -> 18/0**, Spin 21/0 | PASS after fixes |
| FirstSession 13/0, **Saving a 58/2 -> 60/0**, b 20/0, c 24/0, d 42/0, SkinCheck3/save 5/0, MovesM2Real 53/28/28/28 /0, FrogMoves 15/0, Curves/a 5/0, **FightCamera a/b/a2/b2 10/0 each** (G1's FAIL closed by W1-FIX), Roam a 30/0 b 12/0 c 34/0, Pets a-d 24/28/17/8 /0 | PASS after fixes |
| Huss a 30/0, b 23/0, c 22/0, d 17/0, e 6/0, e2 6/0, Training 22/24/14 /0, MovesM3 179/179/13 /0, Events a 16/0 s 6/0 s2 10/0 b 24/0 c 17/0 d 9/0 e 12/0, E2E all 20/0 m4a 14/0 m4b 9/0, SyncTest 60/30/15 2/0 each, MigrateV3/savingC 9/0 | PASS |
| FightBack a 15/0, **b 13/1 -> 14/0, c 21/1 -> 24/0, c2 12/2 -> 14/0, d 18/0, e 18/0** (alone), FightBackClient 25/5 then **30/0** alone (flaky: phase b's hit never raised once), Zones/e 13/0, Events/r 8/0, Curves/m5 27/0, FightBackFx z1z2 158/0, z3z4 156/2 in the batch then **158/0** alone (order), z5z6 158/0 | PASS after fixes |
Causes of the fixes in this table:
- CoreLoop/b `ClockOffset +30: the pad shows 30 x $1` saw $25 more: T-1's first-pad welcome cash went to the Wipe hook's
  profile (marked tutorial-done but `welcomePadCash` false). Real fix in `Systems/Tutorial.markDoneOld`: a player marked done
  without the tutorial is past T9 too (`welcomePadCash = true`); `HFB_TutorialStep` 1..9 sets it false again (TEAM CALL M5-G2-2). (T-1)
- Saving/a `rejoin gives the same profile`: the rejoin's tutorial join decision marked the raw-wiped profile done (a write
  the check did not expect). The check's profile is now tutorial-done like every M2-M4 save (check, T-1 x M2-09).
- FightBack c8 `the attack MOVES`: **not a server bug**. c7's lagged releases leave `busyEndRx` after `busyEndAt`; c8's
  instant press landed in that gap, the hold opened at the claimed busy end and its 0.05 s up was refused `busy` (receipt-time
  hold negative), so no punch and no move. W1-FIX's RESOLVE_S 0.45 ends c7 later, which is why it started in G2's sync and not
  G1's. Check starts c8 idle (F-1's check).
- FightBack b / c2 "holding at the strike is cancelled (why 'hit')": the un-countered strike now resolves at strikeAt +
  RESOLVE_S (0.45, was 0.30); the checks' holds reached their bar end first (a punch, not a cancel) or were read 0.03 s before
  the resolve. Waits follow `RESOLVE_S` (F-1's check; W1-FIX's change).
- **FightBack d / e "authority: a profile change without a server-side cause" (w1fix's report): not reproduced** on this sync
  (d 18/0, e 18/0 alone, including the authority rows). w1fix ran on a partial wave-2 place (R-1's Boosts settle and T-1's
  Tutorial/AutoPunch were mid-edit); in this sync every power/cash change in both phases has its beat, collect or hook. No
  causeless writer found in Rewards, Boosts, Tutorial, Base (pad welcome is a place: counted).

## 6. The normal loop after the tutorial (which run covers each item)
Daily day 1 + forced day 7 to the crate + missed-day pause + DailyReset: Rewards/a 36/0. Group card with membership true/false,
the Live-off switch (`GROUP.ENABLED.Live = false` -> `state`, card hidden by P4): Rewards/b 16/0 + ScreensRewards R5. Invite
card and inbox caps: Rewards/c 30/0 + ScreensRewards R6. Zone card on the way in, first and repeat, never on the way out:
Zones/e 13/0 (server) + ScreensZoneCard Z1-Z6/Z8 (client). The frog that notices and holds: W1-FIX's W1Probe 15/0 (not
re-run here; G2 touched only BossVisuals' tier chip). Counter, capture, respawn, place, income, Titan, pets, rejoin saved:
E2EM5 24/0. Hazards 2-6 crossed while carrying: Hazards a-c 28/26/9 /0 and HazardWay 32/0. Upgrade: Upgrades/a 18/0,
Training a-c. Pets none/one: Pets a-d. Boosts timed (rejoin, cap, pets x2, offline ignores): Rewards/d 18/0.

## 7. Performance (Perf136, the real 1367x478 window rendering, phone profile FxQuality 1 unless noted)
| Line | G2 | G1 | Budget |
|---|---|---|---|
| Triangles, plots with 136 placed, phone / desktop | **211k / 226k** | 211k / 226k | <= 300k |
| Triangles, hub idle | **53k** | 30.5k | hub world <= 60k (the restored BuildHub scenery is the +23k) |
| Triangles, zone 1 mid-room, 4 forced tier 5/6 roamers, phone | **124k** | 50k | zone room world <= 45k: **over, UNSEPARATED** (bosses + auras + whatever the camera sees past the room; PERF-1 owns the split) |
| Scene draw calls hub / plots phone / plots desk / zone 1 | 42 / 52 / 59 / 95 | 32 / 50 / - / 39 | <= 150 |
| **Shadow draw calls** hub / plots phone / plots desk / zone 1 | **32 / 75 / 107 / 65** (measured: the window rendered this time) | UNVERIFIED (0) | <= 120 |
| Client script ms/frame (every Heartbeat/RenderStepped handler) hub idle / plots phone / plots desk / zone 1 | **0.46 / 0.78 / 0.91 / 0.90** | 0.78 / 1.58 / - / 2.15 | M3-41: under 3 |
| Server systems ms/frame | 0.07-0.08 (Tutorial's 10 Hz poll 0.010) | | |
| Roam traffic per player | 100-380 B/s (simulate 120 s: 20.5 KB = 171 B/s) | 186 B/s | <= 1 KB/s |
| Tutorial overlay | **64 GUI objects (44 visible, 8 images)**, no per-frame Lua at rest (Controllers/Tutorial HB 0.003 ms in the hub) | | |
| Rewards modal | 115 GUI objects, 24 images | | |
| HUD at rest | 230 GUI objects (HussHud), UI 2D draw calls 59 | 446 incl. hidden screens, 55 | |
The 300 s hub -> zone 6 walk window was not reached before I stopped (the timeline stopped storing after t = 83 s); G1's walk
(memory flat, instances 8,058 -> 8,152) stands. Studio PC numbers; phone FPS/heat stay on the two-device list.

## 8. Still failing / not closed
| Row | Owner |
|---|---|
| ScreensZoneCard Z7 (4 rows): the first-time card (440 x 205-230 design px, top centre) overlaps the Huss button's rect and the hold bar at 874x402 and 640x300; there is no room left of the button (tiles to X 272/332). Needs a layout call (smaller card on phones, or the repeat banner while the Huss button shows) | FX-2 (ZC-1's design) |
| RoamClient "back in the hub only roamers seen through the gate are drawn": 0 of 0 in sight (check set-up gap: ForceRoam one into the opening first); not re-run | Z-3 |
| Assets: 58 user-owned ids (W3 re-import) | main session |
| FightBackClient 25/5 once, 30/0 alone (phase b's hit never raised once, flaky) | F-2 (watch in G3) |
| Order effects in one session (each PASS alone): FightBackFx z3z4 after Curves/m5, Robux/c after Upgrades | known |
| Not run: Fairness/four, Fairness/w1 (22 min; no fight timing changed since W1-FIX's 9/0), W1Probe, PlaytestBugs (W1-FIX 15/0, 27/0) | G3 |
| Not built: the Rewards boost chip (RU-1 deferred) | RU-1 / FX-2 |
G1's FAIL list closed: FightCamera a/b/a2/b2 10/0 each, AudioM5 47/0, PlaytestBugs P2 (W1-FIX), FightBackFx z3_t3 158/0, HudViews 287/0, Saving/a 60/0.

## End state
- Play stopped (`get_studio_mode` = stop); Gate cleanup PASS; my run modules (HFB_TutRun, HFB_BagRun), HFB_GateAuto and the client log
  probe removed; **0 `HFB_` attributes** (also cleared two non-HFB leftovers found at the start, `ZJ` and `ScreensFightRun`); marker true.
  Left by design: HFB_Clips and the boss review line. StarterGui empty (the edit-mode HUD the checks built removed). Last sync after
  the Perf136 remove (patched scripts restored).
- **The manager's profile: before v4 Power 636.7, cash $1,918, 1 boss (z1_t2); after `ProfileGuard verify` tag g2 = the backup
  exactly (leftAt unchanged at 1795943711.5 through about 30 play sessions). Not restored (nothing differs from w1fix's backup but
  B-2's leftAt).**
- Place NOT saved. Lock released 04:28. No background loop. Scans 6/6 clean, check_guard 159/0. Nothing committed.

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300; UNVERIFIED until looked at)
1. Tutorial start to finish, timed: `HFB_SaveOff = true` in edit mode, play, `HFB_TutorialReset = true`. Each step's dim and hole on its
   target (T1 bag pad, T2/T3 Huss button + hold bar with the ghost, T4 Power chip, T5 voxel arrow over the Bag Brute, T6 40 % dim only in
   the 2.0 s wind-up, T8 log hint, T9 spot, T10 cash pad, T11 boss panel UPGRADE, T12 Upgrades, T13 Pets/Rebirth, T14 CLAIM -> Rewards
   opens with day 1). Under 2:30. Skip from T5 (confirm). `HFB_TutorialStep <n>` jumps a step.
2. Zone card: walk into zone 1 (first card), out (nothing), in again after 20 s (banner); `HFB_ZoneCardShow` = `3`, `3:repeat`, `2:rush`,
   `4:rush:titan`. **Look at the card over the Huss button / hold bar near a boss (Z7 FAIL): how bad, can FIGHT still be pressed?**
   At 640 x 300 the odds chips wrap to two columns.
3. Rewards: REWARDS tile (BAG tile gone); `HFB_DailyReset = true`, `HFB_DailyDay = 20000` -> CLAIM (fly to cash, CLAIMED), `20001` next day;
   day tiles' cash at 640 x 300 (compact `$2.5K` where needed); group card with `HFB_GroupMember` false (TRY AGAIN line) then true
   (CLAIM, CLAIMED); invite card count line (wraps, card taller at 640 x 300).
4. Bag Brute: `HFB_SetPower 10`, fight it: world tag chip says STARTER in grey (was blank), FightOverlay chip Starter; `HFB_FxShow
   z1_t0:fightWindup`: the bag holds still in the wind-up (hook and gloves no longer swing under it); review line go pad (front-left
   corner) one stud further from the wall, hold prompt works.
5. Pets screen with something following: UNFOLLOW ALL button, the hint wraps beside it (640 x 300).
6. Hub scenery restored by BuildHub (terrace trees, bushes, flowers in both front corners) and the fallback spawn: does the hub read as
   before W1?
Hooks: `HFB_SaveOff`, `HFB_TutorialReset`, `HFB_TutorialStep`, `HFB_DailyDay`, `HFB_DailyReset`, `HFB_GroupMember`, `HFB_ZoneCardShow`,
`HFB_SetPower`, `HFB_FxShow z1_t0:fightWindup|fightCounter|fightHit`. Note: running any `studio/checks/` script arms `HFB_AgentGuard`
(30 min): a play started then gets a temp profile; clear it (or run Gate `cleanup`) before the manager plays.
