# M3-14 = M3-F5-2 the six zones as tall-walled regions (builder, 2026-11-28, `studio/BuildZones.lua`)
Run with the Studio MCP under lock `builder-zones` (released), edit mode then play mode: `require(game.ServerStorage.DevSync:Clone()).run("BuildZones.lua")`. Run order: BuildSlice -> BuildStrip -> BuildHazards -> BuildZones (re-runnable; replaces Ground / Lane / LaneExt / StartLine and its own `Region`; leaves Hazard_n and the pad Models alone). Not saved: the manager saves the place.

## Scripted (PASS, edit mode): `BuildZones: PASS, 0 failed`
- Per zone `Workspace.Zones.Z<n>.Region` (Model, Atomic streaming): Dirt, Floor (checker cells 16, zone tokens), Lane (throat frame, kerbs, 3 arrows, dashes), Walls, Gate (n = 2..6; zone 1's gate is the hub's), Shoulder, Props, Landmark, Mountains, Guards, `RoamArea` (HFB_RoamArea, attribute Zone).
- **Region bounds = Config** in all six: room inner faces X 168 / 244 (ROOM_WIDTH 76), return wall inner face at gate + 30, end wall inner face at gate + 118, roam box 68 x 80 (ROAM_HALF_WIDTH 34, along 34..114), bottom on Y 0, shoulder 4 = 38 - 34. All numbers are read from `Config.Zones.REGION` / `ROAM.FALLBACK_AREA` (gate of zone n = 236 + 120 (n-1)); the roam server reads the six boxes (play log: `Roam: 30 roamers; areas 1:box 2:box 3:box 4:box 5:box 6:box; 0 keep-outs`, no size warning).
- Walls 32 tall (r = 2, WallKit recipe, merlon tops 32) on throat, return, room, end, bay. Closed except the two gate cones: 360 rays from each room centre, 0 outside the cones. Gates 2..6: 8 x 8 x 40 banded towers (entered zone's floorA / floorB), lintel 12..16, open notch, sign "n NAME" / "BOSSES FROM <Config.POWER> POWER" (SurfaceGui sized in studs, 50 px per stud). Zone 6 end wall closed.
- Landmarks (bay: odd zones left, even right; 12-wide footprints clear of the bay wall's pilasters): windmill 49, pyramid 51, ship 57, snow fort 55, volcano 51 (Neon lava core), rocket 52 (all >= 48). Mountains: 2 per side per zone, tops 56 / 64 (48..72), never beside a bay. Shoulder: 2-wide 1-tall planter strip (wallB) between the pilasters on the band's inner edge; 6 props per zone stand on it (bush / crate / post, shifted along the strip where the wanted spot was a pilaster).
- **No visible pad plates**: every pad Ring is Transparency 1 (pad Models kept as invisible data, tags and attributes unchanged); `Zones.Z1.Sight.WindmillStandIn` removed.
- Hazards: 6 found by tag HFB_Hazard (one per id, home inside the zone's throat); nothing of theirs touched. Throat frame: orange / ink 2-stud plates 0.4 above the lane edges (zone 5 leaves the lava tiles their stretch).
- Keep-off: 59 `HFB_Blocker` guards (2 deep on every inner face, 38 tall; each bay mouth 40 tall), CanCollide on, CanQuery off.
- Stud audit 0 bad (2,260 studded parts). **ZFIGHT 0 pairs** (5,689 boxes, whole Workspace; the first runs found 48: bay pilasters vs landmarks, lane vs base courses, stand-in hazards vs stripes: fixed).
- Part counts: zones 355 / 392 / 398 / 391 / 385 / 402 = 2,323; hub 2,186; plots 1,248; **world 5,757 of 6,000**. Per zone Atomic model about 390 parts (spec 780 for six walls only).

## Play mode (server-owned character, jump held 1.8 to 3.2 s into each wall; rise measured about 7.3)
Held everywhere tested: zones 1..6, left and right room walls, both bay mouths, end walls (left, right; zone 6 also the closed middle), the return wall, throat walls: 0 escapes (zone 1: 8 tests, zones 2..6: 9 each, 1 further zone 6; first test of each run did not move: re-covered by the next). One climb to Y 15.9 in zone 5 was on a 6-tall prop (still inside the guard, no escape).
**Walk, hub gate (Z 226) to zone 6's far wall (Z 950), 724 studs: 24.3 s measured at WalkSpeed 30** (the game overrode the test's 24 to 30 on this account: a speed boost applies); gates crossed at 4.6 / 8.6 / 12.6 / 16.6 / 20.6 s (120 studs = 4.0 s). At 24 it is 30.2 s computed (brief: about 40 s; the lane is 120 per zone as the replan fixed). Zone 1 about 5 s to its gate cannot be compared (the hub's walk is M3-12/13's).

## On-screen checks owed to the orchestrator (UNVERIFIED until someone looks; phone 874 x 402 then desktop, FOV 70)
Camera (eye -> target): zone n, g = 236 + 120 (n-1):
1. **Throat/gate:** (206, 10, g+8) -> (206, 14, g+60): 32 canyon, striped hazard frame, room widening, gate towers far end with sky in the notch (zones 1..5).
2. **Room:** (206, 12, g+36) -> (206, 18, g+118): checker floor in the zone's two colours, arrows, centre dashes, the end gate; landmark top over the wall.
3. **Landmark bay:** left bay zones 1, 3, 5 from (222, 8, g+75) -> (160, 24, g+75); right bay zones 2, 4, 6 from (190, 8, g+75) -> (252, 24, g+75).
4. **Shoulder:** (190, 6, g+50) -> (170, 2, g+50): planter strip, props, base course and pilasters.
5. **Zone 1 look from the hub:** (206, 14, 150) -> (206, 20, 260): windmill in the notch.
6. **Mountains:** from (206, 40, g+10) -> (110, 40, g+25).
7. **Gate sign legible:** (206, 8, g-30) -> (206, 14, g) for zones 2..6; zone 6 far wall (206, 10, 900) -> (206, 12, 956).
8. In play, no square at the old pad spots; the moving ring appears under each roamer.
Also owed: the colours on screen use the place's synced tokens (they were present: no TOKENS MISSING line); the place's synced Dressing is old, so the six zone rows came from the script's built-in copy (log line `DRESSING OLD`); sync once nothing under `src/` is mid-edit, then re-run.

## Changed by the manager's direction, for the M4 review
| Pack / spec says | Built | Revert |
|---|---|---|
| Zone walls 16 (zone 1: 4), 4-stud bands | 32 tall, the hub's block recipe (manager: "I like the tall walls and style") | `WALL_R` in BuildZones |
| Pad plates 12 x 12 on the floor, one per boss | none visible; roamers get the client's moving ring (manager: "that square shouldn't be visible") | pad Rings Transparency 0 in BuildZones |
| Region walls 38 wide throat (lane 36 + kerb) | throat guards are 2 deep, so the walkable throat is 34 and the throat lane is drawn 34 wide (X 189..223); the room lane is 36 | guard depth |
| Zone floor cell 8 | 16 (part budget, spec 4.1's named saving) | `FLOOR_CELL` |
| Props 8 a zone (M3-15/16) | 6 small props a zone on the shoulder planter (stand-ins for M3-15/16's tables) | Dressing `zones.props` |
