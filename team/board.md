# Huss for Bosses: board

Owned by the producer. One line per task: id, task, owner, model, status, evidence link. Detail goes in
`requirements/` and `verification/`. Finished milestones are in `board-archive.md`.
Statuses: `TODO`, `IN PROGRESS`, `CHECK` (built, evidence owed), `DONE` (evidence in `verification/`),
`UNVERIFIED` (not looked at), `PROVISIONAL` (built on a default; question in `manager-todo.md`), `BLOCKED: manager`.
Quality passes per player-facing feature: Function, Friction, Feel, Look, Manager playtest.

## M1: closed (2026-11-25)
M1 closed: the Core loop gate passes, 30 PASS, 0 FAIL, 11 UNVERIFIED looks (`verification/m1-exit-checks.md`). Rows and final
statuses are in `board-archive.md`. Quality passes done: Function only (by plan). Follow-ups for later milestones:
`requirements/m2-carryover.md`. Nothing is `BLOCKED: manager` or `PROVISIONAL`; the manager's optional steps are in
`manager-todo.md`.

## M2: closed (2026-11-26)
M2 closed: the gate passes 27/27 scripted rows (`verification/m2-gate.md`). On screen, O2, O3, O4 and the review line PASS; O1, O5, O6, O7, O8 and the crate TAKE are `UNVERIFIED` and listed in `manager-todo.md` as the M2 playtest. Rows and final statuses are in `board-archive.md`. Quality pass done: Function only (by plan). Follow-ups: `requirements/m2-carryover.md`. PROVISIONAL: Q1 to Q4 in `manager-todo.md`. The next milestone (M3, the world) is planned when the manager has reviewed M2.


## M3: closed (2026-11-28, commit 612b32e)
Gate `verification/m3-gate-run.md`: 19 PASS, 1 FAIL (G10 asset ownership, carried to M5 as H26), 2 UNVERIFIED (G21, G22). Rows: `board-archive.md`.

## M4: closed (2026-11-28, commit 8eaeaa3; M5 start 8591829)
Gate `verification/m4-gate-run.md`: 7 PASS, 3 FAIL (asset ownership -> M5 H26; FightCamera at 2208 x 487 -> M5-F-2; PetsClient probe isolation -> G0), 4 UNVERIFIED (sound rows, second client, Perf136 re-run -> M5 waves). Review package `review-m2-m4.md`; the manager played and gave G1-G16, P1-P6 (`decisions.md`). Rows: `board-archive.md`.

## M5: the manager's notes after the playtest + the quality passes
Plan `requirements/m5-plan.md` (owners of hot files per wave, checks, evidence), gate `requirements/m5-gate.md`, design `requirements/m5-design.md`. Spec: G1-G16, P1-P6 in `decisions.md`.
Rules: code-only tasks never take the `studio` lock; each wave ends in a gate (integration scripter, opus) that syncs once and runs the wave's checks; L = takes the lock itself; G = checked in the wave gate. At most two building Opus agents at once.
Quality passes (per feature, table in the plan): Function in W1-W3; Friction FR-1/FR-2 (W4); Feel F-4, S-2, S-3, FE-1; Look LK-1 (W4); the manager's playtest after M5.

### Landed before the plan
| Id | Task | Owner | Model | Status | Evidence |
|---|---|---|---|---|---|
| M5-GD | M5 design numbers | game-designer | opus | DONE (P); Q-M5-1..8 PROVISIONAL | `requirements/m5-design.md` |
| M5-P126 | P1 pets none, P2 tags steady, P6 auras follow | scripter | opus | DONE (S: PlaytestBugs 27/0, BossFx 105/0); G0: Pets a-d 24/28/17/8, RoamClient 19/0, PlaytestBugs 27/0; on-screen UNVERIFIED (OS0) | `verification/m5-playtest-bugs.md` |
| M5-P45 | P4 text in clean wells, P5 one Upgrades screen, G9 "!" badges | gui-designer | opus | BUILT (S checks in evidence); on-screen UNVERIFIED (OS0) | `verification/m5-ui-playtest-fixes.md` |
| M5-UP, M5-ICW | G16 uploads (13 images, 29 sounds) and wiring | main | n/a | DONE (8591829) | `verification/m5-uploads.md` |

