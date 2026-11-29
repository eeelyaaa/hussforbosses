# M5 plan: the manager's notes after the M4 playtest, plus the pack's quality passes

Producer, 2026-11-28 (opus). Repo: the game repo (`projects/huss-for-bosses`). Gate: `requirements/m5-gate.md`.

## The brief (the manager's words; the spec)
Verbatim in `decisions.md`, "The manager's feedback after the M4 review and playtest (2026-11-28)": G1 to G16 and P1 to
P6, closing with "let's go ahead and upload everything, take my notes - and begin working on m5. build it out."
Screenshots: `verification/m5-manager-playtest/zone1.webp` (zone 1: the runway chevrons, tags, frogs),
`rebirth-screen.png`. The designer's numbers for every item: `requirements/m5-design.md` (TEAM CALLs M5-GD-1 to 12;
questions Q-M5-1 to 8, all built on their defaults). The pack's own M5 (`pack/build-plan.md`, "M5: Quality passes":
friction walk-through on a phone, Look review, `/audit`, exploit review, performance review, CheckAll, the skin check,
the policy pass, style guide section 13) is folded in as waves 4 and 5. **M5 is no longer "fixes only"**: the manager
asked for new work, and his notes outrank the pack.

## Goal and player outcome
A new player is walked through the whole loop on a darkened screen in under 2:30, fights bosses that swing at them and
can be countered, walks longer, filled-in zones with a few bosses that come back when caught, sees a pop-up as they
enter each zone, gets daily, group and invite rewards, finds a "!" where something needs them, and every screen moves
and celebrates. Then everything an agent can catch is caught before the manager plays again.

## How this plan fixes "it took all night" (G6 lesson)
1. **One Studio user per wave besides builders.** Code-only tasks never take the `studio` lock. Each wave ends in a
   **wave gate** run by one integration scripter (opus): it syncs once, runs every check the wave's tasks wrote, fixes
   cross-system breaks (or sends a named fix back), and writes `verification/m5-w<n>-gate.md`. Only builders who must
   build in the place, the bag-boss setup, the performance optimizer and the gate agent take the lock.
2. **No two tasks in a wave touch one file.** Hot files have one owner per wave (table below). Anything else a task
   needs in a hot file it lists in its report; the gate agent adds it.
3. **Contract first.** M5-C-1 writes every new remote, id, Config block, save field, test hook, skin key and stub module
   before any system is built, so the later tasks fill stubs.
