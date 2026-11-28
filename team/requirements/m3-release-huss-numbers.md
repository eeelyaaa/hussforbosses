# M3-01: the release-huss numbers (tap, hold, the bar, zones, values, fights, auto, rates)
Game-designer, 2026-11-26. Numbers only, no code. **Everything here is on paper**: nothing has run. Every table is
recomputed by `tools/release_numbers.py` (new; `tools/econ_model.py` is unchanged because a hold cycle equals the M2 ring
cycle, see section 4). Replaces `m2-punch-numbers.md` sections 1 to 3 (ring, windows, untimed rule) and system 1's
timing in `pack/brief.md`. Kept from M2: the burst's beats (0, 0.213, 0.401 s, `BURST_LEN` 0.61), the Speed costs, the
fight bands' r ranges and colours, hearts, boss health, the fight camera. Read with `m3-release-huss.md` (the producer's
plan; it names this file `m3-release-huss-numbers.md`: this is that file).

The manager's words (`decisions.md`, notes after M2, item 3), built as written: "instead of you timing the click, you
should time the let go. so you can press the button to huss once for +1 power etc. or you can press and hold and time
the let go with a bar to get a perfect release and huss three times combo. if you barely miss you huss twice. depending
how close you get. the more power you have the harder it is to hit that perfect. rebirths make it a little easier."

## 1. Tap and hold
| Rule | Value | Why |
|---|---|---|
| **Tap** | press and release within **`TAP_MAX_S` = 0.18 s** of the hold's start | a phone tap is 60 to 150 ms; 0.18 s leaves room and is shorter than any near-miss zone's early edge (section 3 keeps 50 ms of one-huss band after it) |
| What a tap does | **one huss**: bag +1 x Strength value x rebirth x 2x Power pass (as P3); fight Power x 1 (as P3) | the manager's "+1 power etc." |
| **Hold** | the bar fills from the hold's start. Its fill is drawn from **`BAR_SHOW_S` = 0.10 s** on, so a tap never flashes a bar | |
| Hold start | `max(press time, end of the last huss's busy time)`. A press during a burst is kept: the bar starts the moment the burst ends | holding through the burst chains holds with no re-press delay; no lost presses |
| Press and release both inside a busy time | ignored (button squish only), as M1/M2's taps during a burst | |
| Where the bar runs | on the owner's bag pad and inside a fight. Elsewhere (a thief, the fight-start press in a boss ring) the Huss button acts on press as now, no bar | the bar is the punch's timing, not the button's |

## 2. The bar: shape, fill time, zones
**Shape: fills once, linearly, then auto-releases at its end.** Not a ping-pong: one direction reads at a glance on a
phone; a second pass would give two chances per hold (halving the real difficulty) and make "hold longer" ambiguous;
and a ping-pong's turn-around is where frame drops and touch lag hurt most.

