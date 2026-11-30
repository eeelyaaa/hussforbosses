# M6 contract (M6-CT-1, tech-lead, 2026-11-29)

The contract in code for M6 wave 1 (plan `m6-plan.md`, W0 row M6-CT-1; hot-file table W0 column). Numbers: `m6-design.md`
(**GD**, GD-1) verbatim, `m6-sound-map.md` (**SM**, AU-0), uploads `verification/m6-uploads-1.md`, creature batch A
`m6-creatures-a.md` (**CA**), HUD `m6-hud.md` (UI-0), audit A4 `audits/m6-audit.md`. Format as `m5-contract.md`.
After this wave `Ids.lua`, `Config/init.lua`, `TestHooks.lua` + `test-hooks.md`, `Net.lua`, `Names`, `Tokens` belong to
the wave gate (G1); a task that needs a change there lists the exact line in its evidence. Check: `studio/checks/ContractM6.lua`
(edit mode, G1 runs it). Every stub is inert: nothing reads the new blocks until its W1 owner lands, so the place plays as
before (one exception, by design: saves are v5, a no-op step).

## 0. Save shape (v4 -> v5, audit A4)
- `Schema.VERSION` **4 -> 5**, `DEFAULTS.version` 5. `Migrations.steps[4]` is a **no-op** (returns the record): no key is
  added, renamed or dropped. Why the bump: a record that may hold `Ids.SPECIAL` is written as v5, so a v4 server (rolling
  update, a place rollback) answers `newer` (temp profile, never written) instead of `invalid` (its `parseCreature` does not
  know the id). TEAM CALL M6-CT1-2.
- The special needs no new save field: a boss row is the usual `{ uid, creatureId = "sp_champ", level, spot, padCash,
  padStamp }` (no `bought`); its B is read from `p.bosses` (GD s1.2). `Schema.validate` goes through `Ids.parseCreature`,
  which now answers for it (bosses and crate). An unknown id (`sp_fake`) is still refused.
- Checks made version-relative (they pinned 4): `ContractM5` E1/E5/E7, `Saving` phase c (`steps[1..V-1]`), `MigrateV3`.
- Rollback line for `manager-todo` before the release: a place rolled back to pre-M6 code puts every v5 player on a temp
  profile until the M6 code is back; nothing is lost or overwritten.

