# Huss for Bosses: waiting on the manager

The one place things wait for you. The build keeps going around every item. Short lines, exact steps.
Groups: do first, set up, look at or listen to, questions, confirm, done. Updated at the M2 close (2026-11-26).

## Yours for the Friday release (producer, 2026-12-03; plan `requirements/release-m75.md`)
In this order. The team does the rest and tells you when each is ready.
1. DONE 2026-12-03: you chose Friday 2026-12-04, publish at 9:00 AM Pacific, the Event alongside the Rush Weekend.
2. DONE 2026-12-03: you picked card option A. The Event **ZONE 7 IS OPEN** is created and Public: https://www.roblox.com/events/4379532023616897807, Fri 4 Dec 9:00 AM to Fri 11 Dec 9:00 AM Pacific. Subtitle shortened to "Dino Studs: 10 new bosses" (Roblox allows 25 characters). **It starts at 9:00 AM whether or not the game is published: publish at 9:00, or tell the team to move the start.**
3. DONE 2026-12-03 07:10: **saved and ready.** The place is saved to Roblox, the release checks passed, the commit is made. Please do not save the place yourself again before publishing.
4. **Check the device settings, once, before you publish:** Creator Hub > Audience > Advanced settings > Device type reads Desktop, Mobile, Tablet and Console ON, VR OFF.
5. **Publish** (Studio: File > Publish to Roblox; yours always).
6. **Restart the servers:** Creator Hub > the experience > Servers, "Shut Down All Servers" (or "Migrate to latest update"). Needed so the first rebirth at 2,000,000 and the new switches apply; an old server lets a player rebirth at 1M.
7. **Tell the team "published"**: it then reads back the live version, runs the two-device checks it can, and updates five store descriptions on the Creator Dashboard (the four cash packs to 22 minutes / 90 minutes / 6 hours / 18 hours, the Starter Pack to $100,000 cash), which you approved on 2026-12-03. (The Event is already created.)
8. **Two-device check** (`two-device-checklist.md`, with the real phone and a controller if you have one): the team gives you the short list when you say published.

### Still open (not answered by the 2026-12-03 message)
- CLOSED 2026-12-03: the Starter Pack Ram. You said you sold it; nothing is done. M7 part one (Boss Hours) is confirmed published.
- The three smaller ones the build-state list calls open since M7 (large cash pack size, desktop right-column order, giants per day) have no written question in this file; your "all questions there good" is read as the defaults standing: cash pack as the brief, right column as built, six Boss Hours a day with no cap.
- Before any publish: `RemoveReviewLine.lua` (lab) and `RemovePhotoMode.lua`, clear `HFB_*` attributes. The team did the lab removal and the test-power helper removal on 2026-12-03; it re-checks before saving.

### What "the red panda's job" meant (your item 4, "idk what this is")
- The **runner** (what is built): the red panda Rascal Ringtail lives on your base, and every 45 seconds, while you are online, it runs to your fullest cash pad, slaps it and brings the cash home. It saves you a walk round your pads.
- The **trainer** (the other option, not built): it would sit on your punching bag and add one extra huss to every tenth Perfect in a row. Your "idk" keeps the runner.

## Answered 2026-12-03 (the manager's words, `decisions.md` "the manager's answers after the M7.5 playtest")
Every question below is closed; the old lines further down stay for the record and are marked.
| Question (where) | The manager said | Result |
|---|---|---|
| Handoff 1, zone 7 left/right | "keep" | kept as built |
| Handoff 2 / Q-M75-GD-1, zone 7 income; and item 13 "its ok if zone 7 ups rebirths a little" | "keep" | income 200K to 12M stays |
| Handoff 3, Rush Weekend card | "approved" | created 2026-12-03 |
| Handoff 4 / Q-M7-GD-4, the panda's job | "idk what this is" | the default: runner (explained above) |
| Handoff 5, the Stampede | "stampede is cool. maybe it should allow for faster move speed even till maximum, at least until the user passes back through the first gate and then it goes to what it was before." | kept; max speed in zone 7 until back through gate 7 (TEAM CALL REL75-STAMP-1: the manager may correct the reading) |
| Handoff 6, bag 7 look | "default"; "bag 7a" | 7A Fossil Bag |
| Handoff 7, panda aura | "yes" | teal and red |
| Handoff 8, zone 7 badge | "keep"; "badge looks good" | the skull badge |
| Handoff 9, Zone 7 Event card | "you prepare the details, and show me in figcraft"; "yes prepare the roblox event card" | team prepares; you approve in FigCraft (step 2 above) |
| Handoff 10, sound picks | "default"; "audio and sound good" | A on every slot (M7 and M7.5 pages) |
| Handoff 11, Higgsfield top-up | "you can use the unlimited models for now so we don't use credits" | no top-up; unlimited models only |
| Handoff 12, Lucky Spin | "default" | stands |
| M7 looks: the giant | "i like grumble hill" | A, Grumble Hill; Thunder Hippo and Castle Clobber for other zones later (an idea, not scheduled) |
| M7 looks: the teaser | "the teaser, default" | this framing |
| M7 looks: zone 7 theme | "dino studs default"; "i like the dino theme of zone 7" | A Dino Studs |
| M7 looks: bosses in a base show rarity | "yes default for boss in base" | A + B together; it is M8 (not in this release) |
| M7 looks: new creature, creature lines, panda name, Rex's gloves, zone plan and views | "all questions there good"; "zone 7 looks good" | all defaults stand |
| M7 sound, M7.5 sound | "audio and sound good" | A on every slot |
| New idea (not a question) | "gate zones by rebirths ... a special side zone that requires 5 rebirths or something" | roadmap ideas list, not scheduled |

## M7 looks (art-director, 2026-12-02): Look at, nothing waits on them (the build uses each default, PROVISIONAL)
### Look at
- **ANSWERED 2026-12-03 ("i like grumble hill"; others for future zones) The giant:** `requirements/m7-giant-look.md`, board `requirements/m7-look/giant/board_giant_looks.png`. Pick A Grumble Hill, B Thunder Hippo or C Castle Clobber, and the name. **Default: A, Grumble Hill.**
- **ANSWERED 2026-12-03 ("the teaser, default") The teaser** (hub wall and zone 1 gate, giant blacked out, two lit eyes, "???"): draft `requirements/m7-look/giant/teaser_hub_gate.png`; the real one is re-shot in Studio with the picked model. **Default: this framing.**
- **ANSWERED 2026-12-03 ("dino studs default") Zone 7 theme:** `requirements/m7-zone7-themes.md`, board `requirements/m7-look/zone7/board_zone7_themes.png`. Note: C Neon Grid breaks the style guide's "no dark zone" rule. **Default: A, Dino Studs.**
- **ANSWERED 2026-12-03 ("bag 7a") Bag 7 (Strength 31-35):** `requirements/m7-bag7-look.md`, board `requirements/m7-look/bags/board_bag7.png`. **Default: 7A Fossil Bag** (follows the Zone 7 theme).
- **ANSWERED 2026-12-03 ("yes default for boss in base"; M8) Bosses in a base show rarity:** `requirements/m7-base-rarity.md`, board `requirements/m7-look/rarity/board_base_rarity.png`, on the real base `requirements/m7-look/rarity/rarity_A_on_capture.png`. A tier plate, B tier spot rim, C tier plinth. **Default: A + B together.**
- **ANSWERED 2026-12-03 ("all questions there good") New creature (P2-ART2, not a mantis):** `requirements/m7-zone7-themes.md` (last section), board `requirements/m7-look/creature/board_new_creature.png`. **Default: Munch Fern takes a Zone 7 slot.**
- **ANSWERED 2026-12-03 ("all questions there good"; also approved 2026-12-02) Zone 7 creatures and zone mockups (P2-ART, your "figcraft mocks of all the new creatures and the new zone"), drawn for theme A Dino Studs:** open `requirements/m7-look/zone7/m7-zone7.figcraft` in FigCraft (pages Overview, Creatures, Zone 7), or the PNGs `requirements/m7-look/creatures/board_overview.png`, `board_<id>.png` and `requirements/m7-look/zone7/board_plan.png`, `board_view_gate.png`, `board_view_laneend.png`. Notes: `requirements/m7-zone7-creatures.md`. Reply line by line (OK, or swap + what you want):
  - Theme: **A Dino Studs** (default) / B Candy Tiles / C Neon Grid. The sheets re-dress for B or C; body types, tiers and moves stay.
  - Red panda's name: **Rascal Ringtail** (default) / Scrappy Red / Maple Mitts. Its mitts are taped cream, not red (Champ Roo and Brawl Badger already wear red).
  - `z7_t1` Nip Raptor (Common, anchor): OK / swap
  - `z7_t1b` Munch Fern (Common): OK / swap back to Crack Hatchling (the egg). **Default: Munch Fern takes this slot.**
  - `z7_t2` Bonk Dome (Uncommon): OK / swap
  - `z7_t2b` Swoop Ptero (Uncommon): OK / swap
  - `z7_t3` Club Tail (Rare): OK / swap
  - `z7_t3b` Sail Back (Rare): OK / swap
  - `z7_t4` Triple Horn (Epic): OK / swap
  - `z7_t4b` Spike Stego (Epic): OK / swap
  - `z7_t5` Tower Neck (Legendary): OK / swap
  - `z7_t6` Rumble Rex (Mythic): OK / swap. Its gloves are red like Champ Roo's: OK / another colour
  - `sp_scrap` Rascal Ringtail (the red panda): OK / swap
  - The zone plan and the two views (lane end cracking open, view from the gate): OK / change what
  Until you answer, the modeler-3d builds from these (PROVISIONAL).

