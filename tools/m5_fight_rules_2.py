"""M5 fight rules 2 (game-designer, 2026-11-29; requirements/m5-fight-rules-2.md; audits/m5-exploit-review.md SF2).
Run: python tools/m5_fight_rules_2.py [runs]

Fight length, hearts lost and win rate for three players against the M5 fight-back rules (m5-design.md 1.2/1.3, as
built in Config/Fight) with and without the new fight clock (TIME_S). Player Power 25 (zone 1, the scale the design
used), rebirths 0. Damage in units of the player's Power; boss health 10 x r.
  tap      taps on every slot; on an attack slot taps when the red shows (react 0.30 s): every attack countered.
  hold60   holds for a perfect on every slot; lands it 60 % of the time (else a two), and on an attack slot
           0.60 counter at the aimed grade / 0.25 lets go early one grade lower (countered) / 0.15 too late = hit.
  perfect  the design's "skilled" player: three when it fits before the strike, else two, else a tap; never hit.
Constants come from tools/m5_design_numbers.py (the built values); change both together.
"""
import random, statistics, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from m5_design_numbers import (HOLD_T, BURST, ZONE_MULT, WINDUP, GAP, OPEN_LEAD, LEAD, COUNTER_MULT, VAL,
                               REACT_FIRST, REACT, MARGIN, band, zone, busy)

TIME_S = 30.0        # the new fight clock (Config.Fight.TIME.LIMIT_S)
HIT_BUSY = 0.45
RESOLVE = 0.45
HEARTS = 3
LOWER = {"three": "two", "two": "one", "one": "one"}


def run(r, skill, L=1, P=25, limit=None, rng=random):
    b = band(r)
    T, w3, w2 = zone(P, 0, L, ZONE_MULT[b])
    wu = WINDUP[b]
    hp = 10 * r; t = 0.0; i = 0; free_left = 0; hearts = HEARTS; lost = 0
    while hp > 1e-9 and i < 2000:
        i += 1
        open_ = t
        press = open_ + (REACT_FIRST if i == 1 else REACT)
        is_att = (i == 1) or free_left == 0
        if is_att:
            ws = open_ + (OPEN_LEAD if i == 1 else LEAD)
            strike = ws + wu
            avail = strike - MARGIN - press
            free_left = GAP[b]
            if skill == "tap":
                g, rt = "one", max(press, ws + REACT) + 0.05
                hit = False
            else:
                if T <= avail:
                    g, rt = "three", press + T
                elif T - w2 * 0.8 <= avail:
                    g, rt = "two", strike - MARGIN
                else:
                    g, rt = "one", max(press, ws + REACT) + 0.05
                hit = False
                if skill == "hold60":
                    u = rng.random()
                    if u < 0.15:
                        hit = True
                    elif u < 0.40:
                        g = LOWER[g]
            if hit:
                lost += 1; hearts -= 1
                end = strike + RESOLVE + HIT_BUSY
                if limit and end > limit:
                    return dict(s=limit, won=False, lost=lost, why="time")
                if hearts <= 0:
                    return dict(s=strike, won=False, lost=lost, why="hearts")
                t = end
                continue
            dmg = VAL[g] * COUNTER_MULT
        else:
            free_left -= 1
            if skill == "tap":
                g, rt = "one", press + 0.05
            elif skill == "hold60" and rng.random() >= 0.60:
                g, rt = "two", press + T - w2 * 0.5
            else:
                g, rt = "three", press + T
            dmg = VAL[g]
        if limit and rt > limit:
            return dict(s=limit, won=False, lost=lost, why="time")
        hp -= dmg
        t = rt + busy(g, L)
        if hp <= 1e-9:
            return dict(s=rt + 0.4, won=True, lost=lost, why="won")
    return dict(s=t, won=False, lost=lost, why="cap")


def summary(r, skill, L, limit, n):
    rs = [run(r, skill, L, limit=limit, rng=random.Random(k)) for k in range(n)]
    won = [x for x in rs if x["won"]]
    s = statistics.median(x["s"] for x in rs)
    return dict(win=len(won) / n, s=s, lost=statistics.mean(x["lost"] for x in rs),
                time=sum(x["why"] == "time" for x in rs) / n, hearts=sum(x["why"] == "hearts" for x in rs) / n)


def max_ratio(skill, L, limit, n=200, need=0.5):
    """Highest r (step 0.1) this player wins at least `need` of the time within the clock."""
    best = 0.0; r = 0.1
    while r <= 20:
        if summary(r, skill, L, limit, n if skill == "hold60" else 1)["win"] >= need:
            best = r
        r = round(r + 0.1, 1)
    return best


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
    for L in (1, 5):
        print(f"== Speed {L} (hold target T {HOLD_T[L - 1]} s), player Power 25, rebirths 0")
        print("   r    band        player   | no clock: median s, hearts lost | clock 30 s: win %, median s, hearts lost, lost to time / to hearts")
        for r in (0.5, 1, 2, 4):
            for sk in ("tap", "hold60", "perfect"):
                a = summary(r, sk, L, None, n if sk == "hold60" else 1)
                c = summary(r, sk, L, TIME_S, n if sk == "hold60" else 1)
                print(f"   {r:<4} {band(r):10s}  {sk:8s} | {a['s']:6.1f} s, {a['lost']:.2f}           | "
                      f"{c['win'] * 100:5.1f} %, {c['s']:5.1f} s, {c['lost']:.2f}, {c['time'] * 100:4.1f} % / {c['hearts'] * 100:4.1f} %")
        print("   the hole without a clock (tap, no hearts ever lost): " + ", ".join(
            f"r {r}: {summary(r, 'tap', L, None, 1)['s']:.0f} s" for r in (10, 30, 100)))
        print("   highest r won (>= 50 %) inside 30 s: " + ", ".join(
            f"{sk} {max_ratio(sk, L, TIME_S)}" for sk in ("tap", "hold60", "perfect")))
        print()


if __name__ == "__main__":
    main()
