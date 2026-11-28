# M3 Feel layer (F11): event -> feedback

Owner: animator-vfx (`animator-feel`), 2026-11-28. Source: the manager's F11 note (`decisions.md`, "The manager's note on
feedback", 2026-11-28): "on the huss and stuff like that etc, I want more feedback. like screen shakes, stuff like that.
getting hit stuff like that. more feedback in general." Sound for every row is M4's (audio-specialist), through the
`Feel.onEvent` hook below.

Code: `src/StarterPlayer/StarterPlayerScripts/Controllers/Feel.lua` (new), numbers `src/ReplicatedStorage/Shared/Config/Feel.lua`
(new, auto-loaded by `Config/init.lua`, no edit there), colours `Skins/<skin>/Effects.lua` row `feel` (both skins; the file
had been untouched for 1 h 50 min, so the other animator had released it). Check: `studio/checks/Feel.lua`.
Started by Main's existing M2-01 `AUTO_START` seam: **Main.client.lua needed no edit** (no line added).

## What the pack said and what F11 changes (said once, plainly)
The approved style guide (section 7 and "What never happens" in section 5) caps camera shake at 0.3 studs for 0.15 s,
only on a clean big huss and on beating a boss, and rules out slow motion, hit pause, freeze frames, camera zoom and
screen-wide flashes. F11 is newer and asks for more shake and for being-hit feedback, so the shake limits move (numbers
below). Three things on the orchestrator's list go past F11's own words and against the guide's "never" list: **hit stop,
the defeat slow-mo beat and the defeat camera pull**. They are built, short, local to the player's own avatar and camera,
and each is one Config line to switch off (`EVENTS.<row>.hitStop`, `.slowmo`, `.punch`). The question is in
`manager-todo.md` for the playtest. What still holds from the guide: nothing covers the Huss button or the hold bar
(the edge overlay draws under the HUD), no soft glows (the edge bands are hard steps), particles are squares within
24 a hit / 60 a celebration, the boss's own hit flash and knock-back stay BossMoves' (not doubled here).

## Scale: shake stays special
Camera motion (trauma shake, kick, punch) on five things only: a three, being hit (and the last heart), a hazard knock,
a boss defeated, a boss placed (a light thud). Wind-up and zone entry get a slow lean, not a shake. Everything else
answers with UI motion, particles and haptics.

Shake model: events add trauma (0..1, capped 1); shake = trauma^2; offsets are smooth noise at 16 Hz: up to 0.55 studs
(x, y), 1.4 deg roll, 0.9 deg pitch/yaw at trauma 1; trauma falls 1.8 a second. A directional kick (being hit) pushes
the view away from the boss, decaying exp(-9 t) with an 11 Hz wobble, capped 0.6 studs. Punches are one-shot sine bumps
(exactly 0 after their length), summed and capped 0.8 studs / 3 deg.

