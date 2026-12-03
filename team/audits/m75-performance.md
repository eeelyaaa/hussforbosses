# M75-PERF: what M7.5 costs, against the M6 / M7 budgets (performance-optimizer `perf-m75`, opus, 2026-12-03)

Base: game repo `0ab13ba`, the place as saved at 00:35 (zone 7 held in `ServerStorage.FlagWorld.ZONE7`, no boss lab). One Studio turn,
00:42 to 00:53 PST, lock `perf-m75` checked before every MCP call. Read-only on `src/`: **no game code changed**.

## Method (same as M6 PERF-H / PERF-F and M7 PerfGiant, so the numbers compare)
- Edit mode: `studio/checks/PerfM75.lua` (new, Studio only) "static": counts of zone 7's held world by child, the ten templates, the bags,
  the move tables, the place totals. FlagWorld timing: `PreSaveFlagWorld.lua` with the proof (show ZONE7 + a Live-like reconcile + apply off),
  timed around the call. Cold move build: `Shared.Moves` cloned into a throwaway sibling per creature (destroyed), first `resolve(...,"walk")` timed.
- Play: `Perf136` "install" (timing wrappers on every Heartbeat / RenderStepped / BindToRenderStep, server listener with per-remote bytes and
  `Roam.simulate(120)`), then `PerfM75` "install" puts `studio/checks/PerfM75.client.lua` over the stock probe and
  `studio/checks/PerfM75Srv.lua` beside the listener (Stampede and Stat_power writes on request, RedPanda.tick bench, server-side Player
  attribute writes per name per 10 s). Phone profile (FxQuality 1, pets phone, Ambient touch + quality 5), Scriptable camera at eye height, FOV 70.
- Two play sessions: **on** (Studio default: ZONE7, RED_PANDA, BAG7 on) and **off** (`HFB_Flag_ZONE7/RED_PANDA/BAG7 = "off"`, the Live shape).
  Each: `HFB_SaveOff` set in its own call and read back, `HFB_AgentGuard` armed (1,785 s left), both read back by the helper's first line in
  play (`hooks true/<expiry>`); a fresh unsaved profile. The third session allowed was not needed.
- **Frame times are void**: the Studio window was unfocused, every window reads 66.7 ms (15 fps), the playbook's known trap. Counts,
  triangles, draw calls, attribute counts, bytes and ms of Lua per frame relative to each other stand. Single-call durations (a 328 ms
  frame inside one handler) stand.

