# M75-CT: the M7.5 contract and the zone switch (tech-lead, 2026-12-02)

Contract: `team/requirements/m7.5-contract.md`. Mode autonomous; no manager question raised.

## What changed (game repo, not committed)
| File | Change |
|---|---|
| `team/requirements/m7.5-contract.md` | new: the contract (switch, the literal-6 site list with owners, Z7 tables, Big Stomp, Stampede, FlagWorld directives, the runner, bag 7, hooks, GATES, per-wave ownership) |
| `src/ReplicatedStorage/Shared/Config/Zones.lua` | `Z7.INCOME` corrected to m7-numbers 2.1 (TEAM CALL M75-2); the switch: `zone7On`, `count`, `isLive`, `liveZones`, `mixRow`, `oddsRow`, `laneEndZ`, `bigBagShift`, `ZONE7_FLAG`. The six-zone tables untouched |
| `src/ReplicatedStorage/Shared/Ids.lua` | `Ids.rollable`: `>= 7` -> `>= Ids.ZONE_MAX` (no literal) |
| `src/ReplicatedStorage/Shared/Config/Features.lua` | GATES rows ZONE7, RED_PANDA, BAG7 -> `team/verification/m75-gate.md`; all three stay Live = false |
| `src/ReplicatedStorage/Shared/Config/Hazards.lua` | inert `Hazards.STOMP` stub (nothing reads it until M75-HZ) |
| `src/ServerScriptService/Systems/FlagWorld.lua` | directive kind `Shift` (Vector3; same instances, exact CFrame restored), `Parts = "*"`, flip order (dependants hidden first on, shown last off), `state().shifted` |
| `studio/checks/ContractM75.lua` | new, edit mode |
| `studio/checks/FlagWorld.lua` | W7 rows (Shift / Hide with `*`, play mode) |
| `studio/checks/Features.lua` | F4's deliberately wrong flag ZONE7 -> BASE_RARITY (ZONE7 has a GATES row now) |

## Checks
Studio: `studio` lock held as `techlead-m75ct`, edit mode (`get_studio_mode` = stop), marker true, DevSync health `{"project": "huss-for-bosses"}`,
one sync, then the checks; lock released. No Play entered, so no `HFB_SaveOff` / `HFB_AgentGuard` were needed; the only hooks set
(`HFB_Flag_ZONE7`, `HFB_Flag_SEASON`) were put back by the check (read back afterwards: both nil; probe parts and the SEASON folder gone).

| Check | Result |
|---|---|
| `ContractM75` (edit) | **33 PASS, 0 FAIL, 4 PENDING**. PENDING = later waves' lines: S1 POWER / S1 INCOME merge (M75-ZONES, W1), H1 `StompForce` (W1), H2 `PandaEvery` (W2) |
| `Features` (edit) | 14 PASS, 0 FAIL (F4 on BASE_RARITY) |
| `Accept7` (edit) | 29 PASS, 0 FAIL (unchanged: the merge is not in yet) |
| `ContractM7` (edit) | 28 PASS, 0 FAIL |
| `tools/check_features.py` | 29 flags, 13 on for Live, 0 problems |
| `tools/gate_scans.py` | 6 of 7 clean. `check_nosteal` 1 hit in `tools/blender/bosses/z7_t4.json` ("a frill like a shield", the modeler's M75-MOD file, not this task's): reported to the orchestrator, not fixed |
| `tools/check_guard.py` (inside gate_scans) | 353 studio scripts, 0 without the guard |
| `FlagsOffM7` (play) | **NOT RUN** (play mode, the stand-in procedure; no Live-on flag or Live world changed by this task: ZONE7 pieces / directives do not exist yet). The orchestrator's wave-end smoke runs it |
| `checks/FlagWorld.lua` W7 (play) | **NOT RUN** (play mode). The same behaviour is proven in edit mode by ContractM75 F1-F3 |

Key rows (ContractM75): A6 `HFB_Flag_ZONE7` off -> `count()` 6, on -> 7; A4 off rows ARE the shipped tables; B2 INCOME 200K..12M; C1-C3
six-zone ROLL_ODDS, ZONE_MIX, POWER, INCOME byte for byte; D1 SpinTable picks `[1,1,2,2,3,3,4,4,5,5,6,6]` at fixed points, D2 Systems/Spin
still `Net.isInt(zone, 1, 6)`; E1 the three flags Live off with GATES; F1-F3 Shift and Hide with `*` moved / held and restored exactly;
G1-G5 STOMP geometry, 24 of 36 clear, toleranceFor capped at 80.

## On-screen checks owed
None from this task (no visible change while the flags are as they are; the Shift of the Big Bag is first seen in M75-WORLD's captures).

## Lines for other owners
None needed now: every other-owner line is specified in the contract (sections 1.1, 2.2, 7, 9).
