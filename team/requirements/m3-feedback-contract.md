# M3 feedback contract (M3-FC-1, tech-lead, 2026-11-28)

The contract in code for F1, F5, F6/F7, F9, F10 (TEAM CALL M3-R2). Numbers: `m3-feedback-design.md` (**D**). Motion
interface: `m3-boss-motion-and-auras.md` (**BM**). After this wave `Net.lua`, `Ids.lua`, `Config/init.lua` are frozen:
changes go through the tech-lead.

## 0. Save shape (FIRST: for M3-FC-2, data-engineer, running in parallel on `Data/*`)

Schema version **2 -> 3**. One migration step `v2 -> v3`: add the new keys at their defaults, nothing else changes.

| Key | Type / default | Written only by | Public (Profile.Changed) | Rebirth |
|---|---|---|---|---|
| `upgrades` | `{ walk = 1, carry = 1, focus = 1, hearts = 1, mult = 1, cash = 1, vault = 1 }` (every key an int, 1 .. `Config.Training.TRACKS[k].max`, max = purchases + 1) | `Systems/Training` (M3-F6-1) | yes | **RESET** to all 1 (D 3.3, Q16) |
| `petsShown` | `{}`: array of 0..3 distinct pet ids from `Ids.PETS` (`Config.Pets.FOLLOW_MAX` = 3) | `Systems/Pets` (M3-F9-4) | yes | **KEPT** |
| boss entry `variant` (in `bosses[i]` and `crate[i]`) | optional string, `nil` or one of `Ids.VARIANTS` (`"titan"`) | `Systems/Carry` / `Base` on placing (M4-F10-1 sets it on the carried boss) | (bosses list as today) | follows the boss (reset with it unless bought) |

- **Not new saves:** `strengthLevel` and `speedLevel` stay where they are (they ARE the `strength` and `speed` tracks,
  D 3.3; `Config.Training` points at them, no field moves). Pet **ownership** is the pass, read from Roblox through
  `Systems/Passes` as today (no saved "owned" list). Events keep **no per-player record** in M3/M4: "each player beats
  a Titan once" is per server and runtime-only (kept in `Systems/Events`); a Titan carried home is saved through the
  boss's `variant`. `zonesBeaten` keeps its shape; what goes in it changes (the creature's **home** zone, D 1.3, M3-FB-1:
  `Ids.homeZone(creatureId)`), which is Fight's write, not a schema change.
