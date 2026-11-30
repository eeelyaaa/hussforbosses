# M6 design: the day-7 special, hit weight, the bag chain, selling (M6-GD-1)

Game-designer, 2026-11-29 (opus). Plan row M6-GD-1 in `m6-plan.md`; rules `m6-common.md`. Paper only: no code edited,
nothing ran in Studio. Units follow `Config/Feel.lua`: studs, degrees, seconds, 0..1 shares. Every block in section 5 is
Config-ready; the tech-lead (CT-1) places the keys, FE-1 / AU-1 / D7-1 read them.

The manager's words this answers (decisions.md, M5 playtest feedback, 2026-11-29):
- N7 "the day 7 boss should be something unique and crazy. not just the basic frog"
- N15 "bosses hitting you should have more intense effect than a glass sound. especially those that are bigger than
  you/more rare."
- N10 "would be nice if the punching bag had a 'hit' effect on it. and maybe small shake when hit with each huss. and
  chained husses you know amplify the effect"
- N12 "is there no way to sell a boss?"

Why the manager saw a frog on day 7: today's day-7 card gives the Epic (tier 4) of the player's best zone, and 30 of
the 36 creatures are still stand-ins drawn with the frog model (N11). So the reward was a real Epic that looked like
the starter boss.

---

## 1. The day-7 special (N7)

### 1.1 Three concepts (all one-offs, never in a zone pool)
| | Concept | The crazy part | Read at 64 px |
|---|---|---|---|
| **A (default)** | **Champ Roo**, a boxing kangaroo champion with a little joey (**Lil Jab**) in its pouch who boxes too | Two boxers in one creature: the big one throws hooks, and the joey pops out of the pouch and throws its own tiny "huss huss huss" | Upright kangaroo, a long thick tail, two huge red gloves, a small head poking out of the belly |
| B | **Boombox Kong**, a gorilla whose chest is a speaker box and whose fists are subwoofers | The speaker cones pump to the music, and its fists boom | A wide ape with a square chest and two round-faced fists |
| C | **Jackpot Mimic**, a living delivery crate with teeth, stud-gold fists and coin eyes | It arrives at the delivery crate as the crate | A box with a mouth and two fists |

**TEAM CALL M6-GD1-1: Champ Roo (A) is the default.** It is the only one of the three that is about punching, which is
the game, and Lil Jab's three jabs match the manager's "huss huss huss". Its silhouette is like none of the 36. B
leans on music the game doesn't have yet, and C copies the crate the reward already lands in, so it would read as
the crate, not as a boss. The art director may still swap to B or C if A fails the 64-px silhouette test. This is
logged so the manager can overrule it after seeing renders.

### 1.2 Champ Roo, the numbers
| Field | Value |
|---|---|
| Id | `Ids.SPECIAL = "sp_champ"` (CT-1 may pick the string). It is **not** in `ROLLABLE`, any `ZONE_MIX`, the spin, Rare Rush, Titan, the Starter Pack or any zone card's odds |
| Rarity key | `special`, a seventh rarity key used only by this creature. Its chip word is "SPECIAL". Its chip colour is a skin token the art director picks (not one of the six tier hexes; gold with an ink outline is my suggestion) |
| Tier for sizing and the tier rules | treated as **Legendary-sized** for the model (glow share up to 10%, triangle budget 4,000). It gets its own aura, not the Legendary one (below) |
| Height on a spot | **9 studs**, between Epic (8) and Legendary (11), so it stands out on a row of Epics without being taller than a Legendary. sizeRatio 9 / 5 = 1.8 |
| Body type | new **"boxer"** idle (upright, bounces on its feet at 2 Hz, tail as a third leg). It is never fought, so it needs no 11-move set. It needs the idle, a celebration and the joey jab (below) |
| Moving groups | `Body` (with the tail), `Head`, `FistL`, `FistR`, `Sig` = **Lil Jab** (the joey, with its own two tiny gloves built into the group) |
| Income | **like an Epic of your best zone, live:** base income = `Config.Zones.INCOME[z<B>_t4]` x `Rewards.DAY7.INCOME_MULT` (1.0), where **B = the highest zone among the owner's OTHER placed bosses** (specials don't count; zone 1 if none). Levels, rebirth multiplier, 2x Cash and pets apply as for every boss |
| Upgrade cost | the usual `30 x base x 1.3^(L-1)`, with the base read now (so it changes with B) |
| Sell value | the usual 20 x current income (section 4) |
| Rebirth | **Kept, like a bought boss:** re-placed lowest spot first at its level, pad cash 0. Its income then follows B, so right after a rebirth it earns a zone-1 Epic (or what the kept bought bosses lift it to) and grows back as zones are re-placed |
| How many | one per daily cycle (each 7th claim). Copies stack, with no cap (see 1.5) |
| Look brief | section 1.4 |

