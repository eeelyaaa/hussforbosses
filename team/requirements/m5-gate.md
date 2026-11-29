# M5 gate: the manager's notes of 2026-11-28 and the quality passes (producer, 2026-11-28)

Gate (`vault/playbooks/autonomous-build.md`): one passing check per row. Spec: `decisions.md`, "The manager's feedback
after the M4 review and playtest" (G1-G16, P1-P6), `requirements/m5-design.md`, and the pack's M5 exit checks
(`pack/build-plan.md`). Plan: `requirements/m5-plan.md`. Wiring and run: G5 (integration scripter, opus) in
`studio/checks/GateData.lua` (ROWS5) and `Gate.lua` (`summary5`); report `verification/m5-gate-run.md`
(PASS / FAIL / UNVERIFIED). Every M1-M4 row must still pass; a row changed by M5 (old fight rows now run with
`HFB_FightAttack` off, old gate coordinates read from `Config.Zones`) is listed with the reason.
**Rule: a boss row says "6 modelled + the bag boss + 30 stand-ins (marked), the 30 designs BLOCKED".**

## Scripted rows
| # | Row | Tasks | Check |
|---|---|---|---|
| H1 | **Fight-back server (P3)**: first slot always an attack; `GAP` per band; counter inside `[windupAt - 0.05, strikeAt + 0.10]` on the release stamp; late by 0.11 s = hit; stamped in time but received after `RESOLVE_S` = hit; hit cancels an open hold; stall -> telegraphed attack; counter damage x1.5 x brawler; wind-up x (1 + 0.02 x min(rebirths, 10)); `MODE` dodge works; the one-huss heart and the silent stall heart are gone; Auto Punch and Perfect Auto Punch never act in a fight | F-1 | `FightBack` |
| H2 | **Fight-back client**: telegraph starts within one frame of `windupAt` at 60, 30 and 15 fps; red ring meets the button at `strikeAt`; strike line; COUNTER! pop; hit flash; FightCamera keeps the boss in view at 874 x 402, 640 x 300, 1280 x 720 and 2208 x 487 | F-2, F-3 | `FightBackClient`, `SyncTest`, `ScreensFight`, `FightCamera` |
| H3 | **Moves**: `windup` and `staggered` on every body type and the seven signatures (six + Swing Slam), voxel "!" block, red ring; no error; nothing over the Huss button | F-4, B-2 | `MovesM3`, `BossFx` |
| H4 | **Zones (G7, G5, G2)**: six rooms 200 x 92 whose bounds equal `Config.Zones`; gates at 236 + 200(n-1); end wall 1436; no gate sign board; no floor chevron on the lane or the hub track; hazards in their throats; landmarks in bays; ZFIGHT 0 | Z-1 | `World` |
| H5 | **Roam (G7)**: live per zone 4 (zone 1) / 3; capture leaves for everyone after running fights end; respawn 6 s later at least 20 studs from every player; anchors vanish for the winner only and return in 10 s; Rare Rush 4 rolling; Titan in the far half; rarity mix within 2% of m3-feedback-design; `z1_t0` never rolled | Z-2, Z-3 | `Roam` a-c, `Zones`, `Events`, `RoamClient` |
| H6 | **Walk times and hazards**: hub to zone 1/3/6 and across a zone within 10% of m5-design 2.2; a way through every hazard at every sampled moment (carrier may wait) | Z-1, HZ-1 | `HubMeasure`, `HazardWay`, `Plots8` |
| H7 | **Bag boss (G8)**: `z1_t0` resolves in Ids, skin, save and counts (37 creatures, 36 rollable); Power 10, income $0.50/s, first upgrade $15; swayer groups and pivots; Starter chip; never in odds, spin or the zone card | B-1, B-2, C-1 | `BagBoss`, `StandIns`, `CheckSkin` |
| H8 | **Voxel arrow (G1)**: the arrow is the voxel model (no cone left), beacon column kept, every tutorial world step and the event arrow point at their targets | B-1, T-2, EV-1 | `FirstSession`, **`TutorialLive` walk (W rows, play mode)**, `TutorialClient`, `Events` |
| H9 | **Daily (G10)**: one claim per UTC day; a missed day pauses; quote = grant within 300 s; claim and `daily` in one save write; day 7 Epic boss to the crate; boosts timed (rejoin keeps, stack cap 2 h, pets multiply, offline ignores) | R-1 | `Rewards` a, d |
| H10 | **Group (G11)**: `IsInGroupAsync` called only at a claim; reward once per account (flag in the same write); 1 claim per 10 s; a failed call = try again, never a grant | R-1 | `Rewards` b |
| H11 | **Invite (G12)**: invitee gift once on the first join with a referrer; no self-referral; inviter credited on the invitee's `FirstBossPlaced`, once per invitee, at most 5 a UTC day, 60 s apart; inbox credit for an inviter in another server; `referralDone` stops a second credit | R-1 | `Rewards` c |
| H12 | **Rewards screen**: 7-day strip, claim, group and invite cards in every state; auto-open once a day after the guard, never before the tutorial ends; Rewards tile replaces BAG | RU-1 | `ScreensRewards` |
| H13 | **Alerts (G9)**: "!" per the rule table (m5-design s6) for Shop, Upgrades, Pets, Rebirth, Rewards; Settings never; none during the tutorial; survives a rejoin | P45, RU-1 | `Alerts` |
| H14 | **Zone pop-up (G5)**: on the inward crossing only, never outward; 20 s debounce; first-time card with the live odds (rush odds during a rush) and repeat banner; queued before the event banner; `zonesSeen` saved | Z-2, ZC-1 | `ScreensZoneCard`, `Zones` |
| H15 | **Tutorial server (G15)**: 14 steps in order and out of order; skip from T5 forfeits the reward; rejoin resumes at the walking step; Auto Punch off; badges, Starter offer and daily wait; reward and pad cash once; saves from before M5 never see it | T-1 | `Tutorial` |
| H16 | **Tutorial client**: darken and hole on the target at 874 x 402, 640 x 300, 1280 x 720, 1920 x 1080; the hole follows a 3D target; one line in the strip; input never blocked; Skip confirm. **In a REAL play session (TUT-FIX, 2026-11-29): the client receives the State on join; every step drawn, each hole within 4 px of its real target, the line fits, the step completes, nothing left after CLAIM; skip; rejoin resumes; a done profile sees nothing** | T-2, TUT-FIX | **`TutorialLive` walk + skip + watch (play mode; the row that catches a client that never draws)**, `TutorialClient` / `ScreensTutorial` (edit mode: the overlay alone) |
| H17 | **End to end M5**: a fresh in-memory profile runs T1 to T14, a counter, a capture, a placement, the daily claim, with no error; the manager's saved profile untouched | G2 | `E2E/m5`, `TutorialLive` walk |
| H18 | **Analytics (G14)**: every onboarding step (19), recurring funnel step (7 funnels), economy SKU (26) and custom event (9) named as m5-design s9 and logged from one place; Studio prints only; rate under the limit for 8 players | AN-1 | `Analytics`, `tools/check_analytics.py` |
| H19 | **Fun UI (G4)**: every screen opens and closes with the A-2 motion; numbers count up; the celebration moments fire (buy, level-up, claim, new zone, place, rebirth); Reduced motion stills them; no text on studs (P4); TextFit 0 cut at four sizes; text >= 14 px, touch >= 44 px, Huss button >= 96 px | U-1, UF-1, UF-2 | `UiFun`, `TextFit`, `UiLook`, `UiKit` |
| H20 | **Upgrades in one place (P5)**: nine tracks in the Upgrades screen's groups; the bag panel shows the bag, Auto Punch toggles and UPGRADES | P45, UF-2 | `ScreensUp`, `ScreensA` |
| H21 | **Pets (P1, G13)**: unfollow all keeps zero followers through a rejoin; portraits on every card; Pets HUD icon; benefits stay on | P126, ZC-1 | `Pets` a-d, `PetsClient` (probe fixed), `ScreensPets` |
| H22 | **Tags and auras (P2, P6)**: tag text steady (no rebuild per frame) and auras parented to the moving roamer over 20 s of roaming | P126, Z-3 | `PlaytestBugs`, `RoamClient`, `BossFx` |
| H23 | **World fill (G3)**: A-1's recipes and counts per zone and in the hub, none in a roam area or a hazard's way, landmarks to the recipes, skyline present; budget lines of the plan (parts per zone <= 1,000, total <= 11,000, recipes <= 12 a zone, CastShadow rule) | WF-1, WF-2 | `World` |
| H24 | **Hazards 2-6 detail**: the five extras built and coloured from the skin | HZ-1 | `Hazards` |
| H25 | **Sound**: every M5 key and every tier A/B/C key with an id loads, is in its mix group, within voice limits; `music` 0 until the licence answer | S-2, S-3 | `AudioM4` (+ M5 rows) |
| H26 | **Assets**: every non-zero id loads, belongs to the group 432262304 (the 58 re-imported), and is in `assets.md` | main, ICW | `Assets`, `check_assets` |
| H27 | **Performance final**: the M5 budget table in `m5-plan.md` met (triangles, world triangles, draw calls, shadow calls, loaded parts, voxel models, roam and fight bytes, script time) | PERF-1, PERF-2 | `Perf136`, `PerfZones` |
| H28 | **M1-M4 rows still pass** (`CheckAll`), each changed row explained | G5 | `CheckAll`, `Gate summary4` |
| H29 | **Skin check, all three parts, final** (a fail is a must-fix): no name, colour or asset id outside `Skins/` in the M5 code | G4, G5 | `CheckSkin`, `SkinCheck3`, `check_skin.py` |
| H30 | **Policy pass**: odds shown before purchase and totalling 100%; restricted players see no spin; no countdown, struck price or urgent words (the daily countdown is a clock to the next reward, not a sale: checked as such); group and invite texts without pressure; rebirth confirm in the brief's words | G4 | `Policy`, string scan |
| H31 | **Quality**: the exploit review, `/audit`, the Look review and the friction walk-through have no must-fix open | QA-1, AU-1, LK-1, FR-1, FR-2, FX-1..3 | the four files |
| H32 | **Style guide section 13 settled** (triangles with a full server, 136 placed on the half idle, fight moves within 150 studs, phone cost of Bloom/DepthOfField/zone tweens as far as the emulator shows) | PERF-2, PR-1 | `verification/m5-perf2.md` |

