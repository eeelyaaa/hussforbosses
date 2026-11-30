# M6-PERF-F: final performance pass (performance-optimizer `perf-m6f`, opus, 2026-11-30)

Start: game repo HEAD `11138f3` (G2), place saved 06:10. Studio lock `perf-m6f` held for every MCP call (renewed every ~15 min, released at the end).
**The orchestrator must save the place** for the radius and the review line driver to stick (both are also in the repo: SetStreamingModes.lua, review/Driver.lua).
**Nothing committed. Place NOT saved. No upload, no Higgsfield, no dashboard.** Decisions `TEAM CALL M6-PERFF-1..6` in `decisions.md`; lessons in `lessons.md`.

## Method
- Probe `studio/checks/PerfF.client.lua` (new, Studio only), installed like PerfHub: `Perf136` "install" (timing wrappers on every Heartbeat / RenderStepped /
  BindToRenderStep in the synced scripts + the server listener, key `m341`), the probe's source in `ReplicatedFirst.HFB_PerfProbe` with a label. Phone profile as
  PERF-H: FxQuality 1, pets phone, tutorial off, Ambient told it is a phone at quality 1. Studio `Rendering.QualityLevel` Level05 (PERF-H's valid session).
  Windows: **join** (first 14 s from the probe's start, split at the character's spawn), PERF-H's three hub spots (lights off / on, hub kit hidden, skyline hidden,
  and new: **hub only** = zones, roamers and skyline hidden), the **review line** (10 s arrive + 6 s stay, then back at the hub centre), then a **real walk**
  (MoveTo) to zone 1, 3 and 6 mid with loaded parts by folder.
- **Before** = the G2 code (my edits stashed, synced): run `before` (Studio unfocused: 15 fps, so its frame and per-frame script times are void; counts stand) and
  run `before-joinonly` (60 fps: join + line). **After** = my code: run `after` (60 fps, radius 448), run `after2-r384` (Ambient v2, radius 384; Studio lost focus
  half way: frame times from `hub_centre_hubonly` on are void), run `after3-r320-walkonly` (radius 320, streaming only).
- Every play session: `HFB_SaveOff` on, `HFB_AgentGuard` armed (1,559-1,800 s left), the stand-in store for the gate calls; the manager's profile never loaded.
- Studio PC, not a phone. Counts (parts, triangles, draw calls, states animated, ms of Lua per frame relative to each other) transfer; frame time does not.

## Budget table
Loaded parts are given as **shipped / in Studio**: the review line (373 parts, Persistent, Studio only, removed before publishing by `RemoveReviewLine.lua`) is in
every Studio count.

