# M7 contract (R0-2, tech-lead, 2026-12-02)

The contract every later M7 brief quotes. It covers part one, part two, the three M7 goals the manager added on 2026-12-01
(carry 2 / 3 by rebirth, the seventh bag, rarity on base bosses) and the RUN button fix. Sources: `m7-plan.md` (**P**), the
spec `roadmap/m7-spec.md` (**S**, wins over P), save evidence `verification/m7-r0-save-v6.md` (**R0**), the code as it stands on
2026-12-02 (save **v7**, `Data/Schema.lua`; flags `Config/Features.lua`). Format as `m6-contract.md`.

Numbers not stated in S are marked **W0-GD sets** (the game-designer's `requirements/m7-numbers.md` and carry-stack spec, running
beside this task). A brief that needs one of them quotes m7-numbers, not this file. Every Config stub below is inert: nothing reads
it until its owner lands, so the place plays exactly as before (the repo scans pass: `tools/gate_scans.py` 7 of 7, `check_features`
29 flags, 0 problems).

**Rules that hold for every piece**
- Server authority. The client sends nothing new for the giant, the meter, zone goals, Underdog, the rotation, the stack or the red
  panda. Every rule reads `Config.Features.on(FLAG)` on the server; the client draws from `Features.client(FLAG)` only.
- Off = M6. With every flag below off, a Live server answers, shows and builds nothing new (no HUD element, no world piece, no new
  announce key, no new payload field). Saved fields may exist (v6 / v7 already hold them).
- Accept before you emit. A save or id form that a new feature writes is accepted by the code (validators, parsers) in a build that
  ships BEFORE the flag that writes it goes on for Live (section 2, ACCEPT-7).
- Skin rule. No display string, colour literal or asset id outside `Skins/`. Every display key below goes into
  `Skins/brickbrawl/Names` and `Skins/stub/Names` together (CheckSkin).
- World labels shrink with distance (BillboardGui sized in studs, or a SurfaceGui on a part); HUD text on the studs (the manager's
  text rule).
- No literal 6 (zones), 36 / 46 (creatures) or 7 (bags) in new code: read `Zones.count()`, `#Ids.CREATURES`, `Config.Bag.tierMax()`
  (section 6).

---

## 0. Save (no change from this contract)
- Save is **v7** (`Schema.VERSION = 7`, PTR-1 `playtime`). Every M7 key is already in it (R0 section 1): `specials`, `events`,
  `offers`, `powerBest`, `book.captured`, `book.beaten`, `stats` (`giantWins`, `meterFills`, `underdogs` included), and `flags` takes
  any true-only key (`ZoneReady2..7`, `MeterSeen`, `GiantSeen`, `CalendarSeen`). **M7 needs no v8.** Briefs that assert
  `VERSION == 6` rebase on 7 (board note under PTR).
- Writers and their claim (`Schema.CLAIMS`): the giant writes `specials` and `events` under claim **Events** (Systems/Giant calls
  `Session.claim("Events")`; the grant and `events.giant` are ONE mutate, S 1.4); the rotation writes `specials` under **Rewards**;
  the pet prompts write `offers` under **Offers**; `stats.giantWins`, `stats.meterFills`, `stats.underdogs` go through
  `Systems/History` (claim **History**, batched; best effort, R0 section 5).
- `events.giant = { window = hour index of the last win, wins = n }`; the entry exists only after a first win.
- `specials[id] = { got = unix | true, stars = 0..4 }`; never removed (a sold special stays owned).
- The carry stack is in-session state, never saved. A leave while carrying 2 or 3 returns each boss where it came from (crate or its
  spot), exactly as one is returned today.

## 1. Remotes (`Shared/Net.lua`, one appended `M7` block after the Leaderboards block)
**No new remote for the giant or the meter** (P rule). One new c2s remote in all, for a client-only fact. Payload growth is appended
in the M7 block (`payload ..= " | M7: ..."`), as the M6 block did, so the wave gate merges cleanly.

