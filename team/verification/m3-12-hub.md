# M3-12 hub (builder, 2026-11-26)

Built by `studio/BuildHub.lua` (guard first line, re-runnable, StudLook for every part). Skin rows: `Skins/brickbrawl/Dressing.lua` `hub` (gate sign text, scenery positions); `Skins/stub/init.lua` Dressing has the same keys.
Run order: BuildSlice (calls BuildHub, wipes Plots/Zones/Sight only) -> BuildStrip -> BuildHazards -> SetupBosses -> BuildReviewLine. BuildHub alone rebuilds only Workspace.Hub. The slice's hub section is removed; plot 1, zone 1 stand-ins and Sight stay for M3-13 / M3-14.

## Scripted (PASS, Studio MCP, edit mode)
- Walls 16/16/16/4 (band tops), 2 thick, inside 412 x 234; gate opening X 188..224 (36); pillars 4x4x16; lintel Y 12..16 x 36; sign "1 BRICK MEADOW" / "BOSSES FROM 25 POWER"; track X 188..224 Z 100..236; kerbs; start line Z 226..228; 3 chevrons (Z 130/170/210); 2 front-wall blockers (HFB_Blocker, CanCollide on, CanQuery off, to 10); fallback spawn (206,160); no Baseplate.
- 378 parts in Hub (skirt 50, scenery 268, gate 18, arrows 24, walls 12). Built in 0.06 s.
- ZFIGHT 0 pairs (BuildHub 534 boxes, BuildSlice 473, BuildStrip 512, BuildHazards 22 vs 534). StudLook audit 0 bad, 0 fractional. All Build* PASS 0 failed. SetupBosses and BuildReviewLine re-run OK.

## FAILED / not finished
- Blocker test (play mode, server-owned character, jump held): the character CROSSED the 4-stud front wall (end Z 241 to 250 at X 60, 300, 183, 230; diagonal into pillar Z 241 at Y 19.9, i.e. on/over the pillar). Back, left and right walls held; gate control passed. So the front blocker does not stop a jump in this test: cause not found (blockers exist and are CanCollide on per the scripted check). Not diagnosed: the studio lock was held by another agent for the rest of the session. A first try with a client-owned character was invalid (server Move ignored).
- Walk times (spawn to gate, bag pad to gate/ring): not measured (same reason). Paper values stand.
- CheckSkin (13/0 expected) and StudLookCheck (the Sign fix is in) not re-run after the stub Dressing change; check_labels / check_guard not run.

## On-screen checks owed (main session)
Gate sign legibility from the bag pads and at 874 x 402 (title cap ~1.5 studs reads to ~30 studs, line 2 ~0.9 to ~18: the lintel is 4 tall by spec); walls, band and dirt skirt look; chevrons; scenery 268 parts (check phone cost); front scenery is 4 tall or less (sight lines).

## Walk speed note (orchestrator, 2026-11-26)
Geometry is unchanged. Times are to be recomputed from distances at the new speed (read Humanoid.WalkSpeed from Config at test time, not 16): fallback spawn (206,160) to gate centre 74 studs; bag pad to gate 139 (plots 1, 8) to 176 (plots 3, 6); bag pad to zone 1 fixed pad ring edge 183 to 220 studs (paper, base-layout.md section 5; BuildHub keeps those positions). Measured times: still owed (lock).

## Follow-up (2026-11-26): still blocked on the studio lock
- Done without Studio: TEAM CALLs M3-12-1..4 written to `decisions.md`; `check_guard` 86 scripts 0 missing, `check_labels` 0 problems, `check_skin.py` 0 hits.
- NOT done (lock held by gui-holdbar, builder-hub queued position 2): CheckSkin.lua 13/0 in Studio, blocker diagnosis and fix, run times.
- Blocker diagnosis plan, for the next run: in play mode read each HFB_Blocker (CanCollide, Anchored, Size, CollisionGroup, parent present), cast a Workspace:GetPartBoundsInBox at the front wall line, and re-run the jump test at (60|300|183|230, Z 229) with the character's network owner on the server. Suspects: a runtime script changing CanCollide or collision group; the test's PivotTo/Move; blocker top at exactly 10 vs the jump arc (raise to 14 and thicken to 4 studs inside the wall line is the cheap fix).

## Follow-up 2 (2026-11-26): lock still not obtained (queued behind scripter-hussclient; waiting did not get through)
- `BuildHub.lua` blockers hardened without a test: front blockers now 4 thick (Z 232..236) and 14 tall (were 2 thick, 10). The scripted blocker check accepts top >= 10. UNVERIFIED: the jump-over cause is still undiagnosed; the jump test must be re-run after BuildHub is re-run.
- Walk-speed numbers for the next run: distances 74 / 139 to 176 / 183 to 220 studs; at 16: 4.6 s / 8.7 to 11.0 s / 11.4 to 13.7 s (paper); at 24: 3.1 s / 5.8 to 7.3 s / 7.6 to 9.2 s (computed).

