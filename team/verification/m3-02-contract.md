# M3-02: the release-huss contract and skeletons (tech-lead, opus, 2026-11-26)
Contract: `requirements/m3-contract.md`. Numbers: `requirements/m3-release-huss-numbers.md` (M3-01). Quality pass: none
(contract and key skeleton; no player-facing change). Game repo `projects/huss-for-bosses`, nothing committed.

## Changed
- `src/ReplicatedStorage/Shared/Net.lua`: `Punch.Huss` (c2s, one remote for the down and up edges, rate 8, TEAM CALL
  M3-02-1), `Punch.Hold` (s2c); M3 payload notes on `Punch.Schedule`, `Result`, `Burst`, `Fight.State`/`Beat`/`Heart`;
  `Punch.Report` and the ring `Schedule` marked retiring. Old remotes untouched, so M2 code still runs.
- `Shared/Ids.lua`: `RELEASE_GRADES { one, two, three }`, `RELEASE_HOW`, `HEART_WHY`.
- `Shared/Config/Punch.lua`: the M3 block with the designer's values (`HOLD_T`, `TAP_MAX_S`, `ZONE`, `BAR_*`,
  `HUSS_VALUE`, `ONE_BUSY_FRAC`, `HOLD_SLACK_S`, `OVERHOLD_SLACK_S`, `RELEASE_BIAS_MS`, `RATE["Punch.Huss"]`) and the
  shared functions `T`, `zone`, `judge`, `minHold`, `busyAfter`. `Config/Fight.lua`: `W3_FLOOR_MS`, `ONE_HUSS_HEART_FROM`,
  `ZONE_MULT` (+ `zoneMult` on each band), `oneHussCostsHeart`. `Config/AutoPunch.lua`: `RELEASE`, `PERFECT_RELEASE`,
  `CYCLE_TOLERANCE`, `TARGET_POWER_PER_S`. M2 keys left in place (retired by M3-03, list in the contract D).
- `Shared/TestHooks.lua` + `team/test-hooks.md`: `AutoRelease`, `SendLag` added; `AutoTap` marked retiring; `AutoMix`,
  `AutoPlayer` extended. `docs/controls.md`: press, hold, release rows.

## Checks (Studio MCP, `studio` lock held and released; devsync on 34874)
| Check | Result |
|---|---|
| Sync `src/` (edit mode) | ok, no error |
| CheckSync (edit) | ran, no error (its prints are not returned by `run_code`, as at M2-01) |
| Edit-mode probe of the real modules: `Config.Punch.zone` against the numbers' tables (bag 80/200, 68/170, 49/123; 5 rebirths 44/111; 10 rebirths 53/131 vs paper 52 (rounding); Hard 60/150, 27/77; Near impossible floor 25/75), `barEnd` floor 1.365 / 0.557 (paper 1.37 / 0.56), `judge` tap/three/two/late/over, busy 0.83 / 0.61, heart rule + zoneMult, auto grades, `Punch.Huss` rate 8, hooks listed | 17 PASS, 0 FAIL |
| Refusals live (edit) | ran, no error |
| Refusals phase a (play, the M2 ring path still live) | **PASS 19/0** |
| Remotes in play: 65 specs = 65 instances (63 + `Punch.Huss` + `Punch.Hold`) | PASS |
| `tools/check_guard.py` | 82 scripts, 0 without the guard |
| `tools/check_skin.py` | 0 hits |
| Cleanup: TmpChecks and probe removed, no `HFB_` attribute left on Workspace | PASS |

Not mine, seen in the console from other agents' work earlier in the session: `Ui/Prompts:148 attempt to index nil
with 'AbsoluteSize'` (client, repeated) and a ScreensC run with 19 FAIL (shop cards); both from the in-flight M3 UI
wave, reported to the orchestrator, not touched.

## On-screen checks owed
None (no player-facing change).
