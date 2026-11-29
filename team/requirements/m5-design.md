# M5 design: fights that fight back, longer zones, the punching-bag boss, rewards, alerts, tutorial, funnels

Game-designer, 2026-11-28 (opus). Spec: the manager's G1 to G16 and P1 to P6 (`decisions.md`, "The manager's feedback
after the M4 review and playtest", and the orchestrator's reading under it), their screenshots
`verification/m5-manager-playtest/zone1.webp` and `rebirth-screen.png`. They said "wherever you see fit" and "build it
out"; they judge the result. Where this file changes an earlier team number it says so. Their own rules are kept as
written: **tap one huss, near two, perfect three; fights harder with more boss Power; rebirth a little easier.**

Arithmetic: `python tools/m5_design_numbers.py [seeds]` (zone walk times, fight lengths per band, reward values against
income, and the M3 economy model re-run with the M5 zones). Every table below comes from it.
Docs read today: `vault/roblox-docs/social-rewards-policy.md` (new, 2026-11-28), `analytics-funnels-and-events.md`
(re-check note 2026-11-28), `group-join-prompt-and-rewards.md`, `social-invites-and-friend-joins.md`.

Section owners (suggested; the producer splits): 1 scripter (opus: server judging) + gui-designer + animator-vfx +
audio-specialist; 2 builder + scripter (Roam); 3 modeler-3d + animator-vfx + scripter; 4 and 5 scripter (opus) +
data-engineer + gui-designer; 6, 7, 10, 11 gui-designer + scripter; 8 scripter + gui-designer; 9 scripter.

---

## 1. Fights that fight back (P3)

### 1.1 Why it reads as "it doesn't fight back" today
Read in `Systems/Fight.lua`, `Systems/Punch.lua` (the fight slot rule), `Config/Fight.lua`, `Controllers/Fight.lua`:
- **The boss only strikes as a penalty, and almost never.** It plays `attack` only when the player loses a heart, and a
  heart goes only for (a) a slot with no press for `barEnd + 0.5 s` (about 1.9 s of doing nothing at Speed 1), or (b) a
  one-huss release from the Hard band up (`ONE_HUSS_HEART_FROM = "hard"`). In the Easy and Fair bands, where most fights
  are (green numbers), a player who keeps pressing **never sees the boss attack at all**.
- **Fights are over before it could.** Health is 10 x boss Power; a perfect release deals 8 x Power. A green fight is 1
  or 2 releases, 2 to 4 seconds (table 1.6, "today").
- **No telegraph, nothing to answer.** The brief said so on purpose ("No telegraph, no slam ... the boss strikes only as
  the result of a Miss"). Between releases the boss plays `guard` (a bounce), which looks like waiting. There is no
  moment where the boss is the one acting and the player has to do something about it.
- The manager plays with 2x Power (owned passes), so every boss they meet is one band easier: even fewer attacks.

### 1.2 The recommended mechanic: wind-ups you counter by letting go
**One rule for the player: when the boss winds up (red), let go before it hits.** The answer is the release the manager
designed, nothing new to learn: a tap or a held release inside the red wind-up **counters** (the boss is interrupted and
your release hits 1.5x as hard); still holding, or nothing released, when it strikes = **hit** (a heart).
- **Attack slots.** A fight is slots, as today (a slot opens at fight start and at each busy end). The **first slot is
  always an attack**: the boss opens the fight by swinging, so every fight shows the boss fighting, even a one-hit Easy
  fight. After each attack come `GAP[band]` free slots (table 1.3), then the next attack.
- **Timing of an attack slot.** Wind-up starts at slot open + `LEAD_S` (0.35 s; on the fight's first slot
  `OPEN_LEAD_S` 1.0 s, while the camera settles). The strike lands `WINDUP_S[band]` after the wind-up starts.
- **Counter.** An accepted release (any grade: tap, one, two, three) whose judged release time `tr` lies in
  `[windupAt - EARLY_GRACE_S, strikeAt + LATE_GRACE_S]` counters: damage of that release x `COUNTER_MULT` (1.5),
  `COUNTER!` on screen, the boss staggers, no heart lost. `tr` = the client's stamp when the server believes it (the
  existing `HOLD_SLACK_S` rule), else receipt time.
- **Hit.** No counter by `strikeAt + LATE_GRACE_S` = the strike lands: one heart (why `hit`), the avatar flinches; if a
  hold is open it is **cancelled** (no punch; Result `cancelled`, reason `hit`), busy `HIT_BUSY_S` (0.45 s), then the
  next slot (counted toward the gap). The server resolves at `strikeAt + RESOLVE_S` (0.30 s) so a counter in flight
  arrives first; a release stamped inside the window but received after `RESOLVE_S` is late: the hit stands.
- **A release before the wind-up starts** (earlier than `windupAt - EARLY_GRACE_S`, e.g. a quick tap at slot open) is a
  normal release; the attack moves to the next slot (a new wind-up is sent). The boss always gets its swing.
- **Doing nothing.** The old stall rule changes: a free slot with no press by slot open + `barEnd` + `STALL_SLACK_S`
  becomes an attack at once (wind-up starts then). Idling is answered with a telegraphed attack you can still counter
  with a tap, never with an unseen heart loss.
- **The choice it creates.** On an attack slot the player can hold for a perfect only if the hold target `T` fits
  before the strike. At low Speed in a hard fight it doesn't: let go early (one or two hussies, countered) or hold for
  three and get hit. **Punch Speed upgrades are what turn counters into perfect counters** (table 1.4), so the upgrade
  the manager already sells ("huss build-up") gains a fight reason.
- **Retired:** the one-huss heart (`ONE_HUSS_HEART_FROM`, Q1's provisional rule; a tap never costs a heart now, it only
  deals 1) and the silent stall heart. Hearts are lost only to strikes the player could see coming.

### 1.3 Numbers per difficulty band (`Config.Fight.ATTACK`)
| Band (r = boss Power / your Power) | `WINDUP_S` | `GAP` (free slots after an attack) | Perfect/near windows (unchanged `zoneMult`) |
|---|---|---|---|
| easy (up to 0.5) | 1.40 | 2 | 1.15 |
| fair (to 1.0) | 1.20 | 1 | 1.00 |
| hard (to 1.5) | 1.00 | 1 | 0.75 |
| veryHard (to 2.0) | 0.85 | 1 | 0.60 |
| brutal (to 3.0) | 0.70 | 1 | 0.48 |
| impossible (over 3.0) | 0.60 | 1 | 0.40 |

