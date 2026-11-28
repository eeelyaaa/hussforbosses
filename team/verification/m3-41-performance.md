# M3-41 performance: first measurement and the M5 budgets

Agent: performance-optimizer (`perf-m341`, opus), 2026-11-28. Spec: `requirements/m3-performance.md`, W2-C in `requirements/m3-close-plan.md`.
Script: `studio/checks/Perf136.lua` (+ `Perf136.client.lua`, `Perf136Srv.lua`), switch `HFB_PerfMode` (`test-hooks.md`).

## Method and its limits
- Studio desktop, one play client, focused (mean client dt 16.67 ms in every window, so frame-based numbers are real 60 fps
  numbers, not the 15 fps background trap). **Studio is not a phone.** What transfers: instance, part, triangle, draw-call,
  emitter and UI counts, bytes sent, and per-frame script work as a ratio. What does not: FPS, frame time, memory, heat.
- Synced `src/` at 06:37 (everyone's files at that time), then edit mode `static` counts, then one ~7 min play session:
  `hub_idle` 15 s; `plots_phone` / `plots_desk` 12 s each with **136 boss clones** (the six real bosses repeated, made by
  `BossVisuals.make`, on all 8 plots x 17 spots), **8 carried clones** and **8 owners x 3 followers** through `Pets.seam`
  (7 fake owners); `zone_phone` / `zone_desk` 12 s each in zone 1 with four roamers forced to z5_t5 / z6_t6 (auras);
  `ui`; then **300 s walking hub -> zone 6 -> hub** with a sample every 30 s. Phone = `HFB_FxQuality 1` + `Pets.seam.setPhone(true)`.
- Script time: every `RunService.Heartbeat/RenderStepped:Connect` and `BindToRenderStep` in the synced client and server
  scripts was wrapped with an `os.clock` timer **in the place only** (26 client sites, 6 server), restored by a sync
  after (checked: 0 patched scripts left, probe and listener gone, no `HFB_` attribute left, `HFB_SaveOff` was on).
- Network: server `Net.fire/fireAll/fireNear` wrapped, bytes by Systems/Roam's wire estimate x recipients. Remotes fired
  around Net (direct `:FireClient`) are not counted. Client `DataReceiveKbps` reads 0 on Studio loopback (useless).
- Limits: 1 real player (8 players' plots, carries and pets are client stand-ins: their render cost is real, their
  network and server cost is extrapolated); the 136 clones stand still (no richer idle on them: BossMoves animates only
  the nearest); no real fights ran on the server (Roam.simulate covers the roam server's own fight holds); screens other
  than the HUD are built when opened and were not opened.

## Budget table (target = team budget for a mid phone, set here; Roblox publishes no mobile numbers)
| Line | Target (M5 budget) | Measured | Verdict |
|---|---|---|---|
| World parts (edit mode) | <= 6,000 | **6,000** game world (Zones 2,501, Hub 2,186, Plots 1,312, Sight 1) + 116 dev-only (StudProof 48, ReviewLine 67) = 6,118 | AT LIMIT (remove dev-only before release) |
| Meshes / unions / textures | - | 77 MeshParts (46 unique ids), 0 unions, 0 SurfaceAppearance; 5,802 Plastic | PASS |
| Shadow casters | small, distant off | 5,973 of 6,118 parts cast shadows (floors included) | WARN |
| Scene draw calls | <= 150 | 26 to 104 (hub 41, plots 62/67, zone 52/101, roam peak 104) | PASS (instancing works) |
| Shadow draw calls | <= 120 | 24 idle; **158 plots phone, 196 plots desktop**; roam peak 139 | FAIL at the hub with full plots |
| Triangles in view | <= 300k (phone) | hub 33k; zone auras 64k phone / 172k desktop; roam peak 240k; **plots with 136 placed 763k (phone) / 778k** | **FAIL** at the hub with full plots |
| Triangles per boss model | <= 2k | about 4.6k a placed boss ((763k - 33k) / 160 models; estimate) | FAIL |
| Client script per frame (desktop) | <= 2 ms (about 8 ms on a phone) | idle 0.43; plots 0.81 / 0.93; zone 0.96 / 0.99; roaming 0.63 to 1.05 ms | PASS |
| Worst single handler | <= 2 ms | BossVisuals RenderStepped max **3.44 ms** (roamer clone creation, 2 a frame) | FIXED (1 a frame), re-measure |
| Top handlers (roaming mean) | - | BossMoves HB 0.19 to 0.33, BossVisuals RS 0.12 to 0.34, Hazards RS 0.16 to 0.19, Pets RS 0.28 (phone) / 0.47 (desk) at 24 followers | PASS |
| Auras on a phone | <= 2 full, <= 40 particles | 2 full + 1 lite, 3 emitters, 30 particles (desktop 4 full, 60) | PASS |
| Pets drawn | phone 12 + 4 plot | 16 active phone, 28 desktop (24 + 4) | PASS |
| Live emitters (all) | <= 12 | 3 to 9 | PASS |
| HUD UI | <= 600 instances, <= 100 UI draw calls | HussHud 435 instances, 51 images; UI2D 51 draw calls; every ScreenGui enabled 81 | PASS (screens UNVERIFIED) |
| Server Heartbeat | 60 Hz, our Systems <= 2 ms | 16.67 ms mean, max 19 to 22 ms after start; Systems 0.055 to 0.073 ms a frame (Hazards 0.02, Income 0.02, Roam 0.01) | PASS |
| Roam server cost | - | Roam.simulate 120 s of 30 roamers + holds: 21 ms in total | PASS |
| Zones.Roam per player | <= 1 KB/s | 258 to 588 B/s, mean about 420 B/s (contract estimate 190 B/s = 1.5 KB/s / 8, so about **2.2x**); join set about 10.6 KB in the first 10 s | PASS |
| All of Net s2c per player | <= 5 KB/s | steady 0.30 to 0.55 KB/s (Zones.Roam is 90 to 100%); 1.6 KB/s in the join's first 10 s | PASS |
| 8 players | server upload <= 50 KB/s | about 3.6 KB/s upload (8 x 0.45, extrapolated); a client still about 0.45 KB/s plus others' fireAll rows (Pets.Followers 0.1 KB per change) | PASS (extrapolated) |
| Client memory, 5 min roaming | no sustained growth | Studio's whole-process numbers (6.9 GB total) do not transfer. Deltas over 300 s: Gui +4.0 MB, BaseParts +4.7 MB, Instances +1.5 MB, LuaHeap +32 MB (Studio-wide). Workspace instances return to 7,450 each time no roamer is drawn (no instance leak) | WATCH, device check |
| Streaming | radius fits the world | on; target 1,024 / min 64, PauseOutsideLoadedArea; the world is 701 x 1,357 studs, so from the hub almost everything is streamed in. Hub is a Folder (parts stream singly), zone pieces Atomic, plots Atomic, bosses Persistent | WARN (little saved) |
| Lighting | phone fallback | GlobalShadows on, Bloom, DepthOfField, SunRays, Atmosphere (ZoneLighting has the phone fallback) | UNVERIFIED on a phone |

## Ranked fixes (expected gain on a weak phone)
1. **Placed bosses at the hub: 763k triangles, 158 to 196 shadow draw calls.** Base draws every placed boss on every
   streamed plot with no distance or count budget, and plots are Atomic and inside the 1,024 radius, so 136 placed
   is the real worst case.
   a. `Controllers/Base.lua` (scripter): draw other players' placed bosses only within about 120 studs of the camera
      and at most about 40 nearest (own plot always), the rest not drawn. Expected: -50 to -75% triangles at the hub
      (to about 200k to 350k). Not my file; routed.
   b. Voxel builder (`tools/blender/`, modeler-3d or tech-lead): drop interior faces and merge coplanar faces of the
      cube meshes. Expected: about 4.6k to under 2k triangles a boss (estimate; voxel bodies are mostly hidden faces),
      which helps roamers, carried and pets too.
   c. Shadows off on placed bosses beyond about 60 studs (art-director call: a look change). Expected: shadow draw
      calls about halved at the hub.
2. **Shadow casters**: `CastShadow = false` on flat floor cells and ground plates (hub Floor 1,230, plot grounds, zone
   floors) in the build scripts. They lie on the ground, so no visible shadow is lost. Expected: shadow pass cost down
   (count not measured per part); a builder change plus a re-run of BuildHub/BuildPlots/BuildZones (builder; not applied:
   the builder is mid look-fix in the place).
3. **BossVisuals roamer creation** spikes (3.44 ms desktop, maybe 10 ms or more on a phone when walking into a zone):
   APPLIED `MAX_CREATES_PER_FRAME` 2 -> 1. Next: pool roamer clones per creature instead of Clone/Destroy at
   190/240 studs (Roblox docs, "Improve performance": pool NPC models), scripter.
4. **Streaming radius**: `StreamingTargetRadius` 1,024 -> 512 would leave zones 4 to 6 unloaded from the hub (behind
   40-tall gate walls) and cut loaded parts by roughly a third to a half in each place. Risk: landmarks (49 to 57 tall)
   seen over the walls would pop; needs an art-director look and the client's stream-tolerance checks. Not applied.
5. **Dev-only parts**: remove StudProof (48) and the review line (67, `RemoveReviewLine.lua`) before release (world at
   6,002 -> 6,000 game parts and 116 fewer instances to stream).
6. Not needed: `FLOOR_CELL` 16 (-900 parts) does not move the measured limits (draw calls are 26 to 104 thanks to
   instancing; the floor's triangles are about 15k). Keep 8 (the manager liked it); keep it as the lever if a part
   budget is ever the limit. Roam payload packing: not worth it at 0.42 KB/s (would halve 0.4 KB/s).

## Changed by this task
- `src/StarterPlayer/StarterPlayerScripts/Controllers/BossVisuals.lua`: `MAX_CREATES_PER_FRAME` 1 (was 2). Re-run
  `studio/checks/RoamClient.lua` after the change: 16 PASS lines (full set, zones 1 to 6 drawn with tag, ring and
  position within 0.13 stud, at most 12 walkers, FIGHT label, keyboard/gamepad/touch start, held roamer), no FAIL
  (the run stopped at 44 s, before the probe's last `DONE` line). The 3.44 ms spike is not re-measured.
- New: `studio/checks/Perf136.lua`, `Perf136.client.lua`, `Perf136Srv.lua`; `team/test-hooks.md` row `HFB_PerfMode`.

## UNVERIFIED: the manager's phone (test plan)
Published or Team Test build, the weakest phone at hand, battery saver off, 10 minutes:
1. Join; open the Developer Console (chat `/console`): Memory tab, note PlaceMemory total, GraphicsMeshParts,
   GraphicsTexture, Gui, LuaHeap at join.
2. Stand in the hub facing the plots (best with friends whose plots are full; else note how many bosses are placed):
   note FPS (Shift+F5 on a keyboard device, else the console's Client stats) and whether it stutters.
3. Walk hub -> zone 6 -> hub twice; note FPS when entering each zone (the roamer creates) and near tier 5/6 roamers.
4. Open every screen (Shop, Upgrades, Pets, Rebirth, Settings, Bag, Spin) three times each; memory again.
5. After 10 minutes: memory again (growth over 50 MB = a leak to chase), phone heat, any crash or freeze.
Pass: 30+ FPS at the full hub, 45+ in zones, no sustained memory growth, no heat complaint.

## Not seen
FPS, frame time and memory on any phone; the device emulator's frame time (the emulator changes the viewport, not the
CPU or GPU); 8 real players; real fights on the server; screens other than the HUD; richer idle on 136 placed bosses
(they stood still); `Stats.DataReceiveKbps` (0 on loopback).