## Seen by the orchestrator (phone emulator; 874 x 402 first, then 640 x 300; `computer` then `studio`)
UNVERIFIED until the orchestrator looks; results and captures in `verification/m5-onscreen/`.
| # | Look | Hooks | Pass when |
|---|---|---|---|
| V1 | **A fight** with the bag boss and with a zone 2 boss | `HFB_SetPower 30` (then 300), `HFB_FightWindup 2.0` once, then default | the boss winds up red with the "!" block, the ring closes on the button, a release in the red shows COUNTER! and the boss staggers, holding through it costs a heart with the flash; readable at 640 x 300 |
| V2 | **Auras follow** | `HFB_ForceRoam z1_roam1=z6_t6`, walk beside it 20 s | the aura cubes move with the boss, never left behind |
| V3 | **Tags steady** | 4 roamers in zone 1, 20 s | no flashing of the tag text or panel |
| V4 | **Tutorial start to finish** on the phone emulator | `HFB_SaveOff true`, `HFB_TutorialReset` (set before play works since TUT-FIX) | (scripted first: `TutorialLive` walk 138/0) every step's darken and hole sit on the right target, the arrow points right, one line at a time, nothing blocks movement, done in under 2:30, reward claimed, Rewards opens with day 1 |
| V5 | **Zone pop-up** | walk into zone 1 (first), out, back in after 20 s; `HFB_ZoneCardShow zone=3,first=1` | card on the way in, banner on the repeat, nothing on the way out, odds chips readable |
| V6 | **Daily reward claim** | `HFB_DailyDay` today, then +1, then +3 | CLAIM stamps CLAIMED with the fly-to-cash, the next day is ready after the day change, a missed day keeps the place |
| V7 | **Group and invite cards** | `HFB_GroupMember true`, then `false` | JOIN, CLAIM, TRY AGAIN states read; invite card counts |
| V8 | **Zones rebuilt and filled** | walk hub -> zone 6 | no gate signs, no runway chevrons, 3-4 bosses a zone, a capture leaves and a boss respawns, props and vegetation fill the rooms, landmarks and skyline over the walls, no pop at the gates |
| V9 | **Bag boss and voxel arrow** | first-join run (V4) | the bag reads as a punching bag in the stud look, Swing Slam reads; the arrow is cube-built and bobs |
| V10 | **Fun UI** | `HFB_SetCash 5000`, open every screen, buy, level up, claim | open bounce, count-up, celebrations, icons on rows; with Reduced motion, still |
| V11 | **Pets** | `HFB_PetForce` all seven, unfollow all, rejoin | portraits on cards, Pets icon on the tile, zero followers kept |
| V12 | **"!" badges** | `HFB_SetCash`, `HFB_SetPower 10000000`, a new pet | the "!" shows and clears per the rules, bounces then pulses |
| V13 | **Event with the zone arrow** | `HFB_EventStart titan,zone=2,creature=z2_t2,now=1` | banner, arrow to the zone 2 gate, Titan in the far half |
| V14 | **Hazards 2-6** | walk zones 2-6 | the extras show, the way through reads |
| V15 | **Sound** (agents can't hear) | `HFB_AudioShow <key>` | listed for the manager's listen; UNVERIFIED by design |

## Published only (the two-device list, M5-PR-1)
A real group join and the reward; a real invite from a phone and the friend's first join; the inviter credited in
another server and while offline; analytics funnels visible on the Creator Dashboard; real Robux purchases; a real
phone's FPS, memory and heat at the full hub and in zone 6.

## TutorialLive (TUT-FIX, 2026-11-29): how to run
Edit mode, studio lock: sync; `run("checks/TutorialLive.lua")` (installs the client probe in ReplicatedFirst + a server listener; arms HFB_AgentGuard); `HFB_SaveOff = true`; Workspace `TutorialLiveMode` = `walk` | `skip` | `watch` (the probe does nothing without it). `walk` runs about 90 s: `start_stop_play start_play`, wait with `run_code task.wait(25)` calls, read the log from edit mode with `DataStoreService:GetDataStore("HFB_Studio_TutorialLive"):GetAsync("log")` (last line `DONE mode=walk pass=N fail=M`). `skip` fits one `run_script_in_play_mode`. `watch` is driven by a server script (rejoin / done profile: `verification/m5-tutorial-live.md`). After: stop play, `HFB_TutorialLiveRemove = true` + run the installer again, clear `TutorialLiveMode`, RemoveAsync the log key. Expected: walk 288/0 (G5 added the next-goal row), skip 11/0 (TUT-FIX-2 added the M/O/A/R rows and the held-screen rows; was 138/0, 6/0).
