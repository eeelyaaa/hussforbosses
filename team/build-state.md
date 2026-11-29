# Build state: huss-for-bosses

The orchestrator rewrites this file before and after every wave. A new session reads it first and trusts files and
`git status` over anything written here about work "in flight".

Updated: 2026-11-28 (producer, M4-52 review package)
Milestone: M3 CLOSED (commit 612b32e: 19 PASS, 1 FAIL G10 ownership, 2 UNVERIFIED). M4 CLOSING: systems built and checked, the M4 gate (`verification/m4-gate-run.md`) and the friction pass (`audits/m4-q1-friction.md`) are pending. REVIEW PACKAGE WRITTEN: `team/review-m2-m4.md` (21 decisions waiting). M3 history below is kept for reference.
What remains before the stop: M4 gate and friction file land, main session uploads (sounds, 15 icons/portraits, G10 re-import), on-screen looks, final save, commit, then STOP for the manager's playtest. M5 afterwards (review section 7).
Old header: M3 (World and UI), IN PROGRESS since 2026-11-26. M1 and M2 records: git history (M1 a70ff0f, M2 02d1d52, M2 state 764b242); evidence in `verification/m1-*`, `m2-*`, `board-archive.md`.
Stop at: M4 (`/build huss-for-bosses until M4`), then a full review package covering M2 to M4 (`team/review-m2-m4.md`, written 2026-11-28).

## Next action
Spec: the manager's feedback of 2026-11-27 (decisions.md, F1 to F10) and the note of 2026-11-28 (F11 feel). Close M3 with `requirements/m3-close-plan.md`: 39 tasks DONE, 3 agents RUNNING, 20 LEFT. Order: let the running agents land -> main session uploads (below) -> wave 1 (W1-A builder: hazards, bags, water, sky; W1-B zone lighting; W1-C settings save keys) -> sync + world looks -> wave 2 (W2-A hazard/plots/hub checks, W2-B icons/wells/binding/Settings rows, W2-C performance opus, W2-D Look review opus, W2-E inventory, W2-F section 13 + board) -> M3-50 gate, M3-51 looks, save, local commit -> M4 waves -> review package, stop.
Cuts recommended in the plan (to log as TEAM CALLs): M3-15/16 dropped as tasks (M3-14 built 6 props a zone; G6 amended); hub + plots 3,000 sub-budget superseded by the 6,000 total (lever: `FLOOR_CELL` 16 in BuildHub); new world parts capped at +150.

## In flight (spawned, not yet checked)
- UI look pass (gui-designer opus, L `gui-lookpass`): HUD tiles show no studs and are inconsistent (Pets/Rebirth/Settings plain white), ScreensUp 1731/45 (13.2 px text at 640x300, slot badge), ScreensPets 414/1 (Strip.Hint 13.2 px). Covers M3-31, M3-F6-2, M3-F9-6.
- Gate fixes (scripter sonnet, L `scripter-gatefix`): Roam a 17/2, RoamClient 19/1 (hub draws zone 1 roamers), ClientPunch fight 9/1, Huss e (split to fit the 60 s call) and ShopClient re-run.
- M3-06 exploit review (qa opus, read-only): `audits/m3-06-exploit-review.md` (release huss, Training, Pets, roam start).