### Wave 0: contract and specs (start now, all in parallel)
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-C-1 | Contract: remotes, ids (`z1_t0`, starter), Config blocks, save v4, hooks, stubs, all M5 skin keys | tech-lead | opus | G | DONE (G0: ContractM5 56/0, CheckSkin 13/0 + stub part 2, StandIns 11/0, Saving c 24/0 d 42/0, Rebirth 19/7/8, Training 22/24/14, v3 -> v4 on the manager's record 9/0; nosteal fixed at G0) | `verification/m5-c1-contract.md`, `requirements/m5-contract.md` |
| M5-D-1 | Economy tune on paper (income at minute 30; zone targets within 20% of the brief) | game-designer | opus | none | TODO | `requirements/m5-economy-tune.md` |
| M5-A-1 | World fill-in spec with exact values (G3), voxel arrow (G1), bag boss look (G8), landmarks moved (G7) | art-director | fable | none | DONE (paper; block-outs rendered; looks UNVERIFIED until built) | `requirements/m5-world-fill.md`, `m5-bag-boss-look.md` |
| M5-A-2 | "UIs more fun" spec (G4): motion, bounce, big numbers, celebrations, icons, colour | art-director | fable | none | DONE (paper; mockups not made) | `requirements/m5-fun-ui.md` |
| M5-I-1 | Icons: Pets (from the pig), Rewards, group, invite, boost chips, day 7, starter, counter | gui-designer | sonnet | none | TODO | `verification/m5-i1-icons.md` |
| M5-S-1 | Sound additions (wind-ups, counter, chain, claim, zone card, tutorial), tier B/C list | audio-specialist | sonnet | none | CHECK (32 keys rendered and measured; listening page with the 29 uploaded sounds first; how they sound `UNVERIFIED` until the manager listens) | `verification/m5-s1-sounds.md` |
| G0 L | Wave 0 gate + PetsClient probe fix | integration scripter | opus | own | DONE 2026-11-28 (S): ContractM5 56/0, TextFit 529/0, every M2-M4 play call PASS alone, E2E 20/14/9, MigrateV3 9/0, PlaytestBugs 27/0, PetsClient 36/0, RoamClient 19/0, smoke 0/0 both sides; FAIL routed: FightCamera real ultrawide (F-2), Assets ownership (main W3); manager profile untouched (backup + verify); OS0 adds 2 looks | `verification/m5-g0-gate.md` |

### Wave 1: fight-back, zone rebuild, fun layer, models
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-F-1 | P3 server: attack slots, counter judging, hits, stall -> attack, dodge switch, Auto Punch never in fights | scripter | opus | G | CODE DONE 2026-11-28 (scripter-f1); G1 runs FightBack a/b/c/c2/d/e (103 rows) + Huss/CoreLoop/old fight rows with `HFB_FightAttack=false` (CheckLib patch in the evidence); UNVERIFIED until run | `verification/m5-f1-fight-server.md` |
| M5-F-2 | P3 client timing + FightCamera ultrawide | scripter | sonnet | G | CODE DONE 2026-11-28 (scripter-f2); G1 runs FightBackClient + FightCamera a/a2/b/b2 (UNVERIFIED until run) | `verification/m5-f2-fight-client.md` |
| M5-F-3 | P3 overlay: red rim, closing ring, strike line, COUNTER! | gui-designer | sonnet | G | CODE DONE 2026-11-28 (gui-f3): G1 runs ScreensFight + TextFit/UiLook/HudViews/ScreensEvent; needs Names `fightBack.letGo` patch; UNVERIFIED on screen | `verification/m5-f3-fight-ui.md` |
| M5-F-4 | P3 moves (windup, staggered, "!" block) and Feel rows | animator-vfx | sonnet | G | CODE DONE 2026-11-28 (animator-f4); G1 runs `FightBackFx` (edit + play) + Feel / BossFx / MovesM3 re-runs; nothing run, on-screen UNVERIFIED | `verification/m5-f4-fight-moves.md` |
| M5-Z-1 L | G7/G5/G2 rebuild: 200 x 92 zones, sign boards and chevrons out, hazards and landmarks moved | builder | sonnet | own | BUILT in the open place (unsaved); World 32/0, HazardWay and Plots8 no FAIL, jump 15/0, walk 52.5 s; sync + Dressing + on-screen UNVERIFIED | `verification/m5-z1-zones.md` |
| M5-Z-2 | G7 server: 3 a zone (zone 1: 4), capture + 6 s respawn, anchors per player, Rush 4, Titan far half, `Zones.Entered`, D-1 values | scripter | opus | G | BUILT 2026-11-28 (`M5_LAYOUT` flipped, income s10 applied; checks Roam a/c, Zones a/e, Events a/r, Curves m5 written; nothing run: G1 runs them; ContractM5 D7 patch for G1; on-screen UNVERIFIED) | `verification/m5-z2-roam.md` |
| M5-Z-3 | G7 client: leave/spawn bursts, steady tags and auras on the new roam | scripter | sonnet | G | BUILT 2026-11-28 (code + probe rows written; nothing run: G1 runs RoamClient, PlaytestBugs; on-screen UNVERIFIED) | `verification/m5-z3-roam-client.md` |
| M5-B-1 | G8 bag boss + G1 voxel arrow models (Blender, FBX, renders) | modeler-3d | sonnet | none | BUILT, import UNVERIFIED | `verification/m5-models.md` |
| M5-U-1 | G4 fun layer in Kit/HUD/Counters/Toasts/Alerts; Pets icon | gui-designer | sonnet | G | CODE DONE, UNVERIFIED (G1 runs UiFun, UiKit, UiLook, HudViews, TextFit, Screens*; on-screen list in the evidence) | `verification/m5-u1-fun-layer.md` |
| M5-S-2 | Fight-back sounds wired (32 M5 keys, ids 0 until the upload) | audio-specialist | sonnet | G | CHECK (code written; `AudioM5` + `AudioM4` runs owed to G1) | `verification/m5-s2-fight-sounds.md` |
| G1 L | Wave 1 gate + the old-coordinate sweep in checks + Curves | integration scripter | opus | own | RUN 2026-11-28 (scripter-g1): syntax 167/167, smoke 0/0, every wave-1 check run; E2EM5 24/0; FAIL left: FightCamera real 1367x478 (F-2), RoamClient drawn-vs-leg 10-20 studs (Z-3), PlaytestBugs P2 tag overlap 2.07 s (Z-3/Z-2), AudioM5 4 (S-2), z3_t3 stagger dip 0.21 (F-4/B-2), Assets ownership (main W3); fairness proposal RESOLVE_S 0.45 (designer); place NOT saved | `verification/m5-g1-gate.md` |

### Wave 2: rewards, tutorial, zone pop-up, bag boss in game
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-R-1 | G10-G12 server: daily, timed boosts, group, invite + inbox | scripter | opus | G | PASS in G2 (Rewards a 36/0 b 16/0 c 30/0 d 18/0 e 12/0; P1-P4 applied; group OFF live until Q-M5-R1); published-only rows UNVERIFIED | `verification/m5-r1-rewards-server.md` |
| M5-T-1 | G15 server: 14 steps, skip, resume, rewards, 19 funnel marks | scripter | opus | G | PASS in G2 (Tutorial a-h 18/12/9/17/9/6/5/5 /0, FirstSession 13/0; P1-P4 applied; scripted T1..T14 33.1 s); on-screen OS2 UNVERIFIED | `verification/m5-t1-tutorial-server.md` |
| M5-T-2 | G15 client: darken, spotlight, arrow, strip, skip; voxel arrow in use | gui-designer | sonnet | G | PASS in G2 (ScreensTutorial 6058/0 after the a+b rect fix; AutoHold patch); on-screen OS2 UNVERIFIED | `verification/m5-t2-tutorial-ui.md` |
| M5-RU-1 | Rewards screen, Rewards tile, boost chip, "!" rules | gui-designer | sonnet | G | PASS in G2 (ScreensRewards 180/0 after 6 fixes; Names patch; BAG tile removed); boost chip deferred; on-screen UNVERIFIED | `verification/m5-ru1-rewards-ui.md` |
| M5-ZC-1 | G5 zone pop-up + G13 pet portraits, UNFOLLOW ALL | gui-designer | sonnet | G | G2: ScreensZoneCard 300/4 (Z7 card over the Huss button/hold bar at phone sizes, routed FX-2), ScreensPets 380/0, TextFit 529/0; on-screen UNVERIFIED | `verification/m5-zc1-zone-card.md` |
| M5-B-2 L | G8 bag boss set-up, Swing Slam, idle, skin rows, 37 counts | animator-vfx | sonnet | own | PASS in G2 (SetupBosses 0, BagBoss edit 0 / play 0 + 0, FightBackFx/z1t0 142/0 after windupStill, StandIns 12/0, review line go pad moved, tier-0 patches 1-3 applied); on-screen UNVERIFIED | `verification/m5-b2-bag-boss.md` |
| M5-HZ-1 L | Hazards 2-6 detail (look review F12) | scripter | sonnet | own | PASS in G2 (BuildHazards 0 failed, CheckSkin 13/0 with the stub keys, Hazards a-c, HazardWay 32/0); on-screen UNVERIFIED | `verification/m5-hz1-hazards.md` |
| G2 L | Wave 2 gate + `E2E/m5` (fresh in-memory profile) | integration scripter | opus | own | RUN 2026-11-29 (scripter-g2): profile guard in code; every wave-2 check + full regression PASS but ScreensZoneCard Z7 (FX-2); see the report | `verification/m5-g2-gate.md` |

### Wave 3: map fill-in, fun pass, analytics, sounds, leftovers
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-WF-1 L | G3 hub fill-in | builder | sonnet | own | TODO | `verification/m5-wf1-hub-fill.md` |
| M5-WF-2 L | G3 zones fill-in, landmarks, skyline | builder | sonnet | own | TODO | `verification/m5-wf2-zone-fill.md` |
| M5-UF-1 | G4 fun pass: Shop, Spin, Starter, Confirm, Prompts; `mult` icon (F13) | gui-designer | sonnet | G | CODE DONE 2026-11-29 (UNVERIFIED: G3 runs + on-screen look; `mult` x2 icon not regenerated) | `verification/m5-uf1-fun-screens-a.md` -> `m5-uf2-fun-screens-b.md` |
| M5-UF-2 | G4 fun pass: Upgrades (F8/F9), Rebirth, Settings, Bag, Boss, Offline, Pets | gui-designer | sonnet | G | CODE DONE 2026-11-29 (UNVERIFIED: Names patch + G3 runs + on-screen look; boost chip, Huss ring, reveals built here) | `verification/m5-uf2-fun-screens-b.md` |
| M5-AN-1 | G14 analytics: AnalyticsService, call sites in older systems | scripter | sonnet | G | CODE DONE, UNVERIFIED (G3 runs Analytics/a, /b) | `verification/m5-an1-analytics.md` |
| M5-EV-1 | Event zone arrow | scripter | sonnet | G | CODE DONE, UNVERIFIED (G3: EventGuideProbe) | `verification/m5-ev1-event-arrow.md` |
| M5-S-3 | Sound tiers B, C and the rest of M5 wired (`music` held) | audio-specialist | sonnet | G | TODO | `verification/m5-s3-sounds.md` |
| M5-LF-1 | Brawl Badger recolour + portrait (F11) | modeler-3d | sonnet | none | TODO | `verification/m5-lf1-badger.md` |
| M5-TUT-FIX L | G15 tutorial never drawn in a real session (+ ScreensZoneCard Z7 from FX-2) | scripter | opus | own | FIXED 2026-11-29 (scripter-tutfix): cause = the join's Tutorial.State sent before the client's handler exists (lost); the client now asks (Advance step 0). Also fixed: CLAIM card closed by the T13 answer; TutorialReset set before play was dropped; zone card over the Huss button (yields + owed). Live: TutorialLive walk 138/0 (all 14 steps, 3 sizes), skip 6/0, rejoin/done-profile watch OK; ScreensTutorial 6058/0, ScreensZoneCard 328/0, Tutorial a/e/f 18/9/6 /0. Open: T6 counter lesson skipped by a 3-huss Brute kill (patch for F-1), T4 0.2 s (designer); on-screen UNVERIFIED | `verification/m5-tutorial-live.md` |
| M5-TUT-FIX-2 | Tutorial look: a card over T1, hole read as opaque, arrow on the card, T6 hole lag (+ look review M1, M4a-e) | scripter | opus | own | FIXED 2026-11-29 (scripter-tutfix2): the card was the GOT IT grant sent for a join's pass answer (Shop now grants only non-fresh changes); every auto-opening screen is held by Controllers/Tutorial.later and runs after done/skip; hole was clear (card seen through it); T1 hole = pad + Bag; arrow above/away from the avatar; world targets projected every frame at Camera+1; T14 card now leaves (Kit.celebrate close bug); cash "$0". Live: TutorialLive walk 287/0 (repro on base 257/29), skip 11/0; ScreensTutorial 6058/0, ScreensC 5169/0, ScreensZoneCard, UiLook PASS. Robux not run (G4). On-screen UNVERIFIED | `verification/m5-tutorial-live-2.md` |
| G3 L | Wave 3 gate | integration scripter | opus | own | DONE 2026-11-29 (edit + play regression PASS after fixes; E2EG3 22/0, TutorialLive 137/1, Analytics 31/0 13/0; open rows in the file: hub loaded parts, T6 hole 4.6 px, EV-1 e8; on-screen list UNVERIFIED) | `verification/m5-g3-gate.md` |
| M5-PERF-1 L | First M5 measurement vs the new budget, streaming radius | performance-optimizer | opus | own | MEASURED at G3 by scripter-g3 (all budgets PASS but loaded parts: radius set 512, hub 6,516 > 6,000 OPEN; phone FPS / heat UNVERIFIED) | `verification/m5-g3-gate.md` section 5 |

### Wave 4: quality reviews
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-QA-1 | Exploit review (fight-back, rewards, referral, tutorial, boosts, hooks, receipts) | qa-exploit-reviewer | opus | none | DONE 2026-11-29 (paper, base 651f35c, nothing run): 0 MUST, 4 SHOULD (SF1 forged steady lag counters up to strikeAt + 0.45 - L: bound by measured ping, FX-1; SF2 taps counter + no fight time limit = any boss beatable with minutes: TEAM CALL game-designer first; SF3 T12 Advance not tied to ScreenOpened, FX-1; SF4 retired items on sale, manager, publish blocker), 12 notes; hooks/AgentGuard proven unreachable on Live; P1-P10 published-only | `audits/m5-exploit-review.md` (the brief's name, not the plan's `m5-qa1-...`) |
| M5-FR-1 | Friction, flow half (non-payer, first 20 minutes) | game-designer | opus | none | DONE 2026-11-29 (paper, base 651f35c): 15 findings, 8 S fixes for W5 (5 of them in files TUT-FIX-2 is editing: after it lands), 5 questions; M4-Q1 fixes 1-8 confirmed in; F10 events question still not in manager-todo | `audits/m5-friction.md` |
| M5-FR-2 | Friction, device half (4 sizes, touch, gamepad, keyboard) | gui-designer | sonnet | G | TODO | `audits/m5-fr2-devices.md` |
| M5-LK-1 | Look review, whole game | art-director | fable | none | DONE 2026-11-29 (read-only): hub, plots, zone 3, Bag Brute, arrow, pets, icons PASS from captures; HUD PASS with 2 MUST; tutorial FIX; every screen after the fun pass and zones 1, 2, 4, 5, 6 have NO capture = UNVERIFIED. 5 MUST (M1 no card during the tutorial, hole is not broken; M2 no studs under any glyph; M3 Pets tile icon + icon 40 px; M4 T1 hole/arrow/layer; M5 Starter card off-kit), 7 LATER, 12-shot wish-list, 10-shot package | `audits/m5-look-review.md` |
| M5-AU-1 | `/audit` | auditor | fable | none | TODO | `audits/m5-au1-audit.md` |
| M5-FE-1 | Feel pass review + listen list | animator-vfx + audio-specialist | sonnet | none | TODO | `verification/m5-fe1-feel.md` |
| G4 L | Device checks, policy pass, skin check, findings list | integration scripter | opus | own | TODO | `verification/m5-w4-findings.md` |

### Wave 5: fixes, gate, final performance
| Id | Task | Owner | Model | Studio | Status | Evidence |
|---|---|---|---|---|---|---|
| M5-FX-1 / W5-FIX-A | Rules and logic: fight clock (M5-GD-11), SF1 measured-ping counter, SF3 T12 on ScreenOpened, first Rare Rush at 5 min, newcomer wind-up ramp, friction S #2 #3 #5 #6 #8 (rule halves), EventGuide e8, hub streaming (Regions Nonatomic + Opportunistic) | scripter | opus | G | CODE DONE 2026-11-29 (nothing run: G5 runs FightClock/p,a,b,c,d,n (new), FightBack/a,c,c2, Fairness w1, Tutorial/d,j, Events/a, TextFit, World, SetStreamingModes, EGProbe, PerfStream; patches P1-P5 for ZoneCard, Controllers/Tutorial, Net comments, Analytics FightEnd) | `verification/m5-w5-fix-a.md` |
| M5-FX-2 / W5-FIX-B | UI fixes: no stud tile under any glyph (`Kit.clearUnder`), Pets icon at 40, Starter card on-kit, fight clock UI, next-goal toast, counter words, Upgrades "!" re-arm, a player-opened screen hides the tutorial dim, corner icon vs top bar | gui-designer | sonnet | G | CODE DONE 2026-11-29 (nothing run: G5 runs UiLook, TextFit, ScreensFight, ScreensTutorial, ScreensW5 (new), ScreensRewards/Event/ZoneCard, HudViews, UiFun; on-screen UNVERIFIED) | `verification/m5-w5-fix-b.md` |
| M5-FX-3 L | World fixes, budget levers | builder | sonnet | own | TODO | `verification/m5-fx3.md` |
| G5 L | M5 gate H1-H32 | integration scripter | opus | own | RUN 2026-11-29: 28 PASS / 2 FAIL (H26 assets = manager-todo 2c; H27 hub gate 6,142 loaded parts > 6,000 at radius 448 -> PERF-2) / 2 UNVERIFIED (H31 no /audit file, H32 = PERF-2). Cross-system bug fixed: T12 never completed (Upgrades open never reported). Place NOT saved; on-screen list in the report | `verification/m5-gate-run.md` |
| M5-PERF-2 L | Final performance, section 13 | performance-optimizer | opus | own | TODO | `verification/m5-perf2.md` |
| M5-PR-1 | UNVERIFIED list, two-device checklist, review package | producer | sonnet | none | TODO | `review-m5.md` |

### Main session (in order)
| Id | Step | When | Status |
|---|---|---|---|
| M5-OS0..OS3 | On-screen looks after G0-G3 (phone emulator; list and hooks in the plan, "Waves at a glance") | after each gate | TODO |
| M5-UP2 | Upload I-1 icons; S-1 fight sounds (W1); bag boss and arrow FBX import under the group + portrait (end of W1); tiers B/C + M5 sounds, badger portrait, `mult` icon (W3) | W0-W3 | TODO |
| M5-OWN L | Re-import the 58 user-owned meshes/textures under the group (M4 F12 / H26) | W3 | TODO |
| M5-SAVE | File > Save to Roblox after every gate and import; never wipe the test profile | each wave | TODO |
| M5-V | Gate rows "seen by the orchestrator" V1-V15 | after G5 | TODO |
| M5-COMMIT | Local commit at the M5 close (per accepted wave if the manager says yes) | M5 close | TODO |

### Blocked, deferred, dropped
- BLOCKED: manager: the 30 other bosses (no yes on the six recorded; Q8); the Referral Rewards banner (after one day live); five steal items off sale (2a); pet prices (Q12); group join setting; music licence.
- DEFERRED: M5-F10-4 cross-server Titan callouts and Titan Hour (not in the M5 notes; question); removing the review line (M6).
- DROPPED: home-pointing floor chevrons (M4-Q1 item 13), replaced by G2 (runway arrows removed).
- 2026-11-28 M5-I-1 icons cut (6, 2.0 credits): see verification/m5-i1-icons.md. Awaiting art-director PNG look, then upload.
- 2026-11-28 M5-I-1 follow-up: crown, chestClosed, chestOpen added; bossBag redone to the block-out (2.0 credits).
- 2026-11-29 M5-HZ-1 BUILT (builder-hz1): hazards 2-6 voxel models, BuildHazards/World/HazardWay PASS, ZFIGHT 0; on-screen UNVERIFIED: verification/m5-hz1-hazards.md
- 2026-11-29 W1-FIX CHECK (scripter-w1fix, opus): bosses notice and face a player (TEAM CALL M5-W1F-1), one position source for model/tag/ring (77-stud render offset fixed), WorldLabel screen-space cap + HUD shrink-out, FIGHT prompt word, held pose cleared, swayer reel lift, AudioM5 47/0, RESOLVE_S 0.45, voxel arrow wired. W1Probe 15/0; on-screen UNVERIFIED: verification/m5-w1-fixes.md
- 2026-11-29 M5-WF-1/WF-2 BUILT (builder-wf): hub + plots + six zones + skyline filled, World 39/0, WorldHub 13/0, ZFIGHT 0, jump tests PASS; on-screen UNVERIFIED: verification/m5-wf-world-fill.md