## M3-12c (2026-11-27): tall walls, UNVERIFIED in Studio (lock never obtained in ~45 min; scripter-hussclient held it and renewed)
- `BuildHub.lua`: `WALL_H = FRONT_H = 24` (about 5 avatars); gate pillars 24, lintel Y 12..16 kept, a header Y 16..24 fills the opening; asserts updated (all four walls 24, pillars/header to 24). Front blockers kept (14 tall). F8 (no stealing) does not change the hub walls: they exist to enclose the lobby and keep players on the gate route, not against thieves. Requirement note and TEAM CALLs M3-12c-1..3 written.
- Static checks PASS: `check_guard` 87 scripts 0 missing, `check_labels` 0 problems, `check_streaming` 0, `check_skin.py` 0 hits.
- NOT RUN (needs studio): BuildHub (expect `BuildHub: PASS`, ZFIGHT 0, Baseplate gone), CheckSkin 13/0, part count (was 378 in Hub; expect about 391), the jump test, run times.
- Jump-over: not diagnosed (no Studio). Why it should now hold: a 24-stud solid wall is above any jump (about 7). Suspect for the old failure: the test's server-side Move/PivotTo, not the blockers. To prove: in play mode, server-owned character at (60|300|183|230, Y 3, Z 229), `Humanoid:Move(0,0,1)` with `Jump = true` held for 4 s, expect end Z < 234 at every X. Also read `HFB_Blocker` CanCollide and the wall's CanCollide.
- Run times to measure at the live WalkSpeed (24): spawn (206,160) to gate 74 studs = 3.1 s; bag pad to gate 139 to 176 studs = 5.8 to 7.3 s; bag pad to ring 183 to 220 studs = 7.6 to 9.2 s (computed).
- Exact steps: acquire studio; `require(game.ServerStorage.DevSync:Clone())()` then `.run("BuildHub.lua")` (edit mode), then `.run("CheckSkin.lua")`; count parts in Workspace.Hub; run the jump test; clear any HFB_ attribute set (`HFB_BuildHubLog` is left by BuildHub: clear it); release.

## On-screen checks owed (main session) for the walls, phone 874 x 402 and desktop
1. From the fallback spawn / plot 1 bag pad, default camera: do the 24-stud walls read as tall enclosing studded walls (not a dark box)? Is the yard too shaded? (Lighting M3.)
2. Looking toward the gate from a bag pad: the 36-wide gate is the only opening; the sign (Y 12..16) still reads at 30 studs; the header and pillars look like one arch flush with the wall top.
3. Wall studs: side faces studded, grass top band, no flicker at 5, 40, 100 studs.
4. Corner and wall junctions (back/left/right/front) show no z-fighting or gaps; scenery against the walls reads.
5. Walk to the gate and try to jump/climb the front wall from the yard and from the gate pillars: cannot get over.
6. Decision for the manager at M4: the front wall at 24 hides zone 1's first pads from the bags (pack sight line); `FRONT_H` reverts it.

## Gate run 2026-11-28 (scripter-gate1)
Jump test all held except through the gate opening; run times at walk 24: spawn->gate 3.15 s, bag pad->gate 5.48 s, bag pad->zone 1 ring 7.55 s. See m3-w1-gate.md.

## M3-12d rebuild (builder, 2026-11-28): supersedes the 24-stud hub above
`studio/BuildHub.lua` rebuilt to `requirements/m3-world-look.md` with `studio/lib/WallKit.lua`. **BuildHub PASS 0 failed, ZFIGHT 0 pairs, stud audit 0 bad, no Baseplate** (Studio MCP, edit mode). Inside 412 x 216 (Z 18..234); walls 40 (merlon tops 40 on all four); 8 x 8 block checker (259 cells), 137 drips, 23 pilasters; 8 terrace tiers (tops 8/20/30/38) and 6 stack tiers (8/16/24); gate towers 8 x 8 x 48 (+2 merlons) in 4-stud bands, lintel Y 12..16, no header (notch open); track Z 118..236; 3 chevrons of 9 plates; 6 footpaths; floor 1,230 cells in two tones (hue 86 on the fallback token); hub 2,186 parts. 15 hub blockers (2 front-wall, 10 keep-off, 3 wall guards). Jump test, run times, counts vs budget, and what is owed: `m3-13-plots.md`. The owed items of M3-12 above (blocker diagnosis, CheckSkin, run times) are closed there, except in-engine run times (computed).
