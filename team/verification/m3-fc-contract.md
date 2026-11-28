# M3-FC-1: the feedback contract in code (tech-lead, 2026-11-28)

Contract: `requirements/m3-feedback-contract.md` (save shape section 0 written first, for M3-FC-2). Studio: **gate**
(no studio lock taken; nothing here has run in Studio). Status: **CODE DONE, Studio UNVERIFIED**.

## Files
New: `Shared/Config/Training.lua`, `Pets.lua`, `Events.lua`, `Boosts.lua`, `BossFx.lua`; `Shared/BoostRead.lua`,
`Shared/Roam.lua`; `Systems/Boosts.lua`, `Roam.lua`, `Training.lua`, `Pets.lua`, `Events.lua`; `Controllers/Pets.lua`;
`Ui/Upgrades.lua`, `Ui/Pets.lua`, `Ui/EventBanner.lua`.
Changed: `Shared/Net.lua` (Fight.Start/State notes, Zones.Roam, Zones.RoamBeaten, families Upgrades, Pets, Events;
Profile.Changed keys; FAMILY_COUNT 14; steal comment), `Ids.lua`, `Config/Zones.lua` (ZONE_MIX, REGION, ROAM header),
`Config/Punch.lua` (zone boost arg), `Systems/Bag|Punch|Fight|Income|Carry.lua` (touch lines), `Main.server.lua`,
`Main.client.lua`, `Controllers/Hold.lua` (zone boost arg; steal comment), `Controllers/Fight.lua` (BossFx/enrage),
`Controllers/BossFx.lua` (local table -> `Config.BossFx`), `Controllers/Audio.lua` (2 steal comments),
`studio/checks/WalkSpeed.lua`, `Hazards.lua`, `Robux.lua` (pet_zoom expectation).

## Repo checks (run 2026-11-28, all pass)
```
check_guard: 95 studio scripts, 0 without the guard
check_skin: 0 hits, 0 files that do not lex, 151 comment notes
check_streaming: 0 unmarked one-shot lookups, 0 boss builders without a streaming mode
check_labels: 1 BillboardGui creations, 0 problems
check_nosteal: 278 files, 0 hits, 0 pending in other owners' files, 43 allowed lines
```
Upgrade costs checked against `tools/m3_feedback_model.py`'s `geo()` (identical); ZONE_MIX rows each sum to 100.
No Luau analyzer is installed; syntax rests on the skin scan's lexer and reading.

## For the orchestrator's W2 wave gate (exact runs)
1. Sync, `CheckPlace.lua`, `CheckSync.lua`: every new module syncs; `ReplicatedStorage.Remotes` has 14 folders,
   `Upgrades` (Buy, State, Result), `Pets` (Show, State, Followers, Result), `Events` (State, Announce),
   `Zones.Roam`, `Zones.RoamBeaten`.
2. Play start, server and client output: `[HFB] server up`, `[HFB] client up`, **0 errors, 0 "failed to start"**; the
   client's "not there yet" line must not name Pets, Upgrades, EventBanner or BossFx. Expect `HFB_FxReport` to appear
   (BossFx now started).
3. Stubs load (command bar, play mode, server): `for _,n in {"Boosts","Roam","Training","Pets","Events"} do
   print(n, type(require(game.ServerScriptService.Systems[n]).start)) end` -> five `function`.
4. Boosts (play, server, test player p): with `PassOwned` all off -> `Boosts.get(p,"power")==1`, `walk==24`,
   `carrySpeed==18`, `hearts==3`, `zone==1`, `income==1`; with `pass_2x_power=on,pass_2x_cash=on,pass_fast_carry=on`
   -> `power==2`, `income==2`, `walk==30`, `carrySpeed==30`, and `p:GetAttribute("Boost_walk")==30` on the client;
   `pass_pet_guard=on` -> `hearts==5`; `pass_pet_focus=on` -> `zone==1.25`. Off again -> back.
5. `checks/Refusals.lua` (all rows still PASS; no remote handler changed).
6. `checks/WalkSpeed.lua`, `checks/Hazards.lua` phase c, `checks/Robux.lua` (rows 31, 32): the edited pet_zoom rows PASS.
7. `checks/Bag.lua` (2x Power row), `checks/Huss.lua`, `checks/CoreLoop.lua` (hearts 3, zone widths unchanged at boost 1),
   `checks/Offline.lua`, `checks/Base.lua` (Income.mult) still PASS.
8. Fuzz the new c2s remotes from the client (no handler yet, so nothing may error or change):
   `Upgrades.Buy` with `nil`, `"x"`, `{track=1}`, `{track="walk", expect=0/0}`, 50 sends in 1 s;
   `Pets.Show` with `{shown="pet_power"}`, `{shown={1,2,3,4}}`, 20 sends; server output 0 errors and `TestHooks.reports._dropped`
   counts the over-rate sends. (Their real validation is checked by M3-F6-1 / M3-F9-4.)
9. A fight on a tier 4+ boss (zone 4 pad in the strip or `GrantBoss` route): at health <= 30% the boss enrages once
   (BossFx enrage burst; BossMoves base loop x1.25); after the fight `BossMoves.report()` shows it reset.

## Known gaps (flagged, not done here)
- `padCap` is not wired (Income/Offline/Base read `Config.Base.PAD_CAP_S`): vault and pet_vault do nothing yet.
- `Hazards.HAZARD_TOLERANCE` does not scale with carry speed yet (D 3.1).
- The fight overlay draws 3 hearts; Boosts can give up to 8.
- The four new pet passes are not in `Ids.PASSES` yet (TEAM CALL M3-FC-1-6).
