# M3-08b: walk speed and everything tied to it

Owner: game-designer (2026-11-26). Paper only: the scripter applies the numbers (Config only, plus the one spawn
setting in section 4). Status: numbers set as `TEAM CALL`s; two questions to the manager (Q9, Q10), each with a
PROVISIONAL default that the build uses until answered.

**The manager's words (2026-11-26, spec):** "it will take user really long to grab stuff since map is so big. maybe
we need to increase walk speed." Direction logged in `team/decisions.md` ("the manager's note during M3"): walk speed
goes up, everything tied to it scales so the rules still hold, the map geometry stays as approved.

Not in this task: map geometry changes, new movement abilities, monetization changes.

## 1. The recommendation: walk 24 studs a second (1.5x)

Every speed keeps its ratio to the walk, so every rule that is written as a ratio holds unchanged:

| Value | Today | New | Ratio kept | Config key |
|---|---|---|---|---|
| Walk | 16 | **24** | 1 | `Carry.WALK`, `Steal.WALK` (must be equal) |
| Carry | 12 | **18** | 0.75 | `Carry.CARRY` |
| Fast Carry (pass) | 16 | **24** (= full run speed, as the pass card says) | 1 | `Carry.FAST_CARRY` |
| Owner's chase | 20 | **30** | 1.25 | `Steal.CHASE_SPEED` |

Why 24 and not the others:

| Walk (carry / Fast / chase) | Zone 1 trip by plot (Fast Carry) | Zone 6 trip | What it does |
|---|---|---|---|
| 16 (12 / 16 / 20), today | 32 to 37 s (28 to 33) | 120 to 125 s | The manager's complaint |
| 20 (15 / 20 / 25) | 27 to 31 s (24 to 27) | 97 to 101 s | 17% off. Probably still "really long"; zone 3 trip 55 to 59 s, still just inside one shield |
| **24 (18 / 24 / 30)** | **23 to 27 s (21 to 24)** | **82 to 85 s** | **31% off every trip.** Carry 18 outruns the Tumble Cactus (14), so a carrier is no longer caught from behind by a hazard they cannot see. The owner still wins at home (section 3) |
| 28 (21 / 28 / 35) | 21 to 24 s (18 to 21) | 71 to 74 s | 41% off, but "owner at home always wins" breaks: with a 0.75 s reaction to the alert the worst-case catch radius falls to 64 studs against a 57 to 70 stud run. Movement at 28+ is also harder to steer on a phone thumbstick in a 36-wide lane |

## 2. Trip times before and after (geometry from `pack/base-layout/base-layout.md` section 5; each zone 120 long, fixed pad 40 in; fight 5.4 s)

**The layout's M3 exit check (replace the ranges in m3 checks with these):**

| Leg, by plot (1 and 8 / 4 and 5 / 2 and 7 / 3 and 6) | At 16 | At 24 |
|---|---|---|
| Bag to the gate (139 / 156 / 171 / 176 studs) | 8.7 to 11.0 s | **5.8 to 7.3 s** |
| Bag to zone 1's fixed pad ring (183 / 200 / 214 / 220) | 11.4 to 13.7 s | **7.6 to 9.2 s** |
| Carry it home | 15.2 to 18.3 s | **10.2 to 12.2 s** |
| Carry it home with Fast Carry | 11.4 to 13.7 s | **7.6 to 9.2 s** |
| Spawn to bag pad edge (5) / bag pad to entrance (16) | 0.3 / 1.0 s | 0.2 / 0.7 s |

Tolerance as the layout's: the builder's measured times within about 5% of these.

**The brief's run times (system 5):** zone 1's fixed pad "about 3 s past the zone 1 gate" becomes **about 2 s**
(1.7); zone 6's "about 40 s" becomes **about 27 s** (26.7).

**Whole trips (run, fight, carry home), by plot:**

| Zone | At 16 (Fast Carry) | At 24 (Fast Carry) | Against one 60 s shield, at 24 |
|---|---|---|---|
| 1 | 32 to 37 s (28 to 33) | 23 to 27 s (21 to 24) | fits |
| 2 | 50 to 55 s (43 to 48) | 35 to 38 s (31 to 34) | fits |
| 3 | 67 to 72 s (58 to 63) | 47 to 50 s (41 to 44) | **now fits** (was longer than a shield): see Q10 |
| 4 | 85 to 90 s (73 to 78) | 58 to 62 s (51 to 54) | at the edge |
| 5 | 102 to 107 s (88 to 93) | 70 to 73 s (61 to 64) | longer; fits Long Lock's 90 |
| 6 | 120 to 125 s (103 to 108) | 82 to 85 s (71 to 74) | longer; fits Long Lock's 90 |

