# TUT-ZONE1-2 and TUT-BAG-1: the two tutorial drops (game-designer gd-tutdrop, 2026-12-02)

Source: `requirements/analytics-fixes-2026-12-02.md` (the manager's yes for both CHANGES), numbers from `requirements/ad-campaign-1.md`
(Wed 2 notes). Paper diagnosis only: no Studio, no `src/` edits (a regression run held the place). Everything marked UNVERIFIED needs
one Studio look before or while building.

The rule for both: the SMALLEST change that makes the way unmistakable. No new system, no layout change (moving the spawn, bag or
boss is the manager's question and is listed only as an option).

## 0. The numbers, and what they can and cannot say

| Step | Users (7 d) | Kept from the step before |
|---|---|---|
| Joined | 115 | |
| OnBagPad | 106 | 92% (9 lost) |
| FirstHuss | 101 | 95% |
| ReachedFirstBossPower | 100 | 99% |
| **EnteredZone1** | **86** | **86% (14 lost)** |
| FirstBossBeaten | 84 | 98% |

SessionEnd by phase (28 d, unique): t5 16, t1 10. They agree with the funnel: t5 16 = the 14 who never entered zone 1 + the 2 who
entered and did not win (a quit in T6/T7 is saved as T5: `Config/Tutorial.lua:41` RESUME). t1 10 = the 9 + one rejoin.

- **Nearly all of this is from before V963** (live Dec 2 ~07:45). V963 brought BOTH the trail (TUT-ZONE1) and the join loading screen
  (LOAD-1, same commit b799e51). So the T5 number predates the trail and the T1 number predates the loading screen.
- `Joined` is marked by the server when the profile loads (`Systems/Funnel.lua:27`, on Session.onJoin), long before the player can see or
  touch anything. So "9 never reach the bag pad" includes everyone who left while the game was still loading. Today nothing separates them.
- Samples are small: 86 of 100 has a 95% range of about 78 to 92%. One day of new players will not prove a 5-point change.

## 1. TUT-ZONE1-2: T5 goToBoss on a phone, walked on paper

### What the player sees when T5 starts
1. **Where they stand:** on their bag pad, facing the bag, having just tapped HUSS until Power reached 10. T4 ends in the same server
   evaluation (`Config/Tutorial.lua:67-69`), so T5 begins mid-punching with the thumb on the HUSS button (lower right).
2. **The banner** (top centre, one 16 px line on a phone, `Config/Funnel.lua` TUT_UI.PHONE): "Go beat the Bag Brute!"
   (`Skins/brickbrawl/Names.lua:495`, goToBoss). It names a creature the player has never seen. It does not say where, how far, or "follow".
3. **The world cue:** a voxel arrow 22 studs over the boss with a 48-stud column (`Config/Funnel.lua` ARROW.LIFT.boss, COLUMN), the
   trail's yellow dashes on the ground (since V963), a 4% edge vignette on a phone, and, when the boss is off screen, a 56 px edge
   pointer with "{n} STUDS" under it (`Ui/Tutorial.lua:984`).
4. **Is the gate on screen? No, at every plot** (computed from `studio/BuildPlots.lua:62-66,128-137,200-206`, gate at X 188..224,
   Z 236 `studio/BuildHub.lua:91`, Bag Brute anchored 50 past the gate, 14 left of centre `Config/Zones.lua:225`). The avatar faces the
   bag (plot-local +x). Measured from that facing:

   | Plot (fill order 1, 8, 4, 5, 2, 7, 3, 6) | Plot exit | Hub gate | Boss | Walk bag -> gate | Walk bag -> boss (at 36 studs/s) |
   |---|---|---|---|---|---|
   | 1 (left) | 142 deg behind | 114 deg | 135 deg | 131 studs | 183 studs, 5.1 s |
   | 8 (right) | 142 deg | 78 deg | 60 deg | 131 | 183, 5.1 s |
   | 4 (back) | 142 deg | 84 deg | 90 deg | 139 | 191, 5.3 s |
   | 5 (back) | 142 deg | 108 deg | 107 deg | 139 | 191, 5.3 s |
   | 2 (left) | 142 deg | 132 deg | 147 deg | 159 | 211, 5.9 s |
   | 7 (right) | 142 deg | 56 deg | 45 deg | 159 | 211, 5.9 s |
   | 3, 6 (back) | 142 deg | 63 / 126 deg | 74 / 121 deg | 161 | 213, 5.9 s |

   A phone in landscape sees about 56 degrees either side of centre (70 deg vertical view, 874 x 402). With the camera where a punching
   player leaves it (behind the avatar, on the bag), the gate and the beacon are **off screen at seven plots and on the very edge at one
   (plot 7)**, and the **plot's only gap in the fence is behind the camera at all eight**. The trail's first dashes run toward that gap,
   so the trail the player was given in V963 starts **out of sight**. What is left on screen is the banner and a small edge pointer that
   has to slide clear of the thumbstick and the HUSS controls (`Ui/Tutorial.lua:844,909`).
   UNVERIFIED: the camera really faces the bag at that moment (Roblox's default phone camera does not turn by itself; the player had no
   reason to turn it).
5. **Distance:** 131 to 161 studs to the gate, 183 to 213 to the boss: **5 to 6 seconds of walking**. The walk is short. The pointer's
   "152 STUDS" makes it sound long to a player who does not know what a stud is.
6. **Does anything say "go through that gate"?** No. The hub gate has no sign by design (G5, `studio/BuildHub.lua:811`). Before V963
   nothing on the ground led there; the beacon stood beyond a 40-stud wall.
7. **Power requirement or a scary word?** No. Gate 1 asks for nothing. The Bag Brute is 10 Power against the player's 10: its label
   reads "Fair" (`Config/Fight.lua:49-52`). The other zone 1 bosses read "Brutal" to "Near impossible" at 10 Power, but their labels
   are sized in studs and only read inside the zone, and 98% of those who enter go on to win. Not the cause.
8. **Distractions:** the HUSS button still works at T5 and still pays Power, so a player can keep punching for as long as they like with
   nothing escalating. The Skip button first appears at T5 (`Config/Tutorial.lua:38`, top right): a skip is logged as phase "loop", not
   t5, so skips are not in the 16. The hub (ring, stalls, boards, other players' bosses) is behind the camera too. UNVERIFIED effect.
9. **Lost or blocked?** The fence is 4 studs tall with one 12-wide gap (`BuildPlots.lua:196-201`); a jump clears it but a new player
   will not know. The trail's route is computed with `AgentCanJump = true` (`Controllers/TutorialTrail.lua:178`), so it MAY lead
   straight over the fence instead of through the gap. UNVERIFIED: check the route from plots 1, 8 and 4. The gate opening is 36 wide.
   Behind it is the 30-stud throat with the rolling log (`Config/Zones.lua:184`, `Config/Hazards.lua:8`): it only pushes a player
   who carries nothing by 2 studs (`Hazards.lua:44`), but a log rolling across the gate mouth can read as "closed". UNVERIFIED on screen.
   The zone card is held until the tutorial ends, so nothing pops up at the gate.
10. **Idle 10 seconds:** nothing happens. The only nudge is at 45 s without a step change (`Config/Tutorial.lua:39`,
    `Controllers/Tutorial.lua:715`): the plate shakes, the arrow and trail flash, all of which are off screen or tiny.

**Diagnosis:** the walk is 5 seconds, nothing blocks it and nothing scares. The player is never SHOWN where to go: every cue except a
one-line banner and a small edge pointer is behind the camera, and nothing gets more insistent for 45 s. The V963 trail fixes "no route
on the ground" but not "the route starts behind you".

### What tomorrow's numbers must show for the trail alone to be judged enough
Read the onboarding funnel for players who joined from Dec 2 08:00 local on (V963 and later), step ReachedFirstBossPower -> EnteredZone1.
Baseline 86% (86 of 100).

| Result on the V963+ players | Verdict |
|---|---|
| Fewer than 40 players at ReachedFirstBossPower | No verdict. Add the next day. |
| **93% or better, with 60 or more players** (at most 4 lost of 60) | The trail is enough. It then sits at the level of its neighbours (95 to 99%). |
| 88 to 92% | Undecided: inside the baseline's own range. |
| 87% or lower, with 60 or more | The trail did not move it. |

Also read, in the same window: SessionEnd with phase = t5 as a share of new players (baseline 16 of ~115, 14%), **and its average value
(minutes)**. Under about 3 minutes means they got the Power and left at once (lost or not interested); over 5 means they stayed and kept
punching without ever leaving the base (never noticed the instruction). That one number tells which of the two this is.
Caveat: the V963 trail has the slab bug (`verification/tutorial-trail-fix.md`); the fix is not yet run. A weak result may be the bug's.

### Candidate changes, ranked (effect / cost)
| # | Change | Expected effect | Cost | Layout change? |
|---|---|---|---|---|
| **1** | **The camera turns to the way** when T5 starts (0.6 s ease, once, only if the way is off screen), **and a no-progress nudge every 8 s** (the existing pulse + the turn again) instead of only at 45 s | High: puts the gate, the beacon and the dashes on screen at all eight plots; answers "idle 10 s" | Small, client only (`Controllers/Tutorial.lua`, `Config/Tutorial.lua`) | No |
| 2 | Banner: while the boss is more than 60 studs away the line reads "Follow the yellow path!", then "Go beat the {boss}!" | Medium: names the thing to do with the thing on screen | Very small (one string, one branch). The words are the manager's | No |
| 3 | Trail tidy: `AgentCanJump = false` if the route crosses the fence; WAVE_SPEED 18 -> 60 (the wave is meant to march ahead; the player walks 36, `Config/Carry.lua:6`, the trail's comment still says 16) | Low to medium, only if the Studio look shows the snag | Very small | No |
| 4 | A "GO" button that walks the avatar along the route | High for those who cannot steer, but a new control | Medium; a new feature: flagged | No |
| Option, the manager's question | The first Bag Brute stands in the hub outside the player's plot (no gate before the first fight) | Highest (removes the step) but changes the tutorial: EnteredZone1 and the carry past the log move later | Medium | **Yes** (where the tutorial boss lives) |

Moving the anchor closer inside zone 1 (ALONG 50 -> 34) saves 0.4 s: not worth doing.

**Build now: #1.** #3's two values ride with the trail fix if the Studio look confirms them. #2 and #4 wait for the numbers.

## 2. TUT-BAG-1: the first seconds after spawn on a phone

### Walked on paper
1. **Distance and facing:** the spawn pad is 9.4 studs from the bag pad's centre (`BuildPlots.lua:202,206`: spawn centre local 31,12,
   pad centre 39,7; pad radius reaches further). At 36 studs/s that is **a quarter of a second**. The spawn pad faces the bag
   (`BuildPlots.lua:203`); the bag body is 18 degrees off the avatar's nose, the pad 32 degrees.
2. **Is the bag on screen?** UNKNOWN, and this is the main thing Studio must answer. The avatar is turned to the bag, but it is moved
   to the plot by a deferred `PivotTo` after it spawned elsewhere (`Data/Session.lua:1092-1110`), and Roblox's default camera keeps its
   own direction through a PivotTo. So the camera may look anywhere at each of the eight plots. If the bag is off screen the player gets
   an edge pointer and one trail dash instead of the arrow on the bag.
3. **What points at it:** on a phone T1 has no dim and no spotlight box (`Ui/Tutorial.lua:1734-1743`, the manager's TUT-PHONE-1). There
   is the banner "Walk to your punching bag", the screen arrow beside the pad (stepped aside, no distance: the pad is within 14 studs),
   the voxel arrow 6 studs over the pad with no column, and one dash. Enough IF the bag is in view.
4. **Do the cues exist before the loading screen hides?** Yes by design: Tutorial.State is in the join resend
   (`Systems/ClientReady.lua:172`) and the screen fades only after that resend's "done" and the HUD exist
   (`ReplicatedFirst/Loading.client.lua:393`). UNVERIFIED in play (LOAD-1 is "BUILT, NOT RUN": `verification/loading-screen.md`).
5. **How long is the loading screen?** At least 0.6 s, normally until the handshake is done, "Still loading" at 8 s, forced off at 25 s
   (`Config/Loading.lua:11-13`). The real time on a phone is not measured anywhere. Roblox's own loading comes before it.
6. **Does anything block input?** Only the loading screen (touch sink, movement keys and gamepad sunk:
   `Loading.client.lua:78-88,253-266`); it frees input the moment the fade starts (`:368`). The tutorial overlay never blocks
   (`Ui/Tutorial.lua:8`).
7. **Mobile control hints:** none. Roblox's thumbstick is invisible until the left side is touched. Nothing says "drag to walk".
8. **Skip:** not shown before T5 (`Config/Tutorial.lua:38`), so it plays no part at T1.
9. **Idle:** nothing for 45 s.

### How many of the 9 are bounces no tutorial can keep
The vault has no measured ad-driven benchmark: **unknown**. What it has, both unverified creator claims in
`vault/patterns/first-session-funnel-with-visual-cues.md` (docs-level pattern, these two lines are claims): one creator's own game where
85% of joiners did anything at all, and one intro change that moved bounce from about 22% to 15 or 16%. The docs only define the
measure (first-play sessions under 60 s; `vault/roblox-docs/discovery-thumbnails-referrals-ads.md`). Against those, losing 8% before
the first action is already good. My read: most of the 9 left during loading or in the first seconds and no tutorial change will keep
them; the reachable gain is perhaps 2 to 4 players in 115. So the first job is to MEASURE the split, and the only change worth building
blind is the one that costs almost nothing.

### Candidate changes, ranked
| # | Change | Expected effect | Cost | Layout change? |
|---|---|---|---|---|
| **1** | **The camera is already on the bag when the loading screen fades** (snapped under the cover, the same code as T5's turn), plus the 8 s nudge | Unknown until Studio shows where the camera looks today; removes the one way T1 can start with the bag out of view | Very small once T5's change exists | No |
| **2** | **Measure it:** one custom event `ClientReady` (seconds from join to the client being ready, first visit or return) | No effect on players; splits "left while loading" from "saw the game and did not walk" | Very small, server only | No |
| 3 | A control hint: after 5 s with no movement at T1 the line becomes "Drag the left side to walk" (touch), "Use W A S D to walk", "Use the left stick to walk" | Low to medium, only for players new to Roblox | Small (three strings, one branch) | No |
| 4 | A tap on the bag at T1 walks the avatar to the pad (`Humanoid:MoveTo`) | Low to medium: arrows on an object invite a tap | Small | No |
| Option, the manager's question | Spawn ON the bag pad: T1 is done on arrival and the first instruction is "Tap HUSS!" | Highest: removes the step | Very small to build | **Yes** (moves the spawn) |

**Build now: #1 and #2.** #3 and #4 wait for #2's numbers.

## 3. Spec: LOOK (the tutorial turns the camera to the way). Builds #1 of both.

Owner: gui-designer or scripter (client). Files: `src/ReplicatedStorage/Shared/Config/Tutorial.lua`,
`src/StarterPlayer/StarterPlayerScripts/Controllers/Tutorial.lua`. Nothing on the server. No new module, no new remote.
**Unflagged tutorial fix with its own switch** (`LOOK.ENABLED`), the same way the trail shipped (TEAM CALL TUT2-1).

### Config (add after the TRAIL block)
```lua
Tutorial.LOOK = {
	ENABLED = true,
	STEPS = { bagPad = true, bagBoss = true }, -- aim names (ARROW_FOR): T1 and T2/T3 off the pad, T5. Not T8..T10 (they follow the fight camera; leave alone)
	OFF_DEG = 25, -- turn only when the aim is more than this far (flat) from where the camera looks
	TURN_S = 0.6, -- the ease (Quad Out); 0 with reduced motion
	DELAY_S = 0.4, -- after the step begins, so the step-done flash reads first (T5)
	AHEAD_STUDS = 40, -- the aim is the point this far along the trail's route (shows the plot's gap AND the gate side); no route: the target itself
	ROUTE_WAIT_S = 1.0, -- wait at most this long for the trail's route before using the target
	PITCH_DEG = 14, -- the camera looks this far down, so the dashes on the ground are in view
	IDLE_S = 8, -- a walking step with no progress this long: the pulse + the turn again
	PROGRESS_STUDS = 8, -- "progress" = the flat distance to the target dropped by this much since the last mark
	MAX_NUDGES = 3, -- per step entry; after that the old IDLE_PULSE_S rule (45 s) carries on
	QUIET_AFTER_HUSS_S = 3, -- no camera turn within this long of a HUSS beat (the pulse still plays)
}
```

### Behaviour
- **The turn.** With the default camera (CameraType Custom), each frame for TURN_S at `RenderPriority.Camera.Value + 1`: keep the
  camera's Focus and its distance from the Focus, rotate its look direction toward the aim direction (flat direction from the avatar to
  the aim point, pitched down PITCH_DEG), write `cam.CFrame`. The default camera builds each frame from the camera's current look, so it
  stays where it is left. The avatar is never turned, CameraType is never changed, input is never blocked.
  UNVERIFIED that a written CFrame persists under the default camera: if the Studio check below fails, use Fight's pattern for the
  0.6 s only (Scriptable, then back to the saved type: `Controllers/Fight.lua:189-207,400-402`).
- **Stops at once** when the player drags the camera (a Touch that moves, MouseButton2, Thumbstick2), when a fight takes the camera
  (CameraType Scriptable), or when the step changes. It never fights the player.
- **Never runs** while a modal is open (`Hud.modalShowing()`), while the overlay is away (`inReviewPlace()`), during a fight, or when the
  aim is already within OFF_DEG.
- **T5** (`onStepChanged`, n == 5, any way the step is entered: from T4, a rejoin, BACK_ON_RUN): after DELAY_S, take the aim from
  `Trail.snapshot().route` (the point AHEAD_STUDS along it from the avatar; wait up to ROUTE_WAIT_S while `computing`), else the
  `bagBoss` getter (it already falls back to the gate, `Controllers/Tutorial.lua:317-324`). One turn.
- **T1** (and the `walkToBag` sub of T2/T3): the aim is the bag pad (`GETTERS.bagPad`). While `PlayerGui.HussLoading` exists the turn
  is a SNAP (no ease), re-applied at the 0.1 s poll whenever the aim is more than OFF_DEG off, so the camera is already right when the
  cover fades and the player never sees it move. Once the cover is gone: no more snaps, only the nudge below.
- **The nudge.** For a step whose aim is in LOOK.STEPS: remember the smallest flat distance to the target; when it drops by
  PROGRESS_STUDS, mark progress. No progress for IDLE_S: `Ui.pulse()`, `Arrow.pulse()`, `Trail.pulse()` (the calls at
  `Controllers/Tutorial.lua:717-723`) and one eased turn (skipped within QUIET_AFTER_HUSS_S of a beat: `ctx.BurstClock.onBeat`).
  At most MAX_NUDGES per step entry. `IDLE_PULSE_S = 45` and its rule stay as they are for every step.
- `Tutorial.snapshot()` gains `look = { turns, snaps, nudges, lastAimDeg, running }` for the checks.
- Reduced motion (`Kit.reduced()`): every turn is a snap.

### Checks (`studio/checks/TutorialLook.lua` + `.client.lua`, play mode, fresh profile, HFB_SaveOff + HFB_TutorialReset + HFB_AgentGuard)
1. T1 at plots 1, 8 and 4 (stand-in fill order or the plot hook): at the moment `HussLoading` is destroyed the bag pad's centre
   projects inside the viewport (10% margin) and the camera's flat look is within 25 deg of the pad. `look.snaps >= 0`, CameraType Custom.
   **Record where the camera looked BEFORE the snap at each plot** (this answers section 2 item 2).
2. T5 from the bag pad, camera forced to face the bag, at plots 1, 8 and 4: within DELAY_S + TURN_S + 0.3 s the camera's flat look is
   within 12 deg of the aim; the aim point, at least 3 trail dashes and the gate opening's centre (206, 8, 236) or the boss column
   project inside the viewport at 874 x 402; 0.5 s later the look has not sprung back (persists); CameraType Custom.
3. Already facing the way (within 25 deg): `look.turns` stays 0.
4. A camera drag during the turn stops it within one frame and it does not resume.
5. Standing still at T5 for 8.5 s: one nudge (pulse + turn); after walking 10 studs toward the gate the timer restarts; a fourth
   nudge never comes before 45 s. Tapping HUSS every second on the pad at T5: pulses come, the camera does not turn.
6. Modal open, review place, fight running: no turn. `LOOK.ENABLED = false`: nothing of this runs and T1 to T14 behave as today.
7. The existing lists still pass: `TutorialTrail`, `TutorialPhone`, `Tutorial` a to j.
8. Route check for #3 (no build unless it fails): at plots 1, 8 and 4 no segment of `Trail.snapshot().route` crosses the fence line
   outside the entrance's 12 studs. If one does: `AgentCanJump = false` at `Controllers/TutorialTrail.lua:178` and run `TutorialTrail` again.

### On-screen checks for the main session (computer use; UNVERIFIED until looked at)
- Phone 874 x 402 and 640 x 300, fresh profile: the loading screen fades onto the bag, in view, arrow on it, at plots 1, 8 and 4.
- Reach 10 Power facing the bag: the camera swings once, smoothly, and shows the dashes leaving the plot and the gate or its beacon.
  It does not feel like control was taken; a thumb on the right half stops it.
- Gamepad (controller emulator) and desktop: the same two moments.

### Done looks like
A new player on a phone sees their bag the moment the game appears, and at 10 Power is shown the path and the gate without touching
the camera; a player who stands still is shown again after 8 seconds; checks 1 to 7 pass at the three plots; one switch takes it out.

## 4. Spec: the `ClientReady` event. Builds #2 of TUT-BAG-1.

Owner: scripter (server). **Unflagged** (analytics only, nothing a player sees).
- `Config/Analytics.lua` CUSTOM: `ClientReady = { value = "seconds", fields = { "visit", "wait" } }` (23 of 100 names).
- `Systems/ClientReady.lua`: on the FIRST answered `Profile.Ready` of a player's visit (not the retries, not the cooldown drops),
  `Analytics.custom(player, "ClientReady", seconds, { visit = ..., wait = ... })`. `seconds` = whole seconds since that player's
  Session.onJoin, capped at 60. `visit` = `first` or `return`, the same rule SessionStart uses. `wait` = `0-4`, `5-9`, `10-14`,
  `15-24`, `25+`. Once per visit; in its own pcall; never delays the answer.
- Check (the Analytics stub, play mode): one event per join with the right fields; a second Ready in the same visit logs nothing;
  a stand-in whose Ready never comes logs nothing. Add the row to the Analytics check's name list.
- Published-only: the event reaching the dashboard is UNVERIFIED until the manager's next live join (View Events).

## 5. What to compare in tomorrow's analytics (the day chat)

Split by when the player joined: **A** before V963 (the baseline above), **B** V963 to the publish that carries LOOK (trail + loading
screen, trail bug present), **C** after that publish.

| Question | Read | Baseline (A) | Target |
|---|---|---|---|
| Did the trail alone fix T5? | B: ReachedFirstBossPower -> EnteredZone1 | 86% | 93%+ with 60+ players (table in section 1) |
| Did LOOK fix T5? | C: the same step | B's value | 95%+, or B's value + 5 points, with 60+ players |
| Lost, or not interested? | SessionEnd phase t5: average minutes, B and C | not read yet | read it; see section 1 |
| How many left before they could play? | C: Joined minus ClientReady (visit = first) | unknown | this share is bounce; no tutorial change is judged on it |
| The real T1 loss | C: ClientReady (first) -> OnBagPad | unknown (92% from Joined) | 97%+; under 95% with 60+ players = build the control hint (#3) |
| Is loading too long on phones? | C: ClientReady by `wait` | unknown | more than 10% at 15 s or over = a loading task, not a tutorial one |
| Did anything get worse? | OnBagPad -> FirstHuss, FirstHuss -> ReachedFirstBossPower, TutorialSkipped by step | 95%, 99% | no drop of 3+ points |

Only real data can settle: whether the T5 quitters were lost or bored (the minutes), the true bounce share, loading time on real phones.

## 6. Flags
| Item | Ships as |
|---|---|
| LOOK (camera turn at T1 and T5, 8 s nudge) | unflagged tutorial fix, `Config.Tutorial.LOOK.ENABLED` |
| `ClientReady` event | unflagged (analytics) |
| Trail tidy (#3 of T5), if check 8 fails | unflagged, with the trail fix |
| Banner wording, control hint, tap-the-bag | unflagged if built later (tutorial fixes); not built now |
| "GO" auto-walk button | flagged (a new control) |
| Boss in the hub; spawn on the bag pad | the manager's question (`manager-todo.md`), not built |

## 7. Suggestions from the vault (optional, the manager picks)
- `vault/patterns/first-session-funnel-with-visual-cues.md` (docs, promoted): teach each step with a cue in view, and "play your own
  first session against a timer to see what happens at the drop, change one step, compare". LOOK is this, one step at a time.
- `vault/patterns/one-instruction-at-a-time-in-a-fixed-strip.md` (**unverified**, candidate): a few words, one thing to do. Supports
  the two-stage T5 line (#2) if the manager wants it.
- `vault/patterns/funnels-logged-on-server-named-by-action.md` (docs, promoted): the `ClientReady` event follows it (server-logged).

## 8. Could not be determined without Studio
1. Where the camera looks when the loading screen fades, per plot (section 2 item 2). Check 1 records it.
2. That the camera faces the bag when T5 starts in real play, and that the edge pointer is not under the thumbstick or HUSS controls then.
3. That a one-off camera write persists under the default camera (check 2; fallback named).
4. Whether the trail's route goes through the plot's gap or over the fence (check 8).
5. Whether the boss column shows above the hub wall from each bag pad on a phone, and how the log in the gate mouth reads from the hub.
6. The trail fix itself is still unexecuted (`verification/tutorial-trail-fix.md`), and LOAD-1 has no run on record.