| Remote | Change | Validation | Sender / handler | Flag |
|---|---|---|---|---|
| **`Profile.Seen`** (new, c2s) | `{ key: 'calendar' }` | key in `{ 'calendar' }` ('bad'); flag on; once per session per key (later ones dropped); sets `flags.CalendarSeen = true` with one mutate. Rate 1 / s. No answer | Ui/EventChip sends; Systems/Calendar handles | CALENDAR |
| `Events.State` | `+ giant: { hour: number, endsAt: number, roamerId: string }?`, `+ giantNext: number?` (server time of the next Boss Hour start, nil after the end), `+ titanHour: { endsAt }?`, `+ titanHourNext: number?`, `+ rushWeekend: { endsAt }?`, `+ rushWeekendNext: number?` | s2c | Systems/Events (scripter A) | BOSS_HOURS (giant keys), CALENDAR (the rest) |
| `Events.Announce` | new keys (section 2 `Ids.EVENT_ANNOUNCES`): `giantSoon` (seconds), `giantHere`, `giantLeaving` (seconds), `giantGone`, `underdog` (userId, creatureId, count = floor(ratio x 10)), `meterFull`, `titanHourStart`, `rushWeekendStart` | s2c | Events (giant, calendar), Underdog, Meter | per key |
| `Fight.Start` | unchanged payload; `roamerId = "z1_giant"` is a valid roamer while a Boss Hour is live | refusals for the giant, in this order: `tutorial`, `closed`, `wonThisHour`, then every existing refusal | Systems/Fight | GIANT + BOSS_HOURS |
| `Fight.State` | `+ giant: { win: number, first: boolean, stars: number, boost: boolean, back: boolean }?` on a giant win; `+ offer: 'fightLost'?` on a loss; `+ underdog: number?` (ratio x 10) on a qualifying win; `refused` reasons `tutorial`, `closed`, `wonThisHour` | s2c | Systems/Fight through `Fight.decorate` (section 4) | GIANT, PET_PROMPTS, UNDERDOG |
| `Base.State` | each spot `+ stars: number?` (specials only) | s2c | Systems/Base (`Base.payload`) | GIANT or DAY7_ROTATION (stars > 0 only exist then) |
| `Carry.State` | `+ stack: { { uid, creatureId, level, bought, variant? } }?` bottom to top, sent only when it holds 2 or more; the payload's own fields stay the TOP boss | s2c | Systems/Carry | CARRY_STACK |
| `Offline.Summary` | `+ cappedS: number?` (seconds the pads were full), `+ vaultCash: number?` (cash the Vault Hamster's extra hours held), `+ offer: 'offlineCapped'?` | s2c | Systems/Offline | PET_PROMPTS (offer, cappedS); vaultCash: PET_PROMPTS (bonus chip) |
| `Shop.OfferSeen` | `{ key: string, offer: string? }`: with `offer`, "the pet tile was opened" | `offer` in `Config.PetPrompts.ORDER` AND the server offered that key to this player within `OPEN_WINDOW_S` ('bad' otherwise, dropped); once per offer | Ui/PetTile; Systems/Offers (analytics `OfferShown result=opened`) | PET_PROMPTS |
| `Shop.Buy` | `+ offer: string?` (attribution only; same validation as above; never changes price or eligibility) | | Ui/Pets (BUY on the card opened from a tile); Systems/Shop passes it to Analytics | PET_PROMPTS |
| `Profile.Notice` | new kinds (`Ids.NOTICES`): `zoneReady` (n = zone), `giantKept` is NOT a notice (the reveal rides Fight.State) | s2c | Systems/ZoneGoals | ZONE_GOALS |

Every remote of an off feature refuses or stays silent: `Profile.Seen` drops, `Shop.OfferSeen`/`Shop.Buy` ignore `offer`, and no
payload carries an M7 field while its flag is off. `Net.FAMILY_COUNT` stays 19 (no new family).

## 2. Ids (`Shared/Ids.lua`, one `M7` block at the end; the in-place edits named)
| Id / function | Value | Who adds it, when |
|---|---|---|
| `sp_giant` | the giant. Already in `Ids.SAVE_SPECIALS` (R0). Joins `Ids.SPECIALS` in the change that gives it skin rows (brickbrawl + stub Names, Models with a fallback, `Ids.PORTRAIT_SPECIAL.sp_giant = "portraitSpGiant"`) | scripter A, W1 |
| `sp_scrap` | **the red panda's id (TEAM CALL M7-CT-1: keep the R0 placeholder)**. It is already in the save's list, fits the 8-character limit of `parseCreature`, and an id is never shown, so the display name (Rascal Ringtail by default) costs nothing. `PORTRAIT_SPECIAL.sp_scrap = "portraitSpScrap"`; joins `Ids.SPECIALS` with its skin rows | P2-W2 scripter |
| `Ids.SPECIAL_TIERS` | `{ sp_champ = 4, sp_giant = 4, sp_scrap = 3 }`: the tier each special earns like, and what `parseCreature` answers (zone 1, that tier). Replaces the `id == Ids.SPECIAL` branch for any id in `SAVE_SPECIALS`; `rarityOf` answers `"special"` for each | scripter A, W1 |
| `Ids.parseRoamer("z1_giant")` | `1, "giant", nil` (8 characters, under the 10 limit). Only `z1_giant`; any other `z<n>_giant` is nil | scripter A, W1 |
| `Ids.EVENTS` | `+ "giant", "titanHour", "rushWeekend"` (analytics `EventJoined kind`) | scripter A, W1 |
| `Ids.EVENT_ANNOUNCES` | `+ "giantSoon", "giantHere", "giantLeaving", "giantGone", "titanHourStart", "rushWeekendStart"` (W1) and `"underdog", "meterFull"` (W1 for meterFull, scripter B adds it through scripter A's W1 Ids edit; underdog W2) | W1 / W2 owners of Ids |
| `Ids.NOTICES` | `+ "zoneReady"` | W2 Ids owner |
| `Ids.BAGS` | `{ 1..7 }` (the seventh bag) | W2 Ids owner (with BAG7) |
| `z7_t1 .. z7_t6` | zone 7's six tier creatures; `z7_t1` is the anchor | ACCEPT-7 |
| `z7_t1b .. z7_t4b` | **the four second creatures (TEAM CALL M7-CT-2: suffix `b`)**: 6 characters, the same tier rows as `z7_t<t>`. `parseCreature("z7_t2b") -> 7, 2` (and a third return `2` = second creature; callers that ignore it are unchanged). Pattern `^z(%d)_t(%d)b$`, accepted only for zone 7 and tiers in `Config.Zones.Z7.SECOND_TIERS` | ACCEPT-7 |
| `Ids.portraitKey` | `z7_t2b -> "portraitZ7T2b"` (never the first creature's) | ACCEPT-7 |
| `Ids.creature(zone, tier, k?)` | `k = 2` gives the `b` id; `k` nil or 1 the first. `Ids.tierCreatures(zone, tier) -> { string }` (one or two ids) | ACCEPT-7 |
| `Ids.ZONES`, `Ids.CREATURES`, `Ids.ROLLABLE` | **unchanged while ZONE7 is off** (every zone, spin, move and stand-in loop walks them). `Ids.ZONES_ALL = {1..7}`, `Ids.CREATURES_Z7` (the ten), and `Zones.count()` / `Ids.rollable(zoneCount)` give the live sets | ACCEPT-7 (lists), P2-W1 (the switch) |

**ACCEPT-7** (one task, W2, the W2 Ids owner, opus): `Config.Data.LIMITS.zones = 7`; `Ids.parseCreature` and `Ids.parseRoamer`
accept zone 7 (and the `b` form); `Schema.isCreature` gains the `b` pattern (TEAM CALL M7-R0-3 said one pattern, no version
bump); `SaveV6` / `SaveV7` rows that assert "z7 refused" read the limit (they override it at runtime today). Nothing can create a
zone 7 id while ZONE7 is off (no roamer, roll, spin, grant), so this is inert on Live and means every server already reads a zone 7
record by the time ZONE7 goes on. Why now and not in part two: a published server without it answers `invalid` for such a record
(temp profile; safe but it reads as lost progress).

**Readers of the second creature to check** (P2-W1, every one walked): `Systems/Zones.lua:165` (`roll`: tier, then one of
`Ids.tierCreatures` at `SECOND_SHARE`), `:174` (`expected`: split the tier's share in two), `Systems/Events.lua:233-248` (Titan
creature: tier 4 picks one of two at 50 / 50, S 3.3), `Systems/Rewards.lua:160` (day-7 Epic of the best zone: the first creature),
`Systems/Spin.lua:97` and `Ui/Spin.lua:105` (zones 1..6 only, unchanged: S 3.3, the spin is not touched), `Systems/Roam.lua:200,
204, 698, 793` (anchors: `z7_t1`), `Skins/*/Models.lua:132-135` (the per-zone model loop), `Systems/Income.lua:90` and
`Controllers/Base.lua:670` (clamp 1..6 to `Zones.count()`), `Config/Upgrades.lua:27-36` (`specialPriceZone` clamp to 7), and the
19 files that call `parseCreature`.

## 3. Config (stubs created by this task; values from S, the rest `-- W0-GD sets`)
| Module (file) | Keys | Owner (who fills / first reads) |
|---|---|---|
| `Config.Events` (`Events.lua`, M7 block) | `GLOBAL.TITAN_HOUR.WINDOWS_UTC = { 3600, 39600, 68400 }`, `LEN_S = 3600`; `BOSS_HOURS = { START_UNIX 1796479200, END_UNIX 1797249600, EVERY_S 3600, LIVE_S 600, LATE_START_MIN_S 30, SOON_S 60, LEAVING_S 60 }`; `RUSH_WEEKEND = { START_WDAY 7, START_S 0, LEN_S 54 h, EVERY_S 600, JITTER_S 120 }` | scripter A, W1 |
| `Config.Giant` (`Giant.lua`, new) | `CREATURE "sp_giant"`, `ROAMER "z1_giant"`, `ZONE 1`, `SPAWN { 110, 190 }`, `POWER_MULT 1.5`, `POWER_FLOOR 40`, `BAND "hard"`, `NEEDS_TUTORIAL_DONE`, `STAR_WINS { 2, 5 }`, `LATER_BOOST { power2x, 600 }`, `SOLD_RETURNS`, `ARRIVE_S 2.5`; W0-GD: `LOOP_POINTS`, `WALK_SPEED`, `ROOM_HEIGHT`, `SPOT_HEIGHT`, `LEAVE_S` | scripter A, W1 (animator reads sizes and times) |
| `Config.Specials` (`Specials.lua`, new) | `STAR_STEP 0.25`, `STARS_MAX 4` (= `Data.LIMITS.specialStars`), `ROWS[id] = { incomeMult, height, flag, collectEveryS? }` for sp_champ, sp_giant (GIANT), sp_scrap (RED_PANDA, 45 s). Tier: `Ids.SPECIAL_TIERS` | scripter A, W1 (Income stars); P2-W2 (panda) |
| `Config.Meter` (`Meter.lua`, new) | `TARGET { 150, 280, 400, 510, 610, 700, 780, 850 }`, `COUNT { three 2, two 1, one 1 }`, `AUTO 1`, `REWARD { power2x, 300 }`, `REST_S 600`, `NEAR_FRAC 0.9`, `PUBLISH_S 1`; W0-GD: `TUBE_HEIGHT` | scripter B, W1 |
| `Config.Calendar` (`Calendar.lua`, new) | `PRIORITY { giant, titanHour, rushWeekend }`, `PULSE_EVERY_S 4`, `HOURS_FORMAT_FROM_S 3600`, `LIST_MAX_ROWS 7`, `LIST_BOSS_HOURS 3`, `LIST_TITAN_DAYS 2`, `SEEN_FLAG "CalendarSeen"` | gui-designer, W1 |
| `Config.ZoneGoals` (`ZoneGoals.lua`, new) | `FIRST_GOAL_ZONE 2`, `READY_FLAG "ZoneReady"`, `ARROW_S 60`, `WAIT_FOR`, `TOO_STRONG_BAND "impossible"`. Thresholds read `Zones.POWER[Ids.creature(n, 1)]`; past the last live zone `Rebirth.REQUIRED[rebirths + 1]` | scripter C + gui A, W2 |
| `Config.Underdog` (`Underdog.lua`, new) | `PLAYER_GAP_S 300`, `SERVER_GAP_S 20`, `NOT_FOR { giant, tutorial }`, `RATIO_SENT_X 10`. The ratio is `Config.Data.HISTORY.UNDERDOG_RATIO` (2), one source | scripter C, W2 |
| `Config.PetPrompts` (`PetPrompts.lua`, new) | `KEYS.fightLost { pet_guard, freeTrack hearts, 0.4, { fair, hard, veryHard }, 2 }`, `KEYS.offlineCapped { pet_vault, freeTrack vault, 1800 }`, `ORDER`, `PER_SESSION 1`, `PER_UTC_DAY 1`, `SAME_TILE_DAYS 3`, `NOT_FIRST_SESSION`, `NEEDS_TUTORIAL_DONE`, `MIN_SESSION_S 300`, `OPEN_WINDOW_S 120`, `CHIP_BIG_FIRST`. Pet per key stays `Config.Pets.OFFER` (a check asserts they agree) | scripter C + gui B, W2 |
| `Config.Rewards.DAY7` (M7 keys) | `ROTATION { "sp_champ", "sp_scrap" }`, `ROTATION_FLAG { sp_scrap = "RED_PANDA" }` (the active list drops an id whose flag is off: Champ Roo alone until part two), `FULL_STARS_ROW { boss, tier 4, level 1 }` | scripter D, W2 |
| `Config.Upgrades.SPECIAL_LEVEL_CAP` | `{ 3, 6, 9, 12, 15, 18, 20 }` (S 3.3 proposal; **not edited by this task**, see section 9) and `specialLevelCap(zonesBeaten, zoneCount?)`: entries above `zoneCount` (default 6; the server passes `Zones.count()`) never count as "the zone that opens more", so with ZONE7 off nobody is pointed at zone 7 | scripter B, W1 |
| `Config.Zones.Z7` (`Zones.lua`, new inert block) | `POWER`, `INCOME` (ten ids), `ROLL_ODDS` (`26, 24, 22, 17, 8.5, 2.5`), `ZONE_MIX` (7 x 7, each row 100, checked), `SECOND_TIERS { 1..4 }`, `SECOND_SHARE 0.5`, `LANE_END_Z 1636`, `BIG_BAG_SHIFT 200`, `READY_POWER 25e6`. The six-zone tables above it are **unchanged** | P2-W1 (tech-lead wires the switch) |
| `Config.Hazards.STOMP` | `{ prints 3, print_across 12, print_along 8, warn_s 0.9, down_s 0.5, step_s 1.2 }` (S 3.4; the builder fits it) | P2-W2 scripter (not stubbed: Hazards is a live module the P2 owner edits) |
| `Config.Boosts` | provider `stampede`: `carryShare +0.25`, `walk x1.25`, on at pickup in zone 7's room, off at the first hazard hit / place / carry end | P2-W2 scripter |
| `Config.CarryStack` (`CarryStack.lua`, new) | `LIMIT_FROM { [0] 1, [1] 2, [2] 3 }`, `MAX 3`, `DROP "all"`, `SPEED_PER_BOSS 1`, `PLACE "top"`, `LOOK "head"`; W0-GD: `PICKUP` (default `winWhileCarrying`), `STACK_GAP`, `MAX_STACK_HEIGHT` | scripter E, W2 |
| `Config.Bag` | `TIER_MAX = 7` and `Bag.TIER(level, tierMax?)`: clamps to `tierMax` (the server passes 7 while BAG7 is on, else 6); `Bag.State.tier` already carries the server's tier to the client | scripter D, W2 |
| `Config.Audio` | `thud_bag7` (or a stated reuse of `thud_bag6`), and the sound moments of S 1.7, 5, 6 (`giantRumble`, `giantArrive`, `giantStep`, `giantAttack`, `giantCounter`, `giantDown`, `giantKeep`, `giantStar`, `giantLeave`, `meterTick`, `meterNear`, `meterFull`, `meterRest`, `zoneReady`, `underdog`) | audio-specialist, W2 |
| `Config.Features` | 4 flags added by this task: `ZONE7_TEASE`, `CARRY_STACK`, `BAG7`, `BASE_RARITY` (section 5) | done |

## 4. Systems, seams and what the client reads
### Server (`src/ServerScriptService/Systems/`; new modules auto-start, no edit to `Main.server.lua` unless order matters)
| File | Does | Seams it provides or uses |
|---|---|---|
| `Systems/Giant.lua` (new) | The Boss Hour clock (via `Shared/Calendar`), the `z1_giant` roamer's appearance (through `Roam.spawnGiant` / `Roam.removeGiant`, added by scripter A), the Power snapshot and band for its fights, the win: grant + `events.giant` in ONE mutate (claim Events), stars, later boosts, the sold-and-back rule, banners. Runs only while GIANT and BOSS_HOURS are on | `Giant.powerFor(player) -> number`, `Giant.canFight(player) -> reason?` (Fight calls both for kind `giant`); `Giant.state() -> { hour, endsAt, next }` for Events.State |
| `Systems/Events.lua` | Titan Hours (`titanRule` reads `GLOBAL.TITAN_HOUR` while CALENDAR is on), Rush Weekend (the rush timer reads `RUSH_WEEKEND` while CALENDAR is on), Events.State growth, the new announce keys | reads `Shared/Calendar` |
| `Systems/Fight.lua` | The giant as a roamer kind; refusals `tutorial`, `closed`, `wonThisHour` first; Power from `Giant.powerFor`, band forced `hard`; a fight already running when the hour ends finishes and counts for the hour it started in (`fight.giantHour` set at start). **New seam `Fight.decorate(fn(player, fight, state, payload))`**: called before every Fight.State send; listeners add their M7 field (giant reveal, `offer`, `underdog`). W1 builds it; W2 registers on it without editing Fight | `Fight.decorate`, `Fight.onEnd` (exists; FightT has `ratio`, `bossPower`, `playerPower`, `band`) |
| `Systems/Roam.lua` | `Roam.spawnGiant(loop)` / `Roam.removeGiant()`: one extra roamer in zone 1's far half on a fixed loop, notices nobody, steps round nobody, never captured, never in a roll, Rare Rush never touches it | used by Giant |
| `Systems/Income.lua` | Specials' income: `Ids.SPECIAL_TIERS[id]` base of B x `Specials.ROWS[id].incomeMult` x (1 + `STAR_STEP` x stars). Champ Roo's M6 rule is the stars = 0 case (unchanged numbers) | `Income.perSecond` gains stars |
| `Systems/Base.lua` | `Base.payload` adds `stars` to special spots (the `specialLevelCap` call keeps its default zone count 6 until P2-W1 passes `Zones.count()`). W2: the carry stack (place the TOP, take crate while carrying under the limit) | |
| `Shared/Calendar.lua` (new, pure, both sides) | `Calendar.bossHour(now) -> (live: boolean, hour: number?, endsAt: number?, nextAt: number?)`; `Calendar.titanHour(now) -> (live, endsAt?, nextAt?)`; `Calendar.rushWeekend(now) -> (live, endsAt?, nextAt?)`; `Calendar.upcoming(now, n) -> { { kind, startsAt, endsAt } }`. `now` = unix seconds (the server passes `os.time() + CalendarOffset`; clients never compute their own windows, they format what Events.State sends) | scripter B writes it, W1; scripter A reads it |
| `Systems/Meter.lua` (new) | Counts paid bag releases (`Punch.onPaid`), the target by players present at fill start (down, never up), the fill reward (`Boosts.addTimed` for everyone present), the rest, `stats.meterFills` via History, `MeterSeen` flag, `meterFull` announce, the attributes below. Runs only while HUSS_METER is on | uses `Punch.onPaid` |
| `Systems/Punch.lua` | **One seam: `Punch.onPaid(fn(player, info))`**, `info = { context = 'bag', grade = 'one'|'two'|'three', auto = boolean }`, fired where the bag release is paid (beside the `History.perfect` line). Fight punches never fire it | scripter B, W1 (only this edit) |
| `Systems/Calendar.lua` (new) | `Profile.Seen` handler (CalendarSeen). Nothing else: the windows live in Events | scripter B, W1 |
| `Systems/ZoneGoals.lua` (new) | Watches Power; first time over zone n's threshold: `flags.ZoneReady<n>` (true-only, one mutate) and `Profile.Notice zoneReady n`, waiting for fight / carry / prompt to end, never in the tutorial; zone 7 only while ZONE7 is on | W2 |
| `Systems/Underdog.lua` (new) | `Fight.onEnd` win with `ratio >= Data.HISTORY.UNDERDOG_RATIO`, not giant, not tutorial: `Fight.decorate` adds `underdog`; `Events.Announce underdog` under the per-player and per-server gaps (dropped, not queued). History already counts `stats.underdogs` | W2 |
| `Systems/Offers.lua` (new; claim Offers) | Decides `fightLost` (via `Fight.decorate` on a loss) and `offlineCapped` (Offline calls `Offers.offlineCapped(player, cappedS)`), every cap of `Config.PetPrompts`, writes `offers[key] = day`, holds the pending offer for `OPEN_WINDOW_S`, analytics `OfferShown` (shown, opened, bought) | W2 |
| `Systems/Offline.lua` | `Offline.Summary` gains `cappedS`, `vaultCash`, `offer` | W2 |
| `Systems/Rewards.lua` | The day-7 rotation (S 2.1): active list, owned = a star, sold = back with stars, four stars = `FULL_STARS_ROW`; `Rewards.Quote` card 7 shows this week's special; `Rewards.State` grows `nextSpecial: string?` (`"???"` is the client's, from a nil) | W2 |
| `Systems/Carry.lua`, `Systems/Hazards.lua` | The stack: `Carry.begin` pushes under `CarryStack` limit; `Carry.drop` drops ALL (each with its grab window, its own `uid`); `Carry.take` / Base.Place pops the top; Player attributes below | W2 |
| `Systems/BagSwap.lua`, `Systems/Bag.lua` | Tier clamp `Config.Bag.TIER(level, if Features.on("BAG7") then 7 else 6)`; BagSwap picks the model with attribute `Tier = 7` (fallback 6 when missing) | W2 |
| `Systems/FlagWorld.lua` (new) | World pieces behind a flag: `studio/` build scripts put them in `ServerStorage.FlagWorld.<FLAG>` (a Folder per flag); at start and on `Features.onChanged` this system parents that folder's children to `Workspace.FlagWorld.<FLAG>` while the flag is on, and back while off. So on Live with the flag off the pieces do not exist in Workspace (P W0-FLAGS item 5) | W2 (scripter D) |
| `Systems/RedPanda.lua` (new, part two) | The runner: every `collectEveryS` while the owner's profile is live and it is placed, `Income.collect` of the fullest pad (the existing path, so `pad_collect` analytics and the bought-cash rule are untouched) | P2-W2 |

### Replicated state (no remote)
| Where | Attributes | Written by | Read by |
|---|---|---|---|
| `ReplicatedStorage.HussMeter` (Configuration, created by Systems/Meter while HUSS_METER is on; absent while off) | `Count` (number), `Target` (number), `RestUntil` (server time, 0 = filling), `FilledAt` (server time of the last fill) | Systems/Meter, at most once per `PUBLISH_S` while moving, at once on fill / rest | Ui/MeterBar, the hub tube (Controllers/MeterTube) |
| Player | `GiantWins` (number), `GiantWonHour` (hour index or -1) | Systems/Giant (on join and on a win) | Ui/EventChip (tick, "Wins n / 5"), the fight button text |
| Player | `CarryCount` (1..3), `CarryStack` (string `"<creatureId>:<level>:<variant>;..."` bottom to top, at most 3 entries; nil with fewer than 2) beside the REL-CARRY-12 attributes, which stay the TOP boss | Systems/Carry (`publish`) | Controllers/CarryOthers |
| `ReplicatedStorage.FeatureFlags` | the flags (exists) | Features.publish | every M7 client module, before it builds anything |

Client reads everything else from what it already has: player Power and boss Power (TOO STRONG, the next-zone chip), Base.State
`creatureId` / `variant` (rarity on the pad: `Ids.rarityOf`, the rarity colours already in `Tokens`), `Shop.State.passes` (bonus
chips), `Upgrades.State.next` (the free route's price on a pet tile).

### Client (`src/StarterPlayer/StarterPlayerScripts/`; `AUTO_START = true` modules need no edit to `Main.client.lua`)
| File | Draws | Reads | Flag |
|---|---|---|---|
| `Ui/EventChip.lua` (new) | the calendar chip + list (S 4.2, 4.3) | Events.State, `GiantWins`, Config.Calendar | CALENDAR (giant rows: BOSS_HOURS) |
| `Controllers/Giant.lua` (new) | arrival, steps, defeat, keep, leave (S 1.7); `Shared/Moves/sig/sp_giant.lua` its moves | Events.State, Fight.State `giant` | GIANT |
| `Ui/EventBanner.lua` | the new announce keys | Events.Announce | per key |
| `Ui/ZoneGoal.lua` (new) | next-zone chip, READY flash, guide arrow (via `Controllers/Arrow`) | Profile.Changed power, Profile.Notice | ZONE_GOALS |
| ring label (TOO STRONG, "1.5x YOU") | on the ground ring and the fight button | Controllers/Ring (its owner in W2) | ZONE_GOALS / GIANT |
| `Ui/MeterBar.lua` (new), `Controllers/MeterTube.lua` (new) | the bar under the top strip (bag or plot, hidden in fights); the hub tube's fill and count | `ReplicatedStorage.HussMeter` | HUSS_METER |
| `Ui/PetTile.lua` (new), `Ui/BonusChips.lua` (new) | the tile inside the loss toast / away panel; the chips at each spot of S 7.3 | Fight.State `offer`, Offline.Summary, Shop.State, Upgrades.State | PET_PROMPTS |
| `Ui/Rewards.lua` | the NEXT WEEK card (silhouette, "???" / COMING SOON) | Rewards.State `nextSpecial` | DAY7_ROTATION |
| `Ui/Rebirth.lua` | "Carry 2 bosses at once" / "3" reward lines; the zone 7 line (part two) | Config.CarryStack, Features | CARRY_STACK, ZONE7 |
| `Controllers/Carry.lua`, `Controllers/CarryOthers.lua` | the stack on the head, own and others' | Carry.State `stack`, Player `CarryStack` | CARRY_STACK |
| `Controllers/Base.lua` | the rarity treatment on placed bosses (after the manager's pick) and the stars on specials | Base.State | BASE_RARITY, GIANT / DAY7_ROTATION |
| `Ui/BossPanel.lua` | stars row (the `specialLevelCap` call moves to `Zones.count()` in P2-W1) | Base.State | GIANT, DAY7_ROTATION |
| `Ui/FightOverlay.lua` | **FIX-RUN** (in the working tree now, gui-designer): RUN on desktop at the left edge's middle height, below the chat; touch unchanged. A bug fix, no flag. Then the Heart Hedgehog "+2" chip (W2) | | none / PET_PROMPTS |

## 5. Flags and the off look (`Config/Features.lua`)
| Flag | Covers | Off on Live looks like |
|---|---|---|
| GIANT | the creature, its fight, rewards, stars, `sp_giant` grants, Controllers/Giant | no `z1_giant` roamer, no reveal, no stars on any giant (none can exist) |
| BOSS_HOURS | the hourly schedule, giant banners, the giant rows of the chip | no Boss Hour; Events.State has no `giant` keys. The giant runs only with GIANT **and** BOSS_HOURS on |
| CALENDAR | the chip and list, Titan Hours, Rush Weekend, `Profile.Seen` | the M6 Titan / rush timers exactly; no chip |
| ZONE_GOALS | next-zone chip, READY, TOO STRONG | M6 strip and rings |
| UNDERDOG | the callout, Fight.State `underdog` | nothing (History still counts `stats.underdogs`, silent, R0) |
| HUSS_METER | Systems/Meter, the bar, the hub tube (`FlagWorld.HUSS_METER`) | no `ReplicatedStorage.HussMeter`, no tube in Workspace |
| PET_PROMPTS | tiles, bonus chips, `offers` writes, `offer` fields | M6 loss toast and away panel |
| DAY7_ROTATION | the rotation, stars on Roo, NEXT WEEK card | M6 day 7 (Champ Roo to the crate). Gap G5 (a second Roo) stays open until this flag is on |
| ZONE7_TEASE | cracked wall, three loose bricks, Big Bag sway, the "???" strip slot (`FlagWorld.ZONE7_TEASE`) | the intact M6 end wall (the cracked pieces are an overlay that does not exist in Workspace) |
| ZONE7 | gate 7, room, hazard, the ten creatures, tables Z7, moved Big Bag, Stampede | M6 lane end at Z 1436 (ZONE7 on removes the ZONE7_TEASE overlay) |
| RED_PANDA | `sp_scrap` in the rotation, the runner | rotation is Champ Roo alone; NEXT WEEK says COMING SOON |
| CARRY_STACK | limit by rebirth | limit 1 for everyone, M6 carry |
| BAG7 | the seventh bag | bag 6 for Strength 26..35 (today) |
| BASE_RARITY | rarity on base bosses | today's pad label |

`SPECIAL_LEVEL_CAP` has no flag on purpose (section 9). FIX-RUN has none (a bug fix). Flag checks (`studio/checks/Features.lua`
F2 counts at least 23 flags; now 29, still passes; `check_features` 0 problems).

## 6. Zone count and part two's switch (P2-W1, tech-lead)
`Zones.count()` (server: 7 if `Features.on("ZONE7")` else 6; client: `Features.client("ZONE7")`), `Zones.mixRow(z)` and
`Zones.oddsRow(z)` (the Z7 rows when on, else the shipped rows, byte for byte), `Zones.laneEndZ()`. Every loop that reads a literal 6
today (45 sites: `grep -rn "for zone = 1, 6\|for z = 1, 6\|, 1, 6)\|<= 6 \|#Ids.ZONES" src`) moves onto these in P2-W1; the Lucky
Spin keeps 1..6 (S 3.3). Rare Rush and the Titan pick from `zonesBeaten` (7 follows by itself once accepted).

## 7. File ownership per wave (parallel agents never share a file)
Wave-gate files (G1, the orchestrator merges at each wave end): `Shared/Ids.lua`, `Shared/Net.lua`, `Shared/TestHooks.lua` +
`team/test-hooks.md`, `Config/init.lua`, `Skins/brickbrawl/Names.lua` + `Skins/stub/Names.lua`, `Skins/*/Tokens.lua`. In a wave each
has ONE owner below; another role that needs a line there sends it to that owner (exact line in its evidence).

**W0 (now):** tech-lead: this file, the stubs (done). game-designer: `requirements/m7-numbers.md`, the carry-stack spec. art-director:
looks (giant, bag 7, rarity treatments, zone 7 themes), no `src/`. gui-designer (FIX-RUN): `Ui/FightOverlay.lua`,
`studio/checks/RunButtonDesktop.lua`. scripter (GATE-REBASE): `studio/checks/*` rows it names, nothing in `src/`.

**W1 (Wed 2 Dec)**
| Role | Owns (only they edit) |
|---|---|
| scripter A (opus) | `Systems/Giant.lua` (new), `Systems/Events.lua`, `Systems/Fight.lua`, `Systems/Roam.lua`, `Systems/Income.lua`, `Systems/Base.lua`, `Shared/Ids.lua`, `Shared/Net.lua` (M7 block), `Shared/TestHooks.lua` + `team/test-hooks.md`, `Config/Giant.lua`, `Config/Events.lua`, `Config/Specials.lua`, `Config/Zones.lua` (sp_giant POWER / INCOME rows only), `Shared/Moves/init.lua` if the giant needs a body-type entry, `studio/checks/Giant*.lua`, `studio/checks/ContractM7.lua` |
| scripter B (opus) | `Shared/Calendar.lua` (new), `Systems/Meter.lua` (new), `Systems/Calendar.lua` (new), `Systems/Punch.lua` (the `onPaid` seam only), `Systems/Upgrades.lua`, `Config/Meter.lua`, `Config/Upgrades.lua`, `studio/checks/Meter*.lua`, `studio/checks/Calendar*.lua`. Needs in Ids / Net / TestHooks: sends the lines to scripter A |
| animator-vfx (opus) | `Controllers/Giant.lua` (new), `Shared/Moves/sig/sp_giant.lua` (new), `Config/Feel.lua`, `Controllers/Feel.lua` (giant rows) |
| gui-designer (sonnet) | `Ui/EventChip.lua` (new), `Ui/Hud.lua`, `Ui/EventBanner.lua`, `Ui/BossPanel.lua`, `Config/Calendar.lua`, `Config/UiScreens.lua`, `Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua`, `Skins/*/Tokens.lua`, `Skins/*/Icons.lua`, `studio/checks/Screens*M7*.lua` |
| modeler-3d / orchestrator | `assets-src/models/m7/`, `studio/ImportGiant.lua`, `Skins/brickbrawl/Models.lua` (giant row; the gui-designer does not touch Models in W1) |

**W2 (Thu 3 Dec)**
| Role | Owns |
|---|---|
| scripter C (opus) | `Systems/ZoneGoals.lua`, `Systems/Underdog.lua`, `Systems/Offers.lua`, `Systems/Offline.lua`, `Systems/Shop.lua` (the `offer` field), `Config/ZoneGoals.lua`, `Config/Underdog.lua`, `Config/PetPrompts.lua`, checks for these |
| scripter D (opus) | ACCEPT-7 + Ids / Net / TestHooks owner for W2: `Shared/Ids.lua`, `Shared/Net.lua`, `Shared/TestHooks.lua` + `test-hooks.md`, `Data/Schema.lua` (the `b` pattern), `Config/Data.lua`; the rotation: `Systems/Rewards.lua`, `Config/Rewards.lua`; the bag: `Config/Bag.lua`, `Systems/Bag.lua`, `Systems/BagSwap.lua`; `Systems/FlagWorld.lua` (new) |
| scripter E (opus) | the carry stack: `Systems/Carry.lua`, `Systems/Hazards.lua`, `Systems/Base.lua`, `Systems/Fight.lua` (start while carrying; wins add to the stack), `Config/CarryStack.lua`, `Controllers/Carry.lua`, `Controllers/CarryOthers.lua`, `docs/controls.md` |
| gui-designer A (sonnet) | `Ui/ZoneGoal.lua`, `Ui/MeterBar.lua`, `Ui/Rewards.lua`, `Ui/Rebirth.lua`, `Ui/Hud.lua`, `Controllers/Ring.lua`, `Controllers/Arrow.lua`, `Controllers/Base.lua` (rarity, after the manager's pick), Names, Tokens, Icons |
| gui-designer B (sonnet) | `Ui/PetTile.lua`, `Ui/BonusChips.lua`, `Ui/FightOverlay.lua`, `Ui/Offline.lua`, `Ui/HussBar.lua`, `Ui/Pets.lua` (open the card from a tile, `offer` on BUY) |
| builder (sonnet) | `studio/BuildZone7Tease.lua`, `studio/BuildMeterTube.lua` (both into `ServerStorage.FlagWorld.<FLAG>`), `Controllers/MeterTube.lua` |
| animator-vfx (opus) | `Config/Feel.lua`, `Controllers/Feel.lua` (meter, underdog, zoneReady, bag 7 rows) |
| audio-specialist (sonnet) | `Config/Audio.lua`, `Controllers/Audio.lua`, `Skins/*/Sounds.lua` |
| modeler-3d | bag 7 in `tools/blender/` and `studio/BuildBags.lua` (after the manager approves the look) |
| qa-exploit-reviewer, performance-optimizer | read only; findings to `audits/` |

**P2-W1:** tech-lead: `Config/Zones.lua` (the switch, section 6), `Shared/Ids.lua`. scripter: the 45-site sweep (`Systems/Zones`,
`Roam`, `Events`, `Income`, `Upgrades`, `Controllers/Base`, `ZoneLighting`, `Ambient` ...), `Skins/*/Models.lua` loop. builder:
`studio/BuildZone7.lua`, `studio/BuildLaneEnd.lua`. **P2-W2:** scripter: `Systems/Hazards.lua`, `Shared/Hazards.lua`,
`Config/Hazards.lua`, `Systems/Boosts.lua`, `Config/Boosts.lua`, `Systems/RedPanda.lua`, `Config/Specials.lua`; animator:
`Shared/Moves/sig/z7_*.lua`, `sp_scrap.lua`; audio as W2. Names / Ids / Net owner in each P2 wave: the scripter.

## 8. Test hooks (`HFB_*`, read through `Shared/TestHooks.get`; each is added to `TestHooks.HOOKS` AND `team/test-hooks.md` by its owner in the same change)
| Hook | Kind, type | What it does | Owner |
|---|---|---|---|
| `Flag_<NAME>` | config, "on" / "off" | exists (PTR-0): forces a flag | - |
| `CalendarOffset` | config, number | seconds added to the server's calendar clock (Boss Hours, Titan Hours, Rush Weekend); Events.State follows, so clients agree | scripter A, W1 |
| `GiantForce` | state, string | `start[,s=<seconds left>]` a Boss Hour now (ignores the calendar, needs the flags); `soon` the 60 s warning now; `stop` ends it (running fights finish) | scripter A, W1 |
| `SetGiant` | state, string | `wins=<n>,window=<hour>|none`: the test player's `events.giant` (`none` removes the entry) | scripter A, W1 |
| `SetSpecial` | state, string | `<specialId>,stars=<0..4>,got=1|0`: the test player's `specials` entry | scripter A, W1 |
| `MeterSet` | state, string | `count=<n>` / `full` / `rest` / `reset` | scripter B, W1 |
| `MeterTarget` | config, number | replaces the target for fills that start while set | scripter B, W1 |
| `ZoneReadyReset` | state, boolean | clears the test player's `ZoneReady<n>` flags | scripter C, W2 |
| `UnderdogGap` | config, number | seconds; replaces both banner gaps (0 for checks) | scripter C, W2 |
| `OfferForce` | config, string | `fightLost` / `offlineCapped`: that tile ignores the time caps (never the owned, price or first-session rules); `none` | scripter C, W2 |
| `OfferReset` | state, boolean | clears `offers` and this session's tile counters | scripter C, W2 |
| `Day7Week` | config, number | `daily.weeks` as the rotation reads it | scripter D, W2 |
| `CarryLimit` | config, number | replaces the stack limit (1..3) | scripter E, W2 |
| `StompForce` | config, string | `hit` / `clear`, as `LogForce` | P2-W2 |
| `PandaEvery` | config, number | replaces the runner's 45 s | P2-W2 |
Every check that sets a hook clears it; the stand-in profile rule holds (`HFB_SaveOff` and `HFB_AgentGuard` set as the LAST edit step
and read back before any Play).

## 9. Conflicts with the spec, and calls made
- **`SPECIAL_LEVEL_CAP` lowers zones 3..6** (today `{ 3, 6, 10, 13, 16, 20 }`, S `{ 3, 6, 9, 12, 15, 18, 20 }`). The game is live
  since 30 Nov / 1 Dec and a Champ Roo needs seven claimed days, so the first one can exist from about 6 or 7 December. The table
  has no flag (a flag would let the cap go DOWN on its flip), so it must reach Live **in the first publish after W1** (a bug-fix
  build is fine), before any Roo can be owned. And while ZONE7 is off the top cap is 18, not 20, for anyone who beat zone 6
  (levels 19 and 20 wait for zone 7). Asked in `manager-todo.md` (default: as S). TEAM CALL M7-CT-3.
- **CalendarSeen needs one c2s remote** (`Profile.Seen`): the "!" on the chip is the only M7 fact only the client knows. The giant
  and meter rule (no remote) holds. TEAM CALL M7-CT-4.
- **Pet tile "opened" / "bought"** ride `Shop.OfferSeen` and `Shop.Buy` growth (no new remote), validated against the server's own
  pending offer. TEAM CALL M7-CT-5.
- **Two flags for the giant**, as P lists them: GIANT and BOSS_HOURS, both needed. Titan Hours and Rush Weekend sit under CALENDAR
  (S 4 puts them in the calendar). TEAM CALL M7-CT-6.
- **Four new flags** (`ZONE7_TEASE`, `CARRY_STACK`, `BAG7`, `BASE_RARITY`). P says the bag needs no flag; it gets one because a
  publish between the model and its skin rows would otherwise show a half-built bag, and a flag costs one line. The teaser gets its
  own flag so it can go live with part one while ZONE7 stays off. TEAM CALL M7-CT-7.
- **World pieces behind a flag** live in `ServerStorage.FlagWorld.<FLAG>` and are parented into Workspace by `Systems/FlagWorld`
  (P W0-FLAGS item 5's first option). TEAM CALL M7-CT-8.
- **FIX-RUN** is in the working tree now (not on the board), owned by the gui-designer until it is checked on screen; W2's
  FightOverlay owner starts after it lands.
- **ZONE_MIX row 2** ships `76.38` (totals 100 with six columns); S's seven-column row has `76.375` + `0.005` for zone 7. Z7 holds S's
  row; the shipped row is untouched (the spin and today's odds stay byte for byte).
- **Ids.SPECIALS vs SAVE_SPECIALS** (R0 TEAM CALL M7-R0-2) stands: an id joins `Ids.SPECIALS` only with its skin rows.
