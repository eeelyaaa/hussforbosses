# REL75: the M7.5 flags go Live, and the Stampede runs at max speed inside zone 7 (scripter `scripter-rel75`, opus, 2026-12-03)

The manager, 2026-12-03, after the M7.5 playtest:
- "get rid of things behind a flag since everything we can get ready for a release with event, instead of publishing earlier."
- "stampede is cool. maybe it should allow for faster move speed even till maximum, at least until the user passes back through the first gate and then it goes to what it was before."

Game repo only (plus one vault inbox note). Not saved to Roblox, not committed.
Studio: one turn 05:47 to 07:05 PST (lock `scripter-rel75`, renewed every ~8 min), then a 2-minute turn 07:05 to 07:07 for one place fix (below).
At the start: mode `stop`, console quiet (the capture turn's last lines).

## Files changed
| File | What |
|---|---|
| `src/ReplicatedStorage/Shared/Config/Features.lua` | `ZONE7`, `RED_PANDA`, `BAG7`: `Live = true`, each with the date, the manager's words and the gate file. GATES comment updated. Every other `Live = false` flag untouched |
| `src/ReplicatedStorage/Shared/Config/Boosts.lua` | `STAMPEDE.zoneWalkMax = true` (one value turns the zone phase off) |
| `src/ServerScriptService/Systems/Carry.lua` | The zone phase: `stampedeZone[player]` set at a pack start; `Carry.stampedeZone(player)`; `stampedeZoneCheck` in `step()` (every Heartbeat, server root Z < `gateZ(7)` ends it once); the provider adds `KEYS.walk.max` to walk while in the phase (clamp = 80); movement-check grace (`checkGrace`, higher speed kept for `WINDOW_S` + 0.5 s after the drop); cleared at the pack end and on leave |
| `tools/check_features.py` | Expected Live set + `ZONE7`, `RED_PANDA`, `BAG7` (16) |
| `studio/checks/ContractM75.lua` | A7 / E1: Live ON now (the six-zone answer is A6's hook row) |
| `studio/checks/Accept7.lua` | P0 / D4 no longer claim "off for Live"; P0 asserts the hook-forced six-zone shape |
| `studio/checks/FlagsOffM7.lua`, `LiveSafetyProbe.client.lua` | Expected value per flag = the run's hook, else the Live value. One file proves the Live build (16 on, zone 7 shown, tease overlay gone) and the six-zone game by hook (tease overlay shown). O0: exactly 16 Live-on |
| `studio/checks/RedPanda.lua`, `Zone7Tables.lua`, `Zone7Roll.lua`, `ZoneGoals.lua`, `PreSaveFlagWorld.lua` | Labels and comments: "forced off by hook / the six-zone game" instead of "the Live game" |
| `studio/checks/Stampede.lua` | Phase a rewritten for the zone phase (rows a4..a18); new phase d (Big Stomp at 80); b1, b4 updated |
| `studio/checks/LiveM75.lua` (new) | The Live-config proof (L1..L7) |
| `studio/checks/TmpInstall.lua` (new) | One installer for any list of play checks / client probes |
| `studio/checks/GateM75Auto.server.lua` | A check that returns its lines as one string is split into lines |
| `studio/checks/MovesM6Real.lua` | Workspace attribute `MovesM6Batch` picks the batch (default `C2` as before) |
| `studio/checks/UiFun.lua` | A6: the stale scan allows the three reviewed per-frame sites by count |
| `team/requirements/m7.5-contract.md` | Dated notes under 3.2 (the zone phase) and 8 (flags Live). History not rewritten |
| `team/release-readiness.md` | Bug-fix row 3: the flag check's rule as it is now (release set with gates) |
| `team/verification/m75-gate.md` | REL75 addendum (the open rows settled) and the `GATE: PASS` line |
`docs/controls.md`: no change (no action changed). No new remote, attribute, saved field or hook. Save stays v7.

## Place fix (Studio, by hand through the MCP)
`ServerStorage.FlagWorld.ZONE7.Z7Templates.Boss_z7_t1b` had its pivot at Y 0.2 (every other zone 7 template at 0; at the M75 gate Z7Setup
was 103/0, so it moved after the gate, probably during a capture turn). Z7Setup failed "z7_t1b lowest point on the floor (0.200 vs 0)".
I moved it down 0.2 (`PivotTo`, X/Z unchanged): Z7Setup **104/0**. The place needs the main session's save.

## Checks
### Edit mode (one sync of everything first)
| Check | Result |
|---|---|
| Features, ContractM75, Zone7Tables, Accept7, PreSaveFlagWorld | 14/0, 37/0, 42/0, 29/0, 3/0 |
| StandIns, Z7Setup, Stomp, Meter, Z7Moves, M75Feel, WorldZ7 | 17/0, **102/1 then 104/0** (the pivot fix above), 26/0, 34/0, 152/0, 28/0, 53/0 |
| SaveV6, SaveV7 | 49/0, 23/0 |
| MovesM6, FightBackFx, Feel, FeelM6, M7Feel, GiantFeel, BossFx | 438/0, 380/0, 81/0, 60/0, 24/0, 31/0, 113/0 |
| ScreensFight (first, fresh), ScreensM75, ScreensM7Goals, ScreensM7Pets, ScreensM7Chip | **506/0**, 764/0, 1291/0, 369/0, 631/0 |
| ScreensA, ScreensB, ScreensUp, TextFit | 3030/0, 990/0, 3177/0, 1121/0 |
| ScreensEvent, FightHeader, ScreensC, ScreensW5, UiLook | 472/0, 1029/0, 6950/0, 126/0, 376/0 |
| NoticeStuds, 5 viewports | 309/0 x 5 |
| UiFun | 113/1 (A8), then 112/2 (A8, A16) |
| AudioM75, AudioM7, AudioM4, AudioM5, AudioM6, CheckSkin (`HFB_CheckSkinNoArm`) | 80/0, 52/0, 62/0, 47/0, 59/0, 13/0 |
| PreSaveFlagWorld proof / plain (end) | 8/0 / 3/0 **SAFE TO SAVE** (again after the pivot fix: 3/0 SAFE TO SAVE) |
| Repo: gate_scans (guard, skin, labels, streaming, nosteal, assets, analytics) | PASS, 7 of 7 clean (guard 396 scripts, 0 without the guard; skin 0 hits) |
| Repo: check_features | 29 flags, **16 on for Live, 0 problems** (after the GATE line; before it: 3 problems, as it should) |

Edit-mode noise, not a check failure: setting an `HFB_Flag_*` hook in edit mode prints "Attempted to call require with invalid argument(s)"
from `Features` listeners left behind by earlier sessions' edit-mode publishes (old module instances). Edit mode only; a play server starts fresh.

### Play mode (each a fresh session, stand-in profile, guards armed in their own call and re-read by the server first: `GUARD SaveOff=true AgentGuard=<future>`)
Shapes: **L-on** = every flag hook at its Live value (the Friday build: 16 on). **L-off** = L-on + `ZONE7`, `RED_PANDA`, `BAG7` forced off
(the six-zone game by hook). **Studio** = no hooks.
| Session | Shape | Result |
|---|---|---|
| on3 | L-on | FlagsOffM7 **24/0** (+ LiveSafetyProbe client), **LiveM75 16/0**, RedPanda a 19/0 |
| on4 | L-on | Rotation a 22/0, Bag7 21/0, AutoCollect a 19/0 |
| on5 | L-on | Hazards a 28/0, b 26/0, c 9/0, Base a 40/0, b 15/0, Bag a 22/0, b 11/0 |
| on6, on7 | L-on | Underdog a 19/0, RedPanda b 14/0, Rebirth b 7/0, c 8/0; Rebirth a 10/9 after RedPanda b ("cooldown": RedPanda b rebirths the stand-in), alone first in on7 **19/0**; RedPanda c 12/0, AutoCollect b 10/0 |
| on8 | L-on | StompPlay b 17/0, a 9/0 |
| on9, on10 | L-on | Huss c 23/0; Huss a 13/14 right after Huss c (order effect, as the gate saw), alone first in on10 **30/0**; Offline a 20/0, b 9/0, c 8/0, Analytics c 20/0; Saving a 60/0, b 20/0, c 24/0 |
| on11, on12, st1 | L-on / Studio | FirstSession 13/0, Pets c 17/0, Robux a 53/0, b 10/0, c 18/0. Training c 13/1 when run after other checks (on10, on11: the Humanoid stays 36 after the check's Rejoin hook); **alone 14/0** in both L-on (on12) and Studio (st1): an order effect of the in-place rejoin, not the flags |
| on12, on13 | L-on | E2EG3 20/2 after Training (it is a `fresh` call); alone in a fresh session **22/0** |
| st1 | Studio | Accept7 play 11/0, FlagWorld a 17/0 |
| off1 | L-off | FlagsOffM7 **24/0**, RedPanda off 9/0, ZoneGoals a 33/0, Rewards a 36/0, b 16/0, c 32/0 |
| off2 | L-off | Rewards d 18/0, e 12/0, f 29/0, Upgrades a 24/0, Events a 19/0, s 6/0, s2 10/0, b 24/0, c 17/0, d 9/0, e 12/0 |
| off3 | L-off | Events r 8/0, Curves m5 27/0, Hazards a 28/0, b 26/0, c 9/0, Base a 40/0, b 15/0 |
| sa, sb, sc, sd | Studio | **Stampede a 24/0, b 12/0, c 17/0, d 7/0** |
| bp | L-on | BoardPower `BOARDPOWER-DONE fails=0` |
| pad | Studio | Gamepad (`HFB_ForceInput` gamepad) **77/0** |
| m6a, m6b | L-on | **MovesM6Real A 60/0, B 60/0** |
Two harness slips, rerun clean: on1 (my LiveM75 tried to write a protected field, and `HFB_WorldZ7Log` was left by my WorldZ7 edit run), on2 (my
edit to the batch runner had a broken string; nothing ran). Both are fixed in the files.

## The Live-config proof (LiveM75 16/0 + FlagsOffM7 24/0, L-on)
How "Live" was forced: the project's Live shape, every `HFB_Flag_<NAME>` at its Live value from server start (TEAM CALL M75-Z-3). There is
no hook that forces `Config.Env` itself, and I did not add one: `Config.Env` also names the DataStores, so a Studio run forced to Live would
open `HFB_Live_Players`. (TEAM CALL REL75-LIVE-1 below.)
- L1: every hook equals its Live value; ZONE7, RED_PANDA, BAG7 Live = true, on on the server and in the clients' copy. O0: exactly 16 on for Live; O1: the 13 unbuilt flags off.
- L2: `count()` 7, liveZones 1..7, `laneEndZ` = 1636, 46 rollable ids.
- L3: `Workspace.FlagWorld.ZONE7` parented with `Hazard_7`; hazard 7 registered; zone 6's end wall held out, the Big Bag shifted; **ZONE7_TEASE on but its overlay not shown** (no `Workspace.FlagWorld.ZONE7_TEASE`): contract 4 holds on a Live-configured run. FlagsOffM7 O9b and the client probe O10d agree.
- L4: gate 7 open (crossing out answers zone 7, in answers nothing); the zone 7 card payload builds (zone 7, first) with no error; a zone 7 roamer is up. ("The zone 7 badge path" = the zone card's badge icon: there is no BadgeService in the game. ScreensM75 764/0 draws the strip and goal chip with the real icon.)
- L5: day-7 rotation `{ sp_champ, sp_scrap }`, State `nextSpecial = sp_scrap`, the panda runner on. RedPanda a/b/c and Rotation a pass in L-on.
- L6: `tierMax()` 7; TIER(30) 6, TIER(31 / 33 / 35) 7. Bag7 21/0 in L-on.
- L7: z7_t2b in the stand-in's crate and zonesBeaten 7: valid, leave saved, rejoin live, version 7 (= `Schema.VERSION`), both kept. Nothing new saved. SaveV6 49/0 and SaveV7 23/0 (edit).
- Flags-off proof: L-off FlagsOffM7 24/0 (the 16 off read off, tease overlay shown, no zone 7 piece), RedPanda off 9/0, and the six-zone regressions in off1..off3 all pass.

## The Stampede (TEAM CALL REL75-STAMP-1)
Built: the zone phase ends ONCE per carry; walking back into zone 7 does not bring the max back. Not fragile: one server boolean, read every Heartbeat.
| Measured (Stampede a, real `MoveTo` walks, median replicated velocity) | Value |
|---|---|
| base carry, no pack | 27 (fit 29.2) |
| pack in the room (zone phase), base carrier | **80** (fit 84.4); Rocket Duck in the zone phase: still 80 |
| the walk out through gate 7 | the phase ended once, at server Z 1435.5 (gate 1436), from 80 to 45, 0.017 s after the root crossed; never pulled back |
| after the gate (the walk crossed back into zone 7) | **45** (fit 45.6), still no zone phase, one flip in the carry |
| after the gate + Rocket Duck | **56.25** (fit 58.0) |
| after the gate, walk 60 + duck (93.75 clamped) | **80** (fit 79.0), never pulled back |
| `zoneWalkMax = false` (runtime) | 45 in the room at once (the M7.5 Stampede) |
| ZONE7 forced off | no pack, no zone phase, 27 (b1) |

**Big Stomp at 80 (Stampede d):** the server's slack for hazard 7 stays capped at `STOMP.tol_max` 3, so a down print's hit area at 80 is
8.5 across x 4.5 along = **38.25 sq studs** (body radius 1.25); a carrier at 80 is inside it for **0.056 s** along the lane.
- 3 of 3 real passes down the lane centre timed for print 2's down window were **stomped** (pack lost).
- 2 of 2 passes timed for the lifted foot were **not hit** (crossed at phase 2.77 and 2.74).
- The margin: the server saw the root inside the hit area on **1 Heartbeat** per stomped pass (Studio, client unfocused). A hit stays possible and fair (avoidable by timing, 24 of 36 studs clear in every slice), but the margin is thin: on a laggy client a pass through a down print can be missed (always in the player's favour). This was already true for the top case at the M7.5 gate; now every pack carrier is at 80 in the throat. Hazard not retuned.

## Old failures
- ScreensFight F11: passes (506/0) in a fresh order; it was a stale skin in a reused edit session. No change.
- UiFun A6: the check was stale; fixed in the check (reviewed per-frame sites allowed by count). Note for the gui-designer: `Toasts.start` keeps one Heartbeat connection for the whole session (an early return while no toast shows); connecting it only while a toast is up would make the idle cost truly 0.
- UiFun A8: still fails in edit mode (badges 4 px apart, 2 of 2 runs); A16 failed 1 of 2 runs. Edit-mode tween timing, pre-existing, not M7.5. Named exception. UiFun was not run in play mode (it is built as an edit-mode check).
- MovesM6Real A and B: run, 60/0 each.

## NOT RUN
- UiFun in a play-mode batch (A8's real-timing proof).
- MovesM6Real C / C2 again (C2 ran at the gate after the last Moves change; nothing in Moves changed since).
- Every published-only item (two real clients, a Stampede seen by another client, real phones, console): the two-device list.

## TEAM CALLs (for decisions.md)
- **REL75-STAMP-1** (scripter-rel75, 2026-12-03; the manager: "stampede is cool. maybe it should allow for faster move speed even till maximum, at least until the user passes back through the first gate and then it goes to what it was before."): a Stampede starts in its zone phase: while the server has not seen the carrier's root behind gate 7 (Z >= `Zones.gateZ(7)`), the provider pushes walk to `Boosts.KEYS.walk.max` (80; carryShare 1.0, so every carrier carries at 80). The first server sighting of Z < `gateZ(7)` ends the phase for that carry; then the M7.5 Stampede applies (45 base, 56.25 Rocket Duck, 80 at the clamp) until the pack ends as before. Walking back into zone 7 does not bring the max back (once per carry). The movement check keeps the higher speed for `WINDOW_S` + 0.5 s after the drop. One value turns it off: `Config.Boosts.STAMPEDE.zoneWalkMax = false`. No new attribute, remote or saved field. Big Stomp's `tol_max` 3 unchanged: still hits at 80 (3/3 timed passes), still avoidable (0/2), margin one server sample per pass.
- **REL75-LIVE-1** (scripter-rel75, 2026-12-03): "Live config" in Studio = every `HFB_Flag_<NAME>` at its Live value from server start (M75-Z-3), not a forced `Config.Env`: Env also names the DataStores and a Studio run must never open `HFB_Live_Players`. `checks/LiveM75.lua` is the release's Live-config proof; the flags-off checks now read the expected value as "the run's hook, else the Live value" and prove the six-zone game by forcing `ZONE7`, `RED_PANDA`, `BAG7` off.
- **REL75-UIFUN-A6** (scripter-rel75, 2026-12-03): UiFun A6's text scan allows the three reviewed per-frame sites by count (Kit.padFollow, Hud catchers, Toasts follower); a new site still fails; the idle cost stays the play row's `perFrame 0`.

## On-screen checks owed (main session, `computer` then `studio`; UNVERIFIED until looked at)
1. Play with no hooks (Studio = the Friday build for these flags). Win a zone 7 fight in the room, carry home at 874x402: the pack and speed lines appear, the walk is visibly faster (80) through the throat and over Big Stomp, and drops to the normal Stampede (45) the moment you pass gate 7 into zone 6. No rubber-banding at the gate. Words unchanged ("STAMPEDE! Run it home!").
2. Same on desktop with a gamepad (left stick): the speed change at the gate reads as intended, the camera keeps up at 80.
3. Zone 6 / gate 7 with the world as shipped: no cracked-wall tease overlay, gate 7 broken open, the Big Bag at its shifted place, zone 7 reachable.
4. The z7_t1b roamer (the second-creature tier-1 of zone 7) stands on the floor, no float (the template pivot fixed above).

## End state
Mode `stop`. Workspace attributes: `HussForBosses` only. No TmpChecks, no probes (StarterPlayerScripts, ServerScriptService), StarterGui 0, SoundService 0.
No `Workspace.FlagWorld`, no `ServerStorage.FlagWorld._held`. PreSaveFlagWorld **SAFE TO SAVE**. The GateLog keys `rel75-*` removed.
Manager's profile `HFB_Studio_Players/player_28683760` UpdatedTime **1796304654645** before and after (unchanged; every session on the stand-in).
Lock released. Not saved to Roblox, not committed.

Gate of the first run (superseded by the GATE line at the end of this file): PASS (every M7.5 and release row passed in its own fresh session; one named, pre-existing, non-M7.5 exception: UiFun A8 edit-mode badge timing; order effects named above were each rerun alone and passed)

## REL75-STAMP-2 (scripter `scripter-rel75b`, opus, 2026-12-03, after the manager's playtest of the saved build, commit 1e62e4c)
The manager: "the stampede should only drop the walkspeed back to what it was before after crossing gate 1. like back to the lobby area. to give players a chance to run all the way back quicker." Otherwise "it works good".

**Built:** the zone phase (walk = `KEYS.walk.max` 80) now ends at the first server sighting of the carrier's root behind **gate 1**: root Z < `Zones.gateZ(1)` (= 236). That is the line between the hub and zone 1: the same line `Systems/Zones.crossingHome` uses for "home past zone 1" and the gate the lane's first zone starts at (`LANE.origin` Z 0, axis +Z). Everything else as STAMP-1: once per carry, no return of 80, the movement-check grace, `zoneWalkMax` off switch, no new remote / attribute / saved field, nothing the client reads renamed.
Files: `Systems/Carry.lua` (`stampedeZoneCheck` reads `gateZ(1)`; comments say gate 1), `Config/Boosts.lua` (comment), `studio/checks/Stampede.lua` (a6..a9 rebased: gate 7 keeps 80, gate 1 flips; new phase e), `m7.5-contract.md` (dated note under 3.2). `team/board.md` line 187 still says gate 7 (the producer's file).

**Checks** (Studio turn 07:23-07:33 PST, lock `scripter-rel75b`; fresh sessions, stand-in profile, guards armed in their own call and re-read by the server):
| Check | Result |
|---|---|
| Edit: Features, ContractM75, PreSaveFlagWorld | 14/0, 37/0, 3/0 SAFE TO SAVE |
| Stampede a (Studio) | **24/0** |
| Stampede e (L-on): hazard sweep, the long walk, two blind walks | **5/0** (+ INFO below) |
| Stampede d (Studio) | 7/0 (stomp 3/3 timed passes hit, 0/2 lifted) |
| Stampede b, c (Studio, one session) | 12/0, 17/0 |
| StompPlay b, a; Hazards a, b, c (L-on, one session) | 17/0, 9/0; 28/0, 26/0, 9/0 |
| Repo: check_features, check_guard, gate_scans | 29 flags / 16 Live / 0 problems; 396 scripts / 0 without guard; PASS 7 of 7 |

**Speeds**
| Where | Measured |
|---|---|
| Pack in zone 7's room | 80 (fit 85.2) |
| Walk out through gate 7 into zone 6 | still 80, no flip, not pulled back (a6) |
| Through gate 1 into the hub | flip once at server Z 234.3 (gate 236), 0.015 s after the root crossed, 80 -> 45, not pulled back (a7) |
| After gate 1, walking back out into zone 1 | 45 (fit 46.5), no return of 80 (a8, a9) |
| After gate 1 + Rocket Duck / top case | 56.25 / 80 |
| One real walk, zone 7 room -> hub (16.6 s, hazards off, never pulled back) | room 77.6 (start-up; 9 samples), **mid zone 3: 80**, **just before gate 1: 80**, **after gate 1: 45** |

**Hazards at 80** (the server's own rule `Shared/Hazards.hitsId` swept over each strip, across x along x a 12 s window, at the tolerance a carrier gets; plus the deepest point a body can reach in each volume)
| Hazard | Deepest possible overlap (body radius 1.25) | Hit cells at 27 / 45 / 80 | Tolerance at 80 | Can hit at 80? |
|---|---|---|---|---|
| 1 Log (cylinder r 3) | 4.25 | 2970 / 630 / **0** | 6.67 | **No** |
| 2 Cactus (8 wide) | 5.25 | 819 / 210 / **0** | 6.67 | **No** |
| 3 Anchor (head 4 x 3) | 2.75 | 0 / 0 / **0** (the 1-stud band at 27 falls between the sweep's samples) | 6.67 | **No** (already no at 45: 2.75 < 3.75) |
| 4 Ice block (10 x 10) | 6.25 | 4571 / 2065 / **0** | 6.67 | **No** |
| 5 Lava tile (6 x 6) | 4.25 | 972 / 108 / **0** | 6.67 | **No** |
| 6 Meteor (ball r 3) | 4.25 | 963 / 57 / **0** | 6.67 | **No** |
| 7 Big Stomp (12 x 8, `tol_max` 3) | 5.25 | 1750 / 1250 / **1250** | 3 (capped) | **Yes**, avoidable (at most 22% of the width blocked at one instant) |
Two blind walks down the lane centre, zone 7 room -> hub at 80, real hazards on: **no hit** in either (the stomp's 0.5 s down window was not met).

**Finding, reported not fixed:** `Config.Hazards.toleranceFor(80)` = 6.67 studs of slack is deeper than any of hazards 1..6 can reach into a body, so a Stampede carrier in the fast phase **cannot be hit by hazards 1 to 6 at all**; only Big Stomp (capped at 3 by M75-SEC L2) can still drop the pack. Before STAMP-2 this applied only to a top-speed carrier (75-80) from zone 6 home; now every pack carrier gets it for the whole run home. Nothing is unavoidable. If the manager wants the hazards to stay a threat during the Stampede, the existing pattern is the stomp's cap (`tol_max`) for every hazard while the pack is on: a one-line rule in `Systems/Hazards`, the manager's call.

**On-screen checks owed:** carry a zone 7 win home at 874x402 and with a gamepad: 80 the whole way through zones 7..1, the drop to 45 just inside the hub (past gate 1), no rubber-banding at either gate, the camera keeps up; the hazards of zones 1..6 pass through the carrier harmlessly (expected, above).

**TEAM CALL REL75-STAMP-2** (replaces STAMP-1's boundary): the Stampede's fast phase (walk = `KEYS.walk.max`, 80 for every carrier) lasts until the server first sees the carrier's root behind gate 1 (Z < `Zones.gateZ(1)`, the hub / zone 1 line `Zones.crossingHome` uses). Then the M7.5 Stampede (45 base, 56.25 Rocket Duck, 80 at the clamp) until the pack ends. Once per carry; grace after the drop; `zoneWalkMax` turns it off. Measured consequence: at 80 hazards 1..6 cannot hit (tolerance 6.67 > the deepest overlap of each); Big Stomp still can (tol 3). Not retuned.

## REL75-WORLD-1 (scripter `scripter-rel75b`, opus, 2026-12-03): the saved place looks the way a player's server makes it
The manager: "let's just make my studio look the way it would look for a player. like no flags, nothign, ready to publish. ... let's get studio looking how it would look without flags and everything set."

**Design (the smallest safe change).** The flag machinery stays; only the SAVED state of the place and the edit-mode tooling change.
- New `studio/LiveWorld.lua` (edit mode). `show` (default): a fresh copy of `Systems/FlagWorld` whose rule reads each flag's CONFIGURED Live value (new `FlagWorld.ruleFn`, nil on every server; no test hooks touched) runs `reconcile()` then `refresh()`. Every Live = true flag's world is then placed exactly as a server places it, with the same `FW_` records. `hide`: `reconcile()` only (the built state). Idempotent.
- `Systems/FlagWorld`: `start()` is unchanged (reconcile everything, then refresh by the server's own flags), so a server started from the saved place ends in the same world it always made. Two edits: (1) reconcile's message is a print when it finds the saved Live worlds, still a WARNING for a shown world of a flag that is off with no Studio hook forcing it (the M75-SEC M1 alarm) or for held parts with no record; (2) `show()` never shifts a part that already carries `FW_ShiftFrom` (no double shift, whatever the order).
- Flag worlds in the place: `ZONE7` (Region, EndWall7, Z6GateEnds, GateRubble, Z7Templates, Hazard_7; zone 6's end wall and blocker held out, the Big Bag +200), `HUSS_METER` (the tube), `ZONE7_TEASE` (not shown: ZONE7 is on, contract 4). GIANT and RED_PANDA have no FlagWorld folder; their templates (`Boss_sp_giant`, `Boss_sp_scrap`) already stand in Workspace because both are Live = true. No Live = false flag has a world.
- Build scripts that build into `ServerStorage.FlagWorld` now start with LiveWorld `hide` and end with `show`: `BuildZone7`, `BuildLaneEnd`, `BuildHazards` (also its Hazard_7-only early exit), `BuildZone7Tease`, `BuildMeterTube`, `SetupBosses`. The edit checks that flip flag worlds themselves do the same: `checks/WorldZ7.lua`, `checks/Z7Setup.lua`. If one of them fails half way the place is left in the built state, and PreSaveFlagWorld then says DO NOT SAVE.
- `checks/PreSaveFlagWorld.lua` rewritten (new meaning above, release-readiness row 5b). `checks/Stomp.lua` M2: Hazard_7 in Workspace.FlagWorld.ZONE7 while ZONE7 is Live.
- The L-off proof is kept: a Studio hook forcing ZONE7 / RED_PANDA / BAG7 off still gives the six-zone game from the new saved place (below).

**Done by hand in the place (through the MCP, edit mode):** `run("LiveWorld.lua")` (show); `BuildHazards.lua` with `HFB_Hazard7Only` once, as the rebuild proof (Hazard_7 rebuilt from the same inputs: one Hazard_7, in Workspace.FlagWorld.ZONE7). Nothing else. The place needs the main session's save.

**Checks** (Studio turn 07:38-07:51 PST, lock `scripter-rel75b`; play sessions fresh, on the stand-in profile, guards armed in their own call and re-read by the server)
| Check | Result |
|---|---|
| PreSaveFlagWorld on the old (built) state | 2/1, DO NOT SAVE (S1: HUSS_METER and ZONE7 not shown): the new rule bites |
| LiveWorld show | PASS: HUSS_METER (1 piece), ZONE7 (6 pieces, 43 held, 18 shifted) |
| PreSaveFlagWorld plain / proof | 3/0 / **10/0**: P1 every flag world forced off = no Workspace.FlagWorld, no _held, no record, zone 6's end wall back; P2 a fresh Live-rule start = every Workspace part on its exact old parent and CFrame; P3 a second start over the placed world = nothing moves, no double shift |
| WorldZ7 (incl. the z-fighting sweep of the shown zone: lane end, gate, floor) | 53/0 (+ its 2 LiveWorld rows). It also caught its own leftover `HFB_WorldZ7Log` through PreSave S3, cleared |
| Z7Setup, ContractM75, Stomp (after the M2 rebase), Features, Accept7 | 104/0, 37/0, 26/0, 14/0, 29/0 |
| BuildHazards (Hazard_7 only, the rebuild proof) | PASS; one Hazard_7 in the place, in Workspace.FlagWorld.ZONE7 |
| StandIns, Z7Moves, M75Feel, BossFx, CheckSkin, ScreensM75 | 17/0, 152/0, 28/0, 113/0, 13/0, 764/0 |
| L-on: FlagsOffM7, LiveM75, FlagWorld a (off / on round trip) | **24/0, 16/0, 17/0** |
| L-off (ZONE7, RED_PANDA, BAG7 forced off): FlagsOffM7, Accept7 play, Hazards a / b / c | **24/0, 11/0, 28/0, 26/0, 9/0** |
| L-on: StompPlay b / a, Hazards a / b / c | 17/0, 9/0, 28/0, 26/0, 9/0 |
| Studio: the world after a server start (a probe), then Stampede a | one Hazard_7, 10 zone 7 templates and no duplicate, the Big Bag moved exactly +200 (every part), 7 HFB_Hazard models in Workspace and none in ServerStorage, Workspace.FlagWorld = HUSS_METER, ZONE7, 43 parts held, hazard 7 registered; Stampede a **24/0**. (The probe's own "end wall out" condition read the `End` container, which a Hide directive leaves in place by design; its parts: 0 in Workspace, 43 held. Probe error, not the world) |
| Repo: check_guard, check_features, gate_scans | 397 scripts / 0 without the guard; 29 flags / 16 Live / 0 problems; PASS 7 of 7 |
Every server start logs one PRINT (not a warning): `[HFB] FlagWorld: start from a place saved with flag worlds shown (HUSS_METER,ZONE7); put back: 7 pieces, 43 held parts (0 without a record stay held), 18 shifted parts, 0 tags; refresh() shows what the flags say`. No check counted a warning in any session (L-on, L-off or Studio).

**The sentence for team/CLAUDE.md** (the orchestrator's file), in "Feature flags", replace "Nothing of an off feature is visible to players (no HUD tile; world pieces such as the cracked wall or the ring stay hidden or absent)." with: "Nothing of an off feature is visible to players (no HUD tile; world pieces such as the cracked wall or the ring stay hidden or absent). The place is SAVED in its Live look: every Live = true flag's world shown as a player's server makes it (`studio/LiveWorld.lua`; `checks/PreSaveFlagWorld.lua` must say SAFE TO SAVE), and a server start re-derives it from the flags (REL75-WORLD-1)." And in "Bug-fix builds", "every flag off on Live (the flag check)" -> "the flag check (every Live flag in the release set with its gate)".

**On-screen checks owed (main session; UNVERIFIED until someone looks):**
1. Edit mode, no Play: the lane ends at zone 7 (gate 7 broken open, the throat with Big Stomp's feet up, the room, the new end wall); zone 6's old end wall gone; the Big Bag on its far plinth (Z 1656..1696); no cracked-wall overlay; the meter tube standing. Look for z-fighting flicker at the lane end and under zone 7's floor (WorldZ7's sweep found 0 pairs).
2. Play once (no hooks): the same world, nothing jumps at start (the reconcile moves everything back and forth before the first client frame).

**TEAM CALL REL75-WORLD-1:** the place is saved in its Live look: every Live = true flag's world is shown in edit mode exactly as a server makes it (`studio/LiveWorld.lua`, a fresh FlagWorld copy reading the configured Live values). A server start is unchanged (reconcile everything, refresh by its own flags), so it ends in the same world from either saved state, and a Studio hook forcing a flag off still gives the six-zone game. The build scripts and the two edit checks that flip flag worlds start from the built state and put the Live look back at the end. PreSaveFlagWorld's SAFE TO SAVE now means "every Live flag's world shown, nothing of an off flag". Reversible: `run("LiveWorld.lua")` with `LiveWorldMode = "hide"` gives the old saved state, and a server copes with both.


Gate before REL75-STAMP-3 (superseded by the line at the end): PASS (every M7.5 and release row passed in its own fresh session, including the REL75-STAMP-2 and REL75-WORLD-1 re-runs; one named, pre-existing, non-M7.5 exception: UiFun A8 edit-mode badge timing. Open, reported, not fixed: at 80 hazards 1..6 cannot hit a Stampede carrier, the manager's call)

## REL75-STAMP-3 / STAMP-4 / HAZ-1 (scripter `scripter-rel75c`, opus, 2026-12-03)
The manager: "all hazards should work as before and break apart a stampede." / "also the stampede doesn't seem to have a walkspeed efffect? and it doesn't go away after going through gate 1" / "make the stampede walkspeed 100. until gate 1."

**Diagnosis (read-only GetAsync of `HFB_Studio_Players/player_28683760`, UpdatedTime 1796314565191; nothing written, never played on it):** walk level 8 (51.75), carry level 1 (share 0.75), rebirths 0, and the account OWNS Rocket Duck (pass 2099688287, `UserOwnsGamePassAsync` true). Their plain carry = 51.75 x 1.25 = 64.7, share 0.75 + 0.25 = 1.0 -> **64.7**. With the STAMP-2 build: fast phase 80 (the clamp), and after gate 1 the pack's own parts 51.75 x 1.25 x 1.25 = 80.9 -> clamped **80** with the raptors still on. So they saw 64.7 -> 80 (+24%) and NOTHING change at gate 1. No code bug: the coordinator's guess is confirmed.

**Built (code done, partly verified):**
- `Config/Boosts.lua`: `STAMPEDE.zoneWalk = 100` (STAMP-4), `endsAtGate1 = true` (STAMP-3); `zoneWalkMax` kept as the fast phase's on / off switch.
- `Systems/Carry.lua`: `Carry.speed` returns `zoneWalk` during the fast phase (a Stampede-only override of the final carry speed; `KEYS.walk.max` stays 80 for the whole game; the provider no longer adds walk.max). New `Carry.plainSpeed(player, withPack?)`. At the first server sighting behind gate 1 the whole Stampede ENDS as a finished pack ends (`stampedeEnd(player, false)`: not lost, Stampede attribute cleared, raptors fade, provider off) -> plain carry speed (walk x carryShare without the pack), movement-check grace kept, `Carry.refreshSpeed` at once. `endsAtGate1 = false` gives STAMP-2.
- `Systems/Hazards.lua` + `Config/Hazards.lua` (HAZ-1): `PACK_TOL_FROM_PLAIN = true`: a pack carrier's slack = `toleranceFor(Carry.plainSpeed)` (chosen over a cap because it makes "as before" literal: the exact slack that carrier had without the pack); Big Stomp's `tol_max` still applies. A hit already did, and still does, `Carry.drop(..., "hazard")` for every hazard 1..7: the whole stack drops, DROP_PUSH back along the lane, GRAB_S 8 s to re-grab, pack LOST (`StampedeLostAt`). Carriers without the pack: unchanged.
- Movement check (`Systems/Carry` checkMove, `Config/Carry` STEP_STILL 0.01, STEP_MAX_GAP_S 0.25): found by measurement at 100 (one-frame replicated steps of 7.9 to 8.8 studs read as teleports against 100 x 1/60 x 2 + 4 = 7.3 -> pulled back mid-lane). A frame with no new position is no longer a sample; the step limit counts the time since the last NEW position, capped at 0.25 s (the 1 s window still catches longer). **Synced but NOT yet re-verified in play** (blocked, below).
- `studio/checks/Stampede.lua`: phase a (100, end at gate 1 not lost, plain 27 after, zoneWalkMax / endsAtGate1 overrides, forged attributes), b4, d (100, plain slack), e (sweep at the pack carrier's slack, clean walk, a walk with real hazards until a hit; `skipSweep` arg).
- Contract 3.2: dated note.

**Measured so far (fresh sessions, stand-in, guards armed in their own call):** Features 14/0, ContractM75 37/0, PreSaveFlagWorld 3/0 SAFE TO SAVE (Live look kept). **Stampede a 24/0** (room 100 measured, gate 1: the Stampede ended 0.017 s after the root crossed, at server Z 234.8, 100 -> 27, not lost, never pulled back; after gate 1 measured 27; pack-only speeds 45 / 56.25 / 80 with zoneWalkMax off). **Stampede e** (L-on): e0 PASS (every hazard can hit a pack carrier and is avoidable, table below); e2 PASS (walk home with real hazards: hazard 4 hit at Z 860.5 on the 3rd walk: boss dropped, StampedeLostAt set, pack off, WalkSpeed 36 at once); **e1 FAIL**: the clean walk home was pulled back (teleport false positives at 100, see the movement-check fix) - room 100, mid zone 3 100, after gate 1 27, 14.8-15.3 s home.

| Hazard | Hit cells for a pack carrier of plain 27 / 45 / 75 (new slack) | Old pack-scaled slack at 100 | Most of the width blocked at one instant (plain 27) |
|---|---|---|---|
| 1 Log | 5400 / 840 / 0 | 0 | 11% |
| 2 Cactus | 1638 / 418 / 0 | 0 | 18% |
| 3 Anchor | 945 / 0 / 0 | 0 | 7% |
| 4 Ice | 11430 / 3950 / 0 | 0 | 24% |
| 5 Lava | 3780 / 108 / 0 | 0 | 22% |
| 6 Meteor | 1977 / 141 / 0 | 0 | 13% |
| 7 Big Stomp | 3250 / 2750 / 2750 | 2750 | 29% |
Every hazard can hit a base pack carrier and none blocks the whole lane. The 0s at plain 75 are "as before": a fully upgraded Rocket Duck owner was already unhittable by hazards 1..6 without any pack (toleranceFor(75) = 6.25); the manager's own plain 64.7 gives tol 5.4: hazard 4 (6.25 deep) and 2 (5.25: no) - only the ice block can hit them, as before.

**BLOCKED:** another agent's uncommitted edit to `src/ReplicatedStorage/Shared/TestHooks.lua` (the photo / video helper rows, modified 08:43) has unescaped quotes at line 137 (`... HFB_Photo = "shot" plays" }`), so the synced Shared.TestHooks, Features and Config fail to load: no play session can run. Not mine, not fixed. Until it is fixed NOT RUN: the re-run of Stampede e (clean walk with the movement-check fix), Stampede b / c / d, StompPlay, Hazards a / b / c, WalkSpeed / RelCarry (the movement-check change), the feel / audio / screens Stampede rows.


Gate of the first STAMP-3 turn (superseded below): FAIL (the re-runs were blocked by the broken TestHooks.lua)

### Re-runs after the TestHooks fix (Studio turn 09:19-09:46 PST, lock `scripter-rel75c`)
Sync: `Config` loads again (the video session's fix of TestHooks line 137). The cash and fight-camera scripters' uncommitted files synced with mine; none failed my runs.

**A second movement-check change (found by these runs).** The first fix (no sample on a still frame) still saw 7.6 to 9.2 studs in ONE frame between frames that did move: 3 and 1 pull-backs in two of three clean walks at 100. Rebuilt: **only for a carrier in the Stampede's fast phase or its grace**, the step is measured from the newest sample at least `Config.Carry.STEP_SPAN_S` (0.25 s) old, so replication bursts average out; a jump over 100 x 0.25 x 2 + 4 = 54 studs is still a teleport. Every other carrier keeps the old rule exactly (one sample a frame, the step over one frame). `STEP_STILL` / `STEP_MAX_GAP_S` removed. New rows in Stampede b: **b10** a carrier WITHOUT the pack who jumps 8 studs in one frame is pulled back (teleport +1, back on the start); **b11** a pack carrier standing still in the fast phase who jumps 60 studs in one frame is pulled back.

| Check (fresh sessions, stand-in, guards in their own call) | Result |
|---|---|
| Stampede e, 3 clean walks at 100 (L-on), after the span fix | **3 / 3 PASS, pulled back 0** (13.7, 13.7, 13.8 s home) |
| Stampede e with a simulated poor connection (Studio `settings().Network.IncomingReplicationLag = 0.2`, put back to 0 after): 1 clean walk + walks with real hazards | **5/0**: never pulled back; the server's speed is 27 at once at gate 1, the client keeps 100 for about the lag (0.2 s), then a fresh walk measures 27; hazard 7 hit on the 3rd walk: boss dropped, pack LOST, WalkSpeed 36 at once |
| Stampede e (L-on, no lag) earlier this turn: hazard walks | hazard 4 hit on the 3rd walk: boss dropped, pack LOST, WalkSpeed 36 at once |
| Stampede b (incl. b10, b11), c, d (Studio) | **14/0, 17/0, 7/0** (stomp at 100 with the plain slack 2.25: 10 x 6 = 60 sq studs hit area, 3/3 timed passes hit, 0/2 lifted) |
| StompPlay b, a; Hazards a, b, c; WalkSpeed/a (L-on) | 17/0, 9/0; 28/0, 26/0, 9/0; **11/0** |
| RelCarry a, b, c, v1..v4, d1, d2, s1..s6 (L-on, one session) | all 0 FAIL except **c 14/2** (D5/D6: a fight start at the anchor after the earlier rows; order effect) -> **c alone in a fresh session 16/0** |
| Edit: Features, ContractM75, PreSaveFlagWorld | 14/0, 37/0, 3/0 **SAFE TO SAVE** (Live look kept) |
| Edit: M75Feel, ScreensM75 (the Stampede rows: pack, start plate, PACK LOST) | 28/0, 764/0 |
| Edit: AudioM75 | 79/1: "no warning was logged" caught `[HFB] Moves: z7_t4b asked as body type 1, is 3`, raised by the check's OWN line 348 (`MovesMod.sig("z7_t4b", 1)`: z7_t4b is body type 3). A check bug, not game code and not the Stampede; its Stampede loop rows pass. It passed 80/0 at 06:xx (the warning fires once per fresh Moves cache). Named exception; owner: the audio check's author |
| Repo: check_features, check_guard, gate_scans | 16 Live / 0 problems; 404 scripts / 0 without guard; PASS 7 of 7 |

**The walk home at 100** (zone 7 room -> hub, hazards off, L-on; median replicated velocity):
| Run | Room | Mid zone 3 | Just before gate 1 | After gate 1 | Time home | Pulled back |
|---|---|---|---|---|---|---|
| 1 | 95.4 (start-up) | 100 | 100 | 27 | 13.7 s | 0 |
| 2 | 98.2 | 100 | 100 | 27 | 13.7 s | 0 |
| 3 | 100.0 | 100 | 100 | 27 | 13.8 s | 0 |
| lag 0.2 s | 100 | 100 | 100 | server 27 at once; client 100 for ~0.2 s; fresh walk 27 | 13.6 s | 0 |
The Stampede ended 0.02 s (server) after the root crossed gate 1 in every run; not lost, Stampede attribute cleared (so the client's raptors fade and the sound loop stops on the attribute: AudioM75 / M75Feel / ScreensM75 rows), no StampedeLostAt. Rubber-banding seen from the server: none (0 pull-backs, the grace covers the drop).

**On-screen checks owed (main session; UNVERIFIED):** carry a zone 7 win home at 874x402 and with a gamepad: 100 the whole way, the camera keeps up, no rubber-banding; at gate 1 the raptors fade (no PACK LOST), the Stampede sound stops, the speed drops to plain; a hazard hit mid-lane: boss drops, PACK LOST, speed drops at once; on the manager's own profile (plain 64.7) the jump to 100 should read clearly.


Gate before REL75-STAMP-5 (superseded below): PASS

## REL75-STAMP-5 (scripter `scripter-rel75d`, opus, 2026-12-03, after the 10:35 save / commit 6c1d948)
The manager: "make the stampede walkspeed 110. otherwise everything looks good". `Boosts.STAMPEDE.zoneWalk` 100 -> **110**; nothing else in the game changed. Comments and the contract note updated; `checks/Stampede.lua` rows now read the speed from Config (no 100 literal in a rule; b11's jump = the fast phase's step limit + 6). The check also resets the shared stand-in's Run Speed / Carry Speed to level 1 at its start (E2EG3 had left walk level 2 on it: plain 28.7 instead of 27 failed 16 rows in the first run; a check-side fix, not the game).

Studio 10:49-11:04 PST, lock `scripter-rel75d`, fresh sessions on the stand-in, guards in their own call:
| Check | Result |
|---|---|
| Stampede a / b (b10 8-stud jump without the pack pulled back; b11 65-stud jump in the fast phase pulled back, limit 110 x 0.25 x 2 + 4 = 59) | 24/0, 14/0 |
| Stampede d (Big Stomp at 110, slack of the plain carry 2.25: 60 sq studs, dwell 0.055 s) | 7/0: 3/3 timed passes hit (1 server sample each), 0/2 lifted |
| Stampede e: sweep, 3 clean walks, hazard walks (L-on) | 8/0: e0 every hazard 1..7 can hit and is avoidable; walks home 12.5 / 12.6 / 12.6 s, 110 in the room, mid zone 3 and before gate 1, 27 after, never pulled back; ice block (hazard 4) hit on walk 4: boss dropped, pack lost, WalkSpeed 36 at once |
| Stampede e with 0.2 s replication lag (1 clean walk) | 4/0: 12.5 s, never pulled back; the client keeps 110 for ~0.2 s after gate 1, server 27 at once, fresh walk 27 |
| StompPlay b, a; Hazards a; WalkSpeed/a (L-on, same lag session) | 17/0, 9/0, 28/0, 11/0 |
| Edit: Features, ContractM75, PreSaveFlagWorld | 14/0, 37/0, 3/0 SAFE TO SAVE (Live look kept) |
| Repo: check_features, check_guard, gate_scans | 0 problems; 0 without guard; PASS 7 of 7 |
Nothing red at 110: the movement check and Big Stomp's fairness hold.

GATE: PASS (every M7.5, release, STAMP-2/3/4/5, HAZ-1 and WORLD-1 row passed in its own fresh session; named exceptions, none from M7.5 game code: UiFun A8 edit-mode badge timing, and AudioM75's "no warning" row tripped by the check's own wrong body type for z7_t4b)
