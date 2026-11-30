# M6 security and fairness review (M6-QA; qa-exploit-reviewer, opus, 2026-11-30)

**Verdict: 0 CRITICAL, 1 HIGH, 1 MEDIUM, 4 LOW.** No remote added in M6 lets a modified client get cash, Power, bosses
or progress it has not earned. The one real hole is in the economy rules: **an honest player** can buy the day-7
special's levels at a low zone's price and keep them when the special's earnings rise to a high zone's (H1). Nothing
from the review line or the test hooks survives in a live server.

**How this was established:** a paper review of the game repo at `7d25d2b`, M6 range `9e634bc^..HEAD`, read on
2026-11-30. **Nothing was run.** The brief said read-only with no Studio, and the Studio MCP reported "Connection
closed" when the session started. Every finding is read from code. Nothing in `src/` was edited.

Read in full or across the whole M6 diff: `Systems/Base` (`trySell`, `trySellPlaced`, `precious`, `sellValue`, start),
`Income` (`bestZone`, `baseOf`, `baseFor`, `rate`, `settleOp`, `settleSpecials`, `refreshBest`, `mult`/`multNoTimed`),
`Upgrades` (`cost`, `tryUpgrade`), `Rebirth` (`keeps`, `keptCount`, `op`), `Rewards` (`cards`, `claimDaily`,
`state`, `pollInbox` diff), `Offline` (diff), `Shop` (prices, `prompt`/`buy` notSaving), `Plots` (diff),
`Data/Session` (leave/plot release, `assignPlot`, `loadOnce`, `mutate`), `Data/Store` (SlowSave), `Schema` and
`Migrations` (v5). Shared: `Net.lua` (diff), `TestHooks.lua`, `Config/Zones` (INCOME), `Config/Income`,
`Config/Upgrades`, `Config/Rewards` (DAY7, DAILY), `Config/Base` (SELL_*), `Config/Rebirth` (KEPT). Client senders:
`Ui/BossPanel`, `Ui/Confirm`, `Controllers/Shop` (Prices), `Controllers/Base` (precious test), and a grep of the whole
M6 client diff for `FireServer`, `send(` and `InvokeServer`. Studio side: `studio/BuildReviewLine.lua`,
`studio/review/Guard.lua`, `Launcher.lua`, `Driver.lua` (diff). Design and baseline: `requirements/m6-contract.md`,
`m6-design.md`, `decisions.md` (M6-GD1-*), `audits/m5-exploit-review.md`, `audits/m6-audit.md`.

## HIGH

### H1. The special's levels are bought at the price of a low B and earn at a high B (about 50,000x off at the extreme)
- **Where:** `Systems/Upgrades.lua:84-85` (`bz = Income.bestZone(p)`; `Upgrades.cost(..., bz)`).
  `Systems/Income.lua:61-67` (`bestZone` leaves out the boss carried off its spot). `Systems/Rebirth.lua:62`
  (`keeps`: the special keeps its level through rebirth). Design: `m6-design.md:46` ("the base read now (so it
  changes with B)").
- **The exploit (honest client, no tools):** the special's upgrade cost is `30 x Epic(B) x 1.3^(L-1)`, and B can be
  lowered on purpose. Pick up your top-zone boss (B drops to your next-best placed zone), or have only one non-special
  boss placed (B drops to 1). Tap UPGRADE on Champ Roo 19 times, then put the boss back.
  - From level 1 to 20 costs about **$116k at B = 1** against **$5.8 billion at B = 6**. One carry step is about 8x
    off (zone 5 Epic 50,000 against zone 6 Epic 400,000).
  - At B = 6 a level-20 special then earns 2.3M/s base (x rebirth, x 2x Cash) for good. The special is kept through
    rebirth, and a new one arrives every 7 days, with no cap on how many can be placed (M6-GD1-2).
  - The same discount also happens without trying: a player who upgrades the special early, before beating higher
    zones, keeps those cheap levels as B climbs.
