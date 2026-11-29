# Huss for Bosses: your review, M5

Written 2026-11-29 by the producer, from the files in `team/`. Built from your notes after the M4 review and playtest
(G1 to G16, P1 to P6) on top of the pack you approved on 2026-11-25. Your words are the spec; where something differs
from the pack it is in section 5, with the words that caused it.
Game repo: `projects/huss-for-bosses`. Last commit `6b0e748` (M5 gate), local only, 8 ahead of GitHub. The place was
saved to Roblox at 11:48 on 2026-11-29.

**In one line:** everything you listed is built and the scripted checks pass (28 of 32 gate rows, 2 fail, 2 not run),
but in M5 nobody has yet seen a fight with the wind-up, 13 of the 14 tutorial steps, any screen after the fun pass, or
heard a sound. Real play found five bugs the checks had passed; they are fixed (section 3). Your playtest is the next
gate. **28 decisions wait on you (section 4), none blocks the build; five block publishing.**

---

## 1. Start here

### How to open it (5 minutes)
1. Studio is already open on the place (Huss for Bosses, place 139279056607944). Do not open a second Studio.
2. Your saved profile is intact (Power 636.7, $1,918, 1 boss). You already finished the tutorial as an existing player,
   so to see the tutorial you play a fresh profile that is never saved:
   - In Explorer click `Workspace`, then Properties, Attributes, **Add attribute** (the little plus). Add
     `HFB_SaveOff` (type **Boolean**, ticked) and `HFB_TutorialReset` (type **Boolean**, ticked). Spell them exactly.
   - Press **Play** (F5). You are a brand new player (Power 0, $0): the tutorial starts. Nothing you do is saved.
   - **Phone view:** Test tab, Device, 874 x 402 (then 640 x 300 for the small one).
   - If nothing seems to happen when you set a hook, switch Explorer to the **Server** view (the hooks are read there).
3. **When you stop playing, clear them:** delete `HFB_SaveOff` and `HFB_TutorialReset` (and any other `HFB_...`
   attribute you added) from Workspace **before you save the place**: attributes are saved with the place, and a
   leftover `HFB_SaveOff` would make your next normal play a fresh unsaved profile. Only `HussForBosses` should stay.
4. To check your real profile is still there: with no `HFB_` attribute set, press Play. Power 636.7, $1,918, one boss.
   **Do not use state hooks (`HFB_SetPower`, `HFB_SetCash`, `HFB_GrantBoss`) on this run:** they change your real saved
   profile. If your Power shows 0 and you did not set `HFB_SaveOff`, an `HFB_AgentGuard` attribute is on Workspace
   (a team check leaves one for 30 minutes): delete it and press Play again.
5. **How to use a hook:** add or edit the attribute with the exact name; the game reads it, acts, and (for most) clears
   it. All hooks with their values are in `team/test-hooks.md`. Types: number, string or Boolean as shown below.
6. You really own the Starter Pack, 2x Power, 2x Cash and Fast Carry on this account, so you play about twice as fast as
   a new player. Section "Run 2" below switches them off for one session.

### The 20-minute script (in this order; phone size 874 x 402 unless it says desktop)
Set `HFB_SaveOff` and `HFB_TutorialReset` first (above). Hooks are set in play unless it says "before Play".

