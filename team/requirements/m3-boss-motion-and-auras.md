# M3-F: boss walk cycles, base-pad idles, auras and attack effects (feedback F2, F3, F4, F5)
Owner of the spec: animator-vfx (Feel pass). Written 2026-11-27. Research: `vault/roblox-docs/vfx-auras-particles.md`, `vault/observations/2026-11-27-boss-aura-research.md`. Quality pass: **Feel** (Function first, by the builders). Code only: no Studio was touched; every look below is `UNVERIFIED` until the main session has looked (section 8).

## Interface (agreed 2026-11-27, animator-vfx M3-F2-1; BossFx subscribes, the roam client calls). Do not rename without telling both.
Module: `StarterPlayerScripts/Controllers/BossMoves.lua` (client). Numbers: `Shared/Moves/Settings.lua`.
```
BossMoves.onMove                      -- signal. conn = BossMoves.onMove:Connect(function(boss: Model, moveName: string, phase: string) ... end); conn:Disconnect()
                                      -- Fired synchronously on the client (inside BossMoves's Heartbeat, or inside the play/loop call that starts a move).
                                      -- Listeners must be cheap and never yield (errors are pcalled and warned).
  moveName: one of Moves.NAMES: idle guard hitGood hitPerfect hitBig attack lastHeart gloat defeat halfIdle carryRock
            walk pad1 pad2 pad3 pad4 notice cheer enrageRoar
  phase:    "start"   a move begins (loops too). For attack and lastHeart "start" is the wind-up start
            "windup"  attack, lastHeart only: same instant as "start", fired right after it (wind-up 0.15 s, lastHeart 0.2 s)
            "impact"  at the move's impactAt (attack 0.21 s, lastHeart 0.26 s; hit moves at 0)
            "impact2" the second beat, when the move has impact2At (tailed, frog bop)
            "beat"    a slam or stomp authored inside a pad move (pad2: the squat's three landings, the tailed tail slam): BossFx may puff dust here
            "step"    walk only: a foot contact (loop time 0 and 0.5) while that boss is being animated
            "end"     the move finished, was cut, or was replaced. A cut fires "end" for the old move BEFORE "start" of the new one
BossMoves.strikeGroup(boss, moveName) -> string   -- the group that lands the blow: the move's `strike` field (Moves/sig/*), default "FistR". Look the Part up with boss:FindFirstChild(name, true)
BossMoves.walk(boss, speed, heading, opts?)       -- roam client, every roam tick (idempotent, cheap): speed studs/s (0 = stopped), heading = unit horizontal Vector3 the roam clock says.
                                                  -- The model is placed facing `heading` every frame by the roam client (as BossVisuals.place does); BossMoves adds a visual-only yaw
                                                  -- LAG on Body (it chases the heading at 270/200 deg/s) so the boss turns instead of snapping. opts.idle = base loop name when it stops ("idle" default, "halfIdle").
BossMoves.stopWalk(boss, opts?)                   -- soft stop: crossfade the walk into opts.idle (default "idle"); same as walk(boss, 0, heading) with no turn left
BossMoves.stop(boss)                              -- unchanged: hard cut of everything, exact rest pose (fight freeze, leaving, destroy)
BossMoves.loop(boss, name, { crossfade = true })  -- new option: the old base loop keeps sampling 1 -> 0 over 0.2 s while the new one goes 0 -> 1 (no pop)
BossMoves.play(boss, name, { onWindup = fn })     -- new option beside onImpact
BossMoves.setEnraged(boss, on)                    -- base loop speed x1.25 for the rest of the fight (enrage); false resets
BossMoves.cheer()                                 -- the income collect: placed bosses near the camera play `cheer` staggered; fires onMove(boss, "cheer", "start") so BossFx can emit the cash cubes
BossMoves.report() -> { animated, walkers, padExtras, quality, updates }   -- numbers for the cost check
```
Placed bosses (`BossMoves.loop(model, "halfIdle")`, as `Controllers/Base.lua` does) are registered automatically for the pad idle set, `notice` and `cheer`; nothing else to call. Pass `{ pad = false }` to stay out.
Test hooks: BossMoves honours BossFx's `HFB_FxShow` for `<creatureId>:walk|turn|pad1..pad4|notice|cheer` (it clears the attribute for those; BossFx ignores them) and `HFB_FxQuality` (0 counts as 1); it writes `HFB_MovesReport`.

