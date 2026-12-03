# Huss for Bosses, M7.5 (Zone 7 "Dino Studs"): ready for your look

Built 2026-12-02 to 2026-12-03 from the plan `requirements/m7.5-plan.md` and your words in `decisions.md`.
Everything new is behind three switches, all off for players on Live: `ZONE7`, `RED_PANDA`, `BAG7`.
Three of your extra asks (Power on the board, stud notices, first rebirth 2M) are NOT behind a switch and ship with your next publish (section 1).
Nothing is published. Nothing is pushed. The place is saved to Roblox (last save 2026-12-03 00:35, with all switches off).

## 1. What was built

### The plan's rows
| Plan row | Result |
|---|---|
| Zone 7: gate, room, Big Stomp throat, two landmarks, lane end moved 200 studs | Built to your approved `board_plan.png`. Looked at on screen: gate, room, top-down all pass. Left/right is mirrored against the picture (section 4) |
| Ten creatures, six tiers (tiers 1 to 4 have two) | Built as drawn, imported, rigged, moves for each. Rex has red gloves and falls apart into a pile of bricks on defeat. Seen in the room on screen: pass |
| Red panda "Rascal Ringtail" | Built as the weekly special. Its job: the runner. Every 45 s it fetches your fullest cash pad, only while you are online |
| Zone 7 tables (power, income, odds, creature mix) | In Config, rows total 100, 1.3 million test rolls match. Income is the corrected row (call M75-2) |
| Big Stomp (the hazard) | Built. Shadow grows first, then the foot. A carrier can always be hit (call M75-HZ-5) |
| The Stampede (carry mechanic) | Built (you never said "no Stampede"). Three small raptors run with you, you carry faster, one hit scatters them, "PACK LOST" shows |
| Bag 7, Strength 31 to 35 | Built, "Fossil Bag" (7A, PROVISIONAL, call M75-1). 23 parts, crown on top. Seen beside bag 6 on screen: pass |
| UI lines | Zone strip and chip, "ZONE 7 READY", Rebirth line, panda's panel lines, NEXT WEEK card shows the panda, "STAMPEDE!" and "PACK LOST" plates |
| Sounds | 15 new sound keys wired, all 37 files uploaded to the group and loading. Not heard by anyone yet |
| Quality passes | Function, Friction and Look done. Feel is scripted and checked but nobody has seen or heard it. Your playtest is pass 5 |

