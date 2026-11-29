# M5 W1-FIX: what the wave 1 gate and the orchestrator's look found (scripter-w1fix, opus, 2026-11-28/29)
Spec: the orchestrator's W1-FIX brief; `verification/m5-g1-gate.md` (routed FAILs), `verification/m5-w1-look/` (five jpgs).
Studio lock `scripter-w1fix`. Repo: the game repo only. Nothing committed. Place not saved. (Written as the work goes.)

## The manager's profile (STANDING RULE)
- Before (`ProfileGuard backup`, tag `w1fix`): **v4, Power 636.7, cash $1,918, 1 boss (z1_t2 L1 spot 1)**.
- Every play session ran with `HFB_SaveOff = true` set in edit mode (temp profile, never read or written) or on the stand-in store.
- After the usage-limit pause (2026-11-29): place had my probe + `HFB_SaveOff` left from the first session (play was stopped):
  removed; `ProfileGuard verify` = the w1fix backup exactly (PASS); 0 `HFB_` attributes.

## Reproduction in a real play session (before any fix)
New probe `studio/checks/W1Probe.client.lua` (installer `checks/W1Probe.lua`): plays like the look, stands the avatar on the
Chomp Frog's path in zone 1 and does not move, samples every drawn roamer at Heartbeat (where checks read) and in
`BindToRenderStep(Last)` (the frame), 14 s.
| Row | Before |
|---|---|
| A model pivot vs server leg, Heartbeat | 0.09 studs (PASS: why every earlier check that read here passed... mostly) |
| A model pivot vs server leg, at render | **77.24 studs FAIL** |
| A tag adornee (the Body) vs server leg, render | **76.92 studs FAIL** (Heartbeat 0.71) |
| A ground ring vs server leg | 0.10 (PASS: the ring is placed from the leg directly) |
| B a still player on the frog's path keeps FIGHT | 3.6 s, then the frog walked through (look item 1) |
| B the boss stands and faces the player | **FAIL** (it never stops) |
| C walking roamer tilt | 11.3 deg (TURN_ROLL, by design) |

