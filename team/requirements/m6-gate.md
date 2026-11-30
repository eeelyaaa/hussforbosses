# M6 gate: the manager's notes of 2026-11-29 (producer, 2026-11-29)

Gate (`vault/playbooks/autonomous-build.md`): one passing check per row. Spec: `decisions.md`, "The manager's feedback
after the M5 playtest (2026-11-29)" (the map note, N1-N16, the blocker answers, "use the defaults", "the general layout
of the map is good, just the decorations ... super blocky. no life"). Plan: `requirements/m6-plan.md`. Wiring and run:
G3 (integration scripter, opus) in `studio/checks/GateData.lua` (ROWS6) and `Gate.lua` (`summary6`); report
`verification/m6-gate-run.md` (PASS / FAIL / UNVERIFIED). Every M1-M5 row must still pass; a row M6 changes (HUD
positions, the review line gone, the stand-in count, hit sounds) is listed with the reason. A skipped row fails.
**Real play** means a real client in a play session, sampled at render; a server seam alone never passes a row a player
sees.

## Scripted rows
| # | Row | Tasks | Check |
|---|---|---|---|
| K1 | **Layout unchanged**: `Config.Zones` gates, room sizes, end wall, roam areas, hazard throats, plot positions and spawn equal the M5 values; walk times within 5% of M5 (`HubMeasure`, `ZoneWalk` 8.3 to 9 s a zone) | B-HUB, B-Z1..6 | `World` K1 rows, `HubMeasure`, `ZoneWalk` |
| K2 | **Decoration to the build spec**: every A-3 row present per area (counts per kit piece, MeshParts where named, shapes beyond boxes share per area as A-3 sets), roam and walk lanes clear (blocked share < 15%), ZFIGHT 0, no constant-size world label | B-*, A-3 | `World`, `WorldHub`, `Plots8` |
| K3 | **Ambient life runs and is cheap**: every tagged moving piece animates when near and loaded, stops when streamed out; client time <= 0.4 ms a frame; Reduced motion respected; real play: hub and zone 1 for 20 s sampled at render | AMB-1 | `Ambient` + probe |
| K4 | **The world rebuilds from an empty place** in the rebuild order with 0 failed | G2 | build scripts |
| K5 | **Performance**: loaded parts <= 6,000 at every place incl. the hub gate (M5 H27 closed); place <= 11,000; triangles in view <= 300k with 36 real creatures; world triangles per area within A-3; draw calls <= 150; shadow calls <= 120; 300 s walk memory flat; no pop at any gate | PERF-H, PERF-F | `Perf136`, `PerfZones`, walk probe |
| K6 | **Style guide s13 settled** (full server, 136 placed, fight moves within 150 studs, phone cost of Bloom/DoF/zone tweens) | PERF-F | `verification/m6-perf-f.md` |
| K7 | **Music by area** (N2, N9): hub plays `music_lobby`, the lane and zones `music_lane`, crossfade at the hub gate both ways, no restart on respawn or a window, ducking kept; real play: walk spawn -> zone 1 -> back, track logged at render every 0.25 s | AU-1 | `AudioM6` + probe |
| K8 | **Music is free Creator Store audio**: every music id from Roblox or a verified partner, `isFree` recorded, `IsLoaded` and `TimeLength` > 0 in this place, no permission error in Output; no Higgsfield track referenced | AU-0, AU-1 | `AudioM6` load rows, store records in `m6-sound-map.md` |
| K9 | **Wind softer and only while running on the lane**: no wind bed in the hub; on the lane wind volume 0 when still, in a fight or stopped, rises within 0.6 s of running; level -6 dB from M5 | AU-1 | `AudioM6` + probe |
| K10 | **Heavier hits by weight** (N15): a hit on the player plays the weight's layers (weight from GD-1's table: size vs avatar, tier, rarity, Titan); the M5 glassy hit no longer plays on that event; weight 4 shake/hit stop/knock-back at the table's values, weight 1 at the low end; real play with `HFB_HitWeight` 1 and 4, camera offset peak at render | FE-1, AU-1 | `FeelM6`, `AudioM6` + probe |
| K11 | **The bag reacts** (N10): every landed beat shows flash, shake and swing; amplitude rises over a chain and stays under the cap; its hit sound plays by chain; other players' bags react at 3D distance only; real play: 3 chained bursts, bag CFrame sampled at render | FE-1, AU-1 | `FeelM6` + probe |
| K12 | **HUD in two columns** (N4): left column and right column per `m6-hud.md`; no two HUD elements overlap at 640 x 300, 874 x 402, tablet, 1920 x 1080 incl. the fight overlay, clock, hearts, event banner, zone card, tutorial plate and toasts; touch targets >= 44 px; real play: rects read at render in a fight and during the tutorial | UI-1 | `ScreensM6`, `HudViews` + probe |
| K13 | **Tutorial still lands on its targets** after the HUD move (holes on the moved buttons, N3 re-highlight kept) | UI-1, BUG | `TutorialLive` walk, `ScreensTutorial` |
| K14 | **Zone card smaller** (N13): area about 70% of M5's at each size (`m6-hud.md` values), text fits | UI-1 | `ScreensZoneCard`, `TextFit` |
| K15 | **Button look toned down** (N16): A-2's list applied (each named element uses its quiet variant; the Huss button and primary CTAs keep the chunky look) | UI-1, A-2 | `UiLook` M6 rows |
| K16 | **Never an empty picture** (N11): every place a creature portrait is drawn (reveal card, day-7 card, Pets, Boss panel, zone card odds) shows a portrait or the fallback for all 37 creatures + the special | UI-1 | `ScreensM6` portrait rows |
| K17 | **Day-7 special** (N7): day 7 grants the special to the crate once per cycle, in the claim's save write; never rolled in any zone or event; earns by GD-1's rule; survives a rejoin; real play: fresh in-memory profile, claim day 7, place it | D7-1, CR-S1 | `Rewards` d7 + probe |
| K18 | **The 30 creatures modelled** (decision 20): `StandIns` reports 0 stand-ins; each creature has its model, 11 moves + windup/stagger, signature, portrait id and icon; triangles within the tier targets of M6-CA1-2 (5k to 13k); tier 5-6 auras | CR-S1..S3, MO-1 | `StandIns`, `MovesM6`, `BossFx`, `Assets` |
| K19 | **Motion to the scorpion's quality** (N14): every walker's feet plant (no sliding over 0.3 studs per stride, none under the floor) at render for 10 s | MO-1, CR-S* | `MovesM6` + probe |
| K20 | **Playtest bugs fixed**: N1 no line across the screen in the tutorial dim at any size; N3 stepping off and back on re-highlights the Huss button; N5 a level label over each placed boss (sized in studs); N6 an invite credits cash (Studio path: `HFB_ReferredBy`); N8 the next-goal line fits and the player can go on; N12 selling a boss (found, or built as routed) | BUG, UI-1 | `verification/m6-playtest-bugs.md` checks |
| K21 | **Assets owned by the group** (blocker 2): `Assets` 2/0 with every mesh and texture id the group's (group inventory read, not `GetProductInfo` alone), or the row FAILs with OWN-1's `BLOCKED: manager` steps | OWN-1, G1 | `Assets` |
| K22 | **Dashboard**: the five steal items off sale; four new pet passes exist at the proposed prices and their ids are in `Config.Shop`; the three old pet passes renamed and repriced | DB, main | `verification/m6-dashboard.md`, `Shop` id rows |
| K23 | **The review line is gone** (decision 25): no `ReviewLine` instance, its pads or dummies; parts count down by 78 | G1 | `World` + scan |
| K24 | **`/audit` has no must-fix open** (closes M5 H31) | AUD, fixes | `audits/m6-audit.md` |
| K25 | **Quality reviews have no must-fix open**: Look review, Friction (device + flow), Feel review | LK-M6, FR-M6, FL-M6, FE-M6 | the four files |
| K26 | **M1-M5 rows still pass** (`CheckAll`, `Gate summary5`), each changed row explained | G3 | `CheckAll` |
| K27 | **Skin check, all three parts**: no name, colour or asset id outside `Skins/` in M6 code (the special, music keys, the kit, Ambient) | G3 | `CheckSkin`, `SkinCheck3`, `check_skin.py` |
| K28 | **Policy pass**: odds shown and totalling 100% before purchase; no urgency text; the day-7 card describes what it gives | G3 | `Policy`, string scan |
| K29 | **Spend logged**: every Higgsfield call in M6 with its cost and the balance after, total within the balance | A-1, UI-1 | `decisions.md`, `build-state.md` |