| Min | Do | What you should see | Hook (shortcut) |
|---|---|---|---|
| 0-2 | **Tutorial, steps 1 to 8** (G15). Just follow it. Nobody has seen steps 2 to 14 by eye. | The screen goes darker with a clear hole round the target, a plate with one line and a progress bar, a spinning voxel arrow (G1) over the target. T1 "Walk to your punching bag". T2 tap Huss. T3 hold and let go on the yellow (a ghost fill shows where). T4 "Get 10 Power". T5 go to the Bag Brute (the zone 1 card must NOT pop up over the lesson). T6 the Brute winds up in **red**: let go or tap while it is red to counter. T7 it falls. T8 carry it home past the log | `HFB_TutorialStep` = a number 1 to 14 jumps to that step. A small Skip shows from step 5 (skipping forfeits the reward) |
| 2-4 | **Tutorial, steps 9 to 14.** | T9 place it on a spot ($25 welcome cash once). T10 walk over the cash. T11 upgrade the boss. T12 open Upgrades (this step used to stall every new player: check it completes when you open the screen and close it). T13 Pets and Rebirth are pointed out. T14 "Tutorial done": CLAIM gives $100 and 2x Power for 10 minutes, the Rewards screen opens with day 1 ready, then one green line "Next: get 25 Power, then beat a Chomp Frog!" | Scripted length 89 s; the design cap is 2:30. Note your real time |
| 4-5 | **HUD and the studs-vs-text fix** (P4). Look at every button word, number and title. | Studs all round, but a clean block behind each piece of text, no stud pattern under letters. Pets slot shows the pig, Rewards the gift, a red "!" on Upgrades when something is affordable | `HFB_SetCash` = 5000 (number) makes upgrades affordable |
| 5-7 | **Upgrades screen** (P5, G4). One place for everything you buy with cash. | Four coloured groups: PUNCH, MOVE, FIGHT, CASH; NOW -> NEXT numbers; one button pulsing at a time; a bag panel (press E at the bag) that shows the bag only and an UPGRADES button | `HFB_FunShow` = `upgrade` replays the buy moment, `open`, `press`, `burst` etc. (full list in `test-hooks.md`) |
| 7-11 | **A fight that fights back** (P3, G7, G8). Set Power, walk out of the gate into zone 1. A boss that you walk up to **stops and faces you** (it used to walk on and through you). Press FIGHT. The first slot is always an attack: the boss turns red and a ring closes on the Huss button: **let go or tap while it is red = COUNTER** (x1.5 damage, no heart lost). Let one strike land to see a heart break. Win, and it lifts onto your head. First three fights have a slightly slower wind-up. | Wind-up, COUNTER! stamp, heart loss, hearts, a clock bar under the boss's health (blue, orange at 10 s, red at 5 s, "TIME!" and a "Time's up" toast at 30 s). The Bag Brute fight has no clock | `HFB_SetPower` = 30 (Chomp Frog needs 25; Bag Brute 10). **Clock:** `HFB_FightTimeS` = 14 (number) then only tap: you should lose on time. Force a hard boss: `HFB_ForceRoam` = `z1_roam1=z2_t2` |
| 11-12 | **Carry home, place, collect.** Zone 1 has the rolling log. Leave the zone and see the zone card. | Boss on your head, slower walk; log warns; placing pays on the pad. Leaving zone 1 for the hub shows nothing; **walking in** through gate 2 shows the card (first time: name, Power needed, odds chips, the hazard; later visits: a 2 s banner). Gates have no sign boards and no floor arrows (G2, G5) | `HFB_ZoneCardShow` = `3` (string; add `:repeat` for the banner, `:rush`, `:titan`) shows zone 3's card anywhere. `HFB_ClockOffset` = 60 jumps the pad clock |
| 12-14 | **Zones 2 to 6 and their hazards** (G3, G7). Each zone is 200 long and 92 wide; one zone takes about 9 s at walk speed 24. Walk with a boss on your head to feel each hazard. Look at the walls, fill, landmarks and the hazard: 2 cactus, 3 anchor, 4 ice, 5 meteor, 6 lava. | Themed shoulders, two landmarks a zone, tall walls kept. Fewer bosses (about 3 live in a room); a captured rolling boss leaves and a new one appears about 6 s later | `HFB_SetZonesBeaten` = `1,2,3,4,5` (string). `HFB_GrantBoss` = `z3_t3` puts a zone 3 boss on your head (also `z2_t2`, `z4_t4`, `z5_t5`, `z6_t6`; add `,variant=titan` for a Titan) |
| 14-15 | **Titan and Rare Rush.** | Titan: a "coming" notice, banner, gold boss with arrival rings, a floor arrow to its zone, tap the small banner to hide the arrow. Rush: blue plate "RARE RUSH ZONE 1" and four rolling bosses. The first Rush of a server also starts by itself 5 minutes after you join | `HFB_SetPower` = 100, then `HFB_EventStart` = `titan,zone=2,creature=z2_t2,now=1`; or `rush,zone=1`. End: `HFB_EventStop` = `all` |
| 15-17 | **Rewards** (G10, G11, G12). Press the gift tile. | A 7-day strip (cash, 2x Power, cash, 2x Cash, cash, **day 7 an Epic boss + cash**), a raised "today" card with CLAIM, a chest; below, a group card and an invite card | **Daily:** `HFB_DailyDay` = 20786 is today (UTC day number); 20787 is tomorrow: claim, set the next number, claim again. `HFB_DailyReset` = true goes back to day 1. **Group:** `HFB_GroupMember` = true then CLAIM pays; = false shows "Roblox is still updating, try again". **Invite gift to a new friend:** set `HFB_ReferredBy` (number, any user id) **before Play** with the two attributes above |
| 17-18 | **Pets, Shop, Rebirth.** | Pets: a picture on every card, green OWNED / FOLLOWING tags, 4 "coming soon" cards. **Switch every pet off: none follow you** (P1; it used to bring all three back). Shop: gold banner. Rebirth: wells with no cut-off line, a clear RESETS / YOU KEEP list | Rebirth: `HFB_SetPower` = 10000000, then N. Pets: `HFB_PetForce` = `pet_power,pet_cash,pet_zoom,pet_brawler,pet_guard,pet_focus,pet_vault` |
| 18-19 | **Small phone (640 x 300).** Repeat HUD, Pets and Rewards. | No cut text, nothing overlapping the Huss button | |
| 19-20 | **Sound.** You have been hearing it since minute 0: this is the first time anyone has. | Huss, hit, counter, strike, heart, boss defeat, zone sting, pop-ups, a bed per zone. If a sound is silent, it may still be in review at Roblox: tell the team which | The picks pages: `assets-src/audio/m4/candidates/index.html` (84 slots) and `assets-src/audio/m5/candidates/index.html` (36 slots). Paste back the picks the page shows |

