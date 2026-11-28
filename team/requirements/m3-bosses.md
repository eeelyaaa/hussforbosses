# M3-H: bosses in M3. Six only: renders and settings. The other 30 wait.
Tasks M3-39 (modeler-3d, sonnet), M3-40a (animator-vfx, sonnet), M3-44 (art-director, opus, optional paper). Quality pass: **Function** here.

## The brief (the pack, and the manager's notes after M2)
Pack (M3 Bosses and Boss moves): after the manager's yes on the six, the other 30; the three new body types' moves and the 30 signatures; renders of each real mesh for the UI wells; the 0.3 s watcher limit; fight moves only within 150 studs; the half idle at about 15 updates a second at a random phase. Manager (2026-11-26): the other 30 wait for the manager's yes on the six, given at the M4 review ("i'll review even the m2 stuff then"). So in M3: **no new boss models; the charger, flyer and tentacled-floater moves and the 30 signatures also wait (they need the designs).**
`BLOCKED: manager (yes on the six, at the M4 review)`: M3-B30 the 30 bosses' design review, data files and imports; M3-B31 the 36-boss renders; M3-B32 the three body types' moves and the 30 signatures; M3-B33 the 30 boss pads/spots/carry checks. Shown on the board and in `manager-todo.md`.

| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-39 | Renders of the six real bosses for the UI wells (Blender headless `tools/blender/render_boss.py`, transparent background, one angle, the same order as `creatures.png`), uploaded as images by the main session (M3-35's run), ids into `Icons`/portrait keys; the six models themselves are not changed | modeler-3d | sonnet | `tools/blender/`, `verification/m2-six-bosses/`, the six data files | `assets-src/renders/*`, `Skins/*/Icons.lua` portrait rows (read-only until M3-37) | none | six PNGs readable at 96 px | `verification/m3-39-renders.md` |
| M3-40a | Distance and update-rate settings for the six now: moves only within 150 studs, the 0.3 s watcher limit, the half idle at about 15 updates a second at a random phase on placed bosses, no fight or signature on a placed or carried boss, defeat, carry rock, gloat; nothing drawn over the Huss button; the next bar starts on schedule during every move (under release timing: no move blocks the next hold) | animator-vfx | sonnet | `Shared/Moves/`, `Controllers/BossMoves.lua`, the M2 `MovesM2Real` | `Controllers/BossMoves.lua`, `Shared/Moves/Settings.lua`, `studio/checks/MovesM3.lua` | M3-04 (hold controller exists) | each of the six plays guard, three hit sizes, signature, last heart and gloat, defeat, carry rock, half idle with no error | `verification/m3-40a-moves-six.md` |
| M3-44 | OPTIONAL, only if an opus slot is idle: a `PROVISIONAL` paper brief for the 30 designs (the originality rule and the six pictures' design language as a checklist, a table of 30 rows with a one-line concept each from the brief's boss list). Nothing is made from it before the manager's yes | art-director | opus | `pack/style-guide.md` section 5, `creatures.png`, the brief's boss list | `requirements/m3-30-bosses-provisional.md` | none | marked PROVISIONAL at the top; no model or data file written | the file |

## Acceptance criteria
1. Six renders in the wells of boss panel, shop, spin, starter pack; the other 30 show the stand-in well (marked).
2. The six bosses pass the move set and distance rules with no error.
3. No `z<zone>_t<tier>` data file, FBX or Studio import is created for the other 30; the board lists the 30 as `BLOCKED: manager`.
4. The six models are unchanged (the Chomp Frog and Star Golem notes go in the M4 review package for the manager's call).

## Not asked for (do not build)
Any new boss model, data file, import or signature move; the three new body types' moves; a change to the six; Higgsfield 3D.
