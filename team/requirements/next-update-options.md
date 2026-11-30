# Huss for Bosses: options for the next update

Game-designer, 2026-11-30. An `/ideate` pass. **Nothing here is built and nothing is decided.** These are options for
the manager to pick from. Every number below is a paper draft: nothing ran in Studio, and there is no live data.

## The brief, as given (the manager, 2026-11-30)

> "I want this game to have a good core loop that is replayable, and events that keep people wanting to play and keep
> going. if that makes sense. so that they can have something to look to"
>
> "otherwise the game is looking great! I love all the creatures so far. maybe we should think of something to add for
> next update?"
>
> "what do you think... should zones be locked if you don't have enough power? or just keep it where fights are hard"
>
> (later the same day, with a screenshot of another game's Roblox Event card: a mystery picture with "???", a date,
> a title naming what is coming, a Notify Me button) "we should do something cool like this as a first update for this
> saturday let's say. and I'll release the game today/tomorrow. after we get all the thumbnails/artwork and ads done. I
> like how throw food for animals does stuff. we should look at what updates they added and do something similar. for
> next udpates."

My reading, said back: the game goes live on 2026-11-30 or 12-01. The **first update ships Saturday 2026-12-05** and is
announced ahead with a Roblox Event card (mystery teaser, Notify Me). It should add to one of two things: a core loop
worth replaying, or events to look forward to. Later updates follow the same two aims. F8 stands: no stealing, nothing
taken from another player.

What I read: `pack/brief.md`, `handoff-m6.md`, the manager's messages in `decisions.md`, `lessons.md`, `m5-economy.md`,
`m6-design.md`, and the Config modules (`Zones`, `Fight`, `Rebirth`, `Events`, `Rewards`, `Upgrades`, `Training`, `Bag`,
`Pets`, `Shop`, `Boosts`, `Base`, `Analytics`), the save schema, the pattern catalog, and the docs digests. New digest
written for this: `vault/roblox-docs/experience-events-and-update-announcements.md` (official page, checked 2026-11-30).

**The study of the game the manager named** is in
`vault/observations/2026-11-30-throw-food-for-animals-update-cadence.md` (web research, read 2026-11-30). Its event-card
facts come from Roblox's public event data; the rest is guide and stats sites that disagree in places. It is one game,
so every principle from it is `unverified`. What it shows, as principles only:

| Principle | What was seen | Used here |
|---|---|---|
| A fixed weekly slot | The same weekday and hour five weeks running (Saturday 14:00 UTC) | Section 4: one slot, kept |
| The next card goes up in the launch hour | Each new event card was created 45 to 75 minutes after the last update went live, 7 days ahead | Section 4: the card chain |
| A mystery card | Title names a theme; picture and description say only "???"; the real text is filled in after launch | Section 4: the teaser |
| A theme chain | One week's title sets up the next week's | Section 4: update 2's card |
| A limited-time set on a short repeating timer, with a finale and a small lasting bonus | Three events of this shape; most reused existing zones | Option 1 (the giant's five stars are our small form of it) |
| Some weeks, a new zone past the old last one, with the means to reach it | Three updates | Option 7 |

Its own caution, worth keeping in view: by a stats site's count, an update lifted that game's two-day average about 30%,
no better than the market that weekend, and play fell back by Sunday. That is weak evidence either way. It says a card
and a slot are habits, not a growth trick. Nothing of that game's theme, names or art is used below.

---

## 1. Where the loop stands now

Times are from the paper model in `m5-economy.md` (a non-paying player who never idles; medians of 30 runs). Real new
players will be slower. The manager's Studio sessions run about twice as fast as a new player's, because the Studio test
account owns every pass (`lessons.md`, 2026-11-28).

| When | What the player does | What they can look to |
|---|---|---|
| Minute 1 | The tutorial: bag, Bag Brute (Power 10), carry home, place, first upgrade at about 1:05. Reward $100 and 2x Power for 10 minutes. | The next boss number turning green. |
| Minute 10 | Zone 2 since about 2:14, zone 3 since about 8:16. Around 8 of 10 spots filled. One Rare Rush seen (the first comes at minute 5). Buying Strength, Speed and the seven cash tracks. | The next zone; empty spots; a first Titan between minute 15 and 40. |
| Minute 20 to 60 | Zone 4 at about 20 minutes, zone 5 at 36, zone 6 at 58. Swapping weak bosses for strong ones. | The next zone, Mythics, the rebirth bar (10M Power). |
| Day 2 | Pads hold up to 2 hours of offline cash. Daily card 2. On paper Power is 2.8M at minute 60 and 92M at minute 120, so the first rebirth falls at roughly 75 to 85 minutes of play: day 2 for most players who return. | Rebirth; day 7 on the rewards track. |
| After the first rebirth | Power, cash, levels, tracks and earned bosses reset. Bag Power x2, income x1.5, one more spot (11). Bosses' wind-ups 2% longer. Then the same six zones and the same 36 creatures, faster. | Rebirths 2 to 10 (16M to 650M Power), spots 12 to 15. |
| Day 7 | Champ Roo from the daily track. It earns like an Epic of your best placed zone and is kept through rebirth. Its level cap follows the highest zone ever beaten: 3 / 6 / 10 / 13 / 16 / 20. | Raising Roo; week 2 of the track. |

**Where "something to look to" already exists**

- Minute to minute: the next boss's number and colour, the next zone, empty spots, the next upgrade.
- In a session: Rare Rush (first at 5 minutes, then every 20 give or take 5, for 3 minutes), a Titan (one per server
  every 15 to 40 minutes, 5 minutes long, x5 income when placed).
- Across days: offline cash, the 7-day track, Champ Roo, rebirth.

**Gaps that are real** (they follow from the build itself, no playtest needed to see them)

| # | Gap | Why I call it real |
|---|---|---|
| G1 | No event has a time a player can know ahead. | Titan and Rare Rush run on each server's own clock from its first player. The only warning is 30 seconds. The cross-server Titan Hour is declared in `Config.Events.GLOBAL` with an empty time list and was deferred. So today's events are surprises, not appointments. |
| G2 | The game keeps no record of what you have beaten. | The save has `zonesBeaten` and nothing per creature. Sell a Mythic, or rebirth, and no trace is left. 36 creatures the manager loves, and no place that says "you have 14 of 36". (An index was "Not in version 1".) |
| G3 | Rebirth changes numbers, not the run. | Multipliers and one spot. Same zones, same creatures, same hazards. The quality bar lists this as a tell: "the old one with bigger numbers and nothing new to do". |
| G4 | Champ Roo's cap is a goal for slow players only. | `zonesBeaten` survives rebirth, and on paper zone 6 falls in the first hour. A player who reaches day 7 has almost surely beaten zone 6 already, so the cap reads 20 the day Roo arrives. For that player "Beat a zone to unlock more levels" never shows. |
| G5 | Week 2 of the daily track is week 1 again. | Day 7 grants a second Champ Roo (`m6-design.md` lists this as an open playtest question). |
| G6 | Other players add little since F8. | What is left: seeing their plots and a shared Titan. No shared goal, no board, nothing done together. |
| G7 | After rebirth 10 and the last track level there is nothing. | `Rebirth.MAX` 10; the longest track ends at 503B total. How soon a real player gets there is unknown: rebirth is not in the paper model. |

**Guesses, not findings** (only the manager's playtest or live numbers can settle these)

- Whether the 20 to 58 minute stretch (zones 4 to 6, about 17 and 22 minutes apart) feels like a climb or a wait.
- Whether seeing all six zones in the first hour is too fast. The brief's own line was zone 6 at 2 hours; the M4 pace
  was kept because the manager played it without objecting (`m5-economy.md` section 12, Q-M5-9). If real players are
  that fast, days 2 to 7 rest on rebirth alone.
- Whether rebirth feels like a reward or a loss the first time.
- Whether late fights (30-second clock, counters) stay fun at hour three.
- Where players actually quit. `SessionEnd`, `ReturnedNextDay` and the funnels are in the build; nobody has data yet.

---

## 2. Options

Eight cards. "Serves" says which of the manager's two aims the card is for. Sizes assume this team's speed (a zone's
dressing in hours, about 10 creatures a day) and include checks, not only the build. No card adds anything for Robux.
No card copies another game's layout, characters or assets.

| # | Option | Serves | Size | Save change | Evidence (strongest) |
|---|---|---|---|---|---|
| 1 | Boss Hours and a giant: a limited-time event boss on a clock everyone can see | Events | Medium, 4 days | None | docs |
| 2 | A weekly calendar: Titan Hours every day, Rush Weekend | Events | Small, 1 to 2 days | None | docs |
| 3 | A new day-7 special each week | Events | Small, 1 day per creature | None | docs (visible long goals); the rotation itself has none |
| 4 | Daily quests and a weekly chain | Events, loop | Medium, 3 to 4 days | New key | docs |
| 5 | The Boss Book: a collection of all 36 | Replayable loop | Medium, 3 days | New key | docs for the goal; unverified for the reward |
| 6 | Star bosses from the first rebirth | Replayable loop | Small to medium, 2 to 3 days | None (the `variant` field exists) | docs for the principle; none for the variant |
| 7 | Zone 7, past the end wall | Replayable loop | Large, 5 to 7 days | Table changes, no new key | docs |
| 8 | The Server Huss Meter: one shared goal for everyone present | Social, events | Small, 2 days | None | docs and multi-source |

### Option 1. Boss Hours and a giant

- **What the player does and sees.** For one week a giant boss walks into zone 1 at the top of every hour and stays
  10 minutes. A chip on the HUD counts down to the next one ("GIANT in 23:10") from the first minute of play. Anyone can
  fight it at any Power: its Power is set per fight at 1.5 x the fighter's own (the "hard" band, always; floor 40), on
  the usual 30-second clock. Many players fight it at once, each on their own fight, as with a Titan today. Your first
  win sends the giant itself to your crate. Wins in four more Boss Hours add a star each (+25% income per star, x2 at
  five). After five stars a win pays 2x Power for 10 minutes. One win per player per hour.
- **The creature.** One new creature, the event's own, built by the voxel builder like the 38. It uses Champ Roo's
  rules exactly: rarity `special`, earns like an Epic of your best placed zone, kept through rebirth, level cap by
  highest zone beaten. That rule already exists and already passed its security fix (M6-SEC-1, M6-ROO).
- **Why it serves "events to look forward to".** It closes G1: a time the player knows, a reason to be there, and a
  five-step goal that takes several sessions. It fits a teaser card: one big thing to hide.
- **What it reuses.** The Titan path end to end (an extra roamer, variant, banners, once per player), the fight, the
  announcement banner, `Boosts.addTimed`, Roo's special rules, `flags` for the stars (true-only keys, as the
  `NewcomerFight1..3` flags), the `EventJoined` analytics event. The clock is the Titan Hour seam already in
  `Systems/Events`.
- **Size.** Medium. Modeler-3d and animator-vfx 1 day (one creature, moves, a big arrival); scripter 1.5 days (the
  clock, the scaled fight, stars); gui-designer 1 day (HUD chip, a small "next hours" list, the reward reveal);
  audio-specialist half a day; a gate, a security read of the new server paths and a two-client test, 1 day.
- **Risks.** A scaled fight is new: check that no Power trick makes it trivial (Power only falls at rebirth, and the
  ratio is fixed, so it should hold). A boss kept through rebirth must follow the run, never a fixed late zone
  (`lessons.md`, M6-GD-1): Roo's rule does. A limited-time creature is scarcity aimed at 8 to 16 year olds: the end date
  must be real and stated, and nothing about it is sold. An empty server at 4 a.m. still gets its giant, so solo must
  work.
- **Patterns.** `visible-live-ops-event-cadence.md` (docs for cadence and a routine players check back for; its
  title-tag part is one snapshot); `earn-the-return-without-manufactured-loss.md` (multi-source: a scheduled event with
  a stated end is on its list of honest returns); `design-a-moment-worth-filming.md` (docs); 
  `sources-sinks-and-expected-value.md` (docs: every reward here is bounded per hour). The Event card:
  `vault/roblox-docs/experience-events-and-update-announcements.md` (docs). The shape (a limited-time reward on a short
  repeating timer, with a finale and a small lasting bonus) was seen three times in the game the manager named
  (`vault/observations/2026-11-30-throw-food-for-animals-update-cadence.md`: one game, unverified). That game's timer
  is every 30 minutes for about 5; hourly for 10 is my draft and the first thing to tune.
- **Measure after.** Share of daily players who join at least one Boss Hour (`EventJoined`, a new kind value); how many
  reach 1, 3 and 5 stars; `ReturnedNextDay` during the week against the days before it; joins that carry the event's id
  (`GameJoinContext.EventId`); sessions ended right after an hour closes. Said plainly: four days of launch-week data
  with ads running is a weak baseline. Direction only.

### Option 2. A weekly calendar

- **What the player does and sees.** The HUD chip from option 1 becomes permanent. Titan Hours at three fixed times
  every day (one for each of the Americas, Europe and Asia evenings): for 60 minutes the Titan roll is 1 in 5 a minute
  with a 5-minute gap, in every server. Saturday and Sunday are Rush Weekend: Rare Rush every 10 minutes instead of 20.
  A small panel lists today and the next six days in the player's local time.
- **Why (events).** G1, for good. It is the cheapest "something to look to", and it is what remains on the clock when a
  one-week event ends.
- **Reuses.** Titan and Rare Rush as built; `Config.Events.GLOBAL.TITAN_HOUR` already holds the roll chance and gap and
  waits for its times. Every server reads the same UTC clock, so no cross-server messaging is needed.
- **Size.** Small: scripter half a day, gui-designer 1 day, checks half a day. Shares its clock and chip with option 1.
- **Risks.** More Titans means more x5 bosses placed: an income source to put on the economy sheet first (a Titan Hour
  yields about 6 Titans a server against 1 to 3 now). A timetable the team later changes without saying so breaks trust.
- **Patterns.** `visible-live-ops-event-cadence.md` (docs); `developer-run-live-events.md` (multi-source; this is the
  scheduled half, with no developer present).
- **Measure after.** Player counts inside and outside the windows; Titans captured per hour; income share from Titan
  bosses at day 28.

### Option 3. A new day-7 special each week

- **What the player does and sees.** Week 1 ends with Champ Roo as now. Week 2 ends with a second special, week 3 with a
  third, then the set repeats. The rewards screen shows next week's special as a silhouette. A player who already owns
  that week's special gets a star on it instead (+25% income).
- **Why (events, weekly).** G5. The 7-day track becomes a reason to finish a second and third week.
- **Reuses.** Champ Roo's whole path. Two concepts already exist on paper from M6 (`m6-design.md`: Boombox Kong and
  Jackpot Mimic). `daily.weeks` is already saved, so no save change.
