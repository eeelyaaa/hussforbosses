# The Huss Boxing Ring: spec

Game-designer, 2026-11-30. Paper only: nothing here ran in Studio, nothing is built, no file in `src/` or the place
was touched. Sources read: `manager-picks-2026-11-30.md` (the idea is its last section), `pack/brief.md` (F8, the
fairness line), `roadmap.md`, `m7-spec.md`, `../m7-plan.md`, `Shared/Config/Fight.lua`, `Punch.lua`, `Pets.lua`,
`Boosts.lua`, `Shared/Net.lua`, `Data/Schema.lua`, `Systems/Fight.lua` (header), `studio/BuildHub.lua` section 5.1.

**The manager's words (2026-11-30), the spec:** "you know what else we can add here. have like a 'huss boxing
ring' in the middle. where players fight each other. and of course we somehow take their power into account. it
would have to work a little different than the fighting of bosses to work, but I think it would be good idea. I'd
like to have this in with first major update/event."

**How to read it.** The manager's words are fact. Everything I added to make it buildable is a **(proposal)**: the
manager can strike it and the rest stands. Every number is a paper draft. F8 stands: nothing is ever taken from a
player. The ring ships behind a feature switch (`Shared/Config/Features.lua`), off on Live until its gate passes.

Said back in one sentence: **two players who both chose to step up trade "huss huss huss" on the same bell; the
better-timed burst gets through and costs the other hearts; the stronger player starts with a few extra hearts,
never enough to be safe from better timing.**

---

## 1. The rules of a ring fight

### 1.1 Loop sheet (short)