**Why "best zone, live" rather than fixed at the claim (TEAM CALL M6-GD1-2).** A fixed zone-6 copy kept through rebirth
would earn $400K/s x 1.5 = $600K/s in a restart where zone 1 to 3 bosses earn $1 to $5,000/s. That is about 21 times
the paper's minute-30 income ($27.7K/s, `m5-economy.md` s2), so it would skip the rebirth climb. A live B gives the
same money as the M5 day-7 Epic while the player is in their best zone, which is what `m5-economy.md` s8 already
priced ("The day 7 Epic of zone 6 now earns $400K/s"). After a rebirth it drops to the run's own level, so keeping it
costs the economy nothing. It also gives the special something no other boss has: **it grows with you.** The panel
says so (1.3).

**Arithmetic (level 1, no rebirth, no passes):**
| Player's best placed zone B | Champ Roo $/s | Same as the M5 day-7 Epic? | Upgrade to L2 | Sell at L1 |
|---|---|---|---|---|
| 1 | 8 | yes | $240 | $160 |
| 2 | 80 | yes | $2,400 | $1,600 |
| 3 | 680 | yes | $20,400 | $13,600 |
| 4 | 5,800 | yes | $174,000 | $116,000 |
| 5 | 50,000 | yes | $1.5M | $1.0M |
| 6 | 400,000 | yes | $12M | $8M |

