# M5-Z-1: the six zones at the new size (builder-z1, 2026-11-28)

Repo: game repo, nothing committed. The open place carries the rebuilt world, UNSAVED (the orchestrator looks and saves).
Lock `studio` held as `builder-z1`, released.

## What changed
- Layout read from `Config.Zones.M5` directly (REGION, FALLBACK_AREA, LANE_END_Z) in `BuildZones`, `BuildStrip`, `BuildHazards`,
  `BuildExtras`, `BuildSlice` (zone 1 ground) and `checks/World`: the build is the M5 world with `M5_LAYOUT` false or true
  (BuildZones asserts the two agree once it flips). Gates 236 / 436 / 636 / 836 / 1036 / 1236, rooms 30..200 (170 long) x 92 wide,
  end wall inner face Z 1434 (LANE_END_Z 1436), roam box 84 x 162 (matches `M5.REGION`).
- G5: no sign plate or SignGui on the hub gate or gates 2-6 (openings, towers, lintels, walls stay). `Dressing` gate rows removed
  from both skins (`hub.gate`, `zones.gate`).
- G2: no runway arrow anywhere: lane arrows (BuildZones) and the hub's three block arrows (BuildHub; `Hub.Arrows` destroyed in the
  place). Centre dashes stay. The orange/ink path plates in `Track_2` are named `Chevron_k` but are the cactus hazard's path markers
  (HZ-1 owns them); World's no-arrow check excludes `Track_*`.
- Bay 24 wide centred on the room (u 103..127); landmarks moved with it; mountains 4 a side per zone; props re-laid along the long
  planter (6 a zone, scaled u). Hazards 2-6 rebuilt at the new throats (zone 1's log stays at Z 248); Fixed pads and their bosses
  of zones 2-6 moved to gate + 40; water (zone 3 bay), streaming modes (Atomic per zone Region), shadows re-applied.
- Throat pilaster fix (zones 2 and 3 got one on the lane strip: ZFIGHT) cut to 2 proud.
- New: `studio/checks/ZoneWalk.lua` (play mode walk + jump tests); `HubMeasure.lua` part B (WALK_ZONES); World writes
  `Workspace.HFB_WorldLog`.

## Measured (Studio, edit and play mode)
| Check | Result |
|---|---|
| BuildZones (own checks) | all PASS incl. bounds = Config, walls closed except gate cones, ZFIGHT 0 (6,454 boxes), stud audit 0 bad |
| `checks/World` | PASS 32 / 0 (G5 six gates 0 signs, G2 no arrows, gates + end wall at Config, ZFIGHT 0, stud audit 0) |
| `checks/HazardWay` | no FAIL (6 hazards found in their new throats; 7 INFO rows by design) |
| `checks/Plots8` | no FAIL |
| BuildHazards | all PASS (home Z 248 / 451 / 651 / 851 / 1051 / 1251) |
| Jump tests, 15 cases (left, right, bay side per zone; end wall zone 6) | 15 PASS, max height 10.0 to 12.2, never past the walls |
| Walk at WalkSpeed 24, lane centre | zone legs 8.5 to 9.1 s each; hub gate (Z 234) to zone 6's far wall (Z 1432): **52.5 s** (design 52.3 s to mid-room of zone 6) |

Parts per zone Region: 467 / 510 / 511 / 506 / 505 / 519 (budget 1,000; headroom 481 to 533, FLOOR_CELL 16 kept). Hub 2,158,
plots 1,320; hub + plots + the two largest neighbouring zones = about 4,500 (limit 6,000).

## G1 runs (after the one sync)
1. Sync (brings `Dressing.zones.layout = "m5"` and the gate rows out), then `BuildZones.lua` once more: expected `DRESSING OLD` line gone, PASS all.
2. `checks/World.lua`: 32 PASS / 0 FAIL, plus the G6 props rows now compare the six skin props per zone by name (they print INFO and are skipped until the sync).
3. `checks/HazardWay.lua`, `checks/Plots8.lua`: no FAIL. `BuildExtras.lua`, `SetStreamingModes.lua`, `ApplyShadows.lua` already ran.
4. Play mode: `checks/ZoneWalk.lua` (MODE "walk", ZONES {1,2,3} / {4,5,6}; MODE "jump" {1,2,3} / {4,5,6}); expect the numbers above.
5. After Z-2 flips `M5_LAYOUT`: the Roam warning "HFB_RoamArea is 84 x 162, REGION says 68 x 80" goes away (it printed in every play session today); `ContractM5` row D7 flips by design.

## Patches wanted in others' files
- `studio/checks/PlaytestBugs.client.lua:36, 62-66, 320` and `Curves.lua:277` still use gate 236 + 120 n (G1 list in `m5-g0-gate.md`).
- `SetupBosses` was NOT re-run: the existing bosses on the moved pads moved with them.

## On-screen list (UNVERIFIED until looked at; no computer use in this task)
Phone emulator (default camera, hub then the lane): hub gate shows no sign board and no yellow arrows on the track; zone 1 room from the
gate: long empty-ish room, tall walls, windmill in the left bay, lane readable by grey and kerbs only; gates 2-6 without boards;
zone 3 harbour in the left bay (water under the ship); mountains behind the walls at every bay side; the six hazard throats unchanged.
Hooks: `HFB_Teleport`-style positions are not needed; stand at Z 236 + 200 (n-1) + 5 in edit mode. No pop-in check was possible.

## UNVERIFIED
Look of the new bays, mountains and prop spacing; the synced Dressing/props path (builder used its own copy); streaming pop-in on the 1,436 lane.
