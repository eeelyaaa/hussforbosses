# M3 close plan (producer, 2026-11-28): what is done, running and left for the gate
Reconciles `board.md`, `build-state.md`, `m3-replan.md`, `m3-gate.md` and the evidence in `verification/` as of 2026-11-28 about 06:00 (place saved 05:09). Gate rows G1 to G22 and OS1 to OS8 are in `m3-gate.md`. Waves W0 to W7 of `m3-replan.md` are replaced by the two waves in section 2 plus the close-out.
Assumption to check: the gate-fix agent (scripter sonnet, running) owns the W3 gate's open rows (Roam a 17/2, RoamClient 19/1, ClientPunch fight 9/1, Huss e and ShopClient re-run); the UI look pass (gui-designer opus, running) owns HUD look FAIL, ScreensUp 45 FAIL, ScreensPets 1 FAIL and the HUD tiles. Anything they do not close comes back through M3-50.

## 1. Every M3 task id
Evidence is under `verification/` unless a path says otherwise. S = verified in Studio (scripts or play run); C = code only, repo scans; P = paper.
| Id | Status | Evidence, what is open |
|---|---|---|
| M3-00 baseline captures | DONE (S, files) | `m3-00-baseline/` |
| M3-01 release-huss numbers | DONE (P) | `requirements/m3-release-huss-numbers.md` |
| M3-02 release-huss contract | DONE (C) | `m3-02-contract.md` |
| M3-03 huss server | DONE (S) | `m3-03-huss-server.md`, `m3-w1-gate.md`: Huss a-e 30/23/22/17/10 0 FAIL, NoDelay 10/0 |
| M3-04 huss client | DONE (S) | `m3-04-huss-client.md` 51/0; ClientPunch fight 9/1 open (RUNNING gate fix) |
| M3-05 hold bar | DONE (S Function) | `m3-05-hold-bar.md`; look owed OS6 |
| M3-06 exploit review (release huss, Training, Pets, roam start) | RUNNING (qa opus) | `audits/m3-06-exploit-review.md` |
| M3-07 ring checks moved to release huss | LEFT, folded into M3-50 | Huss/CoreLoop/NoDelay done; BurstValues, Curves, FightCamera, MovesM2Real, Spin, Policy, Offline, ShopClient NOT RUN at the W3 gate |
| M3-08c walk speed | DONE (S) | `m3-walk-speed.md`, WalkSpeed 11/0 |
| M3-10 stud diagnosis | DONE | `m3-10-stud-diagnosis.md` |
| M3-11 stud look in build scripts | DONE (S); look OS7 owed | `m3-11-stud-look.md` |
| M3-12c/12d hub | DONE (S) | `m3-12-hub.md`, BuildHub PASS, jump test held, run times measured, `m3-w3-look/` |
| M3-WL world look spec | DONE (P) | `requirements/m3-world-look.md` |
| M3-F8-1 no stealing | DONE (S via gates: Saving c, Refusals, Robux b, check_nosteal 0) | `m3-no-stealing.md`; 5 items off sale = manager |
| M3-FB (D) feedback design | DONE (P) | `requirements/m3-feedback-design.md` |
| BM boss motion + aura spec | DONE (P) | `requirements/m3-boss-motion-and-auras.md` |
| M3-F9-1 pet looks | DONE (P) | `requirements/m3-pets-look.md` |
| M3-F2-1 + F3-1 walk cycles, idles | DONE (S Function 179/0, 179/0, 13/0) | `m3-f2-f3-motion.md`; Feel looks owed |
| M3-F4-1 auras and attack effects | DONE (S BossFx 72/0) | `m3-f4-auras.md`; looks owed |
| M3-F11-1 Feel layer | DONE (S Feel 50/0, client effects in play UNVERIFIED) | `m3-feel.md`; Settings rows + save keys LEFT as M3-F11-2 |
| M3-20 lighting | DONE (S SetupLighting 43/0) | `m3-20-lighting.md`; on-screen L1/L13 owed; the zone controller is M3-21 |
| M3-FC-1 contract | DONE (S via gate) | `m3-fc-contract.md` |
| M3-FC-2 save v3 | DONE (S Saving 52/20/23/42, Rebirth 19/0) | `m3-fc-saving.md` |
| M3-13 plots | DONE (S BuildPlots PASS, ZFIGHT 0, jump test held) | `m3-13-plots.md`; walk times computed, measured by M3-43 |
| M3-31 HUD + screens A | DONE (S HudViews 262/0, ScreensA 2077/0); HUD look FAIL | `m3-31-screens-a.md`, `m3-w4-look/README.md`; fix RUNNING (UI look pass) |
| M3-32 screens B | DONE (S ScreensB 990/0) | `m3-33-shop-screens.md` |
| M3-33 screens C (shop, spin, starter) | DONE (S ScreensC 4927/0); ShopClient not run | `m3-33-shop-screens.md` |
| M3-F6-2 Upgrades screen | RUNNING (ScreensUp 1731/45: 13.2 px text at 640x300, slot badge) | `m3-f6-upgrades-ui.md` |
| M3-F9-6 Pets screen | RUNNING (ScreensPets 414/1: Strip.Hint 13.2 px) | `m3-f9-pets-ui.md` |
| M3-F6-1 + F7-1 Training server | DONE (S Training 22/24/14, Upgrades 18/0) | `m3-f6-upgrades-server.md` |
| M3-F9-2 pet models | DONE (S Blender builds, imported) | `m3-f9-pet-models.md` |
| M3-F9-3 pet import | DONE meshes (S SetupPets); portraits upload = M3-35 | `m3-f9-pet-import.md` |
| M3-F9-4 Pets server | DONE (S Pets 21/27/17) | `m3-f9-pets-server.md` |
| M3-F9-5 pet follow | DONE (S PetsClient 38/0); look OS8 owed | `m3-f9-pets-client.md` |
| M3-F9-7 pet price proposal | DONE (Q12 in manager-todo) | `manager-todo.md` |
| M3-F1-1 + F5-1 roam server | DONE (S Zones 8/0, Roam b/c 12/24 0 FAIL); Roam a 17/2 open (RUNNING gate fix) | `m3-f1-f5-server.md`, `m3-w3-gate.md` |
| M3-F1-2 stand-ins | DONE (S StandIns 10/0, CheckSkin 13/0) | `m3-f1-standins.md` |
| M3-F5-3 roam client | DONE (S RoamClient 19/1: hub draws zone 1 roamers; RUNNING gate fix) | `m3-f5-client.md` |
| M3-14 zones as walled regions | DONE (S BuildZones PASS, ZFIGHT 0, jump tests held, 5,757/6,000 parts); look owed OS2 | `m3-14-lane.md` |
| M3-W3G integration gate | DONE (S E2E 20/0, play start clean) | `m3-w3-gate.md` |
| M3-30 kit layer, M3-34 64 icons, M3-39 renders | DONE (evidence files; not on the board) | `m3-30-kit-layer.md`, `m3-34-icons.md`, `m3-39-renders.md` |
| Gate fixes (Roam a, RoamClient, ClientPunch, Huss e, ShopClient) | RUNNING (scripter sonnet) | `m3-w3-gate.md` open list |
| M3-35 uploads: 7 new icons + 7 pet portraits (+ sell icon decal) | LEFT (main session) | section 3 |
| M3-36 icons in place (upload, wire both skins, black Pets square) | LEFT | `m3-36-new-icons.md` (art ready) |
| M3-17 water, sky (anchors already invisible: pad Rings transparent, M3-14-2) | LEFT | none |
| M3-18 six hazards, voxel log | LEFT | none; M3-14 added throat frame plates only |
| M3-15 / M3-16 props 4 + 4 zones | DROPPED as separate tasks: M3-14-4 built 6 props + landmark + mountains a zone; G6 amended (section 2, cut 1) | `m3-14-lane.md` |
| M3-19 six bag models | LEFT | none |
| M3-21 zone lighting controller | LEFT (no controller in `src/`; only the skin's `Lighting.lua` keys) | none |
| M3-22 plots wiring (raycast excludes, fight spots near walls) | LEFT | none |
| M3-27 section 13 items | LEFT (paper) | none |
| M3-28 hazard checks, way-through | LEFT (needs M3-18) | none |
| M3-37 renders in the wells | LEFT (needs uploads) | none |
| M3-38 screens bound, gamepad order, `Input.on` sell/shop | LEFT (after UI look pass) | none |
| M3-43 hub walk times from 8 bag pads | LEFT | computed only in `m3-13-plots.md` |
| M3-45 asset inventory | LEFT (after uploads) | none |
| M3-41 performance | LEFT (opus) | none |
| M3-23 Look review | LEFT (art-director opus) | none |
| M3-F11-2 Settings rows (Screen shake, Reduced motion) + save keys `settings.shake`, `settings.reducedMotion` | LEFT (new) | `requirements/m3-feel.md` |
| M3-50 gate wiring and run | LEFT | none |
| M3-51 on-screen rows | LEFT (main) | none |
| M3-52 board, state, review list | LEFT | none |
| M3-44 optional paper brief for the 30 | DEFERRED (idle slot, not a gate row) | none |
| M3-12c, M3-40a, M3-26 | DROPPED (superseded by 12d; folded into F2-1 and F5-3) | `m3-replan.md` s.1 |
| M3-B30 / B32 / B33 the 30 bosses | BLOCKED: manager (yes on the six, M4 review) | none |

Counts: 39 DONE, 3 RUNNING agents (UI look pass covering M3-F6-2, M3-F9-6 and the HUD; gate fixes; M3-06), 20 LEFT (M3-07, 35, 36, 17, 18, 19, 21, 22, 27, 28, 37, 38, 41, 23, 43, 45, F11-2, 50, 51, 52), 5 DROPPED or DEFERRED (M3-15, M3-16, M3-44, M3-12c, M3-40a/26 folded), 3 BLOCKED (manager). The 20 LEFT ids dispatch as 9 briefs (W1-A, W1-B, W1-C, W2-A to W2-F) plus the close-out and the main session's uploads and looks.

## 2. What is left: smallest set for G1 to G22, two waves
Budget facts. World 5,757 of 6,000 parts (zones 2,323; hub 2,186; plots 1,248). The hub + plots 3,434 against the spec's 3,000 is a sub-budget inside the 6,000 total. 243 parts are free. Streaming is on (zone regions Atomic).
**Cuts and simplifications (recommended; each is a TEAM CALL to log, none touches the manager's words):**
1. **Cut M3-15/16 as tasks.** M3-14 already put 6 props, a landmark (49 to 57 tall) and 2 mountains a zone on the shoulder. Amend G6 to "6 props + 1 landmark a zone, by name from the skin folder" (the pack's 8 a zone is not the manager's; the review package lists it). Saves about 60 parts and a builder task.
2. **Hub + plots 3,000 sub-budget: superseded by the 6,000 world total.** Keep `FLOOR_CELL` 8 (the hub look PASSED at 8; the manager liked it). If M3-41 measures trouble, the lever is `FLOOR_CELL` 16 in BuildHub (about -900 parts), re-run BuildHub only.
3. **New world parts in wave 1 capped at 150 in total:** hazards +60 (voxel log at most 24 parts; the other five hazards restyled by colour and stripe on their existing parts), bags +0 (six models of at most 16 parts each replace the one bag on each plot), water at most 10 (flat planes only, no deep plane), Clouds sky 0 (an instance).
4. M3-44 stays deferred. M3-37 is wells only. M3-27 is paper from existing evidence.
Status of the two named looks: **hazards look (M3-18) not started** (`BuildHazards.lua` is the M2 builder; only the throat frame plates exist); **zone lighting (M3-21) not started** (skin keys and `SetupLighting` exist, no controller).

### Wave 1 (parallel, disjoint files; start when the running agents land)
| Task | Owner (model) | Files | Studio | Brief (paste) |
|---|---|---|---|---|
| W1-A: M3-18 + M3-19 + M3-17 + stream modes | builder (sonnet; opus if it fails twice) | `studio/BuildHazards.lua`, `studio/BuildBags.lua`, `studio/BuildExtras.lua` (water, Clouds), `studio/checks/World.lua`, `Skins/*/Dressing.lua` hazard, bag, water and sky rows, `Skins/*/Models.lua` bag rows | own (L), builds in order | 1. Rebuild the six hazards to the style guide (Rolling Log first: voxel log, striped band each end, striped run strip, 0.6 s warning kept) with hit shapes equal to `Config.Hazards` within 0.1 stud; build six bag models (Starter, Sand, Plank, Ice, Lava, Star), swapped by plot attribute `BagTier` on all 8 plots, punch point unchanged. 2. Add stud water (`#57BDE6`, Transparency 0.25) at the style guide's water spots and the `Clouds` sky; no Terrain water. 3. Part budget: at most +150 parts for all of it (counts in the evidence); ZFIGHT 0; re-run `SetStreamingModes.lua`, `check_streaming`, `check_labels`, hub jump test unchanged; write `checks/World.lua` for G5 (regions equal Config, 6 gates, no visible pad squares, water, Clouds, no Terrain) and G6 as amended. Evidence `verification/m3-17-18-19-world.md`. Reads `m3-hazards-and-bags.md`, `m3-lane-and-zones.md`. |
| W1-B: M3-21 zone lighting controller | scripter (sonnet) | `Controllers/ZoneLight.lua` (new, started through the AUTO_START seam, no Main edit), `studio/checks/ZoneLight.lua` | gate (orchestrator's turn) | Client controller: as the player crosses each gate, tween Lighting tint, Atmosphere and OutdoorAmbient to the zone row of `Skins/*/Lighting.lua` (key contract in its header), phone fallback rows, no ClockTime change; nothing written when the zone is unchanged; Reduced motion = snap. Check: six zones reach their values within 2 s, back in the hub returns the base, no leaks in Lighting. Evidence `verification/m3-21-zone-lighting.md`. |
| W1-C: M3-F11-2 save keys | data-engineer (sonnet) | `Data/Schema.lua`, `Data/Migrations.lua` if needed, `Config/Data.lua`, `studio/checks/Saving.lua` | gate | Add `settings.shake` (boolean, default true) and `settings.reducedMotion` (boolean or nil = follow Roblox) to save v3 as additive keys with `Schema.clamp` repair; old v1, v2, v3 records load; write path validated; Feel already reads them from `Profile.Changed`. Saving a-d keep passing (52/20/23/42 plus new rows). Evidence `verification/m3-f11-2-settings-keys.md`. |
Main session during wave 1: uploads (section 3), then sync, SetupPets, on-screen looks of the world (zones, hazards, bags) for M3-23.

### Wave 2 (after wave 1 lands, the UI look pass lands and the uploads are read back)
Studio lock order: W2-A, then W2-C. Everything else is code-only and rides the orchestrator's gate turn.
| Task | Owner (model) | Files | Studio | Brief (paste) |
|---|---|---|---|---|
| W2-A: M3-28 + M3-22 + M3-43 | scripter (sonnet) | `studio/checks/Hazards.lua`, `HazardWay.lua`, `HubMeasure.lua`, `Plots8.lua`, `Systems/Plots.lua`, `Controllers/Fight.lua` raycast sites only | own (L) | 1. HazardWay: for each of the six hazards sample the cycle and prove a way through every time and the position shown 0.6 s ahead; Hazards hit checks on the real shapes; log hit rate on a walking carrier. 2. Plots wiring: fill order from `Config.Base`, raycasts exclude fences, walls and blockers (CanQuery is not enough), fight spots near region walls. 3. HubMeasure: walk, run and carry times from all 8 bag pads at walk 24 (play mode, split across calls under 60 s); Plots8 for G4 (17 spots, crate, sign, board, spawn faces bag, no lock parts). Evidence `m3-28-hazard-checks.md`, `m3-22-plots-wiring.md`, `m3-43-hub-measure.md`. |
| W2-B: M3-36 + M3-37 + M3-38 + M3-F11-2 rows | gui-designer (sonnet) | `Skins/*/Icons.lua` (both skins, same keys), `Ui/*` screens (wells, Settings), `Main.client.lua` binding lines | gate | 1. Wire the 7 icon ids and 7 pet portraits from `verification/m3-35-uploads/images.txt` (no black square left, HUD Pets button included), put the six boss and pet renders in the wells. 2. Bind every screen and set a gamepad selection order (Input.on sell and shop fire; all actions by key, tap, pad). 3. Settings gets two toggle rows, Screen shake and Reduced motion, writing the W1-C keys; every surface keeps the stud tile, 14 px text and 44 px targets at 874 x 402 and 640 x 300. Evidence `m3-36-icons-in-place.md`, `m3-37-wells.md`, `m3-38-binding.md`. |
| W2-C: M3-41 performance | performance-optimizer (opus) | `studio/checks/Perf136.lua`, `verification/m3-41-performance.md` | own (L), after W2-A | Measure on the phone profile: parts, triangles, memory, frame time with 136 placed (richer idle), 30 roamers walking with auras, 8 carried, 8 players' pets (24 followers). Measure roam traffic: `Zones.Roam` 398 B/s per player was measured at the gate; report it against 2x the contract's estimate and per 8 players, plus the whole Net budget. Set the M5 budgets; route fixes by name (first lever `FLOOR_CELL` 16); reduce nothing yourself. |
| W2-D: M3-23 Look review | art-director (opus) | `audits/m3-23-look-review.md` only | none | Review the main session's screenshots (zones, hazards, bags, pets, auras, the six bosses and two stand-ins, every screen, the HUD after the look pass) against `style-guide.md` and `m3-world-look.md`; one list of mismatches with owners; start after W2-B lands and the main session's looks are in `m3-w5-look/`. |
| W2-E: M3-45 inventory | any (haiku) | `assets.md` rows, `verification/m3-45-inventory.md` | gate (`Assets` check) | Every asset id in `Skins/*` is in `assets.md`, group-owned, and `PreloadAsync` loads it (64 icons, 7 new, pet portraits, pet meshes and atlases, stud, renders, sounds, clips). Report missing ones; do not guess ids. |
| W2-F: M3-27 + M3-52 | producer (sonnet) | `verification/m3-section13.md`, `board.md`, `build-state.md`, `review-m3.md` list | none | Write G21: each section 13 item with its number and source file (lighting from `m3-20-lighting.md`, plots from `m3-13-plots.md`, sizes, triangle budgets from M3-41), the 30 designs and three body types listed BLOCKED. At the end, update the board and the review list. |

### Close-out (not a wave)
1. **M3-50 gate** (scripter sonnet; opus on failure; Studio own): wire `CheckAll`/`Gate.lua` to the revised rows G1 to G22; fold in M3-07 (run BurstValues, Curves, FightCamera, MovesM2Real, Spin, Policy, Offline, ShopClient, Huss e under the release huss; fix expectations that were the ring's, each change listed); report `m3-gate.md`. 2. M3-51 on-screen rows (main). 3. File > Save to Roblox. 4. M3-52. 5. Local commit in the game repo (not pushed).

Row coverage: G1 M3-06, M3-07 via M3-50; G2 M3-50; G3 done, re-run in M3-50; G4 W2-A; G5, G6 W1-A; G7 W1-A + W2-A; G8 W1-A (bags) with stand-ins and pets done; G9 UI look pass + M3-50 (`UiStudScan`); G10 main uploads + W2-E; G11 W2-A; G12 to G19 done (open rows with the gate fixes); G20 W2-C; G21 W2-F; G22 `StudDistance` in M3-50 + OS7.

## 3. Main-session list for the M3 close
**Uploads owed** (no Chrome connected; Studio Asset Manager bulk import through computer use, creator = the group, with the `studio` + `computer` locks, one turn):
- 7 icons: `assets-src/icons/pets.png`, `focus.png`, `vault.png`, `mult.png`, `event.png`, `titan.png`, `rareRush.png`.
- 7 pet portraits: `assets-src/renders/pet_power`, `pet_cash`, `pet_zoom`, `pet_brawler`, `pet_guard`, `pet_focus`, `pet_vault` (`.png`).
- The sell icon image id (decal 90875514344468; read the Image id).
- Read each Image id back as for the earlier decals (`verification/m3-35-uploads/decals.json`, `images.txt`), write them to `images.txt` and `assets.md`; W2-B wires them into both skins' `Icons.lua`. Not yet needed: the two particle images (Q-FX2).
**On-screen looks owed** (each `UNVERIFIED` until looked at; `computer` lock; phone 874 x 402 and 640 x 300, then desktop):
| Row | What | Hook or camera |
|---|---|---|
| OS1 | HUD, Upgrades, Pets, shop, spin, settings, confirm, hold bar at both phone sizes, stud tile visible, no white tiles, icons in place | `ScreensUpShow` (rich/poor/max/hidden/hearts8), `ScreensUpVp`, `ScreensPetsShow` (mixed/full/none), the Screens A/B/C check attributes |
| OS2 | each zone from its gate, walled regions, mountains, shoulder props, landmark | cameras in `m3-14-lane.md` items 1 to 7; hub cameras L1 to L6 in `m3-13-plots.md` |
| OS3 | HUD over the Ice Blocks ground and the lane, icons in place | play mode, zone 4 |
| OS4 | six bosses on base pads (richer idle), roaming with walk cycle, carried, signature at the fight camera, two stand-ins in a zone | `HFB_FxShow` = `<creatureId>:walk/turn/pad1..4/notice/cheer`, `HFB_ForceRoam` = `z1_roam1=z3_t2`, `HFB_GrantBoss`, `HFB_MovesReport` |
| OS5 | a fight started on a roaming boss at phone size, aura and attack effect, each hazard mid-cycle, the new log | `HFB_FxShow` = `<id>:aura/windup/impact/lastHeart/enrage/defeat`, `HFB_FxQuality`, `HFB_SetPower`, `HFB_SetZonesBeaten` |
| OS6 | the release bar: hold, perfect, near, far, tap, PERFECT above the button | `HFB_SetPower` 25+, the zone 1 anchor |
| OS7 | stud look beside the manager's grey part (G22 pair), the plot from the bag pad, front wall 24 | hub camera L2 |
| OS8 | pets following at phone size, another client's pets | `HFB_PetForce` = all seven ids (first 3 follow), two-player test |
| Feel | the ten checks in `verification/m3-feel.md` | `HFB_FeelShow` (hussThree ... zoneEntered), `HFB_FeelOptions` shake=off, reduced=on; set a different value each time |
| World lights | L1 floor colour, L13 shade, zone tints | `m3-20-lighting.md` list; the zone controller after W1-B |
Also: the review line label floats in the hub (review-only; `RemoveReviewLine.lua` before any publish); carried M2 items O1, O5, O6, O8 and crate TAKE go to the M4 review package, not the gate.
**Saves and the commit:** File > Save to Roblox after the uploads, after wave 1 builds and the sync, and after the gate; one local commit in the game repo at M3 close (the repo has a large unstaged diff; stage by area, no push). Dashboard: reword Auto Punch and Perfect Auto Punch descriptions for the release huss (pack-approved). Not the team's: the 5 steal items off sale, pet prices (Q12), the stray `C:/team/verification/m1-chomp-frog/` and `C:ssets-src` folders.

## 4. M4, first cut (waves updated; stop after the review package)
What changed since `m3-replan.md`: F10's numbers and contract exist (`Config.Events` TITAN and Rare Rush, `Events` remote family stubs, roamer ids `z<z>_titan`, `variant` in `Fight.State`, `Hud.eventSlot()` 340 x 40 reserved); the Roam a check's two open rows (Rare Rush own pays 55 vs 51.4, minLivePerZone 2 vs 3) are F10-1's to settle. The F11 Feel layer exists with 20 events, so M4 adds sound and the missing events, not a new layer. Steal and shield sounds and effects are gone.
| Wave | Tasks (owner, model) |
|---|---|
| M4-W1 | M4-01 sound map per `pack/sound-direction.md` minus steal and shield, plus upgrades, pets, roaming steps, auras, Feel events (hit, heartbeat, defeat slow-mo), events; candidates and the listening page (audio-specialist, sonnet). M4-F10-1 events server filling the stubs: Titan and Rare Rush through the Roam API, server-wide announcement, test hook, saves per D (scripter, opus; own). M4-02 effect gaps only: event arrival, Rare Rush, Titan, buy and equip rows in `Config.Feel.EVENTS` (animator-vfx, sonnet). M4-03 UI motion states (gui-designer, sonnet). |
| M4-W2 | M4-F10-2 banner and announcement in the reserved slot, stud tile, never over the Huss button (gui, sonnet). M4-F10-3 ultra look: variant scale, tint, strongest aura, arrival (animator, sonnet). M4-04 upload the picked or first-candidate sounds (main; the audio yes covers it). M4-05 sound hooks as `sound` keys on the Feel rows and BossMoves/BossFx events through the Audio controller, mix groups, ducking, `Music.client.lua` (scripter, sonnet). |
| M4-W3 | M4-06 Feel pass review incl. Q-FEEL1 switches (animator + audio, sonnet). M4-Q1 Friction walk-through of the first session with upgrades, pets, roaming fights, events, Settings on a phone (gui-designer sonnet + game-designer opus). M4-07 sync test at 60/30/15 with real sounds (scripter, sonnet; own). M4-50 gate (scripter, sonnet; own). M4-51 on-screen and listen list (main). |
| M4-W4 | M4-52 review package; save; commit; STOP. |
**Review package contents** (`team/review-m4.md`): (1) what to play and in what order, with the hooks; (2) every change from the pack by the manager's direction (walls 40 hub / 32 zones, hub 412 x 216 and Q9, floor cell 16 in zones, no pad squares, props 6 a zone, lighting values, release huss, no stealing, Feel layer past the style guide: Q-FEEL1); (3) the model review line (six bosses by 11 moves, the avatar clips, removed by `RemoveReviewLine.lua` before publishing) and the six bosses' sheet; (4) the stand-ins note: 30 same-zone stand-ins at tier size, marked, with two screenshots, the 30 designs BLOCKED for the manager's yes; (5) the pets: seven voxel pets, three reuse live passes, four use id 0, portraits, prices Q12; (6) the 5 steal items off sale; (7) questions Q1 to Q17, Q-FX1, Q-FX2, Q-FEEL1 with their defaults; (8) the carried playtest list O1, O5, O6, O8, crate TAKE (O7 minus steal), haptics on a phone and a pad; (9) published-only checks (`m2-18-robux.md`); (10) spend (Higgsfield 2.0 credits this build, balance 32.96), the state of the place and what exists only in it; (11) M5 notes: cross-server events (MessagingService), Titan Hour, the 30 bosses, front wall height, Chomp Frog and Star Golem notes.
