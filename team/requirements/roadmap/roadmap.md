# Huss for Bosses: the roadmap after the manager's picks

Game-designer, 2026-11-30. Source: `manager-picks-2026-11-30.md` (the manager's words, the spec), `../m7-plan.md`,
`../next-update-options.md`, the Config modules and `Data/Schema.lua` as they stand today (save version 5).
Paper only: nothing here ran in Studio and there is no live data yet. Sizes assume the team's stated speed (a zone's
dressing in hours, about ten creatures a day) and include checks.

**How to read it.** What the manager said is written as fact. Anything I added to make an idea buildable is marked
**(proposal)**: the manager can strike it and the rest still stands. Specs: M7 in `m7-spec.md`; M8 and M9 get their
own specs when the manager runs them.

The manager's direction, said back: improve the core loop; build M7 now and advertise it as an **ongoing event**;
fix the spending problems honestly; add as much of the list as fits; the weekly day-7 special (read as "the koala
weekly thing"; the manager asked for a **red panda**, no koala is named anywhere else) and the **new zone** belong to
the first update. Zones are not locked. F8 stands: nothing is taken from another player.

---

## 1. The roadmap in one table

| Milestone | Update | How it is released (team proposal) | Run with | Contents (the manager's numbers) | Size | Ships |
|---|---|---|---|---|---|---|
| **R0, the save step** | Update 1 | quiet (invisible) | first task of M7 | Save version 6: every new field M7 needs, plus three silent counters that are worth starting on day one (section 4) | data-engineer half a day, tech-lead 2 hours | Before release if the release can wait half a day; otherwise with M7 part one |
| **M7 part one**, "The Giant + Boss Hours", an ongoing event | Update 1 | EVENT: the Giant + Boss Hours (card + Sat 2026-12-05 or the first Saturday it is ready). Calendar chip, zone goals, Underdog, Huss Meter, pet prompts: quiet, switched on with it or earlier | `/build huss-for-bosses until M7` | #7 the giant and Boss Hours; #8 the calendar chip and list; zone goals (chip, READY, TOO STRONG); #15 Underdog; #12 Server Huss Meter; #16 pet prompts and "see what you paid for"; #9 the weekly rotation rule with the red panda shown as next week's silhouette | 4 days, 9 roles | Saturday 2026-12-05, 14:00 UTC |
| **M7 part two**, "The wall cracks" (same event) | Update 1 | EVENT: Zone 7 + the red panda (short card) | same line; the build goes on after part one's gate | #6 Zone 7 with ten new creatures, its hazard and its carry mechanic; #9 the red panda special, live | 4 to 5 days, 8 roles | Target Wednesday 2026-12-09; latest Saturday 2026-12-12 |
| **M8**, "The Boss Book" | Update 1 | Boss Book: EVENT (a collection launch is worth a card). Stars, rebirth perks, bag upgrades: quiet. Fusion machine: quiet (or a small card if the manager wants one) | `/build huss-for-bosses until M8` | #1 Boss Book; #2 Star bosses; #3 rebirth perks; #5 bag upgrades; #4 the fusion machine. Side task, look only: #21 two example bases built off to the side | 9 to 11 days, 8 roles | Saturday 2026-12-19 for the Book, Stars and perks; bag upgrades and fusion the Saturday after if they are not ready (section 3) |
| **M9**, "Champions" | Update 1 | Boss rush: EVENT. Quests, glove skins and the Locker, like boards, the group glove: quiet (gloves become an event only if tied to one). Event-only skins ride their event | `/build huss-for-bosses until M9` | #10 daily quests and the weekly chain; #11 weekly boss rush with a best-time board; #13 visit and like bases, like boards; #19 glove skins and punch effects; #17 event-only pet and boss skins | 10 to 12 days, 9 roles | January, two Saturdays (2027-01-09 and 01-16) |
| **M8b**, "The Bigger Base" | Update 1 | quiet (an update-note line: "your base can grow") | `/build huss-for-bosses until M8b` | #21 the expanded base (example B: 27 spots, terraced, 126 deep): locked until rebirth 1, then a very large cash price, or Robux at once; needs the hub enlarged (`m8-plan.md`, M8b) | tech-lead 1, builder 3, scripter (opus) 2, gui 1, designer 0.5, perf and qa 1.5 (producer paper guess; the hub spec resets it) | Target Saturday 2027-01-02, after the fusion drop; never before release |
| **M10**, "Season 1" | Update 2 | EVENT: Season 1 | `/build huss-for-bosses until M10` | #20 the season pass, shape B (Stamp Card, five stamps, a free glove first, a gold row of paid cosmetics, a season creature); needs M9's Locker and gloves (`m10-plan.md`) | Designer sizes it; paper guess 4 to 5 days | Spec week of 2027-01-18; ships Saturday 2027-02-06 |
| **Plan notes, 2026-11-30 (second round)** | - |  | | The Boss Book: a creature enters when first PLACED in the base ("captured"); one Book that grows (46 with Zone 7); zone rewards give spin tickets AND a permanent bonus. Gloves: all ideas accepted; the group-join reward becomes a free glove (M9). No mantis: the art-director proposes another new creature (M7 part two) | | |
| **Future, noted** | Update 2 (running list) | later: decided per item | | #18 "customize your layout": a plot editor that shows only on your own land, camera above the plot, changes shown as you scroll, paid plot changes (holders, bags, designs). #14 tag-team fights | | After M9 |

**Regrouped 2026-11-30 (the manager: "m7-9 should be included in the first update. m10 should be second update along with anything else we find along the way.").** The milestones M7 to M10 stay the build units (`/build huss-for-bosses until M<n>`). The **update** is the release grouping on top: Update 1 = R0, M7 (both parts), M8, M8b, M9 and the Huss Boxing Ring; Update 2 = M10 plus what we find along the way. No feature changed. The Saturday dates in the "Ships" column are each milestone's own pacing. Update 1 goes live in parts, each when its flag is switched on (section 1b). Everything from M7 on is built behind feature flags, off for players on Live, so bug fixes can be published at any time (`../m7-plan.md`, task W0-FLAGS).

## 1a. Update 1 and Update 2

### Update 1: "the first big update / event"
| What | Where | Size (role-days from the plans; the designer's work is already counted inside the plan rows) |
|---|---|---|
| R0 save v6, M7 part one (giant, Boss Hours, calendar, zone goals, Underdog, Huss Meter, pet prompts, day-7 rule) and part two (Zone 7 with ten creatures, red panda) | `../m7-plan.md` | 0.5 + 9.25 + 10 = **19.75** |
| M8: Boss Book, Star bosses, rebirth perks, bag upgrades, fusion machine | `../m8-plan.md` | 4.5 + 2.5 + 4 + 5 + 7.5 = **23.5** |
| M8b: the expanded base (hub enlarged) | `../m8-plan.md` | 1 + 3 + 2 + 1 + 0.5 + 1.5 = **9** (paper guess; the hub spec resets it) |
| M9: quests, gloves and the Locker, event skins, likes, boss rush, the group glove | `../m9-plan.md` | 4.5 + 7 + 3.5 + 5 + 6.5 = **26.5** |
| **The Huss Boxing Ring** (players fight each other; power counts; works unlike a boss fight) | `boxing-ring-spec.md` (the game-designer is writing it; **not designed here**) | **Not sized yet.** Slot kept: the spec sizes it; the total below grows by that number |
| **Total** | | **78.75 role-days without the ring**, plus the specs and contracts the plans list (not summed in the plans), plus the ring. About 31 to 37 working days end to end in the plans' own calendar sizes (M7 8 to 9, M8 9 to 11, M8b about 5, M9 10 to 12), because the milestones run in order |

**Earliest honest date for all of it built and gated at the plans' own sizes: Saturday 2027-01-16** (the plans' last Update 1 date: M9's second drop), **plus the ring's size** (each ring week moves it a week unless the ring is built beside M9 by roles that are free). That is **six weeks after** Saturday 2026-12-05, the date the Giant was planned for. It assumes launch-week faults do not take the team from the build and the holiday week costs nothing; both are guesses. The plans do not run the M6 formal gate; it stays unrun in these numbers.

### Update 2: "Season 1 and what we find along the way"
| What | State |
|---|---|
| M10 Season 1 (season pass, shape B; free glove first, gold row, season creature) | `../m10-plan.md`; paper guess 4 to 5 days; spec after Update 1 has real numbers (the plan's own date: Saturday 2027-02-06; moves with Update 1) |
| **Running list: what we find along the way** (add to it; nothing here is built until planned into M10 or a later milestone) | |
| #14 Tag-team fights | The manager: "maybe in a future update. not for now. but keep note." |
| #18 "customize your layout" (plot editor, paid plot changes) | `../m8-plan.md`; the like boards (M9) come first |
| Daily quests, if cut from M9 | Not cut now. Listed only if the M9 gate cuts them |
| Shape A season pass (ten tiers, paid track), shape C | `../m10-plan.md` "Future notes": a later decision with numbers; C not planned |
| A returning-season sale (past rewards in a stated shop sale) | `../m10-plan.md`: the first sale is not part of Season 1 |
| A sold limited-time event item | `../m9-plan.md`: Update 1's first event item is earned; selling one needs the manager's yes, a price and a real end |
| Cross-server Titan Hour and callouts | Deferred (decision 24, `board.md`) |
| The two extra pet prompts (`fightTimeout`, `longCarry`); the Lucky Spin gaining Zone 7 | `../m7-plan.md`: not built, defaults |
| Whatever the ads, the funnels and the first live days show | Added here as found, dated |

### 1b. How Update 1 goes live: DECIDED by the manager (2026-11-30)
The manager: "yea I guess we can release it in parts ... a lot of the m8 features I don't think need an event. we can just release those as small QOL improvements." So **option (b)**: Update 1 is one named effort that goes live in parts. Each feature is switched on for players (its flag, `m7-plan.md` W0-FLAGS) when it has passed its gate. **Not everything is an event.** Only pieces that suit one get an Event card and a Saturday; the rest ship quiet, at any point, with at most a line in the game's update note. The "How it is released" column in section 1 is the **team's proposal** (the manager changes any row):
| Release kind | Pieces (proposal) |
|---|---|
| **Event** (card, date) | The Giant + Boss Hours; Zone 7 + the red panda; the Boss Book (a collection launch is worth a card); the Huss Boxing Ring; the boss rush; Season 1 (Update 2) |
| **Quiet** (QOL; update-note line at most) | Pet prompts, Underdog, the zone-goal chip, calendar chip, Huss Meter (with the Giant or earlier); Star bosses, rebirth perks, bag upgrades, the fusion machine (or a small card if wanted); the expanded base; quests; like boards; glove skins and the Locker (an event only if tied to one) |
What each costs: every part has its own gate, flag flip and local commit (about a day on top of its build); only events need card text and a Saturday; the Event card's end date stays the real end of that event. The date is no longer one date: the earliest all of Update 1 is **built** is still Saturday 2027-01-16 plus the ring (section 1a), but players get parts from the first Saturday a part is ready. Cadence caution kept: events are spaced (`vault/patterns/visible-live-ops-event-cadence.md`); quiet releases are not events and do not count against it.
**Publishing:** the manager always publishes. The main session saves the place to Roblox and prepares the build (checks passed, flags right, committed locally) and tells the manager it is ready (`release-readiness.md`, section 5).

---

## 2. M7, the first update, sold as an ongoing event

### 2.1 Does Zone 7 fit by Saturday with everything else? No, not safely.

Said plainly, with the reasons:

| Fact | Why it matters |
|---|---|
| Tuesday to Friday is four working days. `m7-plan.md` already fills them with the giant, the clock and the zone goals. | Zone 7 would be added on top, not swapped in. |
| Zone 7 is not only a room and creatures. Every table that runs 1 to 6 changes: `ROLL_ODDS`, `ZONE_MIX` (rows and a new column), `POWER`, `INCOME`, the gate formula's end (`LANE_END_Z` 1436 becomes 1636), `SPECIAL_LEVEL_CAP`, `specialPriceZone`'s clamp, the hazard list, the Titan's zone pick, Rare Rush's zone pick, the zone strip, lighting, streaming, the spin's zone picker, every check that loops 1 to 6. | That is the scripter and the tech-lead for a day and a half, and then the whole regression, because coordinates and tables moved. |
| The manager asked for **ten** creatures. A zone has six tiers, one creature id per tier (`z<zone>_t<tier>`). Ten means four tiers get a second creature, and the id form gains a case. | A structural change inside the id parser, read by saving, the spin, the plot, the panels. Small, but it is the kind of change that needs its own check. |
| The game goes live with the M6 final gate and the two-device checklist not run (`handoff-m6.md`). | Launch week will turn up faults. They outrank new content. |
| The Big Bag stands exactly where zone 7's room goes (plinth at Z 1456 to 1496; the room would run 1436 to 1636). | A world rebuild of the lane's end, plus the hills behind it. |

So M7 is **one event in two parts**. That is also what "ongoing event" is good for: the card stays up, and the
second drop lands inside it.

- **Part one, Saturday 5 December.** The giant, Boss Hours, the calendar, zone goals, Underdog, the Huss Meter, the
  pet prompts. Everything in it stands on systems that are built and checked. In the world, the lane's end wall
  shows **cracks and a glow** from day one, and the zone strip shows a seventh slot marked "???": the teaser for
  part two, built in an hour by the builder.
- **Part two, target Wednesday 9 December, latest Saturday 12 December.** The wall is gone; Zone 7 is open; the red
  panda is live. It lands on or before the giant's last weekend, so the two stack. The red panda is not needed
  sooner: a player who joins on release day and claims every day reaches week 2's day 7 on 13 December at the
  earliest.

Work on part two starts on Tuesday in parallel where roles are free (the theme pick, creature briefs, models). Only
its server tables and world rebuild wait until part one's gate is passed.

**If the manager wants all of it on Saturday anyway**, this is the order to cut, first to last. Each cut is a clean
one:

1. The second creature of four tiers (ship six creatures on Saturday, the other four in part two).
2. Zone 7's carry mechanic, the Stampede (the zone ships with its hazard only).
3. The Huss Meter moves to part two.
4. The pet prompts move to part two.
5. If still short on Thursday night: Zone 7 itself moves to part two, which is the split above.

The giant and Boss Hours are never cut: the Event card names them.

### 2.2 What M7 contains

| # | Piece | Part | Stands on |
|---|---|---|---|
| 7 | The giant, Boss Hours, the five-win reward ladder | one | Titan path, the fight, Champ Roo's `special` rules, `Boosts.addTimed` |
| 8 | Calendar: the HUD chip and the list; daily Titan Hours; Rush Weekend | one | `Config.Events.GLOBAL.TITAN_HOUR` (its time list is empty today), Rare Rush |
| - | Zone goals: next-zone chip, "ZONE n READY", TOO STRONG | one | The zone strip (M6-ZS), `Fight.BANDS`, the guide arrow |
| 15 | Underdog callout | one | The event banner queue |
| 12 | Server Huss Meter | one | The server's accepted bag releases, `Boosts.addTimed`, the banner |
| 16 | Pet prompts (`Config.Pets.OFFER`, never built) and bonus chips that show a paid effect where it works | one | The loss toast, the away panel, the Pets screen, the Shop funnel's `pointOfNeed` source |
| 9 | The day-7 rotation rule; the red panda special | rule and silhouette in one, creature in two | Champ Roo's whole path, `daily.weeks` |
| 6 | Zone 7: room, ten creatures, hazard, the Stampede carry | two | The zone recipe, the creature pipeline, hazards, Carry and Boosts |

### 2.3 Sizes

| Part | Role (suggested model) | Days |
|---|---|---|
| R0 | data-engineer (opus), tech-lead (opus) | 0.5 |
| One | game-designer done (this spec); art-director (opus) 1; modeler-3d (opus) 1; animator-vfx (opus) 1; scripter (opus) 2.5 across two agents; gui-designer (sonnet) 2; audio-specialist (sonnet) 0.5; qa-exploit-reviewer (opus) 0.5; performance-optimizer (opus) 0.25; producer (sonnet) 0.5 | 4 calendar days |
| Two | art-director 1; modeler-3d 1.5 (eleven creatures); animator-vfx 1.5; builder (sonnet) 1; scripter 2; tech-lead 0.5; gui-designer 0.5; audio 0.5; qa and performance 1; economy paper run by the game-designer 0.5 | 4 to 5 calendar days |

### 2.4 The Event card

- **Title pattern:** "THE GIANT + BOSS HOURS" (a name for the thing, plus the habit it starts). Unchanged from
  `m7-plan.md`.
- **What the teaser hides:** the giant itself, that you can take it home, the stars. And, new: that the wall at the
  end of the lane is going to open. The card's "after launch" text adds one line: "And something is cracking the
  wall at the end of the lane..."
- **Part two gets its own short card or an update announcement, not a second big campaign:** title pattern
  "THE WALL CRACKS: ZONE 7", teaser shows the real end wall split open with light behind it and ten black
  silhouettes; it hides the theme, the creatures and the carry mechanic. Create it in the launch hour of part one,
  so the busiest hour carries the next notice (`vault/observations/2026-11-30-throw-food-for-animals-update-cadence.md`:
  one game, **unverified**).
- Honest wording (`vault/patterns/honest-offer-wording-true-dates-no-permanent-sale.md`, docs): the end date on the
  card is the real end; nothing in the event is sold.

---

## 3. M8 and M9: the loop-deepening set

Grouped by what shares a save change and a screen. Inside a milestone the order is smallest and safest first; each
row can ship as soon as its own gate passes.

### M8, "The Boss Book" (collection, and what a rebirth changes)

| Order | # | Feature | Depends on | Shares | Roles and days | Notes |
|---|---|---|---|---|---|---|
| 0 | 21 | Look-only: two example bases off to the side, one two storeys tall, one with extra spots, both full of bosses | Nothing | Nothing saved | builder (sonnet) 0.5; the orchestrator's screenshots | The manager looks and answers. Not a feature yet. |
| 1 | 1 | Boss Book: every creature a silhouette until beaten, kept through rebirth, a reward per page and per zone. The manager asked for **an icon and a FigCraft draft of the book first** | Save field `book` (R0 starts counting on day one) | The Book screen | art-director + gui-designer 2 (icon, FigCraft draft, approval, build); scripter (opus) 1; checks 0.5 | With Zone 7 the book has 46 zone creatures, plus a specials page. The FigCraft draft can be made during M7 so it is approved before M8 starts. |
| 2 | 2 | Star bosses: after the first rebirth, a chance a win gives a starred boss with double income | The boss entry's `variant` (exists; add the value `star`); the Book shows a star row | The Book screen, the win reveal | scripter 1; animator-vfx + art-director 1; checks 0.5 | Chance 2% + 1% per rebirth, at most 10% **(proposal, from the options sheet)**. Not gold, not champion teal. Odds shown on the rebirth screen. |
| 3 | 3 | Rebirth perks: pick one of three permanent perks each rebirth | Save field `perks`. Players who already rebirthed get their picks on first join | The rebirth screen | game-designer 0.5 (the perk table and the paper run); scripter 1.5; gui-designer 1.5; checks 0.5 | Every perk is a new multiplier or option: it goes through the economy sheet first (`sources-sinks-and-expected-value.md`, docs). |
| 4 | 5 | Bag upgrades you can see: the bag changes look and gains a combo at power milestones | Save field `powerBest` (R0 starts it on day one, so milestones count from release) | The bag, the Upgrades panel | game-designer 0.5; modeler-3d 1 (bag looks); scripter 1.5 (the combo rule is a change to the server's punch judging: opus, with a security read); animator-vfx + audio 1; checks 1 | The combo touches the one client value the server believes (the burst report). Highest-risk code in M8 after fusion. |
| 5 | 4 | The fusion machine: carry three of the same boss into a machine, get a bigger, stronger one | The boss entry gains `fused`; the Book gains a fused mark | A machine in the hub (world build), the carry, a confirm panel | game-designer 0.5; builder + modeler-3d 1; scripter 2.5 (opus; carry-in, the three-to-one write in one save, bought and special rules); animator-vfx + audio 1; gui-designer 1; qa-exploit-reviewer 0.5; checks 1 | The largest piece. It destroys two bosses, so it needs a clear confirm, and one write that cannot half-finish. If it is not ready on 19 December it ships the Saturday after. |

**Event card for M8.** Title pattern "THE BOSS BOOK + STAR BOSSES". The teaser shows the real book closed, with
black cut-outs flying out of it and one outlined star. It hides: how many pages, the page rewards, what Stars pay,
and the machine. If fusion ships a week later, it gets the follow-on card "THE FUSION MACHINE" with the machine
under a dust sheet in the hub (build the sheeted machine into M8's first drop as the teaser). Submit the card seven
days ahead this time, so it can be put forward for Roblox's featuring
(`vault/roblox-docs/experience-events-and-update-announcements.md`, docs).

### M9, "Champions" (reasons to come back each day and week, and other players)

| Order | # | Feature | Depends on | Shares | Roles and days | Notes |
|---|---|---|---|---|---|---|
| 1 | 10 | Daily quests, three a day, and a weekly chain | Save field `quests`; the silent `stats` counters from R0 | The Rewards screen (a second tab) | game-designer 0.5; scripter 1.5; gui-designer 1.5; checks 1 | A missed day costs nothing. Rewards on the economy sheet (`quests-and-dailies-as-a-steady-drip.md`, docs). |
| 2 | 19 | Glove skins and punch effects (`glove-skins-ideas.md`) | Save fields `owned`, `equipped`; a Locker screen | The Locker screen | art-director 1; modeler-3d 1.5; animator-vfx 1.5; scripter 1; gui-designer 1.5; checks 0.5 | Earned ones first. Paid ones need new passes or products: a dashboard change the pack never approved, so the manager's yes per item. |
| 3 | 17 | Event-only pet and boss skins | The Locker (`owned`); pets today are passes, so an earned pet needs the Pets system to accept a second kind of ownership | The Locker, the Pets screen | scripter 1.5 (opus); modeler-3d 1; gui-designer 0.5; checks 0.5 | The first event item is **earned, not sold (proposal)**. A sold limited-time item is the manager's call, with a real stated end. |
| 4 | 13 | Visit and like bases, with like boards | Save field `likes`; an ordered store for the boards | A like button on other plots, boards in the hub | scripter 2 (opus); builder 0.5; gui-designer 1; qa-exploit-reviewer 0.5; checks 1 | Likes are given in the same server, so both saves are open: no inbox needed. Limits against alt accounts in the spec. Giving-type interaction has the cleaner evidence (`interact-with-other-players-progress.md`, multi-source). |
| 5 | 11 | Weekly boss rush: a fixed gauntlet of five, timed, a best-time board | Save field `rush`; an ordered store per week | A rush gate in the hub, the board | game-designer 0.5; scripter 2.5 (opus; a timed run judged by the server only); gui-designer 1; animator-vfx + audio 1; qa-exploit-reviewer 0.5; checks 1 | Paid pets change fight speed. The fairness line allows it; on a public board it will be noticed. One question for the manager below. |

**Event card for M9.** Title pattern "BOSS RUSH: FIVE BOSSES, ONE CLOCK". The teaser shows five black silhouettes
in a row under a stopped clock reading "??:??". It hides which five, the board prizes, and the gloves. Quests and
likes do not need a card: they are habits, an update announcement is enough.

### Between milestones

Saturday 2026-12-26 falls in a holiday week. Keep the slot with something that costs no build: the giant's return
for the weekend (the card never promised it would not return), or a Rush Weekend with doubled Titan Hours. The
vault's caution, once: weekly updates burned a team out in one source, and official guidance is cadence content
every two weeks to a month (`vault/patterns/visible-live-ops-event-cadence.md`, docs for the cadence).

---

## 4. Every new saved field, in one table

Today's save is version 5. `Schema.reconcile` fills a missing key from its default and **drops any key the schema
does not know**, and an older server answers "newer" to a newer record (M6-CT1-2). So: new keys cost nothing to add
early, and no old code may be published after a version goes live.

**Recommendation: one step, version 6, before or right at release, holding every row below marked v6.** There are
no player saves to migrate today. If the release cannot wait half a day, v6 ships with M7 part one; the loss is five
days of the three silent counters (the fallback column says how they are filled then).

| Field | Shape and default | Written by | Rebirth | Needed by | Version | If added after release |
|---|---|---|---|---|---|---|
| `specials` | `{ [specialId] = { got = true, stars = 0..4 } }`, default `{}` | Rewards (day 7), Events (the giant) | kept | **M7 part one** (giant stars; "already owns it" in the rotation) | v6 | A record that holds a Champ Roo gets `sp_champ = { got = true, stars = 0 }` |
| `events` | `{ [eventId] = { window = 0, wins = 0 } }`, default `{}`. `window` is the last Boss Hour index won | Events | kept | **M7 part one** (one win per hour must survive a rejoin and a server hop) | v6 | Empty |
| `offers` | `{ [offerKey] = lastUtcDay }`, default `{}` | Shop (pet prompts) | kept | **M7 part one** | v6 | Empty |
| `flags` (exists) | new true-only keys `ZoneReady2` .. `ZoneReady7`, `MeterSeen`, `GiantSeen`, `CalendarSeen` | Zones, Events | kept | **M7 part one** | no change | - |
| `zonesBeaten`, `zonesSeen` (exist) | accept 7 | Fight, Zones | kept | **M7 part two** | a validator range, and a version bump because records may now hold `z7_*` ids and the new specials (as v5 did for Champ Roo) | - |
| creature ids | `sp_giant`, `sp_scrap` (the red panda; the string is the tech-lead's), `z7_t1` .. `z7_t6` and four second creatures | - | - | **M7** | v6 if the ids are declared before release; otherwise a no-op bump with part two | - |
| `powerBest` | number, default 0: the highest Power ever held | Bag | kept | M8 (#5 bag milestones). **Silent writer from v6** so milestones count from day one | v6 | `max(power, Rebirth.REQUIRED[rebirths])` |
| `book` (captured rule, 2026-11-30) | `{ seen = { [creatureId] = wins }, star = { [creatureId] = true }, fused = { [creatureId] = true }, claimed = { [pageKey] = true } }`, default four empty tables | Fight (at each win), Book | kept | M8 (#1, #2, #4). **Silent `seen` writer from v6** so nobody's first week is lost | v6 | `seen` gets 1 for every creature now placed or in the crate; earlier wins are gone |
| `stats` | `{ wins, perfects, counters, carries, titans, underdogs, meterFills, giantWins }`, all 0: lifetime counts | Fight, Bag, Carry, Events | kept | M9 (quests read deltas; glove unlocks read totals). **Silent writers from v6** | v6 | All 0 |
| boss entry `variant` (exists) | new value `star` in `Ids.VARIANTS` | Fight | as the boss | M8 (#2) | v7, no migration | - |
| boss entry `fused` | optional number 1 or 2 on a placed or crated boss | Fusion | as the boss | M8 (#4) | v7, no migration | - |
| `perks` | `{ [perkId] = level }`, default `{}`. Picks owed = `rebirths` minus the sum, so nothing else is saved | Rebirth | kept | M8 (#3) | v7 (or v6 as an empty table) | Empty; owed picks are offered on the next join |
| `quests` | `{ day = 0, list = {}, allClaimed = false, week = { id = 0, step = 1, prog = 0 } }` | Quests | kept | M9 (#10) | v7 | Default |
| `owned` | `{ gloves = {}, fx = {}, skins = {}, pets = {} }`, maps of id to true | Locker, Events | kept | M9 (#17, #19) | v7 | Default |
| `equipped` | `{ glove = "", fx = "", skins = {} }`; `skins` maps a creature id to a skin id | Locker | kept | M9 (#17, #19) | v7 | Default |
| `likes` | `{ total = 0, weekId = 0, week = 0, gaveDay = 0, gaveTo = {} }`; `gaveTo` holds at most 10 user ids for today | Likes | kept | M9 (#13) | v7 | Default |
| `rush` | `{ weekId = 0, bestMs = 0, tries = 0 }` | Rush | kept | M9 (#11) | v7 | Default |
| `season` | `{ id, stamps, claimed, gold }` (the data-engineer's shape; the creature goes in `specials`, cosmetics in `owned`) | Season | kept | M10 (#20, approved 2026-11-30) | **v8** | Default |
| `baseExpanded` | boolean, default false; spots 18 to 27 accepted by the validator and used only when true | Shop, Base (cash or pass) | kept (default; designer confirms) | M8b (#21, example B chosen) | **v7 reserved** (or v8 with M8b) | Default false |
| Book `captured` | the Book's record is written on the place path ("captured"), not at a win | Base (place) | kept | M7 R0 writer, M8 Book | v6 | A v5 record's placed bosses are marked captured on first load |
| `plot` (themes, holders) | not designed until #18 is decided (#21 is `baseExpanded`) | - | - | - | later | - |

So (updated 2026-11-30): **three versions for the whole roadmap**: v6 (release or M7), v7 (M8, carrying M9's tables and the reserved `baseExpanded` flag), v8 (M10's `season`). An
empty default is free. Every new field goes in `Schema.PROTECTED` with one owner in `Schema.CLAIMS`, and in
`Config.Rebirth.KEPT`. The data-engineer follows the `roblox-data` skill; the shapes above are the designer's needs,
and the data-engineer may reshape them as long as each "needed by" still holds.

Stores outside the player record (the `roblox-server-data` skill): `HFB_<Env>_Likes_All` and
`HFB_<Env>_Likes_<weekId>` (ordered, M9), `HFB_<Env>_Rush_<weekId>` (ordered, M9). M7 needs none: every server reads
the same UTC clock, so Boss Hours, Titan Hours and Rush Weekend need no messaging.

---

## 5. Spending: what "fix our spending issues" means on this roadmap

| When | What | Kind |
|---|---|---|
| M7 | The two pet prompts the pets record lists as never built, with a hard cap. Bonus chips that show each paid effect at the moment it works (the manager's own playtest read three working pets as broken because nothing showed them) | Honest and small: nothing new is sold |
| M7 | Not done: an event item for Robux. Nothing in the event is sold | - |
| M9 | Glove skins and punch effects (expression). Event-only pet and boss skins. Earned ones first; each paid one is a new pass or product at a price the manager sets | Expression |
| After M9 | #18 paid plot changes; #20 a season pass if approved | Expression; a paced bundle |

Rules that hold across all of it: prices shown before the Roblox prompt; no fake timers; no offer that appears
because the player just lost and pushes them to pay to undo it; nothing sold that an event gives free; anything
random that Robux can reach shows its odds and is hidden or replaced for players Roblox marks as restricted
(`vault/roblox-docs/paid-random-items-policy.md`, docs, checked 2026-11-11; re-check by 2027-02-11). None of M7's
additions is random or paid.

---

## 6. Patterns this roadmap leans on (for `team/decisions.md` and `/retro`)

| Pattern file | Evidence | Where |
|---|---|---|
| `visible-live-ops-event-cadence.md` | docs (cadence) | The Saturday slot, the calendar, the two-part event |
| `end-the-first-session-wanting-more.md` | docs | Zone goals, the cracked wall, next week's silhouette, the Book |
| `core-loop-with-a-progression-engine.md` | docs | Stars, perks, fusion, bag upgrades |
| `add-depth-behind-gates-protect-the-first-session.md` | multi-source | Zone 7 at the far end; Stars and perks behind rebirth |
| `better-with-friends-first-version.md` | docs | The Huss Meter, likes |
| `interact-with-other-players-progress.md` | multi-source | Likes before anything that takes |
| `quests-and-dailies-as-a-steady-drip.md` | docs | M9 quests |
| `offer-at-the-point-of-need.md` | docs | Pet prompts |
| `sources-sinks-and-expected-value.md` | docs | Every reward number |
| `honest-offer-wording-true-dates-no-permanent-sale.md` | docs | The event's end, the prompts |
| `earn-the-return-without-manufactured-loss.md` | multi-source (a caution) | No streak loss, no pay-to-undo |
| `season-pass-starting-shape.md` | docs | `season-pass-brainstorm.md` |
| `update-safely-test-group-and-first-48-hours.md`, `soft-launch-then-grow-ads-never-rescue.md` | multi-source | Launch-week faults outrank content |

No pattern here has own-game evidence yet. The rotation of day-7 specials, Star variants, fusion and the Stampede
carry have no evidence in the vault at all: **unverified**.

---

## 7. Changes the producer should make to `m7-plan.md`

Exact edits. I have not touched the file.

1. **Title and first lines.** "M7: the first update, 'The Giant + Boss Hours', an ongoing event in two parts
   (part one Saturday 2026-12-05; part two target Wednesday 2026-12-09, latest Saturday 2026-12-12)". Add the
   manager's lines of 2026-11-30 from `roadmap/manager-picks-2026-11-30.md` under the existing quotes. Source line:
   add `roadmap/roadmap.md` and `roadmap/m7-spec.md`; where they differ from this plan, the spec wins.
2. **"What M7 builds", new rows.** The calendar (#8), the Server Huss Meter (#12), pet prompts and bonus chips
   (#16), the day-7 rotation and the red panda (#9), Zone 7 (#6), each pointing at its section of `m7-spec.md`. Mark
   each row "part one" or "part two" as in roadmap section 2.2.
3. **Row "The fight".** Replace with: "Zone 1's room. The giant's Power is 1.5 x the player's own, floor 40; the
   fight always uses the `hard` band, whatever the ratio; open once the tutorial is done. 30-second clock. One win
   per player per Boss Hour, saved." (m7-spec 1.2: the floor alone put a new player in the brutal band.)
4. **Row "Rewards".** Replace "+25% income each" with "+25% of the giant's own income each (x2 at four stars)". Add:
   "A player who sold the giant and wins again gets it back with its stars."
5. **Row "Boss Hours".** Add the exact clock: start 2026-12-05 14:00 UTC (1796479200); the last Boss Hour starts
   2026-12-14 11:00 UTC; the event is over at 12:00 UTC (1797249600), so the stated last day, Sunday 13 December,
   is whole in every time zone.
6. **Row "After the event".** Replace with: "The calendar is live from part one: Titan Hours daily at 01:00, 11:00
   and 19:00 UTC, and Rush Weekend. The chip shows whichever is running or next; during the event the giant wins
   ties."
7. **Row "Zone goals".** Remove "PROVISIONAL until the manager answers": the manager answered "don't block, keep
   going" and picked #15. Add `ZoneReady` flags and that Zone 7 joins the chip in part two.
8. **"Rules for this milestone", first bullet.** Replace with: "Save version 6 is the first task (R0, roadmap
   section 4): `specials`, `events`, `offers`, the new ids, and the silent `powerBest`, `book.seen` and `stats`
   writers. Through the `roblox-data` skill, with its own check. One win per hour cannot live in true-only flags
   without one flag per hour, and it must survive a server hop, so the no-new-key assumption is dropped." Keep the
   other bullets. Add: "Part one's gate does not wait for part two. Part two starts its server and world work only
   after part one's gate."
9. **Waves.** Add **W0-DATA** (data-engineer opus, tech-lead opus; today or Tuesday first thing). In W1 add the
   meter and the calendar windows (scripter, a second agent, opus) and the chip's list. In W2 add Underdog (already
   there), the pet prompts and bonus chips (gui-designer sonnet, scripter opus for the server-side cap), and the
   cracked-wall teaser (builder sonnet). Add **part two waves**: P2-W0 theme picked by the manager, creature
   briefs to models (art-director, modeler-3d, from Tuesday, in parallel); P2-W1 tables, ids, the world's end
   rebuilt, the Big Bag moved 200 studs (tech-lead, scripter, builder); P2-W2 hazard, Stampede, moves, sound, the
   economy paper run; P2-W3 full regression, performance on a phone-sized budget, the orchestrator's looks.
10. **Gate.** Split into "Part one gate" (today's ten items plus: the meter fills from server-counted releases only
    and its target follows the player count; the pet prompts respect their caps and never show in a first session;
    the rotation shows next week's special as a silhouette) and "Part two gate" (m7-spec section 3.9).
11. **Provisional answers table.** Row 3 becomes "Answered: open". Add a row "Zone 7's theme: the manager picks one
    of three (m7-spec 3.1); default Dino Studs" and a row "The red panda's name: the manager picks (m7-spec 2.3);
    default Rascal Ringtail".
12. **"After M7".** Replace with a pointer to `roadmap/roadmap.md` sections 1 and 3.
13. **`release-page-text.md` section 5** (the producer or live-ops): add the part-two line to the after-launch
    text, and the second card's title and teaser from roadmap section 2.4.

---

## 8. Assumptions, and what only real play can settle

- The team's speed is as stated. If eleven creatures take two days, part two moves to Saturday 12 December.
- The paper model's minutes are for an efficient non-payer; ratios are more reliable than the minutes.
- Roblox servers running old code keep running after a publish until they are migrated. The manager should use
  "migrate to latest update" after each publish, or an old server shows a temporary profile to a player with a
  newer save (safe, but it reads as lost progress for that session).
- Only live data settles: whether hourly-for-ten-minutes is the right beat for the giant; whether the meter makes
  full servers stickier; whether Zone 7 before the first rebirth is a real choice or ignored; whether the pet
  prompts lift the Shop funnel without lifting quits after a loss.

---

## 9. Updated 2026-11-30 (the manager's second and third rounds; producer)
The numbers in this file are the designer's paper from the morning; where they differ from the plans, the plans win (`../m7-plan.md`, `../m8-plan.md` with M8b, `../m9-plan.md`, `../m10-plan.md`).
- **Boss Book:** approved as drafted; a creature enters when first placed in the player's own base ("captured"); BOOK takes a HUD tile and SETTINGS goes to the corner gear; a finished zone gives the spin tickets and a permanent bonus that survives rebirth (+5% income for that zone is the draft's example; the designer confirms); one Book that grows (36, 46 with Zone 7), reading its list from the skin and config.
- **Season pass:** approved as shape B: M10 (not M9: it needs M9's Locker and gloves).
- **Expanded base:** example B chosen; M8b after the Book and the fusion drop; the hub is enlarged; the risky part is the hub.
- **Gloves:** every idea accepted; pass rewards allowed; the free-track first stamp is a free glove; the join-the-group reward becomes a free glove in M9.
- **Creature idea:** the mantis was dropped; the art-director proposes a different new creature (M7 part two).
- **Prices:** the suggested ranges, figures in `../../manager-todo.md`.
- **Release order:** the manager wants M7 in "at a minimum" before release and also to publish today: not decided by the team; `../../release-readiness.md`.

## 10. Ideas from the manager (not scheduled; for `/ideate` and a later plan)
- **2026-12-03, zones gated by rebirths.** The manager: "I think it would be nice if we gate zones by rebirtshs. but I think that can be a future update. like a special side zone that requires 5 rebirths or something. just an idea for future." Today zones are not locked (decision of 2026-11-30); this would be a new, optional side zone behind a rebirth count, not a change to zones 1 to 7. Not scheduled; needs the game-designer and a map mockup before any build.
- **2026-12-03, the other giants for other zones.** The manager picked Grumble Hill as the giant and said "we can add the others in future updates for other zones": Thunder Hippo and Castle Clobber (`requirements/m7-giant-look.md`) as future giants. Not scheduled.
- **Every future zone gets its own Stampede (the manager, 2026-12-03, after the M7.5 playtest):** "all future zones should have their own stampede models, and go faster each zone." A rule for every zone after 7, not an idea to weigh: each new zone's pack is its own creature models in that zone's theme (zone 7's is the raptor pack), and its carry speed is higher than the zone before it. Zone 7 is the base: 110 until gate 1, where the pack ends (`Config.Boosts.STAMPEDE.zoneWalk`, `endsAtGate1`). What the plan for zone 8 must settle: the speed per zone (today one number, so it becomes per zone), the pack models in the map and style mockups, and the checks that showed their limits at 110 (the movement check's 0.25 s span, Big Stomp's one-frame hit margin, every lane hazard still able to hit a pack carrier).
