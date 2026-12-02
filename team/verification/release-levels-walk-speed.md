# Release: walk speed x1.5 and more levels (LVL-1, scripter-levels, 2026-12-01)

Spec: `requirements/more-levels-and-walk-speed.md` (LVL-PLAN-1), defaults to its three questions. Decision: `decisions.md` LVL-1.
Ships on (no flag). Schema stays v7.

## The line for the manager

**Top walk speed with everything: 75 studs/s, 3.125x today's base 24** (Run Speed 13 = 60, x1.25 Rocket Duck / Fast Carry; carrying
also 75, since the duck carries at full run speed). No other pet, pass, timed boost or rebirth touches speed; the clamp is 80. To see
it on a test profile in Studio: in edit mode set `HFB_SaveOff = true` (and let the agent guard arm, or use the stand-in), start Play,
then `HFB_SetCash = 1e9`, open Upgrades and buy Run Speed to LEVEL 13 / 13 ($79.9M in all), and set
`HFB_PassOwned = "pass_fast_carry=on"`. The Humanoid reads 75. Clear every `HFB_` attribute after.

## What ran (Studio MCP, holding `studio`, edit-mode sync of `src/`, stand-in profile)

Every play call started with `TmpChecks.StandIn` (HFB_SaveOff set in edit mode first, then the GateStandIn store); the manager's
`Players` store was never read or written. End state: Workspace attributes `HussForBosses` only; TmpChecks, TmpChecksTraining,
TmpChecksData, the check probe and the CarryVisible probes removed. Place not saved.

| Check | Result |
|---|---|
| Levels/a (new, `studio/checks/Levels.lua`) | 20 pass; 1 FAIL = `HFB_SaveOff` left (first run without StandIn: my own setup, not the change) |
| Training a / b / c | 22 / 23 / 14 pass (a and b: only the same SaveOff row failed on the first run; c re-run with StandIn: 14/0) |
| Bag/a | 22 / 0 |
| Hazards a / b / c | 28 / 0, 26 / 0, 9 / 0 |
| CoreLoop a / b | 20 / 0, 36 / 0 |
| Pets/a, Robux/a | 24 / 0, 53 / 0 |
| RelCarry a / b / c | 16 / 0, 10 / 0, 16 / 0 |
| WalkSpeed/a | 11 / 0 |
| Punch2/a | retired phase (2 / 0, NOTE only); its RING row updated anyway |
| Tutorial a / b / c | 18 / 0; b 11 / 1 when run after a in the same session (b10: target z1_anchor3, the spare, because a's a10 captured the Bag Brute), re-run alone 12 / 0; c 9 / 0 |
| Saving a / b / c / d / e | 60 / 0, 20 / 0, 24 / 0, 47 / 0, 14 / 0 |
| SaveV6, SaveV7 (edit mode) | 49 / 0, 23 / 0 (a first run with `HFB_SaveOff` still set failed the store rows; cleared for this run: both use their own check stores) |
| CarryVisible (server + client probes) | 0 fails each |
| `tools/check_guard.py`, `tools/check_streaming.py`, `tools/ptr_econ.py` | clean, clean, runs |

Not run: Curves (its FirstBossPlaced band was tuned at 24 and will come in under the floor until re-baselined, as the spec expects),
ScreensUp, SpeedChip, ZoneWalk, E2E (changed to read Config; not run), Huss (zone fit at Speed 11 / 12 not run; `Punch.T(12)` = 0.34
checked in Levels).

## Levels.lua rows (what the new levels do on the server)

Maxes in Config; Run Speed 36, 38.25 .. 54 (each 1.5x the old level), 55.5, 57, 58.5, 60; caps walk 80, hearts 9, padCap 43,200;
tolerance 6.25 at 75; ring 0.37 / 0.34. walk 9, focus 11, hearts 4, vault 5 (old maxes): State shows the next price and it buys;
max-1 -> max, then 'cap'. Strength 30 -> 35 for exactly $174.8B, then 'cap'; Speed 10 -> 12 for $126M, then 'cap'. Humanoid WalkSpeed
Run 1 = 36 / 45 with Fast Carry, Run 9 = 54 / 67.5, Run 13 = 60 / 75. Carrying at Run 1 = 27; Run 13 + Fast Carry = 75. **Movement
check at 75: an honest carry (Humanoid:MoveTo 60 studs, top 74.97 studs/s) not pulled back, no over-speed, no teleport; a 30-stud jump
counted and pulled back.** Hearts 5 + Heart Hedgehog = 9, vault 7 + Vault Hamster = 43,200 s. A record with Strength 35, Speed 12,
walk 13, focus 15, hearts 5, vault 7 validates at v7; one above is refused; under the old Strength max (30) the same record is invalid.

## Old servers reading a new save (risk 1): what the code does

Both rules are in `Data/Schema.lua` and `Data/Session.lua` loadOnce, read at call time:
- **Strength 31-35 or Punch Speed 11-12** -> `Schema.validate` fails -> status `invalid` -> a fresh **temp profile** with the
  "not saving" notice, never written, no background retry. The record is safe; the player sees no progress on that server.
- **Only a track above its old max (Run Speed 10-13, Steady Hands 12-15, Hearts 5, Pad Vault 6-7)** -> `Schema.reconcile` (`Schema.clamp`)
  **silently clamps the level to the old max** (seen in Saving/d: "upgrades.walk 999->13"), the record validates, loads **live**, and
  the next save **writes the cut level**. The player permanently loses the bought levels (up to $79.9M of Run Speed, $40B of Hearts).
- The "newer save" protection does not cover either: it compares versions, and both builds are v7.
- The smallest code fix would be a no-op v7 -> v8 bump (old servers would then answer `newer`: temp profile, never written), as
  M6-CT-1 did for v5. Not done: the spec asks for no bump, v8 is planned for M8's keys, SaveV7 and Saving/c assert v7, and other agents
  are in the save files tonight. It does not help anyway if old servers keep running old code after the restart rule is kept.
- **Release rule (mandatory): at publish, Creator Hub > the experience > Shut down all servers** (not "migrate", which lets old and new
  servers overlap for a while). Until then no player can buy a new level, so nothing is at risk before the publish.

## On-screen checks for the main session (UNVERIFIED until looked at)

Hooks: test profile as above; `HFB_SetCash`, buy in Upgrades; `HFB_PassOwned = "pass_fast_carry=on"` for 75.
1. 640x300 (phone) and 1280x720: walk at 36 from spawn; Run Speed 13 + Fast Carry (75): run hub -> zone 6 down the lane centre and
   along a wall, every throat with its hazard live. Look for rooms or bosses popping in late (streaming), pets left behind, the run
   animation at 75, hazard hits that look like "behind me".
2. Carry a boss home from zone 6 at 27 (fresh profile) and at 75.
3. Touch thumbstick (emulator): stop at a roaming boss's fight ring and at a base spot at 54 and at 75; note the overshoot.
4. Upgrades at 640x300: Run Speed, Punch Speed, Steady Hands as bars ("LEVEL 9 / 13"), MAX gone at an old max, NOW -> NEXT 54 -> 55.5,
   the HUD speed chip back for an old-max player. Strength row LEVEL n / 35.
5. A fight with 9 hearts (Hearts 5 + Heart Hedgehog, `pass_pet_guard=on`) at 640x300: the row fits beside the health number.
6. Gamepad: run the lane at 75 with the stick once.

UNVERIFIED after Studio (two-device list): streaming at 60-75 on a real phone; thumbstick control on a real phone; hazard hits under
real ping; old-server / new-save mix if servers are not shut down.