For a hold, with `T` = the target time for the player's Speed level (section 4) and `w3`, `w2` the zone half-widths in ms
(section 3), let `h` = release time - hold start:
| Release at `h` | Result | On screen (gui-designer) |
|---|---|---|
| `h < TAP_MAX_S` | **tap**: one huss | the plain single pop (M2's untimed) |
| `TAP_MAX_S <= h < T - w2` | **one huss** (early) | the bar drops back, plain pop |
| `T - w2 <= h < T - w3` | **two hussies** (near, early) | the two-huss pop, no word |
| `abs(h - T) <= w3` | **three hussies, PERFECT** | PERFECT floats above the button (M2-08) |
| `T + w3 < h <= T + w2` | **two hussies** (near, late) | the two-huss pop |
| `T + w2 < h < BAR_END` | **one huss** (late) | plain pop |
| `h` reaches `BAR_END` | **auto-release: one huss** ("overheld"); the bar flashes at its top | plain pop; never a stuck hold |

- **`BAR_END = max(1.30 x T, T + w2 + 60 ms)`.** The perfect band therefore sits at 77% of the bar at every Speed (down
  to 72% at Speed 10 with a wide zone), so its place never moves when Speed is bought.
- The client draws exactly the judged zones (never a wider drawn band than the server judges). The server sends `T`,
  `w3`, `w2` and `BAR_END` with each hold start (or on any Power or rebirth change).
- Drawn size: the perfect band is `2 x w3 / BAR_END` of the bar: 11.7% at a new player's Speed 1, 5.1% at the floor at
  Speed 1, 12.6% at the floor at Speed 10. **The bar should be at least 180 design px long** (perfect band never under
  9 px) with a 2 px centre line always drawn. Its place (vertical beside the button, left of the thumb, so PERFECT keeps
  the space above) is the gui-designer's call.

## 3. Zone sizes: Power narrows them, rebirths widen them
```
d   = log10( max(Power, 25) / 25 )                     -- 0 at the first boss's Power, +1 per zone (x10 Power)
b3  = max( 35, 80 x 0.85^d )                           -- bag perfect half-width, ms
w3  = b3                                   (bag)
w3  = max( 25, b3 x BAND_MULT[band] )      (fight)
w3  = w3 x (1 + 0.05 x min(rebirths, 10))              -- "rebirths make it a little easier": +5% each, cap +50%
w2  = max( 2.5 x w3, w3 + 50 )                         -- near-miss (two hussies) half-width
fit: w2 <= T - TAP_MAX - 50 ms ;  w3 <= w2 - 25 ms     -- a one-huss early band always exists (matters only at Speed 9-10)
```
**Never zero; floors** (M1/M2 finding: a phone frame is 17 ms at 60 fps, 33 ms at 30 fps). The judged value is the
*difference* of two touch events, so a phone's constant touch latency and the network's constant latency cancel; what is
left is frame quantization (each end lands on a frame: an error of up to one frame, std about 14 ms at 30 fps) and
jitter. Bag perfect floor **35 ms either side = 70 ms, over 2 frames at 30 fps, 4 at 60**; fight floor 25 ms (50 ms, 1.5
frames at 30 fps: the top bands are meant to be near luck on the perfect, while their two-huss floor of 75 ms is 4.5
frames). The floors also take the rebirth bonus.

**Bag zones (perfect / two-huss half-widths, ms) at the brief's Power milestones**
| Power (milestone) | d | 0 rebirths | 1 | 3 | 5 | 10 (cap) |
|---|---|---|---|---|---|---|
| 0 to 25 (first boss) | 0 | **80 / 200** | 84 / 210 | 92 / 230 | 100 / 250 | 120 / 300 |
| 250 (zone 2) | 1 | **68 / 170** | 71 / 179 | 78 / 196 | 85 / 213 | 102 / 255 |
| 2,500 (zone 3) | 2 | **58 / 145** | 61 / 152 | 67 / 166 | 72 / 181 | 87 / 217 |
| 25,000 (zone 4) | 3 | **49 / 123** | 52 / 129 | 57 / 141 | 61 / 154 | 74 / 184 |
| 250,000 (zone 5) | 4 | **42 / 104** | 44 / 110 | 48 / 120 | 52 / 131 | 63 / 157 |
| 2,500,000 (zone 6) | 5 | **36 / 89** | 37 / 93 | 41 / 102 | 44 / 111 | 53 / 133 |
| 10,000,000 (first rebirth) and up | 5.6+ | **35 / 88** (floor) | 37 / 92 | 40 / 101 | 44 / 109 | 53 / 131 |

The narrowing runs across the whole first run (80 to 35 ms, 2.3x) and reaches the floor at zone 6. After that only
rebirths move it. M2's bag was 55 / 130 at every Power, judged against a ring with latency in it.

## 4. Values, Speed, and Power a second
| Release | Punches (beats) | Bag (x Strength x rebirth x pass) | Fight damage | Busy after |
|---|---|---|---|---|
| one huss (tap, early, late, overheld) | 1 at 0 | **1** | Power x 1 | **`ONE_BUSY` = 0.5 x CYCLE** (0.83 s at Speed 1, 0.51 at Speed 10) |
| two hussies | 2 at 0, 0.213 | **2 + 2 = 4** | Power x 4 | `BURST_LEN` 0.61 s (the third beat's slot stays silent) |
| three hussies (PERFECT) | 3 at 0, 0.213, 0.401 | **2 + 2 + 4 = 8** (third is the big huss) | Power x 8 | 0.61 s |

Read on screen as "+1", "+2 +2", "+2 +2 +4": holding doubles each punch, the perfect adds the big third. The two- and
three-huss values are M2's Good and Perfect, so fight tap counts, Auto Punch and every Power milestone stay where M2
measured them (M2-26).

**How Speed acts: it shortens the hold target `T` (and with it `BAR_END` and `ONE_BUSY`). It never changes the burst or
the zone widths in ms.** `T` takes M2's ring values, so `CYCLE = T + 0.61` is unchanged and Speed costs stay. A faster
bar makes the same ms band bigger on screen, so higher Speed is not harder.

**Why a one-huss busy time (not a new cooldown):** M2 allowed one untimed tap per ring (one per 1.66 s at Speed 1,
measured 0.60 a second, `m2-26-curves.md`). With no ring on screen a 1.66 s wait would read as "a click did nothing", so
the one-huss busy is half a cycle, shown by the button's spent look (`HussButton.setSpent`, M2-08). It keeps the order
tap < near < perfect at every Speed: 1 : 2 : 4.

**Power a second, Strength 1, no multipliers** (tap floor = releases the instant the busy ends; tap real = +0.08 s per tap;
typical = the brief's 45/45/10; modelled new = section 4b)
| Speed | T | Cycle | One busy | Tap floor | Tap real | All near (two) | Typical 5.5 | Modelled new 6.7 | All perfect | BAR_END at the floor |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1.05 | 1.66 | 0.83 | 1.20 | 1.10 | 2.41 | 3.31 | 4.04 | 4.82 | 1.37 |
| 2 | 0.98 | 1.59 | 0.79 | 1.26 | 1.14 | 2.52 | 3.46 | 4.21 | 5.03 | 1.27 |
| 3 | 0.91 | 1.52 | 0.76 | 1.32 | 1.19 | 2.63 | 3.62 | 4.41 | 5.26 | 1.18 |
| 4 | 0.84 | 1.45 | 0.72 | 1.38 | 1.24 | 2.76 | 3.79 | 4.62 | 5.52 | 1.09 |
| 5 | 0.77 | 1.38 | 0.69 | 1.45 | 1.30 | 2.90 | 3.99 | 4.86 | 5.80 | 1.00 |
| 6 | 0.70 | 1.31 | 0.66 | 1.53 | 1.36 | 3.05 | 4.20 | 5.11 | 6.11 | 0.91 |
| 7 | 0.63 | 1.24 | 0.62 | 1.61 | 1.43 | 3.23 | 4.44 | 5.40 | 6.45 | 0.82 |
| 8 | 0.56 | 1.17 | 0.58 | 1.71 | 1.50 | 3.42 | 4.70 | 5.73 | 6.84 | 0.73 |
| 9 | 0.48 | 1.09 | 0.54 | 1.83 | 1.60 | 3.67 | 5.05 | 6.15 | 7.34 | 0.63 |
| 10 | 0.41 | 1.02 | 0.51 | 1.96 | 1.69 | 3.92 | 5.39 | 6.57 | 7.84 | 0.56 |

- Tapping is a quarter of perfect play and half of all-near play at every Speed; it is about 2x M2's mash (0.60 -> 1.20 at
  Speed 1), so a tap feels like it does something. Even the forged one-huss stream at the server's floor (section 6:
  0.75 x ONE_BUSY) is 1.6 a second at Speed 1, below all-near.
- A late near miss costs its lateness (the busy starts at the release; M2-07's finding): all-near released 140 ms late
  is 2.22 / 3.45. An early one gains it, but no early release beats a perfect: the best early near miss is 2.74 / 4.29.

**4b. Modelled mixes (assumption, not data):** release error normal with std 80 ms (new), 45 ms (practised), 30 ms
(skilled), plus 30 fps quantization.
| Player | Zones | Three / two / one | Per release | Speed 1 |
|---|---|---|---|---|
| New, Power 0 to 25 | 80 / 200 | 68% / 31% / 1% | 6.66 | 4.01 a second |
| Practised, Power 2,500 | 58 / 145 | 78% / 22% / 0% | 7.12 | 4.29 |
| Practised, Power 25,000 | 49 / 123 | 70% / 29% / 1% | 6.79 | 4.09 |
| Skilled, Power 2.5M | 36 / 89 | 72% / 27% / 1% | 6.85 | 4.13 |
| Skilled, Power 2.5M, 5 rebirths | 44 / 111 | 82% / 18% / 0% | 7.29 | 4.39 |
**Economy note:** if real players land this (6.7 to 7.1 a release against the brief's 5.5), bag Power comes 20 to 30%
faster than M2 measured, so Power milestones come earlier. M2-26 measured zone 3 4 to 5 minutes late (15 to 16 min
against 11), so this moves toward the brief, not past it. Only the playtest's logged offsets settle the real mix
(section 8). The tuning handles are `W3_MAX` (80) and `NARROW` (0.85).

## 5. Fights
**The rhythm and hearts (Q5's default, kept):** after each busy time a **slot** opens; the player must start a release in
it. A slot with no press by `busy end + BAR_END` (client; the server allows `Fight.STALL_SLACK_S` 0.5 s more) is a **Miss:
a heart and the boss's attack** (0.61 s, the burst's slot), then the next slot opens. A held press is never a Miss (it
auto-releases at `BAR_END`).

| In a fight | Damage | Heart |
|---|---|---|
| three hussies | Power x 8 | none |
| two hussies | Power x 4 | none |
| one huss (tap, early, late, overheld) | Power x 1 | **Easy, Fair: none. Hard and above: one, the boss's attack after the punch** (Q1's default, restated: "untimed" now means any one-huss release) |
| no press in the slot | 0 | one, every band |

**Bands mapped onto the bar:** `w3 = max(25, bag b3 x BAND_MULT)`, then rebirths, then `w2` as section 3. `BAND_MULT`
comes from M2's Good windows against Fair (`m2-punch-numbers.md` section 1):
| Band (r) | M2 Good / Perfect (ms) | `BAND_MULT` | Zones at Power 25 | at 2,500 | at 25,000 | at 2.5M |
|---|---|---|---|---|---|---|
| Easy (to 0.5) | 150 / 65 | 1.15 | 92 / 230 | 66 / 166 | 56 / 141 | 41 / 102 |
| Fair (0.5 to 1) | 130 / 55 | 1.00 | 80 / 200 | 58 / 145 | 49 / 123 | 36 / 89 |
| Hard (1 to 1.5) | 100 / 40 | 0.75 | 60 / 150 | 43 / 108 | 37 / 92 | 27 / 77 |
| Very hard (1.5 to 2) | 80 / 30 | 0.60 | 48 / 120 | 35 / 87 | 30 / 80 | 25 / 75 |
| Brutal (2 to 3) | 65 / 24 | 0.48 | 38 / 96 | 28 / 78 | 25 / 75 | 25 / 75 |
| Near impossible (over 3) | 55 / 20 | 0.40 | 32 / 82 | 25 / 75 | 25 / 75 | 25 / 75 |
At high Power the top bands meet the floor and stop differing in width; they stay harder by health (10 x r punches'
worth) and the heart rule. Modelled (practised, Power 25,000): Hard 57/38/5%, Near impossible 41/48/11%.

**Fight lengths at Speed 1** (releases, seconds from the fight start; the win lands on the last needed beat):
| r (band) | All two-huss | All PERFECT | All taps | M2 all Good |
|---|---|---|---|---|
| 0.5 (easy) | 2, 2.7 s | 1, 1.5 s | 5, 3.7 s, no heart | 2, 3.1 s |
| 1 (fair) | 3, 4.4 s | 2, 2.7 s | 10, 8.3 s, no heart | 3, 4.6 s |
| 1.5 (hard) | 4, 6.2 s | 2, 3.1 s | loses on tap 3 | 4, 6.4 s |
| 2 (very hard) | 5, 7.9 s | 3, 4.6 s | loses on tap 3 | 5, 8.1 s |
| 3 (brutal) | 8, 12.7 s | 4, 6.4 s | loses on tap 3 | 8, 13.1 s |
| 5 (impossible) | 13, 21.0 s | 7, 11.0 s | loses on tap 3 | 13, 21.4 s |
Release counts are M2's (two-huss ceil(2.5 r), perfect ceil(1.25 r), tap ceil(10 r)).

## 6. Auto Punch, the server's rules, the first session
**Auto Punch / Perfect Auto Punch (Q6's default, kept):** while on and the owner is on their bag pad, the bar runs by
itself and releases at `T` every cycle: **Auto Punch = two hussies (4), Perfect Auto Punch = three (8)**, one per CYCLE:
2.41 and 4.82 a second at Speed 1, Strength 1 (3.92 / 7.84 at Speed 10), exactly M2's values (the brief's 2.2 / 4.4 were
on the M1 ring; M2 already moved them). The pass descriptions ("every tap a Good" / "a Perfect") read as two and three
hussies. **Taking over:** pressing while Auto runs takes that cycle; the result is the better of the hand's and the auto's
(a hand release never makes it worse; with Perfect Auto nothing is better, so the hand is ignored). Never in fights.

**Server rules** (M3-02 names the remotes; M3-06 re-checks). The server stamps each press and release on receipt and
judges from its own state (Power, rebirths, band, Speed):
1. **Press**: only with no hold open (else `holding`), on the own bag pad or in a fight; at most 4 a second (limiter).
2. **Release**: only with an open hold; at most 4 a second. Hold = client release time - client hold start (server
   clock, `TAP_TIME_FUTURE_S` / `PAST_S` sanity as M2). If that differs from the receipt-time hold by more than
   **`HOLD_SLACK_S` = 0.15 s**, the server grades its own receipt-time hold and counts `holdMismatch` (never a refusal,
   so jitter costs a legit player nothing worse than the server's view).
3. **Gap**: a release is accepted only if its receipt is at least **0.75 x (busy of the previous release + the shortest
   hold its grade allows)** after the previous accepted receipt: three `T - w3`, two `T - w2`, one 0. Fastest legit
   (taps at Speed 10) is about 2 a second, so 4 a second never bites.
4. **Server auto-release:** a hold with no release by `BAR_END + 0.25 s` is resolved as one huss (a lost finger, a
   dropped packet). A disconnect, death, leaving the pad, or a fight start cancels a hold with no punch.
5. **Auto:** only grade two (Auto) or three (Perfect Auto, owned and on), one per `0.75 x CYCLE`.
6. **Cheat ceiling:** a forged perfect every `0.75 x (T - w3 + 0.61)` is about **1.33x flawless play** (M2: 1.5x). As
   before, a client can claim perfects; only the rate is bounded.

**First session** (the brief's table; the 12 funnel events unchanged: `FirstBagPunch` = the first accepted bag release
of any grade, `FirstPerfectLanded` = the first three-huss)
| Step | Brief | On paper | How / what teaches it |
|---|---|---|---|
| First punch | 0:06 | 0:06 | most new players tap: one huss, +1. The empty bar with its yellow band sits by the button on the bag pad, and the Huss button pulses with a **press-and-hold glyph (an icon, no words)** until the first two- or three-huss release |
| First PERFECT | 0:10 | 0:08 to 0:11 | the first or second hold (modelled 68% three at 80 ms) |
| 25 Power | 0:16 | **0:13 to 0:15** (4 releases at the modelled mix, 5 at the brief's) | a pure tapper: 25 taps, about 0:28 |
| First fight started | 0:29 | about 0:27 | run unchanged |
| First boss beaten (frog, r about 1, Fair) | 0:35, "4 to 5 s" (Q2) | 2.7 to 4.4 s (two-huss 4.4, modelled 2 to 3 releases); taps 8.3 s with no heart | |
| First boss placed | 0:52 | about 0:46 to 0:50 | carry unchanged; everything after as M2 |

## 7. Config keys (M3-02 owns the final names)
`Punch.HOLD_T` (= M2's `RING` values), `TAP_MAX_S` 0.18, `BAR_SHOW_S` 0.10, `ONE_BUSY_FRAC` 0.5, `BAR_END_MULT` 1.30,
`BAR_LATE_MIN_MS` 60, `ZONE = { POWER_BASE 25, W3_MAX_MS 80, W3_FLOOR_MS 35, NARROW 0.85, W2_MULT 2.5, W2_GAP_MS 50,
EARLY_BAND_MIN_MS 50, NEST_MS 25, REBIRTH_EASE 0.05, REBIRTH_CAP 10 }`, `GRADE_VALUE = { three 2, two 2, one 1 }` with
`BIG_MULT` 2 on the third beat only, `HOLD_SLACK_S` 0.15, `OVERHOLD_SLACK_S` 0.25, `RATE_TOLERANCE` 0.75 (kept),
`RELEASE_BIAS_MS` 0 (section 8); `Fight.BANDS[*].zoneMult` (table above), `Fight.W3_FLOOR_MS` 25,
`Fight.ONE_HUSS_HEART_FROM` "hard" (was `UNTIMED_HEART_FROM`). Retired: `BAG_WINDOWS`, the bands' `goodMs`/`perfectMs`,
`RING_GRACE_S`, `UNTIMED_*`, `MISS_RESTART` (a fight Miss uses `BURST_LEN`).

## 8. What only the playtest settles (M4 review; the game logs `offMs = h - T` for every hold)
1. Is a hold of about 1 s at Speed 1 comfortable, or does it feel slow? (If slow: shorten `HOLD_T` with Speed costs kept.)
2. Do you discover holding without words (the glyph and the empty bar)?
3. Is a perfect "a little" harder as Power grows, or too easy early (modelled 68% for a new player)?
4. Does a tap every 0.8 s feel responsive, and does tapping feel worth less than holding?
5. On a phone, is the median `offMs` late? More than 20 ms late means the bar is drawn late; set `RELEASE_BIAS_MS` to
   that median (moves the judged centre), not wider zones.

## 9. For the manager's review (plain words)
A quick tap gives one huss, +1 Power, and you can tap again about every 0.8 seconds. Press and hold, and a bar fills
beside the Huss button for about a second (shorter as you buy Speed). Let go on the yellow band for the three-huss
combo and PERFECT; let go just beside it for two hussies; further off, or holding to the end, gives one. Two hussies
earn twice what tapping does and a perfect four times, so timing always pays. The yellow band starts wide (80 ms either
side) and shrinks as your Power grows, to 35 ms by the last zone, never smaller, so a phone can still hit it; each rebirth
widens it 5%, up to 50%. Fights work the same, with the band narrower against stronger bosses, and as before a plain
one-huss costs a heart against yellow and red bosses. Auto Punch now lets go for you at the two-huss point, Perfect Auto
Punch at the perfect, earning what they did before. All of this is on paper: the timing and the feel are for your
playtest.

## Suggestions from the vault (optional; the manager picks)
- `vault/patterns/timed-combo-badge-and-max-charge-callout.md` (**unverified**, one clip): the bar's look changing at the
  peak. Already covered by PERFECT; nothing extra proposed.
- `vault/patterns/touch-holds-end-on-the-touch-and-claim-it.md` (own-dev, promoted) is **craft, not a suggestion**: the
  hold must end on that finger's `TouchEnded`, not the button's `InputEnded` (a sliding thumb would release early).
  For M3-04 and M3-05.

## Not asked for (do not build)
A combo counter or streak; hint text; auto-timing aids; any new pass, product or upgrade; changes to the burst's beats;
an economy retune; code (M3-02 to M3-05).