Other keys: `LEAD_S` 0.35, `OPEN_LEAD_S` 1.0, `EARLY_GRACE_S` 0.05, `LATE_GRACE_S` 0.10, `RESOLVE_S` 0.30,
`COUNTER_MULT` 1.5, `HIT_BUSY_S` 0.45, `WINDUP_REBIRTH` 0.02 (wind-up x (1 + 0.02 x min(rebirths, 10)): +20% at 10
rebirths), `TUTORIAL_WINDUP_S` 2.0 (section 8 step T6 only). Hearts unchanged: 3 + hearts track + 2 with `pet_guard`, at
most 8; a strike costs one.

**The manager's rules, checked:** tap one, near two, perfect three (unchanged, and a counter multiplies whatever grade
was released); harder with more boss Power (the band sets shorter wind-ups and narrower zones); rebirth a little easier
(wider zones as today plus +2% wind-up a rebirth).

### 1.4 How Power, upgrades and rebirths change it
| Thing | Effect on fights |
|---|---|
| Power | sets r, so the band: wind-up length and zone width |
| Punch Speed | shorter hold target T. A perfect counter needs T <= wind-up + 0.35 lead - 0.30 reaction - 0.05 margin (= the wind-up): Easy and Fair from Speed 1, Hard from Speed 2, Very hard from Speed 4, Brutal from Speed 7, Near impossible from Speed 8 (with 10 rebirths: 1, 1, 1, 2, 5, 6) |
| Focus track, `pet_focus` | wider perfect and near zones: easier two-huss counters |
| Hearts track, `pet_guard` | more strikes survived |
| `pet_brawler` | 1.5x damage, multiplies with the counter's 1.5x |
| Rebirths | zones (today) and wind-ups +2% each, cap 10 |
| Auto Punch, Perfect Auto Punch | **unchanged: bag only, never in fights** (the manager's answer "only works at the bag") |

### 1.5 Fair on touch at 15 fps and with lag
- The shortest wind-up is 0.60 s (9 frames at 15 fps); the window is the whole wind-up + 0.10 s late grace.
- The server sends the attack the moment the slot opens (`Fight.Attack` below) with `windupAt` and `strikeAt` in server
  time, 0.35 s ahead of the wind-up, so the client starts the telegraph on time whatever its latency (up to 350 ms).
- The counter is judged on the release's time stamp, not on a frame, and a release's touch end already counts the
  instant the finger lifts (`touch-holds-end-on-the-touch-and-claim-it.md`, own-dev).
- The telegraph is colour, shape and sound together, so a dropped frame or a muted phone still reads.

### 1.6 Fight lengths (seconds / releases / attacks; skilled = perfect when it fits; middling = two on free slots, a tap on every attack; today = no attacks)
At Power 25, Speed 1 (zone 1, a new player). From the tool, section 1.
| r | band | skilled M5 | middling M5 | skilled today | middling today |
|---|---|---|---|---|---|
| 0.4 | easy | 2.2 s, 1 rel, 1 att | 3.5 s, 2 rel, 1 att | 2.2 s | 2.2 s |
| 1.0 | fair | 2.2 s, 1, 1 | 6.7 s, 4, 2 | 4.2 s | 6.2 s |
| 1.4 | hard | 4.2 s, 2, 1 | 9.9 s, 6, 3 | 4.2 s | 8.1 s |
| 1.9 | veryHard | 7.3 s, 4, 2 | 13.1 s, 8, 4 | 6.2 s | 10.1 s |
| 2.8 | brutal | 9.9 s, 6, 3 | 17.3 s, 11, 6 | 8.1 s | 14.0 s |
| 4.0 | impossible | 16.2 s, 10, 5 | 23.6 s, 15, 8 | 10.1 s | 19.9 s |
Every fight now has at least one boss attack; green fights stay short (a skilled perfect counter on the opening swing
wins any fight up to r 1.2: the "boss swings, you counter, it drops" moment). The longest middling fight (23.6 s) stays
inside the roamer's `FIGHT_EXTEND_MAX_S` (30 s). At Speed 7 or 10 the same fights are 20 to 40% shorter.

### 1.7 What the client shows (gui-designer, animator-vfx, audio-specialist)
| Moment | Boss | Huss button and bar | Screen and sound |
|---|---|---|---|
| Wind-up (windupAt to strikeAt) | new move `windup`: its signature wind-up held and shaking (the existing `attack` first half stretched to `WINDUP_S`), body tinted toward red; a voxel red **"!" block** (2.5 studs, a part, so it shrinks with distance) over its head; its ground ring turns red and pulses | rim turns red; a **red ring closes onto the button and meets it at the strike** (the old timing ring, reused as the boss's clock); on the hold bar a **red strike line** at the fill the bar will have at `strikeAt` if held from now: above the yellow band = you can perfect-counter, below = let go early | rising wind-up sound per body type (`boss_windup`), the hearts plate pulses once |
| Counter | `staggered`: the hitBig reaction + a full step back + fists drop for 0.4 s | "COUNTER!" pop in flash yellow, 1.3x the PERFECT pop size, then the grade word | counter sting, the Feel layer's hit stop (60 ms) and light shake (off with Reduced motion / Screen shake settings) |
| Hit | the strike (the attack's second half, 0.15 s) | bar empties with a crack if a hold was open | heart breaks, avatar flinch, a red edge flash 0.25 s, the body type's attack sound |
| Last heart | `lastHeart` as today | | as today |
Other players see wind-ups, counters and hits through the existing watcher rule (at most one reaction per 0.3 s per boss).

**Remote** (`Shared/Net.lua`, s2c, owner only): `Fight.Attack { fightId, seq, state = "windup" | "countered" |
"hit" | "moved", windupAt, strikeAt }` (server times; `moved` = carried to the next slot). `Fight.Heart.why` gains `hit`;
`stall` and `one` retire. Test hooks (`test-hooks.md`): `HFB_FightAttack` (off = no attacks, for old checks),
`HFB_FightWindup` (seconds override). Checks: counter inside the window, late by 0.11 s = hit, a release stamped in time
but received after `RESOLVE_S` = hit, hold cancelled on hit, first slot always an attack, gap per band, stall -> attack,
counter damage x1.5 x brawler, wind-up x rebirth factor.

### 1.8 Fallback: let go to dodge
If the counter judging can't be made reliable, same telegraph and timings, simpler rule: at `strikeAt` the server looks
at the hold: **holding = hit; not holding = dodged** ("DODGE!", no damage bonus, no carry-over). No release judging, no
counter multiplier. Weaker: an idle player is never hit and the player never acts *against* the boss. Switch:
`Config.Fight.ATTACK.MODE = "counter" | "dodge"`.

---

## 2. Zones: longer, a little wider, fewer bosses (G7)

### 2.1 Dimension table (builder; every number goes into `Config.Zones.REGION` / `ROAM.FALLBACK_AREA`, never into the build script)
Lane axis = world +Z, lane centre X 206 (unchanged). `along` = studs past the zone's gate, `across` = from the centre line.
| Value | Today | M5 |
|---|---|---|
| Zone length, gate to gate (`GATE_STEP` = `ROOM_END`) | 120 | **200** |
| Throat (hazard track, `THROAT_LEN` = `ROOM_START`) | 30 | 30 (hazards and their timings unchanged) |
| Room (`along`) | 30 to 120 (90 long) | **30 to 200 (170 long)** |
| Room width wall to wall (`ROOM_WIDTH`) | 76 | **92** (+8 each side) |
| Lane (floor stripe) | 36 wide | 36 wide |
| Shoulder (props band) | 4 | 4 |
| Roam area `along` (`ROAM_ALONG_MIN` .. `MAX`) | 34 to 114 | **34 to 196** |
| Roam half width (`ROAM_HALF_WIDTH`) | 34 | **42** |
| Gate Z of zone n (`GATE_FIRST` + `GATE_STEP` x (n-1)) | 236, 356, 476, 596, 716, 836 | **236, 436, 636, 836, 1036, 1236** |
| Lane end wall | Z 956 | **Z 1436** |
| Gate opening (`VIEW.GATE_HALF`) | 18 | 18 |
| Wall height, bays (16 deep) | 32 | 32, bays kept; props re-laid along the longer walls (keep the blocked share under 15%) |
| Room floor area | 6,840 studs² | 15,640 (x2.29) |
The hub and the hub-to-gate track are unchanged. G5: the gate sign boards come off (openings and walls stay).
**Part budget:** zone floors grow 2.3x. The builder reports the world part count after the rebuild; if it passes 6,000
(the team's own number), raise the zone `FLOOR_CELL` from 16 to 24 first. Streaming: the lane is 480 studs longer;
`instance-streaming.md` applies (atomic regions as today).

### 2.2 Walk times (tool section 2; hub = mean of the plots, 140 studs to gate 1; target = middle of the room)
| Speed | Across one zone today -> M5 | Hub to zone 1 room | to zone 3 | to zone 6 |
|---|---|---|---|---|
| walk 24 (new player) | 5.0 -> **8.3 s** | 8.9 -> 10.6 s | 18.9 -> 27.3 s | 33.9 -> 52.3 s |
| walk 36 (Run track max) | 3.3 -> **5.6 s** | 6.0 -> 7.1 s | 12.6 -> 18.2 s | 22.6 -> 34.8 s |
| 45 (track max + zoom pet) | 2.7 -> 4.4 s | 4.8 -> 5.7 s | 10.1 -> 14.5 s | 18.1 -> 27.9 s |
| carry 18 (new player, back home) | | 11.9 -> 14.1 s | 25.2 -> 36.4 s | 45.2 -> 69.7 s |
| carry 36 (both tracks max) | | 6.0 -> 7.1 s | 12.6 -> 18.2 s | 22.6 -> 34.8 s |
A new player's zone 1 round trip: 27 to 31 s today -> 31 to 35 s.

### 2.3 How many bosses, and respawn (`Config.Zones.ROAM`)
| | Today | M5 |
|---|---|---|
| Live per zone | anchor + 4 rolling = 5 | **zone 1: 2 anchors (the punching-bag boss, section 3, and Chomp Frog) + 2 rolling = 4; zones 2 to 6: anchor + 2 rolling = 3** |
| `ROLLING` / `LIFE_S` / `STAGGER_S` | 4 / 60 / 15 | **2 / 60 / 30** (a new roll every 30 s per zone if nobody captures) |
| `MIN_LIVE` | 4 | 3 (zone 1: 4) |
| `TARGET_SPACING` | 10 | 20 (more room) |
Density: 0.92 bosses per 1,000 studs² of roam area today -> 0.22 (zone 1: 0.29). "Just a few" reads as a few.

**"If captured it respawns" (TEAM CALL M5-GD-3):**
- **Rolling roamer, per server:** the first win on it **captures** it: it leaves for everyone (the 0.5 s cube burst)
  once every fight running on it has ended (a fight in progress always finishes and can still win its own copy), and a
  new roll appears `RESPAWN_S` = **6 s** later at a random point of the area at least `SPAWN_AWAY` (20) studs from every
  player, with its own fresh 60 s life. The faded "beaten by you" copy goes (nothing to fade).
- **Anchors, per player:** after you beat an anchor it disappears **for you** (your client plays the leave burst) and
  comes back for you `ANCHOR_BACK_S` = 10 s later with the spawn burst. Other players keep seeing and fighting it.
- **Roll odds unchanged** (brief table + `ZONE_MIX`); with fewer rolls a player sees fewer per minute: idle, 2 rolls a
  minute per zone (was 4), plus one more for every capture. Chance of at least one Legendary or Mythic roll in zone 1
  over 10 idle minutes: about 33% (was about 55%); an active player capturing every trip adds about 13 rolls per 10
  minutes (about 49%).
- **Rare Rush** (events): the rushed zone runs `RUSH_ROLLING` = **4** rolling roamers for its 3 minutes (two extra
  spawn at the start with the rush burst; at the end the extras finish their life and are not replaced), with today's
  odds boosts. A rush now also *looks* busier.
- **Titan:** one extra roamer in its zone, spawning in the room's far half (`along` 110 to 190) at least 30 studs from
  every player, so it is a destination down the longer room. Unchanged otherwise.
- Walk speeds and pauses per tier unchanged here (M4-Q1 proposed 4 studs/s for tiers 1 and 2; that tune stays its own).

### 2.4 What it does to the economy (tool section 6: the M3 model re-run, 20 seeds, medians)
| | M3 today | M5 (200-stud zones, 2 rolling, +1 s a fight) | brief target |
|---|---|---|---|
| Income at minute 10 / 30 / 60 | $348 / $26.2K / $890K a second | $184 / $8.8K / $247K | |
| First boss placed | 0.6 min | 0.7 min | 0:52 |
| Zone 2 / 3 / 4 / 5 / 6 boss placed | 3.8 / 11.2 / 22.7 / 38.0 / 59.0 min | 3.3 / 13.1 / 26.0 / 43.4 / 68.0 min | 4:40 / 11 / 30 / 60 / 120 min |
Zones 4 to 6 move toward the brief's targets (they were 10 to 50% early); zone 3 comes 2 minutes later than the brief.
Income runs lower mid-game, so the upgrade sinks last longer. **Lever** if the playtest finds it slow or empty:
`ROLLING` 3 (4 live) gives about $14K/s at minute 30 and zone 3 at 11.5 min (sensitivity run in the tool's history).

---

## 3. The punching-bag boss (G8)
- **A new, 37th creature, `z1_t0`**, rarity **Starter** (a new rarity key `starter`, grey chip, below Common). Not rolled,
  not in any odds table, the spin or the zone pop-up odds; it exists only as zone 1's second anchor. (Ids: `parseCreature`
  accepts tier 0 for zone 1 only; `Ids.TIERS` for rolls stays 1..6. The scripter may pick another id shape if the
  checks prefer; the numbers below don't change.)
- **Numbers:** Power **10** (health 100), income **$0.50/s** at level 1 (boss upgrades by the usual rule: first upgrade
  `COST(0.5, 1)` = **$15**), home zone 1 (a win adds zone 1 to zonesBeaten). Half a Chomp Frog's income, so the Frog (25
  Power, $1/s) stays the better boss and the bag boss is never the one to farm.
- **Where:** zone 1, roaming a 30-stud leash around `along` 50, `across` -14 (left of the lane, first thing past the
  log), walk speed 3 (heavy). Always there for every player (an anchor), back 10 s after you beat it.
- **The new player's first fight** (section 8, T5 to T7): the first Power goal becomes **10** (was 25:
  `ReachedFirstBossPower` reads the bag boss's Power), so the first fight comes after about two good releases.
- **Body:** body type 5, the swayer (rears from its base, `Moves/swayer.lua`): a red heavy bag in the stud look, a
  stitched seam for a mouth, angry block eyes, two stubby boxing gloves; `Sig` = the chain and hook above it. Height a
  tier 1 boss's. Modeler-3d builds it with the voxel builder (the same construction rule as the 36; nothing like a known
  character). Names live in the skin (proposed display name **"Bag Brute"**, Q-M5-7).
- **Signature move "Swing Slam":** wind-up = it swings back on its chain 25 degrees and shudders (the chain rattles);
  strike = it swings through into the player. Idle: a slow pendulum sway of 6 degrees, like a bag that was just hit. Hit
  reactions: a dent (squash 0.85 wide) and a swing back. Defeat: the chain snaps, the bag thuds down and flops.
- Sound: thump on hit (reuse the bag's hit family), chain rattle on the wind-up, a heavy thud on defeat
  (audio-specialist; uploads under the existing "YES to everything").
- Portrait and icon: the same route as the pets (render, upload under the group, `Icons.lua`).

---

## 4. Daily rewards (G10)

### 4.1 The track (7 days, then it starts again; values from current income, so day 7 matters at any stage)
"Income" = the cash packs' measure: current total boss income a second (placed bosses, levels, rebirth, Cash Boost,
2x Cash pet), `Shop.PACKS` rule.
| Day | Reward | Value |
|---|---|---|
| 1 | Cash | 5 min of income, at least $100 |
| 2 | Cash | 10 min, at least $250 |
| 3 | **2x Power** boost (bag hussies) | 15 minutes |
| 4 | Cash | 20 min, at least $750 |
| 5 | **2x Cash** boost (online boss income) | 15 minutes |
| 6 | Cash | 30 min, at least $2,000 |
| 7 | **An Epic boss** (tier 4) of your highest zone beaten (zone 1 if none), level 1, to your delivery crate **+ cash** | 30 min, at least $5,000 |
Values by stage (tool section 3): new player $100 ... $5K (a week = $8.1K: Speed 2 is $100, Strength 2 $150, Strength 5
$1.8K); minute 10 of a run $104K ... $626K; minute 60 $280M ... $1.68B. A week's cash is 95 minutes of income, under a
Medium pack (60 min) plus a Small (15 min) and well under 2 hours of offline earnings a day, so it rewards showing up
without replacing play or the shop. The day 7 boss: $8/s for a zone 1 player, $224K/s for zone 6.
- **Boosts** are a new timed provider in `Systems/Boosts`: `power` x2 and `income` x2, an expiry in server time
  (`os.time`) saved on the profile, so they survive a rejoin and run in real time. The same boost twice adds its time
  (cap 2 hours); different boosts and pets multiply (2x Power boost x 2x Power pet = 4x). Offline earnings ignore timed
  boosts. HUD: a small boost chip with the minutes left under Power or cash.
- The day 7 boss is earned, not bought: no BOUGHT mark, resets at rebirth like any won boss.
- No spin tickets in the daily track (a free ticket would make a "bought" boss through the paid spin route and
  undercut the spin products).

### 4.2 Rules
- **Day boundary: UTC midnight** (`math.floor(os.time() / 86400)`, server clock). One claim per UTC day. The screen
  shows a countdown to the next UTC midnight in the player's local time ("Next reward in 5h 12m").
- **Missed days don't reset** (TEAM CALL M5-GD-5; `earn-the-return-without-manufactured-loss.md`, multi-source, and
  `quests-and-dailies-as-a-steady-drip.md`, docs): the track pauses and the next claim is the next day on it. After day
  7 the next claim is day 1 of the next week. (Q-M5-3 offers a streak reset instead.)
- **Saved** (data-engineer, migration step): `daily = { lastDay = 0, nextIndex = 1, weeks = 0 }` (UTC day number of the
  last claim, 1..7, completed weeks), and `boosts = { [key] = expiry }`. Kept through rebirth.
- **Shown = granted** (`shown-equals-granted-pure-function-and-key.md`, own-dev): the server sends a quote when the
  screen opens (the amounts on each card), a claim within `QUOTE_S` (300 s) grants the quoted amount, else re-quotes.
  The claim and the `daily` update are one save write.
- **Claim UI** (gui-designer, from the kit): a **Rewards** screen (one HUD tile, gift icon; section 6) with the 7-day
  strip on top: claimed days ticked and dimmed, today's card raised with a CLAIM button, future cards showing their
  reward at today's values, day 7 larger with the boss portrait. Below it the group and invite cards (section 5).
  Opens by itself **once a UTC day**, 5 s after the player is on their plot and the prompt guard is clear (no fight,
  carry or other prompt), and never before the tutorial ends (the tutorial's last step opens it with day 1 ready).
  Claim: the reward flies to cash or the crate, the card stamps CLAIMED, a sting.
- Studio: hooks `HFB_DailyDay` (pretend today's UTC day number) and `HFB_DailyReset`.

---

## 5. Group join reward (G11) and invite-a-friend reward (G12)

### 5.1 What the official docs allow (`vault/roblox-docs/social-rewards-policy.md`, 2026-11-28)
- **Group join reward: no official page allows or forbids it.** It is common practice, not confirmed. We build it the
  careful way (Roblox's own prompt, one reward, no pressure) and say so to the manager.
- **Invite reward: the docs describe it and advise it** (referral system page): reward inviter and invitee, a reward
  banner in Creator Hub that "must accurately describe" what the game does, one published at a time, the experience live
  at least one day, one reward per invitee, a cooldown per inviter.
- **There is no `GetPlayersByInviteAsync`** (SocialService has no invite-attribution method; the prompt-closed event's
  recipient list is always empty). Attribution = `Player:GetJoinData().ReferredByPlayerId` on the server.
- Liking or favouriting the game for a reward (seen in one scouted game): not designed, policy unverified.

### 5.2 Group reward
- **Reward, once per account:** cash 15 min of income (at least $1,000) + 2x Power for 30 minutes. A new player gets
  $1,000 (more than Strength 2 and Speed 2 together); at minute 30 of a run about $22M.
- **Flow:** the Rewards screen's group card: emblem (`GetGroupInfoAsync(432262304).EmblemUrl`), "Join the Huss for
  Bosses group: +cash and 2x Power for 30 min", JOIN button -> client `GroupService:PromptJoinAsync(432262304)` (pcall).
  `Joined` or `AlreadyMember` -> the client sends `Rewards.GroupClaim {}` -> the server: once-flag `groupRewarded` not set
  -> `player:IsInGroupAsync(432262304)` (pcall) -> true: grant and set the flag **in the same save write**; false: "Roblox
  is still updating. Try again in a minute." with a TRY AGAIN button (server rate 1 claim per 10 s per player).
  `JoinRequestPending`: "Your request is waiting for approval." `None`: nothing happens.
- **Never asked early:** the server calls `IsInGroupAsync` only at a claim (its cache may keep an early "no"). A player
  who is already a member just presses CLAIM.
- **Abuse:** leave and rejoin the group: the flag stops a second reward. A new account claims once (a starter-sized
  reward; acceptable). Leaving the group later keeps the reward (one-time, nothing to take back).
- **Studio:** `IsInGroupAsync` makes a web call; the answer for the Studio account may differ: hook `HFB_GroupMember`
  (true/false) overrides it in Studio only. A failed call = "try again", never a grant.

### 5.3 Invite-a-friend reward
- **Invitee (the friend who joins):** on their **first ever join**, with `ReferredByPlayerId` non-zero and not their own
  id: a welcome gift of **$500 + 2x Power for 15 minutes**, given at the end of the tutorial (or at once if they skip).
- **Inviter:** for each **qualifying** invitee: **10 min of income (at least $1,000) + 2x Cash for 15 minutes**.
  Qualifying = a brand-new player to this game whose first session reaches `FirstBossPlaced` (so an account made just to
  be invited has to play a minute or two). **One credit per invitee for life**; at most **5 credited invitees per inviter
  per UTC day**, and 60 s between two credits (the docs' cooldown; extra credits wait in the inbox for the next day).
- **Delivery:** the invitee's server reads `GetJoinData()` at join, retrying up to 10 times 1 s apart for the referrer
  id. On `FirstBossPlaced` it writes the credit: inviter in the same server -> granted at once with a toast "Your friend
  {name} joined! +{cash}"; otherwise one `UpdateAsync` on a small `Referrals_<Env>` store keyed by the inviter's user id
  (a list of `{ invitee, at }`, deduped by invitee, at most 50 pending). The inviter's server reads and clears it at join
  and every 120 s while they are online, applying the daily cap. The invitee's profile saves `referralDone = true` so a
  second server never credits twice.
- **Invite button:** the Rewards screen's invite card, "Invite friends: +cash and 2x Cash for each friend who joins and
  places a boss". `SocialService:CanSendGameInviteAsync(player)` (pcall) -> true: `PromptGameInvite(player, options)`
  with `PromptMessage` "Come punch bosses with me!"; false: "Invites aren't available on this account" (no button);
  error: TRY AGAIN. After the prompt closes: neutral "Invites go out as notifications", never "sent" or "declined". The
  card counts "Friends who joined: {n} (today {m}/5)".
- **Reward banner** (Creator Hub, Engagement > Referral Rewards): text written from the rules above; it can go up only
  once the game has been live a day, and it is a dashboard change the pack did not approve: **the manager's**
  (`manager-todo.md`).
- **Studio:** join data is empty; hook `HFB_ReferredBy` (a user id) pretends a referral; `Referrals_Studio` store.
  Published-only checks (the two-device list): a real invite from a phone, the friend's first join, the credit in
  another server and offline.

---

## 6. Alerts: the "!" on HUD slots (G9)
One badge style from the kit: a red circle with a white "!", top-right corner of the tile, a bounce when it appears and a
slow pulse (1.2 s) after; with Reduced motion, still. The HUD tiles after P5 and G10 to G12: **Shop, Upgrades, Pets,
Rebirth, Rewards, Settings** (the Bag tile goes, section 10). Conditions are computed from saved state, so a badge
survives a rejoin (`menu-tile-badges-new-and-coming-soon.md`, unverified; the rule against an always-lit badge is its
own warning).
| Slot | Shows "!" when | Clears when |
|---|---|---|
| Shop | the player has an unused spin ticket, or an item went on sale since they last opened the shop (a pet that was COMING SOON) | tickets used; opened (new items) |
| Upgrades | an upgrade (any of the nine tracks, section 10) is affordable that was **not** affordable when the screen was last closed | the screen is opened; comes back only when a new track or level becomes affordable |
| Pets | the player owns a pet they haven't seen in the Pets screen (just bought), or owns more pets than follow and has never chosen (section 11) | the Pets screen is opened |
| Rebirth | Power has reached the rebirth requirement | the player rebirths (stays lit while eligible; stops pulsing after the first open) |
| Rewards | today's daily reward is unclaimed; the group reward is unclaimed and the screen was never opened | claimed; opened (group) |
| Settings | never | |
During the tutorial no badge shows (the tutorial points at things itself). The boss panel's own UPGRADE button keeps its
green state; the "!" is only on HUD tiles. This replaces the green dot and the red "!" now on Upgrades (M4-Q1 item 17):
the manager asked for an exclamation mark.

---

## 7. Zone entry pop-up (G5)
- **Trigger:** the player's root crosses gate n's line (Z = gate Z) moving away from the hub (+Z), not carrying, not in a
  fight. Once per zone per 20 s (no flicker at the gate). Never on the way out. Gate sign boards are removed.
- **First time in this zone** (saved `zonesSeen`, kept through rebirth): a card at top centre, 4.0 s (tap closes it after
  0.8 s): "NEW ZONE!" ribbon, "ZONE 3" small, the zone name large, "Bosses from 2,500 Power" with **your Power** in the
  difficulty colour of the zone's Common for you, the hazard ("Watch out: {hazard name}" with its icon), and the **rarity
  odds**: six chips in the tier colours with the zone's `ROLL_ODDS` percent, and "Visitors from other zones: {100 - home
  share}%". The zone-arrival sting.
- **Repeat visits:** a compact banner, 2.0 s: zone name, "Bosses from {Power}", your Power coloured. No odds.
- **Rare Rush active in this zone:** a RARE RUSH chip, and the odds row shows the rush odds (shown odds are always the
  live ones). A Titan in the zone: a TITAN chip.
- **Where:** the event banner's slot (top centre, never over the fight plate); a zone card goes first and the event
  banner queue waits for it.
- The punching-bag boss (Starter) is not listed in the odds (never rolled).

---

## 8. Tutorial (G15): the whole loop on first join
Replaces the arrow-only funnel (`Controllers/Arrow.lua` steps become the tutorial's world steps; the voxel arrow of G1
and the beacon column stay). **Two kinds of step:** *screen steps* darken the screen to 60% with a soft-edged hole around
the target (a HUD element or a 3D point projected to the screen) and a large bouncing arrow at the hole; *world steps*
don't darken (the player is walking): a 25% vignette, the voxel arrow and its beacon over the target. Both show **one
line of text** in one fixed strip at top centre (`one-instruction-at-a-time-in-a-fixed-strip.md`, unverified; Throw Food
For Animals and Steal An Egg both use step text plus arrows, scout notes 2026-11-26, unverified). The overlay never
blocks input: the player can always move and press.

| # | Step | Kind and target | Line | Done when | Funnel step |
|---|---|---|---|---|---|
| T1 | Walk to the bag | screen; the bag pad | "Walk to your punching bag" | on own bag pad | 2 OnBagPad |
| T2 | First huss | screen; the Huss button | "Tap HUSS!" | any accepted release on the bag | 3 FirstHuss |
| T3 | Hold and let go | screen; the button and hold bar | "Hold... let go on the YELLOW!" | a two or three release; a ghost fill rises to the yellow band and flashes on entry and after every 3 one-huss releases; after 8 releases it completes anyway ("Nice! Keep practising") | 4 FirstGoodRelease |
| T4 | Power goal | world (no target); a Power goal chip "Power 3 / 10" with a bar | "Get 10 Power" | Power >= 10 (the bag boss) | 5 ReachedFirstBossPower |
| T5 | Go to the boss | world; arrow and beacon over the punching-bag boss | "Go beat the Punching Bag!" (skin name) | `Fight.Start` on any boss; the zone 1 first-time pop-up shows at the gate | 6 EnteredZone1, 7 FirstFightStarted |
| T6 | Counter | screen (40%: the boss and the button stay lit) when the first wind-up starts; wind-up `TUTORIAL_WINDUP_S` 2.0 s | "It's attacking! LET GO to counter!" in red | first counter; if hit: "Let go while it's red!" on the next wind-up; done at the fight's end either way | 8 FirstCounter |
| T7 | Win | | (no line; the defeat plays) | the boss is beaten. A loss: "Get more Power, then try again", back to T4 with the goal at the boss's Power | 9 FirstBossBeaten |
| T8 | Carry home | world; arrow and beacon over the player's first empty spot | "Carry it home!"; within 30 studs of the hazard: "Watch the log! Go when it passes" | inside own plot while carrying. Dropped: "Pick it up again!" with the arrow on the boss | 10 CarriedHome |
| T9 | Place | world; the glowing spot | "Put it on a spot" | `FirstBossPlaced`; that pad starts with **$25 welcome cash** (once per account) | 11 FirstBossPlaced |
| T10 | Collect | world; the cash pad | "Walk over your cash" | `FirstCashCollected` | 12 FirstCashCollected |
| T11 | Boss upgrade | world then screen; the boss, then the panel's UPGRADE button | "Upgrade your boss: it earns more" | `FirstBossUpgraded` ($15 for the bag boss) | 13 FirstBossUpgraded |
| T12 | Upgrades screen | screen; the Upgrades tile, then the Strength row | "Spend cash on upgrades here" then "Strength = more Power every huss" | the screen opened and closed (or 8 s on it) | 14 OpenedUpgrades |
| T13 | Pets and Rebirth | screen; the Pets tile 2.5 s, then the Rebirth tile 2.5 s (tap moves on) | "Pets give you bonuses" / "Rebirth at 10M Power for 2x Power" | both shown | (none) |
| T14 | Done | screen; a reward card | "Tutorial done!" | CLAIM: **$100 + 2x Power for 10 minutes**; then the Rewards screen opens with day 1 ready | 15 TutorialComplete |

- **Length:** about 1:40 for a player who follows it (T1 to T4 about 20 s, T5 about 15 s with the bag boss near the zone
  1 entrance, the fight 3 s, the carry 12 to 14 s, T9 to T14 about 35 s); target **under 2:30** with hesitation. First
  boss placed at about 0:55, first upgrade about 1:05 (brief 0:52 and 1:27).
- **Skip:** a small "Skip" at top right from T5 on (the hold must be learned first): "Skip the tutorial? You won't get
  its reward." Skipping marks it done (no reward; the invite welcome gift still comes). Players whose save already has
  `FirstBossPlaced` (everyone from before M5) never see it.
- **Wandering:** every step watches its own condition, so doing things out of order just completes steps (a step whose
  condition is already true on entry completes at once: fighting the Frog instead of the bag boss counts). No progress for
  45 s: the line pulses and the beacon flashes. Nothing ever freezes the player or blocks a button.
- **Rejoin mid-tutorial:** saved `tutorialStep`; a fight or carry step resumes at its walking step (T5 or T8).
- **During the tutorial:** Auto Punch is off (owners keep the toggle after T14), HUD badges are hidden, the Starter Pack
  offer and the daily pop-up wait for T14.
- Steps are logged on the server (funnel numbers above, section 9).

---

## 9. Funnel and analytics events (G14)
Rules (`analytics-funnels-and-events.md`, docs; `funnels-logged-on-server-named-by-action.md`, docs): server only, one
place in code per step, published games only (Studio prints `[HFB-Analytics]` lines instead, one debug path), names
frozen at launch, branches in custom events, never as steps.

### 9.1 Onboarding funnel (`LogOnboardingFunnelStepEvent`), straight line, replaces the brief's 12 steps
1 Joined, 2 OnBagPad, 3 FirstHuss, 4 FirstGoodRelease, 5 ReachedFirstBossPower, 6 EnteredZone1, 7 FirstFightStarted,
8 FirstCounter, 9 FirstBossBeaten, 10 CarriedHome, 11 FirstBossPlaced, 12 FirstCashCollected, 13 FirstBossUpgraded,
14 OpenedUpgrades, 15 TutorialComplete, 16 FirstDailyClaimed, 17 FirstTrackUpgradeBought (any of the nine tracks),
18 Zone2BossPlaced, 19 Zone3BossPlaced. Each fires once (the saved first-session flags). A skipped tutorial jumps ahead
(later steps complete earlier ones): the skip is the custom event `TutorialSkipped` below.

### 9.2 Recurring funnels (`LogFunnelStepEvent`; 7 of the 10 allowed, with onboarding)
| Funnel | Session id | Steps | Fires at |
|---|---|---|---|
| `Trip` | a GUID when the player leaves their plot toward the lane | 1 LeftBase, 2 EnteredZone, 3 FightStarted, 4 FightWon, 5 PastHazard, 6 BossPlaced | Plots (leaving), the gate crossing (Zones), Fight start/win, the gate crossed homeward while carrying, Base place |
| `Shop` | a GUID per shop open | 1 Opened, 2 ItemViewed, 3 PromptShown, 4 Purchased | Shop open remote, card tap, prompt, receipt |
| `Upgrade` | a GUID per Upgrades open | 1 Opened, 2 Bought | Upgrades open remote, a track bought |
| `Rewards` | `<userId>-<utcDay>` | 1 Opened, 2 DailyClaimed | Rewards open, daily claim |
| `Group` | `<userId>-group` | 1 CardShown, 2 PromptShown, 3 Joined, 4 Rewarded | the card's first show, the client's prompt report (validated), the prompt result, the grant |
| `Invite` | a GUID per press | 1 Pressed, 2 PromptShown | the invite button, `CanSendGameInviteAsync` true |
| `Rebirth` | `<userId>-r<rebirths>` | 1 Eligible, 2 Opened, 3 Rebirthed | Power reaches the need, the screen opens, the rebirth |
Field on step 1 where useful (filters only work on step 1): `Shop` source (`tile`, `offer`, `pointOfNeed`).

### 9.3 Economy events (`LogEconomyEvent`; currencies `Cash` and `SpinTickets`, under the 5 the reference allows)
| Flow | Transaction type | SKUs | Where |
|---|---|---|---|
| Source | Gameplay | `pad_collect` (summed per player, one event a minute at most), `sell_boss`, `group_reward`, `invite_inviter`, `invite_welcome` | Income collect, Base sell, Rewards |
| Source | TimedReward | `offline`, `daily_d1` .. `daily_d7` | Offline, Rewards |
| Source | Onboarding | `tutorial_reward`, `tutorial_pad_cash` | Tutorial |
| Source | IAP | `cash_small`, `cash_medium`, `cash_large`, `cash_huge`, `starter_pack`; `SpinTickets`: `spin_1`, `spin_3`, `spin_10` | Receipts |
| Sink | Shop | `upg_strength`, `upg_speed`, `upg_walk`, `upg_carry`, `upg_focus`, `upg_hearts`, `upg_mult`, `upg_cash`, `upg_vault`, `boss_upgrade` (field: tier) | Upgrades, Base |
| Sink | Gameplay | `rebirth_reset` (the cash removed); `SpinTickets`: `spin_use` | Rebirth, Spin |
26 SKUs, 5 transaction types (under 100 and 20). `endingBalance` = the wallet after.

### 9.4 Custom events (`LogCustomEvent`; 9 names of 100)
| Event | Value | Fields (up to 3) | Where |
|---|---|---|---|
| `FightEnd` | seconds | result (win/loss/run), band, counterRate (`none`/`some`/`all`) | Fight finish |
| `BossCaptured` | tier | zone fought, home zone, kind (anchor/roll/titan) | Fight win |
| `HazardHit` | 1 | zone, carrying tier | Hazards |
| `EventJoined` | 1 | kind (titan/rush), zone | first fight in an event's zone during it |
| `TutorialSkipped` | step number | | Tutorial |
| `DailyClaimed` | day 1..7 | weeks bucket (0, 1, 2-4, 5+) | Rewards |
| `ReturnedNextDay` | days since last session (1, 2, 3+ capped at 7) | rebirth bucket | join |
| `SessionEnd` | minutes | phase (tutorial step or `loop`), highest zone, rebirth bucket | PlayerRemoving |
| `ReferralCredited` | 1 | where (sameServer/inbox) | Rewards |
Rate (120 + 20 x CCU a minute): a busy player makes about 16 calls a minute (6 Trip steps per trip at about 2 trips a
minute is the bulk); 8 players about 130 of the 280 allowed.

---

## 10. Upgrades in one place (P5)
- **The Upgrades screen holds all nine tracks**, in four labelled groups: **PUNCH** Strength, Speed, Focus, Strength
  Multiplier; **MOVE** Run, Carry; **FIGHT** Hearts; **CASH** Cash Boost, Pad Vault. Each row as today (level x / max, now
  -> next, price on the button). Strength's row says what the next bag is ("New bag at Strength 10").
- **The bag panel shows the bag only:** the bag's picture and tier name, Power per huss now, the next bag's Strength
  level, the Auto Punch and Perfect Auto Punch toggles (or their buy cards when not owned), and one button **UPGRADES**
  that opens the Upgrades screen scrolled to Strength. No price rows. Opened from the bag sign as today.
- The **BAG HUD tile goes** (the Upgrades tile covers it); the slot becomes the Rewards tile. Completes TEAM CALL
  M3-FB-3 and M4-Q1 item 12.

## 11. Pets "none" (P1)
- **The bug:** an empty `petsShown` means "the default" (`Systems/Pets.lua` header), so unfollowing the last pet puts the
  three back.
- **The rule:** a saved `petsChosen` flag (false by default). While false, followers = the default (the three most
  recently bought, D 5.3). Any follow or unfollow in the Pets screen sets it true, and from then on `petsShown` is exactly
  what the player chose, **zero included**. An UNFOLLOW ALL button (shown when anything follows) makes it zero.
- **A new owner:** `petsChosen` false, so the first pets they buy follow. Buying a pet later adds it as a follower when
  fewer than 3 follow (also after "none": buying is a wish to see it), never pushing one out once the player has chosen.
- Migration: existing saves get `petsChosen = false` (their lists don't change). Benefits stay on for every owned pet,
  following or not (unchanged).

---

## 12. Disagreements, risks, questions

### 12.1 Said once (then built as above)
1. **The pack's "No telegraph, no slam" is replaced** by section 1 on the manager's own invitation (P3). Q1's
   provisional "a tap from Hard costs a heart" retires with it: taps never cost hearts; only unanswered strikes do.
2. **Economy slows mid-game** (section 2.4): income at minute 30 about a third of today's, zone 3 about 2 minutes later
   than the brief; zones 4 to 6 move toward the brief's targets. Lever: `ROLLING` 3.
3. **Fewer rare sightings**: 33% vs 55% chance of a Legendary or Mythic roll in 10 idle minutes in zone 1. Captures and
   Rare Rush make up part of it.
4. **Capture leaves for everyone**: two players chasing one rolling boss: the first win takes it (a running fight is never
   cut). With 3 bosses a zone and 6 zones for 8 players this should be rare; watch the playtest.
5. **Part count**: 2.3x zone floor area (section 2.1 has the fallback).
6. **Group reward is not confirmed by Roblox docs** (not forbidden either). Invite reward banner: manager, after day one live.
7. **A 37th creature**: everything that counts "36" (collection lists, checks, Ids) needs the Starter case.
8. **Day 7's Epic boss** gives a week-old free player a zone 1 Epic, as the Starter Pack does for Robux (pack's has more
   cash and comes on day one); small overlap, kept.
9. The pack said "No tutorial screens"; G15 asks for one and outranks it.

### 12.2 Questions for the manager (in `manager-todo.md` as Q-M5-1 to Q-M5-8; the build uses each default)
| # | Question | Default |
|---|---|---|
| Q-M5-1 | Fights: counter by letting go during the wind-up (1.5x hit), or the simpler "let go to dodge" | counter |
| Q-M5-2 | Zones 200 long x 92 wide, 3 bosses each (zone 1: 4) | as given; say "4 each" for one more |
| Q-M5-3 | Daily reward when a day is missed: pause (keep your place) or back to day 1 | pause |
| Q-M5-4 | Daily reset at UTC midnight (one clock for everyone) or 24 h after your last claim | UTC midnight |
| Q-M5-5 | Group reward: one-time (cash + 2x Power 30 min) or also a permanent member perk (+10% cash while in the group) | one-time |
| Q-M5-6 | Invite reward numbers and the cap of 5 friends a day | as given |
| Q-M5-7 | The punching-bag boss's name ("Bag Brute") and that it is the tutorial's first boss and a permanent zone 1 starter | yes |
| Q-M5-8 | Shop "!" only for unused spin tickets and newly on-sale items (not for offers) | as given |

### 12.3 What only the playtest settles
Whether the wind-up reads at a glance on a phone and whether the counter feels like *my* move; the counter rate per band
(target: 80% or more in Easy and Fair, about half in Brutal; `FightEnd.counterRate`); whether 3 bosses feel empty in the
longer rooms; whether the zone walk feels long or grand; tutorial completion and where it is skipped (funnel steps 2 to
15); whether day-2 returns move (`ReturnedNextDay`).

## Patterns applied and suggestions
Applied: `first-session-funnel-with-visual-cues.md` (docs), `funnels-logged-on-server-named-by-action.md` (docs),
`feedback-on-every-action.md` (docs), `quests-and-dailies-as-a-steady-drip.md` (docs),
`earn-the-return-without-manufactured-loss.md` (multi-source), `friend-invite-rewards-built-on-join-data.md` (docs),
`shown-equals-granted-pure-function-and-key.md` (own-dev), `touch-holds-end-on-the-touch-and-claim-it.md` (own-dev),
`one-instruction-at-a-time-in-a-fixed-strip.md` (unverified), `menu-tile-badges-new-and-coming-soon.md` (unverified),
`contextual-hud-show-what-matters-now.md` (docs; no badges during the tutorial).
Suggestions from the vault, optional, not built: floor chevrons pointing home while carrying (scout notes, 2 of 3 games,
unverified; M4-Q1 item 13); a reveal for the day 7 boss (`reveal-in-layers-dim-hero-burst-caption-send-home.md`,
unverified).
