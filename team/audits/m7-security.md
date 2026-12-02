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

## Addendum 2026-12-03: `Shop.CouldHave` and `Shop.openAt` (scripter-presave2, opus; pre-save regression)
Read of the working tree after `42c70a9` (COULD-HAVE and LOCKED-SPOTS, uncommitted): `Shared/Net.lua` (the `Shop.CouldHave` entry,
`onServerEvent`, `rateOk`), `Systems/Offers.lua` (`canShowCouldHave`, `askCouldHave`, the `Shop.CouldHave` handler in `start`,
`validReport`, `opened`), `Systems/Shop.lua` (`cachedPrice`, `promptOpen`, `id`), `Systems/Passes.lua` (`owns`, `answered`),
`Ui/Shop.lua` (`openAt`), `Controllers/LockedSpots.lua` (its callers). Run, not only read: FlagsOffM7 O8, O10f, O11 (play, every
Live-off flag off from the server's start: the real remote from the client answers `{ ok = false, reason = "off" }`, nothing pending),
CouldHave a (play, the caps in order) and CouldHave edit (the client half). **Verdict: 0 CRITICAL, 0 HIGH, 0 MEDIUM, 1 LOW, 1 INFO.**

**`Shop.CouldHave` (RemoteEvent, both ways; c2s `{ pet }`):**
- **Type:** `Net.onServerEvent` drops a non-table payload (`shape`) before the handler; `askCouldHave` accepts only a string that is a
  key of `Config.PetPrompts.COULD_HAVE.PETS` (two pets) and answers `bad` for anything else. The reply echoes at most 40 characters of
  the pet string. No number, position or price is read from the client.
- **Rate:** `rate = 2` per player per second (`Net.rateOk`, a sliding one-second window), checked before the handler runs.
- **State:** the server decides everything from its own state, in this order: flag `off`, `bad`, `profile`, `tutorial`, stand-in id,
  `price` (the server's cached Roblox price), `passes` not yet answered, `owned` (the server's pass cache: an owner never gets a line),
  `busy` (in a fight, a Robux prompt open, a tile or line pending), `tile` (a pet tile in the last 2 minutes), then the time caps
  (3 per session, none in the first 5 minutes, 4 minutes apart, 15 minutes per pet). `OfferForce` lifts only the time caps and is a
  Studio test hook (`TestHooks.get` answers nil on Live).
- **Cannot change a price or eligibility:** the answer is only "draw the line or not". The tap opens the pet's card on the client; the
  only purchase path is the unchanged `Shop.Buy`, where the server uses its own product id; the `offer` field there is attribution only
  (validated 1-32 chars, `validReport` accepts `couldHave` only as the pending offer). Nothing is written to the save (session memory).
- **Cost to the server when spammed:** every path is O(1) table reads (`Shop.cachedPrice`, `Passes.owns/answered`, `Fight.get`,
  `Shop.promptOpen` are cache lookups; nothing yields, no DataStore, no MarketplaceService call) plus one `FireClient` reply. A refusal
  adds one row to `Offers.stats.log` (capped at 100) and bumps a counter keyed by a fixed reason word (bounded set). Analytics fire only
  on a SHOWN line (max 3 per session) and once per opened / bought (de-duplicated keys). At 2 per second the reply traffic is a few
  dozen bytes a second per player.
- **LOW-CH-1:** a refused ask still sends a reply with the reason word (`owned`, `tutorial`, `early`, ...). It tells a client nothing it
  cannot already see (its own passes, its tutorial state) and it is rate-limited; keep as is (the client needs `ok = false` to back
  off). No change.
- **INFO-CH-2:** an accepted line sets the session's pending offer for `LIFE_S + 6` = 14 s (120 s once the card is opened), which blocks
  a pet tile for that long; at most 3 times a session, so a client cannot use it to suppress tiles beyond that.

**`Shop.openAt` (client only):** `Ui/Shop.openAt(key)` opens the shop screen scrolled to a card (or scrolls an open one). It sends
nothing to the server, opens no purchase prompt (the player still presses BUY, which is the unchanged `Shop.Buy` path) and grants
nothing. Its callers (`Controllers/LockedSpots`, own plot only) pass `Config.Base.EXTRA_PASS`. No server surface.

**Live with flags off (the build being saved):** PET_PROMPTS is off for Live, so the remote answers `off` to every ask (FlagsOffM7
O8/O10f/O11 21/0). Item 5 of the part-one gate: no new remote without validation; this addendum finds no CRITICAL or HIGH.

## Addendum: ADMIN-GIFT, the creator's pet gifts (scripter-gift, 2026-12-02)
Scope: `Systems/AdminGift`, the `Passes.owns` change, `Profile.Gift` / `GiftAccess` / `GiftState` / `Gifted`, `Ui/AdminGift`,
`studio/GiftPending.lua`. Not behind a flag: it ships with the next publish. Read against the `roblox-security` and `roblox-networking` skills.

**Who may use it.** `AdminGift.isCreator(player)` runs on the server at the top of EVERY `Profile.Gift` call and before every send of
panel data: the caller must be a `Player` parented to `Players` and its `UserId` must be in `Config.Admin.CREATORS` (one list, `{ 28683760 }`).
No client value takes part (no name, no flag, no "I am admin" field). The client's GIFT button is cosmetic: a forged client that builds
it, or fires `Profile.Gift` by hand, is refused. The only override is the `AdminAs` test hook, behind two gates: `AdminGift.seam.isStudio()`
(`RunService:IsStudio()`) and `TestHooks.get` (nil outside Studio). Check H2 turns the first gate off with `AdminAs = creator` set and the
non-creator is still refused. A hook saved into the place by mistake does nothing on Live and `TestHooks.warnIfSetLive` names it.

**Non-creators.** Refused silently: no reply, nothing written, nothing sent (checks N1-N4, play P3). Each refusal is counted and logged
once per player per server visit as ServerIssue `adminRefused` (Analytics' own once-guard: spam cannot flood analytics). They are never
sent `GiftAccess` or `GiftState`; `GiftAccess { on = false }` goes only to someone previously told `on = true` (Studio hook only). The
remote instances are visible to everyone (all remotes are); knowing a remote's name grants nothing.

**Arguments.** `action` one of six fixed words; `userId` `Net.isInt` (NaN, fractions, strings, huge numbers refused); `petId`
`Net.isOneOf(Config.Pets.ORDER)` and must map to a pass; a give/remove target must be a Player in THIS server with a live profile
(`target`). Order: creator, shape, action rate, target, ownership, write (B1-B3). A creator's refusal answers with a fixed reason word.

**Rate.** Front door: `Net.onServerEvent` token bucket at `GIFT_RATE` 4/s (burst 8, L2). Then give/remove/pend/unpend/peek share
`ACTION_RATE` 3/s (sliding window, L1). Each list reply is O(players x 7) table reads, at most 60 rows; pushes to creators are debounced.

**Economy and saves.** A gift writes one key in `flags` (bounded: 7 possible keys, each <= 40 chars, value `true`); `Schema.validate`
accepts it (G6). A give never touches cash, Robux, receipts or `purchases`; it never fires `Passes.onPurchased` (G4), so no purchase
analytics, no revenue line, no Offers "bought", no Shop "GOT IT" card (play P6). Remove clears only the gift flag; a pet bought through
Roblox stays owned and 'remove' on it answers `notGifted` (R3, R4). Gifts survive reload (G7) and rebirth (G8, P8).

**Pending gifts (offline).** Written to a separate store (`HFB_<Env>_PendingGifts`, key `gift_<UserId>`), never to another player's save
(no session-lock fight). Values are rebuilt by `cleanEntry` on every read and write: only pet ids, `from` <= 40 chars, `at` an int; junk
is dropped and counted (P5, P12), so the entry is bounded (7 keys). Applied only to a live, saving profile, cleared only after a successful
save (P6-P10). The creator path validates the UserId (int >= 1) and is rate-limited; non-creators cannot write (P1). `studio/GiftPending.lua`
is edit-mode only, refuses without four explicit attributes (no default store), and is the only Studio code that names the Live store.

**Findings.** No CRITICAL or HIGH. LOW-AG-1: anyone can see the four remote names (all remotes are visible); accepted. INFO-AG-2: the
creator's account is the single key to free pets; if that account is compromised, an attacker can gift pets (cosmetic + benefits, no
Robux moved). Mitigation is the account's own 2-step verification (manager's). INFO-AG-3: a gift toast carries the giver's user name,
which every player can already see.
