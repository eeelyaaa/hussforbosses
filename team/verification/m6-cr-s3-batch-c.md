# M6-CR-S3: creature batch C in the game (animator-vfx, 2026-11-30)

Studio lock `animator-m6crs3` held for every MCP call (acquired, renewed nine times, released). Every play session ran with `HFB_SaveOff = true` and
`HFB_AgentGuard` armed (1765-1787 s left); the manager's profile was never loaded. End state: Workspace attributes `HussForBosses` only; the MovesM6Real probe
(LocalScript, RemoteEvent, listener), the staged `HFB_FBRun` / `HFB_M3Run` modules and the `SetupBossesLog` attribute removed; `Workspace.ReviewLine` rebuilt with 38
creatures; `ServerStorage.BossStandIns` empty (0 stand-ins). **Place NOT saved. Nothing committed.** `tools/sync_group_data.py` not run.

## Per creature
Every creature resolves the full list (the 19 names + windup / strike / strikeLast / unwind). Impact 0.21 s, second beat 0.33 s. "Sum" = the lowest corner of the
fight overlays ADDED to the guard (16 phases x 31 samples, edit mode; CRS3-1).

| Creature | Body type (set) | Signature and personality (file) | MovesM6 E6, any move alone | Sum on the guard | Real play (MovesM6Real) |
|---|---|---|---|---|---|
| Cinder Newt z5_t1 | 3 tailed (scorpion's guard) | THE FUSE: ember row lit neck to tip every 2 s, 0.1 s apart, fast (0.03 s) on the wind-up, whole row flashes twice in the gloat (BossFx); tail coils back +20/+30, the paddle flicks over to the chest + 6 ember cubes, FistR jab; idle "cocky look" (chin up 10, roll 8, one paddle swish) twice a loop; tail flung UP on the big hit (`sig/z5_t1`) | -0.0053 H | -0.0034 H | 5/5; lowest 0.000..0.120 studs |
| Ash Bat z5_t2 | 6 flyer, ears trail on the HEAD | THE NOD-OFF: head droops 15 over 0.4 s, snaps up in 0.06 s, ears flick (idle once a loop; pad4 the long one, sinking and jolting awake); swoop, wings wrap 70, fangs (Head) at the chest, FistR jab; gloat: wings spread, sleepy nod, ears flick twice (`sig/z5_t2`) | -0.0053 H; hover 0.100-0.130 H | -0.0055 H | 5/5; hover 0.530..0.689 studs |
| Coal Boar z5_t3 | 4 charger (ram's rig), mane trails | THE SNORT: 3.0 s guard, a paw + head jerk + mane bristle 1.15 every 1.5 s, 3 ash cubes from the snout (BossFx); snort, head drops 25, rush 0.25 H, head tosses 35 (tusks up through the chest), hoof punch; gloat: two snorts, two tosses (`sig/z5_t3`) | -0.0014 H; feet E1/E2/E2b PASS | -0.0016 H | 5/5; -0.027..0.309 |
| Molten Gorilla z5_t4 | 1 biped (Frost Byte's) | THE VOLCANO CREST: an ash cube from the crater every 2 s, ERUPTS (4 ember cubes up) at the slam's impact and in the gloat (BossFx); arms 200 overhead, both fists hammer down to the pad, squash 0.88, lava/ash cubes, FistR uppercut; heavier walk (0.95 squash per contact, arms +-18); gloat: two chest thumps (`sig/z5_t4`) | -0.0002 H | -0.0002 H | 5/5; -0.000..0.248 |
| Magma Hydra z5_t6 | 5 swayer; outer heads = FistL/FistR on Upper | THE BICKER: outer heads turn 25 in and snap at each other twice, the chief pitches 12 down, they snap out (idle twice a loop; pad2 three snaps and a head shake); guard weave lagging 0.12; roar, gold head strikes, orange 0.12 s later (pop 1.1); gloat: three heads up roaring, crest shaking (`sig/z5_t6`) | -0.0002 H | -0.0000 H | 5/5; 0.000..0.415 |
| Moon Mite z6_t1 | 2 squat; antennae on the head's hinge | THE SQUINT (head tip 9 + dome squash, CRS3-2) every 2.5 s in the idle and on the wind-up; beetle walk, antennae whipping +-15; rock back, hop, the dome lands at the chest, FistR jab; gloat: antennae spin 720 in 45-degree steps, happy hop (`sig/z6_t1`) | -0.0004 H | -0.0001 H | 5/5; -0.068..0.119 (limit -0.08) |
| Orbit Jelly z6_t2 | 7 floater (CR-S2's) | THE RING: 15-degree instant ticks about its tilted axis in every loop (CRS3-3), 12 fast ticks in the signature; the lash with both fists; gloat: bell spins 360 in 45 steps (`floater.lua` ring, `sig/z6_t2`) | -0.0000 H; float 0.075-0.095 H | -0.0000 H | 5/5; float 0.363..0.536 studs |
| Comet Hound z6_t3 | 3 tailed (scorpion's guard) | THE WAG: TailA +-10 at 4 Hz, stepped, in the guard; pounce, tail streaming back, FistR swipes across (yaw 40, pitch -30, pop 1.2) + 4 star cubes, FistL jab; gloat: sits back, fast wag, head tilt 10; tail flung UP on the big hit (`sig/z6_t3`) | -0.0016 H | -0.0013 H | 5/5; 0.000..0.204 |
| Nebula Ray z6_t4 | 5 swayer; outer wings = FistL/FistR on Upper | THE SPRING: coil squash 0.92 / stretch 1.06 twice a second under the sway, wings rippling a quarter cycle late; rear 20, wings back, coil 0.85, springs 1.1, both wing fists clap (yaw 70, pop 1.2), smaller clap; gloat: three big bounces (`sig/z6_t4`) | -0.0003 H | -0.0001 H | 5/5; -0.000..0.242 |
| Void Mantis z6_t5 | 1 legged; abdomen trails on Body | THE HEAD TILT: snaps 20 each way in 0.06 s, held 0.69 s (1.5 s guard), praying blades, light bounce; arms 200 out, X slash (FistR in front), both punch out; gloat: slow full tilt both ways (`sig/z6_t5`) | -0.0000 H; feet E1/E2/E2b PASS | -0.0000 H | 5/5; -0.036..0.327 |

## What changed (game repo)
- `Shared/Moves`: `_geo.lua` (10 rows: FBX-measured `boxes` with each group's Neon pieces unioned, `trail.rides = "Head"`, `flapAmp`, `ring`, charger and mantis `feet`),
  `_lib.lua` (`padSafe(mv, geo, floor, under)`, `addPose`, `FIGHT_OVERLAYS`, `padSafeSet(..., under)`), `init.lua` (fight overlays safe on the guard, a set move on a
  signature guard made safe on it, derived moves built with a creature's first move, `Moves.warm`), `flyer.lua` (Head-riding trail + `F.finish`, `flapAmp`),
  `charger.lua` (a trailing mane instead of the disc when the row has `trail`), `floater.lua` (the ring: `ringR`, `ringTicks`, `ringLoop`), 10 sig files.
- `Skins/brickbrawl` + `stub`: `Models.lua` 10 real rows (texture 110086974207422; the newt's five fuse pieces by name), `Effects.lua` creatureFx z5_t1 (puff, fuse),
  z5_t3 (snort), z5_t4 (puff, smoke, erupt), z6_t3 (puff). `Shared/Config/BossFx.lua` (FUSE_RUN, LOOP_PUFF, ERUPT).
- `Controllers/BossFx.lua`: the move-driven creature effects (read from `BossMoves.current` / `baseInfo`, so they run on fight bosses, roamers, placed bosses and the
  review line's clones): fuse run, loop puffs, eruption; `_glowRec` for checks.
- `studio/SetupBosses.lua` (numbered Neon pieces untextured on a row with band colours; the newt's start dim), `studio/data/<10>.groups.lua` (pivots),
  checks `MovesM6` (batch C rows A-E, G1 38, G2 0 stand-ins), `MovesM6Real(.client)` (batch C, halves C1 / C2), `FightBackFx` (batch C, the phase-aligned held wind-up,
  the 2 s first-creature settle, the ring skipped), `StandIns` (comment). `BuildReviewLine.lua` and the review driver unchanged: they read the skin.
- `team/assets.md` (batch C section), `decisions.md` (CRS3-1..9), `lessons.md`, `board.md`.

## Runs
| Run | Expected | Got |
|---|---|---|
| Sync | | `DevSync: 209 files` |
| SetupBosses | 0 failed | **PASS, 0 failed**; batch C lowest corners 0.000 studs; `stand-ins: 0 zone templates (36 minus 36 real) + 0 special` |
| MovesM6 (edit) | 0 FAIL | **438 PASS / 0 FAIL** (first run 2 FAIL, the bat: ears keyed twice at 0 s, hover 0.071-0.166 H; CRS3-4) |
| BuildReviewLine | 0 failed | **0 failed, 38 bosses**, 2 dummies; line x -209.8..621.8 |
| StandIns | 0 failed | **13 passed, 0 failed** |
| FightBackFx edit | 0 failures | **0 failures** (380 PASS rows) |
| FightBackFx play, zones 5-6 (2 a call) | 0 failures | z5_t1..z5_t6, z6_t1..z6_t6: **0 failures**; at-strike 0.000-0.022 (aligned), early 0.08-0.92 |
| FightBackFx play, z3z4 batch | 0 failures | z3_t1..z3_t6, z4_t1..z4_t6: **0 failures** (incl. **z4_t5's three wind-up rows: at strike 0.000 / 0.000 / 0.001**) |
| MovesM6Real play C1, C2 | 0 FAIL | **50 PASS / 0 FAIL**; position error <= 0.277 studs (hydra), 0 tag drops |
| MovesM3 call 1 (z1_t1, z2_t2, z3_t3) | 0 failures | **0 failures** (unchanged); calls 2 and 3 not run |
| BossFx effects (play, code-run) | | fuse run neck to tip at 0.50/0.62/0.72/0.82/0.92 s, fast 0.00/0.03/0.07/0.10/0.13 s; gloat flash twice; boar 2 snorts per 3.2 s of guard + 1 on attack; gorilla 2 crest puffs per 4.5 s, eruption 0.218 s into the attack (impact 0.21) and 1 on the gloat |
| Repo scans | | guard 239/0, skin 0, assets 558/558, streaming 0, labels 0, nosteal 0, analytics 0 |

**The mammoth (task point 4):** the move does not dip. The overlay alone is at its peak by the strike (0.000-0.001 at the same guard phase, every run); the old row
compared two guard phases 0.32 s apart and passed or failed by phase luck (0.127 / 0.096 / 0.105 in one run, 0.129 / 0.136 / 0.137 in the next, 0.047 / 0.023 / 0.012
in a third). The check now reads the held pose one guard length later (CRS3-7); the limit is unchanged.

## Open / UNVERIFIED
- Nobody has looked at any of it on screen (no computer use here). Fuse run, snort, crest smoke and eruption, ring ticks, the squint, the nod-off and every
  signature were only code-run.
- **Performance:** a creature's first full move build (the corner rule on its guard) takes 115-290 ms in Studio, at its first spawn on a client. Phones will be slower.
  For PERF-F: warm the moves in the background (`Moves.warm(bodyType, id)`, one move a frame, when an id first appears).
- Patches wanted in other files (for G2): `Controllers/BossVisuals.lua` (or `Main.client.lua`): `task.spawn(Moves.warm, bodyType, id)` when a creature id first
  appears; `PlacedLod.lua` isDetail should match `^(%w+)_Neon%d*$` (the newt's numbered fuse pieces, as the owl's bands); `Controllers/Audio.lua` has no wind-up cue
  for body type 7 (the jelly; CR-S2's item); `Shared/Ids.lua` `GROUPS_M6` + Legs, FistL2, FistR2 (CR-S2's item).
- Sound needs for the audio-specialist: the newt's fuse fizz (a short tick per lit piece, quiet), the boar's snort (two short ash puffs), the gorilla's crest eruption
  (a low rock pop on the slam), the jelly's ring tick (optional, very quiet).
- MovesM3 calls 2 and 3 not run.

## On-screen list for the orchestrator (review line; play, command bar)
Go: `game.Players.LocalPlayer.Character:PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))`; at a boss's stand E holds a move, F skips to the next.
All 38, seven groups (zone order, left to right):
```
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(-160.4,116,-345),Vector3.new(-160.4,105,-400)) -- z1_t0 Bag Brute .. z1_t5 (6)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(-46.1,120,-338),Vector3.new(-46.1,107,-400)) -- z1_t6 .. z2_t5 (6)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(75.1,120,-338),Vector3.new(75.1,107,-400)) -- z2_t6 .. z3_t5 (6)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(191.5,118,-345),Vector3.new(191.5,106,-400)) -- z3_t6 .. z4_t4 (5)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(296,118,-345),Vector3.new(296,106,-400)) -- z4_t5, z4_t6, Cinder Newt, Ash Bat, Coal Boar (5)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(407.7,118,-345),Vector3.new(407.7,106,-400)) -- Molten Gorilla, z5_t5, Magma Hydra, Moon Mite, Orbit Jelly (5)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(523,118,-345),Vector3.new(523,106,-400)) -- Comet Hound, Nebula Ray, Void Mantis, z6_t6, sp_champ (5)
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(302.6,103.5,-386),Vector3.new(302.6,102,-400)) -- Cinder Newt
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(319.7,104.5,-383),Vector3.new(319.7,102.6,-400)) -- Ash Bat
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(339.4,105.5,-379),Vector3.new(339.4,103.4,-400)) -- Coal Boar
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(361,107,-375),Vector3.new(361,104.2,-400)) -- Molten Gorilla
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(416.3,111,-362),Vector3.new(416.3,107,-400)) -- Magma Hydra
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(439,103.5,-386),Vector3.new(439,102,-400)) -- Moon Mite
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(454.4,104.5,-383),Vector3.new(454.4,102.6,-400)) -- Orbit Jelly
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(473.2,105.5,-379),Vector3.new(473.2,103.4,-400)) -- Comet Hound
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(495.3,107,-375),Vector3.new(495.3,104.2,-400)) -- Nebula Ray
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(518.3,109,-368),Vector3.new(518.3,105.5,-400)) -- Void Mantis
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Custom -- back
```
Look at, at 1x: (1) the newt's ember row running neck to tail tip every 2 s and racing on the wind-up; (2) the bat nodding off in its idle (sleepy, not broken);
(3) the boar's snort puff from the snout with the mane bristling; (4) the gorilla's crest smoke and the eruption on the slam; (5) the hydra's heads bickering in the
idle (E on its stand holds the idle); (6) the mite's squint (does a head tip read as a squint with one eye?); (7) the jelly's ring ticking round its tilted axis, not
wobbling or flickering; (8) the hound's wag; (9) the ray bouncing on its spring; (10) the mantis's head tilt; (11) nothing sinks into the floor in any move, defeat
included; (12) the dark zone 5 creatures and the blue / violet zone 6 ones read on their own zone floors (art look).

## Orchestrator's look (2026-11-30 04:17, play, HFB_SaveOff, desktop window)
- Seven group views: all 38 creatures stand on the line, on the floor, each cycling moves under a name and move label. None sunk, none missing, no grey stand-in.
- Close stills of the ten batch C creatures: each reads as its animal and textures load (newt, bat, boar, gorilla, three-headed hydra, one-eyed mite, jelly, hound, ray, mantis).
- NOT judged: motion (stills only, one or two frames each), the fuse run, snort, eruption, ring ticks, squint, nod-off; the jelly's ring was not visible in the still.
- Seen: on a fresh profile the tutorial banner and its dim rectangle cover the review view (known; fresh profile only). The mantis reads close to a robot biped from the front.
- Attributes cleared after (HussForBosses only). Saved to Roblox 04:19:10.