- **Smallest fix (closes the on-purpose routes):** charge the special's upgrade at a B the player can't lower. In
  `Upgrades.tryUpgrade`, for `Ids.isSpecial(boss.creatureId)`, use
  `bz = math.max(Income.bestZone(p), highestBeaten(p))`, where `highestBeaten` is the max of `p.zonesBeaten`.
  `Rewards.highestZone` already does this; inline it to avoid a require cycle. `zonesBeaten` is in
  `Config.Rebirth.KEPT`, so carrying, selling down and rebirth can no longer make it cheaper. Mirror the same B in the
  client's shown cost (`Controllers/Base`, the plot's `BestZone` read) so the price shown is the price charged.
- **The part only a decision can close:** the early-upgrade route. Options: always price the special at zone 6, cap its
  level by B, or accept it and watch it in `/retro`. Log it as a `TEAM CALL`.
- **Owner:** game-designer (the decision, amending GD-1 s1.2), scripter (Upgrades plus the client cost line).
- **Check row:** `checks/Rewards` or `M6BugsServer`. A special plus one z6 boss placed; pick up the z6 boss;
  `tryUpgrade(special)` must charge `COST(400000, 1)` = $12,000,000, not $240.

## MEDIUM

### M1. A placed sale pays double during a timed 2x income boost (daily day 5, group reward)
- **Where:** `Systems/Base.lua:326` (`sellValue` multiplies by `Income.mult(player, p)`, which includes the timed
  `income` boosts). The design says "x `Income.mult` (rebirth and passes)" (`m6-design.md:258`). Offline summaries
  and cash packs deliberately use `Income.multNoTimed`.
- **The exploit:** sell every placed boss while the 15-minute `income2x` boost from the daily or group reward is
  running, and get 40 s of income per boss instead of 20 s. This was already true of the carried sale since M2. M6's
  one-panel SELL makes it a two-tap routine across a whole base. The gain is small per boss, but it is a reason to
  dump bosses at boost time, and it means the shown value changes when the boost ends.
- **Smallest fix:** `Base.sellValue` uses `Income.multNoTimed(player, p)`. The client panel already computes the shown
  amount; it must use the same rule.
