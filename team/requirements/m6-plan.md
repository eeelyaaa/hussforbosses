# M6 plan: the manager's notes after the M5 playtest (map decoration redo, music, feel, HUD, the 30 creatures)

Producer, 2026-11-29 (opus). Repo: the game repo (`projects/huss-for-bosses`); nothing here touches `ro-team`. Gate:
`requirements/m6-gate.md`. Board: `board.md`, section M6. Method carried from M5 (`requirements/m5-plan.md`, it worked):
contract first, no two tasks on one file in a wave, ONE integration agent per wave holding the Studio lock, real-play
probes for everything a player sees, a look by the orchestrator on the phone emulator before a piece is called done.

## The brief (the manager's words; the spec)
Verbatim in `decisions.md`, "The manager's feedback after the M5 playtest (2026-11-29)": the map note, N1 to N16, the
five blocker answers, "for all other decisions I didn't answer, please go ahead and use the defaults", and the same-day
follow-up: **"like the general layout of the map is good, just the decorations of it aren't amazing. super blocky. no
life"**. Screenshots: `verification/m6-manager-playtest/` (tutorial-line, rare-rush-no-image, zone-card). The map
method is theirs: "create mockups with higgsfield/figcraft of different parts of the map, and then build them in studio
using those as references", after research ("if you research enough"; roautomation.dev as a pointer).

### The reading, said back (what will be built)
- **Map:** the LAYOUT stays exactly (hub, plots, lane, six zones 200 x 92, gates at 236 + 200(n-1), hazard tracks, roam
  areas, end wall Z 1436, every walk time). Only the decoration is redone: fewer plain boxes, more shapes (wedges,
  cylinders, round canopies, low-poly MeshParts), and life (things that move, critters, water, lights, particles).
  Mockups first, the manager picks, then the world is built zone by zone from the picked pictures.
- **N2 + N9 (sound):** the hub/lobby plays its own calm music and no wind. Out on the lane (the "long corridor") the
  music crossfades to a more intense track; wind plays there, softer than now, and **only while the player is running**
  (it fades when they stand still or fight). Music is free Creator Store audio only ("use whatever is free on roblox");
  the Higgsfield tracks are dropped.
- **N15 + N10 (feel and sound):** a boss hit on the player lands much heavier than the current glassy sound, and heavier
  again the bigger or rarer the boss (shake, hit stop, flash, knock-back, a low impact layer). The punching bag reacts to
  every huss (hit flash, a small shake, a swing) and chained hussies make the reaction bigger, with its own hit sound.
- **N4, N13, N16, N11, N5 (UI):** HUD buttons in two vertical columns, one on the left edge and one on the right; the zone
  card smaller; the chunky stud button look toned down where it is overused (the Huss button and the main calls to
  action keep it); a reveal card never shows an empty picture; the level label over a placed boss (N5, the bug task
  builds it) gets the kit's look.
- **N7:** the day-7 reward is a unique "crazy" creature that is not in any zone's pool.
- **N14:** the scorpion's walk is the reference for every new creature's motion.
- **N11 answer:** yes, 30 of 36 creatures are stand-ins; the six are approved by "use the defaults" (decision 20), so the
  30 are modelled in M6.
- **Not asked for (do not build):** a new layout, longer or shorter zones, new systems, new shop items, a leaderboard,
  working stalls, Titan Hour, anything for sale. A boss-sell feature only if the bug task (N12) finds none exists and
  routes it (then it is the smallest version on the Base panel).

## Settled by "use the defaults" and the blocker answers (recorded in `manager-todo.md` and `decisions.md`)
All 28 of `review-m5.md` s4 stand at their defaults, except where the manager answered: 1 steal items go off sale (main
session, Chrome, in flight); 2 meshes re-uploaded under the group (route tested first: task M6-OWN-1); 3 pet passes as
the team recommended (four new passes at the proposed prices, the three old ones renamed and repriced; in flight); 4 free
Creator Store music only; 20 the six bosses approved, the 30 unblocked; 25 the review line is removed in M6 (its default).

