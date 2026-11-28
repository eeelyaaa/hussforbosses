# M3-F6-1 + M3-F7-1: cash upgrades server (scripter, opus, 2026-11-28)

Spec: the manager's F6/F7 (`decisions.md` 2026-11-27); numbers `requirements/m3-feedback-design.md` section 3 (D);
contract `requirements/m3-feedback-contract.md` sections 0, 1, 4, 6; save shape `verification/m3-fc-saving.md`.
Skills: `roblox-security`, `roblox-data`, `roblox-networking`. Studio: **gate** (no studio lock taken; the Studio MCP
was not connected this session either). Status: **CODE DONE, Studio UNVERIFIED** until the wave gate runs the calls below.

## What was built
Seven tracks, exactly D 3.1 (values were already in `Config/Training.lua` from M3-FC-1 and match D and
`tools/m3_feedback_model.py`; not changed): Run Speed 24 -> 36, Carry Speed 75% -> 100% of run, Steady Hands perfect
zone +30%, Extra Hearts 3 -> 6, Strength Multiplier x1 -> x2, Cash Boost x1 -> x1.5, Pad Vault 2 h -> 6 h. Strength,
Speed and boss upgrades are untouched (Bag / Upgrades).

`src/ServerScriptService/Systems/Training.lua` (the stub, filled):
- **Buy** = `Upgrades.Buy { track, expect? }` (Net 5/s) -> `Training.buy`. Refusal order: `bad` (track not one of the
  seven, expect not an int), `cap`, `included` (carry for a pet_zoom owner), `stale` (expect != level), `fight`,
  `carrying`, `cash`, `save` (no profile / mutate refused). Nothing changes on a refusal.
