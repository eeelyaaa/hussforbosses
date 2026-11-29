# M5-C-1: the M5 contract in code (tech-lead, opus, 2026-11-28)

Spec: `requirements/m5-plan.md` row M5-C-1; numbers `requirements/m5-design.md` (verbatim); the manager's G1-G16, P1-P6
(`decisions.md`, 2026-11-28). Contract: `requirements/m5-contract.md` (section 0, the save shape, written first).
Studio: **not run** (code-only task, no lock, per the plan: the W0 gate G0 syncs once and runs the checks below).
Repo: the game repo `projects/huss-for-bosses` only. Nothing committed.

## What landed
| Part | Files |
|---|---|
| Remotes | `Shared/Net.lua`: `Fight.Attack`, `Zones.Entered`, family `Rewards` (Quote both, Claim, GroupClaim, GroupPromptReport, InviteReport, State, Result), family `Tutorial` (State, Advance, Skip, Result), family `Boosts` (State); payload comments for the M5 growth of Fight.State / Heart / Beat / Watch and Punch.Result; `FAMILY_COUNT` 17; no Analytics family (server only); the zone pop-up needs no c2s |
| Ids | `Shared/Ids.lua`: `z1_t0` (37th, appended last), `ROLLABLE` 36, starter rarity, `z1_anchor2`, `HEART_WHY` + hit, attack states/modes, timed boosts, reward actions, prompt stages, 14 tutorial step ids, alert slots and reasons |
| Config | `Config/Fight.lua` ATTACK + `windupS`; `Config/Zones.lua` z1_t0 Power/income, `M5` block behind `M5_LAYOUT = false`, `gateZ`; new `Config/Rewards.lua`, `Config/Tutorial.lua`, `Config/Analytics.lua`; `Config/Boosts.lua` TIMED; `Config/Rebirth.lua` KEPT |
| Save v4 | `Data/Schema.lua` (VERSION 4, 11 keys, protected, claims, `validateV4`, reconcile of fixed fields), `Data/Migrations.lua` step 3 with the three seeds |
| Boosts | `Systems/Boosts.lua`: built-in `timed` provider, `addTimed`, `timedLive`, `sendTimed` (`Boosts.State`) |
| Stubs | `Systems/Analytics`, `Systems/Rewards`, `Systems/Tutorial`; `Controllers/FightEvents` (complete hub), `Controllers/Tutorial`, `Ui/Tutorial` (spotlight API), `Ui/Rewards`, `Ui/ZoneCard`; started from `Main.server` / `Main.client` |
| Hooks | `Shared/TestHooks.lua` + `test-hooks.md`: FightAttack, FightWindup, DailyDay, DailyReset, GroupMember, ReferredBy, TutorialStep, TutorialReset, ZoneCardShow |
| Skins | both `Names` (z1_t0 "Bag Brute", rarity.starter, tiles.rewards, ui.fightBack / boosts / rewards / tutorial / zoneCard), both `Tokens` (`colors.rarity.starter`), both `Models` (z1_t0 stand-in on the swayer z3_t3 at tier 1 height) |
| Checks | new `studio/checks/ContractM5.lua` (edit mode, 56 rows A-H); kept true: `StandIns.lua` (37 / 31), `Saving.lua` phases c and d version-relative, `Training.lua` (record version >= 3) |

## The zone bounds (the instruction: the place must still start and play on the current world)
`Config.Zones.M5_LAYOUT = false`. `REGION`, `ROAM`, `ROAM.FALLBACK_AREA` keep the M4 numbers (room 30..120, width 76,
gates 236 + 120 n, 4 rolling); every runtime reader (Systems/Roam, Controllers/BossVisuals, Feel, ZoneLighting, Fight's
SHOULDER) is unchanged. The M5 numbers are only in `Config.Zones.M5`. W1: Z-1 builds from `Config.Zones.M5.*`; Z-2
flips the one line to `true`, and the block at the end of the file copies the M5 values into those tables in place.
ContractM5 row D7 asserts the place is still on the M4 bounds.

## Repo scans (run 2026-11-28, after the changes)
| Scan | Result |
|---|---|
| `python tools/check_guard.py` | exit 0: 137 studio scripts, 0 without the guard |
| `python tools/check_skin.py` | exit 0: 148 files, names creatures 37 / zones 6 / hazards 6 / products 18, 0 hits, 0 files that do not lex |
| `python tools/check_streaming.py` | exit 0: 0 unmarked lookups, 0 boss builders without a mode |
| `python tools/check_labels.py` | exit 0: 2 BillboardGui creations, 0 problems |
| `python tools/check_nosteal.py` | **exit 1, 1 hit, not this task's file**: `tools/audio/m5_build.py:47` (new, untracked; M5-S-1's sound list: the counter sting's candidate "shield/block"). Routed to the orchestrator / S-1 (rename the candidate label or allow-list it) |
| `python tools/check_assets.py` | exit 0: 193 ids in the skin, 193 in `assets.md` |
| lexer + block balance (check_skin's lexer on every touched file incl. the studio checks; `function/if/do` vs `end` with if-expressions counted) | every file lexes; balance equals the if-expression count in every file (same as HEAD for the unchanged ones) |
No Luau analyzer is installed (the build installs nothing): syntax beyond the lexer is first proven by G0's sync.

## For the G0 gate (run list, edit mode unless noted; sync once first)
1. `checks/ContractM5.lua` (expect 56 PASS / 0 FAIL).
2. `CheckSkin.lua` parts 1-2 (z1_t0 rows in both skins; the M5 keys have the same shape) and `python tools/check_skin.py`.
3. `checks/StandIns.lua` (37 ids, 31 stand-ins incl. z1_t0 until B-2).
4. `checks/Saving.lua` phases `c` and `d` (play mode; the v1 -> v4 and v2 -> v4 loads, the stand-in v5, the fresh v4).
5. `checks/Rebirth.lua` (RESET + KEPT cover the 11 new keys), `checks/Training.lua` (record version >= 3).
6. CheckAll smoke: the server and client start lines (`[HFB] server up`, `[HFB] client up`) with no `failed to start`
   for Analytics, Rewards, Tutorial, Ui/Rewards, Ui/ZoneCard, Ui/Tutorial, Controllers/Tutorial, and the old fight, roam
   and zone checks unchanged (nothing reads Fight.ATTACK or Zones.M5 yet).
On-screen checks: none (nothing a player sees changed: every new module is a stub; the bag boss is not live).

## Owed elsewhere (in the contract)
- R-1: `Systems/Offline` counts `income2x` through `Income.mult` (contract section 4): exclude the timed provider.
- B-2: the eight tier-0 call sites (contract section 2) before the bag boss goes live; StandIns back to 30 after import.
- T-1: `Funnel.mark` onto `Config.Analytics.ONBOARDING` through the W2 gate (`Ids.FUNNEL` unchanged now).
- F-1: retire `stall`/`one` in `Ids.HEART_WHY` and `ONE_HUSS_HEART_FROM` through the gate once no check reads them.
- G1: the coordinate sweep (`Config.Zones.gateZ(n)`) right after Z-2's flip.
