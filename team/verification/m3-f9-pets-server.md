# M3-F9-4: pets server (scripter, 2026-11-28)

Spec: the manager's F9 (`decisions.md` 2026-11-27); design `requirements/m3-feedback-design.md` section 5 (7 pets, each a
game pass, every owned benefit always on, up to 3 follow); contract `requirements/m3-feedback-contract.md` sections 1, 4.
Studio: **gate** (no studio lock taken, the Studio MCP was not connected in this session; nothing here has run).
Status: **CODE DONE, Studio UNVERIFIED**.

## Files
- `src/ServerScriptService/Systems/Pets.lua`: filled (was M3-FC-1's stub). Pets.Show handler, Pets.State / Followers /
  Result, the shown list, the purchase reaction. API: `owned`, `shown`, `show(player, payload) -> reason?`, `send`,
  `stats`, `start`.
- `src/ServerScriptService/Systems/Passes.lua` (pet rows): `Passes.KEYS` = `Ids.PASSES` + `Ids.PET_PASSES_NEW` (deduped)
  for the join fetch, `keyFor` (PromptGamePassPurchaseFinished), the PassOwned watcher, the onJoin re-announce and
  `hint`; `Passes.isKey`; `Passes.onPurchased(fn(player, key))` fired when a purchase hint is confirmed (Roblox's answer
  or the hook), never on a join answer. `ownedKeys` (the shop's set) is unchanged.
- `src/ServerScriptService/Systems/Receipts.lua` (pet row): the FakeReceipt hook treats any `Passes.isKey` key as a pass
  hint (the four new pet passes included).
- `src/ReplicatedStorage/Shared/Config/Pets.lua`: values checked against D 5.2/5.3, unchanged.
- `studio/checks/Pets.lua`: new, phases a / b / c.

## Rules as built
- Ownership = the pass (`Passes.owns`); the failure rule is Passes': a failed `UserOwnsGamePassAsync` is "unknown" (read
  as not owned) and retried; the saved `petsShown` is never cleaned of a pet that reads not-owned, so the retry's answer
  brings it back. Benefits only through Boosts' built-in `pets` provider (nothing registered here; Bag, Income, Carry no
  longer read the three M2 passes, so 2x Power etc. count once).
- Purchase: `PromptGamePassPurchaseFinished(true)` -> `Passes.hint` -> re-verified with `UserOwnsGamePassAsync`
  (`VERIFY_TRIES` 3, 3.5 s apart) -> cache -> Boosts refresh (benefit at once) -> `onPurchased` -> the pet goes first in
  `petsShown`, the oldest drops past 3. Once per pet per session (a repeated Finished/hint writes nothing).
- Shown (`TEAM CALL` M3-F9-4-1): saved list minus not-owned pets; nothing saved (or none of it owned now) = the first 3
  owned in `Config.Pets.ORDER`. An empty list therefore means "default"; there is no "show none".
- Pets.Show: plain array of distinct pet ids (holes, extra keys, non-strings, > 7 entries, unknown ids, repeats -> `bad`),
  > 3 -> `tooMany`, any not owned -> `notOwned`, no profile or a refused mutate -> `save`; rate 2/s by `Net.onServerEvent`.
- Followers: full list to a joining player; one row `{ userId, shown, owned }` to everyone on each change; on leave a row
  with empty lists. State/Followers from one frame are merged (`task.defer`).
- id 0 never prompts: the four new pet passes are not in `Ids.SHOP_KEYS` yet (Shop.Buy -> `bad`) and have id 0
  (-> `unknown` once moved); `Shop.prompt` returns false for id 0. Rebirth keeps `petsShown` (`Config.Rebirth.KEPT`).

## Repo scans (2026-11-28, game repo root)
```
check_guard: 99 studio scripts, 0 without the guard
check_skin: 0 hits, 0 files that do not lex, 159 comment notes
check_nosteal: 282 files, 0 hits, 0 pending in other owners' files, 43 allowed lines
check_labels: 1 BillboardGui creations, 0 problems
check_streaming: 0 unmarked one-shot lookups, 0 boss builders without a streaming mode
```
No Luau analyzer installed; syntax rests on the skin scan's lexer and reading.

## For the orchestrator's W3 wave gate (exact runs, each one play call under 60 s)
After the wave sync, play mode, CheckAll "install", then load `checks/Pets.lua` from the sync server into TmpChecks:
1. `{ phase = "a" }` expect about 22 PASS / 0 FAIL: a0 base values; a1 pet_power Bag.mult and Bag.value x2; a2 pet_cash
   Income.mult and a placed z1_t1's income x2; a3 pet_zoom WalkSpeed 24 -> 30, Carry.speed 18 -> 30, Boost_walk 30, off
   -> 24; a4 pet_focus w3 x1.25; a5 padCap 21600 (+ NOTE: reader not wired); a6 a fight on `z1_fixed` with pet_guard =
   5 hearts, pet_brawler beat damage x1.5; a7 all seven at once (power 2, damage 1.5, zone 1.25, hearts 5, income 2, walk
   30, carry 30, padCap 21600; Bag.mult 2x not 4x; attributes match); a8 all off = base.
   **If M3-F1-1+F5-1 retired the pads**, a6 fails with "pad": rerun after pointing a6 at a roamer (one line).
2. `{ phase = "b" }` about 22 PASS: default shown, 11 refusals with nothing changed, a valid list saved and sent (State
   once, Followers row), save ok, a not-owned saved pet hidden but kept, empty = default, a failed pass check retried
   (PASS_RETRY_GAP_S set to 1 for the run, restored) brings pet_power and power 2 back.
3. `{ phase = "c" }` about 16 PASS: id 0 never prompts, owned refused, a real-id pet prompts (stubbed); hook-path,
   FakeReceipt and Roblox-confirmed purchases put the pet first once; 4th pet drops the oldest, its benefit stays; rebirth
   keeps petsShown and benefits; Leave + Rejoin loads petsShown and resends State and the full Followers list.
4. Client fuzz (the remote's real path): `Pets.Show` with `nil`, `{shown="pet_power"}`, `{shown={1,2,3,4}}`, 20 sends in
   1 s -> 0 server errors, a `Pets.Result` `bad` for each accepted send, `TestHooks.reports._dropped` counts the over-rate
   ones, `petsShown` unchanged.
5. Still PASS after this change (they read Passes): `checks/Robux.lua` a/b/c, `checks/Refusals.lua`.

## UNVERIFIED / gaps
- Everything above until the gate runs it.
- `padCap` is still not read by Income/Offline/Base (contract section 4): pet_vault's +4 h shows in Boosts only.
- The four new pet passes need the tech-lead's move into `Ids.PASSES` (with `Names.passes` rows, ShopIds 0) before the
  shop can sell them; until then Shop.Buy refuses them `bad` (Ui/Pets shows COMING SOON for id 0 anyway).
- Published-only: a real purchase of a pet pass (Finished -> grant at once), a web purchase seen on the next join, a
  failed ownership call on a live server.
