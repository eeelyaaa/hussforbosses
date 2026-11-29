# M5 fight rules 2: the fight clock, and counters judged on measured ping (game-designer, 2026-11-29)

Answers `audits/m5-exploit-review.md` SF2 and SF1. Changes `m5-design.md` section 1 only where it says so here. Paper only:
numbers from `tools/m5_fight_rules_2.py` (run below). Nothing ran in Studio.

**The manager's words this must keep** (`decisions.md:656`, notes after M2): "press the button to huss once for +1 power
... press and hold and time the let go with a bar to get a perfect release and huss three times combo. if you barely
miss you huss twice ... the more power you have the harder it is to hit that perfect. rebirths make it a little easier."
And P3 (`decisions.md:1036`): "when fighting a creature, it doesn't seem to fight back if you punch it. Idk maybe we
change the mechanic a bit?" Both still hold under this rule. Nothing they said changes, so there is no manager question.

## What gates a fight today (read from code at the working tree)
`Fight.canStartRoamer` refuses only bad id, dead, carrying, running, knocked, beaten, a Titan past its end, out of
range (`ring`), and the loss cooldown (`Zones.isOpen`). **There is no Power or ratio gate.** Zone gates are open walls
(`Zones.lua` only logs crossings). The band (`Config.Fight.band(r)`, r = boss Power / player Power) sets only wind-up
length and zone width. "Near impossible" is any r > 3: wind-up 0.60 s, zones x0.40. Hearts go only to strikes. A tap in
the red counters. **So the hole is real in every band**, and it matters most where r > 3. At r 0.5-2 a tapper wins anyway,
just slower (that is fine: it's the manager's "huss once"). At r 4-100 a tapper wins with no hearts lost, given 44 s to
18 min (table). A zone-1 player at Power 25 can beat zone-2 bosses (r 10+).

## The rule set (one change, plus the SF1 fix)
1. **Counter: unchanged.** A tap or a let-go while the boss is red counters (x1.5). The tutorial and the
   "Tap or let go NOW!" lines stay.
2. **Strikes: unchanged.** A strike that lands costs one heart in every band. Taps still never cost a heart.
3. **New: every fight has a 30 s clock.** At 0 the boss wins: a loss with reason `time` (same knockdown, knockback and
   5 s cooldown as any loss; the boss is back to full health next time). The tutorial's fights (T5/T6) have no clock.
   This is what brings back the Power gate: skill sets how far up you can reach, but nobody beats r 10.
4. **SF1: judge the counter on receipt time when the claimed lag is more than the measured lag allows** (below).

`Config.Fight.TIME` (new): `LIMIT_S = 30` (= `Config.Zones.ROAM.FIGHT_EXTEND_MAX_S`, so a fight started before its roamer's
end never outlives `hardEnd`), `WARN_S = 10` (the clock turns yellow and the line shows), `URGENT_S = 5` (red, pulsing,
tick each second), `TUTORIAL = false` (no clock while `Tutorial.fightFloor` answers). The same in every band. A band
table didn't help: the hole is r > 3 and the clock already closes it there.
Edge rule: a release **received** before `endsAt` plays out, and if its beats empty the health it is a win (a burst is
at most 0.61 s). No slot opens and no release is accepted after `endsAt`. A strike resolving after `endsAt` is dropped
(the time loss comes first).

**What the player sees** (gui-designer, audio-specialist): a clock bar under the boss health bar on the fight overlay.
Lines (one each, at most once a fight): at 10 s left on a profile's first clocked fight, "Hurry! Beat it before time
runs out!". On a time loss, "Time's up! Get more Power and try again." No tutorial step changes: the tutorial fight has
no clock.

## Fight length and hearts lost (Power 25, Speed 1, rebirths 0; `python tools/m5_fight_rules_2.py 1000`)
tap = taps every slot, every attack countered; hold60 = goes for a perfect every time, lands 60 %, on attacks 0.60
countered / 0.25 early (one grade lower, countered) / 0.15 hit; perfect = the design's skilled player. Seconds are medians.

| r (band) | tap: s, hearts | hold60: s, hearts, win % in 30 s | perfect: s, hearts |
|---|---|---|---|
| 0.5 (easy) | 5.6, 0 | 2.2, 0.17, 100 | 2.2, 0 |
| 1 (fair) | 11.1, 0 | 2.2, 0.20, 100 | 2.2, 0 |
| 2 (veryHard) | 21.9, 0 | 11.0, 0.43, 99.6 | 7.6, 0 |
| 4 (impossible) | **time loss at 30 s** (44 s with no clock), 0 | 21.2, 0.84, 95 | 17.9, 0 |
| no clock, tap: r 10 / 30 / 100 | 109 s / 325 s / 18 min, 0 hearts (the hole) | | |

Highest r won in 30 s: tap 2.7, hold60 6.2, perfect 7.7. At Speed 5: 3.0, 7.2, 9.1, and the r 4 times are 39 s
(no clock), 16.3 s and 12.8 s. The design's middling r 4 fight (23.6 s, 1.6) still wins. Timing now roughly triples
your reach, and Speed upgrades push it further, as the manager's rules ask.

