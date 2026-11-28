# M3-E: six hazards with striped tracks (a better Rolling Log) and six bag models
Tasks M3-18 (builder, sonnet), M3-19 (builder, sonnet), M3-28 (scripter, sonnet). Quality pass: **Function**, then Look at M3-23.

## The brief (the pack and the manager's note)
Pack: `build-plan.md` M3 "Hazards" and "Bag tiers"; `style-guide.md` hazard rule and the six looks (the log, cactus, anchor, ice block, lava row, meteor). Manager (2026-11-25): "I know log will be functional but it should look better." Built as given: the six hazards on the server paths from M2 with striped tracks, **the Rolling Log as a voxel log in the style guide's look** (12 long, stepped octagon slabs in trunk brown, pale ring-ends, a striped band at each end, a striped strip across the lane marking its run, kerb-white stop blocks), each shows its position 0.6 s ahead and always leaves a way through; six bag models (Starter, Sand, Plank, Ice, Lava, Star), swapped every five Strength levels.

## Work and who
| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-18 L | `studio/BuildHazards.lua` rebuilt: the six models to the style guide (the Rolling Log first), striped tracks, 0.6 s warning shown, hit shapes kept equal to `Config.Hazards` so the M2 server paths are unchanged; models as few parts as the look allows | builder | sonnet | style guide hazard table, `Config/Hazards`, `Shared/Hazards.lua`, M2 `BuildHazards` | `studio/BuildHazards.lua`, `Skins/*/Dressing.lua` hazard rows | M3-14 | `BuildHazards` count 6 + tracks; shapes equal config within 0.1 stud; `ZFIGHT` 0 | `verification/m3-18-hazards.md` |
| M3-28 L | Hazard checks on the real shapes: hit checks pass; each hazard leaves a way through at every sampled moment of its cycle; each shows its position 0.6 s ahead; the Rolling Log's hit rate on a walking carrier through the corridor (carryover: the natural log did not hit a straight walker) | scripter | sonnet | M3-18, M3-14, `studio/checks/Hazards.lua` | `studio/checks/Hazards.lua`, `HazardWay.lua` (new) | M3-18 | sampled way-through for six hazards; `Hazards` 66/0 style result | `verification/m3-28-hazard-checks.md` |
| M3-19 L | Six bag models (voxel, in the skin's tokens), the swap every five Strength levels driven by plot attribute `BagTier`, on all 8 plots | builder | sonnet | style guide bag text, `Config/Bag` tiers, plot bag pad from M3-13 | `studio/BuildBags.lua`, `Skins/*/Models.lua` bag rows | M3-13 | six models by name; swap check on level 5, 10, 25 on plots 1 and 8; the bag's punch point unchanged | `verification/m3-19-bags.md` |

## Acceptance criteria
1. Six hazards with striped tracks, the log in the voxel look; server hit results unchanged.
2. Way-through and 0.6 s warning hold for all six in sampling; on screen mid-cycle looks are `UNVERIFIED` until the main session looks.
3. Six bag models swap at the right levels on every plot.

## Not asked for (do not build)
New hazards; different timings or hit rules; bag tiers beyond six; bag animation (M4); damage or knock-back changes.
