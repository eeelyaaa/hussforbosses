# M6-CR-S2: creature batch B in the game (animator-vfx, 2026-11-30)

Studio lock `animator-m6crs2` held for every MCP call (acquired, renewed six times, released). Every play session ran with `HFB_SaveOff = true` and
`HFB_AgentGuard` armed (1800 s left at the start); the manager's profile was never loaded. End state: Workspace attributes `HussForBosses` only; the MovesM6
probe, its RemoteEvent and listener, the staged `HFB_FBRun` / `HFB_M3Run` modules and the check folders removed; `Workspace.ReviewLine` rebuilt with 28
creatures. **Place NOT saved. Nothing committed.** `tools/sync_group_data.py` not run.

## Per creature
Every creature resolves the full list (idle, walk, guard, hitGood, hitPerfect, hitBig, staggered, attack, lastHeart, gloat, cheer, enrageRoar, pad1-4,
notice, defeat, carryRock, halfIdle + the derived windup / strike / strikeLast / unwind). Signatures keep impact 0.21 s, second beat 0.33 s.

| Creature | Body type (set) | Signature and personality (file) | MovesM6 E6 lowest corner, any move | Real play (MovesM6Real) |
|---|---|---|---|---|
| Pinch Crab z3_t1 | 2 squat | SIDEWAYS scuttle (Body yaw +90, big claw first, stalks lag); scuttle-and-pinch with both claws, then the big claw punches; gloat: big claw clacks twice (`sig/z3_t1`) | -0.0003 H | 5/5; lowest -0.000..0.119 studs |
| Plunder Parrot z3_t2 | 6 flyer | tail trails (yaw +-10, lag 0.12); head-bobs in the idle; swoop-and-peck (Head strikes), FistR jab (`sig/z3_t2`) | -0.0000 H; hover 0.100-0.130 H | 5/5; 0.531..0.688 studs |
| Tangle Squid z3_t4 | **7 floater (new)** | skirt curls +-6 yaw with a scale step every 0.3 s, mantle top flops; DOUBLE LASH over the head; gloat: both fists up, wiggling (`floater.lua`, `sig/z3_t4`) | -0.0000 H; float 0.069-0.101 H | 5/5; 0.597..0.814 studs |
| Cannon Turtle z3_t5 | 2 squat | cannon on its own carriage, lags the yaw; swings 180 in two 90 snaps, fires (recoil + 8 smoke cubes); fuse blinks (`sig/z3_t5`, BossFx) | -0.0004 H | 5/5; 0.000..0.327 |
| Tidal Kraken z3_t6 | **7 floater + FistL2/FistR2** | lower pair opposite phase, heavy skirt (lag 0.15); FOUR-FIST DRUM ROLL 0.21/0.27/0.33/0.39; gloat drums its own crown (`sig/z3_t6`) | -0.0007 H; float 0.072-0.098 H | 5/5; 1.012..1.385 |
| Waddle Penguin z4_t1 | 2 squat | THE WADDLE (roll +-10 per step, cowlick flicks); belly-slide headfirst, pops up and slaps; flipper flaps (`sig/z4_t1`) | -0.0046 H | 5/5; -0.000..0.120 |
| Tusk Walrus z4_t2 | 2 squat | heavy blubber squash, moustache twitch; rears and drops tusks first (Sig strikes); moustache wiggle + flipper clap (`sig/z4_t2`) | -0.0004 H | 5/5; 0.000..0.159 |
| Flurry Fox z4_t3 | 3 tailed (scorpion's guard) | spin 360+60 with a hop, the brush swats (TailB) + 6 snow cubes; gloat: sits back, brush round the front, smirk tilt (`sig/z4_t3`) | -0.0010 H | 5/5; 0.001..0.203 |
| Glacier Mammoth z4_t5 | 1 legged | tusks trail (lag 0.15), half-bounce guard; tusk SWEEP (yaw -45 -> +25) + 4 ice cubes, FistR hammer (`sig/z4_t5`) | -0.0001 H; E1/E2/E2b feet PASS | 5/5; -0.034..0.327 (limit -0.218) |
| Aurora Owl z4_t6 | 6 flyer (wing pose every 0.1 s, half bob) | HEAD SWIVEL 90 / -90 snaps in idle and pad1, 180 in the gloat; wing-buffet with both fists + 8 snow cubes; aurora tips step green/pink/violet, band offset 0.67 s (`sig/z4_t6`, BossFx) | -0.0007 H; hover 0.100-0.130 H | 5/5; 1.403..1.817 |

**The squid's fists (task point 2):** spec s3 gives the squid FistL / FistR only; s0.9's FistL2 / FistR2 are the kraken's (s5). The imported squid has no
FistL2/FistR2, which matches s3. The floater set moves the lower pair only where a row has it (TEAM CALL CRS2-4). The import note "the squid's spec asked
for them" misread s0.9.

## What changed (game repo)
- `Shared/Moves`: `init.lua` (type 7, groups Legs/FistL2/FistR2, pad-safe copies for rows with `boxes`), `_lib.lua` (`sampleAt`, `poseAt`, `lowAt`,
  `padSafe` sampling between keys, `settle`, `copyMove`, `padSafeSet`), `_geo.lua` (10 rows with FBX-measured `boxes`, `Geo.types[7]`), `floater.lua` (new),
  `flyer.lua` (flapStep, guardBob, tail trail, corner-settled hover for rows with boxes), `squat.lua` (`build`), `Settings.lua` (`STRIDE_H[7]`), 10 sig files.
- `Skins/brickbrawl` + `stub`: `Models.lua` 10 real rows (texture 107484821578647), `Effects.lua` creatureFx z3_t5, z4_t3, z4_t5, z4_t6 (`puff`, `aurora`).
- `Controllers/BossFx.lua` (aurora step, fuse blink, signature puff, `watchGlow`; `fxColors` keeps tier colours for a row without main), `Config/BossFx.lua`.
- `studio/SetupBosses.lua` (owl's band pieces untextured, coloured from the skin; neon-on-group row by box contact), `studio/data/<10>.groups.lua`
  (pivots), `studio/review/Driver.lua` (glow on the review clones), checks `MovesM6`, `MovesM6Real(.client)`, `FightBackFx`, `StandIns` (comment).
- `team/assets.md`, `decisions.md` (CRS2-1..10), `lessons.md`, `board.md`.

## Runs
| Run | Expected | Got |
|---|---|---|
| Sync | | `DevSync: 199 files` |
| SetupBosses | 0 failed | **PASS, 0 failed** (617 rows; 10 stand-ins = 36 minus 26 real). First run 1 FAIL: the mammoth's Neon tusks hang out of the small Sig mesh (CRS2-8) |
| MovesM6 (edit) | 0 FAIL | **297 PASS / 0 FAIL** (first runs 11 then 2 FAIL: the flop dipped between keys, the check scaled about part centres; both fixed) |
| BuildReviewLine | 0 failed | **0 failed, 28 of 28 bosses**, 2 dummies; line x -106.6..518.6 |
| StandIns | 0 failed | **13 passed, 0 failed** |
| FightBackFx edit | 0 failures | **250 PASS, 0 failures** |
| FightBackFx play z3z4 (2 per call) | 0 failures | z3_t1, z3_t3, z3_t4, z3_t5, z3_t6, z4_t1, z4_t2, z4_t3, z4_t4, z4_t6: **0 failures**. z3_t2: 0 after CRS2-10. **z4_t5: 1 FAIL** (1.0 s wind-up "within a frame of its peak": 0.133 vs limit 0.098; 0.6 s and 1.4 s pass). Bumble Brute (z1_t3, batch A, not in the list) fails the same row family when run |
| MovesM6Real play (B1, B2) | 0 FAIL | **50 PASS / 0 FAIL**, position error <= 0.104 studs, 0 tag drops |
| MovesM3 call 1 (z1_t1, z2_t2, z3_t3) | 0 FAIL | **0 failures**; calls 2 and 3 NOT run (time) |
| Repo scans | | guard 229/0, skin 0, streaming 0, labels 0, nosteal 0, assets 476/476, analytics 0 |

## Open / UNVERIFIED
- FightBackFx z4_t5 1.0 s wind-up row (above): a tolerance row on a phase; not loosened.
- Nobody has looked at any of it on screen (no computer use here). Turtle smoke, fox/owl snow, mammoth ice cubes, aurora step, fuse blink: only code-run.
- Patches wanted elsewhere: `Shared/Ids.lua` `GROUPS_M6` + Legs, FistL2, FistR2 (spec s12; ContractM6 A6 expects the old list); `PlacedLod.lua` isDetail
  should match `^(%w+)_Neon%d*$` (the owl's band pieces stay visible when a placed owl drops its wings); `Controllers/Audio.lua` has no wind-up cue for body
  type 7 (audio-specialist).
- MovesM6Real installer switch: `ONLY_BATCH` in `studio/checks/MovesM6Real.lua` (A, B, B1, B2, all); one MCP play call times out near 95 s.

## On-screen list for the orchestrator (review line; command bar in play)
Go: `game.Players.LocalPlayer.Character:PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))`; E holds a move, F next.
```
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(268,125,-300),Vector3.new(268,104,-400)) -- all ten
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(153.1,103,-386),Vector3.new(153.1,101.8,-400)) -- Pinch Crab
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(168,104,-383),Vector3.new(168,102.4,-400)) -- Plunder Parrot
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(204.1,106,-377),Vector3.new(204.1,103.7,-400)) -- Tangle Squid
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(226.4,107,-370),Vector3.new(226.4,104.9,-400)) -- Cannon Turtle
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(256.1,109,-362),Vector3.new(256.1,106.3,-400)) -- Tidal Kraken
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(280.2,103,-386),Vector3.new(280.2,101.8,-400)) -- Waddle Penguin
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(295.3,104,-383),Vector3.new(295.3,102.4,-400)) -- Tusk Walrus
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(313.4,105,-380),Vector3.new(313.4,103,-400)) -- Flurry Fox
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(355.7,107,-370),Vector3.new(355.7,104.9,-400)) -- Glacier Mammoth
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(383,109,-362),Vector3.new(383,106.3,-400)) -- Aurora Owl
local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Custom -- back
```
Look at, at 1x: (1) crab walks sideways; penguin waddles; (2) squid and kraken FLOAT (skirt curling, never touching), kraken's lower fists opposite;
(3) each signature lands at 0.21 s on the named part (crab claws, parrot beak, squid lash, cannon recoil + smoke, kraken drum roll, penguin slide, walrus
tusks, fox spin + snow, mammoth sweep + ice, owl buffet + snow); (4) owl head swivel and the aurora rolling across the tips; turtle fuse blink;
(5) nothing sinks into the floor in any move, defeat included; (6) the white fox and owl read on zone 4 snow (art look).