- Retired (if NS hasn't dropped them already): `shieldReadyAt`, `breakerCharges`, `transferNote`: drop on load.
- `Schema.PROTECTED`: add `upgrades`, `petsShown` (written only through their system's API).
- `Schema.PUBLIC`: add `upgrades`, `petsShown`.
- Validation rules for `Schema.validate`: `upgrades` is a table with exactly the seven keys of `Ids.UPGRADE_TRACKS_NEW`,
  each an int in `[1, Config.Training.TRACKS[k].max]`; `petsShown` an array, length <= 3, each in `Ids.PETS`, no repeats;
  `variant` nil or in `Ids.VARIANTS`.
- Rebirth: as landed by M3-FC-2 (TEAM CALL M3-FC-2-3): `Schema.REBIRTH_RESET = { "upgrades" }`, applied by Systems/Training
  from `Rebirth.onRebirth` with `Session.claim("Training")`; `petsShown` kept. Claims: `Training` writes `upgrades`,
  `Pets` writes `petsShown` (`Schema.CLAIMS`).
- Defaults come from `Config.Training.TRACKS` / `Config.Pets` (read keys, never copy numbers).

## 1. Remotes (`Shared/Net.lua`; 14 families, payload comment on every entry)
Every c2s entry has a rate and goes through `Net.onServerEvent` (rate-limited, non-table dropped); the handler checks
type, range, state, ownership and distance as listed. Reasons are short strings; the client shows a toast or a grey
button from the reason, never a server text.

| Remote | Dir | Rate | Payload | Server rules (in order) -> reason | Sender / handler |
|---|---|---|---|---|---|
| `Fight.Start` (changed) | c2s | M1 rate | `{ roamerId }` (padId accepted until the pads retire) | parses (`Ids.parseRoamer`) and live -> `bad`; not carrying -> `carrying`; no fight -> `running`; not beaten by this player -> `beaten`; flat distance root to `Roam.positionAt(id, receipt time)` <= ground half-extent + `ROAM.FIGHT_RANGE_PAD` + `ROAM.SLACK` -> `ring`; own cooldown -> `closed`. Then `Roam.hold`, bossPos and a spot clear of walls and keep-outs | F5-3 sends; F1-1+F5-1 handles (Fight start entry) |
| `Fight.State` (grows) | s2c | | adds `roamerId?`, `variant?`; `hearts` = Boosts hearts (3..8) | | Fight |
| `Zones.Roam` | s2c all | batched, <= 1 per Heartbeat | `{ full?, legs = { { id, c?, v?, a, b, t, s, p, e?, f?, x? } } }` | server-owned legs; full set on join (that player) and on Titan arrive/leave; a leg about 60 B, about 3 legs/s per server | F1-1+F5-1 sends; F5-3 (`Controllers/Pads`) reads |
| `Zones.RoamBeaten` | s2c owner | | `{ full?, beaten = { { id, backAt? } }, cleared? }` | faded to that player only | F1-1+F5-1; F5-3 |
| `Upgrades.Buy` | c2s | 5/s | `{ track, expect? }` | track in `Ids.UPGRADE_TRACKS_NEW` -> `bad`; level < max -> `cap`; carry with pet_zoom -> `included`; `expect` given and not the level -> `stale`; not in a fight -> `fight`; not carrying -> `carrying`; cash >= `Config.Training.cost` -> `cash`; one mutate (earned cash first), save fail -> `save` | F6-2 sends; F6-1 handles |
| `Upgrades.State` | s2c owner | | `{ levels, next, hidden, affordable }` | on join and on every change | F6-1; F6-2 and the HUD dot |
| `Upgrades.Result` | s2c owner | | `{ track, ok, reason?, level? }` | | F6-1; F6-2 |
| `Pets.Show` | c2s | 2/s | `{ shown = { petId } }` | array of 0..3 distinct `Ids.PETS` -> `bad`/`tooMany`; each owned -> `notOwned`; one mutate (claim Pets) -> `save` | F9-6 sends; F9-4 handles |
| `Pets.State` | s2c owner | | `{ owned, shown }` | | F9-4; F9-6 |
| `Pets.Followers` | s2c all | | `{ full?, players = { { userId, shown, owned } } }` | for drawing everyone's pets | F9-4; F9-5 |
| `Pets.Result` | s2c owner | | `{ ok, reason?, shown? }` | | F9-4; F9-6 |
| `Events.State` | s2c all | | `{ titan?, soonAt?, rush? }` | nothing c2s in Events | F10-1; F10-2 |
| `Events.Announce` | s2c all | | `{ key, zone?, creatureId?, userId?, count?, seconds?, minutes? }` | key in `Ids.EVENT_ANNOUNCES`; text from the skin by key; `{player}` = display name from userId | F10-1; F10-2 |
| `Profile.Changed` (grows) | s2c owner | | adds `upgrades?`, `petsShown?` | `Schema.PUBLIC` | Session |

Pets are bought with the existing `Shop.Buy { key = Config.Pets.PASS[petId] }`. The four new pet passes are in
`Ids.PET_PASSES_NEW`, **not yet in `Ids.PASSES`**: adding them makes the shop, the skin scan and the Robux checks expect
cards, names and ids, so M3-F9-4 asks the tech-lead to move them into `Ids.PASSES` together with their `Names.passes`
rows and `Config.ShopIds` stand-in 0 (TEAM CALL M3-FC-1-6). Until then `PassOwned` forces them for checks (Passes.owns
honours the hook for any key).

## 2. Ids (`Shared/Ids.lua`)
`RARITY` (common .. mythic = tier 1..6; rarity IS the tier), `UPGRADE_TRACKS` (9, panel order), `UPGRADE_TRACKS_NEW`
(7 saved in `upgrades`), `PETS` (7), `PET_PASSES_NEW` (4), `EVENTS` (titan, rush), `EVENT_ANNOUNCES` (9, incl. the M5
`titanBeatenGlobal`), `VARIANTS` (titan), roamer ids `Ids.roamer(zone, kind, k)` / `Ids.parseRoamer(id)`
(`z<z>_anchor`, `z<z>_roam<k>`, `z<z>_titan`), `BOOST_KEYS` (8), `Ids.homeZone(creatureId)`, `Ids.isPet(key)`.
Skin rows needed (names only, brickbrawl and stub): `Names.upgrades.<track>`, `Names.pets.<petId>`,
`Names.events.<key>`, `Names.rarity` if a screen shows the key word (the tier words already exist as `Names.tiers`).
Each filling task adds its own rows (F6-2 upgrades, F9-6 pets, F10-2 events).

## 3. Config (`Shared/Config/*`; D's numbers verbatim)
| Module | Keys | Owner after this wave |
|---|---|---|
| `Config.Training` | `ORDER`, `TRACKS[track] = { max, COST, boostKey, perLevel, m2? }`, `cost(track, level)`, `boostAdd(track, level)`, `BUY_RATE`, `REFUSE_IN_FIGHT`, `REFUSE_WHILE_CARRYING` | M3-F6-1 |
| `Config.Pets` | `ORDER`, `PASS`, `BENEFITS`, `KIND`, `PROPOSED_ROBUX` (display, Q12), `FOLLOW_MAX` 3, `FOLLOW_BEHIND`, `FOLLOW_SIDE`, `SIZE_MIN/MAX`, `SHOW_RATE`, `OFFER` | M3-F9-4 |
| `Config.Events` | `TITAN.*` (roll 60 s, 1/15, gap 15 min, sure 40 min, tiers 60/30/10, life 5 min, Power x2, income x5, scale 1.3, soon/leaving 30 s, 3 named), `RUSH.*` (20 +/- 5 min, 3 min, x5 higher mix, x3 top tiers), `BANNER_S` 4, `GLOBAL.*` (M5) | M4-F10-1 |
| `Config.Boosts` | `KEYS[key] = { base(C), min, max, int, reader }`, `CACHE_S` 0, `REPUBLISH_S` 3, `ATTR_PREFIX` | tech-lead |
| `Config.BossFx` | the numbers that were the local table in `Controllers/BossFx.lua` (unchanged) | animator-vfx |
| `Config.Zones` (added) | `ZONE_MIX` (6 x 6, rows 100), `REGION` (room 30..120 past the gate, width 76, throat 30, clear 4, `SHOULDER` 4, roam along 34..114, across +/-34, `BLOCK_PAD` 2, `BLOCKED_MAX` 0.15), `ROAM_AREA_TAG`, `ROAM_BLOCK_TAG`; header `ROAM` seeded with D 2.1 to 2.5 (4 rolling, 60 s, stagger 15, anchor back 10, legs >= 12, spacing 10, turn 0.3, leave 0.5, spawn >= 20 from players, fight extend <= 30, range pad 6, ring 40, slack 1.5, speeds 5/5/4/4/3/3/titan 3, pauses, fallback 3 x 45 s) | bounds and mix: tech-lead; `ROAM`: M3-F1-1+F5-1 |
| `Config.Punch.zone` (one arg) | 6th argument `boost` (Boosts zone), after the rebirth factor | M3-03's file, one line |

Region frame: `along` = studs past the zone's gate along `Zones.LANE.axis`, `across` = from the lane centre. The gate is
the world's (M3-14 / M3-F5-2); the builder places one `HFB_RoamArea` box per zone (attribute `Zone`) from `REGION`, and
`HFB_RoamBlock` boxes for props in the room; the roam server compares its box to `REGION` (0.5 stud) at start.

## 4. Boosts (`Systems/Boosts.lua`; client `Shared/BoostRead.lua`)
`value = clamp((base + sum add) x product mult, min, max)`, recomputed on every read (TEAM CALL M3-FC-1-4).
| Key | Base | Providers (D) | Read by (the one touch line) |
|---|---|---|---|
| `power` | 1 | mult track add 0.05 x (L-1); pet_power mult 2 | `Bag.mult` = rebirth x power |
| `damage` | 1 | pet_brawler mult 1.5 | `Fight.applyBeat` damage line |
| `zone` | 1 | focus add 0.03 x (L-1); pet_focus mult 1.25 | `Punch.zoneFor` -> `Config.Punch.zone(..., boost)`; client `Hold.zoneFor` with `BoostRead.get("zone")` |
| `hearts` | `Fight.HEARTS` 3 | hearts add L-1; pet_guard add 2; max 8, int | `Fight.begin` hearts field |
| `income` | 1 | cash add 0.05 x (L-1); pet_cash mult 2 | `Income.mult` = rebirth x income |
| `walk` | `Carry.WALK` 24 | walk add 1.5 x (L-1); pet_zoom mult 1.25 | `Carry` spawn, join and after a carry |
| `carryShare` | `CARRY/WALK` 0.75 | carry add 0.05 x (L-1); pet_zoom add 0.25; max 1 | `Carry.speed` = `Boosts.carrySpeed` = walk x carryShare |
| `padCap` | `Base.PAD_CAP_S` 7200 | vault add 3600 x (L-1); pet_vault add 14400 | **not wired** (below) |

API: `register(name, fn(player, profile) -> { [key] = { mult?, add? } })`, `get(player, key)`, `carrySpeed(player)`,
`refresh(player)`, `onChanged(fn)`, `summary`, `breakdown`, `ownsPet`. Providers: built-in **`pets`** (every owned pet
pass, `Config.Pets.BENEFITS`; TEAM CALL M3-FC-1-2); **`training`** registered by Systems/Training (M3-F6-1) with
`{ [TRACKS[t].boostKey] = { add = Config.Training.boostAdd(t, L) } }`; `events` reserved (D gives events no player
boost). Refresh happens on a pass change (Passes.onChanged), on `upgrades`/`rebirths` changes (Session.onChanged), on
join and every 3 s; Carry re-applies speeds from `Boosts.onChanged`.
**The three M2 passes now count once, as pets:** Bag, Income and Carry no longer check `pass_2x_power`,
`pass_2x_cash`, `pass_fast_carry`; Boosts does. Behaviour change by design (D 5.2, Q14): Fast Carry = pet_zoom gives run
AND carry `WALK x 1.25` = 30 (was carry 24). The Studio test account owns the real passes, so in play mode it walks 30
unless a check forces `PassOwned` off.
Replicated summary: Player attributes `Boost_<key>` (display only; the server never reads them).
**Not wired (needs an owner, flagged to the orchestrator):** `padCap` (Income.secondsOn / settleOp / Offline and the
Base.State `capSeconds` read `Config.Base.PAD_CAP_S`; the vault track and pet_vault do nothing until those read
`Boosts.get(owner, "padCap")`), and `Hazards.HAZARD_TOLERANCE = 1.5 x carrySpeed / 18` (D 3.1; Systems/Hazards).

## 5. Client interfaces
- **Main.client** starts, in order: the M1 wiring; `BossFx.start()` right after `BossMoves.init()`; `Fight.init(views,
  { BossMoves, BossFx })`; the auto-start loop; then by name `Controllers/Pets`, `Ui/Upgrades`, `Ui/Pets`,
  `Ui/EventBanner` with `start(ctx)` (`ctx` also carries `BossFx`). Stubs have `AUTO_START = false`.
- **Fight client -> BossFx / BossMoves (wired by M3-FC-1 in `Controllers/Fight.lua`):** started -> `BossFx.setFighting(boss,
  true)`; each beat -> `BossFx.setHealth(boss, health, max)` and, at `health / max <= Config.BossFx.ENRAGE_AT` with tier
  >= `ATTACK_MIN_TIER`, `BossMoves.setEnraged(boss, true)`; fight end (any) -> `setFighting(false)`, `setEnraged(false)`.
- **Roam client (M3-F5-3, `Controllers/Pads.lua`):** reads `Zones.Roam` / `Zones.RoamBeaten`; position from
  `Shared/Roam.at(leg, serverNow)`; each tick `BossMoves.walk(boss, Roam.walking(leg, now) and leg.s or 0,
  Roam.heading(leg))`, `BossMoves.stopWalk` at the pause; the FIGHT mode of the Huss button within range; sends
  `Fight.Start { roamerId }`. BM's interface (walk / stopWalk / onMove / setEnraged) is unchanged.
- **HUD slots** (M3-31, below): `upgrades`, `pets`, `event` via `Hud.onOpen`, `Hud.badge`, `Hud.eventSlot()`.
- **Boost reads:** `Shared/BoostRead.get(key, player?)` / `onChanged(key, fn)`.
- The fight overlay must draw up to 8 hearts (`Fight.State.hearts`); today it draws 3 (FightOverlay's owner, M3-31/32).

## 6. Stubs and who fills them
| File | Stub API | Filled by |
|---|---|---|
| `Systems/Roam.lua` | `list, get, positionAt, hold, release, start` (+ `roll`, `spawnTitan`, `removeTitan`, `setRush` documented) | M3-F1-1+F5-1 (added to its files) |
| `Shared/Roam.lua` | `legEnd, at, heading, walking` (working leg math) | M3-F1-1+F5-1 (owns it; replaces Patrol) |
| `Systems/Training.lua` | `level, start` | M3-F6-1+F7-1 |
| `Systems/Pets.lua` | `owned, shown, start` | M3-F9-4 |
| `Systems/Events.lua` | `titan, rush, start` | M4-F10-1 |
| `Controllers/Pets.lua` | `start(ctx)` | M3-F9-5 |
| `Ui/Upgrades.lua` | `open, close, start(ctx)` | M3-F6-2 |
| `Ui/Pets.lua` | `open, close, start(ctx)` | M3-F9-6 |
| `Ui/EventBanner.lua` | `show, start(ctx)` | M4-F10-2 |
Main.server starts `Boosts` first after the M1 order, then `Hazards, Carry, Base, Income, Roam, Training, Pets, Events`.

## 7. Touch lines put in by M3-FC-1 (one each; nobody else edits these lines)
`Bag.mult`, `Punch.zoneFor`, `Fight.applyBeat` (damage) and `Fight.begin` (hearts), `Income.mult`, `Carry.speed` plus the
walk sites in `Carry` (spawn, join, after a carry, `Boosts.onChanged`), `Config.Punch.zone` (boost arg),
`Controllers/Hold.zoneFor` (boost arg), `Controllers/Fight` (BossFx and enrage wiring), `Controllers/BossFx` (the local
table replaced by `Config.BossFx`). Checks updated for pet_zoom's 30: `studio/checks/WalkSpeed.lua` (spawn, respawn,
Fast Carry), `Hazards.lua` (Fast Carry), `Robux.lua` (31).

## HUD slots (gui-designer, M3-31, 2026-11-28)
Slot names (`Ui/Hud.SLOTS`): `shop`, `upgrades`, `pets`, `rebirth`, `settings`, `bag`, `sell`, `event`. `upgrades` and `pets` are built by `Hud.build` itself
(stud icon buttons in the left stack, labels UPGRADES / PETS from `Names.ui.tiles`); the screens register on them, never build their own button:
- `Hud.onOpen(name, fn)`: `fn()` runs when the slot is pressed or `Hud.open(name)` is called. Several may register; registration survives `Hud.build`.
- `Hud.open(name) -> boolean`: false (and the button shakes) while nothing is registered.
- `Hud.badge(name, text?)`: a count or NEW badge on the slot; nil clears it.
- `Hud.eventSlot()`: the reserved top-centre frame (340 x 40 design px) for the M4 event banner; parent the banner to it. Toasts drop below it while it holds a child.
- Pets icon: there is no `pets` key on board 04; `Skin.Icons.pets` is unset, so the slot shows the kit's stand-in square until an icon is made (listed in the M3-31 report).