## Seen by the orchestrator (phone emulator; 874 x 402 first, then 640 x 300; `computer` then `studio`)
UNVERIFIED until the orchestrator looks; captures in `verification/m6-looks/`. Every world row is a frame pair: the
build beside its picked mockup.
| # | Look | Hooks | Pass when |
|---|---|---|---|
| S1 | **Hub lobby** beside its mockup (LOOK-HUB) | spawn, default camera, then face the gate | reads as the picked mockup: shapes beyond boxes, something moving in frame, nothing blocks the way, the layout the manager knows |
| S2 | **A plot** beside its mockup | stand on the bag pad | the plot reads alive, the name board out of the first frame (L3), the bag swings when punched |
| S3-S8 | **Zones 1 to 6** beside their mockups (LOOK-Z1..Z6), each before the next is built | walk the zone carrying a boss (`HFB_GrantBoss z<n>_t<n>`) | themed, alive (moving pieces, critters or water where the spec says), the way through reads with no arrows, hazard reads, no pop at the gate |
| S9 | **Skyline** beside its mockup | from each gate | over the walls, nothing pops |
| S10 | **A gate and a hazard** beside their mockups | zone 2 gate from the lane; zone 3 anchor (L2 links) | match |
| S11 | **Heavy hit** | `HFB_HitWeight 1`, then `4`; a Titan hit (`HFB_EventStart titan,...`) | weight 4 clearly heavier than weight 1; readable, not sickening at 640 x 300 |
| S12 | **Bag reaction** | punch 3 chained bursts | flash, shake, swing on every huss, bigger on the chain |
| S13 | **Two-column HUD** at both phone sizes, in a fight, during the tutorial, with an event banner and the zone card up | `HFB_EventStart rush,zone=1`, `HFB_ZoneCardShow 3`, `HFB_TutorialReset` | nothing overlaps, thumbs reach both columns, the smaller card reads |
| S14 | **Button look** | open every screen | the chunky look only on the Huss button and the main calls to action |
| S15 | **Rare Rush reveal and the day-7 card** | `HFB_EventStart rush,zone=1`; `HFB_DailyDay` to day 7 | a picture on every card; the special reads "crazy" |
| S16 | **Batch A, B, C creatures in play** (one look per batch) | `HFB_ForceRoam` each | each beside its sheet; walks plant like the scorpion's |
| S17 | **Tutorial on the new HUD** start to finish (N1, N3, N8) | `HFB_SaveOff`, `HFB_TutorialReset` | no line across the screen, the Huss highlight comes back after stepping off, the last line fits |
| S18 | **Sound** (agents can't hear) | the listening page; walk hub -> lane | listed for the manager; UNVERIFIED by design |

## Published only (the two-device list, M6-PR-1)
Everything on M5's list (real group join, a real invite and the friend's first join, the inviter credited across servers
and offline, analytics on the dashboard, real Robux purchases incl. the four new pet passes) plus: a real phone's FPS,
memory and heat in the new hub and zone 6 with ambient life on; Creator Store music playing in the published game.
