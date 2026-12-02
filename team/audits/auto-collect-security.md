# Auto Collect pass: security read (2026-12-01)

Reviewer: qa-exploit-reviewer (opus), read-only, no Studio (the Studio MCP was not connected; nothing was run by me).
Scope: the uncommitted Auto Collect code (Systems/AutoCollect, Income.collectAll, Offline.ready/pendingAge, Shop.FLAGGED,
Passes ownership and purchase path, Main start order, Config/AutoCollect, Features, ShopIds, Ids, Net `Base.AutoCollected`,
client AutoCollectFeedback, Base.onAutoCollected, Ui/Shop card). Plan: `requirements/auto-collect-pass.md`; builder notes
ACP-S-1..6; evidence `verification/auto-collect-pass.md` (AutoCollect/a 19 PASS, /b 10 PASS).
Blocker bar: unearned cash, double pay, effect without owning, save loss or corruption, server harm.

## Answers, with the deciding code path

1. **Non-owner gets collects? No.** `AutoCollect.tryCollect` gates on `AutoCollect.enabled()` (AutoCollect.lua:107, server
   `Features.on`, Features.lua:115) and `Passes.owns` (AutoCollect.lua:116 -> Passes.lua:92-99). `owns` = hook value, else the
   per-session Roblox answer cache. The hook (`PassOwned`) and the flag hook (`Flag_AUTO_COLLECT`) both read
   `TestHooks.get`, which returns nil outside Studio (TestHooks.lua:179-185). A failed purchase never stores owned:
   `PromptGamePassPurchaseFinished` with `purchased = false` returns (Passes.lua:359), and a true hint is only stored after
   `UserOwnsGamePassAsync` says true (Passes.lua:316-323). A failed ask reads as not owned (Passes.lua:172-174). Refund
   mid-session: see NOTE 1.
2. **Double pay? No.** Every pay path is settle-and-zero inside one `Session.mutate`, and `Session.apply`
   (Session.lua:257-275) runs fn on a copy and commits without yielding, so mutates are serialized and each sees the
   previous one's result:
   - walk-over (`Income.collect`, Income.lua:309-319) vs auto (`collectAll`, Income.lua:354-372): whichever runs second
     settles from the zeroed pad and gets only the fill since.
   - sell / carry-off / rebirth: the boss leaves `q.bosses` or gets `p.carry.origin = "spot"`; `collectAll` iterates `q`
     (the live copy), skips carried (Income.lua:146-149, 359), so it cannot pay a pad another path already took.
   - offline summary: `Offline.ready` (Offline.lua:113-115) is false from the join (`decided = false`, Offline.lua:235) until
     the summary is computed; `pendings` and `decided` are set together with no yield between (Offline.lua:155-157). While a
     summary is pending the auto collect returns -1 (AutoCollect.lua:138-142); at 30 s it pays through `Offline.collect`,
     which clears `pendings` before its mutate (Offline.lua:188), so a client `Offline.Collect` at the same moment gets
     "none". Then `collectAll` takes only what the summary left on the pads (`min(earned, padCash)`, Offline.lua:198).
   - leave: `tryCollect` refuses a player not parented to Players or without a live profile; cash and padCash are in the same
     record, so whatever the final save captures is consistent.
   - purchase-time collect: fires only from `Passes.onChanged` with `fresh = false`, which `store` raises only when the
     owned answer actually flips (Passes.lua:189-194). A repeated hint for an owner flips nothing; `Shop.Buy` refuses owned
     (Shop.lua:383-385). Only Studio's hook path calls `changed` on every hint (Passes.lua:308-314; NOTE 2). Even skipping
     the gap, a collect only moves pad fill already earned.
3. **Same settle as walk-over? Yes.** `collectAll` uses `Income.mult(player, p)` and `Income.settleOp(q, qb, now, mult)` with
   the default cap (Income.lua:340, 360), identical to `Income.collect` (Income.lua:304, 314); boosts, the timed 2x and the
   day-7 special's B come from the same `Income.rate` / `bestZone`. It can only pay less than walking (it skips a carried
   boss whose old padCash a walk-over would pay).