| # | Line | Target | Before | After | Result |
|---|---|---|---|---|---|
| 1 | Hidden pad templates animated (join) | 0 | 35 of 38 playing at join, and kept in BossMoves' set | **0 of 38** | **PASS** |
| 1 | Review line copies animated while nobody is at the line | 0 | 26 of 38 at join, 14-38 anywhere in the hub | **0** (they start when the player stands at the line) | **PASS** |
| 1 | `BossMoves:HB` at the hub (60 fps) | biggest client cost (PERF-H 0.45-0.79 ms) | 0.878 ms a frame, max 2.25 | **0.010-0.074 ms**, max 0.36 (zones with roamers 0.08-0.12) | **PASS** |
| 1 | Client scripts at the hub, all wrapped (60 fps) | <= 2 ms (M3) | 1.50 ms a frame | **0.68-0.82 ms** | PASS |
| 1 | Join: frames over 100 ms in the first 14 s (60 fps) | no hitch once in the world | 3,910 (loading) / 340 / 110 ms, all before the spawn; after spawn worst 19 ms | 239 / 208 / 125 and 253 / 128 ms, all before the spawn; after spawn worst 33 / 31 ms, none over 50 | after spawn **PASS** both; the frames before the spawn are the place loading, not the moves (no move set is built at join any more). G2's 139-150 ms after spawn was not reproduced in either run |
| 2 | Placed and carried bosses warmed | built over frames like roamers | built in one call on first sight (115-290 ms each in Studio) | `BossVisuals.whenWarm`: the first loop waits for G2's warm queue, placed/carried go to its head | code PASS (Base a 37/0, b 15/0); **the hitch with a full plot is UNVERIFIED** (fresh profile has no placed bosses) |
| 3 | Hub world triangles in view, hub centre (PERF-H's spot and method: everything in view) | hub <= 70k | PERF-H 86.2k / 87.4k; this session 83.3k / 84.2k | 81.3k / 86.5k and 87.2k / 88.6k (roamers in view vary) | **FAIL by the full view**: zone 1's new dressing through the gate adds ~20k |
| 3 | ... the hub's own world (zones, roamers and skyline hidden) | hub <= 70k (m6-plan line "World triangles: hub") | not measured | **60.7k / 61.0k** and 60.4k / 60.6k | **PASS** |
| 3 | ... of which the hub kit meshes (hidden-kit window) | | PERF-H 44.5k | **21.2k-28.2k** (kit_c) | |
| 3 | Hub gate, full view / hub only | | PERF-H 46.2k (zone 1 not rebuilt then) | 76.0k-80.4k / **31.5k-31.7k** | in view PASS (<= 300k) |
| 3 | Triangles in view anywhere in the game | <= 300k | | max 89k (zone 1); review line 174k (Studio only) | PASS |
| 3 | Draw calls | <= 150 | | game max 101 (zone 3); review line 156 (Studio only) | PASS (the line is over, Studio only) |
| 3 | Shadow draw calls (q5) | <= 120 | | 39-93 in the game; plot 5 one spike to 265; the line 255-325 | PERF-H's UNSTABLE row stands (q1 phones: 0) |
| 4 | Loaded parts, hub gate | <= 6,000 | 5,725 / 6,098 (448) | **5,454 / 5,827** (384) | **PASS** shipped; Studio over by the line until it is removed |
| 4 | Loaded parts, zone 1 mid after a walk | <= 6,000 | 6,138 / 6,511 (448; PERF-H 6,254) | **5,920 / 6,293** (384) | **PASS shipped (80 spare)**; Studio over by the line |
| 4 | Loaded parts, zone 3 mid after a walk | <= 6,000 | 7,016 / 7,389 (448; PERF-H 7,055) | **5,919 / 6,292** (384): the far hub (2,006 -> 1,592) and plots (1,016 -> 508) stream out | **PASS shipped (81 spare)** |
| 4 | Loaded parts, zone 6 mid | <= 6,000 | 3,311 / 3,684 | 3,072 / 3,445 | PASS |
| 5 | Skyline triangles | spec 9,000 (TEAM CALL M6-BS-2 let 22,730 stand) | 22,730 as modelled | 22,730 as modelled (unchanged); **in view, measured by hiding it: 0.4k-4.5k** (hub gate 1.9k-4.0k, hub centre <= 4.5k, zone 3 <= 4.2k) | as modelled FAIL (unchanged); **rendered PASS**: the engine draws the far hills at a low level of detail, so what a phone renders is under the spec's 9,000 |
| 6 | Ambient average | <= 0.4 ms (K3) | 0.089-0.123 | 0.092-0.123 | PASS |
| 6 | Ambient per-frame deadline | 0.32 ms | peaks 0.33-0.47 (PERF-H 0.36-0.44) | v1 (clock every piece): 0.33-0.56, 2-12 frames over per window. **v2 (cost-aware): peaks 0.300-0.329, 0-1 frame over per 4-6 s window** (240-360 frames); the slow pass 0.013-0.041 ms; the heaviest piece 0.16 ms (a sway) | **PASS on >= 99.6% of frames**; the worst frame is 0.009 ms over |
| 7 | Lights on touch | decide with numbers | flag false | phone profile (touch, quality 1): `lightsAllowed` false with the flag true or false, 0 of 25 lights on in every window | **stays false** (TEAM CALL M6-PH-1 confirmed): the controller's own rule keeps lights off at quality 1-3, so the flag changes nothing a low-quality phone draws; a phone on automatic quality at a high level is not measurable here (two-device list) |

## What changed (game repo, uncommitted)
| File | Change | Decision |
|---|---|---|
| `src/.../Controllers/Fight.lua` | `Fight.PAD_IDLE = false`: `idleAll` and the two tag handlers idle a pad's boss only while it is true (the retired pads' Boss_* templates are hidden by `BossVisuals.hidePads` and never drawn). `Fight._idleAll` for a check that turns it on. The path itself is unchanged | M6-PERFF-1 |
| `src/.../Controllers/BossVisuals.lua` | `V.whenWarm(model, fn)`: runs `fn` at once when the model's creature is warm, else queues it at the head of G2's warm queue (with the model's body type) and runs `fn` when the warm ends | M6-PERFF-2 |
| `src/.../Controllers/Base.lua` | a placed boss's first `halfIdle` waits for `whenWarm` (it stands in its rest pose meanwhile, about a second); a landing boss queues its warm | M6-PERFF-2 |
| `src/.../Controllers/Carry.lua` | the carried boss's `carryRock` and speed start through `whenWarm` (at once when it was just fought) | M6-PERFF-2 |
| `studio/review/Driver.lua` (+ the place's `HFB_ReviewLineDriver`, replaced with the same copy BuildReviewLine makes) | the line runs only while the player stands at it (Floor box + 20/40/20 studs, as Tutorial's test); away, each boss is stopped and its plate reads "- paused: nobody at the line -"; a creature's moves are warmed one creature at a time, nearest first ("- getting ready -"), before its first move | M6-PERFF-3 |
| `src/.../Controllers/Ambient.lua` | per-piece deadline with a running cost estimate per piece (a piece that would not finish waits and goes first next frame; one late by a whole interval runs anyway); a bucket is not started past the deadline; new stats `overFrames`, `pollPeakMs`, `pieceMaxMs`, `pieceMaxKind` (reset with `_resetPeak`) | M6-PERFF-4 |
| `studio/SetStreamingModes.lua` | `StreamingTargetRadius` 448 -> **384** (run in the place: 0 FAIL) | M6-PERFF-5 |
| `studio/checks/StreamingProbe.client.lua` | its "BossMoves is playing on all 6 Fixed pad bosses" row now expects 0 (the M2 probe; its review-line row still expects the M2 line of 6 and is stale) | M6-PERFF-1 |
| `studio/checks/PerfF.client.lua` | the probe (new) | |

Not changed: skyline meshes (rendered cost already under the spec; no lighter mesh prepared), lights flag, any decoration.

## Checks re-run (edit mode after the sync, then play)
| Check | Got |
|---|---|
| Sync | DevSync 209 files, every changed script compiles |
| SetStreamingModes | 0 FAIL (radius 384) |
| World / WorldHub / WorldZ1..Z6 / WorldSky | 39/0, 25/0, 20/0, 18/0, 20/0, 19/0, 19/0, 20/0, 14/0 |
| ContractM6 / MovesM6 / Ambient / FightBackFx (edit) | 42/0, **438/0**, **58/0**, 380/0 |
| Repo scans | guard 240/0 (PerfF added), skin 0, labels 0, streaming 0, nosteal 0, assets 558/558, analytics 0 |
| Play (GateAuto, stand-in store) | MovesM2Real/z3 28/0, FrogMoves 15/0, **Roam a 30/0 b 12/0 c 34/0**, **Base a 37/0 b 15/0**, FightBack a 16/0 b 14/0, c 22/2 then alone 24/0, c2 11/7 then alone 18/0, d 13/5 then alone 18/0, e 13/5 then alone 18/0 |
| Play (GateAuto, one session) | **MovesM3 z1-3 179/0, z4-6 179/0, global 13/0; FightBackFx z1z2 418/0, z3z4 418/0, z5z6 418/0, z1t0 402/0**; MovesM2Real/z2 28/0; FightBackClient/a 30/0; MovesM2Real/z5 26/2, alone 28/0, and 26/2 again when it ran beside a ZoneWalk |
| Play (run_script_in_play_mode) | MovesM2Real/z4z6 53/0 + 1 "hook left armed" (the World checks' `HFB_World*Log` attributes I left in edit mode; cleared before the next call); **ZoneWalk walk zones 1-3: 8.8 / 9.1 / 8.6 s, zones 4-6: 8.6 / 8.8 / 8.5 s, all PASS at radius 384** |

FightBack c2 / d / e: failed only after other calls in the same session (the order effect G1, G2 and M5 recorded for this file); each passed alone in a fresh
session. They are server-side checks; nothing server-side changed here.
MovesM2Real/z5, `z5_t5 defeat: the flop never goes under the pad`: lowest -0.139 / -0.140 studs (limit -0.05) in two busy sessions, a pass alone. No Moves file
changed here, so this is the sampled frame landing on the dip or not: the flop really goes 0.14 studs under the pad on some frames. Open for animator-vfx (lift
z5_t5's defeat lie, or sample the check at fixed times); not loosened.

## UNVERIFIED (two-device list)
- A real phone's frame time, memory and heat anywhere (always). The join on a phone: the template build is gone, what remains before the spawn is loading.
- A placed-boss plot at join (a profile with placed bosses): the hitch is gone in code, not measured. A carried boss after a rejoin mid-carry.
- Stream-out on a phone at 384 (pop-in at the gates, the hub when looking back from zone 1-3).
- Lights on a phone at a high automatic quality level.
- Shadow draw calls on screen (MicroProfiler), PERF-H's open row.

## Not run
ZoneWalk jump cases (no wall or collision changed), Fairness four/w1 (no fight file changed), PlayStop (standing rule), the rest of the G2 play list (no file they
measure changed), the M2 StreamingProbe / ReviewLineProbe client probes (stale since the line has 38 copies; their pad row was updated, not run).
A zone room's own triangles (<= 55k) were not isolated (the zone windows count everything in view: zone 1 mid 76-89k, zone 3 mid 65-84k).
The skyline: no lighter Hill_Mound / Mountain_Flat prepared (rendered cost already under the spec); `tools/blender/kit_m6b.py`'s kit_c path (decimate + relax)
is where they would come from if the orchestrator wants the modelled sum down too.

## End state
Play stopped; `Perf136 remove` + a sync (0 scripts left with the timing patch); probe, listener, GateAuto and TmpChecks gone (Gate cleanup PASS); DataStore keys
`m341`, `pf-1..7` deleted; `Rendering.QualityLevel` back to Automatic; edit camera Fixed; Workspace attributes `HussForBosses` only. In the place (not saved):
synced code, `StreamingTargetRadius` 384 (SetStreamingModes), `HFB_ReviewLineDriver` replaced with the new Driver. Lock released.

## ON-SCREEN LIST for the orchestrator (`computer` then `studio`; UNVERIFIED until looked at)
1. **Review line** (`HFB_SaveOff`, Play, `PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0, 4, 0))`): the plates read "- getting ready -" and the
   bosses start one after the other, nearest first (about one a second; a light stutter while they warm is expected, Studio only); hold / next prompts still
   work; walk back to the hub and return: they pause and resume.
2. **Hub at join**: from Play, the first seconds at the hub: no stutter once the character stands there.
3. **Streaming at 384** (desktop window, then 640x300): walk hub -> zone 3 -> back. At each gate the next zone is already there; from zone 1 and 2, looking back
   through the gate, the hub does not visibly pop in or out; from the hub gate, zone 2's far end shows through gate 2.
4. **Placed boss** (a profile with a boss on the plot; or place one): it stands still for about a second after it appears, then sways (halfIdle). No stutter.
5. **Ambient**: hub centre, the windmill, canopies and bunting still move smoothly (no visible stepping from the deadline change).

## Orchestrator's look (2026-11-30 06:56, desktop window)
- No visible stutter at the hub in the first 10 s after Play (stills, not a frame-time reading).
- Review line: FOUND the name and move plates missing (BillboardGui Size 0,0). Cause: `WorldLabel.new` run in edit mode binds its step to the edit
  camera and writes Size 0 when the camera looks away; that zero was saved at 06:10 and played. It was already so at the G2 look and I missed it.
  Fix (M6-ORC-REV): BuildReviewLine keeps StudsW/StudsH on each plate gui, the driver restores Size at start. Rebuilt, replayed: plates show
  "- getting ready -" on arrival, then moves; pause/resume on leaving not looked at.
- Items 3, 4, 5 (walk to zone 3 at radius 384, placed boss first second, ambient at hub centre): not looked at.
- Attributes cleared. Saved to Roblox 06:58:50.
