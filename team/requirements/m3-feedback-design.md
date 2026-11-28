# M3 feedback design: rarity mix, roaming, cash upgrades, no stealing, pets, events

Game-designer, 2026-11-27. **Paper only**: nothing here has run in Studio. Rules use ids only (`z<zone>_t<tier>`,
upgrade ids, pet ids, event ids); every display name is in section 9 (the skin table). Arithmetic:
`python tools/m3_feedback_model.py 30` (output quoted below; same greedy-player family as `tools/econ_model.py`, M2-26).

**Spec:** the manager's feedback of 2026-11-27, F1 to F10, verbatim at the bottom of `team/decisions.md` ("THIS IS
SPEC"), with the orchestrator's reading under it. Also: "If you disagree with anything, do what you think is best" and
"feel free to add more stuff for money upgrades". This file covers F1, F5, F6, F7, F8, F9, F10. F2, F3, F4 (walk cycle,
richer idle on base pads, auras on big bosses) belong to the animator-vfx; section 2 only says where bosses walk.

Assumptions used throughout (from `m3-walk-speed.md`, `m3-release-huss-numbers.md`): walk 24, carry 18, a typical
release 6.7 punches' worth (modelled mix), cycle `HOLD_T + 0.61`, half the session at the bag, trip = run + fight + carry
+ 4 s. The model player never idles and always picks well, so real players are slower than every time below.

---

## 1. Rarity mix (F1)

### 1.1 The rule
Every roll in zone `z` picks a creature from all 36 in two steps (the server's one roll function; the odds panel reads
the same tables):
1. **Home zone `h`** by `Config.Zones.ZONE_MIX[z][h]` (percent, each row 100; table 1.2).
2. **Tier `t`** by the visited zone's existing `Config.Zones.ROLL_ODDS[z][t]` (unchanged: deeper zones roll high tiers
   more often, whatever zone the creature comes from).

So `P(z<h>_t<t> in zone z) = ZONE_MIX[z][h] x ROLL_ODDS[z][t] / 100`. Own zone is most likely, the zone below is common
(20%), higher zones are rare and fall off fast ("a common one can appear in epic").

### 1.2 `ZONE_MIX` (percent; rows = zone visited, columns = the creature's home zone)
Lower zones: 1 below 20, 2 below 7, 3 below 2.5, 4 below 1, 5 below 0.5. Higher: 1 above 3, 2 above 0.5, 3 above 0.1,
4 above 0.02, 5 above 0.005. Own zone takes the rest.

| Visited | h1 | h2 | h3 | h4 | h5 | h6 | own | lower total | higher total |
|---|---|---|---|---|---|---|---|---|---|
| 1 | **96.375** | 3 | 0.5 | 0.1 | 0.02 | 0.005 | 96.375 | 0 | 3.625 |
| 2 | 20 | **76.38** | 3 | 0.5 | 0.1 | 0.02 | 76.38 | 20 | 3.62 |
| 3 | 7 | 20 | **69.4** | 3 | 0.5 | 0.1 | 69.4 | 27 | 3.6 |
| 4 | 2.5 | 7 | 20 | **67** | 3 | 0.5 | 67 | 29.5 | 3.5 |
| 5 | 1 | 2.5 | 7 | 20 | **66.5** | 3 | 66.5 | 30.5 | 3 |
| 6 | 0.5 | 1 | 2.5 | 7 | 20 | **69** | 69 | 31 | 0 |

Spot values (composite, from the tool): zone 1 rolls Chomp Frog `z1_t1` 48.19%, a zone 2 creature 3.0% (one in 33),
`z2_t6` 0.009%; zone 2 rolls `z1_t6` 0.1%, `z3_t1` 1.38%; zone 6 rolls `z6_t6` 1.38%, `z1_t1` 0.15%. Every zone's 36
values sum to 100.0000 (checked).

### 1.3 Power, fights and cash follow the creature
- `Config.Zones.POWER[creatureId]` and `INCOME[creatureId]` are read by creature id, exactly as today. A `z3_t1` that
  appears in zone 1 has Power 2,500, health 25,000, earns $60 a second at level 1, and its band (r = its Power / yours)
  sets the fight's difficulty, its zone widths and hearts rule. The zone it appeared in changes nothing about it.
- `zonesBeaten` (Lucky Spin picker) records **the creature's home zone**, never the zone it was fought in (a zone 3
  visitor beaten in zone 1 adds zone 3). Reason: the spin gives that zone's creatures, so the player has beaten one of
  them. `TEAM CALL` M3-FB-1.
- The funnel step `Zone2BossPlaced` fires on placing any creature whose home zone is 2 or higher (it measures reaching
  zone 2 Power).
- **The Lucky Boss Spin does not mix**: it stays the picked zone's six creatures at its own odds (system 13). It is a
  paid random item and its table stays short and shown in full.

### 1.4 Rarity labels and what the player sees
- **Label per creature = its tier** (Common, Uncommon, Rare, Epic, Legendary, Mythic; `Ids.TIERS`, names in the skin),
  the tier chip already on name tags and boss cards. It never changes with the zone.
