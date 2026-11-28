# M3 contract: the release huss (remotes, server state, rates, auto, fights, hooks, file ownership)

**Status: COMPLETE (M3-02, tech-lead, 2026-11-26)** against M3-01's `requirements/m3-release-huss-numbers.md` (the
numbers; this file names them, never changes them). In code: `Shared/Net.lua` (`Punch.Huss`, `Punch.Hold`, the M3
payload notes on `Punch.Schedule`, `Result`, `Burst` and the `Fight` family), `Shared/Ids.lua` (`RELEASE_GRADES`,
`RELEASE_HOW`, `HEART_WHY`), `Config/Punch.lua` (the M3 block: keys, values and the shared functions `T`, `zone`,
`judge`, `minHold`, `busyAfter`), `Config/Fight.lua` and `Config/AutoPunch.lua` (M3 key blocks), `Shared/TestHooks.lua`
and `team/test-hooks.md` (`AutoRelease`, `SendLag`; `AutoTap` retiring), `docs/controls.md`. M3-06 reviews this with
the code. Supersedes, for the punch: `m2-contract.md` B1 to B5 and the `Punch` rows of C; `m1-contract.md` D's ring.
Everything else in the M1 and M2 contracts stands.

The manager's words (`decisions.md`, notes after M2, item 3) are the spec: tap = one huss; press and hold fills a bar;
let go in the perfect zone = three hussies and PERFECT; a near miss = two; further = one; the zone narrows with Power
and widens a little with rebirths; the server owns the bar's timing from the press and judges the release.

## A. Who owns what in M3-A (no two tasks that run together share a file)
Wave 2 runs M3-03, M3-04 and M3-05 together; wave 3 runs M3-06, then M3-07. A task that needs a change in a file it
does not own writes the request in its report; the owner makes it.

| Task | Owns |
|---|---|
| M3-02 tech-lead (done) | this file; `Shared/Net.lua`, `Shared/Ids.lua`, `Shared/TestHooks.lua`, `team/test-hooks.md`, `docs/controls.md` until M3-07 (M3-07 may delete the retiring entries listed in J, nothing else) |
| M3-03 scripter (opus) | `Systems/Punch.lua`, `Systems/Fight.lua`, `Systems/AutoPunch.lua`, `Systems/Bag.lua` (only `value`/`gains`/`applyBeat` for the release grades), `Config/Punch.lua`, `Config/Fight.lua`, `Config/AutoPunch.lua` (values after this skeleton; key renames only through M3-02), `studio/checks/Punch3.lua` (new) |
| M3-04 scripter (sonnet) | `Controllers/Ring.lua` (deleted; replaced by `Controllers/Hold.lua`, new), `Controllers/AutoRing.lua` (deleted; replaced by `Controllers/AutoHold.lua`, new), `BurstClock.lua`, `Input.lua` (press and release edges; before M3-26 adds `Input.on`), `Fight.lua` (client), `Audio.lua` (only its `Ring.*` reads), `Watchers.lua` (release grades on `Punch.Burst`), `TestClient.lua` (`AutoRelease`, `SendLag`, `AutoPlayer` grades), `Main.client.lua` (the Huss routing; before M3-38), `studio/checks/ClientPunch.client.lua` (its probe, renamed in place) |
| M3-05 gui-designer (sonnet) | `Ui/HussButton.lua`, `Ui/FightOverlay.lua`, `Ui/HussBar.lua` (new), the bar's keys in `Skins/brickbrawl/Tokens.lua` and `Skins/stub/Tokens.lua` (a `hussBar` block only), `studio/checks/HudViews.lua`, `PerfectFloat.lua`. **`Ui/Kit.lua`, `Hud.lua`, `Counters.lua` and the HussButton are being edited by the M3 UI wave right now (uncommitted in the tree, 2026-11-26): pull before editing and keep to the view API in I** |
| M3-06 qa-exploit-reviewer (opus) | `audits/m3-06-release-review.md` |
| M3-07 scripter (sonnet) | every check in J's check list, `studio/checks/CheckAll.lua`, `CheckLib.lua`, `Gate.lua`; the deletions in J |

