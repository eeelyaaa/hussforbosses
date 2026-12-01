# Playtime rewards: security read (PTR-SEC)

qa-exploit-reviewer (opus), 2026-12-01. Read-only, on paper: no Studio, no code edited, nothing committed. The Studio MCP was not
connected in this session, so nothing below was run; the builder's scripted results are in `verification/playtime-rewards.md`.
Skills: roblox-security, roblox-networking, roblox-data.

Code read (uncommitted working tree): `Systems/PlaytimeRewards.lua`, `Config/PlaytimeRewards.lua`, `Config/Features.lua`, the
PlaytimeRewards block and `Net.onActivity` at the end of `Shared/Net.lua` (plus `onServerEvent`, `rateOk`, the validators),
`Data/Schema.lua` and `Data/Migrations.lua` (v6 -> v7), `Config/Rebirth.lua` KEPT, `Main.server.lua`, and what they call:
`Data/Session.lua` (mutate, claim tokens, save, load, leave, the temp-profile retry), `Systems/Rewards.lua` (today, cashFor,
incomePerSecond), `Systems/Boosts.lua` (addTimed), `Shared/TestHooks.lua` (get, onSet), `Ui/Playtime.lua` (the client's asks).
Plan: `requirements/playtime-rewards.md` sections 2, 4, 5. Builder notes: `decisions.md` PTR-S-1..9.

**A fact that shapes the whole read:** `Session.mutate` is in memory only (Session.lua:257-280). The DataStore is written by the
autosave (`Data.AUTOSAVE_S` = 60) and the leave, one `UpdateAsync` of the whole record. So a claim's bit and its cash are always in
the same record and are saved or lost together; a "failed write" in this system means a refused mutate (validation), never a half
grant. Playtime adds **no DataStore writes**.

## Findings

### BLOCKER
None.

### SHOULD FIX

**SF-1. The validator ties `playtime.claimed` to today's ladder length: shortening `GIFTS` later breaks every affected save.**
`Data/Schema.lua:842` checks `claimed` against `2 ^ #Config.PlaytimeRewards.GIFTS - 1`, read at call time.
- Steps: today the ladder has 8 gifts; a player claims gift 8 (bit 7 set, `claimed` up to 255). Later the ladder is changed to 6 gifts
  (Q-PTR-1's own alternative) and published. (1) Every live mutate for that player runs `Schema.validate` on the whole profile
  (Session.lua:254) and is refused: no cash from pads, no punches saved, no claims, for the rest of that UTC day. (2) The autosave's
  `Schema.validate(rec)` fails (Session.lua:522): nothing written. (3) On the next join in the same UTC day the load answers `invalid`
  (Session.lua:667-671), which is in `NO_RETRY`: a temp profile, nothing saved for that visit.
- Not reachable while the ladder stays at 8, so not a blocker for today's flag. It is a trap for the first config change.
- Smallest fix: validate against a fixed cap that does not follow the config, for example `int(pt.claimed, 0, 0xFFFF)` (16 gifts),
  and have the system ignore bits above `#GIFTS` when it reads them (it already only tests bits 1..#GIFTS). Owner: data-engineer.

**SF-2. The client asks for a State by itself, and that ask counts as activity: an AFK player's clock gets extended.**
`Ui/Playtime.lua:193-205` (`poll`, once a second from a view) fires `PlaytimeRewards.State {}` when its local count has passed the next
gift and no unlock State arrived within 3 s (at most every `STALE_ASK_S` = 6 s, only while the server says `active`).
`Net.onActivity` (Net.lua:524-536, hooked at PlaytimeRewards.lua:753-755) touches the idle timer for every c2s remote, this one included.
- Steps (no exploit): a new player walks away at 1:55. The server unlocks gift 1 at the first tick after 2:00 (up to 5 s late, the
  tick is 5 s). If the State is 3 s or more late, the client asks; the ask resets `lastActive`, so the clock runs another 180 s, to
  about 5:03. Gift 2 unlocks at 5:00-5:05; the same race can extend it again to about 8:05. Gift 3 (10:00) breaks the chain (gap 300 s
  > 180 s). Elsewhere each unlock inside an active window can add up to 180 s.
- Bound: a few minutes of clock per day, mostly gifts 1 and 2 (floors $100 and a 5-minute 2x Power). Small, but it breaks the plan's
  idle rule (2.2: active = movement or a remote, meaning a player action) with no player action at all.
- Smallest fix: in the activity callback skip the system's own ask: `Net.onActivity(function(player, family, name) if family ==
  "PlaytimeRewards" and name == "State" then return end touch(player) end)` (PlaytimeRewards.lua:753). Owner: scripter.

**SF-3. After a temp profile is replaced by the real one, the clock keeps the temp count (lower), so gifts reached earlier today look locked.**
`Session.lua:705-724` (`retryInBackground`) swaps the real record in with `commit`, which replaces the contents of the **same table**.
So `mem.ref == p` still holds (PlaytimeRewards.lua:479), `join` does not re-run, and PTR-S-7's "temp -> real restarts the clock from the
new record" does not happen on this path. The `playtime` listener (PlaytimeRewards.lua:813) follows the record only when the day
differs or the record is lower.
- Steps: play 40 minutes in server A, hop to B while A's final write is slow; B's load sees A's lock for 15 s, gives a temp profile
  (fresh: `playtime.day = 0`, the clock starts at 0 today), then swaps the real record in (today, 2400 s, bits). Memory stays at the
  temp count; `secondsToday` returns memory (PlaytimeRewards.lua:164-166), so gifts 5 and 6 read `locked` / `notYet` until the player
  plays those minutes again. `flush` never lowers the record, so nothing is lost and the next server is right.
- Not exploitable (it under-pays). Smallest fix: in the listener also follow a higher record on the same day:
  `if value.day ~= m.day or value.seconds > m.seconds or value.seconds < ... then` (or set `m.seconds = math.max(m.seconds,
  value.seconds)` when the day matches). Owner: scripter.

### NOTE

**N-1. Cheapest AFK clock (question 1), accepted by the plan.** Any c2s contract remote with a table payload every < 180 s keeps the
clock running; an exploit can fire `PlaytimeRewards.State {}` (or move its own character, which it owns) for free. PTR-S-1 also counts
calls the rate limiter drops (Net.lua:529-535 listens on the raw `OnServerEvent`), which adds nothing for an exploiter (one legal call
per 3 minutes is enough). Without an exploit: anything that moves the root 4 studs between two 5 s samples counts, including server-made
movement (a hazard push, a respawn teleport), so standing in a hazard lane may keep the clock going. Bound: the 8 gifts a day, 15 minutes
of income in cash plus 15 minutes of each boost, per account per UTC day; nothing is unbounded. Plan 4.4 accepts this. Nothing to fix
for release; if the funnel shows heavy 60-minute completion with low other activity, tighten the activity source list then.

**N-2. Old quotes (PTR-S-3) can pay more than the current state, but never more than waiting would have.** A quote holds the amounts of
all 8 gifts at the income when it was made (PlaytimeRewards.lua:210-231), valid 300 s, last 3 kept. If income drops after the quote
(a rebirth resets bosses, a boss sold), a claim with the old key pays the old, higher amount, even for a gift that unlocks after the
quote. Example: quote at 17:00 with income X, rebirth at 17:30, gift 5 unlocks at 20:00, claim with the 17:00 key before 22:00: 3 minutes
of income X instead of the $750 floor. The same player delaying the rebirth to 20:00 gets exactly that, so the gain is moving a rebirth
up to 5 minutes earlier. It cannot pay twice: the bit is checked and set inside one synchronous mutate on the record copy
(PlaytimeRewards.lua:664-683). No fix needed; if wanted, drop the kept quotes on a rebirth (`quotes[player] = nil` when `rebirths` changes
in the listener at 818).

**N-3. Income cannot be inflated past the player's legit best (question 8).** `Rewards.incomePerSecond` (Rewards.lua:206-218) is placed
bosses (not carried) x rebirth multiplier x non-timed boosts (owned pet passes). Every term is something owned; placing every owned boss is
the normal state, so there is no temporary peak to time a claim against. Timed boosts are excluded (a 2x Cash gift never doubles a cash
gift). This is the same measure and the same bound as the daily reward. Carry-over uses the same function at the turn or the next join.

**N-4. Double grants (question 2): none found.**
- Two Claims in one frame: the handler does not yield between its checks and the mutate; the mutate re-checks the day and the bit on the
  copy and sets the bit and the cash together (664-683). The second gets `claimed`. `claimBusy` is a courtesy, not the guard.
- Claim vs day roll: a claim on a stale profile day calls `rollDay` first (634-640); a quote of another day, or a profile still on the old
  day after a refused roll, answers `stale` (642). The carry-over mutate is guarded by the old day inside the mutate (358-361).
- Claim vs save failure: bit and cash are in the same record; a lost autosave or crash loses both. The boost is a second mutate
  (`Boosts.addTimed`, Boosts.lua:386-402) right after with no yield; if that one is refused the bit is set and the boost lost (a loss to
  the player, never a gain; see N-7).
- Claim during leave: `onLeaving` runs `leaveFlush` -> `forget` (547-563) before the final write; later Claims find no `mem` and answer
  `state`.

**N-5. Sessions and versions (question 3).** Rejoin and server hop continue the day's clock and bits (flushed in `onLeaving`, loaded with
the record). Two servers: the record's session lock (Session.lua:546-549, 653-656) means only one server saves; the second gets a temp
profile (fresh record, never written), on which gifts pay floors and vanish with it. v6 code reading a v7 record answers `newer`
(Session.lua:542-545 and 649-652): temp profile, never written, no retry. v7 code reading v6: `Migrations.steps[6]` adds the default,
idempotent; reconcile fills missing fields (Schema.lua:379); validator rejects other shapes. Rebirth keeps `playtime` (Rebirth.lua KEPT).
**Release note for the manager:** the v7 bump ships with this build **even with the flag off**. After publishing, use "Migrate to latest
update" (or shut down old servers): until then a player whose record became v7 and who lands on an old v6 server sees a fresh temp
profile (nothing lost, nothing saved there). Rolling the place back to a v6 version later does the same to every v7 player.

**N-6. Day roll and carry-over (question 4).** Granted once: online at the first tick after midnight (step, 483-492), or at the next join
(join -> rollDay, 461), across any number of missed days (only the last played day's unlocked gifts, at the income then). Guarded by
`x.playtime.day ~= oldDay` inside the mutate. PTR-S-5 (carry-over before `tutorialDone`): no abuse, the time was really counted (the
tutorial can be skipped through `Tutorial.Skip` anyway), and the floors are small ($8,150 cash in total plus boosts, once per day).

**N-7. The boost is granted outside the claim's mutate.** Gifts 2, 4, 6 (boost only) set the bit in the first mutate and add the boost
in a second. If the second is refused, the player keeps nothing and cannot claim again. No exploit; for exact "shown = granted", the
boost expiry could be written in the same mutate (the claim would need the `Boosts` claim token too). Optional.

**N-8. Flag off on Live (question 5): holds.** `Features.on` reads `Config.Env` (`IsStudio` -> "Studio" else "Live") and the hook only
through `TestHooks.get`, which returns nil outside Studio (TestHooks.lua:179-185). `HFB_PlaytimeSeconds` is connected only under
`isStudio` and `TestHooks.onSet` refuses outside Studio (TestHooks.lua:204-208); `HFB_DailyDay` goes through `TestHooks.get`. The
`AttributeChanged` hook in `Features.publish` is Studio only. Clients cannot write server attributes; `ReplicatedStorage.FeatureFlags` is a
copy for drawing. With the flag off: no loop, `Net.onActivity` not hooked, `State` c2s returns without sending, `Claim` answers `off` and
writes nothing, the join / leave / changed hooks find no `mem` and do nothing. What a client can read: the remote names and the list of
every flag name (including unreleased M7 names such as ZONE7, RED_PANDA) as attributes; no values or rules. Harmless for security; a
datamining spoiler at most.

**N-9. Remote validation and cost (question 6): holds.** Both c2s remotes go through `Net.onServerEvent` (rate 2/s each, non-table
dropped). Claim: `Net.isInt(index, 1, #GIFTS)` (NaN and inf rejected first, Net.lua:685-700), `Net.isShortString(quoteKey, 64)` (type,
then length, then `utf8.len`), empty key refused; extra keys ignored; no client number reaches an amount. Cost per call: State = one GUID,
one `incomePerSecond` (loop over placed bosses), one ~1 KB reliable event; Claim refusals = one small Result (stale adds one State). No
call writes to a DataStore. Spam at the rate limit is cheap. The activity listener adds one connection per c2s remote, O(1) per event.

**N-10. Save (question 7).** Write budget: zero extra DataStore writes (flushes are in-memory mutates every 30 s, each a profile copy
and validate: cheap). Crash loss: up to `AUTOSAVE_S` + `FLUSH_S` (about 90 s) of clock, not the 30 s the module header says
(PlaytimeRewards.lua:12-13; plan 2.2); claims roll back together with their cash, so no duplication. Migration and reconcile correct;
validator checks exact keys, int ranges (`seconds` 0..86400, written only as floors: 305, 575, 648-663). See SF-1 for the one range that
must not follow the config.

**N-11. Minor robustness.** `runLoop` iterates `pairs(mem)` while `step` can call `join`, which sets `mem[player] = nil` and then
re-adds the same key (PlaytimeRewards.lua:457-460) during the traversal. Luau tolerates re-setting an existing key in practice, and the
call is inside `pcall`, but an error from `next` would be outside the `pcall` and stop the loop for the whole server. Safer: iterate a
snapshot (`for _, player in ipairs(Players:GetPlayers()) do if mem[player] then ...`). Optional.

## Answers to the eight questions, in one line each
1. No client value is trusted (no time, amount or activity flag is sent). Fake activity is cheap (one remote per 3 minutes, or moving the
   character) and accepted by plan 4.4, bounded at 8 gifts a day. The client's own `poll` ask also counts (SF-2).
2. No double grant: bit and cash set in one synchronous mutate on the record copy; day guarded; save failure loses both together. Old
   quotes can pay the higher income of up to 5 minutes ago, never twice (N-2).
3. Rejoin / hop / two servers cannot reset or duplicate: saved per UTC day, session lock, temp profiles never written; v6 code never
   writes a v7 record. One under-pay after a temp profile swap (SF-3).
4. Carry-over exactly once, online or at next join, across missed days; before-tutorial carry-over is not abusable (N-6).
5. Flag off on Live refuses, sends nothing, cannot be turned on by a client; the test hooks do nothing outside Studio (N-8).
6. Types, ranges, NaN/inf, string length and UTF-8, rate 2/s; spam causes no DataStore writes and little work (N-9).
7. No extra writes; crash loses up to about 90 s of clock, never half a claim; migration, rebirth KEPT, validator correct, with the
   config-linked range in SF-1.
8. Income cannot be pumped past what the player owns; same bound as the daily (N-3).

## Playtest checklist for the manager (things agents cannot verify)
- [ ] After publishing: "Migrate to latest update" so no player sits on an old v6 server (N-5).
- [ ] In a live server, stand still for 4 minutes with the Rewards screen open on PLAYTIME: the chip greys and the count stops by about
      3:00 and stays stopped (watch especially right after a gift unlocks: SF-2).
- [ ] Claim a gift, leave, join a different server: the gift stays claimed and the minutes carry on.
- [ ] Tap a ready gift many times fast: one toast, one amount.
- [ ] Around 00:00 UTC (if convenient) with an unlocked unclaimed gift: one "Gifts from yesterday" toast, gifts reset.

VERDICT: PASS
