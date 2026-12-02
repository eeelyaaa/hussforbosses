# Weekly leaderboards: the boards in the hub (builder-leaderboards, 2026-12-01)

The manager: "now lets add 3 different leaderboards that we can publish right away. time played, most power, and most cash earned. this week."
Server side: `verification/leaderboards.md` (scripter-leaderboards). This file: the three physical boards and their display.

## Where (TEAM CALL LB-W-7, the manager: "put the leaderboards in place of these 'shops'. and make them smaller. not super tall.")
`Workspace.Leaderboards`, three boards on the yard's stall spots, faces toward -Z (the yard), each 12 tall, face 8 x 11:
- TIME PLAYED: stall spot X 104 (board X 105..115, Z 219..222). MOST POWER: stall spot X 164 (X 165..175). MOST CASH EARNED: stall spot X 236 (X 237..247).
- LB-W-10 (the manager: "add a fourth leaderboard ... to replace that last shop"): BOSSES CAPTURED on the last stall spot X 296 (board X 297..307), purple title (tier 4), `bossBeaten` icon. Order: time, power | track | cash, bosses. No stall is left. The stalls are no longer built (`STALL_REPLACED` in `studio/BuildHub.lua`) and the 33 old instances were removed from the open place.
- The tall triptych at the north end of the track is gone.
- Boards draw the top 5 plus the pinned YOU row (gold; "YOU #37" / "YOU 100+" / "YOU" / "No score yet"). The server still sends 10.

## What was added to / removed from the place (edit mode, NOT saved)
- Added `Workspace.Leaderboards` (Model, 24 parts, four boards): per board 2 rails, 2 rail tops (board colour), a sill, a face (tagged `HFB_Leaderboard`, Board attribute, Face = Front).
- Removed 33 stall parts (Hub.Fill.Stalls S1_*, S2_*, S4_*). Nothing else moved. BuildHub was NOT rerun.

## Results (Studio MCP, edit mode, stub States; the display on screen is UNVERIFIED until the main session looks)
- BuildLeaderboards.lua: PASS, 0 failed (free footprint, 3 tagged faces, 16 parts, stud audit, ZFIGHT 0 pairs among 6488 visible boxes
  incl. the whole hub, no plot entrance / name board overlap, track touches). Run twice: idempotent (3 tags after the second run).
  The first draft (X 186..226) FAILED the footprint, z-fight and overlap checks against the name boards and planters; narrowed.
- LeaderboardsUi.lua: PASS, 0 failed: ten rows on all three boards with long names (20 x W, 20 x i, 19-char) and huge values; no text
  wider than its column; smallest drawn text 22 px; short names at the full 46 px; time h m, power Counters.short, cash with the prefix;
  gold / silver / bronze on rows 1 to 3 only; YOU row with "#4" in the top ten, plain "YOU" outside; reset line 3d 4h / 2h 5m / 12m;
  empty state "Be the first this week!" on all three; name "" -> "Player"; malformed State and nil do not error; no BillboardGui, 3
  SurfaceGuis at PixelsPerStud 40, LightInfluence 0; flag off = no gui, 16 parts hidden, 0 solid; flag on = restored (13 solid).
- Row size: 1.8 studs per row, 1.15 stud text (46 px at 40 px per stud); face 10 x 28 studs.
- Regression: checks/WorldHub 25/0, checks/Plots8 20/0, CheckSkin 13/0 (brickbrawl and stub same shape), checks/Features 14/0,
  tools/check_labels.py 0 problems, tools/check_guard.py 0 without the guard, tools/check_skin.py 0 hits.
- Not run: play mode (no Net traffic, no real avatar camera). The live State path, the c2s ask, and the flag copy are play-mode /
  published-game items (UNVERIFIED).

## Results, LB-W-7 build (Studio MCP, edit mode, stub States)
- BuildLeaderboards.lua PASS 0 failed (spots free, 18 parts, faces 8 x 11, model 12 tall, stud audit, ZFIGHT 0 pairs among 6469 visible boxes, no entrance / name board / track overlap).
- LeaderboardsUi.lua PASS 0 failed, including the three YOU cases, the gold highlight, 5 rows drawn, flag off hides all 18 parts (0 solid), no BillboardGui.
- WorldHub 25/0 (after changing its stall expectations), Plots8 20/0, CheckSkin 13/0, check_labels / check_guard / check_skin clean. checks/Tutorial.lua errored on load (not mine; not investigated).

## On-screen checks for the main session (UNVERIFIED until looked at)
1. Edit view from the spawn side, camera (206, 24, 150) looking at (206, 6, 220): the three boards and the stall at X 296 across the yard, boards facing you, balanced either side of the track.
2. Close, from the track at (206, 5, 205) looking west at the board X 165..175 and east at X 237..247, and from (140, 6, 200) at the TIME board: face reads, gold YOU row, coloured rail tops, no gap to the front wall.
3. The tutorial's first walk and the paths: the track X 188..224, footpaths Z 194..200, benches (118,201), tree (140,210): nothing blocked.
4. Play mode with the flag on and a stub State: 5 rows legible from about 20 studs, phone viewports 874 x 402 and 390 x 844; flag off: boards invisible and not solid.
5. The kept stall at X 296 next to the nearby glove statue (X 266..282): is one stall on the right and boards on the left acceptable.
