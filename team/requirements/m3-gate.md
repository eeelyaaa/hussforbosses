# M3 gate "World and UI": one passing check per row (producer, 2026-11-26; revised 2026-11-27 for the manager's feedback F1-F10)
Gate (`vault/playbooks/autonomous-build.md`): the exit checks of `pack/build-plan.md` M3, as changed by the manager's notes after M2 (release huss; stud look; six of 36 bosses), the notes of 2026-11-26 (tall walls, fenced plots, stud tile on every UI element) and **the feedback of 2026-11-27 (F1-F10; plan `m3-replan.md`)**. Wiring and run: M3-50 (scripter, sonnet; opus if it fails) in `studio/checks/CheckAll.lua` and `Gate.lua`; report `verification/m3-gate.md` (PASS, FAIL, UNVERIFIED). The M1 and M2 sets must still pass (updated for the release huss by M3-07, and with their steal/shield rows removed by M3-F8-1, each removal listed: M2 gate rows S10, S16, S18 and play calls Steal/a-c, Shield/a, Saving/d are gone; Robux/b now checks retired receipts; the list is in `requirements/m3-no-stealing.md`).
**Rule: a boss row says "6 modelled + 30 stand-ins (marked), the 30 designs BLOCKED"; the gate does not fail on the 30 and does not claim them as real models.**