**Run 2: play as a non-payer (about 5 minutes).** Stop. Clear everything, then before Play set `HFB_SaveOff` (Boolean
true), `HFB_TutorialReset` (Boolean true) and `HFB_PassOwned` (String) to
`pass_starter_pack=off,pass_2x_power=off,pass_2x_cash=off,pass_fast_carry=off,pass_auto_punch=off,pass_perfect_auto_punch=off,pass_extra_spots=off`
Play. You should walk at 24 (not 30), have no pets following, see the Starter Pack offer after the tutorial, and the four
new pets as "coming soon". Watch what the team's friction review asks (`audits/m5-friction.md`): did you counter on the
first red wind-up; what you did first after the Rewards screen closed and how long until you knew what to do; whether
the first Chomp Frog fight after the tutorial was lost; whether minutes 10 to 20 (zone 3 and back) felt long.

Also worth a look if time: two players (Test tab, Clients and Servers, 2: player 2 sees your punches, pets, and the
boss you beat leave for them too); gamepad (Test tab, Controller Emulator).

### Pictures the team already took (all desktop-size; nothing else exists)
- `team/verification/m5-manager-playtest/`: your own screenshots, and `after-hud-badge-pets-icon.jpg`,
  `after-pets-screen.jpg` (HUD and Pets after your P4/P5/G9 fixes, before the fun pass).
- `team/verification/m5-w1-look/zone1-*.jpg`: zone 1 at the new size, before the fill and before the boss fixes.
- `team/verification/m5-w3-look/hub-filled.jpg`, `zone3-gate.jpg` (edit mode: the filled hub and zone 3), `tutorial-step1.jpg`
  (before the card fix); `m5-final-look/tutorial-step1-fixed.jpg` (step 1 as it is now).
- `assets-src/renders/m5_models_sheet.png` (Bag Brute and the voxel arrow), `assets-src/icons/_m5-icons-sheet.png`.
  Those are all the pictures there are.

---

## 2. Your notes, and what was built

**Checked how.** *Studio checks*: a script ran in Studio (counts are passes / fails). *Seen*: the orchestrator looked at
a real play session or edit view and the picture is in the folder named. *NOT SEEN*: nobody has looked or heard.