### Your extra asks
- **The boss lab and its hub pad.** Built. A yellow BOSS LAB pad in the hub at (219.9, 0.35, 168). Step on it and you land in a lab
  high above the map with all 50 bosses (six zones, zone 7's ten, Champ Roo, the giant, the panda) cycling through every move,
  each with a name plate and a "now playing" plate. Pads there: BACK TO THE HUB, TO ZONE 7, TO THE SPECIALS. It is Studio only:
  a live server deletes it by itself. It is NOT in the saved place (removed before the save, rebuilt after). See section 7.
  Note: the pad is about 14 studs from the spawn, the nearest flat clear spot, not the exact middle.
- **Power on the board.** Built. Each plot's board shows its owner's name and Power (red fist icon, short numbers like 12.7K).
  Not behind a switch: ships with your next publish.
- **Stud backgrounds on the white notices.** Built. Underdog and every notice of that kind are now a blue stud plate with white
  words (Titan notices orange). Not behind a switch. One difference from your words: the text sits straight on the studs, like every other
  screen, not in a clean well (call M75-IMP-1). The Underdog wording also changed slightly: "UNDERDOG! {player} beat {creature}, {x}x stronger!".
- **First rebirth back to 2,000,000.** Built. Rebirths 2 to 10 unchanged (20M, 100M, 350M ...); the table already rises each step.
  Server refuses 1,999,999 and accepts exactly 2M. First rebirth takes about 41 min instead of about 35 min on paper. Not behind a switch.
  Players between 1M and 2M who have not rebirthed lose the ready badge until 2M. After the publish: Shut Down All Servers.
- **Glove shopkeeper note.** Written down only, not built. Gloves are sold in M9 (you guessed 8), so the note sits at the top of
  `requirements/m9-plan.md`, with a pointer in `m8-plan.md` (and a spot left for him if the bigger base moves the hub's middle).

Also done on the way: the zone 7 skull badge icon (Higgsfield, 0.5 credits), a fix so a place saved with a switch's world showing
cannot leak it to Live, a fix so hazards line up with their shadows right after joining, special-sale confirm on carried specials.

## 2. How to look at it in Studio

The open place has `ZONE7`, `RED_PANDA` and `BAG7` ON (Studio default) and the lab BUILT, left on for your review.
- Look around without playing: Zone 7 starts where lane 6 ends (Z 1436). In edit mode, walk the camera there. The gate is 36 wide.
- To see the lab: press Play and walk onto the yellow BOSS LAB pad near the hub spawn.
- Press Play for the playtest (the test hooks below put you where you need to be).
- Device emulator: try the phone size (874 x 402 and 640 x 300), then desktop.

Test hooks (set as Workspace attributes in the Explorer or the command bar; clear them after):
- `HFB_SetZonesBeaten` = `1,2,3,4,5,6` (opens the way), `HFB_SetPower` = `100000000`, `HFB_SetCash` = a big number.
- `HFB_ForceRoam` = `z7_roam1=z7_t6` (puts Rumble Rex out; `z7_t1b` etc. for the second creatures).
- `HFB_GrantBoss` = `z7_t3` (a zone 7 boss lands on your head, as if beaten).
- `HFB_StompForce` = `hit` or `clear` (every stomp hits, or never). `HFB_PandaEvery` = `5` (panda runs every 5 s).

### 15-minute playtest script (desktop first, then repeat bits on the phone emulator)
ANSWERED 2026-12-03 (keep). 1. **Walk in (2 min).** Hub, then the lane to its end. Does gate 7 read as a way forward? "NEW ZONE!" and the odds panel
   show once. Look at the room: skull cliff, ribcage, tar walls, ferns. Do ten creatures look different at a glance?
ANSWERED 2026-12-03 (keep). 2. **Fight (3 min).** Set Power 100M, force `z7_t1` and fight it. Then a bigger one (`z7_t4`). Watch the personal moves.
   Is the "VERY HARD" word clear when you are weaker? Try Munch Fern (chomp), Club Tail (spin), Sail Back (flashes before attack).
ANSWERED 2026-12-03 (approved (Event created 2026-12-03)). 3. **Big Stomp (2 min).** Walk through the throat at the start of zone 7. Does the shadow teach itself before the foot lands?
   Is there always a way through? Try `HFB_StompForce = hit` once to see a hit drop the boss.
ANSWERED 2026-12-03 ("idk what this is": the default stands, runner (explained in manager-todo)). 4. **Stampede carry (3 min).** Win a zone 7 fight and carry the boss home. Raptors should run with you and you go faster.
   Take one hit on purpose: raptors scatter, "PACK LOST" shows, the DROP card mentions the pack. Then a clean run home.
ANSWERED 2026-12-03 ("stampede is cool" and: maximum speed in zone 7 until back through gate 7 (TEAM CALL REL75-STAMP-1, a reading)). 5. **Rumble Rex (1 min).** Beat it. Does it fall apart into a neat pile with one glove waving?
ANSWERED 2026-12-03 (default (7A Fossil Bag; also "bag 7a")). 6. **The panda (2 min).** `HFB_GrantBoss` = `sp_scrap,to=1` (or wait for week 2 of the rotation), set `HFB_PandaEvery` = 5. It should rear up
   (Big Scary), then dash to your fullest pad, slap it, bring the cash. Check cash moved. Leave the lab; check it stops when offline.
ANSWERED 2026-12-03 (yes). 7. **Bag 7 (1 min).** Set Power high enough for Strength 31 and punch: bag 7 should read taller than 6 with amber cubes and a crown.
ANSWERED 2026-12-03 (keep). 8. **The lab (1 min).** Hub pad, look at the 50 bosses, pads to zone 7 and back. Anything floating or clipping?

## 3. What only you can judge

- **Fun and pacing.** Is zone 7 worth walking to? Is a 2.5x Power gap fair, and is the zone 7 income right (Q-M75-GD-1)?
  Does the first rebirth at 2M feel right? Is the Stampede worth the risk of a hit?
- **Sound.** None of the 15 new keys have been heard by a person. Pick from `assets-src/audio/m75/candidates/index.html`
  (15 slots, A is in the game now). Known by-ear doubt: the Stampede loop's seam. Is the stomp warning clear? Rex's fall-apart?
- **Motion and feel.** Stampede raptors, scatter, stomp shake and dust, the panda's dash and slap, Rex's collapse, creature
  moves. Checked by scripts only, never watched.
- **Looks.** Do the shoulder ferns read as ferns or as zone 3's palms? Skull badge on the zone strip. Swoop Ptero blue against a pale lane and sky.
  Do Neon parts (Sail Back, Spike Stego, Tower Neck, Rex) glow amber, not white? Is the panda's teal aura (same as Champ Roo) right?
- **Phone feel.** The first sight of each zone 7 creature may hitch on a real phone (section 6).

## 4. Questions waiting: ALL ANSWERED 2026-12-03 (the manager's words are in `decisions.md`, "the manager's answers after the M7.5 playtest"; the release plan is `requirements/release-m75.md`)

1. **Zone 7 left/right.** In the game the skull cliff is on your LEFT and the ribcage on your RIGHT looking in from gate 7; the
   mockup picture drew them the other way. The build follows the top-down plan and the side rule of zones 1 to 6. Capture:
   `verification/m75-looks/z7_gate_view.jpg`. **Default: keep.** Say "mirror zone 7" to swap (a rebuild of the room).
2. **Q-M75-GD-1, late rebirths 3.5 to 8% sooner with zone 7.** **Default: keep zone 7 income.** Say "halve zone 7" for income 100K to 6M.
3. **Rush Weekend Event card.** You picked option A ("RUSH WEEKEND", subtitle "RARE RUSHES ALL WEEKEND") on a placeholder picture.
   The Event is created only after you see the cover on the real capture. Status: READY FOR YOUR LOOK. Real capture taken 2026-12-03 02:22 (Zone 5 Rare Rush: Void Mantis, Magma Hydra, Molten Gorilla and a lava lizard, HUD off). Cover: `assets-src/page/export/event-rush-weekend-a-1920x1080.png` (option A), file `assets-src/page/event-rush-weekend.figcraft`. Two things to know: (1) the capture is 1008 x 567 enlarged to 1920 x 1080, so it is a little soft up close; a Higgsfield 2k pass would sharpen it (about 1.75 credits, balance is 0.49). (2) I could not open it in the FigCraft app for you: the app-access request got no answer overnight. Say "approved" (or what to change) and I create the Event; say "open it" and I open the file in FigCraft first.
   Honest only if you publish before Saturday 2026-12-05 00:00 UTC (the weekend's Rare Rush needs the `CALENDAR` switch Live).
4. **Q-M7-GD-4, the panda's job.** **Default: runner.** Say "trainer" for the other role.
5. **The Stampede.** **Default: built.** Say "no Stampede" to drop it.
6. **Bag 7's look.** **Default: 7A Fossil Bag.** Say 7B or 7C to change. Board: `requirements/m7-look/bags/board_bag7.png`.
7. **The panda's aura.** Uses Champ Roo's teal and red instead of Rare blue. **Default: yes.**
8. **Zone 7 badge (skull).** Uploaded (image 80733652129325). **Default: keep.**
ANSWERED 2026-12-03 ("you prepare the details, and show me in figcraft" (task REL75-EVT)). 9. **Zone 7 Event card** (name "ZONE 7 IS OPEN", your date). Yours, or say yes and the team prepares it. Needs the game public.
ANSWERED 2026-12-03 (default (A everywhere; also "audio and sound good")). 10. **Sound picks** for the 15 new slots (above). Default: A everywhere.
ANSWERED 2026-12-03 ("you can use the unlimited models for now so we don't use credits": no top-up). 11. **Higgsfield top-up.** Balance 0.49. A medium icon costs 1.25, so any new picture needs a top-up from you.
ANSWERED 2026-12-03 (default). 12. **The Lucky Spin** does not gain zone 7 (policy). **Default: stands.**
ANSWERED 2026-12-03 ("sounds good" / "all questions there good": defaults stand; giant Grumble Hill, teaser, Dino Studs, rarity A+B in base (M8) settled; matched in decisions.md). 13. Smaller, open since M7 and not M7.5's: large cash pack size, desktop right-column order, giants per day. See `manager-todo.md`.

## 5. Team calls made for M7.5 (newest groups last; say "change N" for any)

Numbers follow `decisions.md`. The plan file numbers M75-5 to M75-8 differently; this list uses `decisions.md`.
- **M75-1** Bag 7 is 7A Fossil Bag, PROVISIONAL. Change = one Dressing row and one tier rebuilt.
- **M75-2** Zone 7 income is 200K to 12M (the corrected row), not the spec's 400K to 24M. One table.
- **M75-3** Carry checks and the hazard tolerance are proven at 80 studs a second (the speed clamp), not 37.5.
- **M75-4** Panda stays the runner and the Stampede is built (both your open defaults). Reversible.
- **M75-5** "Ten creatures on the review line" becomes "each roams and fights once by hook" (the review line was removed in M7).
- **M75-6** The old cut order's first step (six creatures, not ten) is dropped; you approved all eleven. Cut order is Stampede, then the date.
- **M75-7** Models per task: sonnet for well-specified work, opus for authority and cold reads. Orchestrator may override.
- **M75-8** The pacing (ready for Saturday 12 Dec) is a proposal; Event card, date, flips and publishing are yours.
- **M75-9** The second full regression is its own task after the gate, run by a different agent.
- **M75-MOD-1** The eleven creatures use their own 512 atlas texture (the giant's atlas is untouched).
- **M75-SM-1** Zone 7 keeps the lane music; its change is its own ambience bed and the gate sound. **SM-2** creature sounds follow the scheme, plus one rattle for Spike Stego.
  **SM-3** `thud_bag7` rendered. **SM-4** the Stampede loop is a short loop, seam unverified by ear.
- **M75-ECON-1** Zone name "Dino Studs", hazard "Big Stomp", bag "Fossil Bag"; first-time lines reuse existing keys.
  **ECON-2** The odds panel shows a two-creature tier as one row (the tier's share).
- **M75-CT-1..10** Contract: one zone switch (`Zones.count`), zone 7 rows merged at load, the Big Bag moves by a shift directive (not rebuilt),
  stomp prints at three fixed spots, the Stampede is in-session state with two Player attributes, the runner signals its dash by an attribute,
  the three switches have gate rows (still off), tag readers ignore stored pieces, `specialPriceZone` and cap default to the zone count.
- **M75-Z-1..7** Roll draws only when a tier has two creatures (six-zone stream unchanged), stand-in rows before the import, six-zone checks
  prove the switch-off, price clamp, accept rebase, lighting fallback, roam areas count only inside Workspace.
- **M75-HZ-1..5** Stomp foot motion numbers (look only), placing ends the pack at the stack's last take, a stale "pack lost" clears at the next carry,
  stomp hit rule shrinks with speed (superseded), **HZ-5 hit tolerance capped at 3 so a Stampede carrier can still be stomped** (security L2). Reversible.
- **M75-WORLD-1..7** No track frame in the throat (the pads mark it), zone 6's end wall comes out whole and its two ends are put back, new end wall, Hero A does not collide,
  ground outside walls is the zones' dirt, recipes live in `BuildZone7.lua`, stomp shadow and feet built full size and non-colliding.
- **M75-RB-1** Rebirths 2 to 10 stay as they are; only the first changed to 2M.
- **M75-IMP-1..3** Notices use words on studs (not a clean well); the Power on the board reads the existing `Stat_power`; Titan notices orange, others blue.
- **M75-UI-1..5** Rebirth line, stampede plates, odds panel stays tiers (pair text), panda's panel lines, and two small fixes outside the UI files (zone 7 "b" creatures drew a blank portrait; the bag panel said TIER 6 / 7 with bag 7 off).
- **M75-P-1..5** Runner waits for the "While you were away" summary, a fully empty interval is used up, `EnteredZone7` first-time analytics the timer is per player and restarts on re-place or rejoin, never faster (others in `decisions.md`).
- **M75-BAG7S-1** A bag's Tier records the look actually shown. **M75-BAG7B-1** bag 7 stays 23 parts (confirmed by PERF-1).
- **M75-MOVES-1/2** Zone 7 geometry in its own file; Club Tail spin ends at 360; panda moves are extras played by a new controller.
- **M75-CLK-1** The client clock offset comes from the server (fixes hazards drawn late after joining; unflagged, rides the next publish).
- **M75-MERGE-1..3** Old checks rebased to what W2 changed (same intent), audio checks use a zero-id fixture, runners keep their own flag hooks.
- **M75-FR-1..5, FFX-1/2** Zone chip shows REBIRTH once past 1.5x the requirement; zone 6 keeps its goal for 2M to 2.5M; panda drawn at 6 studs;
  stomp cap stays (pack still worth it on paper); tier 5 and 6 auras fall back to the tier's own. Rebirth line only after zone 6 beaten; DROP card names the pack.
- **M75-MV-1** Zone 7 walk cycles: feet planted properly; Swoop Ptero walks on hind legs only.
- **M75-LK-1** Panda shares Champ Roo's aura; bag 7's 23 parts endorsed; palms/ferns are the existing kit; left/right kept; skull badge made; BossCard stud tile is a later list.
- **M75-PERF-1/2** Bag 7 stays 23 parts; the ten templates stay Persistent (phone memory on the two-device list).

## 6. Known gaps and UNVERIFIED

**Not looked at on screen (scripts pass, nobody has watched):**
board Power on a plot; zone 7 screens at 874x402 and 640x300; Stampede and Stomp in motion; the panda's dash and slap; Neon up close
(amber, not white); the lab in play; gamepad through Studio's controller emulator; phone emulator sizes; the "ZONE 7 READY" chip;
the rebirth screens at 1.5M and 2M; the DROP card in a Stampede; the zone 7 badge on the strip. Full list: `verification/m75-merge.md`,
`verification/m75-friction-fix.md`, `audits/m75-look.md`, `verification/m75-looks/README.md` (7 looks passed).

**Still FAIL / open checks (known, not new bugs):** Stampede a2/a7 measured-speed rows (server speeds are exact; the walk measure flakes);
ScreensFight F11 and UiFun A6/A8 (older, not from M7.5). `MovesM6Real` was not run at merge but was run by the friction fix (180/0).

**Security read (`audits/m75-security.md`): 0 critical, 0 high.** The medium (flag world could ship if a place was saved with it showing) and
the lows (Stampede start by fight zone, stomp tolerance cap, carried special sale confirm) are fixed. Read from code; nothing exploited live.
Published-only checks, for the two-device list:
1. Live phone: the lane's end wall is whole, no gate 7, no zone 7 room or creature (the switches are off).
2. Live server console: no `Stampede`, `StampedeLostAt`, `PandaRun` on a carrying player; `FlagWorld` holds only `ZONE7_TEASE` and `HUSS_METER`.
3. Live: Strength 31+ shows bag tier 6, not 7.
4. Live, two devices: each board shows its own owner's Power, updates when they punch.
5. Live, phone, slow connection: hazards line up with shadows from the first second.
6. Live: rebirth refused at 1.9M, allowed at 2M. 7. Live: selling a carried and a placed Champ Roo both need the hold.
8. After zone 7's release: a fast carrier can still be stomped; PACK LOST shows to the other device.

**Performance (`audits/m75-performance.md`): every budget passes** (8,953 parts of 11,000; 93k triangles in view of 300k; draw calls max 99 of 150;
bag 7 worst case 184 bag parts; client script about 2 ms, pack adds about 0.4 ms). Frame times are void (Studio window unfocused).
- **Finding 1, HIGH for phones: first sight of each zone 7 creature stalls 150 to 400 ms on desktop (a phone may freeze 0.5 to 2 s).**
  Fix is being made now. Result: FIXED and measured (`verification/m75-gate.md`). Longest single stall 511 ms -> 1.6 ms (zone 6 Kraken) and 207 ms -> 6.3 ms (zone 7 room). The trade: a creature seen for the first time can appear up to about 1 second late instead of freezing the game. Not yet looked at on screen or on a phone.
- Phone checks owed: frame time on first sight, memory ZONE7 on vs off, frame time in the room with the pack, pop-in at gate 7, an Xbox walk,
  audio timing of the five early-loaded sounds.
- Other lows: the hub gate shows +11.5k triangles with ZONE7 on (still far under budget).

**Gate regression (`verification/m75-gate.md`):** PASS. About 45 edit-mode checks and 32 play sessions; the flags-off proof passes (FlagsOffM7 23/0, red panda off 9/0); the six-zone sets pass. The Stampede speed check that flaked is fixed (the check, not the game). Still failing, all older than M7.5: ScreensFight F11, UiFun A6 and A8. Not run: MovesM6Real batches A and B. Your Studio profile was not touched (same timestamp before and after).
The second full regression (M75-REG2, flags forced on and then off) is planned after the gate and not run yet.

**Other gaps:** no real panda placed and carried in a performance session; three-player and eight-board costs are estimates.
No `BossFx` aura row for tier 5/6 beyond the tier fallback; BossCard still lacks a stud tile (later list). Boss Book, rarity on pads,
fusion, stars: M8, not here.

## 7. Before publishing (your steps, in order)

1. **Flags stay `Live = false`** for `ZONE7`, `RED_PANDA`, `BAG7` until you say "turn on Zone 7" (or name one). The flag check refuses otherwise.
2. **Remove the lab** (it must never be in a place you publish): edit mode, `require(game.ServerStorage.DevSync:Clone()).run("RemoveReviewLine.lua")`.
3. **Switch ZONE7 off in edit mode, or reopen the place.** The lab and zone 7 are left ON in the open place for your morning review, at your
   request, after the last flag-off save. A save made while zone 7 is shown is not safe.
4. **Run `studio/checks/PreSaveFlagWorld.lua`.** It must print SAFE TO SAVE. It reads DO NOT SAVE while zone 7 is shown.
5. Remove photo helpers if any are left (`RemovePhotoMode.lua`) and clear any `HFB_*` attributes on Workspace (only `HussForBosses` should remain).
6. Save to Roblox, then **Publish** (yours, always).
7. **Migrate to latest update**, then **Shut Down All Servers** so the 2M first rebirth applies and old servers go.
8. Then, in order: the Event card (needs the game public), say "turn on Zone 7", the two-device checklist (`two-device-checklist.md`).
   Rush Weekend: publish before Sat 2026-12-05 00:00 UTC for its card to be true.

What ships with the plain publish even with the three switches off: first rebirth at 2M, Power on boards, stud notices, the clock fix,
UNDERDOG wording, the carried-special sale confirm. Everything else of M7.5 is hidden until you flip.

## 8. What it cost

- **Higgsfield:** 0.5 credits (the zone 7 badge). Balance **0.49**. Needs a top-up before more art (a medium icon is 1.25).
  The creature models came from headless Blender, not Higgsfield.
- **Audio upload quota:** 1,841 of 2,000 uploads remaining (37 used; all group-owned, licence ticked on your standing yes).
- **Assets uploaded:** 37 sounds (ids in `verification/m75-audio-uploads.md`), 11 creature models (15 FBX files, 78 meshes, one texture
  108460924455373, ids in `verification/m75-model-import.md` and `assets.md`), the zone 7 badge image **80733652129325**.
- **Usage limit** was hit once overnight; the build resumed from `build-state.md`.
- **Incident:** during wave 1 an agent's play session saved your Studio test profile (Studio test data only). Rules since: one agent in play at a time,
  a profile backup before each play batch; your record's time stamp was unchanged by every later session.

## 9. Which repo holds what

- **Game repo** (`projects/huss-for-bosses`): all code (`src/`), build and check scripts (`studio/`), the team files (`team/`), the 15 creature FBX
  files, sounds sources, the zone 7 badge file. Local commits only at wave ends (latest `0ab13ba` plus later work); **nothing pushed**.
- **Team repo** (`ro-team`): vault inbox notes written during the build (lessons on checks, flag worlds, clamps, locks). Not committed.
- **Roblox:** the place is saved (00:35, all switches off, lab removed). Not published. The lab and zone 7 pieces in the open place
  are unsaved review additions; the 15 creature models, zone 7 world and bag 7 template are in the saved place held in `ServerStorage` (not shown to players).
- Read first: this file, then `manager-todo.md` (block "M7.5"), `audits/m75-look.md`, `verification/m75-looks/`.
