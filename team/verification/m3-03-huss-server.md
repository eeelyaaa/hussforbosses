# M3-03: the release huss on the server (evidence)
Scripter (opus), 2026-11-26/27. Quality pass: **Function** (server). Built to `requirements/m3-contract.md` B, C, E, F, G, H
and `requirements/m3-release-huss-numbers.md`. TEAM CALLs M3-03-1 to -6 in `decisions.md`. Game repo, nothing committed.

## What changed
- `src/ServerScriptService/Systems/Punch.lua` rewritten: `Punch.Huss` handler (`Punch.huss` seam) -> `Punch.Hold` / `Punch.Result`;
  hold start = max(press, busy end) on two clocks (claimed and receipt, M3-03-1); `HOLD_SLACK_S` mismatch -> receipt hold;
  grades through `Config.Punch.judge`; gap rule; expiry at barEnd + 0.25 s; cancels (fight start/end, death, carry, leave);
  fight slots and the stall Miss; one-huss heart from Hard up; auto exact grade and takeover; funnel marks; stats
  `holdMismatch`, `noHold`, `expired`, `cancelled`, `byGrade`, `downs`; log entries carry `grade`, `how`, `offMs`.
  `Punch.Report` handler gone: a listener ignores and counts (`reportDropped`), `Punch.report` the same no-op (M3-03-2).
- `Systems/Fight.lua`: damage by `HUSS_VALUE`, `Fight.Beat.size` = grade, `Fight.Heart.why`, `zoneMult` on the fight and
  in `Fight.State` (`goodMs`/`perfectMs` kept as retiring fields).
- `Systems/AutoPunch.lua`: `refuse(player, context, now)` at the down (place, pass, rate one per 0.75 x CYCLE), `release`,
  `noteDown`; `grade` kept as a retiring alias.
- `Systems/Bag.lua`: `value` by `HUSS_VALUE` (M2 grades fall back), `gains` returns one value per huss.
- `Config/Punch.lua`: `CYCLE` reads `HOLD_T` (same values).
- Checks: new `studio/checks/Huss.lua` (phases a to e); `Punch2` a to c retired (NOTE), d kept; `Refusals` a,
  `BurstValues` (now also a1/a2/b1/b2, the MCP play call times out near 60 s), `CoreLoop` a/b and `NoDelay` moved to the
  release huss.

## What ran (Studio MCP, `studio` lock held by `scripter-hussserver`, released; play stopped; no HFB_ attribute left)
Edit: sync, `CheckAll` install, Huss and Punch2 added to TmpChecks; all four systems `require` without error. Each row is
one `run_script_in_play_mode` of `require(game.ServerStorage.TmpChecks.<Check>)({ phase = ... })`. End: CheckAll cleanup.

| Check | Result | Notes |
|---|---|---|
| Huss a (numbers, bag grades) | 30 / 0 | run 1 29/1: check bug (Power had passed 25; barEnd label), fixed and rerun |
| Huss b (rules, forged edges, rate, mash) | 23 / 0 | forged release 1.30 s claimed 1.05 -> receipt (one/late); mash 6 s = 4 punches |
| Huss c (fights) | 22 / 0 | stall at 1.90 s (paper 1.865); Hard tap -> beat then heart 'one' |
| Huss d (auto, takeover, rates, death) | 17 / 0 | Auto 2.410 / s (2.41), Perfect Auto 4.819 / s (4.82) |
| Huss e (real client hooks) | **UNVERIFIED** | first call timed out; inline retry: 0 Punch.Huss from the client in 16 s of AutoRelease: M3-04's client not in the place |
| Refusals a | 19 / 0 | stall 1.90 s |
| BurstValues a1 / a2 / b1 / b2 | 14 / 20 / 20 / 11, 0 FAIL | cycles 1.652-1.665 and 1.015-1.034; counts 1,2,2,3,4,7 and 2,3,4,5,8,13 |
| BurstValues a (whole) | timed out (MCP), split as above | |
| CoreLoop a/b, NoDelay | **UNVERIFIED, not run** | need M3-04's client (AutoRelease) |

Total run: **176 PASS, 0 FAIL** on the final code.

## Owed
- Huss e, CoreLoop a/b, NoDelay after M3-04 is synced (each under 60 s per call; Huss e may need splitting).
- Refusals b's probe fuzz still sends `Punch.Report` only; M3-07 adds `Punch.Huss` to `CheckProbe` and to CheckLib's C2S list.
- Power a second is measured on the claimed clock at the client cadence (the server's accounting), not on a real client.

## Gate run 2026-11-28 (scripter-gate1)
Huss e 8/1 (perfect: three 2, one 1, Huss.lua:712), CoreLoop a 20/0, b 36/0, NoDelay a 8/2 (sample thresholds). See m3-w1-gate.md. ClientPunch probe not re-run.