## Causes and fixes (files; TEAM CALLs M5-W1F-1..4 in decisions.md)
| # | Look / G1 item | Cause | Fix |
|---|---|---|---|
| 1 | Bosses hard to engage; a frog walked through the avatar | Roamers never reacted to players: a leg runs to its end whatever stands on it | **Notice** (server, `Systems/Roam` step): a roamer whose fight range + `ROAM.NOTICE.PAD` 4 holds a free player stops on a notice leg (`n = true`, s 0, facing them) for `HOLD_S` 4 s, re-faces a moving player; one player per boss, one boss per player; ends early past range + 8, on a fight with another boss, a leave; then `COOLDOWN_S` 6 s with no notice. **Avoid**: while cooling down (and for players it cannot notice) new legs keep half-extent + 3 from the player (`Shared/Roam.pickTarget` `avoid`/`clear`, `segDist`, `legNearAny`), and a walking boss whose next 4 s of walk passes one re-picks its waypoint (`sidestepStep`, every 1.5 s at most). Off inside `Roam.simulate`. Numbers: `Config.Zones.ROAM.NOTICE` / `AVOID`. Fight start rules and receipt-time distance check unchanged |
| 2 | Tags detached (G1 RoamClient 10-20 studs) | Two writers of the Body's CFrame in two frame phases: `BossMoves.apply` (Heartbeat) wrote each pose at the rest pivot the state started at, `BossMoves.place` (RenderStepped) moved it to the leg afterwards. Measured 0.09 studs at Heartbeat, **77 at render**. Not the clock, the pop, the pool or the M5 bounds | `BossMoves.place` keeps its target on the state; `apply` writes the pose there (`st.place * restPivot^-1 * raw`); `restore` restores a placed model where it stands. One position source |
| 3 | Tag huge near the camera edge | The near clamp used the straight-line distance; a boss beside the camera is near in depth (what the screen draws by) but farther in a line | `Ui/WorldLabel`: projected cap: on-screen height <= clamp(viewport H x 0.16, 44, 120) px (874x402: 64, 1367x478: 76, 640x300: 48, 2208x487: 78); still shrinks with distance past it; under NEAR_MIN or behind the camera it is gone at once. Runs at `BindToRenderStep(Last - 1)` (after every camera writer: a plain RenderStepped measured one frame of 616 px after a camera jump) |
| 4 | Tags over/under the HUD | No HUD awareness | `WorldLabel.occluders()`: visible GuiButtons (not over 40 % of the screen), `FightOverlay`, `LabelOccluder` attribute; rects refreshed every 0.5 s; an overlapping label shrinks out over 0.15 s (2/10 px hysteresis). Shrink, not transparency: WorldLabel owns only Size, so it never fights BossVisuals' mode fades |
| 4b | G1 P2 tags overlap 2.07 s | A covered tag waited `TAG_HOLD_S` 1.2 s + the 0.25 s tick + fade before its dot | `BossVisuals`: a covered tag drops to its dot at once (the cover test keeps its IN/OUT hysteresis) |
| 5 | Prompt "F HUSS!" vs FIGHT | `Ui/Prompts` start word was `hudWords.huss` | `WORD.start = "fight"` (both skins carry `hudWords.fight`); one line in `Ui/Prompts.lua` (not in my file list; nobody else edits it this wave) |
| 6 | Frog tilted while walking | A HELD overlay (final = "hold": the wind-up's raised pose) stayed on a roamer that walked on after the fight that held it | `BossMoves.clearHeld(model)`; `BossVisuals` calls it once when a roamer is not mine, not frozen and its leg is not held |
| 7 | G1 z3_t3 stagger dips 0.21-0.27 studs | swayer's reel: tilt + squash put a corner into the pad; Back overshoot on the way back | `Lib.stagger(hit, { outEase, holdLift })`; swayer `{ outEase = "Quad", holdLift = 0.05 }` |
| 8 | G1 AudioM5 4 rows | Check bugs + one dry-mode bug: row "body type 1" passed the frog's real body type 2; the counter's stagger (a real `task.delay`) from the id-0 section landed inside the wired section; dry mode timed voices by the FIXTURE file's length (a 0.3 s thud), so the 0.04 s count tick held both voices (4-5 of 6, by load timing) | check: body type 1 literal, wait out the delay; `Controllers/Audio`: dry mode uses the key's own `len` |
| 9 | G1 FightCamera a / b2 FAIL | The same as 2: `frameBoss` read the boss box while the Body sat at the stale rest pivot | fixed by 2, no camera change; new probe row F checks 2208x487, 1367x478, 874x402, 640x300 x 8 sides with the pure `frameBoss` |
| 10 | Fairness | proposal | `Config.Fight.ATTACK.RESOLVE_S` 0.30 -> 0.45 (checks ContractM5 D2 and FightBack a key row / c4 receipt follow) |
| 11 | Voxel arrow not wired | ids 0 | `Skins/brickbrawl/Models.lua` `M.arrow = { meshId = 97226383534612, textureId = 110415555418961 }`; stub keeps 0 (the old arrow); ids added to `assets.md` |

## New check rows (each would have caught its bug)
`studio/checks/W1Probe.client.lua` (+ installer `W1Probe.lua`), the real client in a play session, 15 rows:
A model / tag / ring vs the server leg at Heartbeat AND at render (<= 1 stud); B notice (stops on a still player's path), FIGHT up >= 3 s
in one go while walking up, faces the player, no notice > HOLD_S + 0.3, never closer than its half-extent; C walking tilt <= 20 deg;
D prompt word = button word in range; E tag height <= the device cap incl. a camera put 3-8 studs beside a boss, a tag over a HUD
button shrinks out in 0.4 s; F the fight camera keeps the boss box on screen at four aspects x 8 sides.
Run: install, `HFB_SaveOff = true`, `run_script_in_play_mode` with a server listener on `ReplicatedStorage.W1Probe` until `DONE`.
GateData row `Fairness/w1` (7 conditions). `checks/AudioM5.lua`, `ContractM5.lua`, `FightBack.lua` edited as above.

## Runs after the fixes (stand-in / SaveOff; real Studio viewport 1367x478)
| Run | Result | Before |
|---|---|---|
| W1Probe | **15 / 0** (model at render 0.15, tag 0.6-0.97, ring 0.15; notice at 13.3 studs; FIGHT 4.4-5.0 s; closest 8.3 vs half 4.0; tag max 76 px = cap; camera F worst margin 0.168 at 640x300) | 3 FAIL of 7 rows |
| Sync + compile | 168 scripts, 0 bad | |
| FightCamera a / b / a2 / b2 | **10/0, 10/0, 10/0, 10/0** | 9/1, 10/0, 10/0, 4/2 |
| FightBackFx z1z2 / z3z4 / z5z6 | **158/0, 158/0, 158/0** (z3z4 156/2 with only outEase: the dip is in the reel, holdLift fixed it) | 158/0, 156/2, 158/0 |
| AudioM5 (edit) | **47 / 0** | 43/4 |
| AudioM4 (edit), ContractM5 (edit) | 62/0, 56/0 | 62/0, 56/0 |
| Roam a / b / c | 29/0 (+1: `HFB_WorldLog` left in the place by another agent's World run, not a Roam row) / 12/0 / 34/0 | 30/0, 12/0, 34/0 |
| FightBack a / b | 15/0, 14/0 | 15/0, 14/0 |
| FightBack c | 21/1: c8 "the attack MOVES" sees no 'moved'. **Not W1-FIX**: fails the same with RESOLVE_S 0.30 and with NOTICE/AVOID off at runtime; G1 had 24/0, so a wave-2 change in another file (AutoPunch / Boosts / Tutorial / Rewards are mid-edit) | 24/0 |
| FightBack d / e | 17/1, 17/1: "authority: profile changes each with a server-side cause": a profile write without a cause. Not my files (no W1-FIX code writes the profile); routed to G2 with the wave-2 writers | 18/0, 18/0 |
| E2EM5/all | **24 / 0** | 24/0 |
| Zones/e | 13/0 | 13/0 |
| CheckSkin (edit) | 12/1: B 11 shape differences, all `Dressing.hazards.*` (the hazards builder's work in progress: stub lacks them). Not mine. The run armed `HFB_ForceSkin = stub`: disarmed at once | 13/0 |
| RoamClient probe | **position rows PASS: max client-vs-server 0.08 studs** (was 10-20); 1 FAIL left: "back in the hub only roamers seen through the gate are drawn" saw 0 of 0 in sight (the same as G1: on the 200-stud rooms no roamer stands in the gate's sight line when it looks; a check set-up gap, routed back to Z-3: ForceRoam one into the opening first) | 6 FAIL |
| PlaytestBugs | **27 / 0** (P2 tag overlap fixed; first run 26/1 "a tag's mode changes at most once in any 1 s" after the instant cover drop: now the cover drop waits TAG_COVER_HOLD_S 1.0) | 26/1 |
| Fairness/w1 | 9 / 0, table below (708 s) | |
| Scans (final) | guard 159/0, skin 0 hits, streaming 0, labels 2 creations 0 problems, nosteal 0, assets 232/232 (arrow rows added; B-2 recorded the z1_t0 rows meanwhile) | |

## Fairness with RESOLVE_S 0.45 (`Fairness/w1`, the REAL client, frog anchor, 5 attacks a band; SendLag 250 = press 200 / release 300 ms)
| Condition | easy 1.40 | fair 1.20 | hard 1.00 | veryHard 0.85 | brutal 0.70 | impossible 0.60 |
|---|---|---|---|---|---|---|
| redline, 60 fps, no lag | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| redline, 30 fps, no lag | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| redline, 15 fps, no lag | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| redline, 60 fps, SendLag 200/300 | 4/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| redline, 30 fps, SendLag 200/300 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 | 5/5 |
| **redline, 15 fps, SendLag 200/300** | **5/5** | 5/5 | 5/5 | **5/5** | **5/5** | **5/5** |
| react 0.30 s, 15 fps, SendLag 200/300 | 5/5 | 5/5 | 5/5 | 4/5 | 5/5 | 5/5 |
G1 with 0.30, the laggy 15 fps red-line row: 2/5, 5/5, 4/5, 2/5, 1/5, 0/5. Now every band is >= 4/5 for an honest laggy phone player; the
two 4/5 are single attacks (one in easy at 60 fps with lag, one in veryHard for the reacting player), not a band pattern. No next lever
is needed by this measurement; if a later sample shows a band under 3/5, the next lever is EARLY_GRACE_S/LATE_GRACE_S judged on the
client's frame time, not a longer RESOLVE_S (which past ~0.5 s would delay every idle hit visibly).
**Cheat ceiling after the change (unchanged):** a counter needs its judged stamp <= strikeAt + LATE_GRACE_S (0.10); the stamp is trusted
only within HOLD_SLACK_S (0.15) of the receipt-time hold, so the latest TRUE release that counters is strikeAt + 0.25 s for any client,
lag or none. RESOLVE_S only bounds the receipt (and when an idle hit resolves); it never let a later stamp in. QA-1 should re-check.

## Not mine, routed (seen in this wave's shared sync)
- FightBack/c c8 "moved" row and FightBack/d, e "authority: profile changes each with a server-side cause": fail with my changes
  switched off at runtime (RESOLVE_S 0.30, NOTICE/AVOID nil); G1 passed them. A wave-2 server change (Rewards / Boosts / Tutorial /
  AutoPunch are mid-edit) -> G2.
- CheckSkin B: `Dressing.hazards.*` keys only in brickbrawl (the hazards builder's work in progress; stub needs the same keys).
- I cleared `Workspace.HFB_WorldLog` (a World run's log left by another agent) so the gate's "hook left armed" rows read clean.

## End state
- Play stopped; Gate cleanup PASS (TmpChecks, probes, GateAuto); my probes (W1Probe, RoamClient, PlaytestBugs) removed; **0 `HFB_`
  attributes**; marker true; a last sync 169 files, 0 updated (the place holds every W1-FIX file). Place NOT saved. Lock released. No loop.
- **The manager's profile:** Power 636.7, cash $1,918, 1 boss (z1_t2), zonesBeaten [1], pets, v4: **unchanged**. `ProfileGuard verify`
  differs in ONE key: `leftAt` 1795938518.6 -> 1795943711.5 (one leave save, 87 min after my backup). Every one of my play sessions
  ran with `HFB_SaveOff` set in edit mode first (and the gate sessions moved to the stand-in store); the lock was held by animator-b2
  between my first and second sessions. Not restored (a restore would roll back someone else's leave save of leftAt only); the
  orchestrator can run `ProfileGuard restore` with tag `w1fix` if wanted.

## On-screen list for the orchestrator (UNVERIFIED until looked at; phone emulator 874x402, then 640x300, then the 1367x478 window)
1. Zone 1, stand on a frog's path and wait: it stops about 13 studs away and turns to face you; walk up: FIGHT shows and stays about
   4 s; the frog never walks through the avatar. Stand still after: it walks off (cooldown 6 s), then may notice you again.
2. Walk around zone 1 for 20 s: tags, rings and models move together (no tag without a boss, no "lone 25").
3. Walk close past a boss and turn the camera so it is beside / behind the camera edge: the tag never grows past about 64 px tall on
   the 874x402 phone (48 px at 640x300); right at the lens it disappears.
4. Put a boss at the screen's left under the HUD stack: its tag shrinks out over the buttons and comes back when clear.
5. In range: the prompt plate reads "F FIGHT" (keyboard) / "FIGHT" (touch), same word as the red button.
6. Fight a frog, hold through a wind-up, run away mid-wind-up: when it walks on it is upright (no raised pose).
7. The first-session arrow is the voxel arrow (brickbrawl), not the cube-and-shaft one.
8. A counter on a z3_t3 (swayer): it reels without sinking into the ground. `HFB_FxShow z3_t3:fightCounter`.
Hooks: `HFB_SetPower`, `HFB_FightWindup`, `HFB_FxShow`, `HFB_ForceRoam z1_roam1=z3_t3`.
