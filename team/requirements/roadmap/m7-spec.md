# M7 spec: "The Giant + Boss Hours", an ongoing event in two parts

Game-designer, 2026-11-30. For the scripter, builder, modeler-3d, animator-vfx, gui-designer, audio-specialist,
data-engineer and tech-lead. Source: `manager-picks-2026-11-30.md` (#6, #7, #8, #9, #12, #15, #16, and the small
part of #17), `../m7-plan.md`, and the Config modules as they stand today. Roadmap and the save table:
`roadmap.md`.

**Status of every number here: a paper draft.** Nothing ran in Studio. Real units, read from Config on 2026-11-30.
Config key names are suggestions; the tech-lead places them. Display text is for the gui-designer to put in
`Skins/brickbrawl/Names` (nothing outside `Skins/` holds a display string). **(proposal)** marks what I added to
make the manager's idea buildable; the manager can strike any of them.

Parts: **one** ships Saturday 2026-12-05 14:00 UTC (sections 1, 2.1, 2.2, 4, 5, 6, 7). **Two** ships Wednesday
2026-12-09 if ready, Saturday 2026-12-12 at the latest (sections 2.3 and 3).

---

## 0. What M7 changes in the loop

| | Before M7 | After M7 |
|---|---|---|
| Second to second | Hold, let go on yellow, three jabs | The same; every burst at a bag also fills the server's Huss Meter |
| Minute to minute | Bag, fight, carry home, place, upgrade | The same; plus a chip that always says what the next zone needs, and a clock that says when the next big thing is |
| Session to session | Offline cash, the 7-day track, rebirth | Plus: a Boss Hour every hour for nine days, Titan Hours at known times, a different day-7 special next week, a seventh zone |
| What a second player adds | Their plot to look at, a shared Titan | A meter everyone fills together; a callout when someone wins as the underdog; many players fighting the giant side by side |

Minutes 1, 5, 10, 20 for a brand-new player do not change, on purpose: the first session is what was tested
(`vault/patterns/add-depth-behind-gates-protect-the-first-session.md`, multi-source). The only new things a
first-session player sees are the chip, the clock, and the meter bar at their bag.

---

## 1. The giant and Boss Hours (#7), part one

`m7-plan.md` is confirmed, with four corrections (1.2 the band, 1.3 the star wording, 1.4 the saved hour, 1.1 the
exact end).

### 1.1 The clock

| Rule | Value |
|---|---|
| Event start | 2026-12-05 14:00:00 UTC (`1796479200`) |
| Event end | 2026-12-14 12:00:00 UTC (`1797249600`). The card says "ends Sunday 13 December"; running to noon UTC on Monday keeps the stated last day whole in every time zone (`honest-offer-wording-true-dates-no-permanent-sale.md`, docs) |
| A Boss Hour | Every 3,600 s from the start, live for the first 600 s. Hour index `h = floor((now - start) / 3600)`; live when `(now - start) mod 3600 < 600`. The last one starts 2026-12-14 11:00 UTC. 214 Boss Hours in all |
| Whose clock | The server's `os.time()`. Clients draw from the server's synced time, never the device clock. Every server computes the same hour with no messaging |
| Warnings | Banner 60 s before ("THE GIANT WAKES IN 1:00"), at the start ("THE GIANT IS IN ZONE 1!"), and 60 s before it leaves ("THE GIANT LEAVES IN 1:00") |

### 1.2 The fight

| Rule | Value | Why |
|---|---|---|
| Where | Zone 1's room, as one extra roamer on a fixed loop in the far half (`TITAN_SPAWN` band: along 110 to 190). It notices nobody and steps around nobody | Anyone can walk there in under a minute from anywhere on the lane |
| Its Power | `max(40, 1.5 x the player's Power)`, read once at fight start. Health = `Config.Fight.HEALTH_PER_POWER` x that | The manager's pick |
| Band | **Always `hard`** (good and perfect windows of the hard band), whatever the ratio. **Correction to the plan:** with the floor alone, a player at Power 20 would face ratio 2.0 (very hard) and at Power 12 ratio 3.3 (impossible) | The promise is "anyone can fight it" |
| Who may fight | A player whose tutorial is done. Before that the fight button says "Beat your first boss first" | The fight has to be learnt first |
| Clock, hearts, counters, pets | The usual 30-second clock and every usual rule. Paid pets apply (the fairness line allows it) | No new fight mode |
| Many players | Each on their own fight, as with a Titan. A win knocks the giant down for the winner only (as an anchor is "beaten for you"); others keep fighting | Built behaviour |
| One win per player per Boss Hour | Saved (1.4). A second try in the same hour is refused at the fight button | Must hold across rejoin and server hops |
| Losing | Costs nothing. The player may try again at once, as often as the ten minutes allow | No pressure on a loss |
| At the hour's end | New fights are refused; a fight already running finishes and its win counts for the hour it started in | The Titan's rule |
| No carry | The giant is not carried. A first win sends it to the delivery crate; later wins have nothing to carry | It is far too big for the hazards |

Power tricks checked on paper: the ratio is fixed and Power never falls except at rebirth, so no stat makes the
fight trivial. Brawl Badger (x1.5 damage) and Heart Hedgehog (+2 hearts) make it easier, as they do every fight.

### 1.3 Rewards

| Win in a new Boss Hour | Reward | In one save write |
|---|---|---|
| 1st | The giant to the crate: rarity `special`, earns like an Epic (tier 4) of the owner's best placed zone, kept through rebirth, Champ Roo's price rule and level cap | `specials.sp_giant = { got = true, stars = 0 }`, the crate entry, `events.giant` |
| 2nd to 5th | One star each on the giant: **+25% of the giant's own income per star**, x2 at four stars (wording corrected: the plan could be read as +25% of all income) | `specials.sp_giant.stars + 1`, `events.giant` |
| 6th and later | 2x Power for 10 minutes (`Boosts.addTimed("power2x", 600)`, under the 2-hour cap) | `events.giant`, `boosts` |

- A player who sold the giant and wins again gets it back with its stars, in place of that win's star or boost
  **(proposal)**. The sale value is 20 seconds of its income, once an hour at most: nothing to farm.
- Income check: with four stars the giant earns 2 Epics of the best zone. A Legendary earns 2.5 Epics. So the giant
  never beats the top two tiers of the zone the player is working. With Champ Roo and the red panda a plot can hold
  three specials; M6's watch stands (specials above 40% of income at day 28 is a finding).
- Boost check: one win an hour gives 10 minutes in 60 of 2x Power at most.
- Nothing in the event is sold. There is no Robux path to a win, a star or the giant.

### 1.4 What the server owns and saves

- The clock, the roamer, the snapshot Power, the band, every fight result, the hour index of the last win
  (`events.giant.window`), the win count (`events.giant.wins`), the stars. The client is told; it reports nothing
  new. **No new remote**: the fight uses `Fight.Start` with the giant's roamer id; state rides on the existing
  events and plot state.
- `Fight.Start` on the giant is refused, in this order: `tutorial` (not done), `closed` (no live hour),
  `wonThisHour` (window equals the current hour), then every existing refusal (range, state, rate).

### 1.5 Edge cases

| Case | What happens |
|---|---|
| Leave or disconnect mid-fight | No win, the hour is not used up. Rejoin inside the ten minutes and fight again |
| Win, then hop servers in the same hour | Refused: `wonThisHour` is read from the save |
| The win's save write fails | Nothing is granted and the hour is not used up (grant and mark are one write) |
| Rebirth | The giant is re-placed like Champ Roo; `specials` and `events` are kept |
| Two clients at once | Both see the same seconds left (within a second); each has their own fight and their own "beaten" state |
| Server starts mid-hour | It reads the clock: if a Boss Hour is live with more than 30 s left the giant is there with the right time left; with less it waits for the next |
| Server starts after the end | It never shows the giant; the chip shows the calendar |
| Nobody in zone 1 | The giant still walks; the banner and the chip bring players |
| A Titan or a Rare Rush in zone 1 at the same time | Both run. The giant is not in any roll and Rare Rush does not touch it |
| Crate full or plot full | The giant waits in the crate like any delivery; nothing is lost |
| The player is in another fight or carrying when the hour starts | Nothing interrupts. The banner queues; the chip pulses |
| The hour ends while the player is walking there | Chip: "GIANT in 49:58". No toast, no blame |

### 1.6 What the player sees, and how it is taught

1. **From minute one:** the chip (section 4) reads "GIANT in 23:10". No explanation.
2. **60 s before:** the banner, the chip pulses, a rumble.
3. **At the start:** the giant climbs over zone 1's far wall and drops in (the arrival, 2.5 s). Banner. The guide
   arrow points to zone 1's gate for players on their plot who have not yet won this hour.
4. **Near it:** its ground ring is the hard colour for everyone, and the label on the ring reads "1.5x YOU". That
   label is the whole explanation of the scaled fight.
5. **First win:** the reveal card (the layered reveal already built): the giant shrinks into the crate, "YOU KEPT
   IT!", then four empty stars with "Win 4 more Boss Hours". Under it, small: "Ends Sun 13 Dec".
6. **Later wins:** a star slams into the row. On the fourth: "x2 INCOME". After that: "2x POWER 10:00" in the boost
   tray.
7. **Already won this hour:** the fight button on the giant reads "BEATEN. Next in 51:20".

Refusal lines (display text for `Names`): `tutorial` "Beat your first boss first." · `closed` "The giant is
asleep. Back in {time}." · `wonThisHour` "You beat it this hour! Next in {time}."

### 1.7 Sound and motion moments (for the Feel pass)

| Name | When | Note |
|---|---|---|
| `giantRumble` | 60 s warning | Low rumble, small camera shake within zone 1 and the hub (respect the shake setting) |
| `giantArrive` | Start | Climb over the wall, drop, landing shockwave ring, nearby roamers hop |
| `giantStep` | Each step | Hit weight 4 (M6's table); heard to 80 studs |
| `giantAttack`, `giantCounter` | In a fight | Its own signature swing: a two-fist ground slam |
| `giantDown` | A player's win | Topples, cubes scatter, gets up dizzy for the others |
| `giantKeep` | First win | Shrinks into a crate that flies off toward the winner's plot |
| `giantStar` | Wins 2 to 5 | Star slam on the reveal row, pitch rising per star |
| `giantLeave` | End of the ten minutes | Yawns, climbs back over the wall |

Art-director: one creature, about twice a Mythic's height in the room, a silhouette like none of the 36, nothing
that resembles a known character; three looks for the manager to pick from. On a spot it stands at a height the
plot allows (Champ Roo is 9 studs).

---

## 2. The weekly day-7 special (#9)

The manager: "good idea we should add one. add one based on a red panda". The orchestrator reads "the koala weekly
thing" as this idea; no koala is specified anywhere. If a koala is wanted too, it is a third entry in the rotation
list and one more creature day.

### 2.1 The rotation rule (part one)

| Rule | Value |
|---|---|
| The list | `Config.Rewards.DAY7.ROTATION = { "sp_champ", "sp_scrap" }` (the second id is the tech-lead's to name). The giant is not in it: it is the event's |
| Which special this week | `ROTATION[(daily.weeks mod #ROTATION) + 1]`, where `daily.weeks` is the number of weeks the player has finished. Week 1 Champ Roo, week 2 the red panda, week 3 Champ Roo again |
| It is per player | Each player's week 2 is their own. Nobody misses a special by joining late; there is no date on it |
| Already owns it | `specials[id].got` is true and one is on the plot or in the crate: the claim gives **a star on it** (+25% of its own income, at most four) and the day's cash |
| Owned it and sold it | The claim gives it back, with its stars |
| Already at four stars | The claim gives an Epic of the best zone and the day's cash (the row day 7 had before Champ Roo) |
| Shown ahead | The day-7 card shows this week's special. Beside it a small "NEXT WEEK" card shows the next one as a black silhouette with "???" until the player owns it |
| Until part two is live | If the red panda's model is not in the build, the rotation list holds Champ Roo alone and the "NEXT WEEK" card shows the silhouette and "COMING SOON". A second Roo is never granted: the star rule applies from part one. This closes gap G5 |

A missed day pauses the track, as today (`Rewards.MISSED_DAY = "pause"`). Nothing is lost by missing.

### 2.2 Saved

`specials` (roadmap section 4). A record that already holds a Champ Roo is treated as `got`.

### 2.3 The red panda special (part two)

**Role: the runner.** Champ Roo is an earner. The red panda is a helper: it earns less, and it fetches your cash.

| | Champ Roo | The red panda |
|---|---|---|
| Earns like | An Epic (tier 4) of your best placed zone | A Rare (tier 3) of your best placed zone: half of Roo |
| What it does in play | Stands and earns | **Every 45 s, while you are in the server, it runs to your fullest cash pad and collects it for you** (the same server collect as walking over the pad). You stay at the bag or in a fight and the cash arrives |
| When you are away | Earns to its pad | Earns to its pad. It collects nothing while you are offline, so pad caps and Vault Hamster mean what they mean today |
| Stars | +25% of its own income each | The same |
| Level cap, price rule, kept through rebirth | Champ Roo's rules | The same rules |
| Size on a spot | 9 studs | About 6 studs: small and quick |

Why this role: nothing in the shop sells collecting, so it takes nothing from a paying player; it changes what the
player does (fewer walks round the plot) and not only a number; and a small animal dashing about the plot is what
visitors will notice. Cost to the loop, said once: walking the pads is part of coming home. One pad every 45 s on
a plot of 10 to 17 pads leaves most of that walk in place. If the manager would sooner keep collecting fully manual,
the fallback role is **the trainer**: it sits on your bag's beam and adds one extra huss to every tenth Perfect in a
row. **(Both roles are proposals; the manager asked only for a red panda.)**

Server rules for the runner: only while its owner's profile is live and it is placed; picks the pad holding the
most cash, skips its own if empty; one collect per 45 s; uses the existing collect path so analytics
(`pad_collect`) and the bought-cash rules are untouched; no remote. With two servers there is no case: a plot
exists only where its owner is.

**Personality move, "Big Scary".** Every 14 s or so it rears up on its back legs, throws both mitts in the air to
look huge, wobbles, tips over backwards, and springs up as if nothing happened. On a collect: it drops to all
fours, dashes to the pad, slaps it with one mitt (the cash pops to the owner), and dashes back. When its owner
wins a fight nearby it shadow-boxes.

**Brief for the art-director.** Body type 1 (biped) with the tailed striker's tail groups if the rig allows;
otherwise biped with a `Sig` tail. Silhouette at 64 px: a small round body, two **oversized boxing mitts**, a
**thick ringed tail** as long as the body, round ears, a pale face mask. Russet body, dark legs, cream mask, the
champion teal only where the specials' rarity uses it. Keep it a scrappy kid boxer: no robes, no staff, no
old-master look, not a giant fluffy one. Nothing that resembles a known film or game character.

**Name options** (the game's style is a punchy word plus the animal; "Panda" is avoided because the pet Zen Panda
exists):

| Option | Note |
|---|---|
| **Rascal Ringtail** (my default) | Says the tail, which is the silhouette |
| Scrappy Red | Shortest; reads well on a chip |
| Maple Mitts | Says the gloves; softer |

---

## 3. Zone 7 (#6), part two

The manager: "good idea we should add" (as offered: "Zone 7 past the end wall with ten new creatures").

### 3.1 Theme: three options, the manager picks

| Option | One line | Why it is unlike zones 1 to 6 |
|---|---|---|
| **A. Dino Studs** (my default) | Behind the wall is a lost valley: giant ferns, bone arches, tar pools, dinosaurs built of bricks | No zone has prehistoric animals; ten very different silhouettes that fit the rigs we have; "what is behind the wall" has an answer a child gets at once |
| B. Candy Tiles | A candy factory floor: gumdrop hills, wafer walls, syrup rivers, sweet-shop creatures | The only bright pastel zone; soft shapes against the hard-edged space zone before it |
| C. Neon Grid | An arcade at night: glowing floor lines, cabinets as towers, pixel creatures | The only dark zone with lit edges; pairs well with voxels |

The rules and numbers below hold for any of the three. The creature briefs in 3.5 are written for A; for B or C
the body types, tiers and moves stay and the art-director re-dresses them.

### 3.2 Where it sits, and the Big Bag

| Thing | Today | With Zone 7 |
|---|---|---|
| Gate 7 | The end wall at Z 1436 | A gate at Z 1436 (`Zones.gateZ(7)`, same formula) |
| Room | - | Throat 1436 to 1466, room to 1636, 92 wide: the standard M5 room |
| `Zones.M5.LANE_END_Z` | 1436 | 1636 |
| **The Big Bag** | Plinth at Z 1456 to 1496, inside the new room | **Moves 200 studs down the lane** to stand behind the new end wall (plinth Z 1656 to 1696), same 13 parts. The hills behind it move with it (Z 1560 and 1680 become 1760 and 1880). It stays the thing at the end of the runway |
| In part one | - | The end wall gets cracks with light behind them, three loose bricks on the ground, and the Big Bag sways now and then. The zone strip shows a seventh slot, "???" |
| Two hero landmarks (M5-A1-2) | - | For A: a ribcage arch over the bay (56 to 58 tall) and a skull-shaped cliff behind the far wall (62 to 76 tall). Art-director's call |

Built by `studio/` scripts from `Zones.M5.*`, never from typed coordinates. Z-fighting check on every new floor.
Performance: the lane is 200 studs longer; streaming and hub triangles are measured against M6's numbers.

### 3.3 Power, income and odds

Same steps as every zone: Power x10 over zone 6, income x8.

| Tier | Power | Base income per second | First upgrade (30 x base) |
|---|---|---|---|
| 1 Common | 25,000,000 | 400,000 | $12,000,000 |
| 2 Uncommon | 40,000,000 | 800,000 | $24,000,000 |
| 3 Rare | 65,000,000 | 1,600,000 | $48,000,000 |
| 4 Epic | 100,000,000 | 3,200,000 | $96,000,000 |
| 5 Legendary | 150,000,000 | 8,000,000 | $240,000,000 |
| 6 Mythic | 225,000,000 | 24,000,000 | $720,000,000 |

`ROLL_ODDS[7] = { 26, 24, 22, 17, 8.5, 2.5 }` (totals 100; continues the trend of rows 1 to 6).

`ZONE_MIX` gains a row and a column (each row still totals 100):

| Zone visited | Home 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| 1 | 96.375 | 3 | 0.5 | 0.1 | 0.02 | 0.005 | 0 |
| 2 | 20 | 76.375 | 3 | 0.5 | 0.1 | 0.02 | 0.005 |
| 3 | 7 | 20 | 69.38 | 3 | 0.5 | 0.1 | 0.02 |
| 4 | 2.5 | 7 | 20 | 66.9 | 3 | 0.5 | 0.1 |
| 5 | 1 | 2.5 | 7 | 20 | 66 | 3 | 0.5 |
| 6 | 0.5 | 1 | 2.5 | 7 | 20 | 66 | 3 |
| 7 | 0.2 | 0.5 | 1 | 2.5 | 7 | 20 | 68.8 |

Zone 1 never shows a zone 7 visitor: the first session stays as tested.

**Ten creatures in six tiers.** Tiers 1 to 4 have two creatures each; Legendary and Mythic have one. A roll picks
the tier from `ROLL_ODDS`, then one of the tier's two at 50 / 50. Both share the tier's Power and income rows. The
zone's anchor is the first Common. Suggested ids `z7_t1` .. `z7_t6` and `z7_t1b` .. `z7_t4b`; the id form is the
tech-lead's, and every reader of `Ids.parseCreature` is checked. If this turns out costly, ship six and add the
four later: nothing else here depends on ten.

Other tables that run 1 to 6 today:

| Table | Change |
|---|---|
| Champ Roo's level cap (`SPECIAL_LEVEL_CAP`, M6-ORC-ROO) | **(proposal)** `{ 3, 6, 9, 12, 15, 18, 20 }`: zone 7 opens the last two levels, for every special. Ship this table with **part one**, before any Champ Roo exists (the first possible one is 6 December), so no player ever sees a cap go down. If struck: keep `{ 3, 6, 10, 13, 16, 20, 20 }` and zone 7 adds nothing to specials |
| `specialPriceZone` and the cap's range | Clamp 1 to 7 |
| Titan | Its zone is the highest zone anyone present has beaten, so 7 follows; tier 4 picks one of the two Epics at 50 / 50. A Mythic zone 7 Titan placed earns 120M a second at level 1: in the paper run |
| Rare Rush | Zone 7 can be the hot zone once a present player has beaten a boss there |
| The Lucky Spin | **Zone 7 is not added to the spin in M7 (proposal).** It is a paid random item; its odds table and the policy checks stay exactly as shipped (`vault/roblox-docs/paid-random-items-policy.md`, docs). The zone picker lists zones 1 to 6 only |
| Zone goals | "ZONE 7 READY" at 25,000,000 Power |
| Hazards, lighting, ambience, music, the zone strip, zone names, streaming, checks | One more of each |

The economy needs a fresh paper run before part two's gate (game-designer, half a day): time from zone 6 to the
first zone 7 boss, income with a full zone 7 plot against the track costs (the longest track ends at $503B total),
and the Titan case above.

### 3.4 What is new about the zone

**The hazard: Big Stomp.** Something enormous is walking over the throat; you only ever see its leg. Three
footprint pads lie across the 30-stud throat, staggered along it. One after another, 1.2 s apart: a shadow grows on
the pad for 0.9 s, the foot comes down for 0.5 s, and lifts. The full pattern repeats every 3.6 s. A hit while
carrying drops the boss as every hazard does (`Carry.DROP_PUSH`, 8 s to grab it). There is always a way through
(`Hazards.MIN_WAY`). Suggested row: `Hazards.STOMP = { prints = 3, print_across = 12, print_along = 8, warn_s = 0.9,
down_s = 0.5, step_s = 1.2 }`; the builder fits it to the throat.

**The mechanic: the Stampede (proposal).** The walk home from zone 7 is about 1,400 studs: near 80 seconds at carry
speed (18 studs a second), through seven hazards. Long enough to be a chore. So: pick up a boss inside zone 7 and a
pack of three small brick raptors runs with you, and **you carry at full run speed x1.25** (30 studs a second:
about 47 seconds home). **The first hazard that hits you scatters the pack**, and the rest of that carry is at
normal carry speed. Faster means the hazards come at you faster, so the whole run home is one held breath.

- Server: a Boosts provider `stampede` (`carryShare` +0.25, `walk` x1.25) switched on at pickup inside zone 7's
  room and off at the first hazard hit, at placing, or when the carry ends any other way. Carry's step checks and
  the hazard tolerance already scale with speed (`Hazards.toleranceFor`, up to 60 studs a second).
- Said once: this gives, for zone 7 carries only and only until a hit, what Rocket Duck sells everywhere. A Rocket
  Duck owner gets both (37.5 studs a second). I think that is fair to the buyer; the manager may disagree.
- Cut first if part two runs short (roadmap 2.1). Without it the zone still works.

### 3.5 Creature briefs for the art-director (theme A)

Names are in the game's style and are placeholders until the art-director and the manager agree. Body types are the
existing rigs (1 biped, 2 squat, 3 tailed striker, 4 charger, 5 rearing swayer, 6 flyer, 7 floater; "legged" is the
biped with leg groups). All original; nothing that resembles a known film, toy or game dinosaur.

| Tier | Name | Body type | Silhouette at 64 px | Personality move |
|---|---|---|---|---|
| 1 Common (anchor) | Nip Raptor | 1 biped, legged | Small, leaning forward, long stiff tail, big head | Two quick snaps, then scratches its head with a foot |
| 1 Common | Crack Hatchling | 2 squat | An egg with two feet and two fists poking out, head hidden | The top of the shell lifts, eyes peek, slams shut when hit |
| 2 Uncommon | Bonk Dome | 4 charger | Thick round skull like a helmet, short arms | Paws the ground, charges, sees stars after its own headbutt |
| 2 Uncommon | Swoop Ptero | 6 flyer | Wide angular wings, long crest behind the head | Hovers, folds, dive-bombs, lands on its face |
| 3 Rare | Club Tail | 3 tailed striker | Low, armoured back of square plates, a brick club on the tail | Spins once and swings the club (the manager's rule: a tail gets used) |
| 3 Rare | Sail Back | 1 biped, legged | A tall fan sail down the spine | The sail flashes a colour before each attack, so it teaches the counter |
| 4 Epic | Triple Horn | 4 charger | Frill like a shield, three horns | Hides behind its frill to guard, then rams |
| 4 Epic | Spike Stego | 3 tailed striker | A double row of upright plates, four tail spikes | Plates rattle down its back like dominoes before the tail whip |
| 5 Legendary | Tower Neck | 5 rearing swayer | A very long neck, small head high above the fight | Rears up and brings the neck down like a hammer |
| 6 Mythic | Rumble Rex | 1 biped | Huge head, huge tail, tiny arms wearing oversized boxing gloves | Tries to jab, cannot reach, looks at its arms, headbutts. On defeat it falls apart into a neat pile of bricks and one glove waves |

Rumble Rex is the zone's moment worth filming (`design-a-moment-worth-filming.md`, docs).

### 3.6 How it changes the rebirth choice

The first rebirth needs 10,000,000 Power. Zone 7's first boss is 25,000,000. At 10M that fight is 2.5x (brutal); at
about 17M it is the hard band. Zones are open, so this is a choice, not a wall:

- **Rebirth now:** bag Power x2, income x1.5, one more spot. Zone 7 comes easier next run.
- **Push on first:** earned bosses are reset at rebirth, so a zone 7 boss does not come with you. What does last:
  `zonesBeaten` holds 7 for ever, which lifts every special's level cap from 18 to 20 (if the cap table in 3.3
  stands), points the server's Titan at zone 7 while you are present, and fills ten Boss Book entries when the Book
  arrives in M8.

The rebirth screen says it in one line, either "Zone 7 beaten: your specials can reach level 20" or "Zone 7 not
beaten yet". `Rebirth.REQUIRED` is not changed. Zone 7's Mythic (225M) sits between rebirth 7 (160M) and rebirth 8
(250M), so the zone stays a live target for most of the rebirth ladder.

### 3.7 Edge cases

| Case | What happens |
|---|---|
| A player in the zone 6 room when part two goes live | New servers only; nobody is in a room when the world changes |
| An old server after the publish | It still shows six zones. A record that holds a zone 7 creature reads as "newer" there: temporary profile, nothing written (M6-CT1-2). The manager uses "migrate to latest update" after publishing |
| A zone 7 creature shows up in zone 6 (3%) | Its Power, band and the zone it counts for follow the creature, as for every visitor. Beating it there counts as beating zone 7 |
| Stampede, then a hit, then re-grab | Normal carry speed for the rest of that carry |
| Stampede, then the player drops the boss on purpose or leaves | The pack is gone; the boost ends with the carry |
| A Titan picked up in zone 7 | The Stampede applies: it is about where the pickup happens |

### 3.8 First-time explanation

The gate is open and the strip says "NEW ZONE!" as every zone does. The first-visit odds panel shows the tier odds.
Big Stomp teaches itself: the shadow comes first. The Stampede teaches itself: the raptors arrive at pickup and
the speed lines start; when a hazard hits, they scatter with a yelp and a small "PACK LOST" over the boss.

### 3.9 Part two is done when

1. Gate 7, the room, the hazard and the moved Big Bag are built by script on an empty lane end and pass the
   coordinate sweep; no coplanar faces.
2. Ten creatures (or six, if cut) are on the review line, with moves, portraits and names in the skin.
3. Every table in 3.3 is in Config; `ROLL_ODDS` and `ZONE_MIX` rows total 100; a 100,000-roll check matches them.
4. The spin's picker and odds are unchanged, byte for byte.
5. Stampede: on at pickup in zone 7, off at the first hit; speeds measured; Carry's checks pass at 37.5 studs a
   second.
6. The red panda collects one pad per 45 s for an online owner only; rotation and star rules as 2.1.
7. Full regression; hub and zone 7 triangles and script time against M6; a security read of the new server paths.
8. The orchestrator has looked at: the zone at phone size, the hazard, one carry home with and without a hit, the
   red panda on a plot. Fun, pace and sound are the manager's.

---

## 4. The calendar (#8), part one

### 4.1 What runs when

| Thing | When (UTC) | Rule |
|---|---|---|
| Boss Hours (event only) | Every hour on the hour for 10 minutes, 5 to 14 December | Section 1 |
| Titan Hours | Daily at 01:00, 11:00 and 19:00, for 60 minutes: evening in the Americas, in East Asia, and in Europe **(the times are a proposal; the manager's audience decides)** | In the window: Titan roll 1 in 5 a minute, 5-minute gap (`Config.Events.GLOBAL.TITAN_HOUR`, already declared; fill `WINDOWS_UTC = { 3600, 39600, 68400 }`, add `LEN_S = 3600`). About 6 Titans a server in the hour, against 1 to 3 in a normal hour |
| Rush Weekend | Saturday 00:00 to Monday 06:00 | Rare Rush every 10 minutes give or take 2, in place of 20 give or take 5 |

Economy note, said once: a placed Titan earns x5. Three Titan Hours a day is the largest new income source in M7.
It stays as the manager picked it; if `BossCaptured kind=titan` per player per day more than triples after release,
the first knob is `LEN_S` (60 to 30 minutes).

### 4.2 The chip

One chip in the top strip, the same text-on-studs style as the zone strip (the manager's text rule). It never
covers a HUD tile, the Huss button or the zone strip, at 874 x 402 and 640 x 300.

| State | Text | Look |
|---|---|---|
| Something is running | "GIANT HERE 08:12" · "TITAN HOUR 41:03" · "RUSH WEEKEND" | Pulses once every 4 s |
| Nothing running | "GIANT in 23:10" · "TITAN HOUR in 2:14:00" | Still |
| The player has won this Boss Hour | "GIANT in 51:20" with a small tick | Still |

Priority when two apply: the giant, then Titan Hour, then Rush Weekend. Under an hour it shows minutes and seconds;
over an hour, hours and minutes. In a fight the chip shrinks to its icon.

### 4.3 The list

Tap the chip: a small panel, at most seven rows, times in the player's **local** time worked out from the server's
clock: the next three Boss Hours with the player's "Wins 2 / 5" and "Ends Sun 13 Dec"; today's and tomorrow's Titan
Hours; "Rush Weekend: Sat and Sun". One line each, an icon, no paragraph. First open sets the flag `CalendarSeen`
(the chip shows a "!" until then, quiet in the tutorial as `Alerts.QUIET_IN_TUTORIAL` says).

Server owns every window; the client only formats. After the event the giant's rows drop out and nothing else
changes. Pattern: `visible-live-ops-event-cadence.md` (docs for cadence).

---

## 5. The Server Huss Meter (#12), part one

**What the player does:** nothing new. Every release at a bag that the server accepts fills one shared bar. When
it is full, everyone in the server gets 2x Power for 5 minutes. Then it rests for 10.

| Rule | Value |
|---|---|
| What counts | A bag release the server accepted and paid Power for. Perfect counts 2, anything else counts 1. Auto Punch and Perfect Auto Punch count 1 each. Fight punches do not count |
| Who counts it | The server, where it already judges the release. **The client sends nothing for the meter: no remote, no client count** |
| Target by players present | 1: 150 · 2: 280 · 3: 400 · 4: 510 · 5: 610 · 6: 700 · 7: 780 · 8: 850 |
| When the head count changes mid-fill | The target is set at the start of a fill. It can go **down** if players leave, never up: a join never empties the bar |
| Reward | `Boosts.addTimed("power2x", 300)` for every player present at the moment it fills (it adds time to a running 2x Power, under the 2-hour cap) |
| Rest | 600 s. The bar is grey with "RESTING 9:12". Releases do not count while resting |
| State to clients | One broadcast a second at most while it moves; a joiner gets the current state |
| Reset | With the server |

**Why the target curve.** One player at Punch Speed 1 makes 36 releases a minute at most (cycle 1.66 s), 59 at
Speed 10. In the normal loop (bag, fight, carry) expect 15 to 25 counts a minute per player.

| Players | Target | Per head | Everyone playing the loop | Half the server away or idle |
|---|---|---|---|---|
| 1 | 150 | 150 | about 7 minutes | - |
| 4 | 510 | 128 | about 6 minutes | about 12 minutes |
| 8 | 850 | 106 | about 5 minutes | about 10 minutes |

So a full server fills a little faster than a lone player, never slower, and one idle player does not sink it. At
the fastest (5 minutes to fill, 10 resting) 2x Power is up a third of the time; that is the ceiling and it goes on
the economy sheet as the new baseline for a busy server.

**Where it shows.** A thin bar under the top strip, shown while the player is at a bag or on their plot (where the
action that fills it happens), hidden in fights. In the hub, a real meter: a tall stud tube that fills, sized in
studs so it shrinks with distance (the manager's rule on world labels), with the count on its face.

**First time:** nothing is explained. The bar moves when the player punches; other players' punches move it too.
On the first fill a player sees (`MeterSeen`): banner "HUSS METER FULL! 2x POWER FOR EVERYONE", every bag in the
server flashes, the boost appears in the tray.

**Edge cases.** A player who joins during a fill shares the reward if present at the fill. A player who joins
during the rest gets nothing until the next. Leaving loses nothing saved (the boost time already granted is in
`boosts`). An idle Auto Punch owner fills the bar for everyone; that is a gift, and it is why Auto Punch counts 1
and never 2. A player in the tutorial counts and is rewarded; the tutorial's own 2x Power simply gets longer.

**Moments for the Feel pass:** `meterTick` (a soft rising blip, pitch by fill, own releases only), `meterNear` (at
90%: the tube shakes, the bar glows), `meterFull` (bell, every bag flashes, confetti from the tube), `meterRest`
(the tube drains over 2 s).

Patterns: `better-with-friends-first-version.md` (docs: one shared thing); `interact-with-other-players-progress.md`
(multi-source); `server-wide-boost-one-buyer-everyone-benefits.md` (**unverified**; here it is earned, not bought).

---

## 6. Zone goals and Underdog (#15), part one

The manager did not lock zones ("don't block, keep going"). These are goals, not gates.

### 6.1 The next-zone chip

Sits with the zone strip. Always shows the next zone the player's Power has not reached: "ZONE 3 at 2,500" with a
thin bar of the player's Power toward it. Thresholds are each zone's Common, read from `Zones.POWER`: 250 · 2,500 ·
25,000 · 250,000 · 2,500,000 · 25,000,000 (zone 7, from part two). Past the last one it shows the rebirth target
(`Rebirth.REQUIRED`). Entering a zone shows that zone's name in the strip as today.

### 6.2 "ZONE n READY"

When the player's Power first reaches a threshold: the strip flashes "ZONE 3 READY!", a burst on the avatar, and
the guide arrow points to that gate until they enter or 60 s pass. Once per zone per player, ever (`flags.ZoneReady<n>`,
true-only). It waits for a fight, a carry or another prompt to finish. Never in the tutorial. Moment: `zoneReady`
(a rising three-note sting, the strip punches in and out).

### 6.3 TOO STRONG

A boss in the `impossible` band (more than 3x the player's Power) shows the words TOO STRONG on its ground ring
and on the fight button. **The fight still starts if pressed.** No confirm box.

### 6.4 UNDERDOG!

| Rule | Value |
|---|---|
| Trigger | A fight won where boss Power / player Power at fight start was 2.0 or more. Server-judged from the snapshot |
| Not counted | The giant (it is always 1.5x), the tutorial's fights |
| What happens | The winner gets a bigger win: "UNDERDOG!" over the reveal and a crown burst. Everyone in the server gets a banner: "UNDERDOG! {player} beat {creature} at {x}x their Power" |
| Reward | None. No cash, no Power: nothing to farm |
| Limits | Per player: one server-wide banner per 5 minutes (the personal one always plays). Per server: one Underdog banner per 20 s; extra ones are dropped, not queued |
| Saved | `stats.underdogs` + 1 (a later glove skin reads it) |

Moment: `underdog` (crowd "ooh", a drum hit, the banner slides in). Patterns:
`end-the-first-session-wanting-more.md` (docs), `feedback-on-every-action.md` (docs),
`design-a-moment-worth-filming.md` (docs).

---

## 7. Spending in M7: pet prompts and "see what you paid for" (#16)

The manager: "fix our spending issues" and, on pet prompts, "yes. let's add!". What M7 does is small and honest:
nothing new is sold.

### 7.1 The finding this answers

From `verification/m6-pets.md`: all seven pets worked on the server, and the manager read three of them as broken,
because nothing on screen showed the effect at the moment it applied. A player who cannot see what a pass does will
not buy the next one. And the two point-of-need offers in `Config.Pets.OFFER` were never built.

### 7.2 The two prompts

Both are a **tile inside a screen that is already open**. Neither opens Roblox's purchase prompt by itself. Tapping
the tile opens that pet's card in the Pets screen, with its effect and Roblox's real price; only BUY there opens
the Roblox prompt. The free route sits beside it, first and at least as large (`offer-at-the-point-of-need.md`,
docs: keep the free path as visible as the paid one).

| Key | Pet | Shown when | What it says | Free route beside it |
|---|---|---|---|---|
| `fightLost` | Heart Hedgehog (+2 hearts) | On the loss toast, when the player ran out of hearts with the boss under 40% health, in the fair, hard or very hard band, and it is at least their second such loss this session | "2 more hearts would help. Heart Hedgehog: +2 hearts in every fight." | "Extra Hearts upgrade: $X" (the track's real next price), listed first |
| `offlineCapped` | Vault Hamster (+4 h pad cap) | On "While you were away", when the player was away longer than their pad cap by 30 minutes or more | "Your pads were full for 3 h 20 m." (the true time) "Vault Hamster: pads hold 4 hours more." | "Pad Vault upgrade: $X", listed first |

Why the health and band conditions on `fightLost`: the tile only appears when two more hearts would plausibly have
won. It never shows on a hopeless fight, so it never sells a fix that would not have worked.

**Caps (never nagging).**

| Cap | Value |
|---|---|
| Per session | 1 pet tile in total |
| Per UTC day | 1 in total |
| Same tile again | Not for 3 days after it was shown (`offers[key]` holds the day) |
| Never | In a player's first session; before the tutorial is done; in the first 5 minutes of a session; if the pet is owned; if its pass id is a stand-in or its price did not load; during a fight, a carry or another prompt |
| Timers, countdowns, "last chance" | None. The tile leaves with the toast or the panel. Ignoring it costs nothing and nothing says otherwise |

The server decides whether a tile may show and records it; the client only draws it. The Roblox prompt, the
purchase check and the pass grant are the paths already built and checked. Roblox's policy checks in the game
(`Config.Policy`) concern paid random items; pets are plain passes, so no restriction applies, and the Lucky Spin's
guards are untouched.

**Said once, for the manager:** a tile on a loss screen is the one place here that could feel like pressure. The
conditions above are how I kept it honest. If the manager would sooner not sell on a loss at all, strike `fightLost`
and keep `offlineCapped`.

**Two more the pets record suggests (proposals, not built unless the manager says yes):**

| Key | Pet | When |
|---|---|---|
| `fightTimeout` | Brawl Badger (x1.5 damage) | The clock ran out with hearts left and the boss under 40% health, second time in a session. Same caps |
| `longCarry` | Rocket Duck (carry at full speed) | After **placing** a boss carried home from zone 4 or further: a good moment, not a loss. Same caps |

Muscle Mole and Penny Pig get no prompt: there is no single moment when the need is felt. They stay in the shop.

### 7.3 Bonus chips: every paid effect visible where it works

One small part, used everywhere: the pet's face and the number it adds, drawn at the spot where the bonus applies.
Large the first time in a session, small after. Owners only. Display only: the server already applies every one.

| Paid thing | Where it now shows |
|---|---|
| Heart Hedgehog | The two extra hearts on the fight plate have their own outline and pop in a beat after the others with "+2" |
| Zen Panda | On the hold bar, a tick marks where the Perfect zone would end without it; the extra width is a lighter shade |
| Vault Hamster | "While you were away" adds a line: "Vault Hamster: +$12,400" (the cash the extra hours really held) |
| Muscle Mole | The floating Power number from a burst carries a small "x2" |
| Penny Pig | The cash that pops from a collected pad carries a small "x2" |
| Rocket Duck | At pickup: speed lines and a "FULL SPEED" chip for a second |
| Brawl Badger | The first hit of each fight shows "x1.5" on the damage number |
| Timed boosts (bought or earned) | Already in the boost tray; no change |
| Extra Spots | Spots 16 and 17 carry a thin gold edge (gold means Robux in this UI) |

### 7.4 An event item for Robux (#17): not in M7

It does not fit honestly yet. The game has no cosmetics system (that is M9), the event's own reward is free, and
the rule for this event is that nothing in it is sold. The one thing that could be built this week is a limited-time
pet as a new pass, taken off sale at the event's end. That is a sold, time-limited item for an audience of 8 to 16,
and a new pass the pack never approved. I recommend the first event item be **earned**, in M9. If the manager wants
a sold one sooner, it needs: their yes, a price, a stated real end, and a benefit the giant does not give free.

### 7.5 Later, with policy notes

| Later item | Note |
|---|---|
| Glove skins, punch effects, boss skins (M9) | Expression only. Sold as plain passes or products at a shown price. Never in a random box: a paid random item needs odds shown before purchase and another route for restricted players (`paid-random-items-policy.md`, docs, checked 2026-11-11) |
| Event-only items | Earned first. A sold one states its real last day; a discount is real only if the item sells at full price at other times (`honest-offer-wording-true-dates-no-permanent-sale.md`, docs) |
| A starter offer after the first loop | The Starter Pack exists; whether to show it after the first placed boss is a question for live data, not M7 (`first-offer-early-and-good-value.md`, docs) |
| Season pass (#20) | `season-pass-brainstorm.md`; nothing built without the manager's approval |
| Under-13 players | No chat-based offers, no offer wording that pressures, nothing random for Robux without the policy route. Roblox's parental controls can limit spending; the game must behave when a prompt is refused (it does: a refused prompt is a quiet close) |

---

## 8. Analytics to add, and what is measured after release

Custom events are few on purpose. All logged on the server.

| Event | Value | Fields | Answers |
|---|---|---|---|
| `EventJoined` (exists) | 1 | `kind` gains `giant`, `titanHour`, `rushWeekend`; `zone` | Share of daily players who fight the giant at least once |
| `GiantWin` | the win number (1, 2, .. capped at 9) | `rebirthBucket`, `dayOfEvent` | How many reach 1, 3 and 5 wins; on which day |
| `MeterFilled` | seconds the fill took | `players` | Fill time by server size against the table in section 5 |
| `Underdog` | ratio x 10 | `band`, `homeZone` | Are players trying hard fights more |
| `ZoneReady` | zone | `minutesBucket` (session minutes) | The real pace, zone by zone |
| `OfferShown` | 1 | `offer`, `result` (shown, opened, bought) | Each tile's open and buy rate |
| Shop funnel (exists) | - | `source = pointOfNeed` at step 1 | The tiles against the shop tiles |
| `BossCaptured`, `HazardHit` (exist) | - | `homeZone` and `zone` accept 7 | Share of players past zone 6 who place a zone 7 boss; drops per carry from zone 7 |

Read after release (the manager brings the numbers through `/retro`; agents cannot see the dashboard):

1. Boss Hours: share of daily players with `EventJoined kind=giant`; `GiantWin` at 1, 3 and 5; `ReturnedNextDay`
   during the event against the days before it. Launch week with ads running is a weak baseline: direction only.
2. Sessions that end within a minute of a Boss Hour closing (do players stay, or leave on the hour).
3. Meter: bag releases per player per minute before and after; session length by server size.
4. `FightEnd` by band: sessions that end within a minute of a loss in the two hardest bands (the open-zones
   question).
5. Pet tiles: open rate, buy rate, and quits within a minute of a `fightLost` tile against losses without one. If
   quits rise, the tile goes.
6. Titans captured per player per day (the Titan Hour income watch).
7. Zone 7: power at the first rebirth before and after; share of first rebirths taken with zone 7 beaten.

---

## 9. Patterns applied (for `team/decisions.md`)

`visible-live-ops-event-cadence.md` (docs) sections 1 and 4 · `end-the-first-session-wanting-more.md` (docs) 2.1,
3.2, 6 · `add-depth-behind-gates-protect-the-first-session.md` (multi-source) 3 ·
`better-with-friends-first-version.md` (docs) 5 · `interact-with-other-players-progress.md` (multi-source) 5 ·
`offer-at-the-point-of-need.md` (docs) 7 · `honest-offer-wording-true-dates-no-permanent-sale.md` (docs) 1.1, 7 ·
`sources-sinks-and-expected-value.md` (docs) every reward · `design-a-moment-worth-filming.md` (docs) 3.5, 6.4 ·
`feedback-on-every-action.md` (docs) 6, 7.3 · `earn-the-return-without-manufactured-loss.md` (multi-source, a
caution) 1.2, 2.1, 7.2 · `paid-random-items-show-odds-before-purchase.md` (docs) 3.3, 7.5.

No evidence in the vault, **unverified**: a rotating day-7 special, a collecting helper, the Stampede carry, the
meter's target curve, hourly-for-ten-minutes as the event beat.

---

## 10. Questions for the manager's playtest (part one, by test hook)

1. When the giant arrived, did you know where to go and that you could fight it, without reading anything?
2. Was the giant's fight hard in a good way at your Power? And at a brand-new player's Power (try the stand-in
   profile)?
3. After the first win, did you know what the four empty stars wanted from you?
4. Did you notice the Huss Meter without being told? Did the fill feel earned or random?
5. Did either pet tile feel like help, or like being sold to at a bad moment?

Silent-observer table for a second tester: step · hesitated · seconds · quit, over: sees chip, hears warning,
walks to zone 1, starts the fight, wins or loses, reads the reward.