4. Every task writes its checks as `studio/checks/*.lua` with PASS/FAIL lines and hands the gate agent a run list.
5. At most **two building Opus agents at once** (B19). Paper Opus tasks and the gate agent (which starts after the
   wave's builders return) do not count (TEAM CALL M5-PL-6).

## Hot-file owners per wave (nobody else edits these in that wave)
| File | W0 | W1 | W2 | W3 | W4 | W5 |
|---|---|---|---|---|---|---|
| `Shared/Net.lua`, `Ids.lua`, `Config/init.lua`, `TestHooks.lua` + `test-hooks.md` | C-1 | gate | gate | gate | - | FX-1 |
| `Data/Schema.lua`, `Data/Migrations.lua` | C-1 (P126 landed petsChosen) | gate | gate | - | - | FX-1 |
| `Main.server.lua`, `Main.client.lua` | C-1 | gate | gate | gate | - | FX-1 / FX-2 |
| `Systems/Fight.lua`, `Systems/Punch.lua`, `Systems/AutoPunch.lua`, `Config/Fight.lua` | C-1 (Config block only) | F-1 | T-1 (AutoPunch off in tutorial only) | AN-1 (call sites) | - | FX-1 |
| `Controllers/Fight.lua`, `Controllers/Hold.lua`, `Config/FightCamera.lua` | - | F-2 | - | - | - | FX-2 |
| `Systems/Roam.lua`, `Shared/Roam.lua`, `Systems/Zones.lua`, `Systems/Events.lua` | - | Z-2 | - | AN-1 (call sites) | - | FX-1 |
| `Config/Zones.lua`, `Config/Events.lua` | C-1 | Z-2 | - | - | - | FX-1 |
| `Ui/Kit.lua`, `Ui/Hud.lua` | - (P45 landed) | U-1 | RU-1 (Hud only; Kit frozen) | frozen (gate adds) | - | FX-2 |
| `Skins/*/Names.lua`, `Skins/*/Tokens.lua` (both skins) | C-1 (all M5 keys from m5-design) | gate | gate | gate | - | FX-2 |
| `Skins/*/Icons.lua` | main session | main | main | main | - | main |
| `Skins/*/Sounds.lua`, `Controllers/Audio.lua`, `Config/Audio.lua` | - | S-2 | - | S-3 | - | FX-2 |
| `Skins/*/Models.lua` | C-1 (z1_t0 stand-in row) | - | B-2 | - | - | FX-3 |
| `Skins/*/Dressing.lua` | - | Z-1 | HZ-1 | WF-2 | - | FX-3 |
| `Controllers/Arrow.lua`, `Config/Funnel.lua` | - | - | T-2 | EV-1 | - | FX-2 |
| `Controllers/BossVisuals.lua`, `Ui/WorldLabel.lua` | - (P126 landed) | Z-3 | - | - | - | FX-2 |
| `studio/BuildZones.lua`, `BuildStrip.lua`, `BuildSlice.lua`, `BuildExtras.lua`, `SetStreamingModes.lua`, `ApplyShadows.lua` | - | Z-1 | - | WF-2 | - | FX-3 |
| `studio/BuildHub.lua`, `BuildPlots.lua` | - | Z-1 (chevrons only) | - | WF-1 | - | FX-3 |
| `studio/BuildHazards.lua`, `Controllers/Hazards.lua` | - | Z-1 (positions only) | HZ-1 | - | - | FX-3 |

## Task table
Studio: **own** = takes the `studio` lock itself; **gate** = its checks run in the wave gate; **none** = paper or
files only. Evidence paths are under `team/` unless they start with `assets-src/` or `tools/`.

### Already landed before this plan (commit 8591829, "M5 start")
| Id | Task | Owner | Model | Files | Status / evidence |
|---|---|---|---|---|---|
| M5-P126 | P1 pets "none" kept (`petsChosen`), P2 tag flicker, P6 auras follow roamers | scripter `scripter-p126` | opus | `Systems/Pets.lua`, `Data/Schema.lua`, `Config/Rebirth.lua`, `Controllers/BossFx.lua`, `Controllers/BossVisuals.lua` | DONE (S: PlaytestBugs 27/0, BossFx 105/0); Pets b/c and RoamClient re-run owed (G0, on a throwaway profile); UNFOLLOW ALL button -> ZC-1; `verification/m5-playtest-bugs.md` |
| M5-P45 | P4 text in clean wells, P5 one Upgrades screen, G9 "!" from `Config/Alerts` | gui-designer `gui-p45` | opus | `Ui/Kit.lua`, `Ui/Hud.lua`, `Ui/Upgrades.lua`, `Ui/BagPanel.lua`, `Ui/Alerts.lua`, `Config/Alerts.lua` | BUILT; on-screen UNVERIFIED (OS0); `verification/m5-ui-playtest-fixes.md` |
| M5-UP | G16 uploads: 13 images + 29 tier-A sounds (Chrome, group) | main + general | sonnet | `verification/m5-uploads.md` | DONE |
| M5-ICW | Decal -> image ids; `Icons.lua` wired (both skins); `Sounds.lua` tier A ids | main session | n/a | `Skins/*/Icons.lua`, `Sounds.lua`, `assets.md` | DONE (8591829); `Assets` re-run in G0 |

### Wave 0: contract and specs (all start now)
| Id | Task | Owner | Model | Files owned | Depends on | Checks | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M5-C-1 | **Contract for all of M5.** Net: `Fight.Attack` (s2c), `Fight.Heart.why` += `hit`; `Rewards` family (Quote, Claim, GroupClaim, GroupPromptReport, InviteReport, State); `Tutorial` family (State, Advance, Skip); `Zones.Entered` (s2c, first/repeat, odds snapshot); `Boosts.State`. Ids: `z1_t0`, rarity `starter`, `Ids.CREATURES` 37 with `ROLLABLE` 36. Config blocks with m5-design values: `Fight.ATTACK`, `Zones.REGION`/`ROAM` (200 x 92, gates 236 + 200(n-1), ROLLING 2, LIFE 60, STAGGER 30, RESPAWN 6, ANCHOR_BACK 10, SPAWN_AWAY 20), `Rewards`, `Tutorial` (14 steps), `Analytics` (names frozen from design s9), `Boosts` timed keys. Save v4: `daily`, `boosts`, `groupRewarded`, `referralDone`, `referredBy`, `tutorialStep`, `tutorialDone`, `zonesSeen`, `welcomePadCash`, kept-through-rebirth list; migration of v3. Test hooks: `HFB_FightAttack`, `HFB_FightWindup`, `HFB_DailyDay`, `HFB_DailyReset`, `HFB_GroupMember`, `HFB_ReferredBy`, `HFB_TutorialStep`, `HFB_TutorialReset` (in-memory fresh profile, never wipes the manager's save), `HFB_ZoneCardShow`. Stubs with `start()` and the API the later tasks call: `Systems/Rewards`, `Systems/Tutorial`, `Systems/Analytics` (no-op that prints `[HFB-Analytics]`), `Ui/Rewards`, `Ui/ZoneCard`, `Ui/Tutorial`, `Controllers/Tutorial`; registered in `Main.*`. Every M5 string key in both skins' `Names` (fight, rewards, tutorial lines, zone card, alerts) and the `starter` token | tech-lead | opus | the W0 column of the owner table + the stub files | none (P126, P45 landed) | `checks/ContractM5.lua` (every remote exists with a payload comment and a validator, ids resolve, v3 save loads as v4, stubs start), `CheckSkin` parts 1-2, `check_skin.py`, `check_guard.py` | gate | `verification/m5-c1-contract.md` |
| M5-D-1 | **Economy tune on paper** (designer's warning): re-run `tools/m5_design_numbers.py` with the contract's roam numbers plus the new early cash (tutorial $100 + pad $25, daily day 1, group $1,000, invite $500); compare with the brief's zone targets (zone 2 4:40, 3 11, 4 30, 5 60, 6 120 min) and with M3; pick the lever (ROLLING 3, zone INCOME, or upgrade costs) so every zone lands within 20% of the brief target and minute-30 income is not below half of M3's; hand exact values to Z-2 | game-designer | opus | `requirements/m5-economy-tune.md`, `tools/m5_design_numbers.py` | m5-design | the tool's tables in the file | none | `requirements/m5-economy-tune.md` |
| M5-A-1 | **World look spec with exact values** (G3, G1, G8, G7 landmarks): per zone and for the hub: prop recipes (parts, sizes, colours from tokens), counts and positions along the new 170-stud rooms and the shoulder band, floor variation (inlays, worn tiles, edge trims), vegetation, landmark per zone to the guide's recipe at its new bay, a skyline behind the walls, all inside the M5 budget (section "Budget" below: per zone parts and triangles, recipe count, CastShadow rule); the voxel guide arrow (cube count, colours, size, bob); the punching-bag boss look sheet (m5-design s3: colours, cube size, gloves, chain, eyes, seam) checked against the Never list | art-director | fable | `requirements/m5-world-fill.md`, `requirements/m5-bag-boss-look.md`, `requirements/m5-world-fill/` (block-outs) | m5-design s2, s3; `requirements/m3-world-look.md`; scout notes 2026-11-26 | none (paper; block-outs in FigCraft or Blender) | none | the two files |
| M5-A-2 | **"UIs need to be more fun" spec** (G4): a motion and celebration layer inside the style guide: open/close bounce, button squash, number count-up and big-number pops, celebration moments (upgrade bought, level up, claim, new zone, boss placed, rebirth), icon placement on every row/tile, colour accents from the tokens, stud tiles kept off text (P4); exact durations, scales, easing, particle counts, Reduced-motion fallback; which screens get what; one before/after mockup per screen family in FigCraft (exported PNGs) | art-director (with gui-designer's kit) | fable | `requirements/m5-ui-fun.md`, `requirements/m5-ui-fun/*.png`, a `.figcraft` file | P45's wells, `pack/ui-kit/`, M3-23 F8/F9 | none | none | `requirements/m5-ui-fun.md` |
| M5-I-1 | **New icons** (G13 + rewards): Pets icon remade from the pig (rejected dog), Rewards gift, group, invite, 2x Power boost chip, 2x Cash boost chip, day-7 boss card frame, `starter` rarity chip, COUNTER burst; board-04 style; Higgsfield only for icons under 5 credits each (report each cost and the balance) else FigCraft; art-director approves by PNG | gui-designer | sonnet | `assets-src/icons/m5/`, `verification/m5-i1-icons.md` | A-2 draft (style only) | sheet PNG, sizes 64/128, watermark check | none | `verification/m5-i1-icons.md` |
| M5-S-1 | **Sound additions**: wind-up per body type (4) + the bag's chain rattle, counter sting, strike hit, stagger, bag boss thud, tutorial step tick, tutorial done, zone-card sting (first/repeat), daily claim, group/invite reward, boost start/end, "!" pop; candidates, listening page, levels measured; final upload list for tiers B and C (30 + 107) with the M5 set first | audio-specialist | sonnet | `requirements/m5-sound-additions.md`, `assets-src/audio/m5/`, `assets-src/audio/m4/upload-list.md` | `requirements/m4-sound-map.md` | earshot measurements in the file | none | `verification/m5-s1-sounds.md` |
| **G0** | **Wave 0 gate**: one full sync (settles P126's partial module swaps); run ContractM5, CheckSkin, Assets, the P126 and P45 checks (PlaytestBugs, Pets a-d on a throwaway profile, RoamClient, TextFit, ScreensUp, ScreensA, UiLook, HudViews), CheckAll smoke; fix the **PetsClient probe isolation** (skip the local player's own pets) and the one TextFit fail left by P45 (Pets description well at 640 x 300: `Kit.measure` the DescWell) | integration scripter | opus | `studio/checks/PetsClient.client.lua`, fixes routed | all W0 | listed | own | `verification/m5-w0-gate.md` |

### Wave 1: fights that fight back, the zone rebuild, the fun layer, the new models (the two biggest changes first)
| Id | Task | Owner | Model | Files owned | Depends on | Checks | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M5-F-1 | **P3 server**: attack slots (first slot always an attack, `GAP` per band), wind-up/strike times, counter judging on the release stamp (existing `HOLD_SLACK_S` trust rule), `RESOLVE_S`, hit = heart + hold cancelled + `HIT_BUSY_S`, stall -> attack, `COUNTER_MULT` x brawler, wind-up x rebirth factor, `MODE` counter/dodge switch, `Fight.Attack` sends 0.35 s ahead; retires the one-huss heart and the silent stall heart; Auto Punch and Perfect Auto Punch never act in a fight (bag only, unchanged); a tutorial wind-up override read through the `Tutorial` stub API | scripter | opus | `Systems/Fight.lua`, `Systems/Punch.lua`, `Systems/AutoPunch.lua`, `Config/Fight.lua` | C-1 | `checks/FightBack.lua` (every row in m5-design 1.7 "Checks" + dodge mode + AutoPunch refused in fights); old fight checks run with `HFB_FightAttack` off | gate | `verification/m5-f1-fight-server.md` |
| M5-F-2 | **P3 client**: receive `Fight.Attack`, schedule the telegraph on server time, cancel the hold on `hit`, raise view events (`windup`, `countered`, `hit`, `moved`) for UI, moves and Feel; **FightCamera ultrawide fix** (2208 x 487 keeps the boss box inside, phone and 1280 x 720 still pass) | scripter | sonnet | `Controllers/Fight.lua`, `Controllers/Hold.lua`, `Controllers/AutoHold.lua`, `Config/FightCamera.lua` | C-1 (F-1's payload is the contract's) | `checks/FightBackClient.client.lua`, `SyncTest` 60/30/15 with wind-ups, `FightCamera` a/a2/b/b2 | gate | `verification/m5-f2-fight-client.md` |
| M5-F-3 | **P3 overlay UI**: Huss button rim red, the red ring closing to meet the button at `strikeAt`, the red strike line on the hold bar, COUNTER! pop (flash yellow, 1.3x the PERFECT pop), red edge flash on hit, hearts plate pulse; touch target and text floors kept | gui-designer | sonnet | `Ui/FightOverlay.lua`, `Ui/HussButton.lua`, `Ui/HussBar.lua` | C-1 | `checks/ScreensFight.lua` (states driven by `HFB_FightWindup`), TextFit rows for the overlay | gate | `verification/m5-f3-fight-ui.md` |
| M5-F-4 | **P3 moves and Feel**: `windup` (signature first half held and shaking, red tint, voxel red "!" block 2.5 studs over the head, red pulsing ground ring) and `staggered` for every body type and the six signatures; Feel rows `counter` (hit stop 60 ms, light shake), `hit` (flinch, edge flash), `windupStart`; watcher rule kept (one reaction per 0.3 s) | animator-vfx | sonnet | `Shared/Moves/*` (body files, `_lib`, `sig/*`), `Controllers/BossMoves.lua`, `Controllers/BossFx.lua`, `Config/BossFx.lua`, `Controllers/Feel.lua`, `Config/Feel.lua` | C-1, P126 (BossFx P6 fix landed) | `MovesM3` + windup/stagger rows, `BossFx`, `Feel` | gate | `verification/m5-f4-fight-moves.md` |
| M5-Z-1 | **G7 + G5 + G2 world rebuild**: zones 200 x 92 from `Config.Zones` (never hard-coded), gates at the new Z, end wall Z 1436, bays and walls re-laid, **gate sign boards removed** (openings and walls stay), **all floor chevrons removed** from the lane and the hub track (centre dashes stay), hazards moved with their throats, landmarks moved to new bays, streaming modes and shadows re-applied; reports parts per zone against the new budget (FLOOR_CELL 24 in zones only if a zone passes 1,000) | builder | sonnet | `studio/BuildZones.lua`, `BuildStrip.lua`, `BuildSlice.lua`, `BuildExtras.lua`, `BuildHazards.lua` (positions), `BuildHub.lua` (chevrons), `SetStreamingModes.lua`, `ApplyShadows.lua`, `Skins/*/Dressing.lua`, `checks/World.lua`, `checks/HazardWay.lua`, `checks/Plots8.lua`, `checks/HubMeasure.lua` | C-1 (Config.Zones values) | `World` (bounds = Config, no sign boards, no chevrons, ZFIGHT 0, parts per zone), `HazardWay`, `HubMeasure` walk times vs m5-design 2.2 | own | `verification/m5-z1-zones.md` |
| M5-Z-2 | **G7 server**: zone 1 = 2 anchors (bag boss + Chomp Frog) + 2 rolling, zones 2-6 anchor + 2 rolling; capture by first win leaves for everyone after running fights end, respawn 6 s at least 20 studs from players; anchors vanish for the winner only, back in 10 s; Rare Rush 4 rolling; Titan in the far half; `Zones.Entered` on the inward gate crossing (not carrying, not fighting, 20 s debounce, odds snapshot incl. rush); applies D-1's tune values | scripter | opus | `Systems/Roam.lua`, `Shared/Roam.lua`, `Systems/Zones.lua`, `Systems/Events.lua`, `Config/Zones.lua`, `Config/Events.lua`, `checks/Roam.lua`, `checks/Zones.lua`, `checks/Events.lua` | C-1, D-1, P126 (P2 server part) | `Roam` a/b/c + capture/respawn/anchor rows, `Zones` (mix unchanged, starter never rolled, Entered in only), `Events` (rush 4, titan far half), `Curves` | gate | `verification/m5-z2-roam.md` |
| M5-Z-3 | **G7 client**: anchor leave burst for the winner and spawn burst on return, capture leave for all, respawn spawn burst, tags and auras on the pooled roamers stay steady (keeps P2/P6), draw distance for the longer rooms | scripter | sonnet | `Controllers/BossVisuals.lua`, `Ui/WorldLabel.lua`, `checks/RoamClient*.lua` | Z-2 payloads (contract), P126 | `RoamClient` + new rows | gate | `verification/m5-z3-roam-client.md` |
| M5-B-1 | **G8 + G1 models**: the punching-bag boss `z1_t0` (swayer groups `Body`, `Head`, `FistL`, `FistR`, `Sig` = chain and hook; tier 1 height) and the **voxel guide arrow** (A-1 values), headless Blender voxel builder, interior faces dropped, FBX + renders (portrait 512, icon 128) | modeler-3d | sonnet | `tools/blender/` (new specs only), `assets-src/models/m5/`, `assets-src/renders/z1_t0*.png`, `assets-src/renders/arrow*.png` | A-1 | triangle count per model (<= 2k), group names, pivots, render sheet vs the look sheet | none | `verification/m5-b1-models.md` |
| M5-U-1 | **G4 fun layer** in the kit and HUD from A-2: motion primitives (pop-in bounce, squash press, count-up numbers, big-number pop, celebrate burst, badge bounce and pulse), Reduced-motion stills; HUD tiles with the M5 icons (Pets icon wired), HUD counters count up; Toasts and Alerts use the primitives | gui-designer | sonnet | `Ui/Kit.lua`, `Ui/Hud.lua`, `Ui/Counters.lua`, `Ui/Toasts.lua`, `Ui/Alerts.lua` | A-2, I-1, P45 | `checks/UiFun.lua`, `UiKit`, `UiLook`, `HudViews`, `TextFit` | gate | `verification/m5-u1-fun-layer.md` |
| M5-S-2 | **Fight-back sounds wired**: wind-up per body type, chain rattle, counter sting, strike hit, stagger (ids from the main session's W1 upload) | audio-specialist | sonnet | `Skins/*/Sounds.lua`, `Controllers/Audio.lua`, `Config/Audio.lua`, `checks/AudioM4.lua` (+ M5 rows) | S-1, main-session upload | `AudioM4` + M5 rows (ids load, mix group, voice limit) | gate | `verification/m5-s2-fight-sounds.md` |
| **G1** | **Wave 1 gate**: one sync; FightBack, FightBackClient, SyncTest, FightCamera, ScreensFight, MovesM3, BossFx, Feel, World, HazardWay, HubMeasure, Plots8, Roam a-c, Zones, Events, RoamClient, UiFun, UiKit, UiLook, HudViews, TextFit, AudioM4, Curves (D-1's targets with Z-1's measured walk times), E2E all, CoreLoop; **update every check that hard-codes the old gate Z (236 + 120 n)** to read `Config.Zones`; old fight rows run with `HFB_FightAttack` off and the change listed; add missing Names keys | integration scripter | opus | check files that read old coordinates, `Names`/`Tokens` additions | all W1 | listed | own | `verification/m5-w1-gate.md` |

### Wave 2: the new systems and their screens, the bag boss in the game
| Id | Task | Owner | Model | Files owned | Depends on | Checks | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M5-R-1 | **G10-G12 server** per m5-design s4-5 and `vault/roblox-docs/social-rewards-policy.md`: daily track (UTC day, pause on a missed day, quote = grant within 300 s, claim + `daily` in one save write, day 7 Epic boss to the crate); timed boosts provider (expiry saved, stack cap 2 h, pets multiply, offline ignores); group reward (client `PromptJoinAsync`, server `IsInGroupAsync` only at the claim, once-flag in the same write, 1 claim per 10 s, failure = try again); invite reward (`GetJoinData().ReferredByPlayerId` with retries, invitee gift once, inviter credit on `FirstBossPlaced`, once per invitee, 5 a UTC day, 60 s apart, `Referrals_<Env>` inbox read at join and every 120 s, no self-referral); calls the Analytics stub at each step. What the docs do not allow is not built; the Creator Hub banner stays the manager's | scripter | opus | `Systems/Rewards.lua`, `Systems/Boosts.lua`, `Shared/BoostRead.lua`, `Config/Rewards.lua`, `Config/Boosts.lua`, `Data/Referrals.lua` (new), `checks/Rewards.lua` | C-1 | `Rewards` a (daily), b (group by `HFB_GroupMember`), c (invite by `HFB_ReferredBy`, inbox, caps), d (boosts) | gate | `verification/m5-r1-rewards-server.md` |
| M5-T-1 | **G15 server flow**: 14 steps (m5-design s8) watched on server state, out-of-order steps complete, skip from T5 forfeits the reward, rejoin resumes at the walking step, Auto Punch off during it, badges / Starter offer / daily pop-up wait for T14, T14 reward $100 + 2x Power 10 min once, the first pad's $25 once, first Power goal 10 (the bag boss), T6 wind-up 2.0 s through F-1's hook; saves from before M5 (FirstBossPlaced set) never see it; extends `Funnel` to the 19 onboarding steps; calls the Analytics stub | scripter | opus | `Systems/Tutorial.lua`, `Systems/Funnel.lua`, `Config/Tutorial.lua`, `Ids.FUNNEL` list via the gate, `Systems/AutoPunch.lua` (tutorial off only), `Systems/Base.lua` (pad welcome cash only), `checks/Tutorial.lua`, `checks/FirstSession.lua` | C-1, F-1, Z-2 | `Tutorial` (order, out of order, skip, rejoin, reward once, old save skipped), `FirstSession` rewritten for the tutorial | gate | `verification/m5-t1-tutorial-server.md` |
| M5-T-2 | **G15 client + G1 arrow in use**: darken 60% with a soft-edged hole on a HUD element or a projected 3D point, 40% on T6, 25% vignette on world steps, bouncing arrow at the hole, one-line strip at top centre, Skip from T5 with its confirm, 45 s no-progress pulse, input never blocked; world steps use the **voxel arrow model** and its beacon (replaces the old cone) | gui-designer | sonnet | `Ui/Tutorial.lua`, `Controllers/Tutorial.lua`, `Controllers/Arrow.lua`, `Config/Funnel.lua` | C-1, U-1 primitives, main-session arrow import | `checks/TutorialClient.client.lua` (hole on target at 874x402, 640x300, 1280x720, 1920x1080; input passes through), `FirstSession` arrow rows | gate | `verification/m5-t2-tutorial-ui.md` |
| M5-RU-1 | **G10-G12 UI + G9 rules**: Rewards screen (7-day strip, today raised with CLAIM, future cards at today's values, day 7 large with the boss portrait, countdown in local time; group card with emblem and JOIN/CLAIM/TRY AGAIN; invite card with counts and neutral after-prompt text), claim fly-to-cash and CLAIMED stamp (A-2 moments), once-a-day auto-open after the guard; HUD: BAG tile -> Rewards tile, boost chip with minutes left; "!" rules per m5-design s6 (Shop, Upgrades, Pets, Rebirth, Rewards, Settings never; none during the tutorial) | gui-designer | sonnet | `Ui/Rewards.lua`, `Ui/Hud.lua`, `Ui/Counters.lua`, `Ui/Alerts.lua`, `Config/Alerts.lua` | C-1, U-1, R-1 contract | `checks/ScreensRewards.lua`, `checks/Alerts.lua`, TextFit rows, UiLook | gate | `verification/m5-ru1-rewards-ui.md` |
| M5-ZC-1 | **G5 zone pop-up + G13 pet pictures**: first-time card 4 s (NEW ZONE ribbon, name, Power from, your Power coloured, hazard, six odds chips from the live snapshot, visitors share, RARE RUSH / TITAN chips) and repeat banner 2 s, in the event banner's slot with a queue (card first); Pets screen cards show the uploaded portraits, UNFOLLOW ALL button (P1 rule) | gui-designer | sonnet | `Ui/ZoneCard.lua`, `Ui/EventBanner.lua`, `Ui/Pets.lua` | C-1, Z-2 (`Zones.Entered`), M5-ICW | `checks/ScreensZoneCard.lua` (`HFB_ZoneCardShow`), `ScreensEvent`, `ScreensPets` | gate | `verification/m5-zc1-zone-card.md` |
| M5-B-2 | **G8 in the game**: import set-up of `z1_t0` (after the main session's import), Swing Slam signature, pendulum idle 6 degrees, dent reaction, chain-snap defeat; skin rows (model, name "Bag Brute", starter chip, portrait id); everything that counted 36 counts 37 with the Starter case | animator-vfx | sonnet | `studio/SetupBosses.lua`, `Shared/Moves/sig/z1_t0.lua`, `Shared/Moves/swayer.lua`, `Skins/*/Models.lua`, `checks/BagBoss.lua`, `checks/StandIns.lua` | B-1, main-session import, F-4 | `BagBoss` (groups, pivots, 11 moves + windup/stagger, never rolled), `MovesM3`, `StandIns` | own | `verification/m5-b2-bag-boss.md` |
| M5-HZ-1 | **Hazards 2-6 detail** (look review F12): cactus spikes and flower, anchor flukes, ice snow cap and collar, meteor band and mast, lava basalt tiles as welded children posed by the client; colours from the skin | scripter | sonnet | `studio/BuildHazards.lua`, `Controllers/Hazards.lua`, `Skins/*/Dressing.lua` | Z-1 | `Hazards`, `HazardWay` (way through unchanged), World parts | own | `verification/m5-hz1-hazards.md` |
| **G2** | **Wave 2 gate**: one sync; Rewards a-d, Tutorial, FirstSession, TutorialClient, ScreensRewards, Alerts, ScreensZoneCard, ScreensEvent, ScreensPets, BagBoss, StandIns, MovesM3, Hazards, HazardWay, E2E all + a new `E2E/m5` (fresh in-memory profile: tutorial T1 to T14, a counter, a capture, a placement, the daily claim), Curves again with the rewards' cash, Saving (v4 fields, migration); Names keys | integration scripter | opus | `checks/E2E.lua` (m5 phase), fixes routed | all W2 | listed | own | `verification/m5-w2-gate.md` |

### Wave 3: fill the map in, the fun pass on every screen, analytics, sounds, leftovers
| Id | Task | Owner | Model | Files owned | Depends on | Checks | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M5-WF-1 | **G3 hub fill-in** to A-1: props, floor variation, vegetation, lobby dressing, within the hub's budget line | builder | sonnet | `studio/BuildHub.lua`, `studio/BuildPlots.lua`, `studio/checks/WorldHub.lua` (new; `World.lua` is WF-2's); new skin rows it needs go to the G3 gate agent (`Dressing` is WF-2's) | A-1, G2 | `WorldHub`, `Plots8`, `HubMeasure` (jump test, walk times unchanged), ZFIGHT 0 | own | `verification/m5-wf1-hub-fill.md` |
| M5-WF-2 | **G3 zones fill-in** to A-1: props along the longer walls (blocked share under 15%), floor variation, vegetation, landmarks to the guide's recipes (look review F10), a skyline behind the walls (Persistent, `LevelOfDetail` StreamingMesh if the docs digest confirms it), within the per-zone budget | builder | sonnet | `studio/BuildZones.lua`, `studio/BuildExtras.lua`, `studio/BuildSkyline.lua` (new), `SetStreamingModes.lua`, `ApplyShadows.lua`, `Skins/*/Dressing.lua`, `studio/checks/World.lua` | A-1, G2 | `World` zone rows (counts per recipe, none in the roam area, parts and triangles per zone), `HazardWay`, ZFIGHT 0 | own | `verification/m5-wf2-zone-fill.md` |
| M5-UF-1 | **G4 fun pass, screens A** to A-2: Shop, Spin, Starter offer, Confirm, Prompts; regenerate the `mult` icon with "x2" (look review F13) | gui-designer | sonnet | `Ui/Shop.lua`, `Ui/Spin.lua`, `Ui/StarterOffer.lua`, `Ui/Confirm.lua`, `Ui/Prompts.lua`, `assets-src/icons/mult*.png` | U-1, A-2 | `ScreensC`, `ShopClient`, `UiFun`, TextFit, UiLook | gate | `verification/m5-uf1-fun-screens-a.md` |
| M5-UF-2 | **G4 fun pass, screens B** to A-2 + look review F8/F9 (Upgrades rows to the kit): Upgrades, Rebirth, Settings, Bag panel, Boss panel, Offline, Pets | gui-designer | sonnet | `Ui/Upgrades.lua`, `Ui/Rebirth.lua`, `Ui/Settings.lua`, `Ui/BagPanel.lua`, `Ui/BossPanel.lua`, `Ui/Offline.lua`, `Ui/Pets.lua` | U-1, A-2, ZC-1 | `ScreensUp`, `ScreensA`, `ScreensB`, `ScreensPets`, `UiFun`, TextFit | gate | `verification/m5-uf2-fun-screens-b.md` |
| M5-AN-1 | **G14 analytics**: `Systems/Analytics` fills the stub with `AnalyticsService` (onboarding 19 steps through `Funnel.mark`, the 7 recurring funnels, 26 economy SKUs, 9 custom events), published only, `[HFB-Analytics]` print in Studio, one call site per step in the older systems (Fight, Base, Shop, Receipts, Upgrades, Training, Rebirth, Spin, Plots, Zones, Hazards, Offline, Income, Events, Roam) | scripter | sonnet | `Systems/Analytics.lua`, call-site lines in the Systems listed (no other change), `tools/check_analytics.py` (new), `checks/Analytics.lua` | G2 (Rewards and Tutorial already call the stub) | `Analytics` (each name fires once per path in a scripted session, rate estimate), `check_analytics.py` (names = design s9, one site each) | gate | `verification/m5-an1-analytics.md` |
| M5-EV-1 | **Zone arrow for events** (M4 gap): an aiming API on the arrow; the event banner's zone sends the arrow to that zone's gate (outside the tutorial) | scripter | sonnet | `Controllers/Arrow.lua`, `Config/Funnel.lua` | T-2 | `Events` client rows, `FirstSession` arrow rows | gate | `verification/m5-ev1-event-arrow.md` |
| M5-S-3 | **Sound tiers B and C + the rest of the M5 set** wired (ids from the main session's W3 upload; `music` stays 0 until the licence answer) | audio-specialist | sonnet | `Skins/*/Sounds.lua`, `Controllers/Audio.lua`, `Config/Audio.lua`, `checks/AudioM4.lua` | S-1, upload | `AudioM4` + M5 rows | gate | `verification/m5-s3-sounds.md` |
| M5-LF-1 | **Brawl Badger recolour** (look review F11) and re-rendered portrait | modeler-3d | sonnet | `tools/blender/` (pet spec), `assets-src/renders/pet_brawler.png` | none | render vs spec | none | `verification/m5-lf1-badger.md` |
| **G3** | **Wave 3 gate**: one sync; World, WorldHub, Plots8, HubMeasure, HazardWay, ScreensA/B/C, ScreensUp, ScreensPets, ShopClient, UiFun, TextFit, UiLook, Analytics, Events, AudioM4, E2E all + m5; Names keys | integration scripter | opus | fixes routed | all W3 | listed | own | `verification/m5-w3-gate.md` |
| M5-PERF-1 | **First M5 measurement** after the gate, against the M5 budget: Perf136 (hub with fill), a new `PerfZones` (each zone mid-room with its roamers, a tier 6 aura, a Titan), 300 s walk hub -> zone 6 -> hub on the 1,436 lane, streaming radius 1,024 vs 512 (loaded parts at hub, zone 1, zone 6), shadow casters, roam and `Fight.Attack` bytes, tutorial and Rewards UI instance and draw counts; routes fixes to W5 | performance-optimizer | opus | `studio/checks/Perf136*.lua`, `studio/checks/PerfZones.lua` | G3 | the budget table filled | own | `verification/m5-perf1.md` |

### Wave 4: the quality passes (reviews; findings to W5)
| Id | Task | Owner | Model | Files owned | Depends on | Checks | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M5-QA-1 | **Exploit review** (pack M5 + new): counter judging and the release stamp, attack/strike timing under lag, rewards (quote/claim, day spoofing, group claim spam, referral self/alt/inbox replay, caps), timed boosts, tutorial reward and pad cash, `Zones.Entered`, every new remote, test hooks gated to Studio and harmless if saved, the bought mark and bought cash, receipts | qa-exploit-reviewer | opus | `audits/m5-qa1-exploit-review.md` | G3 | must-fix / should-fix list | none (read code; asks the gate for runs) | `audits/m5-qa1-exploit-review.md` |
| M5-FR-1 | **Friction walk-through, flow half**: the first 15 minutes with the tutorial, the fight-back and the longer zones, as a non-payer (`PassOwned` off); taps and seconds to each reward; reads the main session's on-screen walk-through notes | game-designer | opus | `audits/m5-fr1-friction.md` | G3, main-session look M5-OS3 | findings ranked S/M with owners | none | `audits/m5-fr1-friction.md` |
| M5-FR-2 | **Friction, device half**: 640 x 300, 874 x 402, tablet, 1920 x 1080; touch, gamepad (Controller Emulator focus order incl. Rewards, tutorial Skip, zone card), keyboard; the action x input table has no empty cell | gui-designer | sonnet | `audits/m5-fr2-devices.md`, `docs/controls.md` | G3 | TextFit, HudViews, gamepad order rows (run in the W4 gate) | gate | `audits/m5-fr2-devices.md` |
| M5-LK-1 | **Look review** of the whole game against the style guide, the kit, the six pictures, the A-1 and A-2 specs and the Never list, incl. zones 2-6, the bag boss, the voxel arrow, the fun layer, every screen at phone size (from the main session's captures) | art-director | fable | `audits/m5-lk1-look-review.md` | G3, main-session captures | mismatch list with owners | none | `audits/m5-lk1-look-review.md` |
| M5-AU-1 | **`/audit`** against the vault playbooks | auditor | fable | `audits/m5-au1-audit.md` | G3 | must-fix list | none | `audits/m5-au1-audit.md` |
| M5-FE-1 | **Feel pass review**: every action answers with motion and sound (wind-up, counter, hit, claim, zone card, tutorial steps, upgrades, celebrations); a listen list for the manager | animator-vfx + audio-specialist | sonnet | `verification/m5-fe1-feel.md` | G3 | Feel, AudioM4 rows read | none | `verification/m5-fe1-feel.md` |
| **G4** | **Wave 4 gate**: run FR-2's device checks, the policy pass (odds total 100% and shown before purchase; no countdown, struck price or urgent words; group and invite texts without pressure; rebirth confirm wording), the skin check (3 parts), CheckAll; gather every finding into one fix list for W5 | integration scripter | opus | `verification/m5-w4-findings.md` | all W4 | listed | own | `verification/m5-w4-findings.md` |

### Wave 5: fixes, the M5 gate, final performance, release prep
| Id | Task | Owner | Model | Files owned | Depends on | Checks | Studio | Evidence |
|---|---|---|---|---|---|---|---|---|
| M5-FX-1 | Server must-fixes and should-fixes from QA-1, AU-1, FR-1, PERF-1 | scripter | opus | the W5 column (server) | G4 | each finding's check | gate | `verification/m5-fx1.md` |
| M5-FX-2 | UI fixes from FR-1, FR-2, LK-1, AU-1 | gui-designer | sonnet | the W5 column (UI) | G4 | TextFit, UiFun, Screens* | gate | `verification/m5-fx2.md` |
| M5-FX-3 | World fixes from LK-1, PERF-1 (budget levers) | builder | sonnet | the W5 column (world) | G4 | World, HazardWay, Plots8 | own | `verification/m5-fx3.md` |
| **G5** | **M5 gate** (`requirements/m5-gate.md`): CheckAll M1 to M5, every scripted row, the skin check final, the policy pass; marks every row PASS/FAIL/UNVERIFIED | integration scripter | opus | `checks/GateData.lua` (ROWS5), `checks/Gate.lua` (`summary5`) | FX-1..3 | `Gate summary5` | own | `verification/m5-gate-run.md` |
| M5-PERF-2 | **Final performance** against the M5 budget (style guide section 13 settled: triangles with a full server, 136 placed, fight moves within 150 studs, the phone cost of Bloom/DepthOfField/zone tweens as far as the emulator shows) | performance-optimizer | opus | `verification/m5-perf2.md` | G5 | the budget table | own | `verification/m5-perf2.md` |
| M5-PR-1 | Board, every UNVERIFIED line gathered, the two-device checklist (published-only: real Robux, a group join, a real invite from a phone, the friend's credit in another server and offline, analytics on the dashboard, a real phone's FPS), section 13 written, review package for the manager | producer | sonnet | `board.md`, `verification/m5-unverified.md`, `review-m5.md` | G5, PERF-2 | n/a | none | `review-m5.md` |

### Not in M5 (and why)
- **The other 30 bosses** (designs, models, 30 signatures, the charger/flyer/floater moves): still `BLOCKED: manager`.
  No yes on the six is recorded in `decisions.md` (the manager saw them and said nothing against them, which is not a
  yes). Question kept in `manager-todo.md` (Q8). If the yes comes during M5, the 30 become their own milestone.
- **M5-F10-4 cross-server Titan callouts and Titan Hour**: not in the manager's M5 notes; deferred, offered as a question.
- **Floor chevrons pointing home** (M4-Q1 item 13): dropped, G2 says the runway arrows go.
- **Removing the boss review line**: kept until the six are answered (the manager may still want to look); M6 removes it
  with `RemoveReviewLine.lua`.

## Waves at a glance
| Wave | Runs | Beside | Studio lock holders (in turn) | Gate agent | Orchestrator looks at afterwards (phone emulator 874 x 402, then 640 x 300) |
|---|---|---|---|---|---|
| W0 | C-1 (opus), D-1 (opus, paper), A-1 + A-2 (fable, paper), I-1, S-1 (sonnet) | all six at once (no file overlap) | G0 only | integration opus | OS0: pets none (`HFB_PetForce`, unfollow all), tags steady and auras on 4 roamers for 20 s (`HFB_ForceRoam z1_roam1=z6_t6`), P4 wells and no cut text on Upgrades, Rebirth, Shop at 640 x 300, "!" on tiles, Pets portraits |
| W1 | F-1, Z-2 (opus); F-2, F-3, F-4, Z-1, Z-3, B-1, U-1, S-2 (sonnet) | B-1 and U-1 need only A-1/A-2; Z-1 needs only the contract | Z-1, then G1 | integration opus | OS1: a fight on the phone (`HFB_SetPower 30`, then `HFB_FightWindup 2.0` and default): wind-up red, counter, COUNTER!, a hit, heart; zones 1 and 3 walked end to end (no sign boards, no chevrons, 3-4 bosses, capture and respawn); the fun layer on the HUD (buy an upgrade with `HFB_SetCash 5000`); listen to the fight sounds |
| W2 | R-1, T-1 (opus); T-2, RU-1, ZC-1, B-2, HZ-1 (sonnet) | B-2 and HZ-1 take the lock in turn while the code tasks run | B-2, HZ-1, then G2 | integration opus | OS2: the tutorial start to finish as a fresh in-memory profile (`HFB_SaveOff`, `HFB_TutorialReset`), timed; zone pop-up in (first, repeat) and not out (`HFB_ZoneCardShow`); daily claim (`HFB_DailyDay`), group card (`HFB_GroupMember true/false`), invite card; the bag boss fight and Swing Slam; the voxel arrow and beacon; hazards 2-6 |
| W3 | WF-1, WF-2, UF-1, UF-2, AN-1, EV-1, S-3, LF-1 (sonnet); then PERF-1 (opus) | WF-1/WF-2 build in turn while the UI and code tasks run | WF-1, WF-2, G3, PERF-1 | integration opus | OS3: hub and all six zones (one capture each, skyline over the walls, landmarks); every screen opened at both phone sizes with a buy, a level-up and a claim (celebrations); a Titan (`HFB_EventStart titan,zone=2,creature=z2_t2,now=1`) with the event arrow; the first 15 minutes as a non-payer for FR-1 (`HFB_PassOwned` all off); captures for LK-1 |
| W4 | QA-1, FR-1 (opus, paper); LK-1, AU-1 (fable, paper); FR-2, FE-1 (sonnet) | all at once (reviews) | G4 | integration opus | none new (W3's captures feed the reviews); gamepad pass in the Controller Emulator if FR-2 asks |
| W5 | FX-1 (opus), FX-2, FX-3 (sonnet), then G5, PERF-2 (opus), PR-1 (sonnet) | FX-3 builds while FX-1/FX-2 write code | FX-3, G5, PERF-2 | integration opus (the M5 gate) | the "seen by the orchestrator" rows of `m5-gate.md` |

After every wave gate: **File > Save to Roblox** (main session), then the board and `build-state.md`.

## Budget (replaces the team's 6,000-part number; TEAM CALL M5-PL-4)
What M3-41 measured (`verification/m3-41-performance.md`, after the M4 fixes): parts did not move any measured limit.
Scene draw calls 26 to 104 thanks to instancing (budget 150), the hub's world triangles 33k, the floor about 15k;
the limits that failed were boss triangles and shadow draw calls, both fixed (215k triangles, 73 shadow calls, phone
profile, 136 placed). So M5 budgets what the phone pays for, per place the camera can be:
| Line | M5 budget | Basis |
|---|---|---|
| Triangles in view, worst spot (hub, 136 placed, phone profile) | <= 300k (now 215k; fill-in may add <= 25k in the hub) | M3-41, unchanged budget |
| World-only triangles in view | hub <= 60k (now 33k); a zone room <= 45k | M3-41 hub 33k, floor 15k |
| Scene draw calls | <= 150 (now 54 hub, zone peak 104) | M3-41 |
| Shadow draw calls | <= 120 (now 73); props under 6 studs and all floor pieces `CastShadow` false | M3-41, ApplyShadows |
| Parts loaded on a client at any one place (streaming) | <= 6,000 (the old total becomes the loaded budget) | M3-41: 6,000 total ran inside every limit |
| World parts in the place (edit mode, all) | <= 11,000: hub <= 2,700 (2,186 now), plots <= 1,350, zones <= 1,000 each (6,000), skyline <= 300 (Persistent), hazards and extras <= 650 | M3-14 zones about 390 each at 120 x 76; the rebuild scales walls x1.6 and floors x2.3 (about 650), fill-in about 250 a zone |
| Prop recipes per zone | <= 12 distinct shapes and colour pairs; <= 2 new MeshPart ids per zone | instancing kept |
| Streaming radius | decided by PERF-1: 1,024 now; 512 if loaded parts at the hub pass 6,000, with landmarks and the skyline Persistent or `LevelOfDetail` StreamingMesh so nothing pops over the walls | lane now 1,436 long (was 956) |
| Voxel models | <= 2k triangles each (bag boss, arrow) | M3-41 per-model line |
| Roam traffic | <= 1 KB/s per player (fewer roamers: expect under 420 B/s); `Fight.Attack` <= 0.2 KB per attack | M3-41 |
**Must be re-measured** (PERF-1, then PERF-2): Perf136 with the filled hub; every zone mid-room with its roamers, a tier 6
aura and a Titan; the 300 s walk on the longer lane (memory and instance return); loaded parts at hub, zone 1 and zone 6
at both radii and the pop at each gate (an on-screen look); shadow casters after fill; roam and fight-back bytes; the
tutorial overlay's and the Rewards screen's instances and UI draw calls; client script time in a fight with wind-ups;
server time with 8 simulated players fighting (Roam.simulate extended with attack slots). Phone FPS, memory and heat
stay on the two-device list.

## Quality passes per player-facing feature
| Feature | 1 Function | 2 Friction | 3 Feel | 4 Look | 5 Playtest |
|---|---|---|---|---|---|
| Fights fight back (P3) | F-1, F-2, F-3, F-4 (G1) | FR-1, FR-2 | F-4 + S-2, reviewed FE-1 | LK-1 | manager: does the wind-up read, does the counter feel like his move |
| Zones longer, few bosses, respawn (G7) | Z-1, Z-2, Z-3 (G1) | FR-1 (walk times, emptiness) | Z-3 bursts, FE-1 | LK-1 | manager |
| Map filled in (G3), runway arrows and gate signs gone (G2, G5) | Z-1, WF-1, WF-2 | FR-1 (way readable without chevrons) | n/a | A-1 spec, LK-1 | manager |
| Zone entry pop-up (G5) | ZC-1 (G2) | FR-2 | ZC-1 + S-3 sting, FE-1 | LK-1 | manager |
| Punching-bag boss (G8) | B-1, B-2 | FR-1 (first fight) | B-2 moves, S-1 sounds | A-1 sheet, LK-1 | manager |
| Voxel guide arrow (G1) | B-1, T-2 | FR-1 | T-2 bob | LK-1 | manager |
| UI more fun (G4) | U-1, UF-1, UF-2 | FR-2 | the layer itself, FE-1 | A-2 spec, LK-1 | manager |
| Alerts "!" (G9) | P45, RU-1 | FR-1 (never always lit) | U-1 badge bounce | LK-1 | manager |
| Daily / group / invite rewards (G10-G12) | R-1, RU-1 | FR-1, FR-2 | RU-1 claim moments, S-3 | LK-1 | manager; published-only rows on the two-device list |
| Pet pictures, Pets icon, pets none (G13, P1) | ICW, ZC-1, P126 | FR-2 | U-1 | LK-1 | manager |
| Tutorial (G15) | T-1, T-2 (G2) | FR-1 (main focus), FR-2 | T-2 motion, S-3 ticks | LK-1 | manager: first-join run on a phone |
| Analytics (G14) | AN-1 | n/a | n/a | n/a | dashboard after publish (two-device list) |
| Text in wells, no cut text, upgrades in one place (P4, P5) | P45 | FR-2 | U-1 | LK-1 | manager |
| Tags steady, auras follow (P2, P6) | P126 | n/a | n/a | LK-1 | manager |
| Hazards 2-6 detail | HZ-1 | n/a | existing | LK-1 | manager |
| Event zone arrow | EV-1 | FR-1 | n/a | LK-1 | manager |
| Sounds tiers B, C and M5 | S-2, S-3 | n/a | FE-1 | n/a | manager listens (agents can't hear) |

## Economy (the designer's warning: income at minute 30 falls to about a third)
- The designer's model: with 200-stud zones and 2 rolling roamers, income at minute 30 is $8.8K/s against M3's $26.2K/s,
  and zones 4 to 6 move toward the brief's targets (they were early; Q4 already said M3's cash ran 4 to 7 times the
  brief's line). So a drop is partly a correction, not only a loss.
- What the plan does: **D-1** (W0, paper) re-runs the model with the M5 roam numbers and the new early cash (tutorial,
  daily, group, invite) and picks the lever so every zone's first placement lands within 20% of the brief's target and
  minute-30 income is at least half of M3's; **Z-2** applies those values in W1 together with the rebuild (the same
  wave as the change); **G1** runs `Curves` against D-1's targets with Z-1's measured walk times; **G2** runs it again with
  the rewards in; FR-1 reads the first 15 minutes as a non-payer. The playtest lever stays `ROLLING` 3 (one value).

## Main-session list
**Imports and uploads (approved: "upload everything", the pack's group uploads, audio "YES to everything")**
- W0: finish the decal -> image ids and `Icons.lua` wiring (in progress). Upload I-1's icons (Chrome, group) as soon as
  the art-director passes them.
- W1: upload S-1's fight-back sounds (ids to S-2); at the end of W1 import the bag boss and the voxel arrow FBX through
  Studio with the creator set to the group (B-2 and T-2 depend on it); upload the bag boss portrait and icon.
- W3: upload sound tiers B and C and the rest of the M5 set (ids to S-3; `music` held for the licence answer); upload
  the Brawl Badger portrait and the `mult` icon; **re-import the 58 user-owned meshes and textures under the group**
  (M4 gate F12 / G10 row; Importer creator = the group; about 20 minutes; the pack approved group uploads), then the
  `Assets` check in G3.
- Each upload: id into `assets.md`, the owning task, `verification/m5-uploads.md`.

**Dashboard**: nothing new is needed for M5 (no new passes or products; analytics funnels appear by themselves once
published). Covered by the pack and done by the main session if asked: re-icon the passes with the new icons. **Manager
only**: the Referral Rewards banner (after one day live), taking the five steal items off sale (2a), pet prices and the
four new pet passes (Q12), the group's join setting (below), publishing.

**Saves**: File > Save to Roblox after every wave gate (G0 to G5) and after every import. **Never wipe the Studio test
profile** (the manager has progress): checks that need a new player use `HFB_TutorialReset` / a fresh in-memory profile
with `HFB_SaveOff`.

**Commits**: the approval allows local commits at milestones. Recommendation: a local commit after each accepted wave
gate (six small commits instead of one huge one; protects the work across usage limits); asked below, default
milestone-only until the manager says yes.

**On-screen looks**: the OS rows in "Waves at a glance", taking `computer` then `studio`; results into
`verification/m5-os<n>/`.

**Questions for the manager (none blocks the build; defaults in use)** (also in `manager-todo.md`):
1. The six bosses: yes, so the 30 get modelled? Default: the 30 stay stand-ins through M5.
2. Local commit after each accepted wave? Default: only at the M5 close (the approval's words).
3. Group join setting: for the group reward to say "Joined" at once the group must let anyone join (group settings are
   yours). Default: the card handles "request pending".
4. Higgsfield music in a shipped game (still open). Default: no music.
5. Cross-server Titan callouts and Titan Hour (M5-F10-4): now or after M5? Default: after M5.
6. Remove the boss review line now or at M6? Default: M6.
7. Q-M5-1 to Q-M5-8 (fight-back mode, zone size, daily rules, group perk, invite numbers, the bag boss's name, Shop "!"):
   defaults in use.

## Risks
1. **The fight-back mechanic** decides whether fights are fun and is judged by a release stamp the client sends. Kept
   safe by the server's existing stamp bound, the `RESOLVE_S` cut-off, the `MODE` dodge fallback (one value), QA-1, and
   the manager's playtest (no agent can judge the feel).
2. **The zone rebuild ripples**: every check, hook and number that assumed gate Z 236 + 120 n (HazardWay, Plots8,
   RoamClient, FirstSession, E2E, Events, the camera, streaming) and the part budget with the fill-in. G1 owns the
   coordinate sweep; the budget is measured twice (PERF-1, PERF-2) with levers named (FLOOR_CELL 24 in zones, radius 512,
   prop counts).
3. **Studio throughput and the manager's save**: one lock, a long tutorial E2E, and a test profile that must not be
   wiped. One gate agent per wave, fresh in-memory profiles for tutorial checks, checks split under the MCP's 60 s.
Also: the tutorial touches every system (it is built after the systems it watches, W2); the group reward is not
confirmed by Roblox docs (built the careful way, said once in m5-design s5.1).

## Patterns and playbooks applied
`vault/playbooks/producer.md` (requirements, waves with disjoint files, quality passes on the board),
`vault/playbooks/autonomous-build.md` (decision ladder, wave gates, manager-todo), `vault/playbooks/quality-bar.md`
(five passes), `vault/playbooks/verification.md` (one lock holder, on-screen lists). Docs: `social-rewards-policy.md`,
`analytics-funnels-and-events.md`, `instance-streaming.md`, `performance-identify-and-improve.md`.
Suggestions from the vault (optional, not planned): a reveal for the day 7 boss
(`reveal-in-layers-dim-hero-burst-caption-send-home.md`, unverified).
