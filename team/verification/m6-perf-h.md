# M6-PERF-H: hub performance after the redecoration (performance-optimizer, opus, 2026-11-30)

Measured in real play in Studio (`studio` lock held as `perf-m6hub`, then released), build fb4fe9b + the uncommitted tree, after a sync.
Studio PC rendering, not a phone. Method as M5 PERF-1 (`m5-g3-gate.md` section 5): `Perf136` install (timing wrappers on every
Heartbeat / RenderStepped / BindToRenderStep in the synced scripts + the `Perf136Srv` listener, its Titan forced in zone 1), phone
profile (FxQuality 1, pets phone, tutorial off), camera Scriptable at eye height, FieldOfView 70. Ambient told it is a phone
(`_override.touch = true`, `_override.quality` = the session's level). Two sessions: Studio `Rendering.QualityLevel` **Level01**
(q1) and **Level05** (q5), set in edit mode before play (it held: q1 drew 0 shadow calls, q5 drew shadows). Every play session:
`HFB_SaveOff` on, `HFB_AgentGuard` armed (1,740-1,800 s left), a fresh temp profile; the manager's profile never loaded.

New probes (Studio only, never ship): `studio/checks/PerfHub.client.lua` (per spot: 6 s with `LIGHTS_ON_TOUCH` false, 6 s with it
true, 4 s with every Hub/Plots MeshPart hidden on the client = the kit's share; then a real walk hub gate -> zone 1 mid -> zone 3
mid), `studio/checks/PerfHubShadow.client.lua` (shadow draw calls by group). Spots: hub gate (206, 222) down the lane; hub centre
(206, 130) towards the gate; back-row plot 5 (228, 104) looking into the plot (240, 6, 60).

## Frame time: what the numbers mean
- **q1 session: INVALID.** Every window read mean 66.67 ms (15 fps): the Studio window was not focused (the playbook's known trap).
  Its counts, triangles, draw calls and memory stand; its frame times and per-frame script ms do not.
- **q5 session: 60 fps cap.** Mean 16.66-16.67 ms in every window, so the numbers below only say "no hitch on a PC at vsync".
  They say nothing about a phone's frame time (UNVERIFIED, two-device list).

## The table (q5 unless marked; M5 = PERF-1 / G5 numbers for the same spot)
| Line | Hub gate | Hub centre | Plot 5 (back row) | M5 (gate / centre) | Budget | Result |
|---|---|---|---|---|---|---|
| Frame time median / p95 / worst (ms) | 16.65 / 18.25-18.63 / 20.4-21.3 | 16.69-16.76 / 18.1-18.4 / 18.8-20.3 | 16.65 / 17.8-18.2 / 18.9-19.6 | not measured | phone 45 fps | PC at cap; **phone UNVERIFIED** |
| Loaded parts (StreamingEnabled, radius 448) | **5,823** (q1 5,818) | 5,821 (q1 5,819) | 5,807 | 6,142 / 5,851 | <= 6,000 | **PASS** (H27 closed). Includes ReviewLine 182 (Persistent): G1's removal takes it to about 5,640 |
| Triangles in view mean / max | 46.2k / 46.7k (q1 44.6k) | **86.2k / 87.4k** (q1 83.9k / 85.0k) | 29.7k | 46.2k / 34.5k-37.6k | in view <= 300k; hub world <= 70k (plan M6-PL-3) | 300k **PASS**; hub world 70k **FAIL at the hub centre by ~17k** |
| of which kit meshes (hidden-kit window) | ~1.7k | **~44.5k** (41.7k without) | ~11.9k (17.8k without) | n/a | hub kit total 110k (builder's sum 107,942) | the 110k total holds; what the camera sees of it is 44.5k at most |
| Draw calls mean / max | 51 / 52 | 57 / 61 (no kit: 33) | 20 / 21 | 40 / 34 | <= 150 | **PASS** (+11 / +23 vs M5: the kit costs ~24 draw calls at the centre) |
| Shadow draw calls | 28-44 (q1 0) | 18-56 (q1 0) | **9 to 152** over four sessions (q1 0) | 32 / 10-21 | <= 120 | **UNSTABLE**, see below. Phones at low quality: 0 |
| UI 2D draw calls | 71-76 | 71 | 71 | 64-88 | n/a | same |
| Client scripts ms/frame (all wrapped) | 1.10-1.39 | 1.10-1.14 | 0.75-0.77 | 0.81 / 0.58 | 2 ms (M3) | PASS; biggest is **BossMoves:HB 0.45-0.72** (M6 MO-1, not the hub) |
| Ambient controller | wrapper 0.071-0.074 ms/frame; own avg 0.071-0.077, peak 0.29 | wrapper 0.100-0.102; own avg 0.101-0.105, **peak 0.36-0.42** | wrapper 0.100-0.105; own avg 0.102-0.108, **peak 0.36-0.44** | n/a | avg cap 0.4 (K3); deadline 0.32 | avg **PASS** (a quarter of the cap); the per-frame deadline is overshot by up to 0.12 ms on some frames (14 breaks in ~100 s, squeeze stayed 0): it checks the clock every 8 pieces |
| Ambient pieces | 116 movers, 0 refused; near/mid/far 8/22/18 | 23/24/26 | 14/26/34 | n/a | <= 75 logical a place (A-3) | as B-HUB measured |
| Client memory by tag (MB) | GraphicsMeshParts 20, GraphicsTexture 79, GraphicsParts 6, BaseParts 71, Instances 127-132, Gui 76-156, Sounds 28 | same | same | process 5,995 | flat | flat hub -> zone 3 (BaseParts 71 -> 74). **These tags are the Studio process (edit + play DataModels), not a phone** |
| Server systems | 0.063-0.074 ms/frame, heartbeat 16.67 ms | | | 0.066-0.083 | | PASS |
| Place total parts (edit mode) | 8,236 (Hub 2,446, Plots 952, Zones 4,518, ReviewLine 178, Skyline 139) | | | 8,641 | <= 11,000 | **PASS** |

## Zone rows (audit A5): after a real walk from the hub gate, stream-out state stated
`StreamOutBehavior = Opportunistic`, `StreamingTargetRadius 448`, `PauseOutsideLoadedArea`, as shipped. MoveTo at the game's WalkSpeed,
no teleport (zone 1 mid 3.6 s, zone 3 mid 13.3 s). **Zone 1 is not rebuilt yet** (B-Z1 in flight): these are pre-redecoration zones.
| Place | Loaded parts | Hub / Plots still loaded | Triangles / draw calls (Custom camera, Titan forced in zone 1) | Result |
|---|---|---|---|---|
| Zone 1 mid | 6,254 (q1 6,261) | 2,446 / 1,016 (nothing out yet) | 172.8k / 179.6k, 125 / 131 | **FAIL** (M5 6,560). Draw calls 131 of 150: the zone 1 creatures + Titan, for PERF-F |
| Zone 3 mid | 7,045-7,058 | **2,006 / 864: stream-out happens** (440 hub + 152 plot parts let go) | 118k / 141k, 106 / 119 | **FAIL** (M5 7,519) |
| Zone 3, 15 s later | 7,055 | unchanged | | still over: Opportunistic let go of the far hub only |
So stream-out is real in Studio now (M5 never saw it), but only for what is past 448: zone 3 holds zones 1-5's walls. The zone budget is
PERF-F's with the zone builds; on a phone it stays on the two-device list.

## Shadow draw calls: not driven by the hub build
Plot 5 read 149-152 (q5 session, after the other spots), 143-150 (a second session at Automatic quality), 9-10 (a session where plot 5
was the first spot, 13 s after join) and 30 (q5, 8 s settle). Turning CastShadow off on this client for **every** caster in
ReviewLine (172), Skyline (0), Zones (366), Hub (158) and Plots (144), 4 s apart, did not lower it (30 -> 35-43: a toggle redraws the
shadow map). Stopping all ambient motion (Reduced motion) did not lower it either (143 -> 150). So the count follows the engine's
shadow-map update state, not the number of casters the build added; no settings cut on the build would move it. **On a phone at low
graphics it is 0** (q1). Recorded as UNSTABLE, not FAIL against the build; PERF-F should read it on screen with the MicroProfiler
(the orchestrator, `computer` + `studio`) at plot 5 for 30 s.
Note for the builder (no budget needs it): the six lawn canopies both sway (`HFB_AmbSway`) and CastShadow, against the plan's own
line "all moving pieces CastShadow false"; the measurement shows no cost from it.

## LIGHTS_ON_TOUCH: stays **false** (TEAM CALL M6-PH-1)
Measured: with the flag true, 6 of 18 lanterns lit at q5 (the 6 nearest within 90 studs), draw calls 50 vs 51 and 54 vs 57, Ambient
0.074 vs 0.071 ms, frame median unchanged; at q1 the controller's own rule (saved level 1-3) kept them off even with the flag true
(lightsAllowed false, 0 on). So the CPU and draw-call cost is nil on a PC. What a PointLight costs a phone's GPU per pixel is not
readable in Studio, phones on automatic quality count as allowed, and the Neon lamp balls already glow. Keep false; flip it only
after the two-device check reads a real phone at the hub with the flag on and off (same spot, 30 s each).

## Cuts applied
None. The only budget line that fails is the hub's world triangles at the centre (87k vs 70k), and no pure setting was proven to
lower it: CastShadow does not touch triangles (and the shadow test above showed no gain), and RenderFidelity on the kit meshes changes
the near silhouettes and its effect on `SceneTriangleCount` was not measured. Nothing in FillKit, Dressing or BuildHub/BuildPlots was
changed.

## Cuts proposed (for the orchestrator; none applied)
1. **KIT-1c re-export of the two repeated pieces** (keeps every piece, needs a look): `Flower_Heads` 680 -> <= 200 triangles (52 in
   the hub incl. planters) and `Blob_A` / `Blob_B` -> <= 300. In view at the hub centre the kit is 44.5k: this takes it to about 18k
   and the centre to about 60k (under 70k). Owner modeler-3d + builder; a re-import (ids change in `Dressing.kit`).
2. Or: `RenderFidelity = Performance` on `Flower_Heads` and `Bunting_Run` in `FillKit` (a setting) with a before/after
   `SceneTriangleCount` read and a look at 10 studs, before keeping it.
3. Or accept 87k: triangles in view stay far under 300k and draw calls under half the cap; the 70k line was set before the round
   kit was priced. The manager-facing cost is only on weak phones (two-device list).
4. Removes visible pieces (orchestrator only): H-5 kerb beds every second one (about -7.5k, the spec's own lever).
5. Zone loaded parts (6,254 / 7,055) and zone 1's 131 draw calls go to PERF-F with the zone builds; `BossMoves:HB` (up to 0.79 ms
   a frame, the biggest client cost) to MO-1 / PERF-F.

## UNVERIFIED (two-device list)
A real phone's frame time, memory and heat at the hub gate, centre and plot 5 (ambient on); lights on vs off on a phone; shadow calls
on screen (MicroProfiler); zone loaded parts and stream-out on a phone.

## End state
Play stopped; `Perf136 remove` + a sync (0 scripts left with the timing patch); probe and listener gone; DataStore key `m341`
deleted; `Rendering.QualityLevel` back to Automatic; Workspace attributes `HussForBosses` only (HFB_SaveOff, HFB_AgentGuard,
HFB_FxQuality and the Titan hooks cleared). ReviewLine untouched. Place not saved, nothing committed. Lock released.