- **Owner:** scripter (Base), gui-designer (the panel's shown amount). Severity is MEDIUM only because it is easy and
  repeatable; the money is small.

## LOW

### L1. The review-line guard stops on the place marker before it purges
- **Where:** `studio/review/Guard.lua:1` (it errors when `Workspace.HussForBosses ~= true`), before `:14`
  (`if not RunService:IsStudio() then purge()`).
- **Risk:** if the marker is ever missing in the published place (a copy, or a rebuild that didn't run
  `SetPlaceMarker`), the guard errors and the line is left in the live server: 38 creature clones in a Persistent model
  plus the go/return prompts. The prompts only teleport in Studio, so nobody gains anything. It is cost and leaked
  content, not an exploit.
- **Fix:** move the `IsStudio` purge above the marker line (the purge only destroys `ReviewLine` and the
  `HFB_ReviewLine*` scripts, which is safe in any place). Better still, keep `RemoveReviewLine.lua` as a release
  checklist step. Owner: orchestrator (release step), animator-vfx or scripter (Guard).

### L2. `Rewards.inboxPending` can keep a left player's reference
- **Where:** `Systems/Rewards.lua:838-841` and `:852`. `pollInbox` writes `inboxPending[player]` after the yielding
  `Referrals.peek`/take. The leave cleanup at `:1066` may already have run, so the entry stays (a strong key).
- **Risk:** a small leak per player who leaves during an inbox poll, plus a `queueState` for a player who has gone. No
  grant is affected: the grant path is unchanged since M5.
- **Fix:** after each yield, `if player.Parent ~= Players then inboxPending[player] = nil; pollBusy[player] = nil;
  return 0 end`. Owner: scripter.

### L3. `sure = true` alone passes the precious rule (by design, noted for completeness)
- **Where:** `Systems/Base.lua:580`. A modified client can skip the hold-to-sell card. It only sells the player's own
  boss at the server's price, so there is no gain. Only the safety net goes. No fix needed. If you want proof the card
  was seen, the server can't have it anyway.

### L4. A rejoin to the same server can load the record before its own final write lands (carried from M2, not caused by M6)
- **Where:** `Data/Session.lua` `loadOnce`. A lock with `server == SERVER_ID` counts as this player's own lock. M6 A1
  now frees the plot before the leave's final write. A player who leaves and is teleported back into the **same**
  server while that write is held in `Store` retries can load the older record. The final write then lands, and the
  new session's next autosave overwrites it. The result is a **rollback** of the last few seconds before the leave,
  not a dupe.
- **Fix (if wanted):** in `join`, wait while any session in `sessions` with the same `UserId` is `leaving` (bounded by
  `SHUTDOWN_BUDGET_S`) before `loadOnce`. Owner: data-engineer. It is low because a same-server rejoin inside a
  failing write is rare.

## Checked and found sound

- **Selling a placed boss (N12), `Base.trySellPlaced`:**
  - `spotIndex` is `Net.isInt(1, MAX_SPOTS)`. The boss is looked up on the server from the caller's own profile, so a
    client can't name someone else's boss or a uid.
  - It needs the caller's own plot (`OwnerUserId`) and the server-side range to the spot part (`inRange`). It is
    refused while carrying (`Carry.get`) and before `tutorialDone`.
  - The value is computed on the server. No amount crosses the wire.
  - One mutate settles the specials, pays the pad (`takePad`), removes the boss and adds the cash.
  - **Selling twice:** the second request finds no boss on the spot (`'spot'`). Even if a mutate yielded between the
    two, `assert(qb and k)` inside the mutate refuses the second.
  - **Mid-carry:** refused. **Mid-fight:** impossible (range to the own spot).
  - **Racing rebirth, a swap, a pick-up or Offline collect:** each one looks the boss up by uid inside its own
    mutate. Offline pays 0 for a boss no longer on its spot, so nothing is paid twice.
  - Net rate 2/s. The handler does not yield.
- **Carried sale (`trySell`):** unchanged apart from settling the specials first.
- **Day-7 special (Champ Roo):**
  - The card comes from the server's own quote. The claim refuses a special card unless the row is `special` and the
    id is `Ids.SPECIAL`. The once-rule (`nextIndex`, `lastDay`) is re-checked inside the claimed mutate, and the crate
    entry and cash go in the same write.
  - It is never rolled and never fought (`Ids.ROLLABLE`, contract B). An unknown `sp_*` id is still refused by
    `Schema.validate`.
  - v5 makes a v4 server answer `newer` (temp profile, never written).
- **B changes and accruals:**
  - Every mutate that changes the placed set settles the specials first: place, pick up, swap, both sales and the
    GrantBoss hook.
  - Other paths go through `Income.refreshBest`, which settles at the OLD B on `bosses`/`carry` changes.
  - A rebirth zeroes the pads. Offline uses B at logout.
  - No path pays an earlier stretch at a higher B.
- **Rebirth keeps the special:** `bought` is now cloned only when present, and `keptCount` doesn't count the special
  twice.
- **Invite gives cash (N6):** M6 changed only the display fields in `Rewards.state`
  (`friendCash`/`friendBoost`/`friendSeconds`/`pending`/`welcomed`) and the `inboxPending` counter. Attribution, the
  once-rules, the daily cap, the take-before-grant inbox and the restore on a refused grant are as M5 reviewed them
  (`m5-exploit-review.md` N5). No new c2s remote. A client can't claim an invite reward; it is granted only by server
  events.
- **No new remote and no new family (17).** Hit weight, bag chain, music area and tutorial re-highlight / post-tutorial
  goals are client-only. `Systems/Tutorial.lua` and `Systems/Punch.lua` have no M6 change. The only new c2s traffic is
  `Base.Sell {spotIndex, sure}` (validated above) and `Shop.Prices {}` (rate 1, answers from the cache, never calls
  `GetProductInfo` on a request, changes nothing).
- **Shop A2:** a developer product is refused before the prompt while the profile is not saving (in both `buy` and
  `prompt`). Passes stay allowed, which is correct because Roblox owns pass ownership.
- **Plot release (A1):**
  - The release runs once, after the onLeaving hooks and before the final write. The plot is not part of the record.
  - `Income.refreshBest` sets `BestZone` only on a plot the player still owns, so a leaver never writes onto the next
    owner's plot.
  - A joiner who leaves while waiting for a plot is handled (`gone`). A full server kicks with a line instead of a
    plotless session.
- **Test hooks:** the five M6 hooks (`MusicArea`, `HitWeight`, `BagChain`, `Day7Show`, `SlowSave`) all go through
  `TestHooks.get`, which returns nil outside Studio on client and server. `SlowSave` is read in `Store.slowWrite`
  only through it. All five are listed in `team/test-hooks.md`. The new `HFB_Area` (SoundService) and `HFB_Amb*`
  attributes are client-local display tags, not hooks: nothing on the server reads them. The `Session._test` plot seam
  (`assignPlot`, `releasePlot`, `plotOf`) sits inside `if RunService:IsStudio()`.
- **Review line:**
  - `HFB_ReviewLineGuard` purges `Workspace.ReviewLine` and both `StarterPlayerScripts` scripts, and deletes itself
    on a non-Studio server, before any player can join. The launcher returns early when not in Studio.
  - The new stand prompts (E hold, F next) are client-side and set only a display attribute on the review clones.
  - The clones carry no gameplay tags.
  - Caveat: L1.

## Not reviewed

- Client feel/sound/UI code beyond its senders: the M6 client diff is about 4,000 lines of display code.
- `studio/Build*` world scripts (edit-mode only).
- The creature data files.
- `Data/Purchases` and `Receipts`, which M6 did not change.
- Whether `Session.apply` can yield (assumed as M5 read it). It doesn't matter here: every M6 mutate re-checks inside
  the mutate.

## Published-only (for the two-device checklist)

1. **P-M6-1, the invite pays both sides.** Phone account A invites brand-new account B.
   - B ends the tutorial and gets `INVITEE_CASH` plus the boost once. A's Invite card shows `pending` 1, then A gets
     the inviter cash within one poll.
   - Repeat with A in another server and with A offline (credited at A's next join).
   - A sixth invitee in one UTC day gets nothing.
   - Confirms the manager's "verify it actually gives cash".
2. **P-M6-2, a real day 7.** An account on track day 7 (UTC midnight, server clock) claims once.
   - Champ Roo goes to the crate, plus the cash. A second claim the same day is refused `claimed`.
   - After a rebirth the special is back on the lowest spot at its level.
3. **P-M6-3, the review line is gone live.** In a live server: no `Workspace.ReviewLine` and no
   `HFB_ReviewLine*` / `HFB_ReviewLineGuard` (the developer console's Explorer, or the server log). Best done after
   running `RemoveReviewLine.lua` before publishing (L1).
4. **P-M6-4, hooks are inert live.** Set `HFB_SlowSave = 5` and `HFB_Day7Show = "card"` on Workspace from the
   developer console in a live server. Saves are not delayed and the rewards screen is unchanged.
5. **P-M6-5, Robux prices.** The shop buttons show the dashboard prices (`Shop.Prices`). A product prompt is refused
   with the notSaving toast on a profile whose load failed (two devices on the same account, the second gets a temp
   profile).
6. **P-M6-6, full server.** Fill a server to its plot count. One player leaves and another joins at once: the joiner
   gets the freed plot within `PLOT_WAIT_S`, and the leaver's data is intact on their next join.

## Fixed (scripter-m6sec, opus, 2026-11-30)
Code in the game repo, not committed. Each fix has rows in the existing check for its system, run against the OLD code first (FAIL) and the new code
after (PASS), in a Studio play session on the stand-in profile (`HFB_SaveOff`, AgentGuard armed; the manager's profile never loaded). Decisions:
`decisions.md` TEAM CALL M6-SEC-1..4.

| Finding | Fix | Rows (where) | Before | After |
|---|---|---|---|---|
| H1 | Special upgrade priced at `Config.Upgrades.specialPriceZone(B, zonesBeaten)` = max(B, highest beaten): `Upgrades.tryUpgrade`, `Base.State nextCost` (via `Income.upgradeZone`), `Ui/BossPanel` keeps the server's `nextCost` (special fallback uses the same function). Base re-sends on `zonesBeaten`. Income unchanged | `checks/Rewards` f: h1a (the rule), h1b (z6 boss carried off, B 3, zone 6 beaten: State shows $12M), h1c (`tryUpgrade` charges $12,000,000); `checks/ScreensA`: the panel shows State's $12M (x5 viewports) | h1a FAIL; h1b shown 20,400; h1c **paid 20,400**; ScreensA showed $66 | Rewards/f **28/0**; ScreensA **2212/0** |
| M1 | `Base.sellValue` uses `Income.multNoTimed`; `Base.State` adds `spots[i].sell` and `carrySell`; panel SELL, carried-sale card and swap card show them | `checks/Base` a: carried sale during income2x pays $40 + carrySell 40; spot sell = 40 while income shows 4/s; `checks/ScreensA`: SELL shows State's $30 while income is $3/s (x5) | **paid $80**, carrySell nil, sell nil; ScreensA showed SELL $60 | Base/a **39/0**; ScreensA as above |
| L1 | Installed guard already purged first (measured: sandbox, no marker, not Studio: ReviewLine, both scripts, itself destroyed). The installer now refuses a file whose line 1 is not the guard line; 2 rows run the installed Source in that sandbox | `BuildReviewLine.lua` (edit) | place copy: pass (the finding was not in the place); the file installed whole: error "PLACE-GUARD" before the purge | BuildReviewLine re-run: **0 failed**, both L1 rows PASS |
| L2 | `pollInbox` checks `Rewards._test.gone` after every yield; clears `inboxPending` / `pollBusy`; restores a taken credit | `checks/Rewards` c: L2a (gone after the peek), L2b (gone after the take): nothing granted, no entry, 2 credits still pending | both FAIL: granted 1, +$1,000, pending 1 | Rewards/c **32/0** |
| L3, L4 | No change, as recorded | | | |

Regression after the fixes (same session rules): Base/b 15/0, Upgrades/a 18/0, Offline/a 20/0, Offline/b 9/0, Rebirth/a 19/0, b 7/0, c 8/0, Rewards
a 36/0, b 16/0, d 18/0, e 12/0, Events/a 19/0 (the Titan sale row). Edit: sync + compile 208/208, ContractM6 42/0, ContractM5 56/0, SaveFix 32/0 (with
`HFB_SaveOff` cleared; 25/8 with it set, a check-setup effect), ScreensUp 2301/0, ScreensM6 269/0, CheckSync 7/0; repo scans 7/7 clean (guard 241/0).
End state: Gate `cleanup`, Workspace attributes `HussForBosses` only, TmpChecks removed; the review line rebuilt in place (as before). Place not saved.

**Not run:** `M6BugsServer` (needs the TutorialLive client half), Curves, E2EM5, the rest of the play list. **UNVERIFIED on screen (main session):**
(1) Champ Roo's panel with the top boss picked up shows the zone-6 price; (2) during a daily day-5 2x Cash, a boss panel's SELL, the carried SELL card and
the swap card show the 1x value while the income line shows the doubled rate. **Open:** the early-upgrade route (`manager-todo.md` Q-M6-SEC1).