- **A visitor** (home zone not the zone it stands in) also shows its **home zone badge** (the kit's six zone badges)
  on its name tag and boss panel. A higher-zone visitor is the "rare roll" moment: a red Power number and a badge from
  further down the lane.
- **Odds shown (`TEAM CALL` M3-FB-2):** tapping the zone strip opens a small **Zone odds** card for the zone the player is
  in: "From this zone" with its six tiers and percentages, then "From lower zones" and "From higher zones" as two totals,
  with a "Details" button listing every creature's percentage. During a Rare Rush (section 6) it shows the rush odds.
- **Is disclosure required?** No. Roblox's paid-random-items policy covers outcomes bought with Robux directly or through
  a Robux-bought currency, key or ticket (`vault/roblox-docs/paid-random-items-policy.md`, checked 2026-11-25). Roaming
  spawns are free, shared, and nothing bought (Robux, cash packs, pets, upgrades) changes their odds; that is why there is
  **no luck upgrade and no luck pet** (section 3.4). We show the odds anyway because a rarity system reads better with
  them and it costs one small card. The Lucky Boss Spin's disclosure (paid) is unchanged.

### 1.5 Keeping the curve: one more roamer, same roll rate
Mixing waters each zone down with lower creatures, so each zone gets **4 rolling roamers instead of 3 rolling pads**,
each living 60 s instead of 45 s: still **240 rolls an hour per zone**, as M2. Plus the zone's anchor (its Common,
always there).