| | |
|---|---|
| Concept | The player out-times another player in the ring. |
| Second to second | The bar starts on the bell. Hold the Huss button, let go on yellow. Same input as the bag and the boss fight |
| Minute to minute | One match: up to 8 exchanges, about 30 seconds. Win, lose or draw, then back to the bag |
| Session to session | Beat the three sparring belts (once each); hold the server's crown; a best win streak to beat |
| What it changes in the core loop | A small timed 2x Power for the first bouts of the day. The ring is practice for the release timing every boss fight uses |
| What a second player adds | The opponent, and a crowd |
| Left out of the first version | Named challenges, bets of any kind, a ring currency, a cross-server board, tag teams (#14 stays a future note) |

### 1.2 How two players get in (opt-in only)

| Step | Rule |
|---|---|
| Where | Two **corner pads** on the lawn beside the ring: red and blue. Nothing happens to a player who does not step on one |
| Step up | Standing on a free pad shows one HUD button, "STEP UP" (hold 0.5 s, so walking across a pad does nothing). The player is now "in the corner": still on the lawn, free to walk off |
| Step down | Walk more than 10 studs from the pad, press LEAVE, start a carry or a boss fight, or leave the game. No cost, no cooldown |
| A second player takes the other pad | Both see one card: both names, both Powers, the extra hearts the stronger one gets (1.4), and a READY button. 8 seconds. **Both must press READY.** If either does not, both stay in their corners and nothing happens |
| Nobody else comes | After 5 s alone in a corner (at once on a one-player server) the card offers "SPAR": a match against the ring's sparring partner (1.9) |
| Who may step up | Tutorial done, not carrying, not in a fight, not knocked down, 10 s since their last ring match ended |
| What nobody can do | Challenge a named player, send a prompt to another player's screen, pull anyone into the ring, type anything. A player only ever sees a ring prompt because they walked onto a pad themselves |
| At the start | The server moves both onto the canvas, 8 studs apart, facing each other, and holds them there (as a boss fight does). A RUN button is always on screen: pressing it is a forfeit (1.8) |

Why pads and a double READY, and not a challenge another player accepts: a challenge puts a prompt on another
child's screen and lets one player pester another. With pads, saying no is doing nothing. **(proposal)**

### 1.3 What a match is: the exchange

A match is a row of **exchanges**. One exchange:

| Moment | What happens |
|---|---|
| The call | Server sends the exchange to both: its number, the bell time `openAt` (server time, 0.8 s ahead) and the bar's target `T` |
| The bell | **One shared bar** starts filling for both players at `openAt`, by itself. Both clients draw it from the server's clock, so it is the same beat for both and for the crowd |
| The input | Hold the Huss button (before the bell or after it), let go in the yellow zone. Judged hold `h` = release time minus `openAt`, graded by the game's own `Config.Punch.judge`: in the zone's middle = **three** husses, in the wider zone = **two**, anywhere else, a tap, or held past the bar's end = **one**. No input at all = **none** |
| The reveal | When both releases are in, or 0.35 s after the bar's end, the server decides. Nobody is shown the other's result before that |
| The burst | Both avatars throw their husses on the same three beats (0, 0.213, 0.401 s: the recording's rhythm, unchanged). A huss the other player also threw is **blocked**, glove on glove. A huss the other could not answer **lands** |
| Hearts | **Each huss that lands costs one heart.** Three against one: 2 hearts. Three against two, or two against one: 1 heart. Same count: a CLASH, nobody is hurt. Three against none: 3 hearts |
| Next | 0.5 s, then the next call |

| Value | Draft | Note |
|---|---|---|
| Hearts | 5 each, plus the Power bonus (1.4), at most 8 | The overlay already draws up to 8 |
| Exchanges | At most 8 | |
| Win | The other player has no hearts left; or after exchange 8, **more hearts left** | So extra hearts are a head start, not only a longer life |
| Level after 8 | Sudden death: up to 3 more exchanges with the zone at 0.7x width; the first one that is not a CLASH decides. Still level: a **DRAW** | Two flawless players draw. That is fine |
| Bar target `T` | Picked by the server per exchange from `{0.70, 0.85, 1.00, 1.15}` s, the same for both. Never the same twice in a row. The yellow zone is drawn where it is, so nothing is hidden **(proposal)** | It makes each exchange a read, not a memorised rhythm. Fallback: fixed `T` = 0.91 |
| Zone half-widths | three: 45 ms either side; two: 112 ms either side. **The same for both players**: Power, Punch Speed, rebirths, Focus Training and pets do not change the ring's zone | On the bag the zone is 80 ms at 25 Power and 35 ms at 2.5M. A ring zone that followed Power would punish the stronger player |
| Bar end | `Config.Punch.zone`'s own rule: `max(1.3 x T, T + w2 + 60 ms)` | |
| One exchange | About 3.1 s (0.8 call, about 1.0 hold, 0.2 reveal, 0.61 burst, 0.5 rest) | |
| A whole match | Typical 7 to 8 exchanges: about 25 s, plus 3 s walk-on and 4 s result = **about 32 s**. Longest possible (11 slow exchanges): about 50 s | Under a minute, always |
| Counters, wind-ups, the fight clock | None. The ring has no boss attack; the other player's burst is the attack | |

**How it differs from a boss fight** ("a little different", as asked): the bar starts on a shared bell instead of on
your press; you are not emptying a health bar, you are trying to throw more husses than the other player on each
bell; hearts are the only score; Power does not set damage.

### 1.4 How Power counts

Power is read once for both, when both press READY. `r` = the higher Power / the lower (each at least 1).

| r | Extra hearts for the stronger player |
|---|---|
| under 2 | 0 |
| 2 to under 10 | +1 |
| 10 to under 100 | +2 |
| 100 and up | +3 (the cap) |

That is the whole rule. It is shown on the READY card before either player agrees ("STRONGER: +2 hearts"). It is a
compressed curve on purpose: Power in this game runs from 25 to over 25,000,000, and anything linear would make the
ring a Power check with extra steps.

**The maths.** Timing skill is modelled as how far off the middle a player lets go, a spread in ms. With the ring's
zone that gives each exchange these chances (exact sums over the match, not a simulation; a model, not data):

| Skill (spread) | three | two | one |
|---|---|---|---|
| New (110 ms) | 32% | 38% | 31% |
| Typical (70 ms) | 48% | 41% | 11% |
| Sharp (40 ms) | 74% | 26% | 0.5% |
| Flawless | 100% | 0 | 0 |

Typical matches the brief's own "typical player" (45% Perfect).

**Chance the WEAKER player wins**, by both players' skill. Draws are under 2% except where noted.

Match-up 1, equals: 2,500 against 2,500 Power (5 hearts each).

| Weaker is... \ Stronger is... | New | Typical | Sharp | Flawless |
|---|---|---|---|---|
| New | 50% | 15% | 1% | 0% |
| Typical | 84% | 50% | 9% | 0% |
| Sharp | 99% | 91% | 49% | 0% |
| Flawless | 100% | 100% | 98% | draw |

Match-up 2, three times apart: 2,500 against 7,500 (5 hearts against 6).

| Weaker \ Stronger | New | Typical | Sharp | Flawless |
|---|---|---|---|---|
| New | 37% | 9% | 0% | 0% |
| Typical | 75% | 35% | 3% | 0% |
| Sharp | 98% | 82% | 29% | 0% |
| Flawless | 100% | 100% | 87% (5% draws) | 0% |

Match-up 3, a hundred times apart: 2,500 (zone 3) against 250,000 (zone 5) (5 hearts against 8).

| Weaker \ Stronger | New | Typical | Sharp | Flawless |
|---|---|---|---|---|
| New | 17% | 2% | 0% | 0% |
| Typical | 51% | 13% | 0% | 0% |
| Sharp | 88% | 52% | 5% | 0% |
| Flawless | 99% | 91% | 32% | 0% |

Read plainly: at equal skill a 3x stronger player wins about two matches in three and a 100x stronger one about
seven in eight, so Power clearly counts. One step of skill cancels a 100x gap (a typical player against a new one
with 100x the Power is a coin flip; a sharp one against a typical 100x player too), and flawless timing beats a
typical 100x player nine times in ten. Nobody is unbeatable, nobody's Power is ignored.

Levers if playtests disagree, in this order: the zone widths (skill matters more or less), the hearts per step, the
thresholds. All in `Config.Ring`.

### 1.5 Pets and paid passes inside the ring

**Recommendation (proposal; the manager decides, question 1): nothing paid changes a ring match directly.**

| Paid thing | In boss fights | In the ring (recommended) |
|---|---|---|
| Heart Hedgehog (`pet_guard`, +2 hearts) | +2 hearts | No effect |
| Focus pet (`pet_focus`, zone 1.25x wider) and Focus Training | Wider zone | No effect: one zone for both |
| Brawl Badger (`pet_brawler`, 1.5x damage) | 1.5x damage | No effect: the ring has no damage number |
| 2x Power pass (`pet_power`), timed 2x Power | More Power from the bag | Counts only through Power itself. Doubling Power moves `r` by a factor of 2: at most one threshold, one heart, and usually none |
| Punch Speed (cash) | Shorter bar | No effect: one shared bar |
| Auto Punch, Perfect Auto Punch | Bag only | Never in the ring (already refused outside the bag pad) |
| Pets that follow | - | They sit at the ringside while their owner fights (look only) |

Why, said once. The brief's fairness line allows paid advantages, including against other players, and that is the
manager's call; it was written when the game had stealing, and F8 has since removed every other place where one
player's purchase lands on another player. The ring would be the only one. +2 hearts on a 5-heart match is worth
more than a 10x Power gap (which gives +2), and a loss to a bought heart in front of the server is the thing in
this feature most likely to feel bad to a child and to read badly on a clip
(`vault/playbooks/game-designer.md`, "Set the fairness line per game": the manager's own rule, with a multi-source
caution in `vault/patterns/earn-the-return-without-manufactured-loss.md`). It also keeps the READY card honest: what
it shows is all there is. If the manager wants pets on, it is one switch, `Config.Ring.PAID_EFFECTS = true`
(hearts +2 and zone x1.25 apply, both shown on the READY card before anyone agrees).

Nothing is sold for the ring. No entry fee, no paid rematch, no paid heart.

### 1.6 Spectators

| What | How |
|---|---|
| The fight itself | Both avatars and every huss, block, hit and knockdown are played on every client within 150 studs, from the server's result for each exchange (one small broadcast per exchange) |
| The score | The ring's sign board shows both names and both heart rows (a surface on a part, sized in studs, so it shrinks with distance: the manager's rule on world labels). No floating labels over the fighters |
| The ropes | Only the two fighters are inside. Everyone else stands on the lawn around the apron |
| Crowd reaction | A crowd "ooh" on a 2-heart or 3-heart hit, a bell and a cheer at the end, heard within 150 studs. Cube confetti from the corner posts on a win |
| Server callout | One banner through the existing queue (`Events.Announce`, shown by display name, never a server-built text): "{player} is the RING CHAMP!" when the crown changes hands; "{player}: 3 WINS IN A ROW!" at 3, 5 and 10. At most one ring banner per 60 s per server; extras are dropped, as Underdog does. Never a banner that names the loser |
| A moment worth filming | A 100x weaker player winning: "GIANT KILLER!" over the result and on the banner (`vault/patterns/design-a-moment-worth-filming.md`, docs; optional) |

### 1.7 What the winner and the loser get

Nothing is taken from anyone, ever (F8). No cash, Power, boss, heart or streak is lost outside the match.

| Thing | Who | Rule | Saved |
|---|---|---|---|
| "Good fight" | Both, win or lose | The first 3 player matches of the UTC day that reached exchange 3 each give 2x Power: 5 minutes for a win or a draw, 3 minutes for a loss (`Boosts.addTimed("power2x", ...)`, under the 2-hour cap). One paid match per opponent per day | `ring.day`, `ring.paid`, `ring.vs` |
| Win streak | Winner | Counts player wins in a row **this session**. A loss or leaving the server ends it. Shown on the result card and under the name on the ring's board | Session only. The best ever is saved (`ring.best`) |
| The crown, "RING CHAMP" | One per server | The winner of the latest player match wears a stud crown (a real model on the head, sized in studs) until they lose a ring match or leave. Refusing matches does not lose it | Session only |
| Ring wins | Winner | A lifetime count, at most 5 a day from the same opponent. M9's glove unlocks can read it ("win 10 ring matches") | `ring.wins` |
| The three belts | Solo, once each | Beating the sparring partner at each of its three levels gives 5 minutes of 2x Power, once ever (1.9) | Three true-only flags |

What feeds the core loop: the 2x Power (more Power at the bag, so the next boss). It is small on purpose. The most
a day can give is 15 minutes; the Huss Meter alone can give a third of all playtime. On the economy sheet the ring
adds under 2% to a 2-hour day's Power and nothing to cash.

What gives "something to look to": the crown today; the three belts; the best streak. **Later, not in this spec:**
a weekly champion board (M9, beside the boss rush board and its ordered store). I would not rank that board by raw
wins (1.8, "what cannot be fixed"); it is question 4.

Not built, on purpose: a ring currency or shop (a second game; `one-simple-mechanic-with-depth.md`, multi-source),
a saved streak that a missed day or a loss wipes (`earn-the-return-without-manufactured-loss.md`, multi-source,
a caution), any bet.

### 1.8 Anti-abuse

| Risk | Rule |
|---|---|
| Win trading with an alt | The only thing with value is the daily 2x Power: 3 paid matches a day, one per opponent, exchange 3 must be reached. An alt pair earns what two honest strangers earn, once. Wins toward gloves: at most 5 a day from one opponent. The crown and the streak are session cosmetics |
| AFK farming | No input in an exchange = "none" (takes up to 3 hearts). Two "none" in a row = forfeit. A forfeit before exchange 3 pays nobody |
| Leaving mid-fight | RUN, walking is impossible (held), disconnect, death or reset = a forfeit: the leaver gets a loss, the stayer a win and the streak. The stayer's "Good fight" boost needs exchange 3. Nothing is taken from the leaver; their session streak ends |
| Rejoining | Daily caps are saved, so a rejoin resets nothing. Crown and streak are gone with the session |
| Spam | `Ring.Enter` and `Ring.Leave` 2 a second; 10 s between a player's matches; one match per ring at a time; the READY card times out after 8 s |
| Lag between two clients | See below |
| Griefing a waiting player | Stepping on a pad and never pressing READY wastes 8 s of the other player's time and nothing else. After two timeouts in a row the non-ready player is put off the pad for 30 s |
| The loser's feelings | The result card says "Good fight!" for both. No banner names a loser. The knockdown is the game's own 2 s flop |

**Lag and who is in charge of timing.** The server owns the bell, the zone, the grade and the hearts. The one thing
it cannot see is the instant a finger lifted, so the ring uses the trust rule the boss fight's counter already uses
(`Config.Fight.lagAllow`, SF1):

- Each client draws the bar from the server's clock and stamps its release with `GetServerTimeNow()`.
- The server judges that stamp if it arrives within `clamp(ping + 0.10, 0.20, 0.35)` s of itself and is not in the
  future; otherwise it judges the time it received the release.
- The exchange is decided at the bar's end + 0.35 s at the latest, and both players get the result in the same
  server step. Arrival order never matters: each player is graded against the bell, not against the other.
- So two honest players at 40 ms and 250 ms ping are graded alike. Above about 250 ms a player is judged on
  receipt and is at a real disadvantage; the HUD shows a small "weak connection" mark so they know why.

**What cannot be fixed, said plainly.** A cheating client can stamp every release in the middle of the zone. The
server cannot tell that from a flawless player; this is true of the bag and boss fights today (the brief accepts a
bounded gain there). In the ring it means a cheater wins every match. The answer is in the rewards, not the
netcode: a ring win is worth a cosmetic crown and a boost anyone gets by losing three matches. That is also why a
public board ranked by ring wins is a bad idea. Cheap extra: log each player's share of "three" over their last 30
ring releases (analytics only; over 95% is a flag for the manager to look at, never an automatic punishment).

### 1.9 One player on the server: the sparring partner

The game is launching; most servers will hold one to three players. Without this the ring is dead most of the time.

| Rule | Value |
|---|---|
| Who | An NPC in the ring's far corner. **(proposal)** the existing Champ Roo model, the boxing kangaroo (no new art; it also shows off the day-7 reward). The art-director confirms it does not read as "this is somebody's boss"; fallback: a stud-built dummy of about 10 parts |
| Its Power | The player's own. Equal hearts, 5 against 5. No Power bonus either way |
| Its timing | The server rolls its grade each exchange from a fixed spread. No client is involved |
| Three levels, in order | **Rookie** (110 ms: wins about 15% against a typical player), **Pro** (70 ms: 50%), **Champ** (45 ms: about 85%). Beat one to open the next |
| Rewards | Each level's first win, once ever: 5 minutes of 2x Power and that belt on the result card. After that: nothing but the practice |
| What it never counts for | Ring wins, the streak, the crown, the daily "Good fight" (`vault/patterns/practice-matches-dont-count-toward-saved-stats.md`, **unverified**: the manager's own call in another game) |
| Yields to players | If a second player steps onto the other pad while someone is waiting, the READY card for the player match shows. A spar already running finishes first (30 s) |

### 1.10 The simpler fallback: the score duel

If the hearts-and-blocks rules prove too much to build or to read, build this instead. Same pads, same READY card,
same shared bar, same server rules.

| | Recommended (1.3) | Fallback |
|---|---|---|
| Length | Up to 8 exchanges, can end early | Exactly 5 exchanges |
| Score | Hearts lost to unanswered husses | Each player adds their own husses (1, 2 or 3) to their own score |
| Power | Extra hearts | The same table as a head start in points (+1, +2, +3) |
| End | Hearts out, or more hearts left | Higher score; level = one more exchange until it differs (3 at most, then a draw) |
| Weaker player's chance, equal skill (typical), 1x / 3x / 100x | 50% / 35% / 13% | 50% / 32% / 8% |
| Flawless weaker against a typical 100x player | 91% | 65% |
| What it loses | - | Blocks, knockouts, the comeback; it is two people scoring next to each other |

---

## 2. Where it stands

The manager said "in the middle". The exact middle of the hub is the lane: the track runs X 188..224 from Z 118 to
the gate, and the yard's centre (206, 160) is on it, under the gantry. Today's ring is decoration on the left lawn:
apron X 128..148, Z 160..180, with an invisible box so nobody stands in it.

| Option | What it means | For | Against |
|---|---|---|---|
| A. Enlarge the ring where it is | Apron grows to 24 x 24 around the same centre (138, 170) | Cheapest: a resize, no part added. No sight line changes | 40 studs from the lane. Not "in the middle" |
| **B. Swap the ring and the pond (recommended)** | The ring moves beside the lane at mid-yard: apron X 158..182, Z 158..182 (24 x 24, canvas 20 x 20). The pond (now at 172, 160) moves to the old ring site (138, 170) | As close to the middle as the yard allows without closing the lane. Every player running to the gate or carrying a boss home passes within 6 studs of the ropes. In view from all eight plots. The crowd stands on the lawn to the west and south, off the lane. The lane, the gate, the plots and every Z-keyed check stay where they are | Half a day of builder work. One sight line to re-check (below) |
| C. On the lane, at the true centre | A ring at (206, 162) with the lane splitting round it | Literally the middle | Leaves 6 studs each side of a 36-wide lane for every carry; sits on the fallback spawn, the centre line, the lane arrows and under the gantry; the lane layout is frozen and M8b's hub spec lists the track as keep-out. Not recommended |

**What the builder changes for B** (all in `studio/BuildHub.lua`, sections 5.1 and 5.6; exact values are the
builder's, these are the limits):

1. Ring pieces: same parts, new sizes and place. Apron 158..182 x 158..182 (Y 0..2), canvas 160..180 (Y 2..3),
   four corner posts, twelve ropes, the step. The two birds that hop on the corner posts move with the posts.
2. Pond: `PX, PZ = 172, 160` becomes `138, 170` (everything in it follows those two numbers).
3. In the way of the new site: lawn tree 102 at (166, 184) (move it, for example to the pond's old site edge);
   the gym corner at X 152..156 stays but is 2 studs from the apron: move it 4 west or fold it into the ringside.
   Bench 3 at (158, 191) faces the ring already: keep. The gantry's left post (X 184..186) is 2 studs clear.
4. The ring's invisible box stays: only fighters are ever inside. The server places them and holds them. Either the
   box becomes four thin walls (+3 parts) or, better, it stays one part in a collision group the two fighters do
   not collide with (0 parts; the tech-lead picks).
5. New parts: two corner pads on the lawn on the ring's west side, away from the lane (flush plates, red and blue),
   and one sign board on the lane side for the names and hearts: **+3 parts. The hub has 4 spare under 2,450.**
   The sparring partner, the crown and effects are runtime models outside `Workspace.Hub`.
6. Checks to update: the WorldHub rows that name the ring, the 16-blocker count, the z-fight scan (the canvas on
   the apron, the pads on the lawn: no coplanar faces), the coordinate sweep.
7. **Sight line, UNVERIFIED on paper:** from plot 3's bag pad the line to the zone 1 gate crosses about X 165 at
   Z 170, which is inside the new ring. Ropes and posts are see-through and 11 tall, the pond was flat. The builder
   looks from all eight bag pads (the first-session cue, and the giant's arrival over zone 1's far wall in M7). If
   the gate or the guide arrow's target is hidden, slide the ring toward Z 150 or fall back to option A.
8. Triangles: the hub's centre view is already 81-88k against a 70k budget (`handoff-m6.md`). The ring's resize
   adds none; the sparring partner adds one creature. The performance-optimizer measures with a match running and
   six watchers.
9. Keep-out lists: add the ring's new footprint and its pads to `m8-plan.md`'s list (M8b). The Huss Meter tube has
   no site yet: put it on the right lawn or at the gate, not beside the ring.

Phone readability: fighters stand on a canvas 3 studs up, so heads clear a standing crowd; the match camera is the
fight camera's side view framed on both fighters (the scripter reuses `Config.Fight.CAMERA`, with the pair's
bounding box as the subject).

---

## 3. What the player sees

### 3.1 The HUD in a match

Reuse `Ui/FightOverlay`, `Ui/HussBar` and the Huss button. No new screen.

| Place | Shows |
|---|---|
| Top left | Your name, your Power, your heart row |
| Top right | Their name, their Power, their heart row. Under the stronger player's row: "+2 POWER HEARTS" |
| Top centre | "ROUND 3 / 8" where the boss's health bar would be. No clock |
| The hold bar | As everywhere, with the yellow zone where this exchange's `T` puts it. A bell flash at `openAt` |
| After each reveal | Both grades as big words at the two fighters ("HUSS x3" / "HUSS x1"), "BLOCKED" or "CLASH!", hearts breaking on the beats they are lost |
| Bottom left | RUN (small, as in a boss fight) |
| Hidden during a match | The zone strip, the event chip, the meter bar, shop tiles, every offer and prompt |

Must fit 874 x 402 and 640 x 300, clear of the Huss button, jump and the top bar, like every fight screen.

### 3.2 First time, results, refusals

- **First time (one line, on the READY card and above the bar for the first match only):** "Let go on yellow. Out-huss them to break a heart." Saved once in `flags.RingSeen`.
- **The READY card:** both names and Powers, the hearts each starts with, READY, and a small LEAVE. If pets are off (1.5): nothing about pets. For a spar: the belt's name and "Practice: your streak is safe".
- **Result card (4 s, then gone; never blocks walking):** WIN, LOSS or DRAW; "Good fight!" on every card; hearts left; streak ("2 IN A ROW"); the boost if one was given ("2x POWER 5:00"), or "Come back tomorrow for more ring boosts" when the day's three are used; the crown if it changed hands.
- **Refusals** (display text for the skin's `Names`): `tutorial` "Beat your first boss first." · `carrying` "Put your boss down first." · `busy` "The ring is busy. Watch this one!" · `taken` "That corner is taken." · `cooldown` "Catch your breath."

### 3.3 Feel moments (for the Feel pass)

`ringBell` (the bell at each `openAt`), `ringBlock` (glove on glove, a spark), `ringHit` (the flinch the boss
attack already uses, a heart breaks), `ringClash` (both recoil half a step, a bigger spark), `ringKO` (the 2 s
knockdown, the bell three times, the crowd), `ringCrown` (the crown drops onto the winner). Avatars use the clips
they have: the three jabs, the flinch, the knockdown. No new Animation assets expected.

### 3.4 Roblox policy points for a young audience

| Point | The ring |
|---|---|
| Chat | No text entry, no free text on any card or banner. Names are display names filled in on the client |
| Real-money wagering | None. No entry fee in Robux or cash, no stake, no pot, no bet by fighters or by watchers |
| Anything like gambling | Nothing random is given or bought. The sparring partner's timing is random but pays nothing after its three first wins |
| Violence level | The same as the rest of the game: cartoon jabs, a flinch, a 2 s flop, no blood, no injury, bodies do not stay down. The content-maturity answers given for boss fights should still hold |
| To re-check before the switch goes on (**UNVERIFIED**) | The maturity questionnaire's wording on fighting between players: the digest `vault/roblox-docs/game-page-icon-description-genre-maturity-audience.md` (2026-11-10) covers violence levels, not player-against-player specifically. Live-ops or the producer reads the current page and updates the digest |
| Pressure | No prompt reaches a player who did not step on a pad. Nothing is lost by declining, losing or leaving. No offer is shown in or right after a match |

---

## 4. Server authority and the contract

### 4.1 Remotes

A new family `Ring` in `Shared/Net.lua`. The release itself reuses `Punch.Huss`, so the press and release path that
is already validated (seq, stamps, rate 8) is not written twice. The tech-lead owns the final names.

| Remote | Dir | Payload | Server checks |
|---|---|---|---|
| `Ring.Enter` | c2s, rate 2 | `{ corner: 'red'|'blue' }` | Switch on; type; tutorial done; not carrying, fighting, knocked down; root within 8 studs of that pad by the server's position; corner free; 10 s cooldown. Refused with a reason from 3.2 |
| `Ring.Ready` | c2s, rate 2 | `{ matchId: number, spar: boolean? }` | The player is in a corner; `matchId` is the live offer for that player; inside the 8 s. `spar` only when the other corner is empty |
| `Ring.Leave` | c2s, rate 2 | `{}` | In a corner: steps down. In a match: forfeit |
| `Punch.Huss` (exists) | c2s | gains `context: 'ring'` | Only during a running exchange of the sender's own match, after its call and before its decision; one down and one up per exchange; hold start is `openAt`, never the press; stamp trusted by the `lagAllow` rule, else receipt time; a hold under `TAP_MAX_S` is a tap ("one"). Anything else: dropped and counted |
| `Ring.State` | s2c, the two fighters and players in a corner | `{ state, matchId, a, b (userIds; 0 = the sparring partner), powerA, powerB, heartsA, heartsB, level?, reason? }` | - |
| `Ring.Exchange` | s2c, fighters | `{ matchId, n, openAt, T, w3, w2, barEnd }`, sent 0.8 s before `openAt` | - |
| `Ring.Result` | s2c, fighters, reliable; a copy to watchers within 150 studs (unreliable) | `{ matchId, n, hussA, hussB, heartsA, heartsB, over?, winner? }` | Sent once, to both in the same step |
| `Events.Announce` (exists) | s2c | New keys `ringChamp`, `ringStreak`, `ringGiantKiller` | Server caps: one ring banner per 60 s |

The client reports nothing else. It never sends a grade, a heart count, a winner, a Power or the other player's id.

### 4.2 State machine (one per ring, on the server)

`idle` → `offer` (one or two corners taken; the READY card; 8 s) → `walkOn` (both ready, or a spar: Power
snapshot, hearts set, both placed and held; 3 s) → `call` (exchange n sent) → `open` (`openAt` to the decision) →
`burst` (0.61 s; hearts applied on the beats) → `call` again, or `over` (winner, rewards, crown, one save write per
player for anything saved; 4 s) → fighters put back on their pads and released → `idle`.

From any state after `walkOn`: a fighter leaves, dies, resets or presses RUN → `over` with that fighter's forfeit.
A server shutdown mid-match: nothing was pending, nothing is lost. Two "none" in a row → forfeit. A failed save
write grants no boost and does not use up the day's count.

While held, a fighter cannot start a boss fight, grab a boss, be offered a prompt or receive a ZONE READY (they
queue, as during a boss fight). The Huss Meter does not count ring releases (bag only, as written).

### 4.3 What is saved, and by which version

| Field | Shape and default | Written by | Rebirth | Needed by |
|---|---|---|---|---|
| `flags` (exists) | new true-only keys `RingSeen`, `RingRookie`, `RingPro`, `RingChamp` | Ring | kept | Step A. **No version change** |
| `ring` | `{ wins = 0, best = 0, day = 0, paid = 0, vs = {} }`: lifetime player wins; best session streak; the UTC day of `paid`; paid matches that day (0..3); up to 8 user ids met that day with their win counts | Ring | kept | Step B (player matches) |

For the roadmap's saved-fields table (section 4): add the `ring` row. `Schema.reconcile` drops keys the schema does
not know and an older server answers "newer", so `ring` must be in a save version that is published **before** the
player-match switch goes on. Cheapest: declare it now as an empty default in v6 if v6 is not live yet; otherwise it
rides the next bump (v7, with M8's keys). It goes in `Schema.PROTECTED`, one owner in `Schema.CLAIMS` (`Ring`), and
in `Config.Rebirth.KEPT`. The data-engineer may reshape it.

Session only (never saved): the match, the corners, the streak in progress, the crown, cooldowns, the timeout
counter, the cheat-watch tally.

### 4.4 Config and switches

`Shared/Config/Ring.lua`: hearts 5, bonus thresholds `{2, 10, 100}`, max exchanges 8, sudden death 3 at 0.7x, the
`T` list, zone 45 / 112 ms, offer 8 s, cooldown 10 s, the daily cap 3, boost seconds 300 / 180, the belt spreads
110 / 70 / 45 ms, banner gap 60 s, `PAID_EFFECTS = false`. Two switches in `Features.lua`: `ring` (the ring and
sparring) and `ringDuels` (player matches, the crown, the daily boost). Test hooks to list in `test-hooks.md`: force
the partner's grades, force `T`, set a second fake fighter's Power.

### 4.5 Analytics (three events, inside the existing budget)

`RingMatch` (value: exchanges; fields: kind spar or duel, `r` band, result, forfeits), `RingStepUp` (did a step-up
turn into a match, a spar, or a walk-off), `RingBelt` (level). They answer: is the ring used, how often do two
players actually meet, does the weaker player win at the rate the tables say.

---

## 5. Size, and where it goes in Update 1

Update 1 goes live in parts behind switches. **The ring is its own event part of Update 1, in two steps**, each
with its own switch and gate. It shares no file with Zone 7 and only `Systems/Punch` (a new context) with the
giant's part, so it can be built beside either once M7 part one's punch code is quiet.

| | Step A: "The ring opens" (`ring`) | Step B: "Step up" (`ringDuels`) |
|---|---|---|
| Players get | The ring beside the lane, the sparring partner, three belts, the whole match as specced | Player against player, the Power hearts, the crown, streaks, banners, the daily Good-fight boost |
| Why split | Works on a one-player server, which is most servers at launch. No second client, so nothing to abuse and no lag question. It is the smallest version that is still fun, and it proves the exchange is fun before two clients depend on it (`vault/patterns/thin-playable-slice-then-watched-playtest.md`, docs) | Needs a two-client run in Studio and a real two-device test after publishing: player matches cannot be fully checked before they are live |
| Roles (suggested model) | tech-lead 0.25 (opus, the contract); scripter 1.5 (opus: `Systems/Ring`, the ring context in Punch, the partner); gui-designer 1 (sonnet: overlay variant, cards); builder 0.5 (sonnet: the swap, pads, sign, checks); animator-vfx 0.5; audio-specialist 0.25; art-director 0.25 (the partner's look, the crown); qa 0.25; orchestrator's looks 0.5 | scripter 1.5 (opus); data-engineer 0.25 (opus, `ring`); gui-designer 0.5; animator-vfx 0.5 (crown, crowd); audio 0.25; qa-exploit-reviewer 0.75 (opus: the security read and a two-client run); performance-optimizer 0.25 |
| Total | About 5 role-days, 2 calendar days | About 4 role-days, 2 calendar days, plus the two-device run after publishing |
| Gate (short) | A spar runs start to finish by test hook at phone size; grades match `Config.Punch.judge`; each belt pays once and never again; nothing saved but the four flags; the hub's checks, z-fight scan and part budget pass; the sight-line look is done; hub triangles measured | Every row of 1.8 and 4.1 has a check; two clients at different simulated ping get the same result in the same step; a forfeit, a leave, a failed save and the daily cap behave as written; the security read finds no CRITICAL or HIGH; a 10,000-match server-side run reproduces the 1.4 tables within 2 points |

**While a switch is off** (`team/CLAUDE.md`, feature flags): with `ring` off on Live the corner pads, the sign
board's score and the sparring partner are absent, every `Ring.*` remote refuses, and the ring is the decoration it
is today (it may already stand at its new site: a moved decoration is not a feature). With `ring` on and
`ringDuels` off, a second player on the other pad gets `busy` and the READY card only ever offers SPAR.

**How it is released** (for the roadmap's section 1a column): step A is an event piece with a card ("THE HUSS
BOXING RING") and a Saturday; step B ships quiet a part later with a line in the update note and a banner in game.

**Recommendation.** Step A belongs with the first event part's follow-up, after M7 part one's gate and beside part
two (Zone 7): different roles are busy (Zone 7 loads the modeler, art-director and tech-lead's tables; the ring
loads one scripter, the gui-designer and half a builder day). Step B goes live one part later, after step A has
been played and the manager has said the exchange is fun. Both stay inside the same ongoing event, which is what
the manager asked for ("in with first major update/event"). If only one step fits Update 1, it is A, and the card
can honestly say "THE HUSS BOXING RING: challengers soon".

**Edits for the producer** (I have not touched either file):

`../m7-plan.md`
1. "The manager's words": add the ring quote from `manager-picks-2026-11-30.md`.
2. "What M7 builds": two new rows. "The Huss Boxing Ring, step A (sparring) | part two | `roadmap/boxing-ring-spec.md` 1, 2, 3, 4" and "The Huss Boxing Ring, step B (player matches) | part three | spec 1.4 to 1.8, 4".
3. Waves: add **RING-A** beside P2-W1 and P2-W2 (roles and days from the table above; the builder's hub swap takes its turn at the Studio lock after the Zone 7 lane-end rebuild, never during it), and **RING-B** as a part three after part two's gate. W0-FLAGS: add the switches `ring` and `ringDuels`.
4. New "Gate, the ring" with the two gate cells above. Part one's and part two's gates do not wait for the ring.
5. "Answers": add the five questions from section 6 with their defaults.
6. Cut order: the ring's step B is cut before any of Zone 7; step A before the Stampede.

`roadmap.md`
1. Section 1: a row "**M7 part three, the Huss Boxing Ring** | same line | Step A sparring and belts; step B player matches, crown, streaks | about 9 role-days in two steps | step A with part two, step B the part after".
2. Section 4: the `ring` row and the four `flags` keys from 4.3.
3. Section 3, M9: beside #11's board, a note "a weekly ring board is an open question (boxing-ring-spec, question 4)"; beside #19, "ring wins can unlock a glove".
4. Section 6: the patterns below.

`../m8-plan.md`, keep-out list: add the ring's footprint and corner pads.

**Patterns applied** (for `team/decisions.md`; the producer logs them, I did not edit it):

| Pattern file | Evidence | Where |
|---|---|---|
| `interact-with-other-players-progress.md` | multi-source | Opt-in, low stakes, nothing taken |
| `better-with-friends-first-version.md` | docs | A shared thing to watch; test alone and in a group |
| `practice-matches-dont-count-toward-saved-stats.md` | **unverified** | The sparring partner pays once and counts for nothing else |
| `sources-sinks-and-expected-value.md` | docs | The boost's daily cap on the economy sheet |
| `earn-the-return-without-manufactured-loss.md` | multi-source (a caution) | No saved streak to lose, no pay-to-undo |
| `thin-playable-slice-then-watched-playtest.md` | docs | Step A before step B |
| `design-a-moment-worth-filming.md` | docs | The giant-killer result |
| `add-depth-behind-gates-protect-the-first-session.md` | multi-source | Tutorial done before the pads work |

Nothing in the vault is about duels between players in a simulator, heart head starts or shared-bell exchanges:
the core rules here are my own, **unverified**, and only play settles them.

---

## 6. Questions only the manager can answer

| # | Question | Default the build uses |
|---|---|---|
| 1 | Do paid pets work in the ring (Heart Hedgehog's +2 hearts, the Focus pet's wider zone)? The fairness line allows it; I recommend no (1.5) | **No.** Power counts, purchases do not. One switch turns it on |
| 2 | "In the middle": beside the lane at mid-yard, swapping places with the pond (option B)? The exact middle is the lane itself | **Option B.** Option A if the sight-line look fails |
| 3 | Is the sparring partner Champ Roo, and is the crown's name "RING CHAMP"? | **Yes to both**, the art-director's check permitting |
| 4 | A weekly ring board later (M9)? A cheater can win every match, so I would rank it by something else or not build it | **Not built.** The per-server crown only |
| 5 | Is 2x Power for the day's first three matches the right prize, or should the ring pay nothing but the crown and belts? | **The boost as specced**: 5 minutes a win, 3 a loss, 3 matches a day |

## 7. Assumptions, and what only play can settle

- The skill spreads (110, 70, 40 ms) are a model. The 10,000-match run checks the arithmetic; only real players
  show whether a "typical" child is at 70 ms on a phone.
- Whether the exchange is fun with no reward at all. Step A is built to answer that.
- Whether +1 / +2 / +3 hearts feels like "Power counts" to the stronger player and "I still have a chance" to the
  weaker one. Both halves matter.
- How often two players are on a pad at the same time at launch-week server sizes. If almost never, the sparring
  belts carry the feature until servers fill.

**Playtest questions for the manager (step A, by test hook; step B with a second account):**
1. With no reward, did you want a second spar straight after the first?
2. Did you understand why you lost a heart without reading anything?
3. Was the moving yellow zone a fair read or a nuisance?
4. As the stronger player with +2 hearts, did the match still feel like a fight? As the weaker one, did you feel you could win?
5. Watching from the lawn, could you tell who was winning?