| Event (source) | Sees (camera / screen / world) | Feels | Peak shake (studs, approx) |
|---|---|---|---|
| **hussThree**: a perfect release (`Hold` released, grade three) | camera punch in 0.28 studs, pitch -0.7 deg, 0.12 s; trauma 0.42; the hold bar's outline flashes flash-yellow 0.1 s (outline only, the perfect zone is never covered); both gloves pop to 1.2 for 0.09 s; existing: PERFECT float, button flash, star | 0.55 / 70 ms | 0.10 + punch |
| **hussNear**: a near miss (grade two) | punch 0.1 studs 0.09 s; one glove pops 1.12 | 0.3 / 40 ms | punch only |
| **hussTap**: a tap or a far release (grade one) | one glove pops 1.08 | 0.15 / 30 ms | none |
| hussOver: the bar ran out | (existing: bar flashes at the top) | 0.1 / 30 ms | none |
| **bagHit**: each landed beat on the own bag (`BurstClock` beat, bag) | the bag tilts away from the avatar 3 / 5 deg (beat 1 / 2) and squashes to 0.96 / 0.94 tall, 0.14 s; 2 / 3 grey dust squares at the contact; existing: Power "+N" flies to the Power tile, the tile bumps | 0.12 / 25 ms | none |
| **bagHitBig**: beat 3 of a three on the bag | tilt 9 deg, squash 0.9, 4 dust; trauma 0.12 | 0.35 / 50 ms | 0.01 |
| **bossHit**: each punch that lands (`Fight.Beat`) | damage number "-N" over the boss (BillboardGui sized in studs, H x 0.22, rises 0.25 H in 0.55 s, pops 1.35 -> 1 in 0.08 s), in the boss's rarity colour; existing: BossMoves hit flash, squash, knock-back slide | 0.2 / 30 ms | none |
| **bossHitPerfect**: beat 3 of a three in a fight | hit stop 60 ms (own avatar's tracks only); punch 0.18 studs; the number is a crit: flash-yellow, 1.4x size | 0.5 / 60 ms | punch only |
| **bossWindup**: the fight boss winds up `attack` / `lastHeart` (`BossMoves.onMove` windup) | orange screen-edge warning (outer band 32 percent, 0.3 s); the camera leans: roll 0.9 deg, back 0.12 studs over 0.3 s | none | none |
| **playerHit**: a heart lost (`Fight.Heart`, played on the attack's impact frame; fallback 0.21 s) | red edge pulse (55 percent, 0.32 s); strong directional kick 0.42 studs away from the boss; trauma 0.62; desaturate to -0.55 and back over 0.28 s; the lost heart pops to 1.4 and throws 4 red square shards; the fight plate shakes 4 px | 0.9 / 160 ms | about 0.4 |
| **heartbeat**: one heart left | red edge lub-dub, 28 percent, every 0.85 s (2.4 thumps a second, under 3) until the fight ends or the heart goes | none | none |
| **lastHeart**: the last heart (`Fight.Heart` last) | red edge 70 percent 0.4 s; kick 0.55; trauma 0.8; desaturate; shards; the heartbeat stops | 1.0 / 250 ms | about 0.5 |
| **hazardHit**: a hazard knocks the carried boss off (`Carry.State` carrying -> dropped) | red edge 45 percent; kick 0.35; trauma 0.5 | 0.7 / 120 ms | about 0.3 |
| **bossDefeated** (`Fight.State` win) | hit stop 0.12 s then the own avatar at 0.35 speed for 0.3 s (the "slow-mo beat", local tracks only); camera pulls back 0.6 studs and up 0.25 over 0.55 s; trauma 0.7; 48 confetti squares in the tier colour and white at the boss; the boss card (creature name and tier word on the tier colour, Back Out to 1.12 in 0.12 s, held, out 0.15 s, 1.3 s in all, centred at 22 percent of the screen height, clear of the button and the bar: measured on the phone) | 0.8 / 220 ms | 0.27 + pull |
| **carryPickup** (`Carry.State` -> carrying) | camera dips 0.12 studs 0.12 s; 4 dust at the feet; existing: the boss hops onto the head | 0.35 / 50 ms | punch only |
| **bossPlaced** (`Base.Result` place ok) | thud: trauma 0.28; 6 dust and 14 cash-green and white squares at the spot | 0.5 / 80 ms | 0.04 |
| **incomeCollect** (`Base.Collected`) | 8 cash squares at the avatar; existing: "+$N" flies to cash, pads cheer | 0.2 / 30 ms | none |
| **upgradeBought** (`Upgrades.Result` ok, `Bag.Result` buyStrength / buySpeed ok) | 24 confetti at the avatar; existing: the row and effect pop | 0.3 / 40 ms | none |
| **petEquipped** (`Pets.Result` ok) | 16 confetti (pet card colour and white) | 0.25 / 40 ms | none |
| **zoneEntered** (the avatar crosses a zone gate; polled 2 a second) | white edge 18 percent 0.45 s; the camera eases back 0.2 studs over 0.45 s | none | none |
| **refusal** (`Base`, `Boss`, `Pets`, `Rebirth` Result and `Shop.SpinResult` with ok = false) | the button last pressed (within 1.5 s) shakes 6 px twice (style guide's disabled tap); Upgrades already shakes its own rows and is not doubled | 0.25 / 60 ms | none |

Haptics: gamepad through `HapticService` (Large motor, where `IsMotorSupported`; the service is marked deprecated in the
current reference but still the documented gamepad route), phones through a `HapticEffect` per type (`GameplayCollision`,
`GameplayExplosion`, `UIClick`, `UINotification`; an unknown type falls back to `GameplayExplosion`), all pcall'd; at
most one every 50 ms. Neither can be felt in Studio: `UNVERIFIED` until a phone and a pad try it.

## Hit stop and slow-mo: what they touch
Only the local player's own `AnimationTrack`s (held at 0 or 0.35 speed, then given back the speed they had) and the Feel
layer's own clock (pops, shards, the card and the shake phase hold too). Never `os.clock`, `GetServerTimeNow`,
`BurstClock`, `Hold`, the hold bar (its fill reads the server clock; measured in the check), another player's character
or a boss (BossMoves owns its tweens; a boss hit stop would need a time-scale seam in BossMoves, listed as a follow-up).
Requests inside 0.25 s of the last are dropped (no stutter on a combo); a request is capped at 0.16 s.

## Screen overlays (exempt from the stud-tile rule)
The edge pulse, heartbeat and warning are a full-screen UI effect, not a panel or plate, so the stud-tile rule for
panels does not apply (style guide 6 "Scaling" is about panels). They are four edge frames, each 18 percent of the short
side deep, in three hard steps (outer 100, 67, 33 percent of the pulse's strength: no soft glow), in their own
ScreenGui `HFB_Feel` at DisplayOrder 0 under the HUD (1): the Huss button, the hold bar and its perfect zone always draw
on top. The middle of the screen is never tinted. Shards and the boss card sit in `HFB_FeelTop` (DisplayOrder 5), only
near the fight plate's hearts and at 22 percent height. Desaturate is a client `ColorCorrectionEffect` in Lighting,
enabled only while it runs.

**Photosensitivity:** at most one overlay onset per 0.34 s (under 3 a second); a hit inside that merges into the running
pulse instead of flashing again. The heartbeat's two thumps per 0.85 s are 2.4 a second.

## Settings: "Screen shake" and "Reduced motion"
- `Feel.setOptions{ shake = bool?, reducedMotion = bool? }`; `Feel.options()`. Defaults: shake on; reduced motion = the
  player's Roblox setting (`GuiService.ReducedMotionEnabled`, read once at start) until the game's own setting arrives.
- Screen shake off: no trauma shake, kick or punch (the camera is never written). Edges, haptics, pops stay.
- Reduced motion on: everything Screen shake off cuts, plus no hit stop, no slow-mo, no desaturate, edge pulses at 35
  percent and the heartbeat steady (no pulsing).
- **Save keys (server, not built here):** `settings.shake` (boolean, default true) and `settings.reducedMotion`
  (boolean, default false) in the profile's `settings` table, accepted by `Profile.Settings` next to `music` and
  `effects`, and sent in `Profile.Changed.settings`. Feel already reads them from `Profile.Changed` when they appear.
  Owner: scripter / data-engineer (Schema, `Profile.Settings` validation: booleans only).
- **The rows to add (gui-designer, `Ui/Settings.lua`):** `Ui/Settings.lua` builds two slider rows by hand and has no
  options table to append to, so it was not edited. Add two toggle rows under Effects, same row plate as the sliders
  (`Kit.Plate`, white, `wellOutlinePx`, height `max(66, touchMin + 12)`): icon key `effects` (stand-in until an icon),
  label `N.ui.settings.shake` "Screen shake" and `N.ui.settings.reducedMotion` "Reduced motion" (new Names keys, both
  skins), a right-aligned on/off `Kit.Button` (min touch size) showing `N.ui.on` / `N.ui.off`. On press: flip, call
  `Feel.setOptions` at once (require `Controllers/Feel`), and send with the next `Profile.Settings` flush as
  `{ music, effects, shake, reducedMotion }`. Gamepad: the rows join the panel's selection order.

## Budget
All pooled, made once at start: 10 damage-number BillboardGuis, 16 shards, one card, 3 particle emitter parts (dust,
cubes, confetti; `Emit` only, Rate 0, square texture from `Skin.Effects.square`), 6 punch slots, one ColorCorrection,
4 edge frames. No instance or table per frame; the frame step writes properties only. Particle counts halve at BossFx
quality 1 (phone) and stop at 0. The camera is written only while an offset is live; at rest Feel writes nothing.

## Camera ownership
Feel never owns the camera. RenderStep `Camera - 1` (`HFB_FeelUndo`): if the camera still holds Feel's last write, put
the owner's CFrame back (so the default camera, which reads its look vector from the camera, never builds on the
shake). `Camera + 1` (`HFB_Feel`): write owner x offset. The fight camera (Scriptable, set once by `Controllers/Fight`)
and the default camera both work this way.

## For M4 (audio-specialist)
`Feel.onEvent(fn(name, info))` fires after every row above; or give `Controllers/Audio` a `feel(name, info)` function and
Feel calls it. Sound per row: the event names above are the sound map's keys.

## Follow-ups (not built here, owners named)
- BossMoves time-scale seam for a boss-side hit stop (animator on BossMoves/BossFx, after their fix).
- Settings rows and save keys (gui-designer; scripter/data-engineer), as above.
- A squash on the placed boss's landing belongs to BossMoves (`place`); Feel adds the thud, dust and coins only.
