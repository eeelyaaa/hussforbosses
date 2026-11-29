# M5-WF-1 / WF-2: world fill-in, hub + plots + six zones + skyline (builder-wf, 2026-11-29)
Repo: game repo, nothing committed. The open place carries the rebuilt world UNSAVED (the orchestrator looks and saves). Lock `studio` held as `builder-wf`, released.

## What changed (files)
- New: `studio/lib/FillKit.lua` (every recipe of m5-world-fill.md as data + helpers), `studio/BuildSkyline.lua`, `studio/checks/WorldHub.lua`, `src/StarterPlayer/StarterPlayerScripts/Controllers/Sway.lua` (HFB_Sway client module, AUTO_START, one Heartbeat connection, 15 Hz, 120 studs, off under Reduced motion and FxQuality 0).
- Edited: `studio/BuildZones.lua`, `BuildHub.lua`, `BuildPlots.lua`, `SetStreamingModes.lua`, `checks/World.lua`; `Skins/brickbrawl/Dressing.lua` + `Skins/stub/init.lua` (`fill` block first, `zones.props` and hub front rows 4/5 removed).
- Run order for a rebuild from empty: BuildHub, BuildPlots, (BuildBags), BuildZones, BuildSkyline, SetStreamingModes, ApplyShadows. BuildPlots must follow BuildHub (planters live in Hub.Fill.Planters) and BuildBags must follow BuildPlots (plots are rebuilt, the bag Look is gone until it runs).

## Measured (Studio edit mode, then play mode)
| Check | Result |
|---|---|
| BuildZones | all PASS incl. ZFIGHT 0 (7,680 boxes), stud audit 0 bad, walls closed |
| BuildHub | PASS, ZFIGHT 0 |
| BuildPlots | PASS, ZFIGHT 0 |
| BuildSkyline | PASS: 54 + 72 + 13 = 139 parts, Persistent, no collision/shadow |
| `checks/World` | PASS 39 / 0 |
| `checks/WorldHub` | PASS 13 / 0 |
| `checks/Plots8`, `checks/HazardWay` | 0 FAIL (54 lines; HazardWay 32 passed) |
| Jump tests, play mode (ZoneWalk logic, left/right wall, bay side, zone 6 end wall) | all PASS, nobody escapes, max height 10-16.7 |
| Hub walk (PathfindingService pad -> entrance -> exit) | +4% to +12% studs vs the straight-line M3-43 baseline (e.g. plot 3: 180 vs 160); a blind straight MoveTo gets stuck on a stall or lamp: real players steer |
| Repo scans | guard, skin, streaming, labels, nosteal, assets all clean |

## Part counts
Zones (Region): 653 / 698 / 707 / 687 / 711 / 721 (limit 1,000; Atomic). Hub 2,638 of 2,700 (fill 491, planters 48 included); plots 1,280 of 1,350; skyline 139; loaded at one place (hub + plots + two zones) about 4.9k of 6,000; place total about 8.4k of 11,000. Hub boxes x 12 = 31.7k triangles (limit 60k). Per-zone triangles about 8.7k x 12 boxes (far under 45k).
Fill per zone (props / toppers / hangers / band / niche / hero A / hero B / floor / gate): Z1 70/22/36/15/24/17/8/22/0, Z2 67/20/36/18/24/9/7/25/48, Z3 69/20/36/17/24/15/8/25/48, Z4 60/23/36/15/24/12/6/25/48, Z5 78/22/36/18/24/13/8/25/48, Z6 78/20/36/16/24/15/7/27/48.

## TEAM CALLs / deviations from the spec (all small, each can be reverted in one place)
1. **Shoulder slots**: also dropped where the window meets a niche column (the tree poked through the niche) and where it ends past u 196 (clear strip). Slots placed 14 to 22 a zone (spec 27 less drops); the look has 60 to 78 prop parts a zone.
2. Band (4.1): d -0.5..1.5 (starts inside the wall) and every segment end stops 1 stud short of its cut (2 off the 8-grid): otherwise the cells' end planes and the band's share a plane (ZFIGHT 270 pairs). Hub: same, and pieces a terrace cut part-deep are dropped.
3. Flat floor parts (edge strips, thresholds, path edges): y 0.2..0.32 (0.12 thick, top 0.12 above the lane) instead of 0.1 above: 0.1 trips the ZFIGHT scan's 0.1 tolerance. Scatter plates y 0..0.2 as specified (zone 6's star bit sits on its crater at 0.2..0.4).
4. Lane edge strips run u 30..196 (not 0..200): the throat has the hazard frame; the hub's stop at the start line (Z 226). Zone 6's threshold is cut around the meteor's Orbit_7 marker (HZ-1's part on the lane at u 0..2).
5. Heroes: ground tiers of hero A stop at q 13 (the bay back wall's pilasters share the bottom plane); windmill's third sail starts at y 32 (it overlapped the merlons).
6. Pine (zone 4 T3) and zone 1 tree canopies moved 1 stud off the band plane (y 9..11).
7. Gym corner bar Z 171..179 (the spec's 170..180 shares the plates' end planes). One hub petal scatter moved (168, 212) off a flower cube.
8. **Neon**: spec 2.1 says at most 40 a zone; its own recipes give 68 in zone 5 and 53 in zone 6 (hangers 18, props 18, toppers 9, heroes 9). Built as specified, reported in World, cap not enforced. Art director to decide if zone 5/6 should lose some.
9. Hub cap trees 12 (spec 13), vines 10 (spec 13): the rest fall behind terraces/stacks; band 22 segments.
10. Planters are in `Workspace.Hub.Fill.Planters` (hub budget), 48 parts; gallows foot, brace, cap 24 in the plots.
11. Hub blockers are now 16 (the ring's); BuildHub and BuildPlots checks updated.
12. No light, no GUI, no text on any fill part. Sway tag on 9 pennants + banners/flags (zone 3 has more) with Hinge/Axis attributes.

## For the orchestrator: on-screen list (nothing looked at by me: computer not held; UNVERIFIED until looked)
Cameras (edit mode FOV 70; hooks: none needed, it is static world), phone 874 x 402 then desktop:
- H1 (206,14,130)->(206,16,236); H2 (206,12,226)->(206,10,60); H3 (170,8,150)->(138,6,170); H4 (140,8,200)->(110,5,222); H5 14 studs in front of plot 1's bag, eye height 8.
- Z-a n=1..6: (206,10,G_n)->(206,16,G_n+200) with G_n = 236 + 200(n-1); Z-b: (206,8,G_n+70)->(160,6,G_n+110) and X 252; Z-c: odd n (232,10,G_n+150)->(152,22,G_n+115), even n (180,10,G_n+150)->(260,22,G_n+115).
- Skyline: hub back wall from the yard; the Big Bag from zone 6 lane end (206,10,1236+150)->(206,60,1476).
Look for: wall band reading, niche items, hangers, hero silhouettes at a glance, worn floor patches reading as wear (zone floorC), scatter plates, crowns/teeth/keystone on gates, stalls' striped awnings, ring vs glove, pennants.
UNVERIFIED: sway in play (client), phone legibility, pixel test of prop shade (Z-b V >= 0.30; if zone 5/6 fail apply the two conditional ambient tweaks in spec 6, I changed no lighting), streaming pop-in (P4), whether the stalls/lamps feel cluttered, 8-player hub.
Patches for others: none needed. `Dressing.zones.props` removed from both skins: nothing else read it except the old World G6 rows (replaced).
