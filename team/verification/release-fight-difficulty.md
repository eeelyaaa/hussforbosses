# Release fix: fights far above your Power are hard (scripter-fighthard, opus, 2026-11-30)

The manager, on release-playthrough Finding 1 (Power 30 beat zone 2's Power-250 boss in 15 s, 0 hearts lost): **"should definitely be harder..."**
Kept: zones are not locked ("ok don't block, keep going"; "just keep it where fights are hard"). Repo: the game repo only. Nothing committed,
saved or published. TEAM CALL REL-FIGHT-1 in `decisions.md`.

## Why perfect timing won
- Boss health is `10 x boss Power`; a release's damage is `player Power x 8` (three huss, 2 + 2 + 2x2) and `x 1.5` on a counter. Both are linear
  in Power, so the number of releases to win is about `r / 1.2` (r = boss Power / your Power), and nothing else grows with r.
- What r did change (narrower zones, shorter wind-ups) only hurts a player who mistimes. A perfect release lands in every wind-up (at Speed 1 the
  hold target T = 1.05 s always falls between wind-up start and strike + 0.10), so it counters every attack and **never loses a heart**.
- So the only bound on a perfect player was the 30 s clock: about 18 releases at Speed 1 (1.66 s each), i.e. any r up to about 16. 30 vs 250 is
  r 8.3: 9 releases, 15 s. The scripted run matched this to the second.
- A 60%-accuracy player (simulated) won 41% of the time at r 8.3 and 87% at r 3: under-powered fights were not hard for anyone.

## The change: one rule, two numbers in Config.Fight
`Config.Fight.OVERPOWER = { FROM_RATIO = 1.0, EXP = 2.5, TUTORIAL = false }` and `Config.Fight.overPowerMult(r)`:
every punch's damage x `1` while r <= 1, x `(1 / r) ^ 2.5` above it. Read once at fight start (`f.dmgMult`), applied in `Fight.applyBeat`
(the server's damage, the only one that counts) and in `Punch`'s `gains` for the same release (so `Punch.Result` and `Fight.Beat` agree).
- Before: damage = Power x grade value x BIG_MULT x boosts x counter. After: the same x dmgMult. Nothing else moved: health 10 x Power, hearts,
  bands, wind-ups, GAP, the 30 s clock, the tutorial floor.
- At or above the boss's Power (r <= 1) dmgMult is exactly 1: every such fight is bit-for-bit as before. The tutorial's fight (Tutorial.fightClockOff)
  is always x1 whatever the Power (TUTORIAL = false).
- No new remote, no new field on the wire. The client already shows the server's damage per beat and the health bar, and a loss on the clock
  shows the existing "Get more Power, then try again" line, which is now the true reason.
- Pets and passes that add damage (Boosts 'damage') still multiply, so a paid advantage still helps (the brief's fairness line).

## The curve (simulated from the real formulas; `fightsim.py` model, 4,000 fights per 60% cell)
Model: Speed 1 (T 1.05, cycle 1.66 s) and Speed 10 (T 0.41, cycle 1.02 s); the first slot an attack, then GAP free slots; a perfect player counters
every attack with a three; a 60% player gets each attack's counter with p 0.6 (else the strike: one heart and the slot's time, no damage) and each
release is three 60%, two 30%, one 10%; the 30 s clock.

| r (boss / you) | your Power vs boss | damage x | perfect, Speed 1 | perfect, Speed 10 | 60% player, Speed 1: win / lost on hearts / lost on clock (avg win time) | 60%, Speed 10: win |
|---|---|---|---|---|---|---|
| 0.50 | 200% | 1.000 | WIN 1.5 s, 0 hearts lost | WIN 0.8 s | 100% / 0% / 0% (2.8 s) | 100% |
| 0.83 | 120% | 1.000 | WIN 1.5 s | WIN 0.8 s | 99% / 1% / 0% (3.9 s) | 99% |
| 1.00 | 100% | 1.000 | WIN 1.5 s | WIN 0.8 s | 98% / 2% / 0% (3.9 s) | 98% |
| 1.10 | 91% | 0.788 | WIN 3.1 s | WIN 1.8 s | 96% / 4% / 0% (4.8 s) | 96% |
| 1.25 | 80% | 0.572 | WIN 4.8 s | WIN 2.9 s | 93% / 7% / 0% (7.2 s) | 92% |
| 1.50 | 67% | 0.363 | WIN 8.1 s | WIN 4.9 s | 78% / 22% / 0% (12.1 s) | 78% |
| 1.67 | 60% | 0.277 | WIN 11.4 s | WIN 6.9 s | 60% / 40% / 0% (16.3 s) | 60% |
| 2.00 | 50% | 0.177 | WIN 19.7 s | WIN 12.0 s | 19% / 74% / 7% (26.9 s) | 22% |
| 2.50 | 40% | 0.101 | LOSS (clock) 30 s | WIN 25.3 s | 0% / 77% / 23% | 0% |
| 3.00 | 33% | 0.064 | LOSS (clock) | LOSS (clock) | 0% / 77% / 23% | 0% |
| 4.00 | 25% | 0.031 | LOSS (clock) | LOSS (clock) | 0% | 0% |
| 8.33 (30 vs 250) | 12% | 0.005 | LOSS (clock) | LOSS (clock) | 0% | 0% |

Before (no falloff), the 60% player at Speed 1 won 93% at r 1.67, 91% at 2.5, 87% at 3, 78% at 4, 41% at 8.33; the perfect player won up to r ~16.
Exponents tried: 2.0 lets a perfect Speed-10 player win at r 3 (27 s), so "a third or less loses" fails; 3.0 makes 60-100% harsh (47% win at r 1.67,
0% at r 2). 2.5 meets all three asks: unchanged at r <= 1, tense from 60% to 100% (60% to 96% wins for a 60% player, hearts start to matter),
and lost even with perfect timing from 40% (Speed 1) / 33% (Speed 10) down.

Side effects named: a Titan (Power x 2 of its creature) fought at its creature's Power is r 2: damage x 0.18, a perfect win in ~20 s at Speed 1 (was
~3 s); harder, still winnable, within the event's own clock. The M7 ring boss spec (`max(40, 1.5 x Power)`, flagged off) would fight at r 1.5: damage
x 0.36, a perfect win in ~8 s; its owner should re-read its numbers.

## Checks in play mode
Studio MCP, `studio` lock `scripter-fighthard`. Synced (211 files; my edits were already in, pulled by the previous holder's sync; source
and compile of Config/Fight, Systems/Fight, Systems/Punch checked). Every play on the in-memory temp profile (`HFB_SaveOff`, `HFB_AgentGuard`) or
GateRun's stand-in store; 0 data store calls in the playthrough phases. End state: play stopped, TmpChecks and probes removed, Workspace
attributes `HussForBosses` only, lock released.

Playthrough, phase `zone2` (now split: `part = "a"` and `"b"`, because a lost fight runs the full 30 s clock):

| Row | Result | Detail |
|---|---|---|
| 8a, 8b, 8c | PASS (both parts) | zone 2 not blocked, the fight at 30 vs 250 starts |
| 8d | PASS | z1 anchor @30: win, 0 hearts, 2 s (r 0.83, damage x1) / z2 anchor @30: loss on the clock, 30 s |
| **8e** new | PASS | perfect player, Power 30 vs the Power-250 boss: **loss (time)**, 0 hearts lost, r 8.33, damage x0.005 (was: win in 15 s) |
| **8g** new | PASS | zone 1's anchor at Power 30 unchanged: win in 2 s, 0 hearts, damage x1 |
| **8f** new | PASS | at the boss's own Power (250): win in 2 s, 0 hearts, damage x1 |
| **8i** new | PASS | at 64% (160 vs 250): still a win, 8 s instead of 2 (damage x0.328); the sim says 8.1 s |
| 8h | PASS | Power 1: loss on the clock |
| 8zs, 8zc | PASS | 0 errors, 0 warnings, server and client |
Totals: part a **8 / 0**, part b **7 / 0**.

Existing fight checks (GateRun, stand-in profile):

| Check | Result | Note |
|---|---|---|
| FightBack/a | 16 / 0 | |
| FightBack/b | 14 / 0 | r 1: counter 37.5, tap 25 (unchanged numbers) |
| FightBack/c | 24 / 0 | |
| FightBack/c2 | 17 / 1, then **18 / 0** alone | the f3 CEILING row (a forged 0.14 s backdate) missed once by Studio frame timing; it judges the counter window, which this change does not touch (r 1, damage x1); passed on the re-run |
| FightBack/d | 18 / 0 | the log shows the falloff live: hard (r 1.25) counter 17.17 = 20 x 1.5 x 0.572; impossible (r 5) 0.134 |
| FightBack/e | 18 / 0 | brawler x1.5 at r 1 still 56.25 |
| CoreLoop/a | 20 / 0 | |
| CoreLoop/b | 36 / 0 | the fight at r 1.0: health 250, 200/150/100/50/0 beat by beat, as before |
| Tutorial/g, h, i, j | 5/0, 5/0, 6/0, 10/0 | h: the tutorial's fight at Power 1 vs the Frog keeps full damage (exempt); i: the floor at 10% still holds |
Fight checks total: **185 pass, 0 fail** on the final runs (one flaky row re-run, said above). Not run: FightClock, E2EG5, Fairness (their
rows are at r 20 / tap-only / counter counting, which only get harder or are unaffected; worth one run at the next gate).
Checks changed: `studio/checks/Playthrough.lua` (phase `zone2` takes `part`; rows 8e to 8i added; each fight row prints r and damage x).

## On-screen checks (for the main session, `computer`)
1. Walk into zone 2 at the tutorial's Power (about 30) and fight the first boss: the punches visibly barely dent the bar, the clock runs out, and the
   loss shows "Get more Power, then try again". Does it read as "too strong for me", not as a bug?
2. Fight a zone 1 boss at or above its Power: same as before (a couple of releases).
3. At about 65 to 80% of a boss's Power (for example Power 180 vs the Power-250 boss): tense but winnable with good timing; the damage numbers
   per beat are smaller than at full Power.
4. The tutorial's fight on a fresh profile: unchanged (the floor until one counter, then a quick win).
