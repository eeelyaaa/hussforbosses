# M5-HZ-1: hazards 2 to 6 get real shapes (builder-hz1, 2026-11-29)
Files: `studio/BuildHazards.lua`, `src/ReplicatedStorage/Skins/brickbrawl/Dressing.lua` (hazards rows), `src/StarterPlayer/StarterPlayerScripts/Controllers/Hazards.lua` (one loop).
No src change to the server or `Shared/Hazards`: hit tests untouched.

## What was built (hit extents = Config/Hazards; Body is kept at the exact volume size and Transparency 1; detail parts are WeldConstraint children, unanchored, Massless, no collision, so the client's `Body.CFrame` pose carries them)
| Hazard | Model | Model parts (incl. Body, Chain, Shadow) | Track parts |
|---|---|---|---|
| 2 cactus | voxel barrel cactus (4 stepped slabs), 5 cream spines, pink flower, 12 diagonal spikes; Chevron_k markers kept | 27 | 5 |
| 3 anchor | ring, stock + knobs, shank, crown bar, two arms, pale flukes; chain kept; rests mid-lane (t 1.5) so it does not touch the wall slot | 12 | 10 |
| 4 ice | base, collar, mid, snow cap, snow top, 4 snow lumps (ice at T 0.2) | 10 | 4 |
| 5 lava | tiles unchanged (6); track gains 10 basalt posts, each with a neon ember vent, at tile boundaries on both frames | 6 | 22 |
| 6 meteor | voxel rock, 5 craters, neon ember vent, 4 chips; Shadow kept; mast (plate, post, neon lamp) at the orbit centre | 16 | 11 |
Hazards 1-6 together: 92 model + 63 track = 155 parts (budget line in the script raised from 80 to 260). Zone totals now Z1 516, Z2 560, Z3 552, Z4 536, Z5 551, Z6 563 of 1,000: headroom 437 to 484 each, above the wave-3 need of about 240.
Colours: new keys under `Dressing.hazards` (cactus core/spine/bloom/pollen, anchor fluke/rust, ice mid, meteor core/chip/ember, lava rock/rockHi/ember). `Skins/stub` has no Dressing file, so there is no stub row to add.

## Client patch (already applied, my row's file)
`Controllers/Hazards.lua` `setBodyShown`: hides every BasePart descendant of the model (was Body/Chain/Shadow only), so the cactus's whole model hides between runs. Old single-part models still work.

## Runs (Studio, lock builder-hz1; edit mode; place not saved)
- BuildHazards PASS 0 failed (ZFIGHT 0, body sizes equal the server volumes, throat homes); `checks/World.lua` PASS 32/0 (ZFIGHT 0); `checks/HazardWay.lua` PASS 32/0 (way through at 14 studs/s carry-steer 0 hits; narrowest clear 12 to 16 studs). Run order: sync, BuildHazards, SetStreamingModes (hazard models need Atomic again after a rebuild), World, HazardWay. A weld ride test moved Body 5 studs and the Ring followed.
- Repo scans: check_guard, check_skin, check_streaming, check_labels, check_nosteal pass; check_assets lists 7 ids missing from assets.md in Models.lua (not mine).
- Note: the MCP `get_console_output` shows only the head of a long log; capture with `LogService.MessageOut` to read late lines.

## On-screen list for the orchestrator (UNVERIFIED until looked at)
Phone emulator, from the lane of each zone 2-6: each hazard readable as its theme at the lane's start; cactus pose and hide between runs (no floating spikes); anchor swing with flukes and chain; ice block slide; lava eruption between basalt posts; meteor orbit round the mast. Spine/spike tips reach 4.0 of the 4.0 radius (no overhang); Body proxy is invisible so the warning marker is the only hit-extent cue.
