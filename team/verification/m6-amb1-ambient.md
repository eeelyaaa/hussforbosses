# M6-AMB-1: the ambient life controller (animator-vfx, 2026-11-29)

The manager said the map has "no life". This is the motion: a client-only controller that animates the pieces the builders tag.
Written without Studio (no lock taken). Nothing here has run: every row is UNVERIFIED until the wave gate runs the check and the probe.

## Files
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Ambient.lua` (new). `AUTO_START = true`, so `Main.client.lua` starts it with no edit (the loop at its line ~217 starts every new Controllers module that sets it). **No patch is needed in anyone else's file.**
- `src/ReplicatedStorage/Shared/Config/Ambient.lua` (new; `Config` reads every child module, so `Config.Ambient` appears by itself).
- `studio/checks/Ambient.lua` (edit-mode check, stand-in tagged parts in `Workspace.HFB_AmbCheck`, destroyed at the end).
- `studio/checks/AmbientProbe.client.lua` (real-play client probe).

## How it works (one paragraph)
One `Heartbeat` connection. Pieces come and go with `CollectionService` added/removed signals (streaming-safe); pivots, hinges,
pre/post CFrames, child Textures/emitters/lights and part lists are cached when the tag fires. A piece sits in a distance bucket,
read round-robin 48 at a time (a camera jump over 40 studs re-reads all): near < 45 studs updates 15 times a second, mid < 85 at 8,
far < 120 at 4, beyond that it rests where it is. A hard per-frame deadline `BUDGET_MS` 0.32 covers the whole controller; leftover
work carries over (round-robin cursors, so nothing starves); at most 80 pieces move a frame, nearest bucket first. If the deadline is
hit in 30 of 60 frames the far bucket stops, then the mid bucket (`stats().squeeze` 1, 2); three clean windows lift it. No tables are
made in a frame (CFrame/Vector3 temporaries only). Reduced motion (`Feel.options().reducedMotion`) or `BossFx.level() == 0`: every piece
goes back to its built pose, emitters and lights are disabled; read every 0.5 s. Lights: the spec 2.6 rule exactly (FxQuality above
lowest, saved graphics level not 1 to 3, within 90 studs, the 6 nearest, touch only when `Config.Ambient.LIGHTS_ON_TOUCH`, which
starts `false`; PERF-H flips it). The controller forces `Shadows = false` on every tagged light.
Refused with one warning per reason (counted in `stats().rejected`): Bob/Spin/Path on a part that is `CanCollide` or not `Anchored`
(it could move into the walk path); Sway needs `Anchored` only (it turns about a hinge by at most 8 degrees); a second moving tag on
one instance; a Path with no valid `Path`; a `line` with no `Span`; an Emit with no emitter inside; a Light with no PointLight inside.
Wrong numbers are clamped (Config `MAX_*`): never trusted.

## The tag contract for the builders (tag -> instance shape -> attributes)
All moving pieces: **Anchored, and CanCollide = false for Bob, Spin and Path** (Sway may keep collision). An instance is a `BasePart`
or a `Model` (Atomic, <= 20 parts; the whole model moves with `PivotTo`). Missing attributes fall back to Config defaults; the
"required" column is what the controller cannot guess.

| Tag | Instance | Attributes (units) | Required | Motion / notes |
|---|---|---|---|---|
| `HFB_AmbSway` | part or model | `Hinge` Vector3 world, `Axis` Vector3 unit, `Deg`, `Period` s | none: Hinge defaults to the top centre of the piece, Axis to world X, Deg 5, Period 2.4 | angle = Deg x sin(2 pi t / Period + phase), phase = (Hinge.X + Hinge.Z) mod Period; Deg clamped to 8 |
| `HFB_AmbBob` | part or model | `Amp` studs, `Period` s | none (0.5, 4) | up/down about the built position; Amp clamped to 3 |
| `HFB_AmbSpin` | part or model | `Pivot` Vector3 world, `Axis` Vector3 unit, `DegPerSec` | none (built position, world Y, 20) | steady turn about the axis through Pivot; clamped to 180 |
| `HFB_AmbPath` | part or model; its **front is -Z** (the critter faces its way of travel) | `Path` string, `Home` Vector3 world, `Radius`, `Speed`, `Span` Vector3 (line only), `Pause` s | `Path` (circle / flutter / hop / line / jump); `Span` for line; `Home` defaults to the built position (set it for circle: it is the centre) | circle: ring of Radius about Home at Speed, facing the tangent, bob 0.5. flutter: wanders inside Radius, jitter 1 stud, turns. hop: stays at Home, 0.4 hop and a quarter turn every Pause +/-50%. line: Home to Home+Span and back, Pause at each end. jump: arc 2.5 high, 3 long every Pause +/-50%, **Transparency 1 between jumps** (the controller hides the parts and restores their built Transparency); put the piece at Home, visible, as built |
| `HFB_AmbFlow` | a `BasePart` with a child `Texture` named `Flow` | `SpeedU`, `SpeedV` studs/s | `Flow` child (none: no work) | scrolls `OffsetStudsU/V`, wrapped in the texture's tile |
| `HFB_AmbFlicker` | part or model (Neon parts) | `Low`, `High` Transparency 0..1, `Hz` | none (0, 0.5, 1) | Transparency steps between Low and High, 2 steps per cycle |
| `HFB_AmbEmit` | invisible 1x1x1 `BasePart` holding one `ParticleEmitter` (any depth) | `Range` studs | the emitter | the emitter's `Enabled` follows "camera within Range" (it is set false at tag time); builders may leave it either way |
| `HFB_AmbLight` | `BasePart` holding one `PointLight` | none | the light | built `Enabled = false` (the controller sets it anyway); rule above |
| `HFB_AmbSound` | not mine (audio, AU-2) | | | ignored here |

Counts the spec caps (builders): lights hub 10, plot 1, zone 6; emitters at most 2 an area, summed Rate 20 or less; models 20 parts at most.
If the Ambient controller is not running (no tag handled) every piece simply stays at its built pose, so the build looks right either way.

## Gate runs (expected counts)
1. `require(game.ServerStorage.DevSync:Clone()).run("checks/Ambient.lua")` in edit mode, `studio` lock held, after a sync. Expect the last line `Ambient: N passed, 0 failed` (about 55 rows; 0 failed is the pass). Rows: config, sway (peak angle, hinge fixed, clamp), bob, spin (model), five path modes, flow/flicker/emit/Reduced, buckets and update rates, the lights rule (9 rows), Reduced and FxQuality 0 restore, streaming in/out/destroyed, refusals, cost x2 (spread over the map; all within 40 studs), nothing left behind. The refusal rows print `[HFB] Ambient: ... refused` warnings on purpose.
2. `studio/checks/AmbientProbe.client.lua` in play mode (install as `StarterPlayerScripts.HFB_AmbProbe`, guard line stripped, then `workspace:SetAttribute("AmbProbe","run")`; remove it after). Reports `amb_hub`, `amb_z1`, `amb_red` through `Profile.TestReport`. **Needs B-HUB and B-Z1 built and the kit placed**: with nothing tagged `*_tracked` and `*_moves` FAIL by design. Expect 5 rows per place + 2 for Reduced, all ok.
3. Repo scans (rule 7), run 2026-11-29 on the tree with my files: `check_guard` 0 without the guard (177 scripts); `check_skin` 0 hits; `check_streaming` 0; `check_labels` 0 problems; `check_nosteal` 0 hits; `check_analytics` 0 problems; `check_assets` 298 ids, 2 missing (`Sounds.lua:159-160`, 9046515443 and 9046513297: not mine, from the audio work).

## On-screen list for the orchestrator (hooks; nothing looked at yet, all UNVERIFIED)
Play mode, phone profile (874 x 402) and a desktop window:
1. Hub, camera down the lane: canopies and banners sway, windmill (zone 1) sails turn, birds hop and circle, butterflies flutter; nothing jitters or pops when walking away and back (pieces freeze past 120 studs, they must not snap back).
2. Zone 1: pond fish jump and disappear between jumps, ripple scrolls on water, lantern/flame flicker where tagged.
3. Settings > REDUCED MOTION on: everything stops at its built pose within a second, no particles, no lights; off: it starts again.
4. FxQuality 0 (`workspace:SetAttribute("HFB_FxQuality", 0)`): same as Reduced motion for the map.
5. Lights: with `LIGHTS_ON_TOUCH` false a phone shows Neon glow only; desktop at graphics level 5+ shows at most 6 lit lanterns near the camera. PERF-H decides the flag.
6. Walk through and under a Sway canopy, past a hopping bird and a crab line: nothing shoves the character (Sway only collides when the builder left collision on).
7. Frame cost: the `amb_*_cost` rows (window average <= 0.4 ms, peak <= 1.5 ms) and the check's two cost rows. Desktop edit-mode figures say nothing about a phone: PERF-H should read `Ambient.stats().avgMs` on the phone profile.

## UNVERIFIED
Everything: no Luau parser here, no Studio run. The performance numbers (0.4 ms cap) are asserted by the check and probe, not measured. The jump piece's hide/show, the flow texture wrap and `UserGameSettings.SavedQualityLevel` (read with pcall; 0 = automatic counts as allowed) have never run in this game. Tag signals can arrive deferred in Studio: the check yields 0.05 s after each tag change for that reason.
Known limits (kept simple on purpose): lights pop on/off (no fade, no tween objects); bucket reads are 0.5 s stale at most while walking; a piece that streams out while moved is simply gone (it streams back at its built pose).