- **One atomic op:** one `Session.mutate` with `Session.claim("Training")`: re-checks the level inside, spends with
  `ops.spendCash` (earned cash first), raises the level. Cost charged once. A second limiter counts *accepted* buys
  (`Config.Training.BUY_RATE` 5/s, silent drop like Net's).
- **Cash Boost and Pad Vault settle every placed pad at the old multiplier and old cap inside the same mutate**, so a
  higher rate or cap counts from the purchase and never back-pays (`TEAM CALL` M3-F6-1-1).
- **Effect via Boosts only:** provider `training` adds `Config.Training.boostAdd(t, L)` to each track's `boostKey`.
  Then `Boosts.refresh`, `Upgrades.Result`, `Upgrades.State`, and `Base.refresh` for cash/vault.
- **State** `{ levels, next, hidden, affordable }` on join (forced) and when it changes (cash, upgrades, strength,
  speed, a Boosts change such as pet_zoom); de-duplicated. `affordable` counts Strength and Speed prices too.
- **Rebirth:** `Rebirth.onRebirth` -> `Session.mutate(player, Schema.rebirthReset, claim)`; runs before Rebirth's save.
- `Training.level(player, track)` for other systems.

The two unowned wires (tech-lead's "not wired" list):
- **padCap** (`TEAM CALL` M3-F6-1-2): `src/ServerScriptService/Systems/Income.lua`: `Income.capSeconds(player)` =
  `Boosts.get(player, "padCap")`; `secondsOn`, `settleOp`, `onPad` take an optional cap and otherwise use the owner's,
  found from the boss uid (`"<userId>-<n>"`, every uid is `Session.newUid`'s); an owner not in the server gets the base
  2 h. So Offline (it calls `Income.onPad`), collects, boss upgrades and Base all cap per owner with no edit there.
  Plus **one line in `Systems/Base.lua`**: `Base.State` `capSeconds = Income.capSeconds(owner)` (the client's pad
  counter would otherwise stop at 2 h). And the `reader` text of `padCap` in `Config/Boosts.lua` (was "NOT WIRED").
- **Hazard slack** (`TEAM CALL` M3-F6-1-3): `Config/Hazards.lua` `TOLERANCE_REF_SPEED = 18`,
  `toleranceFor(carrySpeed) = 1.5 x carry / 18`, never below 1.5 (18 -> 1.5, 36 -> 3.0, 45 -> 3.75);
  `Shared/Hazards.hitsId(..., tolerance?)` (default unchanged, so the M2 checks hold); `Systems/Hazards` step passes
  `toleranceFor(Carry.speed(player))`. Applied to every player in a hazard strip (their own carry speed, D 3.1).

## Security review (self, `roblox-security` / `roblox-networking`)
Client sends only a track id and an optional level; price, level, cap, cash, pet ownership and state all come from the
server. NaN/inf/fraction/string `expect`, wrong types, 500-char strings: `bad`. Double tap: `expect` -> `stale`; inside
the mutate the level is re-checked. No yield between the checks and the mutate. `upgrades` is PROTECTED: only the
`Training` claim writes it. Rate: Net 5/s + accepted 5/s. Nothing in the client's payload is ever echoed except the
track (cut to "" if over 40 chars).

## Repo scans (2026-11-28, after the edits)
```
check_guard:   100 studio scripts, 0 without the guard
check_skin:    127 files, 0 hits, 0 files that do not lex
check_nosteal: 283 files, 0 hits, 0 pending in other owners' files
```
No Luau analyzer is installed; syntax rests on the skin scan's lexer and reading.

## For the orchestrator's wave gate (exact runs, holding `studio`, after the wave's sync)
1. Edit mode, install: `require(game.ServerStorage.DevSync:Clone()).run("checks/Training.lua")`
   -> prints `Training: installed ServerStorage.TmpChecksTraining (CheckLib, Training)`.
2. Play mode, one `run_script_in_play_mode` call each (each well under 60 s; phase a about 15 s, b about 25 s, c about 35 s):
   - `require(game.ServerStorage.TmpChecksTraining.Training)({ phase = "a" })`
   - `require(game.ServerStorage.TmpChecksTraining.Training)({ phase = "b" })`
   - `require(game.ServerStorage.TmpChecksTraining.Training)({ phase = "c" })`
   Each ends with `CHECK Training/<phase> TOTAL pass=<n> fail=0` and a `CHECKALL row` line.
3. Clean up in edit mode: `game.ServerStorage.TmpChecksTraining:Destroy()`
4. Re-run, expected still PASS: `checks/WalkSpeed.lua`, `checks/Hazards.lua` (tolerance rows use the default 1.5),
   `checks/Offline.lua` a (3 h capped at 2 h with passes off and vault 1), `checks/Upgrades.lua`, `checks/Base.lua`,
   `Saving` d4 and `checks/Rebirth.lua` a.

| Phase | Expected | Covers |
|---|---|---|
| a | 22 PASS, 0 FAIL | D's totals and maxima; Net rate 5; fresh levels 1; spam (8 in a frame -> 5 accepted); every track 1 -> max charged exactly once each, then `cap`; `cash`, 11 `bad` payloads, `stale`, `included` (pet_zoom, hidden in State), `carrying`; earned cash spent first; State shape, next price, affordable (Strength/Speed count), sent only on change |
| b | 24 PASS, 0 FAIL | Boosts at max (36, 1.00, 1.30, 6, 2.00, 1.50, 21,600) and with pets (45, 45, 1.625, 8, 4, 3, 36,000); **measured**: Humanoid WalkSpeed after each Run Speed buy (25.5 .. 36), carrying 27 then 36 after Carry max, hazard tolerance 1.5/3.0/3.75 and `hitsId` honouring it, perfect half-width x1.30 from `Punch.zoneFor`, Power per huss x2 and a real `Bag.applyBeat`, Cash Boost settles at x1.00 first then pays x1.05, Base.State income x1.50, pad cap 2 h -> (buy settles at the old cap) -> 6 h -> 10 h with pet_vault, Base.State capSeconds 21,600, Offline summary after 8 h away = 6 h of the pad |
| c | 14 PASS, 0 FAIL | hearts 6 at a real fight start (`z1_anchor` once M3-F1-1 lands, else `z1_fixed`), `fight` refusal, lost after exactly 6 lost hearts; buy, save, saved record v3 holds the levels, Leave, Rejoin: same levels, cash and effects (WalkSpeed 27); rebirth: every track 1, Boosts at base, Bag.mult = rebirth only, reset in the saved record |

Counts include CheckLib's two closing rows (no errors/[HFB] warnings; every HFB_ attribute cleared).

## Known limits
- The hearts row depends on a fight start target: if M3-F1-1's roamer start and the pads are both absent, the row
  FAILs with "none" (that is a real gap, report it to F1-1).
- The tolerance is shown honoured by `hitsId` and the server passes it; a live carrier hit at the boundary is not
  staged (hazard timing is clock-driven; M3-28 hazard checks cover live runs).
- Fight-zone width under Steady Hands is the same `Config.Punch.zone` boost argument (FC-1's touch line); only the bag
  width is measured here.
