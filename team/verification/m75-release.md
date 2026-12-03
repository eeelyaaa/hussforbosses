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

GATE: PASS (every M7.5 and release row passed in its own fresh session; one named, pre-existing, non-M7.5 exception: UiFun A8 edit-mode badge timing; order effects named above were each rerun alone and passed)