### Your general notes (G1 to G16)
| Note (your words) | What exists now | Checked how | Where to look |
|---|---|---|---|
| G1 "remodel the pointy arrow in voxel style" | One voxel mesh arrow (856 triangles, amber rim), bobs and spins 90 degrees a second; used by the tutorial and the event arrow | Studio: FirstSession 13/0, TutorialLive 288/0, EventGuide probe 8/0. Seen: the render sheet, and the arrow over the bag at tutorial step 1. NOT SEEN: spinning, or at other steps | `assets-src/renders/m5_models_sheet.png`, `m5-final-look/` |
| G2 "the arrows on runway don't look good ... no need for those" | Every floor arrow and chevron removed (27) from lane and hub track; the lane marks itself with kerbs and a coloured threshold at each gate | Studio: World 39/0. Seen: zone 1 (`zone1-a.jpg`) and zone 3 gate. The cactus track still has its own small chevron markers (decision 26) | `m5-w1-look/zone1-a.jpg`, `m5-w3-look/zone3-gate.jpg` |
| G3 "map looks a little too basic/blocky. will you fill it in" | Hub: gantry, ring, stalls, lamps, trees, benches, clouds, hills. Each zone: 27 prop slots on the shoulders, toppers and a third wall tone, two landmarks (windmill, pyramid, ship, snow fort, volcano, rocket plus a second behind the far wall), the Big Bag past zone 6 | Studio: World 39/0, WorldHub 13/0, no z-fighting. Seen: hub (edit mode) and zone 3 (edit mode), both PASS. NOT SEEN: zones 1, 2, 4, 5, 6 after the fill; the hub or any zone in play at phone size | `m5-w3-look/hub-filled.jpg`, `zone3-gate.jpg` |
| G4 "UIs need to be more fun" | A fun layer across the game: bigger counters, hop and pop motion, coloured Upgrades groups, tilted stickers, chest and stamp moments, a pulse arbiter so only one thing pulses | Studio: UiFun 114/0, UiKit 505/0, UiLook 376/0, TextFit 589/0. NOT SEEN: any screen after the fun pass, or any of the motion | none exists; this is your first look |
| G5 "gates ... labels on what region ... pop up on screen ... only on way in" | Gate sign boards gone (a crown on each tower, teeth and a keystone in the zone's theme). A zone card on the way in only: first time a 4 s card (zone, Power needed, rarity odds, hazard), later a 2 s banner | Studio: ScreensZoneCard 400/0, Zones/e 13/0. Seen: the gate without a board (zone 3, edit). NOT SEEN: the card in play | `m5-w3-look/zone3-gate.jpg` |
| G6 "m3/m4 builds took all night. expected?" | Answered in chat. For M5 the plan ran one gate per wave instead of every task waiting for Studio | n/a | `requirements/m5-plan.md` |
| G7 "zones longer and little wider ... just a few and if captured it respawns" | Zones 200 long, 92 wide (were 120 and 76). About 3 live bosses a zone (zone 1: 4 with the Bag Brute). A beaten rolling boss leaves for everyone and a new roll appears 6 s later; your own anchors reappear for you after 10 s | Studio: World 39/0, Roam a/b/c 30/12/34 /0, Zones a/c/e, ZoneWalk 8.5 to 8.9 s a zone (design 8.3), E2EM5 24/0. Seen: zone 1 at the new size reads well (`zone1-a.jpg`). NOT SEEN: a capture and respawn in play | `m5-w1-look/zone1-a.jpg` |
| G8 "a boss that looks like a punching bag" | The Bag Brute, a 37th creature: red bag with a cap, hook, angry face, blue gloves. Stands in zone 1, Power 10, is the tutorial's first fight | Studio: BagBoss 46/0, FightBackFx z1t0 142/0. Seen: the render only. NOT SEEN: in play, ever | `m5_models_sheet.png` |
| G9 "rebirth, shop, icons ... little exclamation mark" | A red "!" by rule: Upgrades when something is affordable (clears on open, lights again for something new), Rebirth when ready, Rewards when something is claimable, Pets for a new pet, Shop for spin tickets. None during the tutorial, never on Settings | Studio: ScreensW5 166/0, HudViews 287/0. Seen: the Upgrades "!" in play. NOT SEEN: the Rebirth, Rewards, Shop, Pets badges | `m5-manager-playtest/after-hud-badge-pets-icon.jpg` |
| G10 "lets add daily rewards" | A Rewards screen (gift tile) with a 7-day track: cash, 2x Power 15 min, cash, 2x Cash 15 min, cash, day 7 an Epic boss + cash. UTC midnight. A missed day pauses, no reset | Studio: Rewards a-e 36/16/30/18/12 /0, ScreensRewards 184/0. NOT SEEN: the screen, a real next-day claim | none yet |
| G11 "group join reward too" | Once per account: 15 min of income (at least $1,000) + 2x Power 30 min, through Roblox's own join prompt, checked on the server at the claim. **On in Studio, off on the live game** until you answer (decision 11) | Studio: Rewards b/c pass with a stand-in. The real prompt: published only | `requirements/m5-design.md` section 5.2 |
| G12 "invite a friend reward" | The friend gets $500 + 2x Power 15 min; you get 10 min of income (at least $1,000) + 2x Cash 15 min per new friend who places a first boss, 5 a day, once per friend | Studio: Rewards a-e. A real invite and the credit across servers: published only | `requirements/m5-design.md` section 5.3 |
| G13 "pets button needs icon and all pets need pictures" | Pets tile shows the outlined pig icon; every pet card shows its render | Studio: ScreensPets 415/0, ScreensW5 W2. Seen: the HUD icon and the Pets screen with pictures and clean text wells (before the fun pass). NOT SEEN: Pets after the fun pass (green OWNED/FOLLOWING) | `m5-manager-playtest/after-pets-screen.jpg` |
| G14 "roblox funnel events" | An onboarding funnel of 19 steps, 6 recurring funnels, 35 economy item names, 9 custom events through AnalyticsService; one send path with a rate limit | Studio: Analytics a/b 31/13, E2EG3 22/0 (every name once). The Roblox dashboard: needs a published game | `requirements/m5-design.md` section 9 |
| G15 "more in depth tutorial ... screen goes darker and arrow appears" | A 14-step tutorial, darkened with a clear hole, one line, ends with $100 + 2x Power 10 min and the Rewards screen | Studio: TutorialLive walk 288/0 at desktop, 874 x 402 and 640 x 300, skip 11/0, scripted 89 s. Seen: step 1 only. NOT SEEN: steps 2 to 14 | `m5-final-look/tutorial-step1-fixed.jpg` |
| G16 "yes upload all 29 icons and portraits and sounds" | 23 images and 97 sounds uploaded and wired (section 6). Not uploaded: the music (licence) and 109 extra sound takes (decision list, section 5) | Studio: assets scan 280/280 ids found. Heard: nothing | `verification/m5-uploads*.md` |

### Your playtest notes (P1 to P6)
| Note (your words) | What exists now | Checked how | Where to look |
|---|---|---|---|
| P1 "why does removing all pets equip all three" | Choosing none is a saved choice; zero followers stays zero. A pet bought later joins only if fewer than three follow | Studio: PlaytestBugs 27/0 on a real joined player, Pets a-d. NOT SEEN by eye | step 17-18 of the script |
| P2 "UI's above each boss seem to flash really fast" | Tags hold still: edge hysteresis, a minimum hold, no jumping by rank. Later: tag size capped at 16% of screen height, shrinks out over HUD buttons, rides on the boss (see section 3) | Studio: PlaytestBugs 27/0, W1Probe 15/0 (tag 0.6 to 0.97 studs off, 76 px max). Seen: the broken state (three captures); NOT SEEN after the fixes | `m5-w1-look/zone1-*.jpg` (before) |
| P3 "it doesn't seem to fight back ... maybe we change the mechanic" | Fights fight back: every fight opens with the boss winding up, you counter by letting go (or tapping) while it is red (x1.5), a strike you miss costs a heart, a 30 s clock per fight, a longer wind-up for your first three fights | Studio: FightBack a-e 16/14/24/18/18/18, FightClock 9/8/5/7/7/8, Fairness 9/0, E2EG5 13/0, SyncTest 60/30/15. NOT SEEN: a wind-up, a counter, the clock, by anyone | script steps 7-11 |
| P4 "stud textures in UI seem to overlap especially where there is the text" | Text sits in clean wells; one stud layer, not two; a solid patch behind every glyph on studded surfaces; nothing cut off | Studio: TextFit 589/0 at four sizes, UiLook 376/0. Seen: the Pets screen wells (before the glyph patches). NOT SEEN: the glyph patches, the Rebirth screen after the fix | `after-pets-screen.jpg`, `rebirth-screen.png` (your before) |
| P5 "make it more clear that the bag upgrades are different from upgrades tab" | One Upgrades screen holds everything bought with cash; the bag panel shows the bag only plus an UPGRADES button | Studio: ScreensUp 2301/0, ScreensA 2125/0. NOT SEEN after the fun pass | step 5-7 |
| P6 "auras don't follow the bosses" | Auras only follow drawn bosses; one aura per boss; placed the frame the boss moves | Studio: BossFx 105/0, PlaytestBugs 27/0 (the cause was auras on the invisible old pad bosses). NOT SEEN | `HFB_FxShow` = `z6_t6:aura` after `HFB_ForceRoam` = `z1_roam1=z6_t6` |

---

## 3. Honest status

### The gate (`verification/m5-gate-run.md`, run 2026-11-29 on a stand-in profile, 173 scripts compile)
**28 PASS, 2 FAIL, 2 NOT RUN of 32 rows.**
- FAIL **H26 assets**: the meshes and textures that live on your user account, not the group (decision 2).
- FAIL **H27 performance**: the hub's gate loads 6,142 parts against the 6,000 budget (142 over); the hub centre passes.
- NOT RUN **H31**: no `/audit` was run. **H32**: the last performance pass (PERF-2) is after this gate.
- Also not run: the Play-stop save check (it would touch your profile), the Fairness "share" reading (it asserts the
  attack resolves, not the percentage), the device pass and the Feel review (board tasks FR-2 and FE-1).
- The fight clock measured: a player who only taps at 4x the boss's strength **loses on time at 30.01 s with 0 hearts**; a
  perfect player at the same strength wins in 4 s. The exploit review found 0 must-fix and 4 should-fix: three fixed
  (forged lag counters, taps beating any boss, tutorial step 12 skippable), one is yours (decision 1).

### What nobody has seen or heard
Everything below passes its checks and has been looked at by no person:
- **Tutorial steps 2 to 14** (only step 1 has been looked at, and it was wrong twice before it was right).
- **A fight with the wind-up, the counter and the clock**, the Bag Brute or a Titan in play. In the first look three
  tries to start a fight failed (the bosses never stopped); that is fixed by script, not looked at since.
- **The zone card**, **Rewards**, **Upgrades, Pets, Shop, Rebirth after the fun pass**, the "!" badges other than Upgrades.
- **Studs against text at phone sizes** (874 x 402 and 640 x 300): scripted clean, not looked at.
- **Zones 1, 2, 4, 5, 6 after the fill**; **hazards 2, 4, 5, 6** (cactus, ice, meteor, lava); the hub in play at phone
  size. Zone 3 and the hub were seen in edit mode only.
- **Every sound** (97 uploaded this milestone): wired and measured, never heard. No phone or pad vibration felt.
- Tags and auras for 20 seconds in play after the fixes; the arrow's spin; the sway of hub cloth.
- A real phone: frame rate, memory, heat.

### Bugs the checks missed that real play found in M5, and what was done
Each was found when the orchestrator played a real session; every check had passed.
| Bug | Why the check missed it | Fix, and what stops a repeat |
|---|---|---|
| **Bosses were impossible to catch**: they never stopped, one walked through the avatar (3 tries, no fight) | The end-to-end check started fights directly | Bosses now notice a player in range and hold 4 s; paths avoid players. New probe walks a real avatar among real roamers |
| **Tags detached, huge, over the HUD**: a model and its tag were 77 studs apart at render | Checks read the position at Heartbeat (0.09 studs), the screen draws later | One position source; checks now sample at render. Tags are capped and shrink over buttons |
| **The tutorial never showed** in a real session | The overlay built fine in edit mode (6,058 passes) | The server's first message arrived before the client listened; the client now asks. The walk runs in a real play session with the real client |
| **A "GOT IT, Starter Pack OWNED" card sat over the tutorial** | It was sent for every owned pass on join | Only a purchase sends it; every screen that opens by itself waits behind the tutorial |
| **Every new player was stuck at tutorial step 12** | The check called the server's seam, not the real Upgrades screen, which never reported being opened | Fixed; found by the live walk at the gate |
| Smaller: the next-goal toast never showed (wrong config path); three fight-clock check rows silently never ran; the glyph patches were sized in the wrong units; a toast sat over the clock | | A check row that is skipped now fails. Each is a vault inbox note |

### Performance (Studio on the phone profile; a real phone is unverified)
| Line | Budget | Measured (gate, 300 s walk hub to zone 6 and back) |
|---|---|---|
| Triangles in view | 300k | max 105k |
| Draw calls | 150 | max 64 |
| Shadow draw calls | 120 | max 109 |
| Client script time per frame | 2 ms | max 1.07 ms |
| Loaded parts at one place | 6,000 | hub centre 5,851 PASS; **hub gate 6,142 FAIL** (streaming radius 448); zone 6 about 4,000 |
| Place total parts | 11,000 | 8,641 |
| Memory | flat | flat |
| Server per tick | | 0.07 to 0.08 ms per system |
Walking into any gate the next zone is already whole (no pop-in). Whether a phone streams out at 448: unverified.

### Known gaps
- **30 of 36 creatures are still stand-ins** (the same-zone modelled boss at the right size). 7 are modelled: the six
  and the Bag Brute. They wait for your yes on the six (decision 20).
- **Group reward is off on the live game** until you answer (decision 11).
- **Tier C sounds not uploaded**: 109 extra takes of sounds that are already in; pitch variation stands in (you said
  "upload everything", this is a deviation: section 5). **No music** (licence).
- **Hub gate is 142 parts over budget**; PERF-2 will fix it.
- **No `/audit` run**; the device pass and the Feel review were not run.
- **Look review's seven LATER items** (not done): hazard 3's chain is one solid bar, a name-board post fills the right
  of the first frame, the glove statue reads as a block, the `mult` icon, the `group` icon's round faces, the empty
  Rebirth bar, the pets 640 x 300 check.
- **Studio-only and not for publishing:** the boss review line (7 bosses incl. the Brute) and its 78 parts.
- Studio finding to know: meshes importer puts new meshes on your user account (decision 2).

---

## 4. Decisions waiting on you (28)

Every one has the team's default in the game. Say "change N" or give your answer. Nothing waits on you to keep building.
All are also in `manager-todo.md`.

### (a) Blocks publishing (5)
| # | Decision | Default in place | If you say otherwise |
|---|---|---|---|
| 1 | **Take the five retired steal items off sale.** Passes Long Lock 2100348165, Quick Hands 2101224215, Iron Grip 2101823523; products Instant Shield 3736424920, Shield Breaker 3736425030. Steps in `manager-todo.md` 2a. The exploit review keeps this open: a buyer pays and gets nothing | Still on sale | "reuse": three of the pass ids become three new pets |
| 2 | **Mesh ownership.** The Studio importer puts meshes on your user account (ixClassic 28683760), not the group, even with the group chosen: the 58 from M4 plus the Bag Brute (6) and the arrow (1), about 65 ids. They load and work. Re-importing does not change it | Left as is (works) | Say "group-owned" and the team looks for another upload route (a Creator Hub upload by hand per mesh) |
| 3 | **Pet pass prices and four new passes** (Q12): Muscle Mole 349, Penny Pig 349, Rocket Duck 199, Brawl Badger 299, Heart Hedgehog 249, Zen Panda 199, Vault Hamster 149 | The three old pets keep their live prices; the four new ones are "coming soon" | "pet prices ok" or your prices; the main session creates the four passes |
| 4 | **Higgsfield music in a shipped game** | No music plays | "ok" and the two tracks go up; or a Creator Store track |
| 5 | **Referral Rewards banner** (Creator Hub, Engagement) after the game has been live one day. Text is ready in `manager-todo.md` (Q-M5-R1). Only if you keep the invite reward | Not set up | Yours to set up once live |

### (b) Design (20)
| # | Decision | Default | If you say otherwise |
|---|---|---|---|
| 6 | **Pace target** (Q-M5-9): the economy is tuned to the M4 build you played, not the brief's slower table. An efficient player places zones 2 to 6 at about 2, 8, 20, 36 and 58 minutes. Done by raising boss income in zones 2 to 6 by 1.25x to 1.8x | M4 pace | "brief pace": zone 4 at 30 minutes, zone 6 at 2 hours |
| 7 | **Fight style** (Q-M5-1): counter by letting go or tapping while the boss is red. Other option: "dodge" (let go and nothing happens) | Counter | "dodge" |
| 8 | **The 30 s fight clock.** Added after the exploit review found tapping alone beat any boss given minutes | 30 s, none in the tutorial | A different number (`HFB_FightTimeS` shows what it feels like) or none |
| 9 | **Taps never cost a heart.** A strike that lands costs one heart in every band; a tap in the red counters | As written | A tap heart again from Hard bosses up |
| 10 | **First Rare Rush 5 minutes after the first player joins** (Q-M5-10), so a first session sees one | 5 min | Back to about 20 min |
| 11 | **Group reward** (Q-M5-R1, Q-M5-5): Roblox's pages neither allow nor forbid rewarding a group join. Built, on in Studio, **off on Live**. For one-tap joining the group should be set to "Anyone can join" (yours: group settings) | Off live; once-only | "group reward on" (one setting); "also +10% cash while in the group" |
| 12 | **Invite reward values** (Q-M5-6): friend $500 + 2x Power 15 min; you 10 min of income (min $1,000) + 2x Cash 15 min, 5 friends a day | As written | Other values |
| 13 | **Daily track** (Q-M5-3, Q-M5-4): 7 days; midnight UTC for everyone; a missed day pauses the track | As written | "reset" on a miss; 24 h after your last claim |
| 14 | **Tutorial length and skip**: 14 steps, 89 s scripted (design 1:40, cap 2:30); Skip from step 5 forfeits the $100 reward | As built | Shorter or longer; skip earlier |
| 15 | **Zone size** (Q-M5-2): 200 long, 92 wide | As built | A number |
| 16 | **Three bosses per zone at a time**, a captured one returns in 6 s | 3 (zone 1: 4) | "4 each" if it feels empty |
| 17 | **Hit stop, defeat slow-mo, camera pull** are on, past the style guide's "never" list (Q-FEEL1, unanswered since M3) | On | Say which feels wrong; one line each |
| 18 | **Stalls in the lobby** (Q17): built as **decoration only** (4 stalls with awnings, no function) when you asked for the hub to be filled in | Decor | A working shop door, or remove them |
| 19 | **Neon trimmed to 40 parts a zone** (zones 5 and 6 had 68 and 53 after the fill) for phones. Zone 5 should still read as fiery: not seen | 40 | Raise the cap; costs phone speed |
| 20 | **The six bosses: yes or no**, so the other 30 get modelled (Q8). You have seen them and not objected, which is not a yes | The 30 stay stand-ins | A yes starts designs, models and signatures in a later milestone |
| 21 | **Bag Brute name and rarity** (Q-M5-7): "Bag Brute", Starter rarity, never rolled, always in zone 1 | As built | A name |
| 22 | **Shop "!"** (Q-M5-8): only for unused spin tickets or newly on-sale items, never to push an offer | As built | |
| 23 | **Commits** : one local commit per milestone so far (six in M5, nothing pushed) | Per milestone, no push | "commit per wave"; "push" |
| 24 | **Cross-server Titan Hour and callouts** (M5-F10-4) | After M5 | Now |
| 25 | **Boss review line** (the six side by side): remove now or at M6 | M6 | Now |

### (c) Small (3)
| # | Decision | Default |
|---|---|---|
| 26 | **The cactus track's small chevron markers** (zone 2 hazard): kept from the old build; you asked for no runway arrows | Kept; "remove" and they go |
| 27 | **The loose `Workspace.Part`** (4 x 1 x 2 at 495, 0.5, 409): yours? | Left in place; "delete" removes it |
| 28 | **Stray folders:** `C:\assets-src` is **not empty any more**: it holds `renders\` with pet portrait PNGs (an early task wrote to the wrong path; the game repo has the real copies); `C:\team\verification\` also exists. A safety check blocks the team deleting either | Harmless; delete both in File Explorer |

The older defaults from `review-m2-m4.md` section 4 (items 6 to 9, 11 to 17 and 21: rebirth resets cash upgrades,
Titan numbers, speed pet 1.25x, no tier 4 aura, no egg, release-huss rules, cash pace, quiet wells, the listening picks)
are unchanged and still standing.

---

## 5. What changed from the approved pack in M5 (each: your words, then what)

| Change | Your words |
|---|---|
| Fights fight back: a wind-up you counter; replaces the pack's "no telegraph, no slam"; the one-huss heart and the silent stall heart are gone | P3 "doesn't fight back ... maybe we change the mechanic" |
| A 30 s fight clock; a slower wind-up for your first three fights | P3 (clock: the exploit review's finding; ramp: the friction review) |
| Zones 200 x 92, gates every 200 studs, 3 live bosses, captured ones respawn | G7 |
| The Bag Brute, a 37th creature, the tutorial's boss; first Power goal 25 to 10 | G8 |
| No floor arrows, no gate sign boards; tower crowns and teeth instead | G2, G5 |
| A zone card on the way in only | G5 |
| Two landmarks a zone (guide: one), 27 prop slots, a third wall tone, hub scenery (guide: "nothing stands in the yard"), flat plates 0.2 thick (guide: whole studs) | G3 "fill it in" |
| A voxel mesh arrow that spins (was a cube and a block shaft) | G1 |
| A fun layer: counters one step bigger (38/24/44 against 32/18/36), numbers 34 and 26 (guide max 22), stickers tilted up to 8 degrees, wind-up warning in the brutal red not Huss red, one pulse at a time, "!" badges that hop, the rebirth star in the celebration card, no glow | G4 "UIs need to be more fun" |
| Text on clean wells, one stud layer, a solid patch behind glyphs (reverses M3's "quiet stud tile on every well") | P4 |
| One Upgrades screen; the BAG tile is replaced by the Rewards tile | P5 |
| "!" badges from one rule table | G9 |
| Daily rewards, group reward, invite reward; timed boosts (new provider) | G10, G11, G12 |
| A 14-step tutorial replaces the arrow-only first-session guide | G15 |
| An onboarding funnel of 19 steps (brief: 12), 35 item names, 9 custom events | G14 |
| Pets none is a saved choice | P1 |
| Pets tile uses an outlined pig icon, 40 px icons | G13 |
| The part budget is no longer 6,000 in total: 6,000 loaded at one place, 11,000 in the place, plus triangle, draw-call and shadow limits; streaming radius 448, zone regions load by part | G3, G7 (bigger zones, filled in) |
| Pace tuned to the M4 build; zone 2 to 6 boss income up 1.25x to 1.8x | G7 (longer zones, not a slower game) |
| **Not your words:** Neon trimmed to 40; the first Rare Rush at 5 min; group reward off on Live; the 30 s clock | team calls, in section 4 |
| **Deviation:** tier C sounds (109 extra takes) not uploaded; music not uploaded | G16 "upload everything": pitch variation covers the takes, the music waits for the licence |

---

## 6. What it cost

- **Higgsfield:** 4.0 credits in M5 (nine icons in two sheets, 2.0 each). Total in the build 14.72. **Balance 20.24**
  (computed from the last report, not re-read). No 3D or sound credits in M5.
- **Uploads (group 432262304):** 23 images (13 icons and pet portraits, then 10: the nine M5 icons and the Bag Brute
  portrait) and 97 sounds (29 + 20 + 48). **Audio quota left 1,894 of 2,000** (until 12/12/2026). Imported: the Bag Brute
  (6 meshes) and the voxel arrow (1) in Studio. Moderation of everything is "listed", not confirmed.
- **Commits (game repo, in order, local, 8 ahead of GitHub):** `8591829` M5 start (your playtest fixes, uploads wired),
  `2239be9` wave 0, `a54f586` wave 1 (fight-back, zones), `ede6ebf` wave 2 (rewards, tutorial, Bag Brute), `651f35c`
  wave 3 (fill, fun passes, analytics, 97 sounds), `6b0e748` waves 4 and 5 (reviews, 30 s clock, UI fixes, gate).
  The `ro-team` repo has uncommitted vault notes and the build scripts' lessons.
- **Saves to Roblox (M5):** 2026-11-28 17:46 and 23:49; 2026-11-29 04:31, 07:59 and 11:48.
- Subagent models: opus on the fight rules, rewards, tutorial server, exploit review, the gates and the economy; fable on
  the world-fill and fun-UI specs and the look review; sonnet on builds, UI and sound wiring.

## 7. What's next if you approve

1. Your playtest, then your answers to section 4. Each answer is a number or a one-line config; the fixes from your
   playtest go first.
2. **PERF-2:** bring the hub gate under 6,000 loaded parts (levers: a smaller streaming radius, trim the hub's own
   4,199 parts; the review line's 78 go at M6).
3. **`/audit`** (fable), the **device pass** (4 sizes, touch, gamepad, keyboard) and the **Feel review** (listen list).
4. After your yes on the six: **the 30 bosses** (designs, models, signatures, renders).
5. The look review's seven LATER fixes; decision 2 (ownership), 1 (steal items), 3 (pet passes), 4 (music), so the
   game can be published.
6. **Two-device tests and the published-only checklist** (real Robux, badges, the group prompt, a real invite and
   referral, the analytics dashboard, a phone's FPS and heat).
7. **M6 release prep:** remove the review line, game page and icon from real screenshots, the playtest script, release
   notes; optionally cross-server Titan Hour.