## SF1 (one paragraph)
**Accept, adjusted.** In `Fight.attackRelease`, when `rx - tr > allow` judge on `rx`, with
`allow = clamp(ping + PING_ADD_S, FLOOR_S, RESOLVE_S - LATE_GRACE_S)`: `PING_ADD_S` 0.10, `FLOOR_S` 0.20, cap 0.35.
`ping` = the highest `player:GetNetworkPing()` sampled once a second over the last 5 s, so a ping that just rose doesn't
cut anyone. It's used as is: if it is round trip (the docs describe a send-and-back time), the allowance is only more
generous, and the cap still holds. A forger with 30 ms real latency now gets a late edge of strikeAt + 0.27, not
strikeAt + 0.42. An honest player at 300 ms each way (allow 0.35-0.40, capped 0.35) keeps every counter: the
`m5-w1-fixes.md` table (5/5 in every band at 15 fps, red line, SendLag 200/300) stays, as long as Roblox measures their
ping near the real lag. The fairness cost lands on a player whose release edge is much slower than their measured ping
(e.g. a 300 ms release on a 100 ms measured ping, allow 0.20). Only their last ~0.10 s of red is judged on arrival, and
a let-go right on the red line becomes a hit. Studio's SendLag hook is invisible to `GetNetworkPing`, so the check needs
a ping override.

## Scripter changes, file by file
- `Shared/Config/Fight.lua`: add `Fight.TIME` (above); in `ATTACK` add `LAG = { PING_ADD_S = 0.10, FLOOR_S = 0.20,
  PING_WINDOW_S = 5 }` (the cap is computed). Update the block comment: "taps never cost a heart; the clock bounds a fight".
- `Systems/Fight.lua`: in start, set `f.endsAt = startedAt + LIMIT_S` unless the tutorial is running (nil), and add
  `endsAt` to `statePayload`. Add `Fight.clockTick(player, now)`: at `now >= endsAt` with no burst in flight, call
  `finish(player, f, "loss", "time")`. Give `attackRelease` an `allow` argument and judge on `rx` when `rx - tr > allow`.
  Add `stats.ended.time`.
- `Systems/Punch.lua`: sample `GetNetworkPing` once a second per player in a fight (keep 5 s, clear on leave). Pass
  `allow` from `land`. In the Heartbeat call `Fight.clockTick`; open no slot, and refuse a down or up received
  after `endsAt` (`over`).
- `Systems/Tutorial.lua`: export `fightClockOff(player)` (true at T5/T6 while active), read once by Fight at start.
- `Systems/Analytics.lua`: `FightEnd` outcome gains `time`. `Shared/Net.lua`: `Fight.State.endsAt` (server time, may be
  nil), loss reason `time`.
- `Shared/TestHooks` and `test-hooks.md`: `HFB_FightTimeS` (override LIMIT_S, clamped 3..120) and `HFB_PingOverride`
  (seconds; Studio only).
- Client (not the scripter): `Controllers/Fight` and the overlay (gui-designer) show the clock and the two lines; the
  urgent tick (audio-specialist: reuse an existing tick key).

## Check rows
- Clock a: Power 25 vs boss 500 (r 20), scripted taps on every wind-up -> loss `time` at 30.0 +/- 0.1 s, 0 hearts lost,
  never a win; a new Start inside 5 s -> `closed`.
- Clock b: r 4, middling script (two on free slots, tap on attacks) -> win before 30 s. r 1 perfect -> win under 3 s.
- Clock c: the last release received at `endsAt - 0.05` whose beats empty the health -> `won`. A release received at
  `endsAt + 0.05` -> refused, loss `time`. A strike resolving after `endsAt` costs no heart.
- Clock d: the tutorial fight (T5/T6) has `endsAt` nil and runs past 40 s with `HFB_FightWindup` 5. `Fight.State` running
  has `endsAt` = start + 30.
- Clock e: a Titan fight times out the same way (confirm with the M4 events design that no Titan fight was meant to
  take more than 30 s).
- SF1 a: 0 ms, every edge stamped `rx - 0.35`, up received at `strikeAt + 0.30` -> `hit`.
- SF1 b: `SendLag 300,300` + `HFB_PingOverride 0.30`, red-line release at 15 fps -> `countered` 5/5 per band (re-run
  `Fairness/w1`, every row >= 4/5).
- SF1 c: no lag, honest stamps -> the existing FightBack rows are unchanged.

## Assumptions and what only playtest settles
The player models are mine (react 0.30 s, the 60 % split). Is 30 s too long for a 9-year-old to sit through a hopeless
fight? Does "Time's up!" read as "get stronger" and not as unfair? Watch `FightEnd` outcomes by band: the time-loss share
at r <= 2 should be near 0. No vault pattern applies (none covers fight clocks); this is a team call from the QA review
and the numbers above.