## Done since M2 (one line each; the board has the rows)
- M3-00 baselines `m3-00-baseline/`; M3-01 `requirements/m3-release-huss-numbers.md`; M3-02 `m3-02-contract.md`
- M3-03 huss server `m3-03-huss-server.md`; M3-04 client `m3-04-huss-client.md`; M3-05 hold bar `m3-05-hold-bar.md`
- M3-08c walk speed `m3-walk-speed.md`; M3-10 `m3-10-stud-diagnosis.md`; M3-11 `m3-11-stud-look.md`
- M3-12d hub (24-40 stud walls, BuildHub PASS) `m3-12-hub.md`, look `m3-w3-look/`; M3-WL spec `requirements/m3-world-look.md`
- M3-13 plots (BuildPlots PASS, ZFIGHT 0) `m3-13-plots.md`; M3-14 six walled zones (BuildZones PASS, 5,757/6,000 parts) `m3-14-lane.md`
- M3-F8-1 no stealing `m3-no-stealing.md`; M3-FB feedback design `requirements/m3-feedback-design.md`; BM `requirements/m3-boss-motion-and-auras.md`
- M3-F2-1/F3-1 walk cycles and idles `m3-f2-f3-motion.md`; M3-F4-1 auras `m3-f4-auras.md`; M3-F11-1 Feel layer (50/0) `m3-feel.md`
- M3-20 lighting (43/0) `m3-20-lighting.md`; M3-FC-1 contract `m3-fc-contract.md`; M3-FC-2 save v3 `m3-fc-saving.md`
- M3-31/32/33 HUD and screens `m3-31-screens-a.md`, `m3-33-shop-screens.md`; M3-F6-2 `m3-f6-upgrades-ui.md`; M3-F9-6 `m3-f9-pets-ui.md`
- M3-F1-1/F5-1 roam server `m3-f1-f5-server.md`; M3-F5-3 roam client `m3-f5-client.md`; M3-F1-2 stand-ins `m3-f1-standins.md`
- M3-F6-1/F7-1 upgrades server `m3-f6-upgrades-server.md`; M3-F9-1 `requirements/m3-pets-look.md`; M3-F9-2 `m3-f9-pet-models.md`; M3-F9-3 import `m3-f9-pet-import.md`; M3-F9-4 `m3-f9-pets-server.md`; M3-F9-5 `m3-f9-pets-client.md`
- M3-30 kit `m3-30-kit-layer.md`; M3-34 icons `m3-34-icons.md`; M3-39 renders `m3-39-renders.md`; M3-36 art for 7 new icons (2.0 credits) `m3-36-new-icons.md`
- W2/W3 integration gate (E2E 20/0, play start clean, pads retired server-side) `m3-w3-gate.md`; W0/W1 gate `m3-w1-gate.md`; orchestrator play look `m3-w4-look/`
- The place was saved to Roblox at 05:09 (after the integration run). Repo edits since are not synced.

## Owed by the main session
- UPLOADS (no Chrome connected: Studio Asset Manager bulk import via computer use, group-owned): 7 icons (`assets-src/icons/` pets, focus, vault, mult, event, titan, rareRush) + 7 pet portraits (`assets-src/renders/pet_<id>.png`) + the sell icon (decal 90875514344468, read the Image id). Ids into `verification/m3-35-uploads/images.txt`, `assets.md`; the gui wires `Skins/*/Icons.lua`.
- ON-SCREEN looks per OS row with hooks (close plan section 3): OS1 screens (`ScreensUpShow`, `ScreensPetsShow`), OS2 zones, OS4/OS5 (`HFB_FxShow`, `HFB_ForceRoam`, `HFB_GrantBoss`), OS6 hold bar, OS7 stud pair, OS8 (`HFB_PetForce`), Feel (`HFB_FeelShow`, `HFB_FeelOptions`; `m3-feel.md` list), lighting L1/L13. Photos feed M3-23.
- Play-look items still true: review line plates change and an R6 dummy is not stuck on "- break -"; no white HUD panels and no client errors; crate TAKE by hand (E, X, tap); fight camera and PERFECT float at phone size; world labels at phone size; bosses roaming; respawn while carrying returns the boss; player 2 sees gloves and punches.
- File > Save to Roblox after uploads, wave 1 and the gate; local commit at M3 close (large unstaged diff; stage by area; never push); reword Auto Punch and Perfect Auto Punch dashboard descriptions for the release huss.
- Manager's, not the team's: take the 5 steal items off sale (manager-todo 2a); pet prices Q12; stray `C:/team/verification/m1-chomp-frog/` and `C:ssets-src` folders.