## Scripted rows
| # | Row | Task | Check |
|---|---|---|---|
| G1 | Release huss: tap, hold, zone x3 / x2 / x1, zone narrows with Power and widens with rebirths, rate caps, auto values; exploit review has no must-fix | M3-03, M3-06, M3-07 | `Huss`, review file |
| G2 | The M1 CheckAll and M2 gate rows still pass, each changed or removed row explained (steal/shield rows removed by F8) | M3-07, M3-F8-1 | `CheckAll` |
| G3 | Hub counts: 4 walls at 24 (M3-12c), gate opening, header, track, start line; no jump over any wall | M3-12c | `Hub` |
| G4 | 8 plots in the U at the layout's positions, each with low studded fence (well under the walls), 1 bag, 17 spot positions with cash pads on the aisle side (the pass spots absent until owned; ghost outlines), 1 crate, 1 spots-full sign, 1 name board; every spawn faces its bag; **no lock pad, lock board or shield** | M3-13 | `Plots8` |
| G5 | 6 gates; 6 zones as walled regions (24-stud studded walls) whose bounds equal `Config.Zones`; the lane with centre line; mountains behind the walls; per-zone ground colour; **no visible spawn square** (anchors invisible); stud water; `Clouds` sky | M3-14, M3-17 | `World` |
| G6 | 48 props by name from the skin folder, all on the shoulder band (none inside the roam area), 6 landmarks at least 40 studs tall | M3-15, M3-16 | `World` |
| G7 | 6 hazards with tracks; hit checks pass on the real shapes; a way through at every sampled moment; position shown 0.6 s ahead | M3-18, M3-28 | `Hazards`, `HazardWay` |
| G8 | Models: the six bosses with their body type's groups, named, pivots, cube size per tier, no stud material; **all 36 ids resolve (30 as marked same-zone stand-ins at their tier size)**; pets from the voxel builder with their groups; 6 bag models and the swap; 1 glove model | M3-F1-2, M3-F9-3, M3-19 | `BodyTypeExtremes`, `CheckSkin`, `Bags` |
| G9 | Every built part outside the smooth list carries the stud look; **every UI surface carries the stud tile** (HUD, every screen incl. Upgrades and Pets); no colour outside the token table; no Terrain water or grass; no text under 14 px at phone scale; no touch target under 44 px; Huss button never under 96 px; `check_labels.py` clean; `ZFIGHT` 0 | M3-11, M3-30 to M3-33, M3-F6-2, M3-F9-6 | `StyleScan`, `StudDistance`, `check_labels.py`, `UiStudScan` |
| G10 | Every asset id in the skin table loads, belongs to the group, is in `assets.md` (64 icons, renders, stud, pet meshes) | M3-35, M3-F9-3, M3-45 | `Assets` |
| G11 | Run times gate to gate and base to zone 1 at walk 24; walk, run and carry from all 8 bag pads; corridors leave a carrier no way round a hazard | M3-43, M3-22 | `HubMeasure`, `Plots8` |
| G12 | The six bosses play walk cycle, guard, three hit sizes, signature, last heart and gloat, defeat, carry rock, the richer pad idle, with no error; no fight or signature move on a placed or carried boss; nothing over the Huss button; the next hold can start during every move | M3-F2-1, M3-F3-1 | `MovesM3` |
| G13 | **Rarity mix (F1):** over 10,000 rolls per zone the mix is within 2% of `requirements/m3-feedback-design.md`; every zone can roll lower and higher tiers | M3-F1-1 | `Zones` |
| G14 | **Roaming (F5):** in a play run every boss stays inside its region minus shoulder and track; covers at least D's share of its region in D's time; a fight starts on a roaming boss by key, tap and gamepad; refused out of range; client position within 1 stud of server | M3-F5-1, M3-F5-3 | `Roam`, roam probe |
| G15 | **Auras (F4):** aura and attack effects on the tiers named in BM; particle counts within the style guide's phone limits; off past the distance limit | M3-F4-1 | `BossFx` |
| G16 | **Cash upgrades (F6, F7):** each upgrade costs once, is refused without cash and at its cap, saves, and its effect is measured (speed, huss build-up, power, hearts, strength multiplier, D's extras) | M3-F6-1, M3-F7-1 | `Training` |
| G17 | **Pets (F9):** FakeReceipt grants once (retry safe), equip limits, each benefit measured through Boosts, saved; pets follow their owner and other clients see them; no pet blocks a punch or the camera; stand-in ids 0 make no MarketplaceService call | M3-F9-4, F9-5 | `Pets`, pets probe |
| G18 | **No stealing (F8):** no remote, Config key, UI, check, shop item or skin string for steal, shield or lock remains (repo scan); old saves with steal/shield fields load | M3-F8-1, M3-FC-2 | `python tools/check_nosteal.py` (0 hits; PENDING lines are other owners' comments), `Saving/c` (c0 loads a pre-removal v1 record), `Robux/b` (retired receipts answered) |
| G19 | Skin check, all three parts (a save under brickbrawl loads under stub; stub CoreLoop re-run) | M3-30 to M3-38 | `CheckSkin`, `SkinCheck3` |
| G20 | Performance first measurement: parts, triangles, memory, frame time with 136 placed (richer idle), 24 roaming with walk cycles and auras, 8 carried, 8 players' pets; budgets set | M3-41 | `Perf136` |
| G21 | Section 13 items settled and written down (lighting numbers and property existence, Space Baseplate, 1-stud tile, UI tile at 16 px, spot/cash pad/crate sizes for 17 spots, hazard looks, icons in place, triangle budgets, safe areas, gamepad order, shop instance count); the 30 designs and three body types listed `BLOCKED` | M3-20, M3-27, M3-30, M3-36, M3-41 | the files named |
| G22 | Stud look matches the plugin's grey part (screenshot pair) and `StudDistance` passes at 5, 40, 100 studs and levels 1, 5, 10 | M3-11 | `StudDistance` |

## On-screen rows (main session, `computer` lock; phone and desktop; recorded or `UNVERIFIED`)
OS1 every screen and HUD (incl. Upgrades, Pets) as a full screenshot beside its kit export and its M3-00 baseline; nothing default-grey; the stud tile visible on every element at each device size.
OS2 each zone from its gate with the next landmark in view; the walled regions, mountains, props on the shoulder.
OS3 the HUD over the Ice Blocks ground and the lane; the icons in place.
OS4 each of the six bosses on a base pad (richer idle), roaming with its walk cycle, carried, its signature at the fight camera; two stand-in creatures in a zone.
OS5 (replaces the shield row) a fight started on a roaming boss at phone size; a big boss's aura and attack effect; each hazard mid-cycle; the log's new look.
OS6 the release bar: hold, perfect, near, far, tap; PERFECT above the button; at 874 x 402 and 640 x 300.
OS7 the stud look beside the manager's grey part; the plot from the bag pad (front wall 24, the manager decides at the M4 review).
OS8 pets following at phone size; another client's pets.
Carried from M2 into the M4 review package (not gate rows): O1, O5, O6, O7 (without its steal and shield steps), O8 and crate TAKE.

## Quality passes
Function for all new work; **Look** by the art-director (M3-23: each zone, the six bosses and the stand-ins, pets, auras, each screen; open mismatches go on the board). Feel at M4 (M4-02, M4-06; the walk cycles, idles and auras of F2-F4 land in M3 and are reviewed there). **Friction for the new features at M4-Q1** (TEAM CALL M3-R9), before the review package. The manager's playtest: the M4 review.

## Carryover rows taken in M3 (from `m2-carryover.md`) and where they land
| Row | Task |
|---|---|
| Plots 2 to 8 exist: plot fill order | M3-22 |
| Raycasts exclude fence, walls and blockers (CanQuery is not enough) | M3-22 |
| Fight spots near walls (now: a roaming boss near a region wall) | M3-22, M3-F5-1 |
| Name board and bag frame under 4 studs in front of the bag pad | M3-13 |
| Stud on rotated parts, neighbours, quality levels, 1-stud lane tile | M3-11, M3-27 |
| Log looks better; log hit rate on a walking carrier; way-through and 0.6 s | M3-18, M3-28 |
| The 640 x 300 HUD in the emulator; top bar and safe areas | M3-31 |
| Montserrat Heavy against the type board; UI tile at 16 px and 30% dark L | M3-30 |
| World sign text sizes on a phone | M3-43, M3-13 |
| `Input.on` missing | M3-F5-3, M3-38 |
| Triangle budgets, atlas crispness, 136 placed | M3-41 |
| The review line is removed before any publish (`studio/RemoveReviewLine.lua`) | reminder in the M4 review package |
| Chomp Frog notes, Star Golem stockiness | held for the manager's call at the M4 review |
| Standing rules for every task | streaming on; world labels in studs; skin rule; `Shop.setPromptFn` stubbed and passes forced with `PassOwned` in checks; agents stop background lock loops before reporting |
Dropped by F8: the owner's catch radius, toast and steal alert together on a phone, lock board buttons at 44 px.
