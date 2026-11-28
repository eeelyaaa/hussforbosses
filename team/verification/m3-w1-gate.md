# M3 wave 0/1 gate run (scripter-gate1, 2026-11-28)
Studio MCP, `studio` lock `scripter-gate1` (released). Place synced by the orchestrator at 00:02; no DevSync sync run here. Checks installed
with Gate "install" (TmpChecks) plus Huss, MovesM3, BossFx added by hand; Gate "cleanup" at the end (no TmpChecks, probes or HFB_ left).
Play stopped, `get_studio_mode` = stop.

| Check | PASS / FAIL | Notes |
|---|---|---|
| Huss e (real client, release huss) | 8 / 1 | Client now sends Punch.Huss (the earlier "0" is refuted). FAIL `AutoRelease perfect (real client): every accepted release three`: three 2, one 1 (same on 2 runs; near/far/tap/over/double/SendLag PASS). First hold of the phase lands `one`: suspect cold start (first hold after join) or Power-zone shift; not diagnosed. Check: Huss.lua:712 |
| CoreLoop a / b | 20/0, 36/0 | smoke loop on release huss, real client |
| NoDelay a (30 s) | 8 / 2 | FAIL `enough mixed play >= 10 fight releases and >= 4 hearts lost` (7/3) and `boss reacted hitBig>=3, attack>=2` (hitBig 1, attack 2): sample size too small for a 30 s window at the 1.9 s release cycle (NoDelay.lua:101, :122). A 44 s run exceeds the MCP's ~60 s call: cannot be run longer. Thresholds need lowering or a split |
| ClientPunch probe (m3-04 phases) | NOT RUN | needs its server-side setup (bag pad, Power, PassOwned) which is not in a file here; m3-04 evidence stands (bag1..4, hooks, fight, auto: 0 FAIL) |
| WalkSpeed a | 11 / 0 | spawn 24, respawn 24, carry 18, Fast Carry 24, tolerance 1.5 |
| Hazards a / b / c | 28/0, 26/0, 9/0 | |
| MovesM3, z1..z3 | 4 FAIL | z1_t1 walk 0 step events in 1.2 s; turn-rate 3894 / 569 / 647 deg/s for z1 / z2 / z3 (limit 270 +60) |
| MovesM3, z4..z6 | 4 FAIL | z4_t4 walk 0 step events; z5_t5 turn 468 (limit 200 +60); z5_t5 pad2 lowest -4.47 studs (tail slam under the pad); z6_t6 turn 466 |
| MovesM3, global | 1 FAIL | idle updates 8.5 a second (target ~15); all caps, culls, rates, pad bag PASS |
| BossFx (edit and play) | ~50 / 1, then CRASH | FAIL `level 0: aura off, nothing left in FxClient`. Then an error ends the check at line 172: `defeatAt is not a valid member of Model` from `BossFx.step` (src Controllers/BossFx.lua:921 `for rec in pairs(tracked)` iterates the models; should be `for _, rec in pairs(tracked)`). Rows after it (pool return, cheer, cleanup, removal, destroy) did not run. The check starts BossFx itself (requires the module) |
| Play start, 12 s idle | 0 errors, 0 warnings | server and client lines in the call's logs/errors; the smoke = CoreLoop a/b above |
| Hub jump test (default JumpPower 50 / JumpHeight 7.2, walk 24, server-owned character, jump held 2 s toward +Z from Z 222) | all HELD | X 6, 60, 150, 184, 186, 226, 228, 300, 406: maxZ 231.5 (front wall/blocker held); diagonals at both ends held; left/right/back walls held (ended 0.7 / 411.5 / 1.9). Only the gate opening (X 188..224) lets through (X 190, 224, 206 control, diagonals from 186/226 slid into it). Peak Y 12.5 from a start Y 4 |
| Run times at walk 24 | measured | spawn (206,160) -> gate plane Z 235: 3.15 s (75 studs). Bag pad (89,165) -> gate via (98,179): 5.48 s (128 studs; paper 5.8-7.3). Bag pad -> zone 1 fixed ring edge (ring 12 wide): 7.55 s (180 studs; paper 7.6-9.2) |

Not run: ClientPunch probe; BossFx rows after the crash; real finger/touch checks.

## Fix run (scripter-hussfix, 2026-11-28, opus)
Studio MCP, `studio` lock `scripter-hussfix` (released). Full DevSync sync after 3 quiet minutes under `src/` and `check_guard` 0; Gate "install" (now installs Huss, MovesM3, BossFx, ClientPunchSetup and the ClientPunch probe), "cleanup" at the end (0 HFB_ left, no TmpChecks, no probes, play stopped).

| Check | PASS / FAIL | Notes |
|---|---|---|
| Huss a / b / c / d | 30/0, 23/0, 22/0, 17/0 | Auto 2.410 and Perfect Auto 4.819 Power a second |
| Huss e | 10/0 (twice) | new row: the FIRST perfect release of the session is three (three/zone/-1, a fresh join at t=3.7 s). Release order printed per mode |
| NoDelay a (30 s) | 10/0 | 29 fight releases, 8 hearts, hitBig 8, attack 8, 8 wins; thresholds unchanged |
| Bag a | 22/0 | BuyStrength and BuySpeed accepted 110 studs off the pad |
| CoreLoop a / b | 20/0, 25/11 | b's 11 FAIL are not these changes: the fight the check starts is now Power 40 (health 400, veryHard; carried z1_t2), Zones.PadBeaten backIn 0, and the cash pad pays 66 not 30. The world/zone data changed under the check (Zones / stand-ins owners, mid-edit) |
| ClientPunch bag1 / hooks1 / auto | 15/0, 6/0, 10/0 | through `ClientPunchSetup`; Perfect Auto Punch threes 4 of 4 on the real client |
| ClientPunch fight | 2/1 | the probe never saw `Fight.inStartRing()` in 45 s: the real client's Huss press in Chomp Frog's ring does not start a fight now (same symptom in NoDelay before the server start: 16 s with the server's canStart nil and no fight). Client Fight start entry is mid-edit by its owner (roamers) |
| Not run | | ClientPunch bag2..bag4, hooks2, hooks3 (lock queue of 3) |

Cause of Huss e: not a cold start. The server's release order shows the first hold was three; the stray `one` was the LAST hold of the 4 s window. The check clears `HFB_AutoRelease` mid-hold, and `TestClient` dropped its plan when the hook went nil, so that hold ran to the bar's end and landed one/late or one/over. A second form: a hook cleared in the same frame as the press never made a plan at all (SendLag row, one/late/315). Fixed in `TestClient` (plan made in the press's own frame, a hold the hook opened is let go at its planned time after the hook clears, the plan follows the snapped zone). Nothing in `Punch.lua`, `Hold.lua` or `AutoHold.lua` changed: the real player path was right.

## Re-run 2026-11-28 (animator-fix1) of the MovesM3 and BossFx rows
MovesM3: 179 / 0, 179 / 0, 13 / 0 (was 9 FAIL); BossFx: 72 PASS / 0 FAIL, no crash (was 1 FAIL then a crash at line 172). What was wrong and the fixes: `m3-f2-f3-motion.md` and `m3-f4-auras.md`, "Fix run 2026-11-28". The run swapped in only the four modules of this task (no full sync: others were mid-edit); the next full sync brings the same files.