## Fix-up list (open items only)
- Gate open rows (RUNNING): Roam a (Rare Rush own pays 55 vs the check's 51.4; minLivePerZone 2 vs 3: settle with M4-F10-1), RoamClient hub-draw row (zone 1 room is within the 190-stud draw distance), ClientPunch fight Miss row, Huss e and ShopClient not run, NoDelay/BurstValues/Curves/FightCamera/MovesM2Real/Spin/Policy/Offline not run (M3-50, M3-07).
- Settings rows (Screen shake, Reduced motion) + save keys `settings.shake`, `settings.reducedMotion` (W1-C, W2-B; spec `requirements/m3-feel.md`).
- Roam traffic: `Zones.Roam` 398 B/s per player measured; M3-41 reports it against 2x the contract and per 8 players.
- Re-run `studio/SetStreamingModes.lua` after the plots/zones rebuilds (W1-A). Hub jump test again after any hub build.
- HUD Pets icon is a black square until the icon upload and wiring (W2-B).
- Hub + plots 3,434 parts vs the 3,000 sub-budget (recommend superseding; see close plan).
- Feel client effects in play are UNVERIFIED (the MCP shows the server console only); haptics UNVERIFIED (phone and pad).
- Q-FEEL1: hit stop, defeat slow-mo, camera pull are ON past the style guide (manager's call at the M4 review). Q-FX1, Q-FX2 in manager-todo.
- The review line world label floats in the hub (remove before publish: `studio/RemoveReviewLine.lua`).
- The M2 carryover list (`requirements/m2-carryover.md`) minus steal items; the M2 UNVERIFIED looks (`verification/m1-exit-checks.md`, `m2-30-onscreen.md`) fold into the OS rows and the M4 review.
- Held for the manager at M4: front wall height, hub size (Q9 note), Chomp Frog and Star Golem notes, the 30 bosses (BLOCKED).

## Notes to carry into briefs (still true)
- UI STUDS (manager, 2026-11-26): every HUD/screen element gets the stud tile, no flat surface; strict audit in `Kit.studAudit`. Put it in every UI brief.
- MAP STYLE (manager, 2026-11-26): tall studded walls, a walled lobby, fenced plots. Principles only; read the 2026-11-26 scout observations first.
- Walk speed 24; the Studio account owns the real passes (walks 30 in play): checks force `PassOwned` off, and stub `Shop.setPromptFn` and restore it.
- World labels in studs, never constant screen size. Streaming on. The skin rule (no names, colours or asset ids outside `Skins/`).
- Zone/roam facts: gate of zone n at Z 236 + 120 (n-1); pad Models stay as invisible data; roamer ids `z<z>_anchor`, `z<z>_roam<k>`, `z<z>_titan`; run `BuildSlice -> BuildStrip -> BuildHazards -> BuildZones` in that order.
- Client console is not visible through the Studio MCP; `run_code` runs in the edit DataModel even during play; a play call stops near 60 s: split long checks.
- Stand-ins: `Skin.creature(id)` and `Skin.standInIds()`; a stand-in is the same-zone base model at tier size.
- A sync pulls everyone's files: report a broken file you do not own; the orchestrator syncs once per wave.

## Exists only in the place (hand-built; needs a save)
- The `HussForBosses` marker on Workspace, the `ServerStorage.DevSync` loader and the synced scripts (rebuild steps in `team/CLAUDE.md`).
- The seven imported pet meshes in `ServerStorage.PetScratch` (uploaded assets live on Roblox); `ReplicatedStorage.PetTemplates` is built by `studio/SetupPets.lua`.
- The boss review line and its driver (rebuilt by `studio/BuildReviewLine.lua`; remove before publish).

## Milestones
| # | Status | Checked how | Commit |
|---|---|---|---|
| M0 | done | `verification/m0-setup.md` | 96bbb68 |
| M1 | done | `verification/m1-exit-checks.md` | a70ff0f |
| M2 | done | `verification/m2-gate.md` | 02d1d52 |
| M3 | in progress | `verification/m3-gate.md` (to write) | |

## Spend
Higgsfield credits used in the build: 2.0 (7 icons). Balance 32.96. TEAM CALLs: see `decisions.md` (many since M2).

## Orchestrator addendum 2026-11-28 (after the producer's rewrite)
- THE PLAN for the rest of M3 and M4: `requirements/m3-close-plan.md`. Accepted its cuts: M3-15/16 folded (G6 = 6 props a zone), world budget 6,000 total (lever FLOOR_CELL 16), M3-44 deferred.
- IN FLIGHT: UI look pass (gui opus, `gui-lookpass`); gate fixes + settings save keys = W1-C (scripter sonnet, `scripter-gatefix`); M3-06 exploit review (qa opus); W1-A hazards/bags/water/sky (builder sonnet, `builder-closeA`); W1-B zone lighting controller (scripter sonnet, `scripter-zonelight`).
- NEXT: wave 2 of the close plan after these + the uploads (main session: 7 icons + 7 pet portraits by Studio Asset Manager; no Chrome connected).
- 2026-11-28 06:04 (orchestrator): LANDED + Studio-verified: UI look pass (HUD studs PASS by look, verification/m3-w5-look/), gate fixes (all 5), exploit SF1-SF3 fixed (audits/m3-06-exploit-review.md "Fixes"), W1-A hazards/bags/water/sky (World 30/0, world 5,797/6,000), zones in play (roamers + rarity tags seen). W1-B zone lighting code-only (check not run). PLACE SAVED 06:04.
- IN FLIGHT: look fixes + W2-A (scripter sonnet, `scripter-closeA`): label near-clamp, pets smaller/wider, BagSwap into src, ZoneLighting check, hazard/plot/walk-time checks; M3-41 performance (opus, `perf-m341`); M3-23 Look review (art-director opus, read-only) -> audits/m3-23-look-review.md.
- THEN: W2-B gui (wire uploaded icon/portrait ids, wells, gamepad order) after the main session uploads (Studio Asset Manager); apply the Look review's M3 fixes; M3-50 gate (sonnet); on-screen looks at phone sizes (emulator) incl. FIGHT on the Huss button, a fight, auras (`HFB_FxShow`), feel (`HFB_FeelShow`), Pets/Shop/Settings screens; save; commit M3; then M4 per the close plan.
- 2026-11-28 06:52 (orchestrator): Studio-verified: look fixes (tags, pets 0.75, BagSwap in src, ZoneLighting 32/0, HazardWay 32/0, Plots8 20/0, walk 5.7-7.0 s), HUD white stud buttons (UiLook 346/0; phone look PASS verification/m3-w6-look/), world rebuild (World 30/0). M3-41 performance MEASURED (verification/m3-41-performance.md): FAIL at full hub: 763k triangles with 136 placed bosses (budget 300k), shadow draw calls 196 (120); everything else PASS (scripts <= 1.05 ms, server 0.06 ms, roam 420 B/s per player). PLACE SAVED 06:52.
- IN FLIGHT: performance fixes (scripter sonnet `scripter-perf` + builder part in the same task): placed-boss distance/LOD budget, floor CastShadow off, roamer pooling; then M3-50 GATE (sonnet).
- OWED by the main session: uploads (6 icons + 7 pet portraits; the dog `pets` icon is rejected, Pets slot uses the pet_cash portrait); phone looks of the Huss button/FIGHT/fight/auras/feel/Pets/Shop/Settings; commit M3 after the gate.
- M4 STARTED EARLY (2026-11-28, beside the M3 gate run): M4-01 sound map + candidates + listening page (audio sonnet); M4-F10-1 events server: Titan + Rare Rush + announcements (scripter opus, `scripter-events`); M4-F10-2 event banner UI (gui sonnet, `gui-banner`). M3 is NOT closed until verification/m3-gate-run.md is in, fixed, and committed.
- 2026-11-28 (orchestrator): M4 LANDED: M4-01 sound map (83 keys, listening page assets-src/audio/m4/candidates/index.html, upload tiers assets-src/audio/m4/upload-list.md; Higgsfield 8.72 credits, balance 24.24; MUSIC LICENCE open: music id stays 0 until the manager answers); M4-F10-1 events server (Titan + Rare Rush + announcements; all phases PASS in Studio; first Titan >= 15 min after the first player; two-real-player Titan fight UNVERIFIED); M4-F10-2 banner (ScreensEvent 356/0; no zone arrow: Arrow has no aiming API).
- IN FLIGHT: perf fixes + M3 gate (`scripter-perfgate`); M4-F10-3 Titan look (animator sonnet, `animator-titan`); M4-05 sound wiring + banner hooks (scripter sonnet, `scripter-sound`).
- OWED by the main session: uploads = 6 icons + 7 pet portraits + audio tier A (29 files) by Studio Asset Manager (no Chrome connected); paste ids into Icons.lua / Sounds.lua (both skins); looks: Huss button/FIGHT/fight/auras/feel/Pets/Shop/Settings/banner/Titan on phone; M3 commit after the gate.
- 2026-11-28 (orchestrator): M3-50 GATE RUN (verification/m3-gate-run.md): 16 PASS, 3 FAIL (G2 old checks alone: Bag/b, Base/b, Rebirth/a, Curves, FightCamera a/b + check_streaming hits Audio.lua 271/1465; G9 ScreensA pets expectation + ScreensC starter offer; G15 Feel shake peak 13.67 vs 2.5 studs), 3 UNVERIFIED (G10 no Assets check, G21, G22). PERF FIXED: 136 placed, phone profile: triangles 765k -> 215k, shadow calls 158 -> 73, script 1.92 -> 0.89 ms (PlacedLod + Config/Perf, ApplyShadows, roamer pool). Place UNSAVED since 06:52 (ApplyShadows + BuildHub re-run applied).
- IN FLIGHT: INTEGRATION 2 (scripter opus, `scripter-integ2`): gate FAILs, UNVERIFIED rows, first runs of AudioM4 / SyncTest / Titan fx / Events + banner together, Titan patches, extended end-to-end, perf re-measure -> verification/m4-integration.md.
- THEN (main session): Studio turn: uploads, looks on phone (Huss button, FIGHT, fight, auras, feel, Titan, banner, Pets/Shop/Settings, far placed bosses = coloured blocks: OS4 look), save, COMMIT M3 (+M4 code) locally; M4 remainder: Feel pass review (animator + audio), Friction walk-through M4-Q1 (gui sonnet + game-designer opus), M4 gate, review package (producer), final save + commit, STOP.

- 2026-11-28 11:34 (orchestrator): M4 CLOSING STATE. Final sync 152 scripts, syntax 0 bad, place clean, FILE > SAVE TO ROBLOX 11:34. M4 gate (verification/m4-gate-run.md): 7 PASS, 3 FAIL (asset ownership G10/F12; FightCamera at 2208x487; PetsClient probe isolation), 4 UNVERIFIED (sound rows: ids 0; second client; Perf136 re-run). Friction S fixes 1-7 built + checked. Pets fresh-profile resend added (Pets/d 8/0). Review package: team/review-m2-m4.md. STOP POINT REACHED ("until M4 then give me everything i need to review").
- NOT DONE (carry to the next session): uploads (6 icons + 7 pet portraits + audio tier A 29 files; no Chrome connected; Studio Asset Manager route not completed) and pasting ids into Icons.lua / Sounds.lua; on-screen looks nobody has done (a fight, auras, feel effects, Titan, banner, Pets/Shop/Settings at phone size, 640x300, zones 2-6, far placed-boss blocks); FightCamera ultrawide fix; PetsClient probe fix; Perf136 re-run; audio uploads need the manager's music-licence answer for `music`.

## M5 STARTED 2026-11-28 (the manager: "upload everything, take my notes - and begin working on m5. build it out.")
SPEC: decisions.md, "The manager's feedback after the M4 review and playtest (2026-11-28)" G1-G16, P1-P6. Screenshots: verification/m5-manager-playtest/.
- IN FLIGHT: M5 design numbers -> requirements/m5-design.md (game-designer opus); playtest bugs P1 pets-none, P2 tag flicker, P6 auras don't follow (scripter opus, `scripter-p126`); UI P4 studs under text + clipped text, P5 upgrades in one place, G9 alert badges (gui opus, `gui-p45`); UPLOADS via the manager's Chrome (macOS browser connected; recipe proven: "HFB icon focus" uploaded by the orchestrator): 12 more images + 29 tier-A sounds (general agent sonnet) -> verification/m5-uploads.md, m5-uploads-decals.lua; Sounds.lua ids pasted by it.
- NEXT: producer (opus) plans M5 from m5-design.md -> requirements/m5-plan.md; main session resolves decal -> image ids in Studio (InsertService, as in M3-35) and wires Icons.lua (both skins); then M5 waves: world (zones longer/wider, fewer bosses, fill-in, remove runway arrows + gate signs, voxel arrow, bag boss model), UI (more fun, zone entry pop-up, pet pictures, alerts, daily/group/invite screens, tutorial), systems (fight-back mechanic, daily/group/invite rewards, funnel analytics, tutorial flow).
- Don't wipe the Studio test profile any more: the manager has progress.
- 2026-11-28 17:46 (orchestrator): uploads DONE (13 images, 29 tier-A sounds; verification/m5-uploads.md), image ids resolved + wired in brickbrawl Icons.lua (Pets slot = pet_cash picture), sound ids in Sounds.lua. Playtest fixes LANDED: P1 pets none (petsChosen), P2 tag hysteresis, P6 auras follow (PlaytestBugs 27/0), P4 text in clean wells + one stud grid + TextFit 528/1 (Pets desc at 640x300: fix = Kit.measure the DescWell), P5 upgrades in one place, G9 alerts (Config/Alerts.lua). ORCHESTRATOR LOOK (play, desktop): HUD Pets icon + Upgrades "!" badge PASS; Pets screen with real portraits, clean text wells PASS (verification/m5-manager-playtest/after-*.jpg). PLACE SAVED 17:46. Design: requirements/m5-design.md. Producer writing requirements/m5-plan.md.
