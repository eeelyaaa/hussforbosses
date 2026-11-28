# M3-F2-1 + M3-F3-1: boss walk cycles and base-pad idles (animator-vfx, 2026-11-27)

Quality pass: **Feel** (Function: built here, scripted checks written; Studio not run by this task, see "Not run"). Spec: `requirements/m3-boss-motion-and-auras.md` sections 2 and 3 (the interface BossFx and the roam client use is at the top of that file, "Interface (agreed)"). Manager's words (`decisions.md` 2026-11-27): "they should have a walking animation as they walk around", "bosses on the pads of the base should have a bit more animation to make it more interesting".

## What was built (files; all in the game repo)
| File | What |
|---|---|
| `src/ReplicatedStorage/Shared/Moves/Settings.lua` (new) | Every number of walking, turning, distance, caps, pad rhythm, notice and cheer; `Settings.cycleLength(bodyType, H, speed)`; quality level (touch and no keyboard = 1) |
| `Shared/Moves/init.lua` | `Moves.NAMES` + walk, pad1..pad4, notice, cheer, enrageRoar; `GROUPS` + LegL, LegR; eases Linear and QuadIn; `Moves.strikeOf` |
| `Shared/Moves/_lib.lua` | `Lib.cycle` (sampled loops), `sin/cos/bob2`, `noticeKeys`, `roarKeys`, `lookKeys` |
| `Shared/Moves/biped.lua`, `squat.lua`, `tailed.lua`, `swayer.lua` | walk loop, pad1..pad4, notice, cheer (= gloat), enrageRoar per body type, as the spec tables; `strike` on attack and lastHeart |
| `Shared/Moves/sig/z*_t*.lua` | `strike = "Sig"/"TailB"/"Head"/"FistR"` on the six signatures (BossFx finds the blow's Part) |
| `Shared/Moves/Show.lua` (new) | Studio-only demo for the on-screen looks (walk, turn, pad1..4, notice, cheer) behind `HFB_FxShow` |
| `StarterPlayerScripts/Controllers/BossMoves.lua` | `onMove` signal, `walk/stopWalk/place/strikeGroup/setEnraged/cheer/report/setQuality/setFocus/init`, crossfade, turn-to-face, the cull and cap policy, the pad scheduler, `opts.onWindup`, `opts.ryScale` |
| `studio/checks/MovesM3.lua` (new) | The play-mode check (below) |
| `Shared/TestHooks.lua`, `team/test-hooks.md` | one row: `MovesReport` (BossMoves also honours BossFx's `FxShow` for walk, turn, pad1..4, notice, cheer, and `FxQuality`) |

## Decisions that shaped it
- Walk is authored as a formula (12 Linear segments a cycle), so the sway, lag and bob values are the spec's numbers, not eyeballed keys. Contact (feet down) is loop time 0 and 0.5 by construction (`bob2`).
- Stride: `T = clamp(STRIDE_H x H / speed, 0.6, 2.0)`, loop speed `1/T`, phase 0 at each leg start. At the reference speed 4: Frost Byte 1.14 s, Star Golem 1.93 s, Scorpion 0.80 s, Drake 1.63 s, Shark 1.36 s; the frog (H 4) is clamped to 0.6 (its hop covers 2.4 studs, a stride of 1.8: inside the clamp's allowance the spec accepted).
- Turning: the roam client keeps standing the model at the clock's heading (as `BossVisuals.place` does); BossMoves adds the drawn yaw's lag as a rotation of Body about its pivot, so nothing is replicated and the position stays exactly the clock's. On a heading change the lag is written at once (no one-frame snap).
- The pad idle needs no change in `Controllers/Base.lua`: `loop(model, "halfIdle")` (what it already calls) registers the boss for extras, notice and cheer. `cheer` listens to `Net Base.Collected` in `BossMoves.init` (Main.client already calls `init`).
- Cost: ambient loops (walk, idle, halfIdle) and pad extras update at 30 Hz within 60 studs and 15 Hz beyond (idle always 15); culled (rest pose, no work) beyond range or past the cap; fight moves, guard and carry rock are exempt and run every frame. One Heartbeat connection, a 0.2 s policy pass.

## Repo checks (run by this task)
- `python tools/check_guard.py` -> 95 studio scripts, 0 without the guard.
- `python tools/check_skin.py` -> 0 hits, 0 files that do not lex (no colour, id or creature name outside Skins; Show.lua takes its two colours from `Tokens.colors`).
- `python tools/check_streaming.py` -> 0 unmarked one-shot lookups.
- A block-balance scan of every Lua file touched (function/if/for/while/do against end): all balanced. No Luau parser is installed, so nothing was parsed beyond that and the skin checker's lexer.

## Not run (UNVERIFIED until the wave gate): all Studio behaviour
This task did not take the studio lock. Nothing below has run:
- `studio/checks/MovesM3.lua` in play mode (command below).
- Every look: the walk reads as walking, the sign of the waddle (body should lean over the planted side), the turn, the pad extras, how busy a row of 24 is, `notice` and `cheer` (they need the local player and the income collect, which a server script has not).

### The gate run
The place needs `DevSync` of `src/` then `SetupBosses` done (the check clones the real `Boss_<id>` models). Play mode, `run_script_in_play_mode` (start_play); paste the file after a first line that sets the list, in three calls (the MCP times out near 60 s):
1. `_G.M3_ONLY = { "z1_t1", "z2_t2", "z3_t3" }` (about 30 s)
2. `_G.M3_ONLY = { "z4_t4", "z5_t5", "z6_t6" }`
3. `_G.M3_ONLY = {}; _G.M3_GLOBAL = true` (about 15 s; `_G.M3_CROWD = "z1_t1"` is the model it clones)
Expect only `PASS` and `INFO` lines and `PASS MovesM3: 0 failures` at the end of each. If the play call returns nothing (lesson 2026-11-25, M1-06), read the log from `logs`.

What the three calls prove: every move resolves and passes `Moves.check`; walk, turn, the seven pad moves, guard, the three hits, attack, lastHeart, gloat, defeat, carry rock run with no error and fire the `onMove` signal in order (start, windup, impact, impact2, beat, end); pad, notice, cheer and roar end in rest; the walk loop plays at `1/T` and fires foot-step events; stride matches speed within 30 percent unless clamped (clamps listed); a 150 degree turn keeps stepping, never turns faster than 270 / 200 degrees a second (+60 for the sway), ends facing the heading and eases to idle; nothing goes under the pad; after `stop` every Transform is identity. Global: idle updates 11 to 19 times a second with a random phase; beyond 150 studs nothing updates and the pose is rest; walkers capped at 12 on phone quality, 15 / 30 Hz by distance; pad extras capped at 4 / 8 / 12; the pad bag never repeats a loop.

### On-screen checks (main session; device sizes desktop, tablet, phone emulator; save to `verification/m3-f2-f3-motion/`)
Stand on the review line (Studio, client), set `Workspace.HFB_FxShow` to `<id>:<what>` (the client clears it; one at a time; a new value replaces the running demo). The demo makes a ground slab with markers every 3 studs 45 studs ahead of the camera and clones the boss (the real ones are not touched).
1. `z4_t4:walk`, `z6_t6:walk`, `z2_t2:walk`, `z5_t5:walk`, `z3_t3:walk`, `z1_t1:walk`: three cycles each at speed 4. Feet (body bob) land as the body drops, no slide against the markers; start from rest and the stop at the end with no pop; the body waddles OVER the planted side (if it leans the wrong way flip the sign of the biped `r.z`/`r.y`: Moves/biped.lua, the `4 * sn` and `5 * sn`, and the tailed/swayer `6 * sn`/`8 * ...`).
2. `<id>:turn` for the same six: stop, step round on the spot, roll into the turn, ease to idle; a 150 degree turn takes about 0.8 s; no snap at the heading change.
3. `<id>:pad1` to `pad4` for all six, then `notice` and `cheer`: each reads at a glance, ends in rest, no pop into or out of the half idle. Frog `pad2` stomps and `pad4` chomps; drake `pad2` tail slam; golem `pad4` halo spin; Frost Byte `pad4` is the gloat (it has no halo).
4. A base with 24 placed bosses (the real base): extras start at different times, no two rows move together, at most 12 / 8 / 4 at once (`HFB_MovesReport` shows `padExtras`), the nearest ones; walk up to a boss: it looks at you once (`notice`); collect cash: nearby bosses cheer in a wave (BossFx adds the green cubes).
5. Phone emulator (`HFB_FxQuality = 1`): 12 walkers at once, `HFB_MovesReport` says `walkers<=12`; frame time stays under 25 ms.
Playtest questions for the manager: does the walk look like walking or a waddle (biped and golem especially)? Is the pad idle too busy once there are many bosses (the gap is 2.5 to 6 s, `Settings.PAD_GAP`)? Do the bosses turn at a speed that looks right (`Settings.TURN_RATE`)?

## Wiring left to others (not this task's files)
- The roam client (M3-F5-3, `BossVisuals`): call `BossMoves.walk(model, speed, heading)` every roam tick and `BossMoves.place`-style re-basing as `BossVisuals.place` does today; `BossMoves.stop(model)` stays the hard cut (leaving, fight freeze); a fight start calls `BossMoves.loop(model, "guard", { crossfade = true })`.
- BossFx subscribes to `BossMoves.onMove` (phases start, windup, impact, impact2, beat, step, end), reads `BossMoves.strikeGroup(model, "attack")` and emits the cash cubes on `cheer`.
- Audio (M4): footfall thud on `walk` `step` for tier >= 4, the cheer chime, the notice cue.

## Gate run 2026-11-28 (scripter-gate1)
MovesM3 three calls: 9 FAIL total (walk steps z1/z4 0 events; yaw turn rate z1,z2,z3,z5,z6; z5_t5 pad2 -4.47 below pad; idle update 8.5/s). See m3-w1-gate.md.

## Fix run 2026-11-28 (animator-fix1, one model up from the first pass; studio lock held, MCP `run_script_in_play_mode`)
How the code reached Studio: other agents were editing `src/` throughout (no quiet 3 minutes in 20), so no full DevSync. Only this task's
four modules were swapped in (new ModuleScript instance, same name, attributes, tags, children; old destroyed): `Controllers/BossMoves`,
`Controllers/BossFx`, `Moves/tailed`, `Moves/_geo`. Before that, the place's copies of Moves init, Settings, _lib, squat, biped, swayer,
Config/BossFx and Skins/brickbrawl/Effects were compared with `src/`: all identical. MovesM3 was loaded over the sync into a temporary
`ServerStorage.M3TmpCheck` (removed after), then required in play mode in three calls.

| Gate FAIL | Wrong was | Fix |
|---|---|---|
| walk 0 `step` events, z1_t1 and z4_t4 | the check: the first boss of each call ran on the server's start-up frames | MovesM3 waits for 30 frames in a row under 25 ms (3.4 s) before measuring; INFO lines now print Heartbeats and updates per window (72 frames, 36 updates in 1.2 s) |
| yaw turn rate z1, z2, z3, z5, z6 | the check: it divided one 30 Hz update's turn by one frame gap | measured over a 0.25 s window. Code hardened too: one update turns by at most 0.1 s worth (a hitch slows the turn, never snaps it) |
| z5_t5 pad2 4.47 studs under the pad | the move: the drake's low tail slammed 35 degrees below rest | `_geo` z5_t5 `slam = {0, 0}`: up to +25, slams back to rest; the scorpion keeps -35/-20 |
| idle 8.5 updates a second | the code: the scheduler dropped a slot when a frame landed over half a period late | it keeps its phase through one period of lag |

Results: call 1 (z1..z3) **179 PASS / 0 FAIL**; call 2 (z4..z6) **179 / 0**; call 3 (global) **13 / 0**. Measured: turn 289 / 280 / 315
deg/s for the 270 class (frog, scorpion, shark), 225 / 235 / 230 for the 200 class (Frost Byte, drake, golem) (limit +60 for the sway);
z5 pad2 lowest -0.02 studs; steps 3/2/1/2/1/1 a 1.2 s window, as expected for each T; idle 14.9 to 15.4 a second at 60 fps; walkers near 30.0, far 15.3 a second; caps 12/14, pad extras 4/8/12.
Left in the place: the four swapped modules (identical to `src/`); nothing else (no HFB_ attributes, no M3Check, no TmpCheck). Not saved.
Still UNVERIFIED: every look in the on-screen list above; `notice` and `cheer` through a real player.