## M7.5 look (art-director, 2026-12-03): look at, nothing waits on them (the build keeps each default); detail `audits/m75-look.md`
- **ANSWERED 2026-12-03 ("keep") Zone 7 left and right.** In the game, looking in from gate 7, the skull cliff is on your LEFT and the ribcage on your RIGHT; the mockup picture `requirements/m7-look/zone7/board_view_gate.png` drew them the other way. The build follows the top-down plan and the six zones' side rule (zone 7 sits opposite zone 6, as each pair before it). Capture: `verification/m75-looks/z7_gate_view.jpg`. **Default: keep as built** (recommended; mirroring means rebuilding the room). Say "mirror zone 7" to swap.
- **ANSWERED 2026-12-03 ("keep") Zone 7 badge (the skull):** `assets-src/icons/zone7.png`, beside the six others in `assets-src/icons/m75/zone7_beside_zones1-6.png` (made in Higgsfield from the set and the built skull cliff, 0.5 credits; balance now 0.49). **Default: this one**, uploaded by the main session.
- **ANSWERED 2026-12-03 ("yes") The red panda's aura** uses the SPECIAL colours (teal with red), the same as Champ Roo's, instead of Rare blue. **Default: yes.**
- **ANSWERED 2026-12-03 ("you can use the unlimited models for now so we don't use credits") Higgsfield balance is 0.49 credits:** a medium-quality icon costs 1.25, so the next generated icon or picture needs a top-up (yours).

## M7 sound (audio-specialist, 2026-12-02): Listen to, nothing waits on it (the build uses each default, PROVISIONAL)
### Listen to
- **ANSWERED 2026-12-03 ("audio and sound good": A everywhere) The giant, meter and callout sounds:** open `assets-src/audio/m7/candidates/index.html` in a browser (14 slots, A is the default on each). Answer with one letter per slot. Questions on the page; three more: is the giant's landing (`giant_arrive`) too loud against everything else; does the slam on top of your own weight-4 hit read as one blow or two; is a person's yawn (yawn A) right for a toy giant (B is only air). Sound map: `requirements/m7-sound-map.md`.
- **Until you pick:** the build plays already-uploaded sounds at other speeds for these moments (listed in the sound map), so the giant's arrival, footsteps, topple, the Boss Hour start, the meter, UNDERDOG!, ZONE READY and the win all make a sound now. The climb and the yawn are silent until the renders are uploaded (`assets-src/audio/m7/upload-list.md`: 17 files, group-owned, the main session uploads).

## M7.5 sound (audio-specialist, 2026-12-02): Listen to, nothing waits on it (the build uses each default, PROVISIONAL)
- **ANSWERED 2026-12-03 ("default"; "audio and sound good": A everywhere) Zone 7, the stomp, the stampede, Rumble Rex, the red panda and bag 7:** open `assets-src/audio/m75/candidates/index.html` (15 slots, A is the default on each). Answer with one letter per slot. Spec `requirements/m75-sound-map.md`.

## M7 numbers and the carry stack (game-designer, 2026-12-02): questions, nothing waits on them
Paper only; detail in `requirements/m7-numbers.md` (section 4 has the runs) and `requirements/m7-carry-stack.md`. The build uses each default.
- **Q-M7-GD-1, the giant fights your slower economy. Please answer before Saturday 14:00 UTC.** As you accepted it, the giant earns like an
  Epic of your best zone and levels up like Champ Roo. In the paper model a new player wins it in their first hour, levels it to 7, and it
  makes 30 to 90% of their income for the next hour and a half. Result: during the event a free player reaches $1.4B at about 60 minutes
  (with your slowdown 74, before it 63) and $10B at 99 (before the slowdown 115). It stays after the event for everyone who won it.
  Options, each one setting: **(a) as accepted** (default); (b) no level-ups, the stars are its only growth: $1.4B at 63 min; (c) earns
  like a Rare, no level-ups: 66 min; (d) a Rare that levels: about 62 min. Reply with a letter.
- **Q-M7-GD-2, the Huss Meter is set a little slower than offered.** Offered: 150 releases per player, 2x Power for 5 minutes. Built:
  twice the target and 3 minutes, because at the offered numbers the meter alone gave back half of the slowdown you asked for (more 2x
  Power than all the free gifts together). **Default: the slower numbers.** Reply "meter as offered" to go back (one value each).
- **Q-M7-GD-3, carry more than one boss: the two open points.** (1) How the 2nd and 3rd boss are picked up. **Default: win another fight
  while carrying; the boss goes on top if there is room** (at the limit the fight is refused as today). (2) Where players learn it.
  **Default: the Rebirth screen says "Carry 2 bosses at once" / "Carry 3"**, the FIGHT button stays lit while there is room, and the first
  stacked win shows "2 ON YOUR HEAD!" once. Also decided by the team (say if you disagree): one grab picks the whole dropped pile back up;
  losing a fight does not drop the stack; leaving the game while carrying loses the won bosses, as it does with one today.
- **ANSWERED 2026-12-03 ("idk what this is": the default, runner, stands; explained at the top) Q-M7-GD-4, the red panda (part two) and the Auto Collect pass.** The red panda's job was planned as "runs to your fullest cash pad every
  45 s", chosen because nothing in the shop sold collecting. The Auto Collect pass (R$ 99) now does: every pad, every 10 s. **Default: keep
  the runner** (a small free taste of what the pass does; for a pass owner it just earns). Reply "trainer" for the other role (it sits on
  your bag and adds one extra huss to every tenth Perfect in a row).

## M7.5 economy (game-designer, 2026-12-02): one question, nothing waits on it
Paper only; detail in `requirements/m7.5-economy.md` (section 3.3). The build uses the default.
- **ANSWERED 2026-12-03 ("keep"; "its ok if zone 7 ups rebirths a little") Q-M75-GD-1, Zone 7 speeds up late rebirths a little.** In the first 2.5 hours Zone 7 changes nothing (cash milestones and rebirths
  1 to 4 within 3%). Later, a plot of zone 7 bosses earns 3 to 4 times a zone 6 plot, so rebirths 5, 6 and 7 come 3.5%, 6% and 8% sooner,
  and the two longest upgrade tracks are finished one or two rebirths earlier. That gives back about a third of your slowdown on late
  rebirths. **Default: keep Zone 7's income as set** (a new zone is meant to feel faster). Reply "halve zone 7" to set its income to
  100K .. 6M a second: then rebirths 5 to 7 come 1.5 to 4% sooner. One Config row either way.
- Also checked, nothing to decide: the red panda does not replace the Auto Collect pass (it collects one pad every 45 s; an active
  player still walks most of their pads), and the Stampede gives free players Rocket Duck's speed only on zone 7 carries until the
  first hit (Q-M7-GD-4 and "no Stampede" keep their defaults).

## M7 contract (tech-lead, 2026-12-02): one question, nothing waits on it
- **Q-M7-CT-1, Champ Roo's level cap.** The M7 spec proposes caps by highest zone beaten of 3, 6, 9, 12, 15, 18, then 20 for zone 7
  (today: 3, 6, 10, 13, 16, 20). That lowers zones 3 to 6 by one or two levels, and until Zone 7 is out (part two, 9 to 12 Dec) the
  top a zone-6 player can reach is level 18, not 20. No player can own a Champ Roo before about 6 December, so if this goes in the
  first publish after Wednesday nobody ever sees a cap go down. **Default: the spec's table, shipped in the next publish.** Reply
  "keep the old caps" to leave today's table (then zone 7 adds nothing to specials). (`requirements/m7-contract.md` section 9)

## Answered 2026-11-30, release: nothing to decide
- Update 1 (M7 to M9 and the Huss Boxing Ring) goes live **in parts**; not everything is an event. The "How it is released" column in `requirements/roadmap/roadmap.md` is the team's proposal: change any row by saying so.
- **You publish; the team saves the place and prepares the build** and tells you when it is ready (flags right, checks passed, committed locally). Bug fixes can go out at any time the same way.
- Still yours: the Event cards (only for the event parts), Roblox's own steps, and the ads note below.

## Roadmap questions 1-6 (producer, 2026-11-30): nothing waits on them, the build uses each default
The plans are `requirements/m7-plan.md`, `m8-plan.md`, `m9-plan.md`. Reply with the number and your answer only where you want something other than the default.
1. **Zone 7's theme.** Three options (`roadmap/m7-spec.md` 3.1): A Dino Studs (a lost valley behind the wall), B Candy Tiles, C Neon Grid. Default: **A**.
2. **The red panda's name.** Rascal Ringtail, Scrappy Red or Maple Mitts ("Panda" is avoided: the pet Zen Panda exists). Default: **Rascal Ringtail**.
3. **The red panda's job.** The designer's proposal: **the runner** (earns like a Rare, fetches your fullest cash pad every 45 s while you are online). Other option: **the trainer** (an extra huss on every tenth Perfect in a row) if you would sooner keep collecting fully manual. You asked only for a red panda. Default: **runner**.
4. **The pet tile on a loss.** A small tile in the loss toast offering Heart Hedgehog (with the free upgrade listed first, rarely, only when two more hearts would plausibly have won). It is the one place that could feel like pressure. Default: **keep it, with the caps**. Say "strike the loss tile" to keep only the "your pads were full" tile.
5. **The Stampede in Zone 7.** Carrying a boss out of zone 7 with a pack of raptors at x1.25 speed until the first hazard hits (the walk home is about 80 s otherwise). It gives, for zone 7 only, a part of what Rocket Duck sells. Default: **build it** (it is the first thing cut if part two runs short). Say "no Stampede" to drop it.
6. **Champ Roo's level cap with Zone 7.** Zone 7 opens levels 19 and 20 for every special (`{ 3, 6, 9, 12, 15, 18, 20 }`), shipped in part one so no cap ever goes down. Default: **yes**. Say "keep the cap" to leave zone 7 out of it.