4. **Server cost: fine.** One loop (AutoCollect.lua:193-205); each tick spawns one thread per player (AutoCollect.lua:181),
   so a slow player cannot stall others; `busy` stops overlap. The collect body is pcall'd (AutoCollect.lua:137-157). No
   DataStore call: `Session.mutate` is in-memory (`commit` + `sendChanged`, Session.lua:177-202); the autosave writes it.
   One small gap: SHOULD FIX 2.
5. **No c2s remote.** `Base.AutoCollected` is `s2c` (Net.lua:205); AutoCollectFeedback has no FireServer/InvokeServer; the
   client handler (Base.lua:551-573) only redraws its own pads. `Shop.Buy` for `pass_auto_collect` while the flag is off is
   refused `unknown` before any prompt (Shop.lua:374-377).
6. **Tutorial and saving off.** `Funnel.has(player, "FirstCashCollected")` gates it (AutoCollect.lua:127); `collectAll`
   marks it only after it already ran, so it cannot set its own gate first. A temp profile ("temp"/"lost", saving off)
   is skipped (`Session.state ~= "live"`, AutoCollect.lua:120): no cash given into a profile that will not save.
7. **Honest offer.** "Your boss pads' cash comes to you every 10 seconds while you're in the game." matches the
   behaviour within the waits listed in NOTE 3. Nothing promised that the code does not do.

## Findings

### BLOCKER
None.

### SHOULD FIX
1. **Release order: the pass can be bought where it does nothing.** `ShopIds.lua:23` holds the real id 2105488880. If the
   pass is on sale before every live server runs the flag-on build, a player can buy it from the game page's Store tab
   (or a client-side `PromptGamePassPurchase`, which `Shop.FLAGGED` cannot stop) and get no effect: on servers running the
   old build there is no AutoCollect at all until that server closes. No exploit gain, but a paid item not delivered.
   Fix (release steps, no code): keep the pass off sale until the build with `AUTO_COLLECT.Live = true` is published, then
   use "Migrate to latest update" (or shut down old servers), then put it on sale. Owner: main session / manager (publishing).
2. **One error stops the loop for the whole server.** The loop body (AutoCollect.lua:195-204) calls `C().EVERY_S` and
   `AutoCollect.tick()` without a pcall; a throw there (for example `Features.on` asserting, or a bad runtime override of
   `Config.AutoCollect`) ends the thread and every owner silently stops collecting until the flag is toggled. No cash or
   save harm. Smallest fix: `local ok, err = pcall(AutoCollect.tick); if not ok then warn(...) end`, and read `EVERY_S` inside
   that pcall. Owner: scripter.

### NOTE
1. Refund mid-session: the cached "owned" stays true until the player rejoins (Passes.lua:97-98). Roblox gives no in-session
   signal; it is the same for every pass in the game. Accept.
2. Studio only: with the `PassOwned` hook set, every purchase hint calls `changed` (Passes.lua:310) and runs a gap-free
   collect. `TestHooks.get` is nil on Live, so this cannot happen there.
3. When the card's promise does not hold (all under-delivery, fine to leave as is): before the first walk-over collect;
   from the join until the offline summary is worked out and, if one is shown, up to 30 s; while the profile is not saving;
   a boss being carried. If wanted, the dashboard description could add "after your first collect"; not needed.
4. `Offline.ready` is set only by Offline's `Session.onJoin` (Offline.lua:234-237). If a session path ever skipped that hook,
   auto collect would just not run for that player (fails safe).
5. Start order: `Passes` and `Offline` start after `AutoCollect` (Main.server.lua:29, the rest by name). Harmless:
   AutoCollect only registers listeners and its readers default to "not ready" / "not owned".

VERDICT: PASS
