# Build state: huss-for-bosses

The orchestrator rewrites this file before and after every wave. A new session reads it first and trusts files and
`git status` over anything written here about work "in flight".

Updated: 2026-11-28 (producer, M5 plan; after the orchestrator's 17:46 note)
Milestone: **M5 IN PROGRESS** (the manager's notes after the M4 playtest + the pack's quality passes).
M3 CLOSED (612b32e), M4 CLOSED (8eaeaa3), M5 start committed (8591829: P1/P2/P6, P4/P5/G9, uploads wired, M5 design).
Stop at: the end of M5 (review package `review-m5.md`), unless the build line says otherwise.

## The plan
- SPEC: `decisions.md`, "The manager's feedback after the M4 review and playtest (2026-11-28)", G1-G16, P1-P6;
  screenshots `verification/m5-manager-playtest/`. Numbers: `requirements/m5-design.md`.
- PLAN: `requirements/m5-plan.md` (task table, hot-file owners per wave, waves, budget, main-session list).
- GATE: `requirements/m5-gate.md` (H1-H32 scripted, V1-V15 seen by the orchestrator).
- BOARD: `board.md`, section M5.

## Waves (one gate agent each: integration scripter, opus; only builders and the gate take the studio lock)
- W0 contract + specs: C-1 tech-lead opus; D-1 designer opus (paper); A-1, A-2 art-director fable (paper); I-1 gui sonnet; S-1 audio sonnet. Gate G0.
- W1 fight-back + zones: F-1, Z-2 opus; F-2, F-3, F-4, Z-1 (L), Z-3, B-1, U-1, S-2 sonnet. Gate G1.
- W2 rewards + tutorial: R-1, T-1 opus; T-2, RU-1, ZC-1, B-2 (L), HZ-1 (L) sonnet. Gate G2.
- W3 fill-in + fun pass: WF-1 (L), WF-2 (L), UF-1, UF-2, AN-1, EV-1, S-3, LF-1 sonnet; PERF-1 opus. Gate G3.
- W4 reviews: QA-1, FR-1 opus; LK-1, AU-1 fable; FR-2, FE-1 sonnet. Gate G4 (findings).
- W5 fixes + M5 gate: FX-1 opus, FX-2, FX-3 sonnet; G5; PERF-2 opus; PR-1 producer sonnet.

## Next action
Launch W0 (all six at once; no file overlap). After C-1: G0 (one full sync, the P126 re-runs Pets b/c and RoamClient
on a throwaway profile, PetsClient probe fix, the one TextFit fail: Pets description well at 640 x 300 ->
`Kit.measure` the DescWell), Save to Roblox, OS0 look at phone size. Then W1.

## In flight
- Nothing spawned for M5 beyond what 8591829 committed. Check `scripts/lock.sh` status before a gate.

## Landed since the M4 close (one line each)
- Uploads: 13 images + 29 tier-A sounds (`verification/m5-uploads.md`); image ids resolved and wired in `Icons.lua`
  (Pets slot = pet_cash picture), sound ids in `Sounds.lua`.
- P1 pets none (`petsChosen`), P2 tag hysteresis, P6 auras follow: PlaytestBugs 27/0 (`verification/m5-playtest-bugs.md`).
- P4 clean text wells + one stud grid (TextFit 528/1), P5 one Upgrades screen, G9 alerts (`verification/m5-ui-playtest-fixes.md`).
- Orchestrator look (play, desktop): HUD Pets icon, Upgrades "!", Pets screen with portraits and clean wells PASS
  (`verification/m5-manager-playtest/after-*.jpg`). PLACE SAVED 17:46.

## Owed by the main session
- OS0 look at phone size (874 x 402, 640 x 300): pets none, tags steady and auras following 20 s, wells and no cut text.
- Uploads in order: I-1 icons (W0); fight-back sounds (W1); bag boss + voxel arrow FBX import under the group, bag boss
  portrait (end of W1); tiers B/C + M5 sounds, badger portrait, `mult` icon (W3). `music` held for the licence answer.
- Re-import the 58 user-owned meshes/textures under the group (M4 F12; W3).
- File > Save to Roblox after every gate and import. Local commit at the M5 close (per wave if the manager says yes).
- Never wipe the Studio test profile (the manager has progress): use `HFB_SaveOff` + `HFB_TutorialReset` (in-memory).

## Open questions (manager-todo; defaults in use, none blocks)
Q8 the six bosses (no yes recorded: the 30 stay stand-ins); per-wave commits; group join setting; music licence;
cross-server Titan Hour (default after M5); review line removal (default M6); Q-M5-1..8; Q12 pet prices; 2a steal items
off sale; Referral Rewards banner (after one day live).

## Budget (TEAM CALL M5-PL-4; plan section "Budget")
Triangles in view <= 300k (215k now); world triangles hub <= 60k, zone room <= 45k; draw calls <= 150; shadow calls
<= 120; loaded parts <= 6,000; place total <= 11,000 (zones <= 1,000 each, skyline <= 300 Persistent); voxel models
<= 2k triangles. Re-measured by PERF-1 (W3) and PERF-2 (W5).

## Notes to carry into briefs (still true)
- UI STUDS: every panel, header, button, counter, card, slot and toast gets the stud tile; **text sits in clean wells**
  (P4, `Kit.textWell`), one stud grid per surface. Put it in every UI brief.
- MAP STYLE: tall studded walls, walled lobby, fenced plots; G2 no runway chevrons; G5 no gate sign boards.
- Walk speed 24; the Studio account owns real passes: checks force `PassOwned` off and stub `Shop.setPromptFn`.
- World labels in studs, never constant screen size. Streaming on. The skin rule (no names, colours or asset ids outside `Skins/`).
- M5 zone facts (after Z-1): gate of zone n at Z 236 + 200 (n-1), rooms 200 x 92, end wall Z 1436; every check reads
  `Config.Zones`, never a literal. Run `BuildSlice -> BuildStrip -> BuildHazards -> BuildZones` in that order.
- Roamer ids `z<z>_anchor`, `z<z>_roam<k>`, `z<z>_titan`; zone 1 gets a second anchor (the bag boss `z1_t0`).
- Client console is not visible through the Studio MCP; `run_code` runs in the edit DataModel even during play; a play
  call stops near 60 s: split long checks.
- A sync pulls everyone's files: report a broken file you do not own; the gate agent syncs once per wave.
- Hot files have one owner per wave (plan table); missing skin keys go to the gate agent.

## Exists only in the place (hand-built; needs a save)
- The `HussForBosses` marker on Workspace, the `ServerStorage.DevSync` loader and the synced scripts (rebuild steps in `team/CLAUDE.md`).
- The imported pet meshes in `ServerStorage.PetScratch`; `ReplicatedStorage.PetTemplates` is built by `studio/SetupPets.lua`.
- The boss review line and its driver (rebuilt by `studio/BuildReviewLine.lua`; removed at M6 by `RemoveReviewLine.lua`).
- Coming in M5: the bag boss and voxel arrow imports (scratch folders), set up by `SetupBosses.lua` / the arrow setup.

## Milestones
| # | Status | Checked how | Commit |
|---|---|---|---|
| M0 | done | `verification/m0-setup.md` | 96bbb68 |
| M1 | done | `verification/m1-exit-checks.md` | a70ff0f |
| M2 | done | `verification/m2-gate.md` | 02d1d52 |
| M3 | done | `verification/m3-gate-run.md` (19/1/2) | 612b32e |
| M4 | done | `verification/m4-gate-run.md` (7/3/4), review `review-m2-m4.md` | 8eaeaa3 |
| M5 | in progress | `requirements/m5-gate.md` -> `verification/m5-gate-run.md` | 8591829 (start) |

## Spend
Higgsfield credits used in the build: 10.72 (7 icons 2.0; two music tracks 8.72). Balance 24.24 (computed). I-1 reports
each new icon's cost and the balance.
- 2026-11-28 (orchestrator): M5 PLAN = requirements/m5-plan.md (6 waves W0-W5, each closed by an integration gate scripter on opus), gate rows requirements/m5-gate.md. W0 LAUNCHED: C-1 contract (tech-lead opus), D-1 economy retune -> requirements/m5-economy.md (designer opus), A-1 world fill + bag boss + voxel arrow spec -> requirements/m5-world-fill.md (art-director fable), A-2 fun UI spec -> requirements/m5-fun-ui.md (art-director fable), I-1 icons (gui sonnet), S-1 sounds (audio sonnet). THEN: W0 gate G0 (integration scripter opus: sync, run, PetsClient probe fix, TextFit Pets fix), then W1 (fight-back server F-1 + roam server Z-2 opus; fight client, overlay, moves, zone rebuild Z-1, roam client, bag boss + arrow models, fun layer U-1, fight sounds sonnet).
- 2026-11-28/29 (orchestrator): W0 DONE + G0 PASS (verification/m5-g0-gate.md; checks run on a stand-in profile; manager's profile untouched: Power 636.7, $1,918, 1 boss), committed 2239be9. Models built, look ACCEPTED: Bag Brute z1_t0 (1,940 tris) + voxel arrow (856) (assets-src/renders/m5_models_sheet.png; import brief verification/m5-models.md). Icons I-1: 9 new in assets-src/icons/m5/ (4.0 credits, Higgsfield balance 20.24), not uploaded. Sounds S-1: 32 keys in assets-src/audio/m5/, not uploaded.
- W1 LAUNCHED (rules: requirements/m5-w1-common.md): F-1 fight-back server (opus), Z-2 roam server new zones (opus), Z-1 zone rebuild (builder sonnet, the only Studio lock holder `builder-z1`), F-2 fight client, F-3 fight overlay UI, F-4 boss wind-up moves/fx/feel, Z-3 roam client + voxel arrow, U-1 fun UI layer, S-2 M5 sound wiring (all sonnet, no Studio). THEN G1 (integration scripter opus) and the orchestrator's looks (OS1 in m5-plan.md), import of Bag Brute + arrow UNDER THE GROUP, uploads of 9 icons + M5 tier-A sounds via Chrome, save, commit.
- 2026-11-29 (orchestrator): W1 ALL WRITTEN (9 tasks; only Z-1 ran in Studio: zones rebuilt 200 x 92 in the place, UNSAVED; World 32/0; 467-519 parts per zone; hub gate -> zone 6 far wall 52.5 s). `Config.Zones.M5_LAYOUT` = true in src. IN FLIGHT: G1 integration (scripter opus, `scripter-g1`) -> verification/m5-g1-gate.md; uploads of 10 images + M5 tier-A sounds via Chrome (general sonnet) -> verification/m5-uploads-2.md, m5-uploads-2-decals.lua. THEN main session: resolve the 10 decal ids + wire Icons.lua; import Bag Brute z1_t0 + voxel arrow UNDER THE GROUP (verification/m5-models.md), wire Models.lua (z1_t0 groups, `M.arrow`); looks (OS1 in m5-plan.md: a fight with wind-up/counter on the phone emulator, zones 1 and 3, fun layer via HFB_FunShow); save; commit; launch W2 (R-1 rewards + T-1 tutorial server opus; tutorial UI, Rewards screen, zone pop-up, bag boss in game, hazards 2-6 sonnet).
- 2026-11-28 23:49 (orchestrator): G1 DONE (verification/m5-g1-gate.md: E2E 24/0 with fight-back on; 6 FAILs routed; fairness at 15 fps + 300 ms lag 2/5/4/2/1/0 of 5 -> RESOLVE_S 0.45 to be applied). Icons wired (9 new), Bag Brute + voxel arrow imported (verification/m5-model-import.md; meshes land on the user account even with the group chosen: manager-todo). ORCHESTRATOR LOOK verification/m5-w1-look/README.md: zone 1 looks right, FIGHT button shows, but NO FIGHT could be started (bosses don't stop; one walks through the avatar), tags detached/huge/over HUD. PLACE SAVED 23:49. Committed a54f586.
- IN FLIGHT (rules: requirements/m5-w2-common.md): W1-FIX (scripter opus, L `scripter-w1fix`): bosses notice + stop for a player, tag position/size/HUD overlap, FightCamera, AudioM5 rows, RESOLVE_S 0.45 + fairness table, wire M.arrow -> verification/m5-w1-fixes.md. W2: R-1 rewards server (opus), T-1 tutorial server (opus), T-2 tutorial UI, RU-1 Rewards screen + ZC-1 zone card, B-2 Bag Brute in game (L `animator-b2`), HZ-1 hazards 2-6 (L `builder-hz1`) (sonnet). THEN G2 (integration opus), orchestrator looks (OS2 in m5-plan.md), save, commit, W3.
- 2026-11-29 (orchestrator): W1-FIX DONE in real play sessions (verification/m5-w1-fixes.md): bosses notice and hold 4 s for a player in range (FIGHT up 4.4-5.0 s), paths avoid players; tag detachment cause = BossMoves wrote poses at the boss's old start position (body 77 studs off) -> one position source (0.15 studs), also fixed FightCamera at all sizes; tags capped 76 px and shrink over HUD; RESOLVE_S 0.45 -> a 15 fps laggy player counters 5/5 in every band, cheat ceiling unchanged (strike + 0.25 s); voxel arrow wired. W2 ALL WRITTEN: R-1 rewards (group reward OFF on Live until Q-M5-R1), T-1 tutorial server, T-2 tutorial UI (Arrow.aim), RU-1 Rewards screen + ZC-1 zone card, B-2 Bag Brute in game (7 bosses on the review line), HZ-1 hazards 2-6 voxel models (built in the place, unsaved). IN FLIGHT: G2 integration (scripter opus, `scripter-g2`) -> verification/m5-g2-gate.md. Manager profile: Power 636.7, $1,918, 1 boss; last-left time moved ~87 min by an unknown run (G2 to find + prevent).
- THEN: orchestrator looks (OS2: tutorial start to finish on the phone emulator, a fight on a frog that holds, zone card, Rewards, hazards, Bag Brute), save, commit, W3 (hub + zone fill WF-1/WF-2, fun passes UF-2/UF-3, analytics AN-1, event arrow, sound tiers B/C uploads, PERF-1 opus).
- 2026-11-29 04:31 (orchestrator): G2 DONE (verification/m5-g2-gate.md): all wave-2 checks + regression PASS except ScreensZoneCard Z7; tutorial scripted T1-T14 33 s with teleports (~60 s walked); perf 211k tris, shadow calls 32/75/107, script 0.46-0.91 ms; zone-1 triangles 124k needs PERF-1; BuildHub had lost 117 lines (restored); checks now CANNOT load the manager's live profile (HFB_AgentGuard). ORCHESTRATOR LOOK verification/m5-w2-look/README.md: a fresh player sees NO tutorial overlay at all in a real session (server logs step 1) -> TUT-FIX. PLACE SAVED 04:31. Committed ede6ebf.
- IN FLIGHT W3 (rules: requirements/m5-w3-common.md): TUT-FIX tutorial never shows + ZoneCard Z7 (scripter opus, L `scripter-tutfix`) -> verification/m5-tutorial-live.md; WF-1/WF-2 world fill (builder sonnet, L `builder-wf`); UF-1/UF-2 fun passes (gui sonnet); AN-1 analytics + EV-1 event arrow (scripter sonnet); S-3 remaining sound uploads via Chrome (general sonnet) -> verification/m5-uploads-3.md. THEN G3 (integration opus), PERF-1 (opus), orchestrator looks (OS3), save, commit; W4 reviews; W5 fixes + M5 gate + review package.
- 2026-11-29 (orchestrator): W3 ALL WRITTEN. TUT-FIX: tutorial now draws on first join in real sessions (cause: Tutorial.State sent once before the client listened; client now requests it); TutorialLive 138/0 at desktop/874x402/640x300 (verification/m5-tutorial-live.md). World fill built in the place UNSAVED (verification/m5-wf-world-fill.md: zones 653-721 parts, hub 2,638/2,700, plots 1,280, place ~8.4k/11,000; World 39/0, WorldHub 13/0; camera list for the look inside). Fun passes UF-1/UF-2 written. Analytics AN-1 + event arrow EV-1 written. Sounds: 97 uploaded in total (M5 all, M4 tiers A+B; tier C = 109 extra takes NOT uploaded by decision: pitch variation stands in; quota 1,894 of 2,000 left).
- ORCHESTRATOR CALLS for G3: Neon trimmed to 40 per zone (zones 5, 6); Bag Brute can't be beaten in the tutorial before one counter lands; T4 shows >= 1.5 s.
- IN FLIGHT: G3 integration + PERF-1 measuring (scripter opus, `scripter-g3`) -> verification/m5-g3-gate.md. THEN: orchestrator looks (OS3 in m5-plan.md + the world-fill camera list + tutorial on the phone emulator + a fight), save, commit; W4 reviews (exploit opus, friction opus, Look fable, /audit fable, devices + Feel sonnet); W5 fixes, M5 gate, review package.
- 2026-11-29 07:59 (orchestrator): G3 + PERF-1 DONE (verification/m5-g3-gate.md): all checks pass after fixes; tutorial 84.6 s; perf on the phone profile: 36-91k triangles in view (300k), hub world 43k (60k), zones 5-10k (45k), draw calls max 64, shadow calls max 101, script 0.96 ms, roam 90-370 B/s; zone 1 now 58k. OPEN: hub loads 6,516 parts vs 6,000 (streaming radius 512), T6 hole 4.6 px off, EventGuide e8. ORCHESTRATOR LOOK verification/m5-w3-look/README.md: hub fill PASS, zone 3 PASS, tutorial step 1 SHOWS but a Starter Pack OWNED card covers it, the spotlight hole is an opaque panel, the arrow points at the card. PLACE SAVED 07:59. Committed 651f35c.
- IN FLIGHT W4: TUT-FIX-2 tutorial visuals (scripter opus, L `scripter-tutfix2`) -> verification/m5-tutorial-live-2.md; M5 exploit review (qa opus, read-only) -> audits/m5-exploit-review.md; M5 Look review (art-director fable) -> audits/m5-look-review.md; M5 friction (designer opus) -> audits/m5-friction.md. THEN W5: fixes from the three reviews (one integration-style opus scripter + a gui sonnet + a builder sonnet as needed), the orchestrator's capture wish-list at phone sizes, the M5 gate (requirements/m5-gate.md), save, commit, the M5 review package (producer sonnet), STOP for the manager.
- 2026-11-29 (orchestrator): W4 DONE. TUT-FIX-2 (verification/m5-tutorial-live-2.md): the card over the tutorial was the "GOT IT" purchase card sent for every pass ownership answer on join (fixed: only after a purchase); the spotlight hole was always clear (my misreading); auto-opening screens now queue behind the tutorial; T1 hole = pad + bag; live walk 287/0, skip 11/0. Exploit review (audits/m5-exploit-review.md): 0 MUST, 4 SHOULD (SF1 steady forged lag; SF2 tapping beats any boss: no time limit; SF3 T12; SF4 retired items on sale = manager). Designer's answer to SF2: a 30 s fight clock (requirements/m5-fight-rules-2.md). Look review (audits/m5-look-review.md): hub/plots/zone 3/models/pets/icons PASS; 5 MUST (no card in tutorial: done; no studs under any glyph; Pets icon + 40 px icons; T1 hole: done; Starter card on-kit); wish-list of 12 phone-size shots. Friction (audits/m5-friction.md): 8 S fixes; first Rush at 5 min (Q-M5-10); first three fights +0.4 s wind-up.
- IN FLIGHT W5: W5-FIX-A rules/logic (scripter opus, no Studio) -> verification/m5-w5-fix-a.md; W5-FIX-B UI (gui sonnet, no Studio) -> verification/m5-w5-fix-b.md. THEN G5 = the M5 gate (integration opus: sync, run everything, requirements/m5-gate.md rows), the orchestrator's 12 wish-list captures at phone sizes + a fight by hand, save, commit, the M5 review package (producer sonnet), STOP for the manager.
- 2026-11-29 11:48 (orchestrator): M5 GATE RUN (verification/m5-gate-run.md): 28 PASS, 2 FAIL (H26 asset ownership: 58 meshes on the manager's user = manager-todo; H27 hub gate 6,142 loaded parts vs 6,000), 2 UNVERIFIED (H31 no /audit file, H32 PERF-2). Bugs fixed in G5: every new player was stuck at T12 (Upgrades open never reported), Kit.clearUnder patch size, next-goal toast path, toasts over the fight clock, three FightClock rows silently skipped. Tutorial live 288/0, 89 s. Fight clock measured: tap-only at r 4 loses on time at 30.01 s. Perf: max 105k triangles, 64 draw calls, 109 shadow calls, 1.07 ms. Final look verification/m5-final-look/ (tutorial step 1 PASS). PLACE SAVED 11:48. M5 STOP POINT: review package next (producer), then wait for the manager.