Note: the mantis question (old Q7) is closed: "not a mantis". Smaller defaults the build uses (change any): the giant's look is the art-director's first of three (you pick later); Titan Hours at 01:00, 11:00 and 19:00 UTC; no koala (the red panda is the weekly special); the two extra prompts (Brawl Badger, Rocket Duck) are not built; the Lucky Spin does not gain zone 7; the first event item in M9 is earned, not sold; the boss rush has one board.

### Before M7 part two and M8 can start (yours)
- [ ] Pick the Zone 7 theme and the red panda's name (questions 1 and 2), and the new creature idea once the art-director shows it (question 7). Part two's models start on the default if you have not answered by Tuesday.
- [x] Boss Book draft: **answered 2026-11-30, approved as drafted** (see "Answered 2026-11-30").
- [x] Example bases: **answered 2026-11-30, example B chosen** (M8b). Still yours: remove `Workspace.BaseExamples` before publishing (`studio/RemoveBaseExamples.lua`).
- [ ] **The Roblox Event cards need your yes (or you create them):** part one's card (text and image in `requirements/release-page-text.md` section 5; needs the game public first; created before Saturday 14:00 UTC) and part two's short card ("THE WALL CRACKS: ZONE 7"), created in the launch hour of part one.
- [ ] **A Higgsfield top-up.** All 10.24 credits are planned for release art (`requirements/release-art.md`). The Book icon and the M7 teaser image need more; each cost is stated before it is spent.
- [ ] After each publish: "migrate to latest update" in Creator Hub, so old servers do not show a temporary profile to a player with a newer save.
- [x] Season pass (#20): **answered 2026-11-30, approved as shape B** (M10).

## Answered 2026-11-30 (the manager's words; the plans are updated)
| Question | The manager's answer, verbatim | Where it landed |
|---|---|---|
| The Boss Book draft: HUD (Q1), rewards (Q2), Zone 7 and growth (Q3) | "boss book mockups look good! bosses should only be added into it when placed inside the base. "captured"" / "1. yea move it" / "2. yea - we can give both of those." / "3. book should grow as we add creatures." | `requirements/boss-book/README.md` ("Approved 2026-11-30"), `m8-plan.md`, `m7-plan.md` |
| Season pass (#20): yes, no or later; may a final reward return; is an earner fine | "for season pass. lets do what you recommend and try shape b. maybe we have a few paid options along the way. yes season final rewards never come back unless we have a sale in shop. yea season creature is fine." | `m10-plan.md` |
| Example bases (#21): which one, and the feature | "for layout - I like the expanded one. seems like we will have to expand the lobby, but ti should be fine. expanded base should be bought by large sum of cash. like very large requiring at least 1--2 rebirths. it's locked until rebirth 1. and then can be bought with cash. OR WITH ROBUX immediately in shop." | `m8-plan.md` (M8b) |
| Glove ideas (#19), gloves in passes, the group reward | "glove skins all sound good to me! we can give them in passes too in free pass maybe the very first one should be a free glove. like the shape b let's have a free glove? idk. maybe make the join the group reward a free glove instead of the cash as well." | `m9-plan.md`, `m10-plan.md` |
| A new creature idea | "new creature idea: praying mantis." then "oh okay if we have a mantis let's think of something else. not a mantis." | `m7-plan.md` (P2-ART2); no mantis |
| Every price | "use the suggested range for everything. it's kids, they don't want to spend crazy amounts of robux, but I don't want it to feel 'free' if you know what I mean." | "Prices" below |
| Release order | "I would like to get some of these features though in before release. so I think i'll try to get through m7 at a minimum. ..." | `release-readiness.md` (not decided by the team) |

- [ ] **Leaderboards (2026-12-01): check the three definitions** (`decisions.md` LB-1..3, LB-S-1): time = active play this UTC week (AFK stops it), power = the week's peak Power, cash = cash earned this week (Robux cash never counts; cash from bosses bought in a spin or pack does count, as income). Say if bought bosses' cash should be left out too.

## Still open (nothing blocks the build; each has a default)
1-6. Zone 7's theme, the red panda's name, the red panda's job, the pet tile after a lost fight, the Stampede, Champ Roo's cap with Zone 7: as listed under "Roadmap questions 1-6" above.
7. **The new creature idea (no mantis).** The art-director proposes one idea, not a mantis and not close to any of the 38 existing creatures (M7 part two, P2-ART2). Pick one, or ask for more. Default: the art-director's first takes a Zone 7 slot.
8. **Release timing and save v6.** Save version 6 is in progress (uncommitted in the game repo). Publish after it lands, or ship it with M7 part one. Default: v6 lands first (half a day), then publish.
9. **Two-part M7 or all on Saturday.** Default: two parts (part one Sat 5 Dec, part two Wed 9 Dec, latest Sat 12 Dec); the cut order is in `m7-plan.md`.
10. **The release order itself** (publish today with M7 as the first update, or hold for M7): `release-readiness.md`. The team does not decide it.
11. **Prices:** the table below. Say "change N" for any.
12. **The expanded base's Robux route:** "immediately in shop" is read as available **at once, even before rebirth 1** (the cash route needs rebirth 1). Default: yes. Also: the expansion is **kept through rebirth** (default yes).
13. **Season readings:** "a few paid options" = the gold row of up to five cosmetics; the season creature is on the **free** track's last stamp; season-only items are the creature, the free glove and the gold row's cosmetics (cash and boosts repeat). Defaults as stated; say what to change.
14. **The group glove:** a 16th glove drawn for it (placeholder "Crew Mitts"), or one of the 15. Default: a 16th. The group reward stays OFF on Live until M9's glove exists (the old "switch the group reward on Live" step: wait for M9).

## Prices (the manager: "use the suggested range for everything ... kids ... not crazy ... not free")
Provisional defaults the build uses. A figure inside a range the docs give is chosen at the lower-middle of it ("kids, not crazy, not free"). Robux prices are set on the Creator Dashboard; the team may create the approved products at these figures (the dashboard step is the orchestrator's, one line to confirm before the first change), unless the manager changes a figure.
| # | Item | Range and source | Figure used |
|---|---|---|---|
| P1 | Season 1 gold row (one cosmetic per stamp, up to five) | R$99 to R$149 (`season-pass-brainstorm.md`) | **R$129** |
| P2 | A past season's gold row in a stated shop sale | No number given ("a higher fixed price", brainstorm risk table). **No documented range** | R$179 (producer's proposal) |
| P3 | A past season creature in a stated shop sale | No range. The game's pets run R$149 to R$349 (`Names.lua` prices) | R$299 (producer's proposal) |
| P4 | Expanded base, Robux route (new pass) | No range in the designer's documents. For scale: Extra Spots (+2) is R$249 | R$599 (producer's proposal; the range it comes from is R$499 to R$799) |
| P5 | A single paid glove (Gold Bricks) or effect (Gold Coins), if the manager wants them in M9 | No range in the documents | R$99 each (producer's proposal) |
| - | The expanded base's cash price | Not Robux: the game-designer sizes it so it takes at least 1 to 2 rebirths of income (M8b) | The designer's number, on the economy sheet |
Only P1 sits in a range the documents give. P2 to P5 have none: they are the producer's proposals, read as covered by "use the suggested range for everything" only if the manager agrees. They are **not** created on the dashboard before the orchestrator confirms. Existing prices (Rocket Duck 149 against the 199 recommendation, the pets, Auto Punch) are unchanged.

## Ads (the manager's plan, 2026-11-30)
The manager: "I'm thinking 16/day budget. maybe $10 on engagement $5 on plays. run it for 3-4 days. watch our event funnels and traffic and what players do, what happens, catch any bugs etc. and make improvements from there." (The split as written adds to 15, not 16: say if one of the numbers is meant to change.)
- **Read before the campaign:** the vault's ad notes (`vault/roblox-docs/discovery-thumbnails-referrals-ads.md`, `vault/patterns/soft-launch-then-grow-ads-never-rescue.md`, `vault/patterns/ad-creatives-compare-different-concepts-judge-by-who-stays.md`) and Roblox's advertising standards page, which **refused automated access and is unread**: the manager reads it, or the orchestrator reads it through Chrome, before any creative goes live. Creatives and targeting are the manager's; the spend is the manager's.
- **What the funnels give (names from `Config/Analytics.lua`):** onboarding steps `Joined`, `OnBagPad`, `FirstHuss`, `FirstGoodRelease`, `ReachedFirstBossPower`, `EnteredZone1`, `FirstFightStarted`, `FirstCounter`, `FirstBossBeaten`, `CarriedHome`, `FirstBossPlaced`, `FirstCashCollected`, `FirstBossUpgraded`, `OpenedUpgrades`, `TutorialComplete`, `FirstDailyClaimed`, `FirstTrackUpgradeBought`, `Zone2BossPlaced`, `Zone3BossPlaced`. Recurring funnels: Trip (`LeftBase`, `EnteredZone`, `FightStarted`, `FightWon`, `PastHazard`, `BossPlaced`), Shop (`Opened`, `ItemViewed`, `PromptShown`, `Purchased`, split by source tile, offer or pointOfNeed), Upgrade, Rewards, Group, Invite, Rebirth. Custom events: `FightEnd`, `BossCaptured`, `HazardHit`, `EventJoined` (titan, rush), `TutorialSkipped`, `DailyClaimed`, `ReturnedNextDay`, `SessionEnd`, `ReferralCredited`. They show in Creator Hub analytics; Roblox's dashboard benchmarks need about 100 daily users (`vault/playbooks/producer.md`), so with a small budget lean on watching what players do. The M7 event funnels (Boss Hour joins, wins) are not in this list yet: they are added with M7.
- **After 3 to 4 days:** `/retro` with the numbers (one guess per change).

### After publishing, before ads: check the analytics arrive (scripter-funnel, 2026-11-30; `verification/release-analytics.md`)
Studio never sends analytics, so only the published game can show them.
1. Publish, then play 10 minutes on a fresh account (the tutorial to the claim, open the Shop, tap a cash pack and cancel, leave).
2. Next day (the docs: charts take up to 24 h): Creator Hub > Creations > Huss for Bosses > Analytics. **Funnels**: the onboarding
   tab shows your test player from Joined onward; the 7 other funnels are tabs. **Explore**: SessionStart, FightEnd, ShopPrompt,
   FirstTime, SessionEnd. **Economy**: Cash sources and sinks. Two-device checklist row 38b has the full list.
3. If nothing shows after 24 h, tell the main session before the ads start: the ad test would be blind.
4. Reading the onboarding funnel: TutorialComplete also counts players who skipped the tutorial and went on (Roblox marks earlier
   steps complete); subtract the custom event TutorialSkipped. Which pass or product sold: ShopPurchase (field item).
   Five custom events are new today: FirstTime, ShopPrompt, ShopPurchase, SessionStart, ServerIssue (any saveFailed or tempProfile row
   is a bug; tell the team).

### Ad campaign 1: BLOCKED: manager (live-ops, 2026-11-30; the plan is `requirements/ad-campaign-1.md`)
Two things the docs changed: **there is no "Engagement" goal** any more (Plays, Earnings (Limited), Qualify for Kids and Select), and **a new game is playable only by age-checked players 16+** until 100 highly engaged plays open it to Kids and Select (ages 5 to 15). Plan: Campaign A "Qualify for Kids and Select" $10 a day; Campaign B "Plays" $5 a day with the 16-image test; Wed 2 Dec 00:00 (ad account time) to Sat 5 Dec 12:00 UTC.
1. **Answer Q1 to Q5** (section 7 of the plan; each has a default): which goals your form lists and whether Kids and Select is set up; $15 or $16; keep the $10/$5 split; countries; launch-data split (P1).
2. **Read Roblox's Advertising Standards** in a browser (https://en.help.roblox.com/hc/en-us/articles/13722260778260): fighting depictions, text claims, young players, personal info, AI-improved images. Tell the team anything that touches an image.
3. **Kids and Select set-up** (only for Campaign A): creator verification, 2-Step Verification, the fee or Plus/Premium held 2 months; progress at Publish Settings > Manage Audience.
4. **After publishing:** the two-device check, then join once with a fresh account and confirm `Joined`, `OnBagPad`, `FirstHuss`, `FightEnd`, `SessionEnd` in **View Events**.
5. **For the video capture session** (about 5 minutes): maximise Studio and close side panels; route Studio's sound to "CABLE Input" in the Windows volume mixer, and back afterwards. Then watch the cut, approve it, upload it under Videos (one of 3 monthly uploads).
6. **Optional:** run the six website Higgsfield passes on the new captures (prompt and shot lines in section 3 of the plan), free on the website.
7. **Create the campaigns:** group Ad Manager permission, ad credits (cannot be undone), the two campaigns as section 2 of the plan, the images by id, the video box ticked once the video is approved. Submit by Tue 1 Dec evening.
8. **Every day at the same time, 10 minutes:** fill the daily table (section 4). Pause both campaigns only on the kill-switch list (section 6); switch weak images off instead of pausing.
(`BossDropped` is also a custom event, missing from the list above; so are the five added 2026-11-30: `FirstTime`, `ShopPrompt`, `ShopPurchase`, `SessionStart`, `ServerIssue`.)

## Release page text (live-ops, 2026-11-30): yours to paste and submit
All text is in `requirements/release-page-text.md` (nothing was pasted or submitted by the team). Field names are from the docs
digests and may have moved: read the form, and tell the main session if a step is wrong.
1. **Description.** Creator Dashboard > Creations > Huss for Bosses > Configurations > Places > the start place > Description
   (the digest names only Icon and Thumbnails on that page, so the field's place is `UNVERIFIED`). Replace the old text with the block in
   section 2 (931 characters). Do not add the "new update every Saturday" line until you decide the slot (section 2 has the variant).
2. **Content rating (questionnaire).** The experience's Publish settings > Content rating. Answer as in section 4, then submit
   (it publishes the label at once). Changed from the pack: **paid item trading is No** (no stealing, no trading); paid random
   items stay Yes (the spin; odds 40/28/17/10/4/1). Look first at the two on-screen doubts: heavy hits and the zone 3 skull panel.
3. **Group description.** roblox.com/communities/432262304 > Configure Community > Description: paste section 3.
4. **Saturday Event card.** Creator Dashboard > the experience > Engagement > Events & Updates > Create Event or Update. Needs
   the game public first. Title, subtitle, description and picture as in section 5 (picture: `release-art.md` D8). Choose the
   start time; the update must be live before it. **Tell the team what Saturday adds** first: the title depends on it.
5. After the game is live and Saturday's update ships, swap in the "live" description from section 5.

## M6 (2026-11-30): what waits on you now (handoff: `handoff-m6.md`)
The mockup pick (R1) is answered: all A, a couple of B extras (done). M6 is built; the final gate and the quality reviews were not run (see the handoff). In order of how much each unblocks:
1. **Playtest M6** with the 15-minute script in `handoff-m6.md` section 2 (phone emulator 874 x 402, `HFB_SaveOff` + `HFB_TutorialReset` first, clear them after). Pass 5 of the quality bar is yours: fun, pacing, every sound, the motion of each creature.
2. **Judgement calls only you can make** (each has a default; say "change N" for any):
   - Map: does it read as alive and not blocky? Which parts to redo?
   - The 38 creatures in the review place (hold E on the go pad at the hub's front-left, E holds a move, F next): which to redo? Void Mantis reads like a robot; the hydra's heads crowd from one angle.
   - Hit weight steps, the bag at chain 6, the knock-back (questions in `handoff-m6.md`).
   - The glass sound (`heart_break`, listening page slot 000a): retire entirely or keep under the heavy layers?
   - Champ Roo as the day-7 boss: keep, or Boombox Kong / Jackpot Mimic?
   - Phones: Huss ring over the bottom right tile (M6-ORC-HUD): accept, or narrower right tiles?
   - Rocket Duck price: the live pass is 149, the recommendation was 199. Say "199" and the main session changes it on the dashboard (a price change, so yours to confirm), or leave 149.
   - Listening page for the music and hit candidates: `assets-src/audio/m6/candidates/index.html`.
3. **Before any publish:** run `studio/RemoveReviewLine.lua` (the review place is Studio only), clear every `HFB_` attribute from Workspace, save the place. Decision 25 "removed in M6" is superseded by your review-place request (TEAM CALL M6-G1-1): the line stays for your playtest and goes before publishing.
   Also remove BaseExamples before publishing: run `studio/RemoveBaseExamples.lua` (the two example bases, M6-BX; Studio only, `verification/m6-base-examples.md`).
4. **Publishing and the two-device sitting** (`two-device-checklist.md`): yours; publishing, Robux, sign-ins and pushing are never done by the team.
5. **After the game has been live a day:** the Referral Rewards banner in Creator Hub (text in `requirements/m5-design.md` 5.3).
6. **Optional:** group join setting "Anyone can join"; switching the group reward on Live (wait for M9: the reward becomes a free glove then, and it stays Off on Live until it exists); manager's call on managed pricing for the four new passes (shown Disabled on the dashboard).
7. **Release note (M6 save v5):** if you ever roll the place back to older code after M6 is live, players with v5 saves join on a temporary profile until M6 code is back. Nothing is lost.

Still waiting on the team (not yours): M6 security review, Friction (device and flow), Feel review, Look review, the final gate G3, the button-look list.

### Settled by "for all other decisions I didn't answer, please go ahead and use the defaults" (2026-11-29)
Every question in this file and in `review-m5.md` section 4 is SETTLED; the build no longer marks anything PROVISIONAL on them.
Your explicit blocker answers replace the default where you gave one:
| # (review-m5 s4) | Settled as |
|---|---|
| 1 Steal items off sale | **Your answer "fix it please"**: the main session takes them off sale (Chrome, `verification/m6-dashboard.md`) |
| 2 Mesh ownership | **Your answer "re-upload on the group account"**: the team tests a group route on one mesh first (M6-OWN-1); if none works you get exact steps here |
| 3 Pet passes | **Your answer "do whatever you recommend"**: four new passes (Brawl Badger 299, Heart Hedgehog 249, Zen Panda 199, Vault Hamster 149) created; the three old passes renamed and repriced (Muscle Mole 349, Penny Pig 349, Rocket Duck 199) |
| 4 Music | **Your answer "use whatever is free on roblox"**: free Creator Store music only; the Higgsfield tracks are dropped |
| 5 Referral Rewards banner | Default: not set up; yours after the game is live a day (text in Q-M5-R1 below) |
| 6 Pace | M4 pace (zone 2-6 income x1.25 to x1.8) |
| 7 Fight style | Counter |
| 8 Fight clock | 30 s, none in the tutorial |
| 9 Taps and hearts | Taps never cost a heart |
| 10 First Rare Rush | 5 min after the first join |
| 11 Group reward | Off on the live game, once-only |
| 12 Invite values | As written ($500 + 2x Power 15 min; you 10 min income min $1,000 + 2x Cash 15 min; 5 a day) |
| 13 Daily track | 7 days, midnight UTC, a missed day pauses |
| 14 Tutorial | 14 steps, skip from step 5 forfeits the $100 |
| 15 Zone size | 200 x 92 (the layout stays in M6) |
| 16 Bosses per zone | 3 (zone 1: 4), respawn 6 s |
| 17 Hit stop / slow-mo / camera pull (Q-FEEL1) | On |
| 18 Lobby stalls | Decoration only |
| 19 Neon | 40 a zone (the M6 redecoration re-budgets lights per zone) |
| 20 The six bosses (Q8) | **Approved as they are**: the other 30 creatures are modelled in M6 |
| 21 Bag Brute | "Bag Brute", Starter rarity, never rolled |
| 22 Shop "!" | Spin tickets and newly on-sale items only |
| 23 Commits | Local only, never pushed (one per accepted wave gate, as in M5) |
| 24 Titan Hour, cross-server callouts | After M6 |
| 25 Boss review line | Superseded: kept as your review place (M6-G1-1); removed before publishing |
| 26 Cactus track chevrons | Kept (the hazard redecoration may restyle them; no runway arrows come back) |
| 27 Loose `Workspace.Part` | Left in place |
| 28 Stray folders `C:\assets-src`, `C:\team\verification` | Harmless; delete them in File Explorer when convenient |
Older: Q1 (one-huss heart) is superseded by "taps never cost a heart"; Q2, Q4 to Q7, Q9, Q11, Q14 to Q17 at their defaults;
Q12/Q13 answered above; Q-FX1 (aura on tiers 5-6 only) and Q-FX2 (tiny particle images only if needed) at their defaults;
Q-M5-1 to Q-M5-10 and Q-M5-R1 at their defaults; the group join setting stays yours (the card handles "request pending").
Still yours, never settled by a default: publishing, the Referral Rewards banner, group settings, signing in, pushing.

## Do first (unblocks the most)
1. **Save the place** (File, Save to Roblox, or Ctrl+S) before closing Studio. It holds the sync loader, the place marker, the imported meshes, the six bosses and the review line. The main session saved it at 03:42 on 2026-11-26; save again after any change you make.

## Set up
2c. **DONE in M6 (re-imported under the group, `verification/m6-model-import.md`; 206 of 206 group-owned by `GetProductInfo`). Was: PUBLISH BLOCKER, G10: 58 assets are owned by your user (28683760), not the group** (found 2026-11-28 by `studio/checks/Assets.lua`): 7 pet textures, 29 pet meshes, and 22 meshes of z2_t5, z3_t3, z4_t5, z5_t3, z6_t5. They load and work in Studio. Two ways to fix, say which: (1) "re-import": the main session re-imports them in Studio with the Importer's creator set to the group, pastes the new ids into `Skins/brickbrawl/Models.lua`, runs `checks/Assets.lua` (expect 2/0), saves. About 20 minutes of Studio time. (2) "leave": keep them under your account (they work; the approval said group-owned, so this is your call). Roblox may not let you move model assets to a group by hand, so re-import is the reliable route. Default: left as is.
2d. **Read `team/review-m5.md` first** (start here, a 20-minute playtest script, and the 28 decisions waiting with defaults). The 21 older ones are in `team/review-m2-m4.md`.
2a. **DONE in M6 by the main session (`verification/m6-dashboard.md`). Was: Take the 5 steal items off sale** (your feedback F8, NO STEALING; the game no longer uses them). Creator Dashboard, the Huss for Bosses experience, Monetization. Passes **Long Lock**, **Quick Hands**, **Iron Grip**: open each, turn **Item for Sale** off, Save. Developer products **Instant Shield**, **Shield Breaker**: if there is no off-sale switch, rename each to start with `[RETIRED]`. (The team does not do this: retiring items was never in the approved pack.)
2b. **DONE in M6 (four passes created, three renamed; Rocket Duck stays 149, see above). Was: Pet prices** (F9): the team proposes a Robux price per pet in `requirements/m3-feedback-design.md`. Reply "pet prices ok" or give your own. Until then pets are built with stand-in id 0 (no purchase call); after your yes the main session creates the products and pastes the ids.
2. Nothing else open. The 19 passes and products, server size 8, Studio computer use and the audio licence yes are done (see Done).

## Look at or listen to
3. **(a) The boss review line: READY.** Press Play, step on the yellow "Boss review line" pad beside the hub spawn; you land 45 studs in front of the line. Each boss loops its 11 moves with a 1 s break and a "now playing" plate names the move, so you can say e.g. "Bit Shark, signature: too slow". The avatar clips are on an R15 and an R6 dummy at the end. The "Back to the game" pad returns you. Studio only; `studio/RemoveReviewLine.lua` removes it before any publish.
4. **(b) The six bosses' sheet:** `team/verification/m2-six-bosses/m2_sheet_vs_picture.png` (our renders under the picture). Say yes, or what to fix per boss. (The 30 are modelled in M6.) Our own review (`audits/m2-24-six-bosses-review.md`): the Star Golem reads stockier than the picture; your call (keep, or slim it).
5. **(c) M2 playtest list** (on-screen items the team could not look at; hooks are set as Workspace attributes, list in `team/test-hooks.md`; `UNVERIFIED` until you say):
   - **O1 fight camera and PERFECT float at phone size.** Test tab, Device, pick a phone (874 x 402, then 640 x 300). Play, set `HFB_SetPower` on Workspace to 25 or more, walk to the frog's ring (it patrols; stand in the ring), press Huss. Look: the avatar is not covering the boss, the camera frames the boss, "PERFECT" floats above the Huss button on a Perfect, an untimed tap dims the button.
   - **O5 each boss in a fight.** Set `HFB_SetPower` to 100000, `HFB_SetZonesBeaten` to `1,2,3,4,5` and fight one boss per zone (zones 2 to 6: Snap Scorpion, Bit Shark, Frost Byte, Ember Drake, Star Golem). Look: wind-up, hits, defeat read at the camera and nothing clips the ground.
   - **O6 labels and stud at phone size.** On a phone-size view, walk away from a pad: the pad number shrinks with distance (no constant-size label). Look at the stud ground at about 5, 40 and 100 studs: no flicker.
   - **O7 two clients** (since F8, only: player 2 sees gloves and punches; respawn while carrying returns the boss; the steal, shield, Break shield and Iron Grip steps below are gone). Test tab, Clients and Servers, 2 players, Start. Player 1: set `HFB_GrantBoss` to `chomp_frog` (carrying). Check: player 2 sees gloves and punches; player 2 steals the boss from your plot (the steal alert and BOUGHT tag on player 1 are only for bought bosses); owner punch drops the thief; the shield pushes a player out; the greyed "Can't be stolen" prompt; Break shield (set `HFB_SetCharges` to 1); Iron Grip stagger (`HFB_PassOwned` `pass_iron_grip=on`); then respawn (reset character) while carrying and see the boss returns.
   - **O8 real input.** Press the Huss button by key (F), by touch (device emulator tap) and by gamepad (button R2). Each should punch.
   - **Crate TAKE.** Set `HFB_GrantBoss` to `chomp_frog,to=crate`; stand at the crate, press E (keyboard), X (gamepad) or tap the prompt: the boss goes to your head.
6. **Published-only checks** (real Robux purchases, web buyer, badges, two real phones) are in `team/verification/m2-18-robux.md`, "published game". Do them once the game is published; nothing to do now.
7. **Listen and pick.** Each sound family arrives as a listening page at M4; answer with one letter per slot. If an uploaded sound is silent in a published test, add the experience to that sound's permissions (ids in `verification/m1-13-audio.md`).
8. **Higgsfield top-up**, only if the team reports the balance will not cover what is left.

## Questions
(the build uses each default and marks what rests on it `PROVISIONAL`)
Q1. **Does a one-huss release (a quick tap, or a hold let go far from the zone) cost a heart in a fight?** (M3 restates the M2 "untimed tap" question for the release huss.) Default (PROVISIONAL): **no heart on green bosses (Easy, Fair), one heart from yellow up (Hard and above)**; doing nothing for a whole slot still costs a heart everywhere. Say "never" or "always" to change it. One setting either way.
Q2. **Brief wording from the M1 measurements:** "about five bursts" to 25 Power and "about 4 to 5 seconds" for the first fight. Default: leave your wording and the numbers as they are.
Q3. ANSWERED by your feedback F5 (2026-11-27): bosses roam their whole region. Was: **P5, how far a boss walks:** default a short walk (14 studs each way); the real region length comes with the M3 world. Say if you want them to roam a whole zone room.
Q4. **Cash comes in about 4 to 7 times the brief's income line from minute 10 on** (`verification/m2-26-curves.md`): minute 3 $3 to $6 a second (brief $5), minute 10 $91 to $188 ($80), minute 30 $3,000 to $5,500 ($800). Zone 3 comes at 15 to 16 minutes, not 11. Default (PROVISIONAL): **change nothing in the game**; the brief's income line becomes the measured ranges and we check again against real sessions. The other choices (a lower zone income table, or dearer upgrades from zone 2) change your tables, so they are your call.

Q5. **Release huss in fights (M3):** does the boss still strike on a rhythm you must answer (a huss started in each slot, else a heart), as in M2? Default (PROVISIONAL): **yes, the M2 rhythm and hearts rule stay; only how you time a huss changes** (hold and release), with Q1's untimed-heart rule applied to a tap. The numbers are in `requirements/m3-release-huss-numbers.md` (section 5).
Q6. **Auto Punch under the release huss (M3):** Default (PROVISIONAL): **Auto Punch holds and releases for you at the near-miss release (two hussies) and Perfect Auto Punch at the perfect one (three); both keep the brief's Power a second (2.2 and 4.4 at Speed 1, Strength 1)**, so what you sold does not change.
Q7. **The stud look (M3):** is the grey Surface Converter part still in the place (or the plugin installed), so the team can read what it applies? Default (PROVISIONAL): if not, the team reproduces the look from your screenshot (square studs, light raised rim, dark inner shadow) with its own image. Answer only if you want something else.
Q8. **The other 30 bosses:** `BLOCKED: manager (yes on the six, at the M4 review)`. They are not designed, modelled or imported until you say yes to the six. M3 builds no new boss; the charger, flyer and tentacled-floater moves and the 30 signatures wait with them; the M3 gate shows "6 of 36, rest blocked". Default (PROVISIONAL): after the M4 review, if you say yes, the 30 follow in a later milestone.

Q9. **Shorter hub crossing? (M3-08b, your note "map is so big")** Walk speed goes to 24 (from 16), which takes about a third off every trip (zone 1 trip 32-37 s becomes 23-27 s). But in zones 1 and 2 most of each run is the hub: bag to gate is 139 to 176 studs, against 40 from the zone 1 gate to the first boss. A hub crossing about half as long would bring a zone 1 trip to about 16 to 19 s. The layout is approved, so it is your call. Default (PROVISIONAL): **keep the approved layout; walk 24 only** (`requirements/m3-walk-speed.md` section 6).
Q10. WITHDRAWN: no shields any more (F8, 2026-11-27). Was: **Shield seconds after the speed-up (M3-08b):** at walk 24 a zone 3 trip (47-50 s) now fits inside one 60 s shield; the brief had the risk of going deep start at zone 3, now it starts at zone 4 (58-62 s, at the edge). Keeping the meaning would mean a 40 s shield (60 with Long Lock, Instant Shield 40, cooldown 40), which changes what Long Lock and Instant Shield sell. Default (PROVISIONAL): **keep 60 / 90 / 60 / 60 as sold**; say "scale it" to switch.

Q11. **Pets (your F9): passes or an egg?** Default (PROVISIONAL): **each pet is a game pass**: bought once, permanent, kept through rebirth, no gamble, no odds screen, works for every player. An egg (random pet per purchase) would need shown odds, a route for players Roblox restricts, and duplicates. Detail: `requirements/m3-feedback-design.md` section 5.
Q12. **Pet prices and the dashboard.** Proposed R$: Muscle Mole (2x Power) 349, Penny Pig (2x Cash) 349, Rocket Duck (full-speed carry + 1.25x speed) 199 (Fast Carry was 149), Brawl Badger (1.5x damage) 299, Heart Hedgehog (+2 hearts) 249, Zen Panda (wider perfect) 199, Vault Hamster (+4 h offline) 149. Default (PROVISIONAL): the first three reuse the live 2x Power, 2x Cash and Fast Carry passes (in the game they show as pets); the four new ones use stand-in id 0. Say yes and the main session creates the four passes and renames/re-icons the three at your prices.
Q13. **Steal items off sale (your F8).** Long Lock, Quick Hands, Iron Grip (passes) and Instant Shield, Shield Breaker (products) go from the game now. Default (PROVISIONAL): you take them off sale in the Creator Dashboard (Monetization, each item, Off Sale); or say "reuse" and three of those pass ids become three of the new pets instead of new passes.
Q14. **Speed pet: 1.25x, not 2x.** At 2x players would run up to 72 studs a second; hazards stop mattering and phones can't steer the lane. Default (PROVISIONAL): 1.25x (it also carries at full run speed). Say "2x" to change one setting.
Q15. **Titans (your F10):** about one every 30 minutes per server, up for 5 minutes, twice the creature's Power, 5x its income, every player can fight it once, server-wide banners. Default (PROVISIONAL): as written; cross-server callouts come at M5.
Q16. **Rebirth resets the new cash upgrades** (run speed, carry, hearts, multipliers, pad vault), like Strength and Speed. Default (PROVISIONAL): yes ("rebirth completely resets the player's stuff"). Say "keep speed" to keep run and carry speed through rebirth.
Q17. **Shared stands and leaderboards in the hub?** (Optional, not in the brief: version 1 has no leaderboard, and the yard stands were optional suggestions in base-layout section 9.) The new world look (`requirements/m3-world-look.md`) keeps two places for them on the front wall, facing the yard. Default (PROVISIONAL): **not built**; the Upgrades panel opens at each plot's bag sign. Say yes to add stall-style doors to the Shop/Upgrades screens and/or three boards (they would need a leaderboard system, which is new work).
Q-M6-SEC1. ANSWERED 2026-11-30 (you: "think about it yourself"; the team chose **(c)**, TEAM CALL M6-ORC-ROO, built as M6-ROO-1..7). Champ Roo's level is capped by the highest zone you have ever beaten: 3 / 6 / 10 / 13 / 16 / 20 for zones 1 to 6 (3 with none). Its panel says "Beat <zone> to unlock more levels" at the cap and "Level a / cap" under it. The price rule from the security fix stays; the cap survives rebirth; a Champ Roo already above its cap keeps its level. To reverse: remove `SPECIAL_LEVEL_CAP` and `specialLevelCap` from `Config.Upgrades` (and the three blocks that read it). Was: **Champ Roo's cheap early levels (security review H1, 2026-11-30).** Fixed already: picking up or selling your top boss no longer makes Champ Roo's upgrades cheaper. Its upgrade is now priced at the highest zone you have ever beaten (or your best placed zone, if higher). Still open: a player who upgrades Champ Roo early, while their best zone is low, keeps those cheap levels. Its income then grows with each new zone, levels included: levels 1 to 20 cost about $116k priced at zone 1 and about $5.8 billion at zone 6, and a level-20 Champ Roo at zone 6 earns 2.3M/s. Options: (a) accept it and watch it at `/retro`; (b) always price Champ Roo's upgrades at zone 6; (c) cap its level by your best zone. Default (PROVISIONAL): **(a) as built**, nothing else changed. Detail: `audits/m6-security.md` H1.
Q9 note (2026-11-28): the world look spec cuts the hub to 412 x 216 (bag to gate 5.0 to 6.6 s at walk 24) as the team's default, keeping your plot layout. Your call at M4.

## Confirm
9a. **The stray `Workspace.Part`** (4 x 1 x 2, unanchored, at 495, 0.5, 409): no script of ours makes it. Yours? Say "delete" or leave it.
9b. **Delete the empty `C:ssets-src` folder** (in File Explorer; it is empty, a wrong path from an early task).
9. **A stray folder:** `C:/team/verification/m1-chomp-frog/` (4 duplicate renders from a wrong path in M1-03). A safety check blocked the delete; remove it in File Explorer or approve the delete in chat. Harmless.

## Your notes for later milestones (2026-11-25, your words; not questions)
- M3, the zones: "hopefully the map will have walls and stuff (the part with the different world types and monsters) ... with voxel style too some parts especially." Reference: a long lane walled on both sides by high walls with voxel trees along the top, each zone a different ground colour in sequence, big mountains behind the walls. Carried in `requirements/m2-carryover.md`.
- M3/M4, the log: "I know log will be functional but it should look better."
- Workflow: you start the next milestone in a new chat after M2, and give feedback at certain parts of the game.

## Done
- 2026-11-25, M0: the open place is the group's (432262304) and saving works.
- 2026-11-25, M1: stud proof answered "B on both" (applied); gloves and frog imported and the 4 clips published; audio licence yes for the 8 M1 files; you said yes to everything for future audio (upload at M4).
- 2026-11-25 (M2-00): all 10 passes and 9 developer products created and on sale, ids in `assets.md`; Maximum Visitor Count 8. Icons not added yet.
- 2026-11-25: the pack's media is committed to the game repo (concepts.figcraft via Git LFS).
- 2026-11-26: Studio computer use approved; five bosses imported; 10 avatar clips published; the review line built.

## Boss auras and motion (animator-vfx, 2026-11-27; `requirements/m3-boss-motion-and-auras.md`)
- Q-FX1 (default chosen, change anytime): standing aura only on tier 5 and 6 (pack rule); tier 4 gets attack and charge effects only. Say if tier 4 should glow too.
- Q-FX2 (needs a yes before upload): up to two tiny generated images, a white square (64 px) and an 8-point star (128 px), for particles. May not be needed if an empty texture draws a square (tested first).

## No stealing (M3-F8, tech-lead, 2026-11-27): take five items off sale
Your F8: stealing, the lock shield and their shop items are out of the game (code done; `requirements/m3-no-stealing.md`).
The five items still exist on the Creator Dashboard and can still be bought from the game page. Taking them off sale
is a dashboard change the pack did not approve, so it is yours (about 3 minutes):
1. create.roblox.com, Creations, the group "Huss for Bosses", the game, Monetization.
2. Passes: open Long Lock (2100348165), Quick Hands (2101224215), Iron Grip (2101823523); for each, Sales, turn
   "Item for Sale" off, Save.
3. Developer Products: open Instant Shield (3736424920) and Shield Breaker (3736425030); for each, turn sale off (or
   Archive), Save.
4. Optional: Fast Carry's dashboard description, if it mentions stealing, can read "Carry at full run speed on the lane."
A late receipt for either product is answered with nothing granted (no error loop). This replaces Q13's default; if
you would rather reuse three pass ids for pets (Q13 "reuse"), say so before step 2.

## Feel layer (M3-F11-1, animator-vfx, 2026-11-28): one question for your playtest
Your F11 ("more feedback ... screen shakes ... getting hit") is built as a client Feel layer (`requirements/m3-feel.md`).
- Q-FEEL1 (default chosen, change anytime): the pack's style guide said no hit pause, no slow motion and no camera
  move. F11 asked for more; three of the new effects go past your words: a 60 ms hit stop on a perfect third punch in a
  fight, a short slow-mo beat when a boss is beaten, and the camera easing back on the win. They are ON. If any feels
  wrong, say which and it is one line off. Also tell us if the shake is too much or too little (a Settings toggle
  "Screen shake" is coming with the gui-designer's Settings rows).
- Phone and controller vibration can't be felt in Studio: try one phone and one pad when you playtest.

## M4-01 audio (audio-specialist, 2026-11-28): listen when you can, nothing blocks the build
- Open `assets-src/audio/m4/candidates/index.html` in a browser. Each slot says which one the build uses by default. The ones worth your ears first: `01 perfect_sting`, `02 hit_medium`, `03 boss_defeat`, `04 titan_arrive`, `05 rush_start`, `06 pet_equip`, `07 upgrade_buy`, `08 ui_press`, `09 music`. Paste back the picks the page shows; the rest are defaults.
- The two music candidates were made with Higgsfield (8.72 credits). Whether Higgsfield music may ship in a Roblox game is not settled by you yet: say "ok" or "no Higgsfield music" and the build plays no music until a Creator Store track is chosen.

## M5 design (game-designer, 2026-11-28): eight questions, nothing waits on them
The design is `requirements/m5-design.md`. Each line says the default the build uses; reply with the number and your
answer only where you want something else.
- **Q-M5-1 Fights fight back.** When the boss winds up (it turns red, a red ring closes on the HUSS button), let go to
  **counter** (your hit does 1.5x, no heart lost); still holding when it strikes = a heart. Every fight opens with the
  boss swinging. Default: counter. Other option: "dodge" (let go and nothing happens; simpler, less punchy).
- **Q-M5-2 Zone size and bosses.** Zones 200 studs long (were 120) and 92 wide (were 76); 3 bosses at a time per zone
  (zone 1: 4), a captured one comes back 6 s later. Default: as given. Say "4 each" if it feels empty.
- **Q-M5-3 Missed daily reward day.** Default: the track pauses, you keep your place. Other option: back to day 1.
- **Q-M5-4 When the daily resets.** Default: midnight UTC for everyone (evening in the Americas). Other: 24 h after
  your last claim.
- **Q-M5-5 Group reward.** Default: once (cash + 2x Power for 30 min). Other: also +10% cash for as long as you're in
  the group. Note: Roblox's docs neither allow nor forbid group-join rewards; it is common practice.
- **Q-M5-6 Invite reward.** Default: your friend gets $500 + 2x Power 15 min; you get 10 min of income (at least
  $1,000) + 2x Cash 15 min for each new friend who places a first boss, up to 5 a day.
- **Q-M5-7 The punching-bag boss.** Default name "Bag Brute"; it is the tutorial's first fight (Power 10) and always
  stands in zone 1 as a starter boss.
- **Q-M5-8 Shop "!".** Default: only for unused spin tickets and newly on-sale items, never to push an offer.
- **Q-M5-9 Pace in the longer zones.** Default: as fast as the M4 build you played (zones 2 to 6 at about 2, 8, 20, 36 and
  58 minutes for an efficient player), done by raising boss income in zones 2 to 6 about 1.25x to 1.8x
  (`requirements/m5-economy.md`). Other option: the brief's slower line (zone 4 at 30 min, zone 6 at 2 h); say "brief pace".
- **Later, after the game has been live one day (yours: a dashboard change the pack did not approve):** Creator Hub,
  the experience, Engagement, Referral Rewards: create one banner with the text in `requirements/m5-design.md` section
  5.3 (it must describe what the game really does), publish it.

## M5 plan (producer, 2026-11-28): questions, nothing waits on them
- **The six bosses (Q8, still open).** You have seen them and said nothing against them; the team needs a yes before the
  other 30 are designed and modelled. Default: the 30 stay stand-ins through M5.
- **Commits.** Your approval allows local commits at milestones. The team recommends a local commit after each accepted
  wave (six smaller commits, safer across usage limits). Default: one commit at the M5 close. Say "commit per wave" to change.
- **Group join setting (yours: group settings).** For the group reward to work in one tap, the group "Huss for Bosses"
  should let anyone join: Roblox, Communities, Huss for Bosses, Configure, Settings, set joining to "Anyone can join".
  Default: the card handles "your request is waiting for approval".
- **Cross-server Titan callouts and Titan Hour** (M5-F10-4): now or after M5? Default: after M5.
- **The boss review line**: remove now or at M6? Default: M6.
- Still open from before: Higgsfield music licence (no music meanwhile), pet prices Q12, the five steal items off sale
  (2a), the Referral Rewards banner after one day live.

## Asset ownership finding (orchestrator, 2026-11-28)
The Studio importer puts meshes under your user account (ixClassic) even with "Huss for Bosses" chosen as Creator: see `verification/m5-model-import.md`. It affects all boss, pet, Bag Brute and arrow meshes (about 66 ids). They load fine in the group's place. Decide: (a) accept user-owned meshes (default; nothing to do), or (b) want them group-owned: say so and the team will find another upload route. Re-importing through Studio does not change it.

## Rewards (scripter-r1, 2026-11-29): one question, nothing waits on it
- **Q-M5-R1: the group join reward on the live game.** You asked for it (G11) and it is built: cash for 15 minutes of
  income (at least $1,000) + 2x Power for 30 minutes, once per account, checked with Roblox's own group check at the
  claim. Roblox's official pages neither allow nor forbid rewarding a group join (it is common practice; the Community
  Standards page could not be read by the team). So it is **on in Studio and off on the live game** until you say.
  Say "group reward on" to switch `Config.Rewards.GROUP.ENABLED.Live` to true; or read the Community Standards and the
  experience guidelines yourself first. Default: off live.
- The Referral Rewards banner (Creator Hub > Engagement) stays yours, after one day live. Text the code really does:
  "Invite a friend: when they join for the first time and place their first boss, you get 10 minutes of income (at least
  $1,000) and 2x Cash for 15 minutes; they get $500 and 2x Power for 15 minutes. Up to 5 friends a day."

## Q-M5-10 First event timing (orchestrator, 2026-11-29; from audits/m5-friction.md)
In a 15-20 minute first session no event happens (first Titan >= 15 min; Rare Rush every 20 min). TEAM CALL default going in: a new player's server-wide schedule is unchanged, but the FIRST Rare Rush of a server starts 5 minutes after the first player joins, so a first session sees one. Say if you'd rather keep events rarer.

## M5 review (producer, 2026-11-29): `review-m5.md` section 4 has all 28 with defaults; items not listed above
- **Playtest first:** `review-m5.md` section 1 (HFB_SaveOff + HFB_TutorialReset, clear them before saving the place).
- **Fight clock (decision 8):** every fight has a 30 s limit (none in the tutorial). Default 30 s. Say a number or "none".
- **Taps never cost a heart (decision 9):** a landed strike costs one heart; a tap in the red counters. Default as built.
- **Tutorial length and skip (decision 14):** 14 steps, 89 s scripted, skip from step 5 forfeits the $100. Default as built.
- **Neon trimmed to 40 a zone (decision 19)** for phones; zone 5 should still read fiery (not seen). Default 40.
- **Lobby stalls (decision 18, was Q17):** built as decoration only. Default decor; or a working shop door, or remove.
- **Hit stop / slow-mo / camera pull (Q-FEEL1):** still unanswered, on by default.
- **Cactus track chevron markers (decision 26):** zone 2's hazard keeps small chevrons. Default kept; "remove" removes.
- **Tier C sounds (109 extra takes) not uploaded** though you said "upload everything": pitch variation covers them.
  Say "upload tier C" and the main session does.
- **Mesh ownership (decision 2)** now covers about 65 ids (the Bag Brute and arrow added); see "Asset ownership finding".
- Q-M5-1 to Q-M5-10, Q-M5-R1, the six bosses (Q8), commits, group join setting, Titan Hour, review line: as listed above.

- **Before publishing: run `studio/RemovePhotoMode.lua`** (the Studio-only release-art photo helper, `verification/m6-photo-mode.md`; it also deletes itself on a live server, but take it out of the place anyway) (scripter, 2026-11-30).

### CLOSED 2026-12-01 (REL-CARRY-14: the manager kept the carry slowdown, so both offers work as their text says; nothing below needs doing). REL-CARRY-13 follow-up: carry-speed offers now promise more than they give (scripter-carry-visible, 2026-12-01). Your call; nothing changed
With "character should not slow down when carrying a boss" built (`Config.Carry.SLOWDOWN = false`), carrying is already at full run speed, so:
1. **Fast Carry pass = Rocket Duck pet (pet_zoom, pass id `pass_fast_carry`)**: price 149 R$ in the brief and the shop's display fallback (`Names.ui.shop.prices`), 199 R$ in `Config.Pets` (your Q12). Texts: shop card "Carry at full run speed on the lane."; pet card "Run faster, and carry a boss at full run speed."; badge "1.25x SPEED". It still gives the 1.25x run speed (and so 1.25x carrying); the "carry at full run speed" half is now what everyone gets.
2. **Carry Speed upgrade track** (Upgrades panel, cash: 500, 2,000, 8,000, 32,000, 130,000): "Carrying runs at {a}% -> {b}% of your speed" / "Carry speed, % of your run". Buying it now changes nothing a player can feel (75% -> 100% of a rule that is off). It is hidden for Rocket Duck owners.
3. The brief's tables (Carry speed 75%, Fast Carry row) describe the old rule.
Options: change the texts and hide or retire the Carry Speed track (and say what the duck gives), or turn the slowdown back on (`SLOWDOWN = true`).

## 2026-12-02 (overnight chat): optional, only if the load errors continue after the morning publish
- BUG-PERM-1: the game now drops a sound that fails to load and the punch lands without its clip, so players are not stuck. If the
  live error report still shows "Failed to load sound" / mesh / animation errors for these ids after the publish, the team suggests
  granting the experience (universe 10779089797) on each asset (Creator Dashboard > the asset > Configure > Permissions >
  Experiences > Add): 100565015513028 (thud take 1), 108300744517076 / 95367516286614 / 121316088414700 (cash piles S/M/B),
  107484821578647 (cash pile texture), 107079293119205 (Jab3 R15). Not done by the team: a dashboard change the pack did not
  approve. Medium confidence; same-group assets normally need no grant (`verification/perm-and-rate.md`).
  - 2026-12-04: tried on the manager's yes. The dashboard shows the game "Already added" on five sampled assets, so there is nothing to grant. Closed as not the cause (`verification/release-analytics.md`).

## M7.5 (producer, 2026-12-02): Zone 7 and its Event card. Nothing blocks the build; the plan is `requirements/m7.5-plan.md`
Already answered and not repeated here: the Zone 7 theme, the eleven creatures, Rascal Ringtail, the zone plan (the "M7 looks" block above; M7-Z7-OK, 2026-12-02).
### Your steps, in order, once the gate passes (`verification/m75-gate.md`, `handoff-m75.md`)
- [ ] **ANSWERED 2026-12-03 ("you prepare the details, and show me in figcraft"): the team prepares it, you approve in FigCraft; see "Yours for the Friday release". The Event card (yours, or say yes and the team prepares it).** Needs the game public. Draft text (change any word): name "ZONE 7 IS OPEN", subtitle "The wall at the end of the lane is down. Something big lives back there.", picture: the real Studio capture of the gate view beside `requirements/m7-look/zone7/board_view_gate.png` (the team re-shoots it with the built zone). The card's date is yours. The teaser (cracked wall) is already live with M7 part one.
- [x] **DONE by the 2026-12-03 message ("get rid of things behind a flag", read as: the three flags go Live in the release; REL75-FLAGS-1). Say "turn on Zone 7"** (the team flips `ZONE7`, `RED_PANDA` and `BAG7` to `Live = true`, each with its gate row; the flag check refuses otherwise). Or name which of the three you want first.
- [ ] **Publish** (yours, always), then "migrate to latest update" so an old server does not show a temporary profile to a player holding a zone 7 creature, then **Shut Down All Servers** (the same step as after M7 part one).
- [ ] **Two-device checklist** (`two-device-checklist.md`, rows added at the handoff): real phones, a real controller or console, the published-only items.
### Questions still open (each runs on its default; reply only to change it)
- **ANSWERED 2026-12-03 (runner stands) Q-M7-GD-4, the red panda's job.** Default: the runner (fetches your fullest pad every 45 s while you are online). Reply "trainer" for the other role. (Details above, "M7 numbers and the carry stack".)
- **ANSWERED 2026-12-03 ("stampede is cool" + max speed, REL75-STAMP-1) The Stampede.** Default: built. Reply "no Stampede" to drop it (it is the first thing cut if time runs short).
- **ANSWERED 2026-12-03 ("bag 7a") Bag 7's look.** Default: 7A Fossil Bag (follows the approved Dino Studs). `requirements/m7-bag7-look.md`, board `requirements/m7-look/bags/board_bag7.png`. Reply 7B or 7C to change it.
- **ANSWERED 2026-12-03 ("default") Sound picks for the new sounds:** a listening page will be at `assets-src/audio/m75/candidates/index.html`; the team uses its first pick until you choose.
### First rebirth at 2M (M75-REBIRTH-2M, your 2026-12-02 change; unflagged, it ships with your NEXT publish, Zone 7 or not)
- [ ] **After that publish: Shut Down All Servers** (Creator Dashboard > the experience > Servers, or "migrate to latest update"). A server
  still on the old code lets a player rebirth at 1M until it restarts. Players between 1M and 2M Power who have not rebirthed lose the
  ready badge until 2M; nobody who already rebirthed is touched; no save change. Evidence `verification/m75-rebirth-2m.md`.
### Notes
- Base rarity on pads is M8 (planning session first), not in this update. The Lucky Spin does not gain zone 7 (policy; default stands).
- Pacing proposal: ready for the Saturday 12 Dec event, with the second full regression run after the gate. The date is yours.

### M7.5: BLOCKED: manager, computer use for the creature import (orchestrator, 2026-12-02)
- [x] DONE 2026-12-02 (access granted, creatures imported: `verification/m75-model-import.md`). Was: Reply in the build chat so the access card for **Roblox Studio** comes up again, and allow it. The main session then imports the eleven Zone 7 creatures itself (15 FBX + one texture, group-owned). Nothing else is needed from you for it. Until then the creatures run on stand-in boxes and every look on screen is UNVERIFIED.

### Map question before Zone 7 (orchestrator, 2026-12-02; the map rule, 2026-11-30)
- Zone 7 is a new area. Make a map mockup (top-down plan + views) for it before its world build in part two? ANSWERED 2026-12-02: the manager approved the Zone 7 FigCraft mockups ("cool. I love it"); the build follows them. Was: Default: no; the builder
  extends the lane end as `m7-spec.md` 3 describes (room, Big Stomp, Big Bag moved 200 studs). Part two's world work waits for this
  answer or the default, after part one's gate.

### Computer use for the main session (orchestrator, 2026-12-02)
- The M7 giant's model is built (`assets-src/models/m7/`, 11,752 triangles) but its import is Studio's File > Import, which needs
  computer use. Reply in the chat ("go ahead") and approve the Roblox Studio access card: the main session then imports it under the
  group, saves to Roblox (the overnight fixes too) and does the on-screen checks. Until then the giant runs on a stand-in model.

### M7 HUD (orchestrator, 2026-12-02)
- The event chip was also the button that opened the events list (Boss Hours, Titan Hours, Rush Weekend in your local time). With the chip
  gone, should the list live somewhere (e.g. a row in Rewards), or go? Default: it goes; the start notifications remain. ANSWERED 2026-12-02: "Put it in Rewards". DONE: the EVENTS tab in Rewards (M7-HUD-5).

- 2026-12-02: Zone 7 looks APPROVED by the manager ("cool. I love it"): Dino Studs, the 11 creatures as drawn, Rascal Ringtail, the zone plan and views.

### M8 opens with a planning session (your ask, 2026-12-02)
- Before any M8 building: a session with you on rarity on base pads (rarer = larger and cooler; mockups of shine / outline / size options) and every open question and mockup. Agenda: top of `requirements/m8-plan.md`.
- **ANSWERED 2026-12-03 ("APPROVED", Event created) Rush Weekend Event cover (2026-12-03):** ready for your look: `assets-src/page/export/event-rush-weekend-a-1920x1080.png` (option A on a real Zone 5 Rare Rush capture). Slightly soft (enlarged from 1008 x 567); a Higgsfield 2k pass would sharpen it (needs a top-up, balance 0.49). Not opened in the FigCraft app: the app-access request timed out overnight. **Say "approved" and the Event is created (Sat 2026-12-05 00:00 UTC to Mon 2026-12-07 06:00 UTC); it is only true if you publish before then.**
- **The open place (2026-12-03 02:25):** the boss lab and Zone 7 are ON in edit mode for your review, on top of the last save (02:18, flags off, no lab). Before any save you publish from: run `studio/RemoveReviewLine.lua` and switch ZONE7 off (or just reopen the place without saving), then `studio/checks/PreSaveFlagWorld.lua` must print SAFE TO SAVE.

## 2026-12-03 Rush Weekend Event is live on the page
- Created and public: https://www.roblox.com/events/2459887242389357329 (Sat 2026-12-05 00:00 UTC to Mon 2026-12-07 06:00 UTC; Fri 4 Dec 4:00 PM to Sun 6 Dec 10:00 PM your time).
- **Yours: publish the game before Fri 4 Dec 4:00 PM Pacific**, or Rush Weekend will not be running when the card says it is. If the publish slips, tell me and I set the event Private or move the dates.
- The cover may take a while to appear on the public page (Roblox reviews the image); until then it shows the game thumbnail.