A week-1 player (zones 1 to 3 in the paper's first hour) gets $8 to $680/s: a strong Epic, not a jump. The day-7 cash
part (30 min of income, at least $5,000) is unchanged.

**What differs from M5 (said once):** M5's day-7 Epic resets at rebirth, and the special doesn't. Because its income
follows B, that changes no number in the paper model (the model has no rebirth). It is UNVERIFIED in play until
`/retro` reads rebirth players.

**Data and code notes for CT-1 / D7-1 (numbers only, no code from me):**
- The boss record is the usual one (`creatureId = Ids.SPECIAL`, `level`, `uid`, no `bought`). It needs no new save
  field, because B is read from `p.bosses`.
- `Income.perSecond(creatureId, level, variant)` has no owner today. The special needs B, so either a 4th argument
  (`bestZone`) passed by every caller that has the profile (Base, Rewards' income measure, Offline), or one helper
  `Income.baseFor(p, b)` that all of them use. That is the tech-lead's call.
- **Pad accrual must be settled before B changes** (placing, picking up, swapping or selling a boss from a higher zone
  changes the special's rate). Settle the special's pad at the old rate, then switch. This is the M5 lesson in
  `vault/inbox/notes/2026-11-28-settle-accruals-before-rate-or-cap-upgrades.md`.
- Offline earnings use the B at logout.
- `Rewards.DAILY[7]`: `kind = "boss"` becomes `kind = "special"` (add it to `Ids.DAILY_KINDS`), granting
  `Ids.SPECIAL` to the crate plus the cash, in the claim's one write. The once-per-cycle guard is the daily track's own
  (`nextIndex` / `lastDay`).

### 1.3 How the day-7 card, the claim and the base show it
| Where | What |
|---|---|
| Rewards screen, day-7 card (days 1 to 6 too, so it's a goal all week) | Champ Roo's portrait, larger than the other cards' icons (the card is the track's last and widest), the SPECIAL chip, the name, and "+ cash". Before the portrait exists: the drawn model in a ViewportFrame (UI-0's reveal fallback), never an empty frame. The `HFB_Day7Show` hook forces it |
| Day-7 days-left line | "Champ Roo in N days" under the track (the short-term goal, shown from day 1) |
| The claim | the rarity reveal in its special form: the card flips to the SPECIAL chip colour, Lil Jab pops out and jabs three times on the card (3 x 0.12 s), then the `rarityReveal` haptic and a `special_reveal` stinger (AU key). The toast says "Champ Roo is at your crate" |
| The crate | the usual crate, with the special's aura already on it so it's seen from the plot gate |
| On a spot (idle) | the boxer bounce. **Lil Jab jabs every 12 s** (three jabs, 0.12 s each, out of the pouch and back, Sig group, plus a soft `bag_hit_chain` tap at -14 dB, owner only, within 40 studs) |
| On a spot (its trick) | **The victory cheer:** when its owner beats any boss, Champ Roo jumps (1.5 studs, 0.35 s), punches up with both gloves, and the spot throws 24 confetti cubes. At most once per 10 s. Other players at the bases see it, so beating a boss shows on your plot |
| Aura | its own: **8 cubes** in the SPECIAL colour and Huss red, orbiting in hard 45 degree steps, one step each 0.25 s (style guide 7: hard steps, no soft glow). It counts against "at most 3 live emitters an area" (M6-PL-3) as one |
| Panel (Boss panel) | the usual rows, plus one line: "Earns like an Epic of Zone B, your best zone. Grows when you place a boss from a further zone." |
| Name tag over the spot | name, SPECIAL chip, level (the N5 level label BUG is building) |

**In a fight:** it has none. It is never rolled and never fought, and it isn't a pet. Its fight-related trait is the
victory cheer above. If a test hook ever puts it in a fight, it weighs 2 by the rule in section 2.

### 1.4 Look brief for the art director (CR-A1), Brick Brawl voxel
- **Built like the other 36:** cubes only, the thin dark cube edges, no studs, no curves. About 31 cubes tall at about
  0.29 studs (9 studs). Matte, with glow up to 10%.
- **Body:** warm sandy-orange fur in two close shades scattered cube by cube, and a cream belly and pouch. The tail is
  thick and stepped, as long as the body is tall, and rests on the ground behind as a third foot.
- **Head:** about a third of the height. Tall upright ears (3 cubes wide, 7 tall) with pink insides. The face as the
  creature rule says: two big white eyes with ink pupils, a stepped angry-confident brow, an open grin with square
  white teeth. A champion's **headband** in Huss red across the brow.
- **Fists:** two **oversized boxing gloves in Huss red** (bag red, "red means punch here") with a white cuff band.
  Each glove is about the width of the head, the biggest of any creature's fists against its body.
- **Signature (Sig), Lil Jab:** the joey, about 7 cubes tall, in the pouch: the same fur, its own tiny red gloves and
  red headband, and a determined little face (eyes 3 x 3 cubes). It's the cutest thing on the base, and the part
  that moves most.
- **Champion detail:** a gold **champion belt** across the waist with a square plate (a single fist icon in cubes, no
  letters). The plate and the eyes' highlights are its only glow (Neon gold, inside 10%).
- **Never:** no letters or numbers, no real brand or known boxing character, and it mustn't resemble any known
  kangaroo character. The six's proportions and face rules hold.
- Portrait 512 and icon 128 from the modeler's renders. The portrait shows Lil Jab mid-jab.

### 1.5 Assumptions, and what only the playtest can settle
- Specials stack without a cap: a player gets one per 7 claimed days, and each earns as one Epic of their best zone. A
  base of 10 to 17 bosses with 4 specials after a month is generous, not breaking. `/retro` should watch the share of
  income from specials at day 28 (more than 40% means a cap of 3 placed is needed; that is the lever).
- Does a second Champ Roo in week 2 feel like a reward or a duplicate? (Playtest Q-M6-GD-1.) The lever is a second
  special design for even weeks, which the manager decides.
- Does "grows with you" read on the panel? (Q-M6-GD-2.)

---

## 2. Hit weight: how hard a boss hit lands on you (N15)

### 2.1 One weight, 1 to 4 (TEAM CALL M6-GD1-3; M6-PL-7)
```
sizeRatio = H / AVATAR_H                    H = the attacking boss's height in studs as it stands in the fight
                                            (the tier table: 4, 5, 6.5, 8, 11, 14; x Titan SCALE 1.3), AVATAR_H = 5
sizeStep  = 0 if sizeRatio < 1.2;  1 if < 2.0;  2 otherwise
rareStep  = 1 if rarity is mythic, else 0
titanStep = 1 if variant == "titan", else 0
weight    = clamp(1 + sizeStep + rareStep + titanStep, 1, 4)
```
Use the fixed AVATAR_H, not the real character's height: avatars differ, and the same boss should always hit the
same.

| Boss | H | sizeRatio | Weight |
|---|---|---|---|
| Bag boss `z1_t0` (Starter) | 4 | 0.8 | 1 |
| Common | 4 | 0.8 | 1 |
| Uncommon | 5 | 1.0 | 1 |
| Rare | 6.5 | 1.3 | 2 |
| Epic | 8 | 1.6 | 2 |
| Legendary | 11 | 2.2 | 3 |
| Mythic | 14 | 2.8 | 4 |
| Titan (tiers 4 to 6 only) | 10.4 / 14.3 / 18.2 | 2.1 / 2.9 / 3.6 | 4 |
| Champ Roo (never fought; for a hook only) | 9 | 1.8 | 2 |

So weight goes up with size and rarity together ("bigger than you / more rare"), and every Titan hits hardest.
`HFB_HitWeight` forces a weight for checks.

### 2.2 The table (one row per weight, read by FE-1 for feel and AU-1 for sound)
This replaces the `playerHit` / `hit` rows' values. Weight 1 is today's hit trimmed slightly, and weight 4 is clearly
heavy. Shake amplitude is `trauma^2 x SHAKE.MAX_POS (0.55)`, and it lasts `trauma / SHAKE.DECAY (1.8)` seconds (the
existing trauma model, unchanged).

| | Weight 1 | Weight 2 | Weight 3 | Weight 4 | Phone-safe cap (existing Config) |
|---|---|---|---|---|---|
| trauma | 0.55 | 0.68 | 0.82 | 0.95 | `SHAKE.MAX_TRAUMA` 1 |
| = shake amplitude, studs / lasts, s | 0.17 / 0.31 | 0.25 / 0.38 | 0.37 / 0.46 | 0.50 / 0.53 | `MAX_POS` 0.55 |
| hit stop, s (local tracks only) | 0 | 0.04 | 0.07 | 0.10 | `HITSTOP.MAX_S` 0.16; `MIN_GAP_S` 0.25 |
| camera kick `dir`, studs, away from the boss | 0.35 | 0.42 | 0.50 | 0.58 | `MAX_DIR` 0.6 |
| camera punch { pos, up, pitch, roll, dur } | -0.20, -0.08, 0.7, 0, 0.14 | -0.26, -0.10, 1.0, 0.3, 0.16 | -0.34, -0.14, 1.5, 0.6, 0.20 | -0.45, -0.20, 2.2, 1.0, 0.24 | `PUNCH.MAX_POS` 0.8, `MAX_ANGLE` 3 |
| red edge flash { alpha, dur } (edges only, never full screen) | 0.50, 0.30 | 0.56, 0.32 | 0.62, 0.36 | 0.68, 0.40 | `OVERLAY.MIN_GAP_S` 0.34 (under 3 a second) |
| desaturate | yes | yes | yes | yes, and DESAT -0.7 | `DESAT_S` 0.28 |
| knock-back: the avatar slides back, studs over 0.15 s | 0 | 0.5 | 1.0 | 1.5 | never past the fight pad's ring (below) |
| avatar flinch | the M5 flinch | flinch | flinch + a knee dip 0.3 studs | stagger: knee dip 0.5 studs, 0.25 s | |
| ground dust at the feet / cube debris | 0 / 0 | 4 / 0 | 8 / 4 | 12 / 10 | `PARTICLES.MAX_HIT` 24 per hit |
| haptic { strength, dur, kind } | 0.8, 0.14, GameplayExplosion | 0.9, 0.16, same | 1.0, 0.20, same | 1.0, 0.25, same | strength 1 |
| **sound layers** (count) | 1 | 2 | 3 | 4 | |
| sound key / layer names | `hit_weight1`: body thud | `hit_weight2`: thud + low punch | `hit_weight3`: thud + low punch + cube debris | `hit_weight4`: thud + sub boom + cube debris + ground rumble tail (about 0.8 s) | |
| level, dB (from the mix's hit level) | -6 | -4 | -2 | 0 | never clips: AU-1 measures the peak |
| music duck, dB / s | none | none | -3 / 0.35 | -5 / 0.5 | |

**Rules with the table:**
- **The glassy sound stops being the hit.** It is the heart's shatter that plays on this event today (`heart_break` /
  `heart_lost` in `Controllers/Audio`; AU-0 confirms the exact key). The weight layers lead, and the heart sound
  stays only as a small top layer at **-12 dB** under them, because a lost heart still has to be heard.
- **The last heart** plays its weight's row plus `lastHeart`'s own pulse and heartbeat, with
  trauma = max(row, 0.8) and edge alpha = max(row, 0.7). The last heart is never lighter than a weight-3 hit.
- **Knock-back is client-only and bounded.** The slide is the local character's own move (the client owns its
  character). It is clamped so the root never ends further from the boss than the fight's start gap
  + 1.5 studs, and never off the fight pad's ring. If the fight locks the root, the slide becomes extra camera `dir`
  only (+0.1 studs a weight above 1, still under `MAX_DIR`). The server never reads it.
- **Watchers** (another player within 40 studs of the impact): the boss `impact` event at the weight's dust and debris,
  trauma x 0.25 (w4: 0.24), no hit stop, edge, haptic or knock-back. Sound is the same layers at 3D distance.
- **Reduced motion**: follow the existing Config (`SHAKE.REDUCED_MULT` 0 today, `HITSTOP.REDUCED` false, overlays
  x `REDUCED_ALPHA_MULT`), and drop the knock-back and the knee dip. The plan's FE-1 row says "halves shake"; the
  M3 Config says 0. I left the M3 value in place and FE-1 may raise it to 0.5: either is safe.
- The info fields on the event (CT-1): `weight`, `tier`, `rarity`, `sizeRatio`, `titan`.

---

## 3. The punching bag answers every huss, and chains amplify it (N10)

### 3.1 What each beat does (on top of today's `Feel.BAG` tilt, squash and dust, which stay)
A burst is three beats (huss huss huss). Its grade is set at release: **tap**, **near** or **perfect** (`hussTap`,
`hussNear`, `hussThree`). The numbers below are for **beat 3** at chain 1. Beats 1 and 2 are x 0.5 and x 0.75.

| Per beat | Tap | Near | Perfect | Cap after the chain (3.2) |
|---|---|---|---|---|
| hit flash: the bag's Highlight fill, white, alpha, 0.08 s (in 0.02, out 0.06) | 0.35 | 0.50 | 0.70 | 0.85 |
| bag shake: position jitter, studs, 22 Hz, linear fade over 0.12 s | 0.06 | 0.10 | 0.16 | 0.28 |
| swing: pendulum impulse on the gallows, degrees, away from the avatar | 4 | 7 | 11 | swing total **18** |
| dust (today's `DUST` 2 / 3 / 4 by beat stays; extra by grade) | +0 | +1 | +2, and 4 cubes | 8 per beat on one bag |
| camera trauma (own bag only) | 0 | 0 | 0.12 (today's `bagHitBig`, beat 3 only) | 0.20 |

**The pendulum:** period 1.1 s, damping so a swing halves in 0.6 s (exp(-1.155 t)). Impulses add to the current swing,
and the total angle is clamped to 18 degrees. The bag's squash and tilt recoil (0.14 s) play on top.

### 3.2 The chain
```
chain     +1 for each burst that lands (tap, near or perfect) within CHAIN_WINDOW_S of the last one landing
          a miss (hussOver), leaving the bag (FIND_RADIUS), or a fight starting resets it to 0
decay     no burst for CHAIN_WINDOW_S (2.0 s) -> chain drops by 1 every DECAY_STEP_S (0.5 s), not straight to 0
amp       = 1 + STEP x (min(chain, CAP) - 1)      STEP 0.15, CAP 6 -> amp 1.00, 1.15, 1.30, 1.45, 1.60, 1.75 (held)
applies   flash alpha, shake, swing impulse, extra dust, camera trauma are x amp, then each is capped (3.1)
sound     bag_hit_chain layers: chain 1-2: 1 layer, 3-4: 2, 5+: 3; pitch +2% per chain step to +10%
```
**Arithmetic at the cap (chain 6, amp 1.75, beat 3):**
- Perfect: flash 0.70 x 1.75 = 1.23, capped at 0.85. Shake 0.28 (at the cap). Swing impulse 19.3, capped at a total
  of 18. Trauma 0.21, capped at 0.20.
- Near: flash 0.85 (capped), shake 0.175, swing 12.3.
- Tap: flash 0.61, shake 0.105, swing 7.0.

So the most a chain can do is the cap. A perfect chain swings the bag hard, while a tap chain still clearly
grows (tap at chain 6 is about a near at chain 1).

**Burst cadence check:** a full burst at Speed 1 is about 1 s from tap to beat 3. A player tapping on each ring keeps
the chain inside the 2.0 s window. At Speed 10 the bursts come faster, and the chain reaches the cap in 6 bursts
either way.

**Auto Punch:** its bursts chain too, but their amp is capped at **1.30** (chain 3), so an idle player's bag isn't at
full shake for hours. The cosmetic amp is the only thing the chain changes: no Power, cash or grade comes from it.

**Other players' bags:** flash, shake and swing are seen at 3D distance within 60 studs. They have no camera trauma or
haptic, and their sound plays only within 40 studs. `HFB_BagChain` forces a chain value for checks.

---

## 4. Selling a boss (N12)

**What exists (read, not edited):** `Systems/Base.lua` has `trySell` (the carried boss, inside your own plot) and,
since BUG's M6 work, `trySellPlaced(spotIndex, sure)`: sell a placed boss from its panel. Value =
`Config.Base.SELL_MULT` (20) x the boss's income per second at its level x `Income.mult` (rebirth and passes),
computed by the server. Its pad cash is paid out with the sale in the same write. A bought or Titan boss needs
`sure = true`. **The value rule stays as the brief's system 7 says (20 x current income).** I add no new number to it.

**The confirm rule (anti-mistake), for BUG's panel:**
| Boss | Confirm |
|---|---|
| Ordinary | SELL turns into **"SELL FOR $X?"** for 3 s, and a second tap sells. A tap anywhere else, or 3 s passing, cancels. The first tap never sells |
| **Precious**: bought, Titan, **the special (`Ids.SPECIAL`)**, **level 5 or more**, or **the highest earner among your placed bosses** | a confirm card: portrait, name, "Earns $Y/s. Sell for $X once?", and a **hold-to-sell** button (0.8 s fill). The client sends `sure = true` only from it. **The server's `precious` test adds the special, level >= 5 and the top earner** to the bought and Titan rule it has |
| Last boss on the base | the precious card too (selling it stops all income) |
| Tutorial not done | refused, as built |

The sale answers with the cash pop (`incomeCollect`'s coins x 2), a `sell` sound, and the boss poofs in cubes.

**Said once, with the source:** 20 x income repays little of an upgraded boss. A level-10 Chomp Frog has had about $960 of
upgrades (`30 x 1 x (1.3^9 - 1) / 0.3`) and sells for $65 (20 x 3.25). That is why level 5 and up gets the strong
confirm, and why the confirm card states the value. If the manager wants sales to refund part of the upgrades, that's
a new economy rule for them to decide. It is not built here.

---

## 5. Config-ready blocks (CT-1 places them; names may be renamed, values may not)
```lua
-- Config/Rewards.lua (M6-GD-1, m6-design.md s1)
Rewards.DAILY[7] = { kind = "special", minutes = 30, min = 5000 } -- Ids.SPECIAL to the crate + the cash
Rewards.DAY7 = {
	INCOME_TIER = 4, -- earns like this tier ...
	INCOME_MULT = 1.0, -- ... x this, of B = the highest zone among the owner's other placed bosses (1 if none)
	KEEP_ON_REBIRTH = true, -- re-placed like a bought boss; its income follows B
	HEIGHT = 9, -- studs on a spot
	JAB_EVERY_S = 12, JAB_S = 0.12, JAB_COUNT = 3, JAB_SOUND_DB = -14, JAB_HEAR_STUDS = 40,
	CHEER_GAP_S = 10, CHEER_JUMP = 1.5, CHEER_S = 0.35, CHEER_CONFETTI = 24,
	AURA_CUBES = 8, AURA_STEP_DEG = 45, AURA_STEP_S = 0.25,
}

-- Config/Feel.lua (M6-GD-1, m6-design.md s2)
Feel.HIT_WEIGHT = {
	AVATAR_H = 5,
	SIZE_STEPS = { 1.2, 2.0 }, -- sizeRatio at or over each adds 1
	RARE_STEP = { mythic = 1 },
	TITAN_STEP = 1,
	WATCH_STUDS = 40, WATCH_TRAUMA_MULT = 0.25,
	HEART_SOUND_DB = -12, -- the old heart sound under the weight layers
	LAST_HEART_MIN = { trauma = 0.8, edgeAlpha = 0.7 },
	SLIDE_S = 0.15, SLIDE_MAX_EXTRA = 1.5, -- root never past the start gap + this
	ROWS = {
		[1] = { trauma = 0.55, hitStop = 0, dir = 0.35, punch = { pos = -0.20, up = -0.08, pitch = 0.7, roll = 0, dur = 0.14 }, edge = { color = "hit", alpha = 0.50, dur = 0.30 }, desat = -0.55, slide = 0, dip = 0, dust = 0, cubes = 0, haptic = { strength = 0.8, dur = 0.14, kind = "GameplayExplosion" }, layers = 1, db = -6, duck = nil },
		[2] = { trauma = 0.68, hitStop = 0.04, dir = 0.42, punch = { pos = -0.26, up = -0.10, pitch = 1.0, roll = 0.3, dur = 0.16 }, edge = { color = "hit", alpha = 0.56, dur = 0.32 }, desat = -0.55, slide = 0.5, dip = 0, dust = 4, cubes = 0, haptic = { strength = 0.9, dur = 0.16, kind = "GameplayExplosion" }, layers = 2, db = -4, duck = nil },
		[3] = { trauma = 0.82, hitStop = 0.07, dir = 0.50, punch = { pos = -0.34, up = -0.14, pitch = 1.5, roll = 0.6, dur = 0.20 }, edge = { color = "hit", alpha = 0.62, dur = 0.36 }, desat = -0.55, slide = 1.0, dip = 0.3, dust = 8, cubes = 4, haptic = { strength = 1.0, dur = 0.20, kind = "GameplayExplosion" }, layers = 3, db = -2, duck = { db = -3, s = 0.35 } },
		[4] = { trauma = 0.95, hitStop = 0.10, dir = 0.58, punch = { pos = -0.45, up = -0.20, pitch = 2.2, roll = 1.0, dur = 0.24 }, edge = { color = "hit", alpha = 0.68, dur = 0.40 }, desat = -0.70, slide = 1.5, dip = 0.5, dust = 12, cubes = 10, haptic = { strength = 1.0, dur = 0.25, kind = "GameplayExplosion" }, layers = 4, db = 0, duck = { db = -5, s = 0.5 } },
	},
}

-- Config/Feel.lua (M6-GD-1, m6-design.md s3)
Feel.BAG_HIT = {
	BEAT_MULT = { 0.5, 0.75, 1.0 },
	FLASH_S = 0.08, FLASH_IN_S = 0.02,
	GRADE = { -- beat 3, chain 1
		tap = { flash = 0.35, shake = 0.06, swing = 4, dust = 0, cubes = 0, trauma = 0 },
		near = { flash = 0.50, shake = 0.10, swing = 7, dust = 1, cubes = 0, trauma = 0 },
		perfect = { flash = 0.70, shake = 0.16, swing = 11, dust = 2, cubes = 4, trauma = 0.12 },
	},
	SHAKE_HZ = 22, SHAKE_S = 0.12,
	SWING = { PERIOD_S = 1.1, HALF_S = 0.6, MAX_DEG = 18 },
	CAPS = { flash = 0.85, shake = 0.28, dustPerBeat = 8, trauma = 0.20 },
	OTHERS_STUDS = 60, OTHERS_SOUND_STUDS = 40,
}
Feel.BAG_CHAIN = {
	WINDOW_S = 2.0, DECAY_STEP_S = 0.5,
	STEP = 0.15, CAP = 6, -- amp 1.75 at the cap
	AUTO_CAP_AMP = 1.30,
	SOUND_LAYERS = { { 1, 2, 1 }, { 3, 4, 2 }, { 5, math.huge, 3 } }, -- chain from, to, layers
	SOUND_PITCH_STEP = 0.02, SOUND_PITCH_MAX = 0.10,
}

-- Config/Base.lua (M6-GD-1, m6-design.md s4): numbers for BUG's confirm
Base.SELL_CONFIRM_S = 3 -- the "SELL FOR $X?" second tap window
Base.SELL_HOLD_S = 0.8 -- hold-to-sell on the precious card
Base.SELL_PRECIOUS_LEVEL = 5 -- level at or over this is precious
```

## 6. Playtest questions for the manager
1. Does Champ Roo read as "unique and crazy" next to the 36? (renders first, then in play)
2. Weight 4 (a Mythic or a Titan hitting you): heavy enough, or too much on a phone? Does weight 1 still feel like a hit?
3. Does the bag chain feel like it builds? Is the cap (about 6 bursts in) too soon or too late?
4. Selling: is the two-tap SELL safe enough for ordinary bosses?

## 7. Patterns applied
- `vault/patterns/feedback-on-every-action.md` (docs, promoted): every huss and every hit answers back with motion,
  sound and haptics, scaled by importance, inside phone-safe caps.
- `vault/patterns/earn-the-return-without-manufactured-loss.md` (multi-source): the weekly gift is kept through
  rebirth, with no manufactured loss, and income follows B so it doesn't skip the climb.
- `vault/patterns/sources-sinks-and-expected-value.md` (docs): the special's income and sale checked against the M5
  sheet.
- Suggestions from the vault: none. Everything above is what the manager asked for.