## 1. Remotes (`Shared/Net.lua`, the separate M6 block after `FAMILY_COUNT`)
**No new remote, no new family** (17). Hit weight, bag chain and music area are client-only: the client already has the fight
boss model's `CreatureId` / `Variant` attributes, the bag beats and `ZoneLighting`'s zone. Two payloads grow (appended in the
M6 block so the data-engineer's `Shop.Prices` edit above stays apart):
| Remote | Grows | Sender |
|---|---|---|
| `Rewards.Quote` | once `Config.Rewards.DAY7.LIVE`: `cards[7] = { kind = 'special', creatureId = Ids.SPECIAL, cash }` (no tier) | D7-1 |
| `Rewards.Result` | a day-7 claim: `creatureId = Ids.SPECIAL`, `uid` (the crate entry), `cash` | D7-1 |
The special's B reaches the client as a **plot attribute `BestZone`** (int 1..6), set by the server whenever the owner's
placed bosses change (D7-1): no remote. Client income readers use it (section 6, D7-1).

## 2. Ids (`Shared/Ids.lua`; the M6 block at the end + two lines in place)
- `Ids.SPECIAL = "sp_champ"`, `Ids.SPECIALS = { SPECIAL }`, `Ids.ALL_CREATURES` = the 37 then the specials (38). **Not** in
  `CREATURES` (37, unchanged: every zone, spin, move and stand-in loop) and **not** in `ROLLABLE` (36).
- `parseCreature("sp_champ") -> 1, 4` (TEAM CALL M6-CT1-1: zone 1, tier `Ids.SPECIAL_TIER` 4). Every table indexed by tier or
  by `z<z>_t<t>` then has a row and nothing indexes nil; the Epic row is what GD says it earns like. `homeZone` = 1 (never
  fought, so it never reaches `zonesBeaten`). `rarityOf` = **`"special"`** (`Ids.RARITY_SPECIAL`), never `"epic"`.
- `Ids.isSpecial(id)`, `Ids.isOwnable(id)` (ALL_CREATURES), `Ids.portraitKey(id)` (`portraitZ<z>T<t>`; the special has
  `portraitSpChamp`, never z1_t4's), `Ids.DAILY_KINDS += "special"`, `Ids.HIT_WEIGHTS = {1,2,3,4}`, `Ids.MUSIC_AREAS =
  {"hub","lane"}`, `Ids.GROUPS_M6 = {LegL, LegR, WingL, WingR}` (CA s0.5; `Ids.GROUPS` stays the five), `Ids.BATCH_A` (the 10,
  CA s0.10 build order).
- **Never rolled** (ContractM6 B): every outcome of `Zones.expected` for zones 1..6 with and without a rush is ROLLABLE; a
  10,002-roll sample; spin and Titan build ids with `Ids.creature(zone, tier)`; days 1..6 never give it.
- **Rows keyed by id** (A4 sweep): `Config.Zones.POWER.sp_champ = 100`, `INCOME.sp_champ = 8` (= z1_t4: the B = 1 floor), so
  Carry's POWER test, BoughtMark, Base, Upgrades and the client panels answer today ($240 first upgrade, $8/s, as GD's B = 1 row).
- **Callers that show a tier word or colour** (they would show EPIC purple for the special, never crash; owners in section 6):
  `Controllers/BossVisuals.lua:450-451`, `Controllers/PlacedLod.lua:29`, `Ui/BossPanel.lua:75-94`, `Ui/Confirm.lua:98-100`,
  `Ui/Rewards.lua:139-152, 389-398, 460`, `Ui/ScreenFun.lua:205-212`, `Ui/Kit.lua:1950`. Rule: `Ids.rarityOf(id) == "special"`
  -> `Tokens.colors.rarity.special` and `Names.rarity.special`; the portrait key is `Ids.portraitKey(id)`.

## 3. Config (GD's numbers verbatim; nothing reads a block before its owner lands)
| Module | Keys | Owner W1 |
|---|---|---|
| `Config.Rewards.DAY7` | `LIVE false`, `ROW { kind special, 30 min, $5,000 }`, `CREATURE = "sp_champ"` (= Ids.SPECIAL; ContractM6 C2), INCOME_TIER 4, INCOME_MULT 1.0, KEEP_ON_REBIRTH, HEIGHT 9, JAB 12 / 0.12 / 3 / -14 dB / 40, CHEER 10 / 1.5 / 0.35 / 24, AURA 8 / 45 / 0.25. **The switch** (as M5's `M5_LAYOUT`): D7-1 sets `LIVE = true` and `DAILY[7] = DAY7.ROW` in the same change as its grant | D7-1 |
| `Config.Feel.HIT_WEIGHT` | AVATAR_H 5, SIZE_STEPS 1.2 / 2.0, RARE_STEP mythic 1, TITAN_STEP 1, `TIER_H` 4/5/6.5/8/11/14, STARTER_H 4, SPECIAL_H 9, WATCH 40 / x0.25, HEART_SOUND_DB -12, LAST_HEART_MIN, SLIDE_S 0.15, SLIDE_MAX_EXTRA 1.5, SLIDE_LOCKED_DIR 0.1, `ROWS[1..4]` (GD s5 verbatim: trauma, hitStop, dir, punch, edge, desat, slide, dip, dust, cubes, haptic, **layers, db, duck**) | FE-1 reads feel, AU-1 reads sound |
| `Config.Feel.BAG_HIT`, `BAG_CHAIN` | GD s5 verbatim | FE-1, AU-1 |
| `Config.Feel.INFO_M6` | the event info fields (section 4) | FE-1 |
| `Config.Audio.AREA` | HUB_ZONE 0; MUSIC hub `music_lobby` / lane `music_lane`; CROSSFADE_S 2; HUB_BED false; WIND { `lane_wind`, REPLACES bed_z1/z2/z4, **RUN_SPEED 6** studs/s (TEAM CALL M6-CT1-6), FADE_IN 0.6, FADE_OUT 1.0, DECIDE_S 0.25 }; FALLBACK (SM s5); HIT_WEIGHT1_STRIKE_MULT 0.8; BAG_PERFECT_MULT 1.15; BAG_AUTO_MULT 0.5 | AU-1 |
| `Config.Audio.KEYS_M6`, `TIER_A_M6` | music_lobby 104 s, music_lane 135 s, lane_wind 24 s, hit_weight1..4 (0.34 / 0.55 / 0.90 / 1.20 s, prio 94), bag_hit_chain (0.30, max 3, by layer), special_reveal (id 0) | AU-1 |
| `Config.UiScreens.HUD_COLUMNS` | SIDE, RIGHT_ORDER, COL_PAD 2, RIGHT_PAD 16, LEFT_THUMB_KEEP 0.5, SELL_GAP 6, JUMP_CLEAR 4, QUIET: **exactly the locals `Ui/Hud.lua` uses today** (UI-0 built them). Hud does not read it yet; ContractM6 C10 compares the table with Hud's source until Hud reads it | UI-1 |
| `Config.Zones.POWER/INCOME.sp_champ` | 100 / 8 (section 2) | D7-1 (makes income live) |
| `Config.Base.SELL_*` | already there (BUG built them, GD s5 values) | - |

## 4. Shared arithmetic and the Feel event info (`Shared/Weights.lua`, new, complete)
One module both feel and sound call, so a weight can never differ between them (TEAM CALL M6-PL-7). Pure, filled now (not a stub):
- `Weights.hit(creatureId, variant?) -> { weight 1..4, tier, rarity, sizeRatio, titan }` (GD s2.1: H from `TIER_H` / starter /
  special, x `Events.TITAN.SCALE` for a Titan, / AVATAR_H; `HFB_HitWeight` forces the weight). `Weights.row(w)`.
- `Weights.bagAmp(chain, auto?)`, `bagLayers(chain)`, `bagPitch(chain)`, `bagBeat(grade, beat, chain, auto?)` (GD s3: amp, caps,
  beat shares; the swing is the impulse, the caller clamps the running total to 18), `forcedChain()` (`HFB_BagChain`).
- **Info fields** (`Config.Feel.INFO_M6`; every `Feel.onEvent` listener, Audio included, gets the same table):
  `playerHit` (rows `hit`, `lastHeart`; own fight) and **`bossImpact`** (a NEW row FE-1 adds: another player's fight boss lands
  a blow within 40 studs) carry `weight, tier, rarity, sizeRatio, titan` = `Weights.hit(model:GetAttribute("CreatureId"),
  model:GetAttribute("Variant"))`. `bagHit` / `bagHitBig` carry `chain, amp, grade, beat, auto, own`.

## 5. Test hooks (`Shared/TestHooks.lua` + `test-hooks.md`, section "M6")
All four are **client** hooks (display / sound only, no remote, nothing granted): `MusicArea` (`hub`|`lane`, AU-1),
`HitWeight` (1..4, live now through Weights; FE-1 / AU-1 read it there), `BagChain` (int >= 0, FE-1 / AU-1 via
`Weights.forcedChain`), `Day7Show` (`card`|`claim`, UI-1 draws, D7-1 supplies the card). ContractM6 G checks the code half; the
doc half is the repo scan in `verification/m6-ct1-contract.md` (70 hooks in code, all in the doc).

## 6. What each W1 task fills (files it owns, functions; nobody else edits them in W1)
**M6-D7-1 (scripter, opus)**: `Config/Rewards.lua` (flip: `DAY7.LIVE = true`, `DAILY[7] = DAY7.ROW`), `Systems/Rewards.lua`
(`cards()`: day 7 -> `{ kind = 'special', creatureId = Ids.SPECIAL, cash }`; the claim grants `Ids.SPECIAL` to the crate + cash
in the claim's ONE write, `Rewards.Result.creatureId/uid`; once per cycle = the track's own `nextIndex`/`lastDay`),
`Systems/Income.lua` (**TEAM CALL M6-CT1-4: `Income.perSecond(creatureId, level, variant, bestZone?)`** + `Income.bestZone(p)` =
the highest `Ids.homeZone` among the owner's placed bosses that are not `Ids.isSpecial`, 1 if none; the special's base =
`Config.Zones.INCOME[Ids.creature(bestZone, DAY7.INCOME_TIER)] x DAY7.INCOME_MULT`; every other id ignores bestZone),
the callers that hold a profile: `Income.rate`, `Systems/Base.lua` (sell value, pad settle), `Systems/Upgrades.lua` (`cost` with
the live base), `Systems/Offline.lua` (B at logout), `Systems/Rebirth.lua` (the special kept and re-placed like a bought boss);
**settle the special's pad at the old rate before B changes** (place, pick up, swap, sell of a higher-zone boss;
`vault/inbox/notes/2026-11-28-settle-accruals-before-rate-or-cap-upgrades.md`); the plot attribute `BestZone`; the client
reader `Controllers/Base.lua:494, 530` (income shown = the same rule with the plot's `BestZone`); `checks/Rewards.lua` d7 rows
and `checks/ContractM5.lua` D9 / F3 / F4 moved to the new card; `Saving` round trip with the special on a spot and in the crate.
**M6-FE-1 (animator-vfx)**: `Config/Feel.lua` (EVENTS: `hit` / `playerHit` values from `HIT_WEIGHT.ROWS`, new rows `bossImpact`
and `bossSold` (audit A6)), `Controllers/Feel.lua` (`heartLanded`: `Feel.play("hit"|"lastHeart", info)` with `Weights.hit` of the
fight boss merged in; the weight row's shake / hit stop / edge / punch / knock-back (client slide, clamped) / dip / dust; watchers'
`bossImpact`; the bag: flash, shake, pendulum swing per `Weights.bagBeat`, the chain counter (window, decay, reset rules GD s3.2),
`Weights.forcedChain()`, other players' bags at 60 studs; Reduced motion), `Controllers/Sway.lua` if the swing lives there;
`checks/FeelM6.lua` (+ the INFO_M6 fields present on each event).
**M6-AU-1 (audio-specialist)**: `ReplicatedFirst/Music.client.lua` (area from the zone signal: `AREA.MUSIC[hub|lane]`,
crossfade, never restart, `HFB_MusicArea`), `Controllers/Audio.lua` (key lookup KEYS -> KEYS_M5 -> **KEYS_M6** and skin `m6`;
`bed_hub` off; `lane_wind` run gate; `handlers.feel.playerHit(info)`: `hit_weight<info.weight>` + `heart_break` at
HEART_SOUND_DB + weight 1's `strike_hit` x0.8, duck per row; `bag_hit_chain` by `Weights.bagLayers` / `bagPitch`; a `sell` /
`cash_collect` on `bossSold` (A6); fall-backs `AREA.FALLBACK`), `Config/Audio.lua` (tuning only), `Skins/*/Sounds.lua`
(`special_reveal` id; the ids are in now), `checks/AudioM6.lua`; G1 runs the store load test on the two `store = true` ids.
**M6-UI-1 (gui-designer)**: `Ui/Hud.lua` (read `Config.UiScreens.HUD_COLUMNS` instead of its locals: one source), `Ui/Kit.lua`
(quiet variants per A-2; the tier chip at `Kit.lua:1950` by `rarityOf`), `Ui/ZoneCard.lua`, `Ui/EventBanner.lua`,
`Ui/WorldLabel.lua`, `Ui/Tutorial.lua` (target names), `Config/UiScreens.lua`; **portrait and chip callers**: `Ui/BossPanel.lua`,
`Ui/Confirm.lua`, `Ui/Rewards.lua`, `Ui/ScreenFun.lua`, `Ui/Pets.lua` -> `Ids.portraitKey`, the reveal fallback (no empty frame),
the special's chip (`Tokens.colors.rarity.special` "champion teal" `#12B5A0`, `Names.rarity.special`), the day-7 card and
`Names.m6.day7` lines (`daysLeft`, `tomorrow`, `crate`, `grows` with `{zone}` = the plot's `BestZone`), `HFB_Day7Show`;
`checks/ScreensM6.lua`.
**M6-CR-M1 (modeler-3d)**: `tools/blender/` batch A + `sp_champ` specs (groups as CA: the special is Body, Head, FistL, FistR,
Sig = Lil Jab), FBX and renders; `portraitSpChamp` is the special's render once uploaded (main session pastes the id into
`Skins/brickbrawl/Icons.lua`).
**M6-MO-1 (animator-vfx)**: `Shared/Moves/*` (`LegL/LegR` keys, WingL/WingR in `Moves.GROUPS`, charger and flyer sets,
`Moves/sig/sp_champ.lua`: idle bounce, joey jab every `DAY7.JAB_EVERY_S`, cheer at `CHEER_GAP_S`), `Controllers/BossMoves.lua`,
`Controllers/BossFx.lua` + `Config/BossFx.lua` (the special's aura: 8 cubes, 45 deg steps, 0.25 s; counts as one emitter).
**The special has no new body type** (TEAM CALL M6-CT1-5): its Models row keeps `bodyType = 1` (carry rock, Geo fallback); its
idle, jab and cheer are its signature module, so no "every body type x 11 moves" loop meets a type with no moves.
**M6-CR-S1 (animator-vfx, L)**: `Skins/*/Models.lua` (batch A rows real, and `sp_champ` real: `standIn = false`, its groups,
`heightStuds = 9`; the stub row the same keys with ids 0), `studio/SetupBosses.lua`, `checks/StandIns.lua` (both already count
"30 zone stand-ins + each special still a stand-in", so the special turning real needs no edit there), `Controllers/BossVisuals.lua`
and `Controllers/PlacedLod.lua` (the special's tag colour / word by `rarityOf`).
**M6-OWN-1**: unchanged by this contract; `studio/checks/Assets.lua` needs the store patch in the evidence file (the two music
ids are APMOfficial's, so "every id belongs to the group" would fail on them).
**G1 (integration)**: runs `ContractM6`, pastes keys tasks list into `Names` / `Tokens`, merges the Net block with M6-SAVE-FIX's
`Shop.Prices`, adds the rollback line to `manager-todo.md`.

## 7. Changes CT-1 made (one line or block each)
`Shared/Ids.lua`, `Shared/Weights.lua` (new), `Shared/TestHooks.lua`, `Shared/Net.lua` (M6 block), `Config/Feel.lua`,
`Config/Audio.lua`, `Config/Rewards.lua`, `Config/UiScreens.lua`, `Config/Zones.lua` (two rows), both skins' `Names`, `Tokens`,
`Models` (special stand-in row: z4_t4 at 9 studs), `Icons` (`portraitSpChamp = 0`), `Sounds` (`m6` table: 16 uploads + 2 store
ids), `Data/Schema.lua` (v5), `Data/Migrations.lua` (`steps[4]`), `studio/SetupBosses.lua` and `checks/StandIns.lua` (stand-in
counts), `checks/ContractM5.lua`, `checks/Saving.lua`, `checks/MigrateV3.lua` (version-relative), `checks/ContractM6.lua` (new),
`team/test-hooks.md`, `team/assets.md` (the two store ids).