## Numbers against the budgets
| Line | Budget (m6-plan) | Before (M6-F / M7 / flags off) | M7.5 measured (flags on) | Result |
|---|---|---|---|---|
| Place total parts | <= 11,000 | 8,113 Workspace (Live shape) | 8,953 with zone 7 shown (+840) | PASS |
| Zone 7 held world | n/a | 0 | 962 descendants (959 + 3 Configuration directives); **840 parts**: Region 659 (35 MeshParts, 3 mesh ids, 110 CastShadow, 14 Neon), EndWall7 46, Z6GateEnds 28, Hazard_7 35 (0 CastShadow), Z7Templates 72 | measured |
| Zone room world triangles | <= 55k a zone room | | ~23.7k modelled (`m75-world.md`); not isolated in play | PASS (modelled) |
| Loaded parts, hub gate | <= 6,000 | M6-F 5,454; off 5,475 | **5,555** (+80: the 72 Persistent template parts + the panda's pad boss) | PASS |
| Loaded parts, zone 7 room mid after a walk | <= 6,000 | zone 6 end (off) 2,260 | **3,069** | PASS |
| Triangles in view, hub gate | <= 300k | M6-F 76-80k; M7 85.2k; off **81.4k / 87.3k** | **92.9k / 93.3k** | PASS (+11.5k vs off, cause not isolated; M7 saw 5-10k drift between sessions at one spot) |
| Triangles in view, gate 7 looking into the room (3 roamers out) | <= 300k | off (end wall) 12.3k | **65.3k / 65.8k** | PASS |
| Triangles, zone 7 room (to the throat / on the stomp throat) | <= 300k | | 60.4k / 62.8k; 60.7k / 66.1k | PASS |
| Triangles, Stampede pack running (own pack of 3) | <= 300k | before the pack 67.5k / 67.6k | **72.8k / 78.4k** (+5.3k mean, +10.8k max: 3 x 3,648 = 10.9k, as the controller's header predicted) | PASS |
| Draw calls | <= 150 | M6-F max 101; M7 max 103; off max 97 | max **99** (scatter), 87-95 pack, 64-84 room | PASS |
| Shadow draw calls | <= 120 | phones at low quality 0 | 0 in every window (q1 phone profile) | PASS (q1) |
| Creature models | 5k to 13k by tier | | 3,256 (Munch Fern) to 10,380 (Rumble Rex); panda 4,448; all under cap (`m75-creature-models.md`) | PASS |
| Distinct mesh ids per zone | <= 6 | | Region 3 (the M6 kit's Frond_Fan, Trunk_Curve, Tuft); templates 72 MeshParts / 72 ids (one per creature group, as every zone's bosses) | PASS for the world |
| Textures | one atlas | | Z7Templates: **1 texture id** across 72 MeshParts; Region 0 | PASS |
| Move tables: tracks a frame (groups a move animates) | M6 worst | zones 1-6 worst 7 (z1_t2); key segments worst 265 (z6_t2) | zone 7 worst **8** (z7_t3, z7_t4b walk), key segments worst 156 | +1 group a frame on two creatures; PASS |
| Client scripts, all wrapped (15 fps, relative only) | 2 ms (M3) | off 1.46-1.92 ms; M7 1.84-2.71 | 1.86-2.09 ms; **2.38 with the pack** | same band as M7 (both 15 fps reads); the pack adds ~0.4 ms |
| `Stampede:RS` (pack running / scatter) | | 0 (no pack) | 0.115 ms a frame, max 0.28; scatter 0.040, max 0.49 | PASS |
| `BossMoves:HB` with the pack | | 0.45 before the pack | 0.69 (the three raptors walking) | +0.25 ms |
| `Hazards:RS` (client stomp drawing) | | 0.11-0.13 hub, off | 0.13-0.16 in zone 7 (0.149 on the throat, max 0.26) | +0.03 ms, PASS |
| Server systems total | | M6-F 0.063-0.083 ms a frame | **0.073-0.106 ms** a frame; `Hazards:HB` 0.022-0.031, `Roam:HB` 0.017-0.026, `Carry:HB` 0.003 | PASS |
| Roam, 7 zones | | off: 19 roamers; `simulate(120)` 28.1 ms, 135 sends, 21.6 KB | 22 roamers (z7 = 3); `simulate(120)` **34.6 ms, 151 sends, 24.7 KB** (+23% cost, +14% bytes); live 78-403 B/s a player after join | PASS |
| `RedPanda.tick` (one 4 Hz loop for ALL players, not one runner each) | | off: 0.0012 ms (loop not running) | 0.0053 ms a tick with 1 player (~0.021 ms a second); 8 players ~0.17 ms a second (estimate, linear) | PASS |
| FlagWorld at server start | | | show ZONE7 + Live-like reconcile + apply off: **103-105 ms** in edit mode (840 parts moved, 43 held, 18 shifted), once at start before players join | PASS |
| Bag 7 | BuildBags 16 a tier | tier 6 13 parts, worst 8 x 13 = 104 | **23 parts** (8 Neon, 0 CastShadow); worst 8 x 23 = **184** (+80) | Accepted: TEAM CALL M75-BAG7B-1 stands (see below) |

## Streaming and flags off
- Zone 7 streaming: Region **Nonatomic**, EndWall7 / Z6GateEnds Nonatomic, Hazard_7 **Atomic**, the ten templates **Persistent** (M2-34 rule for
  every Boss_*), radius 384, Opportunistic. Real walk zone 6 mid -> zone 7 room mid (MoveTo): **all 840 zone 7 parts were loaded at the
  first sample, z = 1395, 41 studs before gate 7**; loaded parts fell 3,854 -> 3,069 as the hub streamed out. No pop-in by count; the look
  of it is an on-screen check.
- Flags off on the client (`off` session): zone 7 parts 0, no `Z7Templates`, no `Hazard_7`, no `z7_*` or `sp_scrap` model anywhere in
  Workspace, ReplicatedStorage, ReplicatedFirst, StarterGui, Lighting or PlayerGui. One hit: **`Workspace.FlagWorld` exists**; its children
  were not listed by the probe. By `FlagWorld`'s rule it is the `ZONE7_TEASE` world (shown while ZONE7 is off; 25 parts in storage), not zone
  7 (inferred, not read). With flags on, the panda's `Boss_sp_scrap` sits on zone 1's Fixed pad (absent off, as `m75-setup.md` says).
- Sounds: 15 M7.5 keys. Five (`stomp_warn`, `stomp_foot`, `stampede_start`, `stampede_scatter`, `gate7_open`) are tier A, preloaded at join
  **only while ZONE7 is on**; the other ten build their pool on first use. Measured at join: 280 Sound instances on (pools 97) vs 274 off (91):
  +6 = the five tier-A pools (stomp_foot has two voices). PreloadAsync reports 104 vs 98. Studio's Sounds memory tag 119 vs 118 MB (the
  Studio process, not a phone).

## Network: attribute traffic
Counted on the server (every Player attribute write, per name, per 10 s) and on the client (every change received), both sessions:
- Idle in zone 7 with the flags on: **no attribute write at all** in 12 of the 13 windows; the join writes the Boost_ / Stat_ mirrors once.
- `Stampede` / `StampedeLostAt`: written at a carry's start and end only (code: `stampedeOnNewCarry`, `stampedeEnd`); measured 2 + 1 writes
  for one pack's start, scatter and clear.
- `CarrySpeed`: written only inside `publish`, which compares before writing and runs on carry state changes (code read; no carry was played).
- `PandaRun`: one write per run (every 45 s per panda owner) and one clear (code read; no panda was placed in play).
- `Stat_power`: written per accepted punch report (>= 0.66 s apart, so <= 1.5 a second a player); it existed before M7.5 (REL-HUD-2). M7.5
  adds only a reader (NameBoards' Power row). Stressed at 10 writes a second (55 in 6 s, ~7x the real maximum): client script ms unchanged
  (1.52 -> 1.46), and the row update itself is **0.0037 ms a change** (2 labels, 500-change microbench). It is not throttled and does not
  need to be: 8 players punching at the cap is ~12 changes a second, ~0.05 ms a second.
- **Nothing replicated every Heartbeat.** No finding.

## Findings, ranked
1. **HIGH (phones): a zone 7 creature's first move build is one 150-400 ms call, and the roamer can be created before its warm finishes.**
   Measured (desktop CPU, cold `Moves.resolve(bt, id, "walk")`): z7_t1 186, z7_t1b 153, z7_t2 255, z7_t2b 224, z7_t3 264, z7_t3b 226,
   z7_t4 308, z7_t4b 266, **z7_t5 398**, z7_t6 187, sp_scrap 145 ms. Older creatures share their body type's built set: z6_t6 0.6, z5_t5 1.0,
   z1_t2 1.8, z4_t4 0.4 ms; only z6_t2 (Kraken, its own layout) is in the same class at 295 ms. In play: one frame of **328 ms inside
   `BossVisuals:RS`** after the camera arrived at the stomp throat (on), and **212 ms** for zone 6 after a walk to its end (off: the Kraken case,
   already shipped). Cause (`Controllers/BossVisuals.lua` ~line 1422): the roamer loop queues `warmCreature` at `WARM_DIST` but calls
   `createBoss` at `CREATE_DIST` whether or not the warm has finished, and the created boss's walk resolves its moves inside RenderStepped.
   Zone 7 makes every one of its ten creatures (and the panda) a 150-400 ms first sight, where zones 1-6 had one. A phone CPU is several times
   slower (estimate): a 0.5 to 2 s freeze on first sight of each kind. Fix (owner: scripter, BossVisuals; animator-vfx to look at the pop-in):
   ```lua
   -- in the roamer create branch (if d < CREATE_DIST and ... then), first thing inside it:
   local row = Skin.creature(rec.c)
   if row and type(row.bodyType) == "number" and not Moves.isWarm(row.bodyType, rec.c) then
       warmCreature(rec.c, true) -- head of the queue; the roamer is created on a later frame, once its warm has ended
       continue
   end
   creates += 1 -- ... the existing create, unchanged
   ```
   and, so the wait is rarely seen, warm the zone's mix when the player enters the zone before it (`Zones.Entered` for zone n warms zone n+1's
   creature ids, `Config.Zones.mixRow`). Before/after check: the same teleport to the throat and a walk at the game's speed, `BossVisuals:RS`
   max under 20 ms. Not applied here: it changes when a roamer appears (a design-visible delay of up to a second), so it is the owner's call.
   Rule for the ZONE7 release gate: this fix, or the measured hitch on a real phone accepted by the manager.
2. **LOW: the ten zone 7 templates are Persistent on every client while ZONE7 is on** (72 MeshParts, 63,380 triangles as modelled, one atlas),
   wherever the player stands (seen at the hub gate: 72 zone 7 parts loaded). The same rule already holds the six zones' 274 template MeshParts
   (M2-34). Studio showed no change in `GraphicsMeshParts` (36 MB on and off). Keep; a phone's memory is the two-device list's.
3. **LOW: hub gate triangles +11.5k with ZONE7 on** (92.9k vs 81.4k off; M7 85.2k). Far under 300k; not isolated (the moved Big Bag, the
   persistent templates, roamer variance). No action.
4. **INFO: the Stampede pack costs +5.3k triangles (max +10.8k), +0.25 ms BossMoves, 0.12 ms Stampede:RS, a frame**, as the controller's header
   estimated; two far packs would add 2 x 2 x 3,648 = 14.6k more (estimate, not run with three players).
5. **INFO: bag 7 at 23 parts stays (TEAM CALL M75-BAG7B-1 confirmed by the numbers).** Worst case 184 bag parts (+80 over tier 6), outside
   WorldHub's 960 plot parts; the hub gate's loaded parts with eight tier-7 bags would be ~5,635 of 6,000 (estimate: 5,555 + 80). 0 CastShadow.
6. **INFO: zone 7 move tables animate up to 8 groups a frame** (z7_t3, z7_t4b) vs 7 for the worst of zones 1-6; key segments under the M6 worst.

## NOT RUN
- A real carry (CarrySpeed, Stampede from Carry), a placed panda (PandaRun, PandaMoves dash and slap), Big Stomp hitting a player: their
  traffic is from the code, their client cost not measured (the panda's dash runs a RenderStepped only during a dash).
- Server `Hazards:HB` in the off session (the listener lines of that session were not read before cleanup); on-session numbers above.
- Two or more players (far packs, eight boards): estimates only.
- Isolating zone 7's own world triangles in view (the room windows count everything in view).

## UNVERIFIED (two-device list: real phone and console)
1. Frame time and freeze on first sight of each zone 7 creature, on a mid phone: walk zone 6 -> zone 7 at normal speed, MicroProfiler or
   the Developer Console's frame graph; then a respawn or teleport into zone 7. Pass: no frame over 100 ms. (Finding 1.)
2. Memory on a phone with ZONE7 on vs off at the hub (Developer Console > Memory, `GraphicsMeshParts`, `Sounds`, total), 60 s each.
3. Frame time in zone 7's room with the Stampede running and Big Stomp drawing (phone, low graphics), 30 s.
4. Pop-in walking from zone 6 into zone 7 on a phone at radius 384 (eye on the skull cliff and the ribcage).
5. Console: the same walk and room on an Xbox (frame pacing at 30/60), gamepad only.
6. Audio on a phone: the five tier-A M7.5 sounds play on time at their first use (stomp warning ends at the foot).

## On-screen checks owed (orchestrator, `computer` then `studio`; UNVERIFIED until looked at)
1. Walk zone 6 -> zone 7 (desktop window, then 874 x 402): no visible pop-in of the room, cliff or ribcage at gate 7.
2. Teleport (`PivotTo`) to the stomp throat with ZONE7 on: note the stall when the first zone 7 roamers appear (Finding 1), before and after the fix.

## End state
Play stopped (mode `stop`). `PerfM75` "remove" + `Perf136` "remove" + a sync (276 files, 0 scripts left with the timing patch); probe, listener
and helper gone; DataStore keys `m341` and `m75srv` deleted; Workspace attributes `HussForBosses` only (the three flag hooks, SaveOff and
AgentGuard cleared); no `Workspace.FlagWorld`, no ReviewLine (lab), no TmpChecks, StarterGui 0, SoundService 0; the throwaway Moves clones gone.
`PreSaveFlagWorld`: 3 passed, 0 failed (**SAFE TO SAVE**). The manager's profile: backed up as `ProfileBackups/player_28683760_m75perf_2026-12-03`,
`HFB_Studio_Players/player_28683760` UpdatedTime **1796273904519 before and after**, ProfileGuard verify **PASS live equals the backup**.
Place not saved, nothing committed. New files (Studio-only probes): `studio/checks/PerfM75.lua`, `PerfM75.client.lua`, `PerfM75Srv.lua`.
