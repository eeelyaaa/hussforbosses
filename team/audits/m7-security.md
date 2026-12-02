# M7 part one security review (W1 + W2; qa-exploit-reviewer, opus, 2026-12-02)

**Verdict: 0 CRITICAL, 1 HIGH, 2 MEDIUM, 4 LOW.** Plan gate item 5 is **not met** until H1 is fixed (or CARRY_STACK stays off
for Live). No M7 remote lets a modified client mint cash, Power, bosses, stars or giant wins. The one real hole is the carry
stack: a carrier who starts a fight is exempt from the carry movement check, and Base's place/sell paths do not refuse during a
fight, so an exploit client can teleport a carried boss home and skip the carry walk and every hazard (H1). It needs the
CARRY_STACK flag on (a limit above 1), so the live game (flag off) is not exposed today.

**How this was established:** paper review, read-only, of the working tree against `b799e51` (`git diff b799e51 -- src/` plus the
four untracked new systems) on 2026-12-02, while a merge agent edits in parallel: line numbers are as read today. **Nothing was
run.** The Studio MCP reported "Connection closed" when the session started, so no `studio` lock was taken and no play-mode
exploit test ran; every finding below is read from code and is `UNVERIFIED` in play until the test plan at the end runs.
Nothing in `src/` or `studio/` was edited.

Read: `Systems/Giant` (all), `Fight` (diff + `canStartRoamer`, `finish`, `freeze`), `Roam` (diff, `markBeaten`), `Carry` (diff,
`step`, `watch`, `onLeaving`), `Hazards` (diff), `Base` (`freeSpotCount`, `carriedNeedingSpots`, `payload`, `tryPlace`,
`tryPickUp`, `trySwap`, `trySell`, `tryDrop`, `trySellPlaced`, `tryTakeCrate`, `placeOp`), `Rewards` (diff), `Offers`, `Underdog`,
`Calendar`, `Meter`, `ZoneGoals` and `FlagWorld` (skim of writes and handlers), `Offline`, `Income`, `Shop`, `Punch`, `Upgrades`
(diffs), `StarterPack.offerSeen`, `Data/Session` (`apply`, `mutate`, `claim`, `prepare`), `Data/Schema` (diff, CLAIMS,
PROTECTED), `Shared/Net` (M7 block, `onServerEvent`), `TestHooks.get/onSet`, `Config/Features`, `Config/Data`, the contract
(`requirements/m7-contract.md`) and `audits/m6-security.md`.

## HIGH

### H1. A carrier in a fight escapes the carry movement check; place, swap and sell do not refuse during a fight (teleport home past every hazard)
- **Where:** `Systems/Carry.lua:283-290` (`heldByFight`), `:852-854` (the `step` branch that sets `samples[player] = nil` and skips
  `checkMove` and `keepInBase` while `Fight.get` or `Fight.isFrozen`), `:304-306` (`applySpeed` returns). `Systems/Fight.lua:936-945`
  (a carrier may start a fight under `Carry.limit`). `Systems/Fight.lua:224-233` (`freeze` only sets WalkSpeed / Jump to 0, which a
  client with network ownership ignores). `Systems/Base.lua:400` `tryPlace`, `:519` `trySwap`, `:575` `trySell`, `:736`
  `tryTakeCrate`, `:475` `tryPickUp`: none checks `Fight.get(player)` or `Fight.isFrozen(player)`.
- **Why it is new:** before M7 a carrier could never be in a fight ('carrying' refusal), so the movement check covered every
  carrier. CARRY_STACK makes "carrying AND fighting" a normal state and turns the check off for it.
- **The exploit (exploit client, rebirth >= 1 so the limit is 2):** win a zone-6 fight (boss on the head), walk to any roamer and
  start a fight (allowed: 1 < 2). While the fight runs (or during the `KNOCKDOWN_S` after a loss, when `frozen` is still set),
  move the character client-side to the own plot: no `checkMove`, no pull-back. Fire `Base.Place` for a free spot: `tryPlace`
  checks carrying, own plot and `inRange` only, so the boss is placed. When the fight ends, `samples` restarts empty at the new
  position, so nothing is pulled back afterwards either. Repeat every trip: the carry walk and the six hazards, the risk the whole
  loop is built on, are skipped. With the same window a carried boss can also be sold at home (`trySell` reads `insideOwnPlot`).
- **Fix (scripter E, owner of Carry / Base for W2):**
  1. In `Carry.step`'s `heldByFight` branch, do not clear `samples`. Keep the last good sample (the position at fight start, or
     the fight spot Fight pivots the player to) and, while held, pull the carrier back to it if the root moves more than a small
     radius (Fight knows the spot: expose `Fight.spotOf(player)` or record the pivot in `Fight.onStart`). When the hold ends, seed
     `samples` with that held position, not the current one, so a jump made during the hold is caught on the first step after.
  2. In `Base.tryPlace`, `trySwap`, `trySell`, `tryTakeCrate` and `tryPickUp`, refuse `'fight'` while `Fight.get(player) ~= nil`
     or `Fight.isFrozen(player)` (as `tryDrop` already does).
  3. Add a check: a carrier in a fight whose root is moved 200 studs is put back and `Base.Place` answers `fight`.