## 0. The brief, and where it meets the pack
The manager (2026-11-27): F2 "they should have a walking animation as they walk around"; F3 "bosses on the pads of the base should have a bit more animation to make it more interesting"; F4 "big bosses should have effects when they attach [read: attack]. aura around them and stuff. research how other games do it"; F5 bosses roam their whole region. The feedback outranks the pack where they differ. It differs in two places and the spec keeps both pack rules otherwise:
- **Pack "Never": an aura below Legendary** (style guide section 8). "Big" is read as tier 4 to 6 (heights 8.3, 10.9, 14 for the six built; the three tiers the manager sees as the big ones). Standing aura stays tier 5 and 6 as the pack says (richer than the pack's 6/12 orbit cubes); tier 4 (Epic) gets the attack and charge effects but no standing aura. `Config.BossFx.AURA_MIN_TIER = 5` and `ATTACK_MIN_TIER = 4` are one number each, so the manager can move either. Question in `manager-todo.md` (Q-FX1), default as here.
- **Pack "no move that leaves the boss pad"**: F5 overrides it for walking only. Fight moves, signatures and the pad idles below stay on the spot. A shockwave never travels further than the pad ring radius (`min(0.7 H, RingRadius)`).
- Kept from the pack, section 7: hard-edged squares, LightEmission 0 on particles, no PointLight, no soft sprites, no Highlight, no Beam, no screen-space effect, nothing over the Huss button, no camera shake except the clean big huss and the win. Phone: 24 particles a hit, 60 for a celebration.
- Effects are keyed by the creature's **tier**, never by zone (F1 mixes tiers across zones).

## 1. Dependencies, build order, tasks
| Id | Task | Owner | Model | Depends | Evidence |
|---|---|---|---|---|---|
| M3-45 | Walk cycles for the four body types, turn-to-face, start/stop crossfade; `BossMoves` additions | animator-vfx | sonnet | the roam path (below) | `verification/m3-45-walk.md` |
| M3-46 | Pad idle set, notice and cheer reactions, range and concurrency limits | animator-vfx | sonnet | M3-45 (the crossfade) | `verification/m3-46-pad-idle.md` |
| M3-47 | `Controllers/BossFx.lua`: quality governor, emitter pool, standing aura (tiers 5, 6), footfall dust | scripter | sonnet | M3-45 | `verification/m3-47-aura.md` |
| M3-48 | Wind-up, impact, last heart, enrage, defeat effects | scripter | sonnet | M3-47 | `verification/m3-48-attack-fx.md` |
| M3-49 | The effect textures (section 6) drawn in code, uploaded after the manager's yes | scripter, main session | sonnet | none | `verification/m3-49-fx-textures.md` |
| M3-50 L | Cost measured on a phone-sized viewport in a busy scene; budget numbers tuned | performance-optimizer | opus | M3-47, M3-48 | `verification/m3-50-fx-cost.md` |
| M3-51 L | On-screen looks (section 8) | main session | n/a | M3-45 to M3-48 | `verification/m3-51-fx-looks.md` |
`BLOCKED: another task`: the roam path. F5 changes `Shared/Patrol` (ping-pong on a line) into a walk over the whole region. The animation needs only this from it, as a pure function of the server clock, nothing replicated per frame (the same rule `Patrol` follows today):
`Roam.state(seed, serverTime) -> { pos: Vector3, heading: Vector3 (unit, horizontal), moving: boolean, speed: number (studs/s, constant while moving), legStartAt: number }`
and these rules for whoever builds it: at each waypoint the boss **stops for at least 0.6 s** (so it can turn on the spot and a pause reads as a pause), the next waypoint is at least 8 studs away (no jitter), and `speed` is constant per leg. Today's `Config.Zones.PATROL` speed 4 is the reference used below.

## 2. Walk cycle (F2)
**Where it plays.** Client only; the server sends nothing new. `BossVisuals` already draws each boss's position from the clock; it asks `Roam.state` at 15 Hz (every frame for position as now) and, when `moving` changes, switches the base loop: `moving` -> `BossMoves.loop(m, "walk", { speed = 1 / T, phase = 0, blendIn = 0.2 })`; stopped -> `BossMoves.loop(m, "idle"/"halfIdle", { blendIn = 0.2 })`. Phase 0 at each leg start is a foot contact, so the cycle is in step with the ground from the first stride. A fight freezes the boss (`d.frozen`): walk stops, guard starts, as now. Bosses are Persistent models (arrive whole at join; `BossMoves` already waits for a whole model and replays the request): nothing here touches parts that may be missing. A player who joins mid-leg sees the walk start from phase 0; nobody sees anyone else's phase, so nothing is synced.

**No sliding.** One cycle is two steps. The boss covers `STRIDE_H x H` studs per cycle, so the cycle length is
`T = clamp(STRIDE_H x H / speed, 0.6, 2.0)` seconds and the loop (authored as 1.0 s) plays at speed `1 / T`.
| Body type | STRIDE_H | T at speed 4 for the built six |
|---|---|---|
| 1 biped | 0.55 | z4 (H 8.3) 1.14 s; z6 (H 14) 1.93 s |
| 2 squat | 0.45 (a hop each half) | z1 (H 4) 0.45, clamped to 0.6 (the hop is longer, the body is in the air so a longer hop hides it) |
| 3 tailed | 0.60 | z2 (H 5.3) 0.80 s; z5 (H 10.9) 1.63 s |
| 5 rearing swayer | 0.80 | z3 (H 6.8) 1.36 s |
Check (scripted, `studio/checks/BossWalk.lua`): for every creature `|speed x T - STRIDE_H x H| <= 0.3 x STRIDE_H x H` unless clamped, and the clamp is listed. Contact frames (lowest body point) are at loop times 0 and 0.5.

**Moves added** (`Moves.NAMES` gains them; every set has them, `Moves.check` validates; a boss without a group skips that group's keys, as now). Fractions of H, degrees, 1.0 s loop, `loop = true`, `suppressBase = true` is not used: walk replaces the base loop. `blendIn = 0.2`. Sine ease on every walk key.
- **biped `walk`**: Body p.y 0 at 0, +0.025 at 0.25, 0 at 0.5, +0.025 at 0.75, 0 at 1 (two bobs per cycle); Body r.x -3 (leans into the walk), r.z alternating +4 at 0.25 and -4 at 0.75 and r.y +5 / -5 in the same beat (waddle; choose the sign so the body leans over the planted side, check on screen); Head p.y -0.012 at the bob peaks, r.x +3 (head stays level); FistL r.x +26 at 0, -26 at 0.5, +26 at 1, FistR the opposite (arms swing from rest, which hangs), fists p.y +0.01 at the peaks. The biped meshes have no legs as separate groups: the body rocks. If the modeler gives later bosses `LegL`/`LegR` groups (optional, not for the six): r.x +28 / -28 opposite the arm on the same side. `Moves.GROUPS` gains `LegL`, `LegR` so those keys load.
- **squat `walk`** (hop-walk): per half cycle (0 to 0.5, repeated at 0.5): crouch on contact Body s {1.08, 0.9, 1.08} at 0.0; airborne Body p.y +0.07 and s {0.96, 1.05, 0.96} at 0.2 (Quad out); land with s {1.08, 0.9, 1.08} at 0.45 held to 0.5 (Quad in); Body r.x -6 at the apex; Head p.y -0.02 at the apex, 0.05 s late; fists swing +-12 opposite each other. (Squash stays inside 0.85 to 1.15, as the pack says.)
- **tailed `walk`**: authored as the guard pose plus an overlay (the guard's S-shaped tail stays under it, as `strike` does with `geo.guard`). Body p.y 0.02 two bobs per cycle, Body r.y +-6; Head r.x -6 (forward lean), p.y -0.01 at the peaks; fists +-18; TailA yaw (r.y) +-14 over the cycle against the body's yaw, TailB yaw +-22 lagging TailA by 0.12 of a cycle, TailA lifts +4 at each contact (a bounce). For the drake (`tailAxis = 3`) the sway is still about y; only the lift axis differs.
- **swayer `walk`** (slither): Body p.x +-0.02 over one cycle (an S curve), Body r.y +-8 following it, Body p.y 0.01 two bobs; Upper r.z +-7 lagging the body by 0.12, Upper r.x -4; Head r.y -+6 (counter); fists +-10.

**Turning to face.** Today the boss snaps to the new heading. New, client-side, visual only (position stays exactly the clock's): the drawn yaw chases the heading by `yaw += clamp(delta x 10, -rate x dt, rate x dt)`; `rate = 270 deg/s` for H <= 7, `200` above (a 180 turn takes about 0.7 to 0.9 s). While stopped and `|delta| > 25 deg` the walk loop plays at 0.6x in place (stepping round) and the Body rolls into the turn by `6 x clamp(delta / 90, -1, 1)` degrees; at `|delta| < 10` it eases to idle. This is why the roam path stops for 0.6 s at each waypoint.

**Footfall dust and sound.** Tier >= 4 only, within 50 studs, quality >= 2: `Emit(2)` grey cubes (`Effects.dust`, 0.3 studs, lifetime 0.4, speed 2, gravity -10) at the Body's feet at loop times 0 and 0.5; quality 1 (phone): every second contact. Sound (hand to the audio-specialist): a low thud per contact for tier >= 4 within 50 studs, volume falling off by distance, rate-limited to 3 a second across all bosses.

**Cost.** One base loop per boss, only within `WALK_RANGE = 150 / 120 / 100` studs (high / mid / phone) of the camera, nearest first, at most `WALK_MAX = 40 / 24 / 12` animated at once; the rest (and everything farther) slide in the rest pose, no animation. Update 30 Hz within 60 studs, 15 Hz beyond (pack: about 15 Hz is enough for stepped motion). This replaces `BossVisuals`' LOD_NEAR 200 for roaming bosses; placed bosses keep M3-40a's rules. No new connection: `BossMoves` already runs one Heartbeat for anything that plays.

**BossMoves additions** (animator-vfx, in `Controllers/BossMoves.lua` and `Moves/`): (1) `opts.crossfade`: when a base loop is replaced, the old one keeps sampling with weight 1 -> 0 over `blendIn` seconds, the new one 0 -> 1 (two layers for 0.2 s; no pop on start or stop). (2) Moves may carry `strike = "FistR"` (the group that lands the blow, default the signature's, else FistR), so the attack effects find it. (3) `opts.onWindup` beside `onImpact`, fired at the start of an attack's wind-up. (4) names `walk`, `pad1` to `pad4`, `notice`, `cheer`, `enrageRoar` added to `Moves.NAMES`; `cheer` is the set's `gloat`.

## 3. Bosses on the base pads (F3)
Placed bosses today play the half idle only. Added, for bosses within `PAD_RANGE = 100 / 80 / 60` studs of the camera and on screen (dot of camera look and direction to the boss > cos(0.6 x FOV)), at most `PAD_MAX = 12 / 8 / 4` playing an extra loop at once (nearest first); beyond that, the half idle as now, beyond 150 nothing (M3-40a).
- Rhythm: half idle for a random 2.5 to 6 s, then one of the four loops (a shuffled bag, never the same twice in a row), then half idle again. Each boss starts at a random phase so a row never moves together. Loops are overlays on the half idle (`BossMoves.play`), so there is no pop; each ends in rest.
- These are not fight moves (pack "never": no fight move on a placed boss) and carry no hit, no flash.
| Loop | Biped | Squat | Tailed | Swayer |
|---|---|---|---|---|
| `pad1` look around (2.4 s) | Head r.y 0, -35 at 0.5, hold to 1.0, +35 at 1.7, 0 at 2.4; Body r.y -8 / +8 with it | same, Body waddle r.z +-4 | same, tail sways +-15 yaw with it | same, Upper r.z follows +-6 |
| `pad2` flex or pound (about 2 s) | fists to the chin (r.x 60) at 0.2, two chest pounds (r.x 90 at 0.35 and 0.7, back to 60 between), Body s {1.04, 0.97, 1.04} on each, Head r.x -8; fists down by 2.0 (Back) | three stomps: Body p.y +0.04 then land s {1.1, 0.88, 1.1}, 0.5 s apart; `Emit(2)` dust per land (quality >= 2) | tail up (TailA +25 over guard) 0.6 s, hold 0.2, slam to -35 in 0.1 (Quad), Body p.y -0.03, `Emit(3)` dust at the slam, back by 2.0 | rears Upper r.x +20 over 0.5 s, holds 0.4, settles (Back); Upper s 1.04 at the top |
| `pad3` hop (1.4 s) | crouch 0.2 (s {1.06, 0.88, 1.06}, p.y -0.02); up to p.y +0.12 at 0.45 (Quad out), fists to 120; land at 0.7 (s {1.08, 0.9, 1.08}); settle to rest by 1.0 (Back) | big hop p.y +0.15, s {0.95, 1.08, 0.95} up, {1.1, 0.88, 1.1} land | p.y +0.1, TailB flick +40 then -20 | coil and spring: s {1.08, 0.9, 1.08} 0.3 s, Upper p.y +0.1 at 0.6, settle |
| `pad4` flourish (about 2 s) | with `Sig`: Sig r.y 0 to 360 over 1.2 s (Sine) and s 1.2 from 0.3 to 0.9, Body s 1.04 at 0.3; without: the set's `gloat` | with `Sig` (jaw, shell, cannon): three chomps or flicks, Sig r.x +-25 at 0.15 s steps, s 1.2 on the last; without: `gloat` | tail curl: TailA +30, TailB +60, hold 0.5, two wags +-20, down (`gloat` is the fallback when TailB is absent) | sway dance: Upper r.z +-14 three times over 2.4 s, Head +-10 against it |
**Reactions** (two, cheap, one at a time per boss): `notice`: when the local player is within 14 studs of a placed boss the boss turns its Head toward them (up to 70 deg yaw, 0.25 s), holds 1.2 s, looks back, with a 0.05 H hop; at most once per 20 s per boss and only for the nearest 3. `cheer`: when the player's cash is collected from the base (the income collect event the HUD already hears), the placed bosses within `PAD_RANGE` play `gloat` staggered by 0.08 s in order of distance, at most 6, with `Emit(4)` cash-green cubes (`Effects.cash`, 0.3 studs, rise 3 studs, lifetime 0.5) at the head (phone: 3). Neither fires while a fight, a carry or a loop-cap says no.
The pack's rim cube (a tier-colour cube thrown every second from a spot or pad rim for tier 5 and 6) stays, as one `Emit(1)` per second, only for the aura set (section 4).

## 4. Auras (F4): which bosses, how much, what it costs
**Who.** Rarity is the tier. Tier 1 to 3: none (the pack's 3 or 4 cubes on a strike, nothing else). Tier 4 Epic: attack effects only (section 5). Tier 5 Legendary and 6 Mythic: the standing aura. A fighting boss always has its place in the budget; then the nearest.
**Standing aura** (colours `Effects.tierFx[tier].main` and `.accent`; Star Golem overrides with its gold per the pack):
| Piece | Tier 5 | Tier 6 | How |
|---|---|---|---|
| Orbit cubes | 6 | 12 | Real Neon cube Parts in `workspace.FxClient` (client only), Anchored, CanCollide/CanQuery/CanTouch false, Massless, CastShadow false. Size `clamp(0.05 H, 0.35, 0.8)`, spin 90 deg/s, radius 0.5 H round the Body's pivot, height 0.55 H +- 0.12 H (each its own phase), period 6 s (tier 5) and 5 s (tier 6). Tier 6 also pulses transparency 0.15 -> 0 and size x1.2 on a 2.4 s Sine (the pack's "slow pulse"). Moved by one shared step, 30 Hz within 40 studs, 15 Hz beyond (phone 20 / 10) |
| Ground ring | rate 8/s, life 1.1 s | rate 12/s, life 1.1 s | one emitter on an invisible Anchored Part under the boss (`AuraPad`, Transparency 1, size 1.1 H x 0.2 x 1.1 H, follows the boss each step): Shape Disc, ShapeStyle Surface, EmissionDirection Top, Speed 0.6 (+-0.3), LockedToPart true, Size 0.35 held to 0.7 of life then 0, Color `main` -> `accent`, Transparency 0 -> 0.5 -> 1, LightEmission 0, ZOffset 0.3. Live about 9 and 13 |
| Rising sparks | none | rate 5/s, life 1.6 s | emitter on the same part, Shape Box, Speed `0.2 H` studs/s up, size 0.3 -> 0, color `accent`. Live about 8 |
| Pulse | none | every 3 s `Emit(10)` Disc outward, Speed `1.2 H`, life 0.45, size 0.35 -> 0 | phone `Emit(6)` |
Emitter rates stay far under the documented 100 particles/s mobile cap per emitter. Shape Disc on a BasePart parent is the docs' supported route; **the Disc ring orientation and Surface-only behaviour are UNVERIFIED** and checked first on screen (section 8); fallback is eight attachments round the ring each `Emit(1)` every 0.12 s.
**Enrage and attack states recolour it** (sections 5): ring and cubes switch to `Effects.enrage` for the rest of the fight.
**Budget and quality** (one controller, `BossFx`; numbers in `Config.BossFx`, tuned by M3-50):
| | Q3 high (desktop) | Q2 mid | Q1 phone | Q0 off |
|---|---|---|---|---|
| Aura bosses at full (cubes plus emitters) | 8 | 4 | 2 | 0 |
| Aura bosses "lite" (orbit cubes at half count, no emitters) | within range | within range | up to 4 | 0 |
| Max emitters on one boss | 5 | 4 | 3 | 0 |
| Live aura particles on screen (estimate = rate x life, summed) | 160 | 80 | 40 | 0 |
| Aura range (full) | 120 studs | 90 | 70 | none |
| Cubes updated at | 30 Hz near, 15 far | same | 20 near, 10 far | none |
| Hit and burst counts x | 1.0 | 0.75 | 0.5 | 0.25 (stars and ring only) |
Start level: Q1 if touch and no keyboard, else Q3. A frame-time governor moves it by one: average frame time above 1/40 s for 2 s steps down; below 1/55 s for 10 s steps up (never above the start level). Beyond the aura range, and while the boss is off screen (dot test as above), the boss's emitters are `Enabled = false` and its cubes are hidden (cubes fade over the last 10 studs); nothing runs for what nobody sees. No PointLight, Highlight, Beam or Trail anywhere. Everything is pooled: 16 attack-effect sets (section 5) are created once and reused, none made per hit; `Debris` and leaked connections are not used. Carried bosses (on a head) have no aura. Placed bosses on base pads keep the standing aura (tier 5, 6) inside the budget: 136 placed bosses never all glow, the nearest few do.

## 5. Attack, enrage, defeat (F4), tier >= 4
Hooks: the `attack` and `lastHeart` moves (impact at the move's `impactAt`, wind-up at its start, the striking group from `strike`), the fight's boss health (the `beat` event already carries `health` and `maxHealth`), and the defeat move. Tier 1 to 3 keep exactly the pack's 3 to 4 cubes in the striking part's colours. Counts below are desktop; multiply by the quality factor above (phone 0.5, rounded up). Totals respect the pack's phone limit of 24 a hit.
| Moment | Effect (all hard-edged squares, LightEmission 0, tier colours) | T4 | T5 | T6 |
|---|---|---|---|---|
| Wind-up (0 to 0.15 s; 0.2 on the last heart) | Charge-in: Sphere emitter on the striking group's mesh, ShapeInOut Inward, ShapeStyle Surface, size 0.3, life 0.15, `Emit(n)` at wind-up start | 4 | 6 | 8 |
| | Ground charge: the `AuraPad` Disc, ShapeInOut Inward, radius 0.6 H, life 0.2, `Emit(n)` | 6 | 8 | 10 |
| | Tier 6: the orbit cubes swell x1.5 for the wind-up then snap back (the golem's halo flash from the pack falls out of this) | | | yes |
| Impact (the impact frame; the heart breaks here) | the pack's strike cubes `Emit(4)` | 4 | 4 | 4 |
| | tier cubes: Sphere Outward from the striking mesh, speed 9 to 15, gravity -30, life 0.35 to 0.5, size 0.45 -> 0 | 6 | 10 | 14 |
| | shockwave: `AuraPad` Disc Outward, Speed `1.6 H`, life 0.4, size 0.35 -> 0, travel capped at `min(0.7 H, RingRadius)` | 10 | 14 | 18 |
| | dust: 3 grey cubes, rise 3, gravity -10 | 3 | 3 | 3 |
| | impact star: one 8-point flash-yellow star, size `0.1 H + 1` -> 0 in 0.08 s (needs the star texture; skipped without it) | 1 | 1 | 1 |
| Phone total (x0.5) at impact | | 15 | 19 | 23 |
| Last heart lost | the same, counts x1.5 capped at the phone limit 24, shockwave twice 0.15 s apart; tier 6 orbit cubes flash `accent` | | | |
| Enrage: boss health first at or below 30 percent (`ENRAGE_AT = 0.3`) | a 0.5 s overlay `enrageRoar` (Body s {0.95, 1.06, 0.95} then 1.04, Head r.x +20, biped fists to 80 and tremble p.x +-0.01 H at 20 Hz for 0.3 s, tailed tail up +30, swayer rears +20), the base loop speed x1.25 for the rest of the fight, one burst: shockwave `Emit(16)` plus tier cubes `Emit(10)` in `Effects.enrage` colours (phone x0.5); for tier >= 5 the standing ring and cubes recolour to `enrage` and the ring rate doubles. Tier 1 to 3: the roar pose only, no particles. Once per fight; it ends with the fight | | | |
| Defeat (the flop frame, 0.35 s in) | tier cubes `Emit(10 / 14 / 20)`, shockwave `Emit(12 / 16 / 20)`, stud confetti 60 (phone 30) in tier colour and white (pack celebration limit 60), and the standing orbit cubes fly off outward (12 studs/s, gravity, shrink in 0.4 s) then are destroyed: no extra particles for them. Camera: the pack's win shake only | | | |
Sound (list for the audio-specialist, event, mood, length): wind-up charge, a short rising whoosh, 0.15 s, per tier; impact thud, low, deeper per tier, 0.3 s; enrage roar, 0.5 s; defeat burst, 0.6 s; cash cheer chime, 0.3 s, quiet; footfall thud. No aura loop (it costs a sound per boss).

## 6. Textures: none required if the empty one works; otherwise two
- **Prefer none.** `ParticleEmitter.Texture = ""` is expected to draw a plain square; **UNVERIFIED**. Hook `HFB_FxTexture = "empty"` shows it on the review-line boss. If it draws nothing or the default soft sprite, use item 1.
- **Item 1 (needed then):** `fx_square`, a 64 x 64 solid white PNG, hard edges. One image; every emitter tints it with its colour.
- **Item 2 (optional):** `fx_star`, a 128 x 128 white 8-point star, hard edges, for the impact star. Without it the impact star is skipped.
Both are drawn in code with Python's standard library (no install), then uploaded by the main session to the group **only after the manager's yes** (listed in `manager-todo.md`, Q-FX2). No Higgsfield, no Creator Store.

## 7. Skin keys (both skins carry the same keys; `studio/CheckSkin.lua` fails on any difference)
`Skins/<id>/Effects.lua`, beside the existing `stars` and `cubeBurst`:
```
square = "rbxassetid://..." or ""   -- hard-edged white square (stub: "")
star = "rbxassetid://..." or ""     -- 8-point star (stub: "")
tierFx = { [1..6] = { main = Color3, accent = Color3 } }  -- main is the tier colour (Tokens.colors.tier); tier 6 accent a lighter pink/white
creatureFx = { z6_t6 = { main = Color3, accent = Color3 } } -- per-creature override (the golem's gold aura); empty table allowed
dust = Color3, cash = Color3, enrage = { main = Color3, accent = Color3 }
```
brickbrawl: colours from its Tokens (`tier`, `cashGreen`, `alarmOrange` for enrage main, a lighter flash for accent, a grey for dust); stub: greys and empty texture strings. **Outside the skin** (`Config.BossFx`, `Shared/Config/BossFx.lua`, numbers only): `AURA_MIN_TIER`, `ATTACK_MIN_TIER`, `ENRAGE_AT`, counts, rates, lifetimes, budgets per quality, ranges, `STRIDE_H`, turn rates. No colour or id in it.

## 8. Test hooks and the on-screen looks (all `UNVERIFIED` until the main session has looked)
Hooks (Workspace attributes through `TestHooks.get`, Studio only, listed in `Shared/TestHooks.lua` and `team/test-hooks.md`; the client controller clears each after use):
- `HFB_FxShow` = `<creatureId>:<what>` on the review-line boss of that creature; `what` is `walk`, `turn`, `aura`, `windup`, `impact`, `lastHeart`, `enrage`, `defeat`, `pad1` to `pad4`, `notice`, `cheer`.
- `HFB_FxQuality` = `0` to `3` pins the level and stops the governor (clears to release).
- `HFB_FxTexture` = `empty` or `square`: the texture test of section 6.
- `HFB_FxReport` is **written** by the client (live emitters, estimated live particles, aura bosses full and lite, level, animated walkers) as a string; the check reads it.
Scripted checks (`studio/checks/BossWalk.lua`, `BossFx.lua`): stride check (section 2); every walk and pad move passes `Moves.check` and ends at rest; both skins have the Effects keys; no hex literal or id outside `Skins/`; `Emit` counts per tier and quality match the tables above and never exceed 24 a hit (phone); pooled sets are all returned after each effect (no leaked Parts or emitters after 20 plays); the budget caps hold with 20 aura bosses spawned.
On-screen list for the main session (device sizes: desktop, tablet and phone emulator; save screenshots to `verification/m3-51-fx-looks/`):
1. Each of the six walking beside a ground marker: 3 cycles, no visible sliding; turn at a waypoint; start and stop with no pop.
2. Disc ring and orbit cubes of z5_t5 and z6_t6 seen from the fight camera angle and from 60 studs; the Disc orientation and the empty-texture test.
3. Wind-up, impact, last heart, enrage, defeat of z4, z5 and z6 from the fight camera: reads in 0.45 s, nothing over the Huss button, the ring unobstructed.
4. A base with 24 placed bosses: pad idles, notice, cheer; no two rows in step.
5. Busy scene on the phone emulator (`HFB_FxQuality` 1): 8 aura bosses, 12 walkers, a fight; read `HFB_FxReport`, check frame time.
Playtest questions for the manager: Is the aura big enough on tier 5 and 6, and should tier 4 have one (Q-FX1)? Does the walk look like walking or like a waddle? Is the pad idle too busy once there are many bosses? Is the charge-in before an attack clear at a glance?