## Waves at a glance
| Wave | Runs | Studio lock holders, in turn | Gate | Orchestrator looks (phone emulator 874 x 402, then 640 x 300) |
|---|---|---|---|---|
| In flight | RS research (general sonnet), DB dashboard (general sonnet, Chrome), BUG N1 N3 N5 N6 N8 N12 (scripter opus, L) | BUG | its own checks | its on-screen list |
| W0 (now, paper and files) | CAP (main), GD-1 (opus), CT-1 (opus, after GD-1), AU-0, UI-0, A-2 (sonnet), CR-A1 (opus), AUD `/audit` (fable), then A-1 mockups (fable, after RS + CAP) | main only (CAP) | none (CT-1's checks run in G1) | CAP captures |
| **STOP R1** | the manager picks the mockups from one contact sheet | | | |
| W1 (code; runs while the manager picks) | AU-1, FE-1, UI-1, CR-M1, MO-1 (sonnet), D7-1 (opus), OWN-1 (main + general sonnet), then CR-S1 (sonnet, L), then G1 | CR-S1, G1 | **G1** (integration opus) | OS1 |
| W2 (after the pick; world, zone by zone) | A-3 spec (fable), KIT-1, AMB-1, LT-1 (sonnet), CR-A2 (opus), CR-M2 (sonnet); then B-HUB, PERF-H, B-Z1 ... B-Z6, B-SKY (builder sonnet, L, one at a time, a look between each), CR-S2 (L), then G2 | builders, PERF-H, CR-S2, G2 | **G2** (integration opus) | LOOK-HUB, LOOK-Z1..Z6, LOOK-SKY (each beside its mockup) |
| W3 (content end, quality passes, gate) | CR-A3 (opus), CR-M3, CR-S3 (sonnet), PERF-F (opus, L), FR-M6 (gui sonnet), FL-M6 (game-designer opus), FE-M6 (animator + audio sonnet), LK-M6 (art-director fable), then G3 = the M6 gate (opus), PR-1 (sonnet) | CR-S3, PERF-F, G3 | **G3** (M6 gate) | the "seen" rows of `m6-gate.md` |

At most two building Opus agents at once (B19); paper Opus tasks and gate agents do not count (TEAM CALL M5-PL-6).

## What waits for the manager's pick, and what does not
**Waits (W2):** A-3 the build spec, KIT-1 the meshes, B-HUB to B-SKY the builds, LT-1 lighting, AMB-1 placement data
(the controller code itself can start on a stand-in list), PERF-H, PERF-F, LK-M6 world rows.
**Does not wait:** everything in W1 (music, wind, heavy hits, bag reaction, HUD columns, zone card, button look, reveal
fallback, N5 label look, day-7 boss, creature batch A and its motion, ownership route, review line removal, `/audit`),
and CR-A2/CR-M2 (creatures are not decoration). If the pick takes longer than W1, CR-A2/M2 start anyway.
**Why the stop:** rebuilding the whole world on a guess, twice, is the expensive mistake. A mockup costs about 1 credit; a
zone rebuild costs a builder's Studio turn, a perf pass and a look.

## Hot-file owners per wave (nobody else edits these in that wave)
In flight, BUG owns whatever its diff touches (expected: `Ui/Tutorial`, `Controllers/Tutorial`, `Systems/Rewards`,
`Systems/Base`, `Ui/BossPanel`, `Ui/WorldLabel`, `Controllers/BossVisuals`, `Names`). **No W1 task starts on a file in
BUG's diff until BUG returns**; the orchestrator reads BUG's file list and hands each file to its W1 owner.
| File | W0 | W1 | W2 | W3 |
|---|---|---|---|---|
| `Shared/Ids.lua`, `Config/init.lua`, `TestHooks.lua` + `test-hooks.md`, `Shared/Net.lua` | CT-1 | G1 | G2 | G3 |
| `Skins/*/Names.lua`, `Skins/*/Tokens.lua` | CT-1 | G1 (adds keys tasks list) | G2 | G3 |
| `ReplicatedFirst/Music.client.lua`, `Controllers/Audio.lua`, `Config/Audio.lua`, `Skins/*/Sounds.lua` | - | AU-1 | AU-2 (point sources, small) | FE-M6 fixes via G3 |
| `Controllers/Feel.lua`, `Config/Feel.lua`, `Controllers/Sway.lua` | - | FE-1 | - | G3 |
| `Ui/Hud.lua`, `Ui/Kit.lua`, `Ui/ZoneCard.lua`, `Ui/EventBanner.lua`, `Ui/WorldLabel.lua`, `Config/UiScreens.lua`, `Ui/Tutorial.lua` (only target names for moved buttons) | - | UI-1 | - | FR-M6 fixes via G3 |
| `Systems/Rewards.lua`, `Config/Rewards.lua` | CT-1 (Config block only) | D7-1 | - | G3 |
| `Shared/Moves/*`, `Controllers/BossMoves.lua`, `Controllers/BossFx.lua`, `Config/BossFx.lua` | - | MO-1 | MO-1 rows for batch B via CR-S2 | CR-S3 |
| `Skins/*/Models.lua`, `studio/SetupBosses.lua`, `checks/StandIns.lua` | CT-1 (rows for the special) | CR-S1 (then G1 pastes OWN-1 ids) | CR-S2 | CR-S3 |
| `Skins/*/Icons.lua` | main | main | main | main |
| `Skins/*/Dressing.lua`, `Skins/*/Lighting.lua`, `studio/Build*.lua`, `SetStreamingModes.lua`, `ApplyShadows.lua`, `SetupLighting.lua` | - | - | the builder on its turn (one at a time); LT-1 owns `Lighting.lua`, `SetupLighting.lua`, `Controllers/ZoneLighting.lua` | G3 |
| `Controllers/Ambient.lua`, `Config/Ambient.lua` (new) | - | - | AMB-1 | G3 |
| `tools/blender/` | - | CR-M1 (creature specs only) | KIT-1 (kit specs), CR-M2 (creature specs): different files | CR-M3 |

## Task table
Studio: **own** = takes the `studio` lock itself (L); **gate** = its checks run in the wave gate; **none** = paper or
files only. Every task writes its checks as `studio/checks/*.lua` with PASS/FAIL lines and hands its gate a run list;
every player-facing task writes at least one **real-play probe** (a real client in a real play session, sampled at
render, not a server seam). Evidence paths are under `team/` unless they start with `assets-src/` or `tools/`.

### In flight (launched by the orchestrator before this plan)
| Id | Task | Owner | Model | Studio | Evidence |
|---|---|---|---|---|---|
| M6-RS | Research: lively map decoration on Roblox (docs, top games' techniques, roautomation.dev skills), what reads "alive" on a phone | general | sonnet | none | `requirements/m6-map-research.md` |
| M6-DB | Dashboard: five steal items off sale, four pet passes created and three renamed/repriced, mesh ownership check (group inventory) | general (Chrome) | sonnet | none | `verification/m6-dashboard.md` |
| M6-BUG L | N1 tutorial line, N3 re-highlight Huss, N5 level over a placed boss, N6 invite cash, N8 cut next-goal line, N12 selling | scripter | opus | own | `verification/m6-playtest-bugs.md` |

### Wave 0: references, design, contract, candidates (start now; no file overlap)
| Id | Task | Owner | Model | Files owned | Depends on | Checks (incl. real play) | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M6-CAP | **Capture set** in one computer-use session (`computer` then `studio`): (a) map references for the mockups, play mode 1920 x 1080 default camera, avatar visible, HUD hidden if a hook allows: hub lobby from spawn, a plot from its bag pad, zone 1 mid-room (u 60), zone 3 mid-room, zone 5 mid-room, the zone 2 gate from the lane, the zone 1 log and zone 4 ice hazards, the skyline over the walls from zone 6; (b) the 12-shot wish-list of `audits/m5-look-review.md` s3; (c) HUD and every screen at 874 x 402 (button-look list, HUD baseline) | main session | n/a | `verification/m6-cap/` (+ `README.md` naming each frame) | none (BUG may hold `studio`: queue) | frames exist and are named; nothing built | own | `verification/m6-cap/README.md` |
| M6-GD-1 | **Design for N7, N15, N10**: (1) the day-7 special: 2-3 "crazy" concepts and one default (TEAM CALL), never in a zone pool, rarity and income rule that does not break `m5-economy.md` (fixed or scaled to the player's best zone), size, a signature, how the Rewards day-7 card and the claim show it, kept through rebirth or not; (2) **hit weight table**: one weight 1-4 from boss height vs the avatar, tier, rarity and Titan, and per weight the shake, hit stop, flash, knock-back and sound layer count (one table both FE-1 and AU-1 read); (3) the bag chain amplifier (beat 1/2/3, streak count, cap) | game-designer | opus | `requirements/m6-design.md` | none | arithmetic shown; values in Config-ready form | none | `requirements/m6-design.md` |
| M6-CT-1 | **M6 contract**: special creature id (`Ids.SPECIAL`, not in `ROLLABLE`), `Config.Rewards.DAY7` block, Feel event info fields (`weight`, `tier`, `rarity`, `sizeRatio` on `playerHit` and boss `impact`; `chain` on `bagHit`), `Config.Audio.AREA` (hub / lane, crossfade s, wind gate: run speed threshold, fade s, volume), keys `music_lobby`, `music_lane`, `hit_weight<1-4>`, `bag_hit_chain`; `Config.UiScreens.HUD_COLUMNS` stub; skin key stubs for the special (Names, Models stand-in row, portrait 0); hooks `HFB_MusicArea`, `HFB_HitWeight`, `HFB_BagChain`, `HFB_Day7Show`; stub fill so W1 fills stubs | tech-lead | opus | the W0 column of the owner table | GD-1 | `checks/ContractM6.lua` (ids resolve, special never rolled, config blocks present, hooks listed in both places), `check_skin.py`, `check_guard.py` | gate (G1) | `verification/m6-ct1-contract.md` |
| M6-AU-0 | **Sound candidates and the M6 sound map**: music from the free Creator Store (lobby: light, bouncy toy percussion per `pack/sound-direction.md`; lane: the same family, faster and more driving), 4 candidates each with a default pick; how each was found (Creator Store / public toolbox API per `vault/roblox-docs/audio-permissions-and-creator-store.md`) and verified free to use (creator Roblox or APMOfficial or another verified partner, `isFree`, `audioType` Music, duration, no ending-cut problem) and the in-place load test G1 runs; heavy boss-hit ladder (4 weights x 3 takes, earshot, low layer + body + debris; replaces the glassy hit the manager heard: name which key it was); the bag hit layers by chain; softer wind spec; listening page (store links for music, local files for effects; agents can't hear anything: picks are by measurement and the manager's ear) | audio-specialist | sonnet | `requirements/m6-sound-map.md`, `assets-src/audio/m6/`, `assets-src/audio/m6/candidates/index.html` | none (GD-1 weights read when they land) | earshot measurements (peak, LUFS, length) in the map; every music id's store record saved | none | `verification/m6-au0-sounds.md` |
| M6-UI-0 | **HUD two-column proposal (N4), zone card size (N13), reveal fallback (N11)**: which buttons go left and which right, top-to-bottom order by use, thumb reach on 874 x 402 and 640 x 300 (and tablet, 1920 x 1080), a collision map with the Huss button, hold bar, fight overlay, clock, hearts, event banner, zone card, tutorial plate and holes, toasts, Roblox's top bar and chat; the zone card at about 70% of today's area with exact sizes; the reveal-card rule: never an empty picture (a creature with no portrait shows its drawn model in a ViewportFrame or a rarity silhouette: pick one, TEAM CALL); FigCraft frames at the four sizes, PNG exports | gui-designer | sonnet | `requirements/m6-hud.md`, `assets-src/ui/m6/hud.figcraft`, PNGs | CAP (c) for the baseline (can start from code) | the collision table filled at 4 sizes | none | `requirements/m6-hud.md` |
| M6-A-2 | **"The button look is a bit too much on some things" (N16)**: from the CAP (c) shots and `Ui/Kit.lua`, name every place the chunky stud button is used, which keep it (the Huss button, primary CTAs: BUY, CLAIM, FIGHT, REBIRTH, UPGRADE) and which get a quieter kit variant (tiles, tabs, close buttons, secondary rows, chips): exact values per variant (stud on/off, depth, stroke, size) inside the style guide | art-director | sonnet | `requirements/m6-button-look.md` | CAP (c) | a list a gui-designer can build with no question | none | `requirements/m6-button-look.md` |
| M6-CR-A1 | **Creature looks, batch A** (zones 1 and 2: Bop Bunny, Bumble Brute, Headbutt Ram, Timber Bear, Bloom Stag, Roll Beetle, Prickle Gecko, Thump Camel, Dune Cobra, Sun Sphinx) **and the day-7 special** (after GD-1): voxel language of the six (cube size, colour roles from tokens, eyes, groups `Body/Head/FistL/FistR/Sig`), body type from the pack's table, height per tier, a signature idea; tier 5-6 aura rule; a block-out render or FigCraft sheet per creature | art-director | opus | `requirements/m6-creatures-a.md`, `requirements/m6-creatures/` | GD-1 (special only) | each sheet answers every value the modeler needs; Never list checked | none | `requirements/m6-creatures-a.md` |
| M6-AUD | **`/audit`** of the current build against the vault playbooks (closes M5 H31); world findings go to A-3 as inputs, not fixes | auditor | fable | `audits/m6-audit.md` | none | must-fix list with owners | none | `audits/m6-audit.md` |
| M6-A-1 | **Map mockups** (the manager's method): Higgsfield image edits that use each CAP (a) frame as the reference (keeps the approved layout and camera; the team's promoted own-scene-as-reference pattern), through FigCraft. Parts: hub lobby, a plot, zone 1, one of zone 3 or 5, a gate, a hazard, the skyline (7); **two directions each** where the estimate allows (A: chunky voxel-toy, rounder shapes, dense life; B: the art-director's second reading of RS). Estimate every call with `higgsfield generate cost` first; **state the cost before and the balance after** (balance about 20.24; budget for this task 14 credits; if a call prices over 1.0, gate/hazard/skyline get one direction). Each mockup captioned with what in it is buildable from Parts, wedges, cylinders, MeshParts, particles. Contact sheet in FigCraft, exported PNG; the main session opens the `.figcraft` file in the app | art-director | fable | `assets-src/mockups/m6/` (raw, edited), `assets-src/mockups/m6/m6-map-mockups.figcraft`, `assets-src/mockups/m6/contact-sheet.png`, `requirements/m6-mockups.md` | RS, CAP (a) | no watermark, no text, layout matches the reference frame (gate positions, walls, lane width); spend logged | none | `requirements/m6-mockups.md` |

### STOP R1: the manager picks (the one place M6 waits for the manager)
The orchestrator sends `assets-src/mockups/m6/contact-sheet.png` (and opens the `.figcraft` in the app): per part A or B
(or "A but ..."), answered by letter. Also on the same message, optional, defaults go ahead without an answer: the music
listening page (AU-0) and the HUD layout PNGs (UI-0). Meanwhile W1 and CR-A2/CR-M2 run. Answers go to `decisions.md`.

### Wave 1: sound, feel, HUD, the day-7 boss, creature batch A, ownership (no mockup needed)
| Id | Task | Owner | Model | Files owned | Depends on | Checks (incl. real play) | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M6-AU-1 | **N2, N9, N15 sound, N10 sound**: music by area in `Music.client.lua` (hub = `music_lobby`, lane and zones = `music_lane`, crossfade at the hub gate, never restarts on respawn or a window, ducking rules kept); `bed_hub` off in the hub; wind beds on the lane at -6 dB from today and gated by running (fade in 0.6 s above the run threshold, out 1.0 s when still, in a fight, or carrying-stopped); boss hits on the player play `hit_weight<w>` layers by GD-1's weight (the old glassy key retired from that event); `bag_hit_chain` layers grow with the chain; Creator Store music ids are referenced, not uploaded | audio-specialist | sonnet | the W1 audio row | AU-0, CT-1, main upload of the effect takes | `checks/AudioM6.lua` (every key resolves; area switch at the gate; wind volume 0 when still); **real play**: walk spawn -> hub gate -> zone 1 and stop, log music track and wind volume at render each 0.25 s; take a weight-1 and a weight-4 hit (`HFB_HitWeight`) and log the layers played | gate | `verification/m6-au1-sound.md` |
| M6-FE-1 | **N10, N15 feel**: the bag on every huss: hit flash (0.08 s), a shake (amplitude by beat), a swing on the gallows (pendulum impulse), chain amplifies per GD-1 with a cap; getting hit by weight: shake, hit stop, red edge flash, knock-back and camera kick per GD-1's table (weight 1 about today, weight 4 clearly heavy); Reduced motion halves shake and drops the kick; the bag reaction plays for other players' bags at 3D distance only | animator-vfx | sonnet | the W1 feel row | GD-1, CT-1 | `checks/FeelM6.lua`; **real play**: 3 chained bursts at the bag, sample the bag's CFrame at render (swing angle per burst rises and stays under the cap); a weight-1 and weight-4 hit sampled at render (camera offset peak) | gate | `verification/m6-fe1-feel.md` |
| M6-UI-1 | **N4, N13, N16, N11, N5 look, L5-L7**: HUD in two columns per UI-0 (tutorial targets follow the moved buttons), zone card smaller, A-2's quieter button variants in `Kit` and applied, reveal fallback (no empty picture anywhere a portrait is drawn: reveal card, day-7 card, Pets, Boss panel), the level label over a placed boss in the kit's look (BUG built the function), L5 `mult` icon "x2", L6 `group` icon cube heads (Higgsfield under 1 credit each or FigCraft; cost before, balance after), L7 rebirth bar hidden under 1% | gui-designer | sonnet | the W1 UI row, `assets-src/icons/m6/` | UI-0, A-2, BUG returned, CT-1 | `HudViews`, `TextFit`, `UiLook`, `ScreensZoneCard`, `ScreensTutorial`, `ScreensFight`, new `ScreensM6` (no overlap between any two HUD elements at 4 sizes incl. fight overlay, banner, card, tutorial plate; touch targets >= 44 px; every portrait slot non-empty for all 37 + special); **real play**: `TutorialLive` walk (holes land on the moved buttons), a fight with the overlay, a Rare Rush reveal (`HFB_EventStart rush,zone=1`), read every HUD rect at render at 874 x 402 and 640 x 300 | gate | `verification/m6-ui1-hud.md` |
| M6-D7-1 | **N7 server**: day 7 grants the special to the crate (not a zone-pool Epic), once per track cycle, saved in the claim's own write; the special is never rolled, earns by GD-1's rule, survives the save round trip; Rewards UI's day-7 card reads the special's name and portrait key (UI-1 shows it) | scripter | opus | `Systems/Rewards.lua`, `Config/Rewards.lua`, `checks/Rewards.lua` (d7 rows) | GD-1, CT-1, BUG returned (N6 is in Rewards) | `Rewards` a-e + new d7 rows; **real play**: fresh in-memory profile, `HFB_DailyDay` to day 7, claim, the special on the head at the crate, place it, income ticks | gate | `verification/m6-d7-day7.md` |
| M6-CR-M1 | **Batch A models + the special** in headless Blender (voxel builder, interior faces dropped, one mesh per moving group, triangles by tier per m6-creatures-a.md TEAM CALL M6-CA1-2 (5k to 13k), the six's pivots rule), FBX, renders (portrait 512, icon 128) | modeler-3d | sonnet | `tools/blender/` creature specs, `assets-src/models/m6/a/`, `assets-src/renders/m6/a/` | CR-A1 | triangle and group check per model; render sheet beside the look sheets | none | `verification/m6-cr-m1-models.md` |
| M6-MO-1 | **N14 motion**: every body type batch A uses gets a walk cycle to the Snap Scorpion's quality (its stride rule, foot plant, body bob, `verification/m3-f2-f3-motion.md`) and the 11 moves + windup/stagger; new body types (charger, flyer, floater) if batch A needs them; signatures for batch A | animator-vfx | sonnet | the W1 moves row | CR-A1 | `checks/MovesM6.lua` (every creature x 11 moves + windup/stagger, nothing under the floor); **real play**: `HFB_ForceRoam` each batch A creature, sample feet height at render over 10 s (no sliding, no sinking) | gate | `verification/m6-mo1-motion.md` |
| M6-OWN-1 | **Mesh ownership route** (blocker 2, "re-upload on the group account"): from DB's finding, test ONE mesh through the candidate route and confirm it lists in the group's Creator Hub inventory (not `GetProductInfo` alone); if it works, re-upload the ~65 (58 M4 + Bag Brute 6 + arrow 1) and hand the id map to G1; if no route works, `BLOCKED: manager` with exact options (an Open Cloud key is the manager's to create; agents never type keys) | main session + general | sonnet | `verification/m6-own1-ownership.md`, id map file | DB | `checks/Assets.lua` 2/0 after the rewire | own (main) | `verification/m6-own1-ownership.md` |
| M6-CR-S1 L | **Batch A in the game** after the main session imports it by the OWN-1 route: `SetupBosses` rows, `Models.lua` rows replace the stand-ins, portrait ids (from the main session's upload), aura rule for tiers 5-6 | animator-vfx | sonnet | the W1 models row | CR-M1, MO-1, main import + upload | `StandIns` (batch A no longer stand-ins), `SetupBosses` 0 failed, `BossFx`; **real play**: each batch A creature roams and fights once (`HFB_ForceRoam`), portrait shows on its card | own | `verification/m6-cr-s1-batch-a.md` |
| **G1** L | **Wave 1 gate**: one sync; `RemoveReviewLine.lua` (decision 25), ContractM6, AudioM6, FeelM6, ScreensM6, HudViews, TextFit, UiLook, ScreensZoneCard, ScreensTutorial, TutorialLive, ScreensFight, Rewards a-e + d7, MovesM6, StandIns, Assets (after pasting OWN-1's ids), every real-play probe above, the music in-place load test (each store id: `IsLoaded`, `TimeLength` > 0, no permission error in Output), full M1-M5 regression, smoke; Names keys added | integration scripter | opus | check fixes, keys tasks listed | all W1 | listed | own | `verification/m6-g1-gate.md` |

### Wave 2: the world, from the picked mockups (after STOP R1)
| Id | Task | Owner | Model | Files owned | Depends on | Checks (incl. real play) | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M6-A-3 | **Build spec from the picked mockups**: a modular kit per area (each piece: Part, WedgePart, cylinder, or low-poly MeshPart from Blender; size, colour token, material, count, where), shapes beyond boxes (rounded canopies, slopes, arches, rocks, curved trims), ambient life list (what moves and how: sway, bob, critter paths, water, flags, lights, particles; counts), the layout frozen (`Config.Zones`, roam areas, hazard throats, walk lanes kept clear: blocked share under 15%), L2 chain links, L3 name board, L4 glove statue folded in, z-fighting rule, labels sized in studs, CastShadow rule, per-area phone budgets (below), build order, and for each mockup element "built as / dropped because" | art-director | fable | `requirements/m6-world-build.md`, `requirements/m6-world-build/` | STOP R1, RS, AUD world findings | every element in the picked mockups has a row; budgets add up | none | `requirements/m6-world-build.md` |
| M6-KIT-1 | **Kit meshes** in headless Blender (trees, bushes, rocks, critters, water pieces, trims, arches per A-3), low poly, FBX + renders; then the main session imports them by the OWN-1 route | modeler-3d | sonnet | `tools/blender/` kit specs, `assets-src/models/m6/kit/` | A-3 | triangles per piece vs A-3; renders beside the mockups | none | `verification/m6-kit1-meshes.md` |
| M6-AMB-1 | **Ambient life controller**: client-only motion for the kit's moving pieces (sway, bob, critter loops, water scroll, flags, light flicker, particles), animates only loaded pieces near the camera, a frame-time cap, Reduced motion; reads tagged pieces the builders place | animator-vfx | sonnet | `Controllers/Ambient.lua`, `Config/Ambient.lua`, `checks/Ambient.lua` | A-3 (stand-in tags until KIT-1) | `Ambient` (client time per frame <= 0.4 ms with every zone's pieces loaded); **real play**: hub and zone 1 for 20 s, sample moving pieces at render | gate | `verification/m6-amb1-ambient.md` |
| M6-LT-1 | **Lighting and atmosphere to the mockups** per area (hub, each zone) inside the phone budget: Lighting, Atmosphere, zone tweens | lighting-specialist | sonnet | `Skins/*/Lighting.lua`, `studio/SetupLighting.lua`, `Controllers/ZoneLighting.lua` | A-3 | `ZoneLighting`, text contrast rows (`TextFit` brightest frame); applied with each builder turn | gate | `verification/m6-lt1-lighting.md` |
| M6-B-HUB L | **Hub lobby, plots and the hub gate** to A-3 (+ L3, L4); layout untouched | builder | sonnet | `studio/BuildHub.lua`, `BuildPlots.lua`, `Skins/*/Dressing.lua` (hub keys), `checks/WorldHub.lua` | A-3, KIT-1 import | `WorldHub`, `Plots8`, `HubMeasure` (walk times unchanged), jump tests, ZFIGHT 0, parts and triangles vs budget; **real play**: spawn -> bag -> gate walk at render, nothing blocks, no label constant-size | own | `verification/m6-b-hub.md` |
| M6-PERF-H L | **Early performance at the densest place** (after B-HUB, before the zones): loaded parts at the hub gate <= 6,000 (closes M5 PERF-2 / H27), triangles, draw calls, shadow calls, ambient script time; levers handed back to the builder | performance-optimizer | opus | `studio/checks/Perf136*.lua`, `PerfZones.lua` | B-HUB | the budget table | own | `verification/m6-perf-h.md` |
| M6-B-Z1 ... B-Z6 L | **Zones 1 to 6, one at a time**, each to A-3 incl. its hazard dressing (L2 in zone 3) and its landmarks; the next zone starts only after the orchestrator's look at the last one passes | builder | sonnet | `studio/BuildZones.lua`, `BuildExtras.lua`, `BuildHazards.lua` (dressing only), `Skins/*/Dressing.lua` (that zone's keys), `checks/World.lua` | A-3, KIT-1, LOOK of the zone before | `World` zone rows, `HazardWay` (way through unchanged), `ZoneWalk` (8.3 to 9 s a zone), ZFIGHT 0, budget per zone; **real play**: walk the zone end to end carrying a boss at render, a capture and respawn, no pop at the gate | own | `verification/m6-b-z<n>.md` |
| M6-B-SKY L | **Skyline and wall tops** to A-3 (Persistent, LOD) | builder | sonnet | `studio/BuildSkyline.lua`, `SetStreamingModes.lua`, `ApplyShadows.lua` | B-Z6 | `World` skyline rows; **real play**: from each gate, nothing pops over the walls | own | `verification/m6-b-sky.md` |
| M6-AU-2 | **Point sources for the new life** (water, critters, flags) if A-3 lists them; earshot, uploaded by the main session | audio-specialist | sonnet | `Skins/*/Sounds.lua` (point-source keys only), `Controllers/Audio.lua` | A-3, G1 done | `AudioM6` point rows | gate | `verification/m6-au2-points.md` |
| M6-CR-A2 / M2 | **Creature batch B** (zones 3 and 4: Pinch Crab, Plunder Parrot, Tangle Squid, Cannon Turtle, Tidal Kraken, Waddle Penguin, Tusk Walrus, Flurry Fox, Glacier Mammoth, Aurora Owl): looks, then models (as CR-A1 / CR-M1) | art-director / modeler-3d | opus / sonnet | `requirements/m6-creatures-b.md`, `assets-src/models/m6/b/` | CR-A1 accepted at G1 (one batch's lessons first) | as batch A | none | `verification/m6-cr-m2-models.md` |
| M6-CR-S2 L | Batch B in the game (+ MO rows for its body types, written by the same agent) | animator-vfx | sonnet | the W2 models row, `Shared/Moves/*` | CR-M2, import | as CR-S1 + MovesM6 rows | own | `verification/m6-cr-s2-batch-b.md` |
| **G2** L | **Wave 2 gate**: one sync, full world rebuild from an empty Workspace in the rebuild order, World, WorldHub, Plots8, HubMeasure, HazardWay, ZoneWalk, Ambient, ZoneLighting, AudioM6 points, StandIns, MovesM6, every real-play probe, the 300 s walk hub -> zone 6 -> hub sampled at render (no pop-in, memory flat), streaming radius kept or changed with reason, full regression | integration scripter | opus | check fixes | all W2 | listed | own | `verification/m6-g2-gate.md` |

### Wave 3: the last creatures, final performance, the quality passes, the gate
| Id | Task | Owner | Model | Files owned | Depends on | Checks (incl. real play) | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M6-CR-A3 / M3 / S3 | **Creature batch C** (zones 5 and 6: Cinder Newt, Ash Bat, Coal Boar, Molten Gorilla, Magma Hydra, Moon Mite, Orbit Jelly, Comet Hound, Nebula Ray, Void Mantis): looks, models, in the game | art-director / modeler-3d / animator-vfx | opus / sonnet / sonnet | as batch B | CR-S2 | as batch A; `StandIns` = 0 stand-ins left | own (S3) | `verification/m6-cr-s3-batch-c.md` |
| M6-PERF-F L | **Final performance** (style guide s13 settled: full server, 136 placed, fight moves within 150 studs, Bloom/DoF/zone tweens, the ambient layer, 36 real creatures' triangles) | performance-optimizer | opus | perf checks | G2, CR-S3 | the budget table | own | `verification/m6-perf-f.md` |
| M6-FR-M6 | **Friction, device half**: the two-column HUD at 4 sizes, touch, gamepad (Controller Emulator focus order), keyboard; the action x input table; the way through every zone still reads without arrows | gui-designer | sonnet | `audits/m6-fr-devices.md`, `docs/controls.md` | G2 | rows in G3 | gate | `audits/m6-fr-devices.md` |
| M6-FL-M6 | **Friction, flow half**: first 20 minutes as a non-payer with the new HUD, music, hits and world (paper + the orchestrator's looks) | game-designer | opus | `audits/m6-friction.md` | G2, OS2 | ranked findings | none | `audits/m6-friction.md` |
| M6-FE-M6 | **Feel review + listen list**: bag reaction, hit weights, music by area, wind gate, ambient life, the 30 creatures' moves | animator-vfx + audio-specialist | sonnet | `verification/m6-fe-review.md` | G2 | Feel / Audio rows read | none | `verification/m6-fe-review.md` |
| M6-LK-M6 | **Look review**: every area beside its picked mockup, the 30 creatures beside their sheets, the HUD and button look at phone size (from the orchestrator's captures) | art-director | fable | `audits/m6-look-review.md` | G2, LOOK captures | mismatch list with owners | none | `audits/m6-look-review.md` |
| **G3** L | **The M6 gate** (`requirements/m6-gate.md`): every scripted row, fixes routed from the four reviews first, the skin check, the policy pass, `Gate summary6` | integration scripter | opus | `checks/GateData.lua` (ROWS6), `checks/Gate.lua` (`summary6`) | all W3 | `Gate summary6` | own | `verification/m6-gate-run.md` |
| M6-PR-1 | Board, every UNVERIFIED line gathered, the two-device checklist (published only), the review package | producer | sonnet | `board.md`, `verification/m6-unverified.md`, `review-m6.md` | G3 | n/a | none | `review-m6.md` |

## Budget for the redecoration (phone; starts from M5's measured table, A-3 fills the per-area numbers)
| Line | Budget | Note |
|---|---|---|
| Loaded parts at any one place | <= 6,000 | the hub gate is 6,142 today; the review line (78) goes in G1; the hub rebuild must land under it (PERF-H) |
| Place total parts | <= 11,000 | MeshParts count as parts; instancing (same MeshId + material) keeps draw calls down |
| Triangles in view (worst, 136 placed) | <= 300k | 36 real creatures add triangles: PERF-F measures with all of them |
| World triangles | hub <= 70k, a zone room <= 55k | up from 60k / 45k (TEAM CALL M6-PL-3) to pay for round shapes; PERF-H confirms |
| Draw calls / shadow calls | <= 150 / <= 120 | shadow calls are at 109: new props under 6 studs and all moving pieces `CastShadow` false |
| Distinct MeshPart ids | <= 6 per zone, <= 10 in the hub | instancing |
| Ambient client time | <= 0.4 ms a frame | AMB-1's cap |
| Particles | <= 3 emitters live per area, rate <= 20 | phones |
| Creature models | by tier, 5k to 13k (M6-CA1-2; the six accepted bosses measure 6.6k to 18k) | unchanged |

## Main-session list (in order)
1. **CAP** now (holds `computer` then `studio`; BUG may hold `studio`, queue): references, wish-list, HUD baseline.
2. **After A-1:** open `assets-src/mockups/m6/m6-map-mockups.figcraft` in the FigCraft app (manager's rule); send the
   contact sheet; record the picks in `decisions.md`; report Higgsfield spent and balance.
3. **Dashboard (DB, in flight):** read `verification/m6-dashboard.md`; confirm steal items off sale and the pet passes;
   paste the four new pass ids into `Config.Shop` via the G1 agent.
4. **Uploads (group 432262304, audio "YES to everything"):** AU-0's effect takes for `hit_weight*` and `bag_hit_chain`
   (and AU-2's point sources later), portraits and icons of each creature batch, L5/L6 icons, UI-0/A-2 art if any.
   Music is referenced from the Creator Store, not uploaded. Each id into `assets.md`.
5. **Imports by the OWN-1 route:** creature batch A (then B, C), the kit meshes (W2). If OWN-1 found no group route, import
   anyway as today (works) and list every new id on the ownership blocker.
6. **Looks** (`computer` then `studio`, phone emulator 874 x 402 then 640 x 300): OS1 after G1; LOOK-HUB and LOOK-Z1..Z6,
   LOOK-SKY after each builder turn, **the zone beside its mockup in one frame pair, before the next zone is built**
   (pass, or a fix list back to the builder); OS2 after G2; the gate's seen rows after G3. Captures in
   `verification/m6-looks/`.
7. **Saves:** File > Save to Roblox after every gate, every import and every accepted zone. Never wipe the Studio test
   profile; checks use stand-in profiles, `HFB_SaveOff` + `HFB_TutorialReset`.
8. **Commits:** local commit in the game repo after each accepted wave gate (G1, G2, G3), as M5 did; never push.

## Quality passes per player-facing feature
| Feature | 1 Function | 2 Friction | 3 Feel | 4 Look | 5 Playtest |
|---|---|---|---|---|---|
| Map decoration (layout kept) | B-HUB, B-Z1..6, B-SKY, G2 | FR-M6, FL-M6 (way still reads) | AMB-1, AU-2, FE-M6 | A-3 spec, LOOK rows, LK-M6 | manager |
| Music by area, softer wind on the run | AU-1, G1 | n/a | FE-M6 | n/a | manager listens |
| Heavier hits by weight | FE-1, AU-1, G1 | FL-M6 | FE-1 itself, FE-M6 | LK-M6 | manager |
| Bag reacts, chains amplify | FE-1, AU-1, G1 | n/a | FE-1 itself, FE-M6 | LK-M6 | manager |
| Two-column HUD, smaller zone card, button look | UI-1, G1 | FR-M6 (main focus) | Kit motion kept | A-2, LK-M6 | manager |
| No empty picture (N11) | UI-1 | n/a | n/a | LK-M6 | manager |
| Day-7 special (N7) | D7-1, CR-S1 | FL-M6 | MO-1 signature, AU | CR-A1, LK-M6 | manager |
| The 30 creatures (N14 motion) | CR-S1..S3, MO-1 | n/a | MO-1, FE-M6 | CR-A1..A3, LK-M6 | manager |
| Playtest bugs N1 N3 N5 N6 N8 N12 | BUG | FL-M6 | n/a | UI-1 (N5 look) | manager |

## Risks (top three first)
1. **Mesh ownership.** The Studio importer puts meshes on the manager's user account even with the group chosen. M6 adds
   about 30 creatures (~150 meshes) and a kit; every import on a broken route grows the publish blocker. OWN-1 runs
   before the first import; ids live only in `Models.lua` / `Dressing.lua`, so a later re-upload is a paste and a check.
2. **Phone performance with a livelier, rounder world.** The hub gate is already 142 parts over; round shapes cost
   triangles, moving pieces cost script time, particles cost fill. A-3 budgets each area; PERF-H measures the hub before
   any zone is built (levers early, not at the end); AMB-1 caps its own time; PERF-F with all 36 creatures.
3. **Mockup to build fidelity.** An AI picture can show what Parts can't do in budget, and the manager will compare the
   build to what they picked. A-1 captions what is buildable; A-3 marks every element "built as / dropped because";
   each zone is looked at beside its mockup before the next is built; the stuck rule (one model up, then the tech-lead)
   applies to a zone that fails its look twice.
Also: Studio lock throughput (six zone turns plus looks plus gates: the code waves' gate runs during the manager's pick);
the pick takes long (W1 and batch B continue; the builders wait); Creator Store music can be privated later (verified
partner accounts only, the in-place load test at every gate); HUD columns move the tutorial's targets (UI-1 owns the
target names, `TutorialLive` in G1).

## Patterns and playbooks applied
`vault/playbooks/producer.md` (brief in their words, said-back reading, agent's picks, one manager list, contract per
shared feature), `autonomous-build.md` (ladder, wave gates, stuck rule, one review stop only where an expensive guess is
at stake), `quality-bar.md` (five passes), `verification.md` (one lock holder, real-play probes, on-screen rows).
Patterns: `own-scene-and-approved-image-as-style-references.md` (own-dev, promoted: mockups edited from our own captures),
`headless-blender-builders-and-studio-setup-scripts.md` (own-dev, promoted), `approved-look-wins-over-budget-report-the-cost.md`
(own-dev, promoted: report a budget clash, don't trade the picked look silently), `greybox-then-build-from-the-players-view.md`
(unverified: build and judge from where the player stands). Docs: `audio-permissions-and-creator-store.md` (2026-11-20),
`instance-streaming.md`, `performance-identify-and-improve.md`, `vfx-auras-particles.md`, `lighting-and-atmosphere.md`.

## Suggestions from the vault (optional, not planned; the manager picks)
- Dense small props at eye level near spawn (`dense-small-props-lived-in-town.md`, unverified): the hub's first frame.
- Traffic as ambient life (`one-road-lots-both-sides-forest-boundary.md`, unverified): critters crossing the lane edges.
- Warm emissive glow and hazy coloured distance (`warm-emissive-glow-and-hazy-distance.md`, unverified): zones 5 and 6.
- A reveal for the day-7 special (`reveal-in-layers-dim-hero-burst-caption-send-home.md`, unverified).