## MEDIUM

### M1. A giant win's boost is a second write after the hour is saved
- **Where:** `Systems/Giant.lua:327-362` (the claimed mutate writes `events.giant` for the hour) then `:368-373`
  (`Boosts.addTimed` for `kind == "boost"`, a separate write; a refusal only warns).
- **Scenario (unlucky player, no exploit):** win 6+ in an hour where `Boosts.addTimed` refuses (the timed boost table at its
  bound, a Boosts claim refusal): the hour is used, `GiantWins` goes up, the reveal says `boost = true`, and no boost exists. No
  dupe is possible this way (the order fails safe), but the shown reward is not the granted one.
- **Fix (scripter A):** add the boost inside the same claimed mutate with a pure Boosts op (`Session.ops`-style, under a token
  allowed both `events` and `boosts`), or, if Boosts must stay its own writer, set `reveal.boost = false` and log
  `winRefused why=boost` when `addTimed` fails so the client never shows a reward that was not given.

### M2. A crate take can leave the top boss with no spot it may use (stack stuck)
- **Where:** `Systems/Base.lua:141-152` (`freeSpotCount` counts the carried picked-up boss's own spot as free), `:757`
  (`tryTakeCrate` compares it to `carriedNeedingSpots`), `:425-428` (`tryPlace` refuses `'taken'` because the picked-up boss is still
  on that spot in the profile and is not the top).
- **Scenario (honest player):** all spots full but one boss S picked up (stack [S]), take a crate boss C: allowed (1 free > 0
  needed). C is on top; its only spot is S's, where `tryPlace` answers `taken`; S cannot be placed first because it is not the
  top. The player must sell C or drop the stack. Not a dupe (drop returns both), but a trap that reads as a bug and can lead to
  an unwanted sale.
- **Fix (scripter E):** in `tryTakeCrate` (and a fight push while a spot boss is held) do not count the held spot boss's spot as
  free for a NEW boss (`freeSpotCount` minus 1 when the stack holds a spot boss), or let `tryPlace` place the spot boss from any
  stack position when the tapped spot is its own.

## LOW

- **L1. `Giant._failNextWrite` is not gated to Studio** (`Systems/Giant.lua:281, 328-331`). Only server code can set it and nothing
  does on Live, so it is inert; gate it with `RunService:IsStudio()` like `Punch._firePaidForTest` (`Punch.lua`) and list it in
  `test-hooks.md` as a check seam.
- **L2. Sell-and-win-back each Boss Hour** (`Systems/Giant.lua:289-291`, `rewardFor` 'back'). Selling the giant and winning it
  back each hour turns each win into its sale value (20 s of its income) instead of a star or boost. Within the spec
  (`SOLD_RETURNS`), capped at one win per hour, and worth less than a star; noted so the game-designer can confirm it is meant.
- **L3. The tile report shares the Starter Pack's remote** (`Systems/Offers.lua:372-380`, `StarterPack.lua:176`). Every
  `Shop.OfferSeen { offer }` also passes through StarterPack's `Net.onServerEvent` (rate 1 / s) and is ignored there by its key
  check; harmless, but a tile report and a Starter Pack report in the same second drop one of them as 'rate'. Analytics only.
- **L4. The meter counts the client-reported grade** (`Systems/Meter.lua:101-113`, `Punch.lua` `firePaid`). The grade is the one
  client value the game believes, already bounded by Punch's rate, place and state; a cheat client fills the meter no faster than
  a player who lands every beat perfectly, and the reward is a shared timed boost. Accept; listed so nobody widens the grade later.

## Found sound (read from code)

- **Giant win twice an hour / failed write / server hop / rejoin mid-fight.** `Giant.canFight` refuses `wonThisHour` from the saved
  `events.giant.window`; `resolveWin` re-checks the window on the copy inside ONE claimed `Session.mutate` (`raced`), so two
  finishes or two fights cannot both grant. `Session.apply` is copy, validate, commit: a refused or erroring mutate applies
  nothing and the hour is not used; `Fight.finish` skips `markBeaten` then (`Fight.lua:368`). The grant and the hour live in one
  record and are saved together, so a crash rolls both back; a hop waits on the session lock and the next server computes the
  same hour index from the clock (`Shared/Calendar.bossHour`), so a saved win refuses there too. A leave or death mid-fight is a
  loss: nothing granted. The giant is never carried (`Carry.lua` onEnd `not f.giant`), never captured or taken (`Roam` capture,
  `isTaken`), and its Power is server-read once at start. Off flags: every giant start answers 'bad' before any state is read.
- **Stars and 'first'.** `specials` is a protected field written only under the Events or Rewards claim; Schema bounds stars 0..4;
  `Schema.track` never removes a specials entry, so 'first' / 'new' happen once per account. 'back' needs the special in neither
  bosses nor crate, and a carried crate or spot boss stays in the profile while carried, so carrying it never fakes a sale.
- **The rotation.** `day7Of` runs on the view for the quote and again on the copy inside the claim's one mutate; any change
  (sale, star, week) answers 'stale' with nothing written; `claimBusy` serialises claims. A second Champ Roo cannot be granted
  while one is owned (gap G5 closed). `Day7Week` is read through `TestHooks.get` (nil outside Studio).
- **The carry pile.** `tryGrab` reads only the caller's own stack: another player's pile, a placed uid or a made-up uid is 'uid'.
  `begin` refuses at the limit, a second spot boss and a uid already in the stack; `tryTakeCrate` refuses a crate boss already on
  the head; `trySwap` refuses selling a spot whose boss is on the head. Leave, death, respawn and the grab timer end the whole
  stack by origin: fight bosses are gone, crate bosses never left the crate, spot bosses never left `bosses`, so nothing is
  saved twice and nothing of the stack is saved (`onLeaving` runs before the final save). Rebirth refuses while carrying or with a
  pile down. The limit is server-side (`Carry.limit`, live rebirths; the hooks only in Studio).
- **Offers.** `Shop.Buy`'s `offer` is read after every price and eligibility check and only feeds analytics; `Shop.OfferSeen`'s
  `offer` must match the pending tile (key, pass, window) and is rate-limited; `offers` is written only under the Offers claim, by
  the server's own decision. Nothing a client sends changes a price, a grant or eligibility.
- **Meter.** No client remote; counts only server-accepted bag releases (`Punch.onPaid`, fight punches excluded), the target is
  server-set, the reward is the server's `Boosts.addTimed`, and the `HussMeter` folder is server-written and absent while off.
- **`Profile.Seen`.** Rate 1 / s through `Net.onServerEvent`, table only, `key` in `{ calendar }`, no extra keys, flag on, once per
  session, writes one true-only flag. Nothing else is reachable.
- **Underdog, ZoneGoals, Offline, Income, FlagWorld, Events.** No new c2s input; decisions from server fight and profile state;
  Offline's `cappedS` / `vaultCash` are reads for display (no extra cash); Events' remotes ignore c2s; FlagWorld only reparents
  server-built pieces.
- **Flags.** `Features.on` reads `Config.Env` (`RunService:IsStudio()`) and Studio-only hook overrides; the client's copy is a
  read-only folder the server writes. Every M7 server path checks its flag (giant 'bad', `Profile.Seen` 'off', Offers 'off',
  Meter disabled, Underdog / Offline / Shop fields absent, `Carry.limit` 1).
- **Save writes.** One owner per protected key holds, with two named shares: `specials` by Events (giant) and Rewards
  (rotation), both by the contract, both inside claimed atomic mutates on the one in-memory record under the session lock.
  ACCEPT-7: the `b` pattern only for `Ids.isSecondTier` zones/tiers within `LIMITS.zones`; no remote takes a client creature id.
- **Test hooks.** Every new hook (`CalendarOffset`, `GiantForce`, `SetGiant`, `SetSpecial`, `MeterSet`, `MeterTarget`,
  `Day7Week`, `CarryLimit`, `OfferForce`, `OfferReset`, `UnderdogGap`, `ZoneReadyReset`) goes through `TestHooks.get` / `onSet`,
  which return nil / connect nothing outside Studio; a value saved in the place does nothing live.

## Not reviewed

- Client modules (`Controllers/Giant`, `Ui/EventChip`, `Ui/PetTile`, `Ui/MeterBar`, ...) beyond what they send; the new client
  sends are `Profile.Seen` and the `offer` field only (contract section 1), not re-grepped in every client file.
- `Systems/Bag` / `BagSwap` (BAG7) and anything in part two; `Shared/Calendar` beyond `bossHour` being the shared formula.
- `Data/Session` save, release and shutdown paths (unchanged since M6's review).

## Test plan (play mode, holding `studio`; none ran in this review)
1. H1: rebirth 1, carry a fight boss, start a fight, move the character 200 studs to the own plot from the client (Studio command
   bar on the client), fire `Base.Place`. Today: placed. After the fix: put back, `Place` answers `fight`. Repeat during the
   knockdown after a loss.
2. Giant: win, then fire `Fight.Start z1_giant` again in the hour (`wonThisHour`); set `Giant._failNextWrite` and win (nothing
   granted, `GiantWins` unchanged, fight again allowed); win, leave, rejoin in another Studio server in the same forced hour
   (`wonThisHour`).
3. Pile: two players; A drops a 2-stack, B fires `Carry.Grab { uid = <A's uid> }` (refused 'uid'); A leaves with a 3-stack of
   crate + spot + fight (crate count and spot unchanged after rejoin, fight boss gone).
4. Rotation: quote day 7, sell Champ Roo, claim (answers 'stale', nothing granted), claim again ('back').
5. Flags off (`Flag_<NAME> = off`): `Profile.Seen`, `Shop.OfferSeen { offer }`, `Fight.Start z1_giant` all refused or ignored,
   no `HussMeter` folder, no M7 field in any payload.
6. Published build only: a Boss Hour across two live servers (the same hour index, one win per account across both).