- **Size.** Small: one creature and its moves a day; scripter half a day for the rotation.
- **Risks.** Three kept-through-rebirth earners on a plot: check their share of income (the Roo watch in M6-GD1-2 is 40%
  at day 28). A mimic called "Jackpot" can read as gambling next to a paid spin; the art director and the manager should
  look at that name.
- **Patterns.** `end-the-first-session-wanting-more.md` (docs: show a goal before it can be met). The rotation idea has
  no evidence in the vault: unverified.
- **Measure after.** `DailyClaimed` at day 7 by `weeksBucket`: do more players finish week 2 than before?

### Option 4. Daily quests and a weekly chain

- **What the player does and sees.** Three quests a day from a pool of about ten ("beat 5 bosses", "let go on Perfect 30
  times", "counter 10 attacks", "carry 3 bosses home without a drop", "upgrade a boss 3 times", "join an event"). Each
  pays 3 minutes of income (at least $100); all three pay 2x Power for 10 minutes. A five-step weekly chain ends in an
  Epic of your best zone. A missed day costs nothing.
- **Why (events and loop).** A goal for every session after the zones have been seen. It points at skills players skip
  (counters, Perfects).
- **Reuses.** Counters the server already keeps for analytics, the rewards screen, the "minutes of income" measure, the
  HUD "!" badges.
- **Size.** Medium: game-designer half a day for the table; scripter 1.5 days; gui-designer 1.5 days; checks 1 day. A new
  save key, so a save version step.
- **Risks.** A second list beside the daily track can turn the HUD into chores; the docs' own caution is to keep dailies
  short. A new cash source every day.
- **Patterns.** `quests-and-dailies-as-a-steady-drip.md` (docs).
- **Measure after.** Quests finished per daily player; `ReturnedNextDay`; session length on days with and without all
  three done.

### Option 5. The Boss Book

- **What the player does and sees.** A book on the HUD: six pages, one per zone, six creatures each, plus the specials.
  A creature is a black silhouette until you beat it once; then its portrait, name, rarity and "beaten x12". The book
  survives rebirth. A finished page gives +3% cash for good and a pennant on your plot; all 36 give a trophy others can
  see. From the book you can see which zone a missing creature lives in.
- **Why (replayable loop).** G2 and G3. After a rebirth the run has a new purpose: the two Mythics you never found.
- **Reuses.** All 37 portraits and models, the rarity chips, the zone mix odds already shown on the zone card.
- **Size.** Medium: scripter 1 day (a new saved key, written at each win); gui-designer 1.5 days; a gate and a save
  migration check, half a day.
- **Risks.** A new save key soon after launch needs a careful version step (`decisions.md`, M6-CT1-2: once a new version
  is live, older code must never be published). +18% cash in total is small, but every multiplier compounds
  (`lessons.md`, 2026-11-27).
- **Patterns.** `end-the-first-session-wanting-more.md` (docs, for long goals shown early);
  `core-loop-with-a-progression-engine.md` (docs). The page reward is unverified. The 2026-11-26 play session of the
  game the manager named saw an Index button on its HUD (one game, unverified).
- **Measure after.** Share of players who open the book; pages finished by day 7; whether players past rebirth 1 fight
  low-zone rare creatures again (`BossCaptured` by `homeZone` and `rebirthBucket`).

### Option 6. Star bosses from the first rebirth

- **What the player does and sees.** From rebirth 1, any boss you beat has a small chance to turn out a Star: 2%, plus 1%
  per rebirth, up to 10%. It is decided by the server at the win, per player. A Star is the same creature with a marked
  look and a burst at the reveal. It earns x2 and shows its own row in the Boss Book if option 5 exists. The chance is
  shown on the rebirth screen ("Star chance 2% -> 3%").
- **Why (replayable loop).** G3: rebirth now changes what a win can be, not only how big the number is. It gives the 36
  creatures a second life with no new models.
- **Reuses.** The `variant` field every boss entry already carries (Titan uses it), `BossFx` keyed on the variant, the
  income multiplier path, the layered reveal.
- **Size.** Small to medium: scripter 1 day, animator-vfx and art-director 1 day, checks half a day.
- **Risks.** The look must not use gold (gold means Robux in this UI) or champion teal (the specials): the art director
  picks. x2 income on up to 10% of catches is a source to model first. A random result needs honest numbers on screen;
  it is not paid, so the paid-random policy does not apply, but the manager already said showing odds is fine.
- **Patterns.** `core-loop-with-a-progression-engine.md` (docs: progression should change options, not only numbers);
  `add-depth-behind-gates-protect-the-first-session.md` (multi-source: new depth sits behind a gate, here rebirth).
  Nothing in the vault tests variants themselves: unverified.
- **Measure after.** The `Rebirth` funnel from Eligible to Rebirthed, before and after; sessions per player past
  rebirth 1; Stars caught per hour against the model.

### Option 7. Zone 7, past the end wall

- **What the player does and sees.** The lane's end wall opens onto a seventh zone: six new creatures, a new hazard, a
  new look. Power 25M to 225M. It is never locked, but the first rebirth needs only 10M, so it is a real choice: rebirth
  now, or push on for a zone 7 boss first. After a rebirth or two the doubled bag Power makes it a normal stop.
- **Why (replayable loop).** New things at the far end, where players who have seen everything are standing. It also
  teases well.
- **Reuses.** The zone room recipe, the round kit, the creature pipeline, Titan and Rare Rush as they are.
- **Size.** Large for what it touches: a zone and six creatures are about 2 days at this team's speed, but every table
  indexed 1 to 6 changes (roll odds, zone mix, Roo's cap, the spin table, ids, lighting, streaming), and the economy
  needs a new paper run. 5 to 7 days with checks.
- **Risks.** The carry home from zone 7 is about 1,250 studs: near 70 seconds at carry speed. That may be tense or may be
  a walk (the brief's own playtest question 5). More world on weak phones. The brief listed "more than 6 zones" under
  "Not in version 1", so this is the manager's call by name.
- **Patterns.** `add-depth-behind-gates-protect-the-first-session.md` (multi-source, with docs support: put permanent
  new content at the end of progression); `end-the-first-session-wanting-more.md` (docs).
- **Measure after.** Share of players past zone 6 who place a zone 7 boss; power at the first rebirth, before and after;
  drops per carry from zone 7 (`HazardHit`).

### Option 8. The Server Huss Meter

- **What the player does and sees.** A bar at the top of the hub: every burst on any bag in the server fills it. The
  target is 150 bursts per player present. When it fills, everyone present gets 2x Power for 5 minutes, with a banner and
  every bag flashing. Then it rests 10 minutes. Nobody can lose anything, and one player alone can still fill it.
- **Why (social, and a small event).** G6, inside F8: the first thing in the game that players do together, and a reason
  to be glad a server is full.
- **Reuses.** The bag burst the server already counts, `Boosts.addTimed` (with its 2-hour cap), the banner, the bag
  chain feel from M6.
- **Size.** Small: scripter 1 day, gui-designer half a day, feel and sound half a day.
- **Risks.** A busy server could hold 2x Power a third of the time; that is the new baseline, so it goes on the economy
  sheet first. Auto Punch owners fill it while away (that helps everyone; it is still worth knowing).
- **Patterns.** `better-with-friends-first-version.md` (docs: add one shared thing);
  `interact-with-other-players-progress.md` (multi-source: giving and shared goals have cleaner evidence than taking);
  `server-wide-boost-one-buyer-everyone-benefits.md` (unverified, and this version is earned, not bought).
- **Measure after.** Bag bursts per player per minute with the meter against before; session length by server size;
  fills per server hour.

**Considered and not carded**

| Idea | Why not now |
|---|---|
| A raid boss with one shared health bar | The best social idea, and a new fight mode with many players on one server-judged health pool. Too much risk for a first month. Option 1 gets most of the feeling with the fight that exists. |
| Boards in the hub (top Power, most rebirths, rarest catch) | Cheap and social. No pattern in the vault; seen in the manager's references and in the 2026-11-26 play session (unverified). A good add-on to update 2 if the manager wants it. |
| Redeem codes | Small; pairs with update announcements. No evidence in the vault. |
| A season pass | Docs describe it, and the same docs call it a major update that commits the team to seasons (`season-pass-starting-shape.md`). Not before the game has a month of numbers. It would also be new monetization. |
| Trading or gifting bosses | Touches other players' progress and paid-item rules; the brief ruled it out. |

---

## 3. Should zones be locked below a Power? My answer: no. Keep them open and make each gate a goal.

I agree with the orchestrator's first read, with two changes.

**The trade-off in plain words.** A lock gives a clear goal and a big "unlocked" moment, and it stops a new player
wasting fights. It costs more than that here. The creatures the manager loves would be hidden behind walls. The game's
best story, a skilled player beating a boss twice their Power, would be gone. Mixed rarity already puts higher-zone
creatures in lower zones, so a wall would mean less than it says. And the manager's own pitch says it: "if it's above
your power you can defeat it but it's much harder depending on how far above". The good parts of a lock can be had
without the wall.

**What I would build** (small: gui-designer 1 day, scripter half a day, animator-vfx and audio half a day)

1. **The goal lives on the HUD, not on the gate.** The manager removed the gate signs (G5) and has now asked for the
   zone card to become a small thing at the top, with the odds bottom right on the first visit only. So: a small chip at
   the top that always shows the next zone and your progress to it ("ZONE 3 at 2,500, you 1,240" with a bar). Entering a
   zone shows that zone's name in the same chip. This is my first change to the orchestrator's read, which put the goal
   at each gate.
2. **Celebrate the moment you are ready.** When your Power reaches a zone's first boss (250 / 2,500 / 25K / 250K / 2.5M),
   wherever you are: "ZONE 3 READY", a burst, the guide arrow to the gate. That is the unlock moment, without a lock.
3. **Say "too strong" in words.** Bosses already show a colour by how hard the fight is. Above 3x your Power (the
   hardest band) add the plain words TOO STRONG on the ring and the fight button. The fight still starts if they press.
4. **Reward the upset.** My second change: a first win at 2x your Power or more gets an "UNDERDOG!" callout the whole
   server sees. No cash, so nothing to farm. It turns "fights are hard" into something to try for.

No wall, no confirm box. Patterns: `end-the-first-session-wanting-more.md` (docs: show the requirement before it can be
met), `feedback-on-every-action.md` (docs: a "can't do that yet" says why), `design-a-moment-worth-filming.md` (docs).
What the manager's playtest settles: whether a new player who walks to zone 4 and loses three times laughs or leaves.
After release, `FightEnd` by band answers it: the share of sessions that end within a minute of a loss in the two
hardest bands.

---

## 4. Recommendation

### Update 1, Saturday 2026-12-05: "The Giant" (option 1, on option 2's clock, with section 3's gate goals)

**Why this one first.** It is the only card that is an event, fits a mystery teaser, needs no save change four days
after launch, and stands almost entirely on systems that are built and checked (Titan, the fight, Roo's rules, boosts).
It answers "events ... something to look to" directly. The gate goals ride along because they are small and they are
the manager's own question.

**What is in it**

| Piece | Detail (paper draft) |
|---|---|
| The giant | One new event creature, about twice a Mythic's height (the animator and the triangle budget set the real size). Name: the art director proposes, the manager picks. Nothing that resembles a known character. |
| Boss Hours | Every hour on the hour, 10 minutes, from the event's start until its stated end 8 days later (Sunday 2026-12-13), so it covers two weekends. |
| The fight | Zone 1's room. Power 1.5 x yours, floor 40. 30-second clock. One win per player per hour. |
| Rewards | First win: the giant to your crate (special; earns like an Epic of your best zone; kept through rebirth; Roo's level cap). Wins 2 to 5: a star each, +25% income. After that: 2x Power for 10 minutes per win. |
| The clock on the HUD | "GIANT in mm:ss" from the first minute, and a list of the next hours in local time. |
| After the event | The same chip switches to daily Titan Hours (option 2), so the clock never goes blank. |
| Gate goals | Section 3, items 1 to 4. |

**The teaser card** (the Roblox Event; facts in the new digest)

- **Shows:** our own hub wall and the zone 1 gate, and above the wall a black silhouette far taller than it, two lit
  eyes, "???" over it. The date. The picture is the real model blacked out in a lab shot and finished in Higgsfield, as
  the team's art rule says: only what is really in the game.
- **Hides:** the creature, its name, that you can keep it, the stars.
- **Title:** "THE GIANT + BOSS HOURS". **Subtitle:** "Something huge wakes up on Saturday."
- **Description before launch:** "???" (the mystery-card habit from the study; one game, unverified). **Filled in
  within the hour after launch:** "Every hour a giant boss walks into Zone 1. Anyone can fight it, at any Power. Beat it
  and take it home. Ends Sunday 13 December." If the manager would sooner say it up front, the same text works from
  day one; the end date must be on the card once the event is running either way.
- **Update announcement on the day** (60 characters at most): "New: a giant boss every hour. Beat it, keep it!"
- **Start time:** Saturday 14:00 UTC (9:00 AM US Eastern) as a default, the slot the studied game holds. Our own
  audience is not measured yet; question 2 below. Whatever is picked, keep it every time.
- Create the event as soon as the game is public, so Notify Me collects sign-ups for as many days as possible. The
  notification fires at the event's start time, so the update must be published before that minute (the studied game's
  build goes live the evening before).
- **The card chain:** within the hour after the giant goes live, put up the card for the next Saturday, so the busiest
  hour carries the next notice (one game, unverified; it costs no game content).
- Not possible this time: Roblox's off-platform featuring needs the event submitted 7 days ahead. Submit update 2 in
  time instead. The Trending Events chart needs 1,000 sign-ups; do not count on it in week one.

**Four days**

| Day | Work |
|---|---|
| Tue 1 Dec | Numbers final (game-designer). Creature look and model (art-director, modeler-3d). Teaser picture. The manager, or the main session with the manager's yes, creates the Event card. |
| Wed 2 Dec | Server: clock, extra roamer, scaled fight, stars (scripter, opus). Moves and arrival (animator-vfx). HUD chip and list (gui-designer). |
| Thu 3 Dec | Gate goals. Sound. Gate checks, a security read of the new server paths, a two-client run. |
| Fri 4 Dec | The manager plays one Boss Hour by test hook. Fixes. Publish before the start time. A real phone check. |

**Cautions, said once**

- The game goes live with the M6 final gate, the four quality reviews and the two-device checklist not run
  (`handoff-m6.md`). An update four days later lands on top of whatever first players hit.
  `soft-launch-then-grow-ads-never-rescue.md` and `update-safely-test-group-and-first-48-hours.md` (both multi-source)
  say: fix what first players hit before growing, and watch 48 hours after each release. If launch week turns up a save
  or tutorial fault, that fix outranks the giant and the event date should move. The manager decides.
- A limited-time reward for a young audience: the end date on the card is the real end, and nothing in the event is
  sold.

**Deliberately left for later:** anything that adds a save key (the Book, quests), anything that touches the six-zone
tables (zone 7), and the shared-health raid.

### Update 2, Saturday 2026-12-12 (small): "Huss together" (option 8, with option 3)

The Server Huss Meter and the second day-7 special. Small on purpose: no save change, about three days of work, and it
lands on the giant's last weekend, so the two stack (a full meter right before a Boss Hour). It keeps the Saturday slot
and the card chain alive without a big build in launch week two. Its card can chain from the first: the giant's card
says something is coming, this one says "bring your friends". If launch week needs fixes instead, this is the update to
skip; the giant's second weekend still fills the slot.

### Update 3, Saturday 2026-12-19: "The Boss Book and Star bosses" (options 5 and 6)

The replay half of the brief. The Book gives the 36 creatures a home and rebirth a purpose; Stars make each rebirth
change what a win can be. One save version step, done once, with two weeks of live numbers to read first. Its Event card
can go up 7 days ahead, in time to submit for Roblox's featuring. Hub boards can join it if the manager wants them.

### After that (January)

Zone 7 with a limited set on top (option 7, the shape the study saw most), or daily quests (option 4). By then the
numbers say which is missing. If players reach zone 6 and stop, zone 7 goes first. If they leave before zone 4, quests
come first and zone 7 waits.

**On a weekly slot.** The studied game ships every Saturday with a large team behind a hit. The vault also holds the
other side: a team that ran weekly updates into burnout and data loss, and developers who slowed down as their games
matured (`visible-live-ops-event-cadence.md`; the official guidance is cadence content every two weeks to a month). A
slot can be kept with a small drop or a returning event; it does not need a new system every week.

---

## 5. Questions only the manager can answer

1. **The giant: what is it?** A winter creature for December, or something with no season so it can come back any
   month? And may it return in a later event, or is 13 December truly the last day to get it?
2. **What time on Saturday, and every Saturday?** The default here is 14:00 UTC (9:00 AM US Eastern, afternoon in
   Europe). Is that your audience? And do you want a card every week (small drops between big ones), or every two weeks?
3. **Zones stay open, with a "ready" moment and TOO STRONG in words: yes?** Or do you want a hard lock after all?
4. **Does rebirth feel good as it is?** If the full wipe felt bad when you played it, update 2 should lean on what
   rebirth gives (Stars, the Book) more than this plan does.
5. **Is one hour to zone 6 the pace you want live?** It is the pace you played. If first-week players really see all six
   zones on day 1, zone 7 moves up to update 2.

## Assumptions

- The paper model's minutes are for an efficient non-payer; ratios are more reliable than the minutes.
- The team's speed is as the orchestrator stated it (a zone's dressing in hours, 10 creatures a day).
- The event creature can use Roo's special rules without a new body type or a new save key. The tech-lead should
  confirm before Tuesday's work starts.
- Roblox's Event page does not state a thumbnail size, a lead-time limit, or whether the game must be public first:
  each is unverified until the form is open.

## Patterns drawn on (for `/retro`, once the manager has picked)

| Pattern file | Evidence | Used in |
|---|---|---|
| `visible-live-ops-event-cadence.md` | docs (cadence); one snapshot for the rest | Options 1, 2 |
| `quests-and-dailies-as-a-steady-drip.md` | docs | Option 4 |
| `end-the-first-session-wanting-more.md` | docs | Options 3, 5, 7; section 3 |
| `core-loop-with-a-progression-engine.md` | docs | Options 5, 6 |
| `better-with-friends-first-version.md` | docs | Option 8 |
| `sources-sinks-and-expected-value.md` | docs | Every reward number |
| `design-a-moment-worth-filming.md` | docs | Option 1; section 3 |
| `feedback-on-every-action.md` | docs | Section 3 |
| `earn-the-return-without-manufactured-loss.md` | multi-source | Options 1, 4 (cautions) |
| `add-depth-behind-gates-protect-the-first-session.md` | multi-source | Options 6, 7 |
| `interact-with-other-players-progress.md` | multi-source | Option 8 |
| `developer-run-live-events.md` | multi-source | Option 2 |
| `soft-launch-then-grow-ads-never-rescue.md`, `update-safely-test-group-and-first-48-hours.md` | multi-source | Cautions |
| `server-wide-boost-one-buyer-everyone-benefits.md` | unverified | Option 8 |
| `vault/observations/2026-11-26-throw-food-for-animals.md` | unverified (one play session) | Option 5, boards |
| `vault/observations/2026-11-30-throw-food-for-animals-update-cadence.md` | unverified (one game; official event data plus guide sites) | The slot, the card chain, the teaser; options 1 and 7 |
| `vault/roblox-docs/experience-events-and-update-announcements.md` | docs (checked 2026-11-30) | The Event card |

None of these has been tested in the manager's own game. No own-game evidence exists yet for anything on this page.