`Ui/BagPanel.lua` reads `Ring.onBagPad()`: M3-04 keeps `Hold.onBagPad()` and leaves a `Ring` shim (`Controllers/Ring.lua`
returning the Hold module's `onBagPad`, `current`, `onEvent`) until M3-31 (owner of BagPanel) switches; then M3-07
deletes the shim. Same for `studio/checks/*` callers of `Ring.*` until M3-07.

## B. What the player does, and the grades (numbers sections 1 to 4)
- The bar runs only **on the own bag pad and in a running fight**. Elsewhere the Huss press does what it did on press
  (Fight.Start in a boss ring, Steal.OwnerPunch near a thief) and opens no hold.
- **Hold start** = `max(press time, the end of the last huss's busy time)`. A press during a burst is kept; the bar
  starts when the burst ends. Press and release both inside a busy time: nothing (button squish only).
- `h` = release time - hold start. Grades (`Ids.RELEASE_GRADES`, `Config.Punch.judge`), with `T` = `HOLD_T[speed]`,
  centre = `T + RELEASE_BIAS_MS`, `w3`, `w2` from `Config.Punch.zone`:

| h | grade | how | hussies | bag value (x Strength x rebirth x pass) | fight damage |
|---|---|---|---|---|---|
| `< TAP_MAX_S` (0.18) | one | tap | 1 | 1 | Power x 1 |
| `abs(h - centre) <= w3` | three (PERFECT) | zone | 3 | 2 + 2 + 4 | Power x 8 |
| `abs(h - centre) <= w2` | two | zone | 2 | 2 + 2 | Power x 4 |
| other, before `barEnd` | one | early / late | 1 | 1 | Power x 1 |
| `>= barEnd` (or the server's expiry) | one | over | 1 | 1 | Power x 1 |

- Beats stay `BEAT` (0, 0.213, 0.401): one huss plays beat 1, two play 1 and 2, three play all three (the third is the
  big one: `BIG_MULT`). Values: `HUSS_VALUE[grade]` per huss, `BIG_MULT` on beat 3 only.
- **Busy** after an accepted release: `Config.Punch.busyAfter(grade, speed)`: one = `ONE_BUSY_FRAC x CYCLE` (0.83 s at
  Speed 1), two and three = `BURST_LEN` (0.61). No other cooldown.
- Speed changes `T` (and so `barEnd` and the one-huss busy), never the zone widths in ms.

## C. Remotes (all in `Shared/Net.lua`; the code comment is the exact payload)
| Remote | Dir | Payload | Rate | Owner |
|---|---|---|---|---|
| `Punch.Huss` (new) | c2s | `{ seq, phase: 'down'|'up', at, context?, auto?, takeover? }` | 8/s (4 pairs) | M3-03 handles, M3-04 sends |
| `Punch.Hold` (new) | s2c owner | `{ seq, accepted, reason?, startAt?, zone? { T, w3, w2, barEnd, centre } }`, one per `down` | | M3-03 |
| `Punch.Result` (payload changes) | s2c owner | `{ seq, accepted, reason?, context, grade, how, hussies, heldS, offMs, auto?, gains, t0, busyUntil }`, one per `up` or server-resolved hold | | M3-03 |
| `Punch.Schedule` (payload changes) | s2c owner | `{ speedLevel, T, w3, w2, barEnd, oneBusy, burstLen, context }` on join, bag pad, fight start, Speed, rebirth | | M3-03 |
| `Punch.Burst` (payload changes) | s2c near, unreliable | `{ userId, context, grade, hussies, auto?, t0 }` | | M3-03 sends, M3-04 plays (`Watchers`) |
| `Fight.State` started | s2c | drops `goodMs`, `perfectMs`; gains `zoneMult` | | M3-03 |
| `Fight.Beat` | s2c | `size` = `'one'|'two'|'three'`, `n` = 1..hussies | | M3-03 |
| `Fight.Heart` | s2c | gains `why: 'stall'|'one'` | | M3-03 |
| `Punch.Report` | c2s | **retiring**: M3-03 removes the handler, M3-04 the sender, M3-07 the entry | | |

**Why one c2s remote (TEAM CALL M3-02-1):** the down and the up must arrive in order; one remote makes that a
property of the wire instead of an assumption about two remotes. `phase` tells them apart; each phase has its own rules.

**Handler order for `Punch.Huss`** (m2-contract C's rule): `Net.onServerEvent` (8/s, table) -> `seq` int, `phase` one
of two, `at` a finite number, `context` one of `Ids.CONTEXTS` on a down, `auto`/`takeover` boolean or nil (anything
else dropped, counted) -> state -> place -> the rules in F -> one mutate. No yield between the first state check and
the mutate. `at` outside `[receipt - TAP_TIME_PAST_S, receipt + TAP_TIME_FUTURE_S]` = the receipt time is used.

## D. Config keys (`Config/Punch.lua` M3 block; values = numbers section 7)
`HOLD_STATUS`, `HOLD_T` (= M2 `RING`), `TAP_MAX_S` 0.18, `BAR_SHOW_S` 0.10 (picture only), `BAR_END_MULT` 1.30,
`BAR_LATE_MIN_MS` 60, `ZONE { POWER_BASE 25, W3_MAX_MS 80, W3_FLOOR_MS 35, NARROW 0.85, W2_MULT 2.5, W2_GAP_MS 50,
EARLY_BAND_MIN_MS 50, NEST_MS 25, REBIRTH_EASE 0.05, REBIRTH_CAP 10 }`, `RELEASE_BIAS_MS` 0, `HUSSIES`, `HUSS_VALUE
{ one 1, two 2, three 2 }` (+ the kept `BIG_MULT` 2 on beat 3), `ONE_BUSY_FRAC` 0.5, `HOLD_SLACK_S` 0.15,
`OVERHOLD_SLACK_S` 0.25, the kept `RATE_TOLERANCE` 0.75, `TAP_TIME_FUTURE_S` / `PAST_S`, `BEAT`, `BURST_LEN`,
`RATE["Punch.Huss"]` 8. Functions both sides call: `Punch.T(level)`, `Punch.zone(power, rebirths, speed, zoneMult?,
fightFloorMs?)` -> `{ T, w3, w2, barEnd, centre }` in seconds, `Punch.judge(h, zone)` -> grade, how,
`Punch.minHold(grade, zone)`, `Punch.busyAfter(grade, speed)`. `Config/Fight.lua`: `W3_FLOOR_MS` 25,
`ONE_HUSS_HEART_FROM` "hard", `ZONE_MULT` (and `zoneMult` on each band), `oneHussCostsHeart(band)`; kept:
`STALL_SLACK_S` 0.5, hearts, health. `Config/AutoPunch.lua`: `RELEASE` "two", `PERFECT_RELEASE` "three",
`CYCLE_TOLERANCE` 0.75, `TARGET_POWER_PER_S { two 2.41, three 4.82 }`. Retired by M3-03 once its code stops reading
them (M3-07 checks nothing else does): `RING` (-> `HOLD_T`), `BAG_WINDOWS`, `RING_GRACE_S`, `UNTIMED_*`, `MISS_RESTART`,
`GRADE_VALUE`, the bands' `goodMs`/`perfectMs`, `UNTIMED_HEART_FROM`, `untimedCostsHeart`, `AutoPunch.GRADE` /
`PERFECT_GRADE`. Checked by script: the skeleton's `Config.Punch.zone` reproduces the numbers' tables (verification).

## E. Fights (numbers section 5; Q5's default, PROVISIONAL)
- Zone in a fight: `Punch.zone(power, rebirths, speed, band.zoneMult, Fight.W3_FLOOR_MS)`, band read at fight start
  (as M2). Power for the zone is the player's Power at the press.
- **The rhythm:** a **slot** opens at fight start and at the end of each busy time. A slot with no accepted `down` by
  `slot open + barEnd + STALL_SLACK_S` (server; the client draws its Miss at `+ barEnd`) is a **Miss**: one heart
  (`why 'stall'`), the boss's attack, busy `BURST_LEN`, then the next slot. A held press is never a Miss.
- **One-huss release** (any `how`) from `ONE_HUSS_HEART_FROM` ("hard") up: one heart after the punch lands (`why
  'one'`); Easy and Fair: none. Q1 restated.
- Win on the beat that empties the bar (B22, as M2). Damage: `Power x HUSS_VALUE x (BIG_MULT on beat 3)`.

## F. Server state and rate rules (`Systems/Punch`, M3-03)
Per player: `idle` -> (`down` accepted) `holding` {seq, startAt (may be in the future: queued behind busy), zone,
context, fightId, auto, pressAt (receipt), claimedStart} -> (`up` accepted or expiry) `busy` {burst queue, busyUntil}
-> `idle`. A `down` is legal in `idle` and `busy`, never in `holding`.
1. **down**: refused `holding` with a hold open; `seq` <= the last down's = `seq`; `place` (not on the own bag pad / no
   fight for `fight`, or a fight running for `bag`); `state` (no character, carrying, knocked down, dead). Net caps the
   rest (8/s).
2. **up**: only for the open hold's seq (else dropped, `noHold`). Up before `startAt` = both edges inside the busy
   time: hold closed, Result `accepted=false reason='busy'`, no punch. Judged `h` = `at - max(downAt, busyUntil)`
   (client-stamped, bounded) unless it differs from the receipt hold `receipt - max(pressAt, busyUntil)` by more than
   `HOLD_SLACK_S`, then the receipt hold (`stats.holdMismatch += 1`, never a refusal). Place re-checked: off the pad
   or the fight gone = `cancelled`.
3. **Gap**: an up is accepted only if its receipt is at least `RATE_TOLERANCE x (busyAfter(previous grade) +
   minHold(this grade, zone))` after the previous accepted release's receipt; else `rate` (no punch; the hold closes).
4. **Expiry**: no up by `startAt + barEnd + OVERHOLD_SLACK_S` (Heartbeat): resolved as grade one, how `over`, accepted.
5. **Cancel** with no punch (Result `cancelled`): fight start (a bag hold), fight end (a fight hold or a queued one),
   death, carry start, knockdown, PlayerRemoving (state dropped).
6. Beats go on the one Heartbeat queue (never `task.delay`), as M2. `Punch.stats` gains `holdMismatch`, `noHold`,
   `expired`, `cancelled`, `byGrade`; `Punch.log` entries gain `grade`, `how`, `offMs`.
7. **Cheat ceiling** (numbers 6.6): a forged three every `0.75 x (T - w3 + 0.61)` is about 1.33x flawless play; a client
   can claim perfects, only the rate is bounded. M3-06 confirms.
8. Funnel: `FirstBagPunch` on the first accepted bag release (any grade), `FirstPerfectLanded` on the first three.

## G. Auto Punch and Perfect Auto Punch (numbers section 6; Q6's default, PROVISIONAL)
- B23 stands: the owner's client runs the auto bar (`Controllers/AutoHold`, M3-04) through the real Hold path: a `down`
  with `auto=true` the moment each busy ends on the own bag pad, an `up` at `centre`.
- Server (`AutoPunch.refuse`, at the down): bag only (`place`), the pass and toggle (`pass`; three needs Perfect Auto
  Punch owned and on), one auto down per `CYCLE_TOLERANCE x CYCLE(speed)` since the last accepted auto down (`rate`).
  An auto hold's result is **exactly** `RELEASE` (two) or `PERFECT_RELEASE` (three), whatever the judged h.
- **Takeover**: a hand press while an auto hold is open takes it: the client sends no new down; at the hand's up it sends
  `takeover=true`; the server gives `max(judged, auto grade)` (with Perfect Auto, nothing is better). Never in fights.
- Power a second at Speed 1, Strength 1: 2.41 (two) and 4.82 (three), M2's measured values; Punch3 measures within 1%.

## H. Test hooks and seams (in `TestHooks.HOOKS` and `team/test-hooks.md`)
- `AutoRelease` (client, replaces `AutoTap`): `perfect` (h = centre), `near` (h = centre - (w3 + w2) / 2), `far`
  (h = centre - w2 - 0.05), `tap` (0.05 s), `over` (never releases: the server's expiry), `mash` (down and up every 0.1 s),
  `mix` (by `AutoMix` `perfect,near,far,tap`), `early` (a down 0.1 s into its own burst: kept, the bar starts at the busy
  end), `double` (two downs, no up: the second refused `holding`). With it set, standing in a boss ring with no fight
  presses Huss once a second (starts the fight). Honoured by M3-04.
- `SendLag` (client): `'pressMs,releaseMs'` delays sending each edge (jitter between the two; `at` stays the real time).
- `AutoPlayer` gains `near`, `far`, `tap` (`good` = `near`, `untimed` = `tap` until M3-07 renames the callers).
- `AutoTap` retiring: M3-04 keeps it mapped (`perfect`->perfect, `good`->near, `untimed`->tap, `miss`->no press,
  `mash`->mash) until M3-07 has moved every check, then M3-07 deletes it from both lists.
- **Server seams (no hook):** `Punch.huss(player, payload)` = the `Punch.Huss` handler after Net's limiter (forged
  downs and ups in Punch3 and Refusals), `Punch.state(player)`, `Punch.stats`, `Punch.log`; `Punch.report` stays until
  M3-07. Checks set `PassOwned` off first (lesson M2-10).

## I. The client (M3-04, M3-05): what each piece reads
- `Controllers/Hold` (replaces Ring): on the down edge of the Huss input (Input: key F / mouse down / R2 down / the
  button's touch down, and the release on **that touch's `TouchEnded`**, not the button's InputEnded: pattern
  `touch-holds-end-on-the-touch-and-claim-it.md`, craft) takes `t = os.clock()` and `at = GetServerTimeNow()`, sends the
  down, starts the bar at `max(now, local busy end)` from its own `Config.Punch.zone` (the player's Power and rebirths
  from `Profile.Changed`, the band's `zoneMult` from `Fight.State`), snaps the drawn zone to `Punch.Hold.zone` when it
  arrives. At `barEnd` it auto-releases (sends the up). The client never draws a wider band than the server judges.
- On the up it judges locally with `Config.Punch.judge` and starts `BurstClock` with that many beats at once
  (`BurstClock.start(grade, context, report, hussies)`), the same frame, as M1/M2. When `Punch.Result` disagrees:
  fewer hussies = `cutContact` and cancel the beats not yet fired; more = add the beats not yet due (never replay a
  fired one); refused = cancel (30 ms fade). Power on screen stays the server's `Profile.Changed`.
- PERFECT floats on the client's own three (no wait for the server; a server downgrade does not retract it, counted
  in the log). Two- and one-huss pops as numbers section 2 says. The bar API M3-05 provides and M3-04 calls:
  `view.holdStart(zone, startAt)`, `view.holdEnd(grade, how)`, `view.setSpent(on)` (the one-huss busy),
  `view.landed('three'|'two'|'one')`; `setRing` retires.
- Fight client: the boss's attack on `Fight.Heart`; the slot's Miss drawn at `slot open + barEnd`.
- `Watchers`: `Punch.Burst.hussies` beats of the burst for other players.

## J. Migration list (everything that touches the ring or `Punch.Report`)
**Code** (owner in A): `Systems/Punch.lua` (rewritten), `Fight.lua` (`applyBeat` by release grade, `miss` why, slot
rhythm, `untimedCostsHeart` -> `oneHussCostsHeart`, State fields), `AutoPunch.lua` (refuse at the down, auto cap),
`Bag.lua` (value by `HUSS_VALUE`); `Controllers/Ring.lua` -> `Hold.lua`, `AutoRing.lua` -> `AutoHold.lua`,
`BurstClock.lua` (hussies count, sender seam to `Punch.Huss`), `Input.lua` (up edges; the `AutoTap` reader moves to
TestClient), `Fight.lua` client (`Ring.setFight`, windows), `Audio.lua` (`Ring.current`/`onEvent`), `Watchers.lua`,
`TestClient.lua`, `Main.client.lua` (`Ring.init/tap/setSinglePunch/onBagPad`, `GRADE_VALUE`), `Ui/HussButton.lua`
(`setRing`, `landed('untimed')`), `Ui/BagPanel.lua` (`Ring.onBagPad`, via the shim), `Steal.lua` client (reads
`untimed`: the thief punch stays a press), the two skins' `Tokens.lua` (`untimed*` keys -> `one*`; M3-05).
**Checks** (M3-07, each changed one listed in `verification/m3-07-checks.md` with why): `Punch2` (retired into
`Punch3`), `Refusals`, `BurstValues`, `CoreLoop` (also under the stub skin), `NoDelay`, `Curves` (the Speed 10 row),
`FirstSession`, `Bag`, `SyncTest`, `ClientPunch.client`, `ClientA.client` (`AutoRing`), `FightCameraProbe.client`,
`HudViews` and `PerfectFloat` (M3-05), `CheckLib` (`AutoTap`, `Punch.report`, `Report`), `CheckProbe` (`Report`),
`GateData` (`untimed`), `studio/BuildClips.lua` (`Report`). Not affected: `GreyboxMeasure` (`Ring` is a part name),
Steal, Shield (no ring reads; re-run anyway, M2 gate rows S18, S24, S27).
**Deletions after M3-07 passes:** `Punch.Report` (Net), `Ids.REPORT_GRADES`, `Ids.GRADES`, `AutoTap` (both lists),
`Controllers/Ring.lua` shim, the retired Config keys in D.

## K. Evidence
`verification/m3-02-contract.md` (this skeleton: sync, smoke, the zone function against the numbers' tables). M3-03:
`m3-03-server.md` (Punch3), M3-04: `m3-04-client.md`, M3-05: `m3-05-bar.md`, M3-06: `audits/m3-06-release-review.md`,
M3-07: `m3-07-checks.md`. Every check: the place guard first, PASS/FAIL lines, hooks cleared, `PassOwned` off.
