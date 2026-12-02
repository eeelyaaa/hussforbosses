# First rebirth pacing (PACE-1, game-designer, 2026-12-01)

**Answer.** With every bag track maxed, 10M Power is about **2 minutes** of punching (1 minute with a 2x Power boost). But maxing them costs about **$513 billion**, which no player has before the first rebirth. On the realistic path (buying upgrades as they become affordable), the paper model reaches 10M after **about 65 minutes of play**. A real new player on a phone probably takes **about 1 h 50 to 3 h 15**.
**Is "a little long" fair?** Against the brief's own target (3 to 4 h), no: the game is on target or ahead of it. Against your feel it may be, and nothing in the vault argues either way. The vault has **no first-rebirth timing benchmark** (searched `vault/patterns/INDEX.md`), so any target is a choice.
**The 10M threshold controls less than it looks.** Power grows by about x1.35 per Strength level, so the last stretch goes fast: in the model, 2M to 10M is only the final 18 of 65 minutes. The climb through the zones (cash, then Strength) is most of the time.
**Recommendation:** lower **only the first** rebirth to **3M** (`Config.Rebirth.REQUIRED[1] = 3e6`). In the model that is 65 to 51 min (-22%); for a real player, about 1 h 25 to 2 h 35. The player has still placed their first zone 6 boss. A full third takes two changes (see option D).

Nothing was changed. Everything here is the paper model (`tools/ptr_econ.py` plus a scratch wrapper, 30 seeds, medians), not live data. The live funnel (`Analytics` "Rebirth: Eligible" step and `FirstRebirth`) is what settles it.

## 1. From the config: Power per second and pure-punching time to 10M

Power per second on the bag = Power per burst / (ring `HOLD_T[Speed]` + burst 0.61 s) x 1.35^(Strength-1) x Strength Multiplier x boosts.
Power per burst: Good = 4, Perfect = 8, model's typical mix 6.7 (+0.04 per Steady Hands level). The brief's "typical player" is 5.4.

The bag tracks (Config.Bag, Config.Training):

| Track | Max level | What max gives | Total cost to max |
|---|---|---|---|
| Punch Strength | 30 | 1.35^29 = 6,018x Power per huss | $9.67B |
| Punch Speed | 10 | cycle 1.66 s to 1.02 s (1.63x) | $8.63M |
| Steady Hands (`focus`) | 11 | Perfect zone +30% (about +6% Power in the model) | $32.8M |
| Strength Multiplier (`mult`) | 21 | Power x2.00 | $503B |
| **All four** | | | **about $513B** |

| Setup | Power / s | 10M of pure punching | with 2x Power boost | with 2x boost + Muscle Mole (4x) |
|---|---|---|---|---|
| No upgrades (typical taps) | 4.0 | 688 h | 344 h | 172 h |
| Brief's target at rebirth: S25, V10, Steady 11, Mult x1.60 | 15,000 | 11 min | 5.6 min | 2.8 min |
| Model at rebirth: S27, V10, Steady 11, Mult x1.65 | 28,000 | 5.9 min | 3.0 min | 1.5 min |
| Strength and Speed maxed only, typical taps | 39,500 | 4.2 min | 2.1 min | 1.1 min |
| Same, Good-only taps (4 a burst) | 23,600 | 7.1 min | 3.5 min | 1.8 min |
| All four tracks maxed | 83,800 | **2.0 min** | **1.0 min** | 0.5 min |
| All maxed, every tap Perfect | 94,400 | 1.8 min | 0.9 min | 0.4 min |

**Earning the cash (model, realistic path).** Speed 10 and Steady Hands 11 are both done by about minute 45. Strength reaches 27 and the Multiplier reaches 14 (x1.65) by the 10M point. Strength 28 to 30 alone costs another $8B: about 40 more minutes of zone 6 income (about $3.6M/s). The Multiplier's last levels ($310B for level 21) take many hours, so "everything maxed" is a post-rebirth state. If you tested in Studio with the bag maxed and felt it was long, 2 to 7 minutes of tapping is the number you felt.