**First session (m2-first-session-funnel targets):** fight starts about 0:29 becomes **about 0:25**; first boss
beaten about 0:35 becomes **about 0:31**; first boss placed about 0:52 (0:50 to 0:55 by plot) becomes **about 0:43
(0:41 to 0:45)**. Later rows move about 9 s earlier; the first upgrade (1:27 on paper) about 1:18. Earlier first
reward, nothing skipped: the funnel order and events are unchanged. The economy milestones move earlier by
roughly the trip time saved (more trips a minute); re-run `Curves` and the CoreLoop/first-session checks and report the
measured times. Q4 (cash already runs ahead of the brief) gets a little more so: noted, not acted on.

## 3. Stealing stays fair

- **Catch geometry is unchanged.** The owner's catch radius around the thief's door is chase x carry time + 8 =
  (chase / carry) x carry distance + 8. The ratios are kept, so every row of base-layout section 5's steal table keeps
  its stud numbers (corner neighbour, spot 1: 117 studs, 90 against Fast Carry), and the plain-words reading in brief
  system 10 (home or yard: catches every steal; gate: deep spots only; zone 1: one case; zone 2 on: the shield) holds.
- **What does change: fixed seconds weigh more.** A human's reaction to the alert and network delay are seconds, and
  every second now costs 30 studs instead of 20. Worst case (corner neighbour, front spot, Fast Carry, owner at their
  bag 57 to 70 studs away): with a 0.5 s reaction the radius is 76 (was 80): still a catch. With 0.75 s it is 68 (was
  76): the far end of the bag pad misses by about 2 studs. The brief already names this pair as the playtest question;
  the brief's first lever (the corner gap) stays first.
- **Steal hold stays 2.0 s, Quick Hands 1.0 s** (seconds, `TEAM CALL` M3-08b-2). The hold is an exposure window in
  time; a whole steal is now shorter, so Quick Hands' 1 s is a bigger share of it (corner front-spot steal: 2.0 + 3.7 s
  becomes 1.0 + 3.7 s). Still meaningful; slightly stronger.
- **Iron Grip unchanged** (stagger 0.5 s at half speed, second punch within 10 s, punches 0.8 s apart). Its cost to the
  owner is about 0.8 s of extra chase, now a bigger share of a shorter carry: still meaningful, slightly stronger.
- **Fast Carry still worth buying:** it still takes a quarter off every carry (zone 1: 10.2 to 7.6 s; zone 6 carry
  home 43.5 to 32.6 s), the same share as today, and a Fast Carry thief is still caught by a chasing owner (30 > 24).
- **Minimum travel:** `Steal.TRAVEL_FACTOR` stays 0.8; the formula divides by `Carry.speed`, so it scales by itself.
- **Safe time stays 60 s** (`TEAM CALL` M3-08b-3): it is a cooling-off time after a steal, not a distance; faster
  movement does not change what it protects.
- **Ranges in studs stay:** hold 6 (+1 slack, 10 high), punch 8 (6 high), punch radius 150, shield break 15, stun 1.5 s.

## 4. Server checks and the one spawn setting (for the scripter)

- **Movement checks need no new constants:** step = speed x dt x 2 + 4, window = speed x 1.25 + 2 over 1 s, for the
  carry (`Carry.*`) and the chase (`Steal.CHASE_*`), all read the speed. New effective window limits: carry 24.5
  studs/s, Fast Carry 32, chase 39.5. At 60 Hz a step allows about 4.6 / 4.8 / 5.0 studs.
- **Nothing in `src/` sets the starting walk speed today**: players walk at `StarterPlayer.CharacterWalkSpeed`, Roblox's
  16. Set every character's `Humanoid.WalkSpeed = Config.Carry.WALK` on spawn on the server (or set the StarterPlayer
  property in the place to the same number). It must equal `Steal.WALK` and `Carry.WALK`: `Systems/Steal.lua` starts
  and ends the chase and ends the stun by comparing `WalkSpeed == Steal.WALK`, and `Systems/Carry.lua` restores
  `Carry.WALK` after a carry by equality. Better: `Steal.WALK = Carry.WALK` in Config so they cannot drift.
