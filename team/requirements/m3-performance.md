# M3-I: the first performance measurement (B6), 136 placed bosses
Tasks M3-41 (performance-optimizer, opus), M3-45 (haiku). Quality pass: Function.

## The brief (the pack, M3 Exit checks "Performance, first measurement")
Numbers into `team/verification/`: part count, triangle count and memory of the full map; frame time in the device emulator with 8 plots holding 17 bosses each (136 placed, half idle), 24 on pads with fight moves within 150 studs, and 8 carried, all at their heaviest tier and at the pictures' cube density. Budgets for M5 are set from this (B6). Streaming is on (`check_streaming`); the six bosses stand in for all 36 (repeated); atlas crispness at fight distance (15 to 25 studs) and on a phone; stud at quality levels; triangle budgets with 136 placed; the shop's instance count.

| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-41 L | Measure and set the budgets: a script places 136 bosses (the six, repeated, heaviest tier) on the 8 plots, 24 on pads, 8 carried; reads part count, triangles, memory and frame time (device emulator, phone profile); reports where it breaks and what the budgets for M5 should be; notes streaming behaviour and the stud cost; may reduce nothing itself, routes fixes | performance-optimizer | opus | the world (M3-12 to M3-19), `roblox-performance` skill, `check_streaming` | `studio/checks/Perf136.lua`, `verification/m3-41-performance.md` | M3-13, M3-14, M3-15, M3-16, M3-17, M3-19, M3-40a | numbers present for every line above; budgets set | `verification/m3-41-performance.md` |
| M3-45 | Asset inventory: every asset id in the skin table is in `assets.md` with what it is and the group owner; `PreloadAsync` loads each | any | haiku | `assets.md`, `Skins/*` | `assets.md` (rows only) | M3-35, M3-39 | no id missing | `verification/m3-45-inventory.md` |

## Not asked for (do not build)
Optimisation work itself (the measurement routes it to M5 or a named task); a quality setting for players; LOD systems.