## 2. From the paper model: played time to first rebirth, by threshold

How the model plays: a greedy non-paying bot (no passes, no pets, no Rare Rush or Titan events). It takes the best-paying boss trip whenever one is in reach and punches the bag the rest of the time. It buys the cheapest upgrade it can afford (Strength weighted at half price). It never idles, never loses a fight, and makes no wrong turns. Playtime gifts and daily rewards are on, as live. Offline earnings are off. Sessions are 1 hour a day (continuous play gives the same within a minute; 20 min a day comes out about 10 min faster because the day's boosts arrive sooner).

| First rebirth at | Model (median, range) | Real phone player (est.) | Strength | Speed | Steady | Multiplier | Bosses placed | Best boss on base | Income/s |
|---|---|---|---|---|---|---|---|---|---|
| **10M (today)** | **65 min** (64-66) | 1 h 50 - 3 h 15 | 27 | 10 (max) | 11 (max) | 14 (x1.65) | 10 (full) | zone 6 | $3.7M |
| 7.5M | 62 min (-5%) | 1 h 45 - 3 h 05 | 27 | 10 | 11 | 14 | 10 | zone 6 | $2.9M |
| 5M | 57 min (-12%) | 1 h 35 - 2 h 50 | 24 | 10 | 11 | 13 | 10 | zone 6 | $1.9M |
| **3M** | **51 min (-22%)** | 1 h 25 - 2 h 35 | 24 | 10 | 11 | 12 | 10 | zone 6 (just: Commons start at 2.5M) | $1.1M |
| 2M | 47 min (-28%) | 1 h 20 - 2 h 20 | 22 | 10 | 11 | 12 | 10 | **zone 5**: rebirths before beating zone 6 | $0.7M |

**Real-player range (the reconciliation).** The real-player column is the model x1.7 to x3. Reasons:
- A typical phone player lands about 5.4 Power a burst, not the bot's 6.7: -20% Power at the bag.
- Real players lose fights, especially Hard and Brutal ones.
- They spend time in menus, walking, watching and idling.
- They don't shop greedily.
- Zone 6 in the model comes at about 50 min, against the brief's target of 2 h, which is the brief's own read of a person's pace (x2.4).

Things that make players faster than the model (passes, pets, Rare Rush, Titan, offline pads) are left out and narrow the range for payers. This range is an estimate, unverified.

## 3. What the threshold does after the first rebirth

- It scales. `Rebirth.REQUIRED` = 10M, 16M, 25M, 40M, 65M, 100M, 160M, 250M, 400M, 650M (10 rebirths).
- Each rebirth multiplies bag Power by (1 + n) and income by (1 + 0.5n), and adds a spot (first five). In first-rebirth Power, the 2nd to 10th rebirths need 8M, 8.3M, 10M, 13M, 16.7M, 22.9M, 31M, 44M and 65M. So rebirths 2 to 4 already come **faster** than the first, and later ones slow down. (The model doesn't rebirth, so later rebirth times are not modelled.)
- **First only, or all?** Change the first only. The complaint is the first one, and the later ones are already cheaper in real terms. With `REQUIRED[1] = 3e6`, the 2nd rebirth (16M at x2 = 8M effective) becomes the longest step until rebirth 4. That is fine: by then players have the multiplier and an extra spot. If it feels like a wall, lower `REQUIRED[2]` to 12M next.
- **Players already past the new number or already rebirthed.** Nothing is taken away. A player with 0 rebirths and Power of 3M or more sees the Rebirth tile and button go ready on their next join (the "Eligible" funnel step fires then), and keeps their Power until they choose. Players who have rebirthed keep everything: `REQUIRED[2..10]` is unchanged.

**Every place the number lives, if 10M changes:**

| Where | What to do |
|---|---|
| `src/ReplicatedStorage/Shared/Config/Rebirth.lua` `REQUIRED[1]` | the change itself |
| `src/StarterPlayer/StarterPlayerScripts/Ui/Rebirth.lua` `FALLBACK_REQUIRED` | match it (fallback only; the screen reads Config first) |
| Rebirth screen "Reach {n} Power to rebirth" (`Skins/brickbrawl/Names.lua`), tutorial T13 "Rebirth at {power}" (`Controllers/Tutorial.lua` reads `REQUIRED[1]`), the HUD bar "POWER x / y" | read Config: no edit |
| Analytics `Rebirth` funnel (`Eligible`, `Opened`, `Rebirthed`) and the `FirstRebirth` step | fire on the Config value: no edit; note the change date in the dashboard notes, because Eligible counts jump that day |
| `studio/checks/Rebirth.lua` lines 107-108 (`REQUIRED[1] == 10e6`) and 140 ("9,999,999 < 10M" refusal) | update the expectations |
| `src/ServerScriptService/Data/Migrations.lua` `V6_REBIRTH_REQUIRED` | **leave**: a frozen copy for an old save step |
| `studio/checks/SaveV6.lua` line 199 (powerBest 10,000,000) | leave (tests that frozen migration) |
| Other checks that use `REQUIRED[1]` (FirstSession, Pets, Robux, Training, UiFun) | read Config: no edit |
| `team/pack/brief.md` (lines 315, 623, 1011), `requirements/m5-design.md` T13, UI kit sample text | doc text: update the brief's table and the T13 line |

`Zones.lua` `z6_t4 = 10000000` is a boss's Power, not the rebirth: leave it.

## 4. Options to shorten the first rebirth (each is one Config change; model, 1 h a day)

| Option | Change | Model to 10M-equivalent rebirth | Real player (est.) | Side effect |
|---|---|---|---|---|
| A. Lower the first threshold | `Rebirth.REQUIRED[1]` 10e6 to **3e6** | 65 to **51 min (-22%)** | 1 h 50-3 h 15 to 1 h 25-2 h 35 | Only the first rebirth moves. The zone 6 bosses above Common (4M to 22.5M) are left for after it. The 2nd rebirth becomes the longest early step. 2e6 gives -28% but rebirths before zone 6. |
| B. Steeper Strength curve | `Bag.STRENGTH_VALUE` base 1.35 to **1.40** | 65 to 53 min (-18%) | about 1 h 30-2 h 40 | The whole game speeds up: every zone arrives earlier (2M at 38 min, not 47), max Power becomes x17,500, not x6,000, every later rebirth gets faster, and the brief's zone targets and fight-window table (`m3-release-huss-numbers.md`) shift. The biggest ripple of the three. |
| C. Cheaper Strength | `Bag.STRENGTH_COST` x**0.5** (every level) | 65 to 57 min (-12%); x0.33 gives 53 min (-18%) | about 1 h 40-2 h 50 | A cash sink halves. Strength's upgrade moments come closer together, and cash piles up for boss upgrades and the other tracks. The rest of the game is a little faster. |
| D. (two changes) A + C | `REQUIRED[1]` 3e6 and Strength costs x0.5 | 65 to **44 min (-32%)**, measured (the x0.5 run's 3M point) | about 1 h 15-2 h 10 | Both side effects above. |
| (for scale) More boss income | all boss income x1.5 | 65 to 61 min (-6%) | | A weak lever: the bag, not cash, is the slow part at the end |

**The single number that controls it most:** Strength's per-level gain (1.35), weighed against the zones' x10 Power steps. That decides how fast a player climbs every zone. The threshold only trims the tail, and income barely moves it.

**Recommendation: option A at 3M, first rebirth only.**
- It is the manager's own lever ("maybe 10m is too much").
- It is one value.
- It touches nothing else.
- It keeps the first rebirth after the first zone 6 boss.
- A real player saves about 25 to 40 minutes.
- If the live funnel then still shows players stopping before it, add C.