- `Plots.lua` seam `_walk` reads `Steal.WALK`, `Fight` freeze restores the saved walk, the carried boss's sway reads
  `speed / Carry.CARRY`: all follow.
- **Hazard hit tolerance 1.0 becomes 1.5 studs** (`Hazards.HAZARD_TOLERANCE`, `TEAM CALL` M3-08b-4). The server judges
  a carrier where it last heard of them; at 18 studs/s, 80 ms of delay is 1.4 studs (0.96 at 12). Scaling the slack
  with carry speed (x 1.5) keeps hits as fair as today, always in the player's favour.
- Tests that assert the old literals (16, 12, 20, e.g. m2-11 Hazards b/c "WalkSpeed 16", the Steal and Shield
  checks, the M2 gate rows S18, S24, S27) take the new numbers from Config, not literals.

## 5. Hazards, fight, camera

- **Hazard timings unchanged** (`TEAM CALL` M3-08b-5). Positions are a pure function of the clock, so the "way through"
  rule (`Hazards.MIN_WAY` 3 studs clear at every moment, every slice) is about the hazard alone and still holds. The
  warning stays 0.6 s ahead (`WARN_S`): it is a reaction time, so it means the same at any speed (at carry 18 it covers
  10.8 studs of the 25-stud hazard run, was 7.2).
- **Hazards get a little easier:** a carrier spends about 1.4 s in the 25-stud hazard run instead of 2.1, and carry
  18 is faster than the cactus (14), so cacti behind a carrier no longer catch up. A jump goes about 9 studs forward
  instead of 6 (same height: nothing new can be cleared by height). The playtest says whether hazards still bite; the
  lever, if not, is each hazard's speed (log `cross_s`, cactus `speed`, ice `speed`, meteor `lap_s`), not the warning.
- Drop push 6 studs, grab time 5 s, walk-in grab 3 studs, small push 2 studs / 1 s: unchanged (distances and reaction
  times, none tied to walk speed).
- **Fight spot and fight camera: no change.** The player is frozen in a fight; the walk-in ring test (slack 1.5, retry
  0.25 s) still works at 24 (6 studs in a retry). Patrol bosses walk 4 studs/s: unchanged. Default camera and field
  of view: unchanged (`TEAM CALL` M3-08b-6).
- **Feel pass, for the animator-vfx and audio-specialist:** check the avatar's run animation and footstep cadence at
  24 (and the carry walk at 18): no foot sliding, steps not machine-gunning.

## 6. Does faster walking alone fix "map is so big"?

Partly. It takes about a third off every trip, which answers the manager's words. But in zones 1 and 2 most of the
run is still the hub: bag to gate is 139 to 176 studs, against 40 studs from the zone 1 gate to Chomp Frog's pad. At
24 a zone 1 trip is still 23 to 27 s, and 12 to 15 s of it is crossing the hub there and back. Shorter distances
would help more than more speed past 24 (which starts to cost fairness and phone control): for example a hub
crossing about half as long would bring a zone 1 trip to about 16 to 19 s. The map geometry is approved, so this is
**Q9 for the manager**, not a change.

## 7. Questions added to `team/manager-todo.md`

- **Q9** shorter hub crossing? Default (PROVISIONAL): keep the approved layout; walk 24 only.
- **Q10** shield seconds now that zone 3 fits in one shield? Default (PROVISIONAL): keep 60 / 90 / 60 / 60 (what the
  shop sells stays as written).

## 8. What only a playtest can settle

1. Does 24 feel quick, or still long? (the manager's point)
2. Can you steer through the throat and onto a 12-wide pad on a phone at 24 without overshooting?
3. Do the hazards still feel like a threat at carry 18?
4. Corner neighbour, front spot, Fast Carry thief, owner at their bag: does the owner still catch it?
5. Does the avatar's run look right at 24?

## Patterns applied

None new from `vault/patterns/`: this is a ratio rescale of the approved numbers. The first-session timing follows the
game-designer playbook entry "Map the first session as a funnel" (the events stay; only the times move).