**Expected income per zone visit** ($/s at level 1 of the best boss the player can take, r <= 1, one look at the zone;
before = 1 fixed + 3 rolls of the zone's own odds, after = anchor + 4 mixed rolls; 20,000 samples):

| Zone | Mean roll, before -> after | Player at 1x zone Common Power | at 2x | at 4x |
|---|---|---|---|---|
| 1 | 2.6 -> 10.6 | 1.0 -> 1.0 | 1.6 -> 1.7 | 3.5 -> 3.9 |
| 2 | 24.5 -> 59.5 | 8.0 -> 8.5 | 13.0 -> 13.3 | 31.0 -> 31.1 |
| 3 | 210 -> 358 | 60 -> 65 | 98 -> 99 | 251 -> 240 |
| 4 | 1,800 -> 2,236 | 450 -> 497 | 728 -> 735 | 2,038 -> 1,913 |
| 5 | 16,450 -> 15,331 | 3,500 -> 4,020 | 5,606 -> 5,798 | 16,532 -> 15,495 |
| 6 | 152,320 -> 109,089 | 28,000 -> 32,807 | 44,372 -> 46,880 | 138,810 -> 133,143 |

What a player can actually take moves by -6% to +15%: roughly intact. The mean roll rises in zones 1 to 4 because of
higher-zone visitors, which are mostly red for the player there: they are goals and screenshots, not income. A lower
zone's top tiers out-earn the visited zone's Commons (zone 2: `z1_t6` $60 against `z2_t1` $8), so lower visitors are
not all junk.

**First session:** Chomp Frog is still guaranteed (the zone 1 anchor, section 2). It now roams 34 to 114 studs past the
gate instead of standing at 40: on average about 34 studs further, +1.4 s run and +1.9 s carry. First boss placed about
0:43 -> **about 0:46** (model median 0:36 with zero reaction time, same as before the change). Funnel events and order
unchanged.

---

## 2. Roaming (F5)

### 2.1 Where and how fast
- **Roam area = the zone's whole pad room**: from 34 to 114 studs past the zone's gate (the room runs 30 to 120; 4
  studs kept clear of the throat and the next gate), across the full 76-stud width minus 4 from each wall (x within
  +/-34 of the lane centre). The throat (the hazard's first 30 studs) is never entered. One roam area per zone; the
  builder places one invisible box part per zone, tag `HFB_RoamArea`, attribute `Zone`.
- **Keep-outs:** props in the bays become keep-out boxes (tag `HFB_RoamBlock`, invisible, the builder sizes them to each
  prop's footprint + 2). A roam target inside one is re-drawn. Bays should be mostly clear; the builder reports the
  share of the room that is blocked (target under 15%).
- **Path:** straight legs. Pick a random target in the area, at least 12 studs away and at least 10 studs from every other
  roamer's current target in the zone; turn to face it over 0.3 s; walk; pause; repeat.

| Who | Walk speed (studs/s) | Pause at each target |
|---|---|---|
| tiers 1 and 2 | 5 | 1.5 to 3.5 s (uniform) |
| tiers 3 and 4 | 4 | 2 to 4 s |
| tiers 5 and 6 | 3 | 2.5 to 4.5 s |
| a Titan (section 6) | 3 | 3 to 5 s |

Bigger walks slower and reads heavier. The animator-vfx's walk cycle (F2) runs while a leg runs and the idle while paused.
Roamers do not collide with players or each other (`CanCollide` false on boss parts for characters, as pads today).

### 2.2 How many, for an 8-player server
**Per zone: 1 anchor + 4 rolling roamers = 5; 30 in the world**, whatever the player count: every player fights their
own copy (own health bar, as today), so a crowd never runs out of bosses. A Titan adds one while it lasts. If M3-41's
measurement says 30 moving bosses cost too much, the performance-optimizer may drop to 3 rolling roamers a zone and the
lifetime to 45 s (that is the M2 roll rate exactly) and reports it.

### 2.3 Lifetimes and respawn
- **Anchor** (`z<z>_anchor`): always the zone's Common `z<z>_t1`, never leaves. After a player beats it, it is "beaten"
  for that player for `Fight.FIXED_BACK_S` (10 s; their client draws it faded, the server refuses `Fight.Start` with
  `beaten`), then theirs again. Same rule as the fixed pad today.
- **Rolling roamers** (`z<z>_roam1..4`): each lives `ROAM_LIFE_S` = 60 s, the four staggered by 15 s, so a new boss
  arrives in every zone every 15 s. At the end of its life it plays a 0.5 s leave (shrink into a cube burst) and the next
  roll appears at a random point of the area at least 20 studs from every player in the zone (the reverse burst).
  Each player can beat a given roll once (as pads today); the beaten roll stays visible to others and faded to them.
- **A roamer in a fight stops and does not leave**: it stands still while any fight on it runs, and its life is extended
  until the last fight on it ends, at most +30 s (the longest Speed 1 fight on paper is 21 s). It resumes its leg after.
- **Server owns the legs.** Each leg is `{ roamerId, from, to, startAt, speed, pauseUntil }` on the server clock, sent to
  clients on spawn, on each new leg and on join (`Zones.Roam`, one remote, a payload comment in `Net.lua`); clients
  tween. The fight's ring test and fight spot read the server's position at the press time (the existing `Patrol`
  function generalised; `Zones.PATROL.slack` 1.5 kept). This replaces `Zones.PADS` / `Zones.PATROL`:
  `Config.Zones.ROAMERS` keyed `z<z>_anchor`, `z<z>_roam<k>`.

### 2.4 Starting a fight
Walk up to it. Within `FIGHT_RANGE` = the boss box's half-extent on the ground + 6 studs, the Huss button shows FIGHT
(today's button behaviour) and a press starts the fight. No ProximityPrompt (one button, as the Controls table says).
**No spawn square:** the pads are gone as visible objects. Instead a flat ground ring under each roamer, in the
player's difficulty colour, moves with it and shows only within 40 studs of that player's camera; it is the fight range.
A player carrying a boss sees no FIGHT (cannot start one, as today).

### 2.5 What other players see
Every client sees the same roamers in the same places (server legs). A boss being fought stops and turns to its most
recent fighter; non-fighters see reactions from the server's results, at most one every 0.3 s per boss (the existing
rule). A roll beaten by you is faded only to you. Name tags: tier chip, Power in your own difficulty colour, the home
zone badge on a visitor; tags are sized in studs, never constant-size (team rule `world-labels-shrink-with-distance`).
The beaten copy rides on the winner's head as today.

---

## 3. Cash upgrades (F6, F7)

### 3.1 The list (ids; levels; effect; costs)
Costs are the price of each purchase in order (level 1 is free). Existing tracks keep their tables.

| Id | What it does (the manager's word) | Purchases | Effect at level L | Costs of purchases 1..n |
|---|---|---|---|---|
| `strength` (existing Punch Strength) | Power per huss ("power") | 29 | `1.35^(L-1)` per huss unit | brief system 2 table, unchanged ($150 ... $4.3B, total $9.67B) |
| `speed` (existing Punch Speed) | how fast the hold bar fills ("huss build-up") | 9 | `HOLD_T[L]` 1.05 ... 0.41 s | unchanged ($100 ... $6.5M, total $8.63M) |
| `walk` new | run speed ("speed") | 8 | `24 + 1.5 x (L-1)` studs/s: 24 -> 36 | 300, 900, 2.7K, 8.1K, 24K, 73K, 220K, 660K (total 989K) |
| `carry` new | carry speed | 5 | carry = run speed x `(0.75 + 0.05 x (L-1))`: 75% -> 100% | 500, 2K, 8K, 32K, 130K (total 172.5K) |
| `focus` new | wider perfect zone ("huss build-up") | 10 | perfect half-width x `(1 + 0.03 x (L-1))`: +30% | 2K, 5.6K, 16K, 44K, 120K, 340K, 960K, 2.7M, 7.6M, 21M (total 32.8M) |
| `hearts` new | more hearts in fights ("more health bars") | 3 | `3 + (L-1)` hearts: 3 -> 6 | 50K, 4M, 400M (total 404M) |
| `mult` new | Strength Multiplier (F7) | 20 | Power gains x `(1 + 0.05 x (L-1))`: x1.00 -> x2.00 | 4K, 10K, 27K, 70K, 180K, 480K, 1.2M, 3.2M, 8.4M, 22M, 56M, 150M, 380M, 990M, 2.6B, 6.7B, 17B, 45B, 120B, 310B (total 503B) |
| `cash` new (designer's add) | Cash Boost: all boss income | 10 | income x `(1 + 0.05 x (L-1))`: x1.00 -> x1.50 | 10K, 50K, 250K, 1.2M, 6.2M, 31M, 160M, 780M, 3.9B, 20B (total 24.9B) |
| `vault` new (designer's add) | Pad Vault: pad cap (online and offline) | 4 | `2 + (L-1)` hours: 2 h -> 6 h | 20K, 250K, 3M, 40M (total 43.3M) |

Plus the existing **boss upgrades** (system 9, per boss, unchanged). New tracks' costs are geometric and rounded to two
figures (`geo(base, growth, n)` in the tool).

**Formulas the scripter builds (server, one place each):**
- Bag Power per release = `HUSS_VALUE x STRENGTH_VALUE(strength) x Rebirth.POWER_MULT x mult(L) x (2 with pet_power)`.
- Fight damage per huss = `Power x HUSS_VALUE x (1.5 with pet_brawler)` (section 5). Power is unchanged by damage pets.
- Zone widths (`Punch.zone`): after the rebirth factor, `w3 x (1 + 0.03 x (focus-1)) x (1.25 with pet_focus)`, then `w2`
  from `w3` and the fit rule as today (the fit still caps at Speed 9 and 10). Bag and fights both.
- Hearts per fight = `3 + (hearts - 1) + (2 with pet_guard)`; at most 8. The fight overlay draws up to 8.
- Income per boss = `INCOME[id] x LEVEL_MULT x REBIRTH_MULT x cash(L) x (2 with pet_cash)`. Cash packs (15 min ... 12 h
  of income) read this, so they scale with it.
- Walk = `walk(L) x (1.25 with pet_zoom)`. Carry = `walk x carryShare(L)`, and **1.0 x walk with pet_zoom** (it includes
  today's Fast Carry, section 5), so the carry track shows "Included with [pet]" and is not sold to that owner.
- Pad cap seconds = `3600 x (2 + (vault - 1)) + (14400 with pet_vault)`: 2 h to 10 h. Offline earnings read it.
- **Movement and hazards scale with each player's own speed:** the movement checks already read the speed (step and
  window rules, `m3-walk-speed.md` section 4); `Hazards.HAZARD_TOLERANCE` = `1.5 x carrySpeed / 18`. Hazard timings
  stay (the way-through rule is clock-driven). Highest carry: 36 x 1.25 = 45 studs/s with the zoom pet.

### 3.2 Where they are bought (`TEAM CALL` M3-FB-3)
The bag panel (screen 4) becomes the **Upgrades panel**: one scrolling list, Strength and Speed first (as today), then
walk, carry, focus, hearts, mult, cash, vault; each row: level `x / max`, now -> next, the price on the button, built from
the kit's existing row and button components. Opened at the bag sign (as today) and from a new HUD tile in the left
column, in the slot the shield button leaves (F8). The tile shows the kit's green dot when any upgrade is affordable.
Auto Punch's toggle stays in the panel. Gui-designer lays it out; no new kit component is needed.

### 3.3 Rebirth, bag tiers, and the M2 upgrades
- **Keep all M2 upgrades**: Punch Strength *is* "Power per huss" and Punch Speed *is* "huss build-up" (the bar), so they
  stay, with their tables and save fields; boss upgrades stay. Nothing is folded or replaced. Bag tiers still follow
  Strength (every 5 levels).
- **Rebirth resets every cash upgrade** (the seven new tracks with Strength and Speed): "Rebirth completely resets the
  player's stuff" (brief system 12). Save field `upgrades = { walk, carry, focus, hearts, mult, cash, vault }`, each
  default 1, goes in `Rebirth.RESET`. Kept: pets and passes (Robux). The Strength Multiplier is separate from the rebirth
  multiplier: the rebirth one is kept, `mult` resets. Rebirth screen text gains "your upgrades" in the RESETS line.

### 3.4 What is not on the list, and why
- **No luck upgrade.** Roamers are shared by the whole server, so a personal luck stat has nothing to act on; and cash
  can be bought with Robux, so a luck upgrade on random spawns would be a probability modifier reachable with Robux
  (policy duties, section 1.4). Luck comes from events instead (section 6).
- **No auto-collect.** The pack lists it under "Not in version 1"; F6 doesn't ask for it.

### 3.5 Do the sinks last 2 hours? (model, 30 seeds, medians)
| Minute | Cash earned so far | Spent so far | Income /s | Power | Tracks bought (level reached) |
|---|---|---|---|---|---|
| 10 | $52.4K | $49.1K (94%) | $348 | 2.8K | strength 6, speed 4, walk 3, carry 3, focus 2 |
| 30 | $7.92M | $7.39M (93%) | $24.3K | 85K | strength 14, speed 8, walk 8, carry 6 (max), focus 7, hearts 2, mult 6, cash 4 |
| 60 | $535M | $484M (90%) | $933K | 2.4M | strength 23, speed 10 (max), walk 9 (max), focus 11 (max), hearts 3, mult 12, cash 7 |
| 120 | $38.4B | $31.0B (81%) | $26.8M | 95M | strength 30 (max), hearts 4 (max), mult 17 of 21, cash 10 of 11 |

Levels in this table are levels reached (level 1 is free, so max = purchases + 1).

**Total of every upgrade track: $538B** (Strength 9.67B, Speed 8.6M, new tracks 528B), plus boss upgrades (14,519 x base
income per boss). At minute 120 the Multiplier still has $492B of levels left, about 13 times what the whole two hours
earned, so its top levels are a goal for later runs (and it resets with each rebirth). Today's numbers for comparison: at
minute 120 a player has earned $6.4B and spent 68% (cash piling up with nothing to buy: Q4's finding).

**Milestones, today vs with F1 + F6/F7** (model medians; brief targets in brackets):
| Step | Today | With this design |
|---|---|---|
| First boss placed (0:52 brief, 0:43 at walk 24) | 0:36 | 0:36 (+ about 3 s of roaming distance in real play) |
| First zone 2 boss placed (4:40) | 3.5 min | 3.6 min |
| Zone 3 (11 min) | 11.2 min | 10.9 min |
| Zone 4 (30 min) | 23.6 min | 22.5 min |
| Zone 5 (1 h) | 42.8 min | 38.6 min |
| Zone 6 (2 h) | 73 min | 59 min |
| Power 10M, first rebirth (3 to 4 h) | 98 min | 79 min |

Zones 2 to 4 hold; zones 5 and 6 come about 10 to 20% sooner, because the new tracks compound (walk, carry, hearts and the
multipliers each help a little). The model player never idles, so all of these are early against real play. The lever if
the playtest finds the late game too quick: the `mult` step (0.05) or the `cash` step (0.05), one Config value each.

### 3.6 Economy sheet, sources and sinks after this design
| | Change |
|---|---|
| Source: bosses | + Cash Boost (x1.5 max), + Titans (x5 income, section 6), visitors per section 1 |
| Source: offline / pads | cap 2 h -> up to 6 h by Pad Vault, 10 h with pet_vault |
| Source: steals | **gone** (F8) |
| Sink: upgrades | + seven tracks, $528B in all, reset at rebirth |
| Sink: stolen bosses, time behind a shield | **gone** (F8) |
| Events | Titan and Rare Rush add bosses, not a currency; their extra income is sized in section 6 |

---

## 4. No stealing (F8)

### 4.1 What goes
Systems `Steal`, `Shield` (the lock shield, lock pad, lock board, joining shield, cooldowns), the owner's punch at a
thief, the chase speed, the stagger, steal alerts and "shield broken" alerts, the Steal and greyed "Can't be stolen"
prompts, the paid-item trading guard on steals, transfer notes, the shield HUD button and timer, the Steal/Shield checks,
and Controls rows Steal and Raise the lock shield. Data: `shieldReadyAt`, `breakerCharges` and `transferNote` become
retired fields (data-engineer: drop on load, migration step, never read). Base layout: the lock pad and lock board are
removed from each plot (builder; the space can stay as yard). A player may still walk into another player's plot
(nothing there can be taken; only the owner collects pads, picks up or upgrades, as today).

### 4.2 What the economy loses
- **A sink and a risk:** stolen bosses (a loss for one player, never net new bosses) and the time spent behind a shield.
  Income now only goes up, so cash runs further ahead: the seven upgrade tracks (section 3) are the replacement sink.
- **Repeat purchases:** Instant Shield (R$19) and Shield Breaker (R$39), the only repeat products outside cash and spins,
  and three passes (Long Lock, Quick Hands, Iron Grip).
- **The genre's tension:** "will my boss still be there". The pack's one-line pitch ("steal-style lane runner") and the
  game page concepts mention stealing; the core sentence ("punch the bag to get strong, beat a boss down the lane, and
  carry it home to earn for you") never did, and still holds.
- **A policy relief:** with no stealing and no trading, nothing bought with Robux ever changes hands, so the unanswered
  `IsPaidItemTradingAllowed` question (brief caution 2) no longer applies. The brief's "Never" line about it becomes
  moot. Rebirth's "bought" mark still matters (only the buyer keeps bought bosses; now that is always the owner).

### 4.3 What replaces the tension
| Tension | Where |
|---|---|
| Carrying home past the hazards (unchanged, now the main risk) | brief system 6 |
| The rare roll: a higher-zone visitor with a red number, gone in 60 s | section 1 |
| Hearts: yellow and red bosses need timing; hearts are a goal to buy | section 3 |
| A Titan with a server-wide countdown, everyone racing to beat it before it leaves | section 6 |
| Rare Rush: one zone hot for 3 minutes | section 6 |

**What a second player adds now** (loop sheet line): a shared hunt (the same Titan and visitors for everyone, each with
their own fight), server announcements naming who beat what, other players' bases and pets to look at. There is no way
to take progress from another player; the fairness line becomes "paid advantages only affect the buyer".

### 4.4 The shop after removal
| Item | Fate |
|---|---|
| Passes: Auto Punch, Perfect Auto Punch, Extra Spots, Starter Pack | **stay** as they are |
| Passes: 2x Power, 2x Cash, Fast Carry | **stay as the same passes, now shown as pets** `pet_power`, `pet_cash`, `pet_zoom` (section 5) |
| Passes: Long Lock, Quick Hands, Iron Grip | **go** (off sale; dashboard step for the manager, Q13) |
| Products: Small, Medium, Large, Huge Cash Pack; Lucky Boss Spin x1, x3, x10 | **stay** |
| Products: Instant Shield, Shield Breaker | **go** (off sale, Q13) |
| New passes: `pet_brawler`, `pet_guard`, `pet_focus`, `pet_vault` | **new** (section 5; stand-in id 0 until the manager creates them, Q12) |

**Count: 11 passes (4 kept, 3 pets kept as their passes, 4 new pets) + 7 developer products = 18 items**, against 19
before. Still a full shop: every band of the kit's shop is filled (passes, pets, cash, spin, starter pack). The shop gains
a Pets band; the two shield cards leave.

---

## 5. Pets (F9)

### 5.1 The recommended model: every pet is a game pass
**Recommended: each pet is a permanent game pass**, bought once, never random, kept through rebirth. Reasons:
1. The benefits are permanent perks; the docs' rule is passes for permanent, products for repeatable
   (`vault/patterns/pass-for-permanent-product-for-repeatable.md`, docs).
2. **No paid random item.** An egg would be a second paid random generator: odds shown before purchase, every outcome a
   benefit, players with `ArePaidRandomItemsRestricted` blocked or given a fixed route, duplicate handling, and an odds
   screen (`vault/patterns/paid-random-items-show-odds-before-purchase.md`, docs). For an 8 to 16 audience the
   complaint risk of paying for a duplicate is the highest in the shop. Passes need none of that.
3. Three of today's passes already are these benefits (2x Power, 2x Cash, Fast Carry), with live ids: turning them into
   pets avoids selling one benefit twice and needs no new purchase ids for them.
4. Rebirth already keeps every pass, so "kept through rebirth" costs nothing.

Rejected alternative: a paid egg (R$ per hatch, random pet). It sells more per player in pet games, but adds the policy
work above, a fallback for restricted players, and the duplicate problem; it would also sit beside the Lucky Boss Spin as
a second gamble. If the manager wants it later, the eight benefits below can be the egg's outcomes unchanged.

### 5.2 The pets
| Pet id | Pass key (ownership) | Benefit (server) | Kind | Proposed R$ (the manager sets prices) |
|---|---|---|---|---|
| `pet_power` | `pass_2x_power` (existing id) | 2x Power from every bag huss | speed | 349 (as today) |
| `pet_cash` | `pass_2x_cash` (existing id) | 2x income from every boss | speed | 349 (as today) |
| `pet_zoom` | `pass_fast_carry` (existing id) | carry at full run speed (today's Fast Carry) **and** run and carry 1.25x | speed | 199 (was 149: more benefit) |
| `pet_brawler` | `pass_pet_brawler` (new, id 0) | 1.5x fight damage (fewer releases per boss; band and zones unchanged) | power | 299 |
| `pet_guard` | `pass_pet_guard` (new, id 0) | +2 hearts in every fight | power | 249 |
| `pet_focus` | `pass_pet_focus` (new, id 0) | perfect zone 1.25x wider, bag and fights | power | 199 |
| `pet_vault` | `pass_pet_vault` (new, id 0) | +4 h pad cap, so up to 4 more hours of offline earnings | convenience | 149 |

Seven pets. Auto Punch and Perfect Auto Punch stay passes, not pets (they are a toggle on the bag, not a companion).
**No luck pet** (section 3.4). **No pet earns cash by itself** (F9: pets are not the earning creatures).

### 5.3 Stacking and equipping (`TEAM CALL` M3-FB-4)
- **Every owned pet's benefit is always on**, equipped or not. Different pets stack with each other and with upgrades
  by multiplying (for example 2x Power x Strength Multiplier x rebirth). One of each pet; a pass cannot be bought twice.
- **Up to 3 pets follow the player** (chosen in a Pets list in the shop's Pets band and in the Upgrades panel; default the
  three most recently bought); the others stand on the owner's plot beside the bag. Reason: a buyer is never made to choose
  which purchase works, and 8 players x 3 followers = 24 small models (performance-optimizer measures with M3-41's set).
- Pets follow at about 4 studs behind and to the side, hop or float by body (animator-vfx), sit and cheer beside the
  player in a fight (dressing only; never affects a result or the timing). Small voxel creatures (2 to 3 studs) in the
  creature rule's cube style, none like a known character (art-director; modeler-3d builds them with the voxel builder).
  Other players see them.
- Saved: `petsShown` (up to 3 pet ids), kept through rebirth. Ownership is read from Roblox as for every pass.

### 5.4 Overlap check
No benefit is sold twice: the three existing passes *are* three of the pets. Nothing else in the shop doubles Power,
income or speed. Upgrades and pets do overlap in kind (`hearts` and `pet_guard`, `focus` and `pet_focus`, `vault` and
`pet_vault`, `walk`/`carry` and `pet_zoom`): each pet stacks on top and the free path stays as visible as the paid one
(playbook "Name the moment each product is needed"). Carry upgrades are hidden for `pet_zoom` owners, who already
carry at full run speed (no paying for nothing).

### 5.5 Where offered besides the shop
`pet_guard` and the `hearts` upgrade on the fight-lost toast (the free upgrade first, then the pet), `pet_vault` on the
"While you were away" panel when a pad hit its cap, `pet_zoom` nowhere else. Buttons the player chooses; no new pop-up;
never during a fight, a carry or an announcement (the brief's prompt rules).

---

## 6. Events (F10)

All one-server unless marked. Announcements use one new HUD banner (top centre, below Roblox's bar, stud tile, one at a
time, queued, 4 s each, never over the fight overlay's health bar) and a sound sting each (audio-specialist).

### 6.1 Titan (the ultra-rare boss)
- **Schedule:** every 60 s the server rolls 1 in 15 once at least 15 minutes have passed since the last Titan (or since
  the server started); at 40 minutes it spawns for sure. Expected gap about 29 minutes. At most one Titan in a server.
- **Which:** zone `Z` = the highest home zone in any present player's `zonesBeaten` (1 if none); creature = `z<Z>_t4`,
  `_t5` or `_t6` at 60 / 30 / 10%. It roams `Z`'s room as a sixth roamer for **5 minutes**, then leaves.
- **What it is:** a boss with `variant = "titan"`: **Power x2** (health 20 x its creature's Power; band and zones from
  r as usual), **income x5** when placed, 1.3x the creature's size, a gold tier aura (animator-vfx, F4 overlaps).
  Saved on the boss as `variant`. Upgrades, sells (20 x income), resets at rebirth like any beaten boss.
- **Who can fight:** every player in the server, each in their own fight, any number at once; each player can beat it
  once. A winner carries home their own Titan copy.
- **Announcements (text slots):** 30 s before: `titanSoon {zone}`; at spawn: `titanHere {creature} {zone}`; on each win:
  `titanBeaten {player} {creature}` (the first three wins named, then `titanMore {count}`); 30 s before it leaves:
  `titanLeaving {seconds}`; leaving: `titanGone {creature}`. A Titan arrow on the zone strip while it is up.
- **Economy:** a zone `Z` Mythic Titan earns 5x a Mythic; for a player who just reached `Z` it roughly doubles income,
  once every half hour at most. It is the session's big moment. Sized as a source; no currency, no sink needed.

### 6.2 Rare Rush
- Every 20 minutes (+/-5, random) in one random zone that at least one present player has beaten a boss in: for **3
  minutes**, that zone's higher-zone `ZONE_MIX` weights are x5 (own zone pays for it) and its `ROLL_ODDS` Legendary and
  Mythic are x3 (Common pays). Rolls made during the rush use the rush tables; the Zone odds card shows them.
- Announcements: `rushStart {zone} {minutes}`, `rushEnd {zone}`. The zone's gate and roam ring tint gold while it runs.
- Free, earned by play; no Robux changes it. Expected extra income is small (about 3 minutes in 20, one zone).

### 6.3 Cross-server (M5, MessagingService)
- `titanBeatenGlobal {player} {creature}`: when a **zone 5 or 6 Mythic Titan** is beaten anywhere, other servers show
  it (MessagingService topic, at most one shown per server per 2 minutes, display name only). Needs MessagingService.
- **Titan Hour** (developer-run event, `vault/patterns/developer-run-live-events.md`, multi-source): a scheduled UTC
  window (the manager picks the times) in which the Titan roll is 1 in 5 and the gap 5 minutes. Every server reads the
  same schedule from Config and the clock, so it needs no MessagingService.
- Everything in 6.1 and 6.2 is one server: build in M4 with the announcement banner. 6.3 is M5.

---

## 7. Disagreements and risks (said once, then the default)
1. **F9 "2x speed":** at 2x a player would run 48 to 72 studs/s through a 36-wide throat; hazards stop meaning anything
   and phone steering gets hard (`m3-walk-speed.md` section 1). **Default: the speed pet is 1.25x** (and includes full-
   speed carry). One Config value.
2. **F6 "luck":** not built as an upgrade or a pet (section 3.4: shared rolls, Robux-reachable cash). **Default: luck
   comes from events** (Rare Rush, Titan).
3. **F1 waters zones down** with lower creatures. **Default: a fourth rolling roamer per zone** (same roll rate), which
   keeps what a player can take per visit within -6% to +15%.
4. **F6/F7 compound:** with every track the late game is 10 to 20% faster (zone 6 at 59 min against 73 in the model).
   **Default: accept it** (zones 2 to 4 unchanged, and it answers Q4's "nothing to buy"); the lever is one step value.
5. **F8 removes the genre's main tension and two repeat products.** The game page and one-line pitch name stealing.
   **Default: do it as asked**; events, rare rolls and hearts carry the tension; the producer routes the game page and
   brief wording updates (they are words, not rules).
6. **F9 equip limit:** pet games often limit which pets work. **Default: all benefits always on**, 3 followers for looks
   only, so no purchase is ever switched off.
7. **Roaming and the first boss:** the frog now walks the whole zone 1 room, about 3 s more on the first trip. **Default:
   accept** (the manager asked for the whole region).

## 8. Open questions for the manager (added to `manager-todo.md` as Q11 to Q16; the build uses each default)
- Q11 Pets as passes (one-time, permanent, no gamble) or a paid random egg? Default: passes.
- Q12 Pet prices (proposals: 349, 349, 199, 299, 249, 199, 149) and creating the four new pet passes, plus renaming and
  re-iconing 2x Power, 2x Cash and Fast Carry as pets on the dashboard. Default: build with the three existing ids and
  stand-in id 0 for the four new ones; nothing is changed on the dashboard without your yes.
- Q13 Take Long Lock, Quick Hands, Iron Grip, Instant Shield and Shield Breaker off sale (or reuse the three passes'
  ids for three new pets). Default: off sale, new passes for the pets; the dashboard step is yours.
- Q14 Speed pet 1.25x instead of 2x. Default: 1.25x.
- Q15 Titans: about one every 30 minutes, 5 minutes up, Power x2, income x5, everyone can fight it. Default: as written.
- Q16 Rebirth resets the new upgrades too (run speed included). Default: yes, like Strength and Speed.

## 9. Skin table (brickbrawl; display names only, `Skins/brickbrawl/Names.lua`)
**Upgrades** (`Names.upgrades`): strength "Punch Strength", speed "Punch Speed" (both as today), walk "Run Speed", carry
"Carry Speed", focus "Steady Hands", hearts "Extra Hearts", mult "Strength Multiplier", cash "Cash Boost", vault "Pad Vault".

**Pets** (`Names.pets`; the team's own designs, voxel, none like a known character): pet_power "Muscle Mole", pet_cash
"Penny Pig", pet_zoom "Rocket Duck", pet_brawler "Brawl Badger", pet_guard "Heart Hedgehog", pet_focus "Zen Panda",
pet_vault "Vault Hamster". Pass cards for the three existing passes take the pet name and art in the game; their
dashboard names change only with Q12.

**Events** (`Names.events`, `{slot}` filled by the client from ids through the skin; player names are display names):
- titanSoon "A TITAN is coming to {zone}!"
- titanHere "A TITAN {creature} appeared in {zone}!"
- titanBeaten "{player} beat the TITAN {creature}!"
- titanMore "+{count} more beat the TITAN!"
- titanLeaving "The TITAN leaves in {seconds}s!"
- titanGone "The TITAN {creature} has left."
- rushStart "RARE RUSH in {zone} for {minutes} minutes!"
- rushEnd "Rare Rush in {zone} is over."
- titanBeatenGlobal "{player} beat a TITAN {creature} in another server!" (M5)
- visitor tag: "FROM {zone}"; odds card headings: "From this zone", "From lower zones", "From higher zones", "Details".

## Patterns applied and suggestions
- Applied: `sources-sinks-and-expected-value.md` (docs; economy sheet, EV per visit, every source checked for repeats),
  `paid-random-items-show-odds-before-purchase.md` (docs; why pets are passes, why no paid luck),
  `pass-for-permanent-product-for-repeatable.md` (docs; pets as passes), `offer-at-the-point-of-need.md` (docs; 5.5),
  `developer-run-live-events.md` (multi-source; Titan Hour, M5), `world-labels-shrink-with-distance` (team rule; tags).
- **Suggestions from the vault (optional, not in this design; the manager picks):**
  - A Server Boost product (one buyer, everyone gets 2x cash for 15 minutes, buyer named): `server-wide-boost-one-buyer-everyone-benefits.md`, **unverified**. Would add a repeat product to replace the shields' slot.
  - A Titan summon product (R$, spawns a Titan in your zone now, not random): no pattern, **unverified**; it would also be a repeat product.
  - A layered reveal when a Titan or a higher-zone visitor is beaten: `reveal-in-layers-dim-hero-burst-caption-send-home.md`, **unverified**.

## What only the playtest settles
1. Do the visitors feel exciting or like clutter? (Count how often a visitor is fought vs walked past.)
2. Does a roaming boss make finding and starting a fight harder on a phone?
3. Do the upgrades feel worth buying at each stage, or does cash still pile up after minute 30?
4. Does the Titan pull everyone into one zone, and does its 5 minutes feel long enough?
5. Is the late game (zones 5 and 6) too quick now?

## Not in this task
Code, Config edits, art, the walk cycle and auras (F2 to F4), the game page rewrite.
