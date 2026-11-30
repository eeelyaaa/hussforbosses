# M6-MO-FIX-1: G1 gate FAILs 2 and 3 (animator-vfx, 2026-11-30)
Studio lock `animator-m6fix1`, acquired at the start, released 00:28 PST. Sync: `DevSync: 188 files, 5 updated`. Every play session ran with
`HFB_SaveOff = true` and `HFB_AgentGuard` armed (checked: 1793 s left); the manager's profile was never loaded. End state: Workspace attributes
`HussForBosses` only; my staged modules (`HFB_FBRun`, `HFB_M3Run`), the MovesM6 probe, its RemoteEvent and listener removed; `Workspace.ReviewLine`
in place with 18 creatures. SetupBosses and BuildReviewLine were not re-run (nothing they build changed). **Place NOT saved. Nothing committed.**

## FAIL 3: batch A walkers' toes and heels in the floor
**Cause.** The compass walk dipped the Body by `L (1 - cos A)`, which keeps the foot box's CENTRE on the pad. A rigid foot box turned by A about its
hip stands on a corner: the forward foot on its heel, the back foot on its toe, `(depth from the pivot) x sin A` lower. Measured on the templates,
the bunny's leg reaches 0.208 H forward of its hip and 0.125 H back, so its back toe went 0.107 H (0.57 studs) under. Edit-mode E1/E2 used the same
centre formula, so it passed.
**Fix (TEAM CALL MOFIX1-1, `decisions.md`).** Lift by the corner term, not a flat sole (the leg is one rigid mesh). New `Lib.footLow` /
`Lib.plantFeet` (`Shared/Moves/_lib.lua`): at each walk key it finds every foot box's lowest corner (Body roll, pitch and yaw included), sets the
Body so the SHALLOWER foot stands on its corner, and draws each deeper foot up into its hip by the difference (the leg top hides inside the body)
plus its swing lift. So every foot not swinging touches the pad and nothing goes under it. Swing angles, stride, bob and trailing parts are unchanged.
The foot boxes (`feet`) went into `_geo.lua` for z1_t2, z1_t4, z1_t5, z1_t6, z2_t4 and z2_t6, measured from the templates in `Workspace.Zones`
through the joint frames. Used by `legged.lua` (walk) and `charger.lua` (walk, all four hooves).
**The check.** `MovesM6` E poses the REAL template the way BossMoves does (Body = pivot x T(p) x R(r); group = Body x C0 x Transform x C1^-1),
96 phases, Linear between keys, and measures the 8 corners of every part. Rows: E1 lowest corner >= -0.01 H; E2 at every phase a foot stands
within 0.02 H of the pad (no floating); E2b each foot is planted >= 40% of the cycle.
**The ram's drift (z1_t4, 1.72 studs).** This was not the ram. The probe's RenderStepped callback can run before BossVisuals' placement in the same
frame, so it compared this frame's `Roam.at` with last frame's position. Every creature read 0.09-0.12 studs behind (6 studs/s x one 60 Hz frame).
The one bad frame was 1.662 studs behind along the leg and 0.000 across, during `walk/nil`, after a 0.28 s hitch. When re-run, the ram read
0.099-0.109, and once 0.101 right after the flyer (the gate's order). The probe now compares with `Roam.at` at this frame's clock and at the last
frame's, and takes the nearer. A real offset shows in both. The probe also prints, at its worst frames, the error direction, the moves playing and
the lowest part.

| Run | Expected | Got |
|---|---|---|
| MovesM6 (edit) | 0 FAIL, grows from 153 | **159 / 0** (E: 6 x 3 rows, was 6 x 2). Lowest corner -0.0019 to -0.0022 H (key interpolation), floats at most 0.0116 H (bunny), every foot planted 77-78 of 96 phases |
| MovesM6Real (play, 3 sessions: z1_t2 z1_t3 z1_t4 z1_t5 / z1_t6 z2_t1 z2_t3 + z1_t2 / z2_t4 z2_t5 z2_t6 z1_t3 z1_t4) | 0 FAIL | **50 PASS / 0 FAIL over the ten** (z1_t2 also passed a second time). Lowest corner: z1_t2 -0.043 / -0.046 (H 5.3), z1_t4 -0.032 / -0.033, z1_t5 -0.036, z1_t6 -0.036, z2_t4 -0.017, z2_t6 -0.046 / -0.066 studs; limit -0.02 H. Was -0.58, -0.34, -0.82, -0.61, -0.51, -0.77. Position error at most 0.11 studs (z2_t5 0.22, across: its sway) |
| Earlier session (first fix, before the probe change) | | z1_t2 -0.099 (0.019 H, inside the limit; not seen again in 3 runs), z1_t4 drift 1.662 (the hitch frame above) |
| MovesM3 (play, 3 calls) | unchanged, 0 FAIL | **0 FAIL** in all three. My own listener counted 177 / 177 / 12 PASS lines (it counts differently from GateAuto's 179 / 179 / 13). None of its creatures use the changed walks |

The bunny reads 0.02-0.04 studs lower in play than in edit mode, still well inside the limit. Probably the 30 Hz walk update against per-frame
placement; not chased further.

## FAIL 2: FightBackFx z3z4 "while it reels no part sinks below the pad"
**What was measured** (a play-mode server script, clones of the zone templates 800 studs up, lowest box corner every Heartbeat, 2 runs each):
| | rest (identity) | guard over 2.5 s | stagger on the guard | stagger on no base |
|---|---|---|---|---|
| z3_t3 Bit Shark (H 6.8) | 0.000 | -0.169..0.000 / -0.230..0.062 | -0.091 / -0.224 (at 0.70 s) | -0.082 (0.012 H) |
| z4_t4 Frost Byte (H 8.3) | 0.000 | 0.000..0.249 (both runs) | -0.047 / -0.079 (at 0.63 s) | -0.086 (0.010 H) |

**Cause: the check, not the stagger.** The reference was ONE read of the guard 0.4 s in. The guard is a 1.0 s loop that never settles (Frost Byte
bounces 0.25 studs, the shark sways 0.29), so the reference moved with whatever phase that read landed on (0.115, 0.234, -0.091, -0.008 in my runs).
That is the gate's "moves 0.3 studs between runs". By itself the stagger dips at most 0.012 H. On the guard it reaches no lower than the guard does
alone (shark -0.224 against -0.230).
**Fix (TEAM CALL MOFIX1-2).** `FightBackFx` (play part) takes the guard's lowest over 1.2 s, every frame (printed as an INFO row). It samples the reel
every frame for 0.9 s (was seven reads) and compares the "stands where it did" row with the guard's lowest over 1.0 s. Tolerance unchanged (0.03 H).
The stagger is unchanged.

| Run | Expected | Got |
|---|---|---|
| FightBackFx play z3_t3 + z4_t4 | 0 failures | **0 failures**. z3_t3 reel -0.210 at 0.68 s vs guard -0.230; z4_t4 -0.052 at 0.08 s vs 0.000 |
| FightBackFx play z1_t1 + z2_t2 | 0 failures | **0 failures** (reel -0.049, -0.092 vs 0.000) |
| FightBackFx play z5_t5 + z6_t6 + z1_t0 | 0 failures | **0 failures** (reel 0.050, -0.022, -0.054) |
| Edit-mode FightBackFx | 120/0 | not re-run (only the play section changed) |

**Open, not mine to change without a call:** the shark's (z3_t3) GUARD sway puts its Body box corner 0.23 studs (0.034 H) under the pad on every
loop. That is a box corner, so the real mesh may not go that deep. It is an M2-era move, so I left it alone. Fix if the review place shows it: lift the swayer's guard
by `half width x sin(sway)` (0.035 H). That needs MovesM3 re-run.

## Files changed (game repo `projects/huss-for-bosses`)
- `src/ReplicatedStorage/Shared/Moves/_lib.lua`: `Lib.footLow`, `Lib.plantFeet`
- `src/ReplicatedStorage/Shared/Moves/_geo.lua`: `feet` rows for the six legged walkers
- `src/ReplicatedStorage/Shared/Moves/legged.lua`, `charger.lua`: walks plant the corners
- `studio/checks/MovesM6.lua` (E on the real template), `studio/checks/MovesM6Real.client.lua` (frame-order-safe position row, diagnostics),
  `studio/checks/FightBackFx.lua` (guard reference over a loop, reel every frame)
- `team/decisions.md` (MOFIX1-1, MOFIX1-2), `team/lessons.md` (2 lines), `team/board.md` (row)
- Not touched: Hud.lua, ScreensM6, BossFx.lua, BuildHub/BuildPlots/Dressing/WorldHub; `tools/sync_group_data.py` not run.
- Repo scans: guard 202/0, skin 0, streaming 0, labels 0, nosteal 0, assets 405/405, analytics 0.

## On-screen list for the orchestrator (UNVERIFIED until looked at; I had no computer use)
In play, go to the review line (`workspace.ReviewLine`, Z -400) and walk along it at 1x speed. On each stand, F until "walk":
1. Bop Bunny, Timber Bear, Bloom Stag, Thump Camel, Headbutt Ram, Sun Sphinx: no toe or heel in the floor at any point of the stride; the planted
   foot doesn't float; the back foot draws up slightly into the hip at the end of each step (should read as a knee, with no gap at the hip).
2. The body now rises a little at the stride ends instead of dipping (about 0.035 H on the bunny): does the walk still read as a bounce, not a float?
3. Bit Shark's guard: does its base corner visibly sink on the sway (the open item above)?
