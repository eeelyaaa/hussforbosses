"""M3 feedback design model (game-designer, 2026-11-27; requirements/m3-feedback-design.md).

Paper arithmetic only, nothing here runs in the game. It checks:
  1. the F1 rarity mix: the composite spawn table per zone, and expected income per zone visit before / after;
  2. the F6/F7 cash upgrades: a 2-hour greedy player with the M3 numbers (walk 24, release-huss mix 6.7 a release,
     half the session at the bag), cumulative cash earned and spent at 10/30/60/120 min against the total cost of
     every upgrade, and the zone milestones before / after.

Run:  python tools/m3_feedback_model.py [seeds]      (default 30)
Same policy family as tools/econ_model.py (M2-26), extended; numbers come from Config and the requirement.
"""
import math, random, sys

# ---------------------------------------------------------------- the game's tables (Config, brief)
HOLD_T = [1.05, .98, .91, .84, .77, .70, .63, .56, .48, .41]
BURST = 0.61
SCOST = [0, 150, 400, 900, 1800, 3200, 5800, 10000, 19000, 34000, 61000, 110000, 200000, 360000, 640000, 1.2e6,
         2.1e6, 3.7e6, 6.7e6, 12e6, 22e6, 39e6, 71e6, 130e6, 230e6, 410e6, 740e6, 1.3e9, 2.4e9, 4.3e9]
VCOST = [0, 100, 400, 1600, 6500, 26000, 100000, 400000, 1.6e6, 6.5e6]
POWT = [25, 40, 65, 100, 150, 225]
INCT = [[1, 2, 4, 8, 20, 60], [8, 16, 32, 64, 160, 480], [60, 120, 240, 480, 1200, 3600],
        [450, 900, 1800, 3600, 9000, 27000], [3500, 7000, 14000, 28000, 70000, 210000],
        [28000, 56000, 112000, 224000, 560000, 1680000]]
POW = {(z, t): POWT[t] * 10 ** z for z in range(6) for t in range(6)}
INC = {(z, t): INCT[z][t] for z in range(6) for t in range(6)}
ODDS = [[50, 28, 14, 6, 1.7, .3], [46, 28, 15, 8, 2.5, .5], [42, 28, 16, 10, 3.3, .7], [38, 27, 18, 12, 4, 1],
        [34, 26, 20, 13, 5.5, 1.5], [30, 25, 21, 15, 7, 2]]

# ---------------------------------------------------------------- F1: the zone mix (requirement section 1)
LOWER = [20, 7, 2.5, 1, 0.5]          # % for a creature from 1, 2, 3, 4, 5 zones below the zone visited
HIGHER = [3, 0.5, 0.1, 0.02, 0.005]   # % for a creature from 1, 2, 3, 4, 5 zones above


def zone_mix(z):
    """% by home zone h for a roll in zone z (0-indexed). Own zone takes what is left."""
    row = [0.0] * 6
    for h in range(6):
        if h < z:
            row[h] = LOWER[z - h - 1]
        elif h > z:
            row[h] = HIGHER[h - z - 1]
    row[z] = 100 - sum(row)
    return row


def composite(z):
    """% for each creature (h, t) in a roll in zone z: zone_mix[h] x the visited zone's tier odds[t]."""
    m = zone_mix(z)
    return {(h, t): m[h] * ODDS[z][t] / 100 for h in range(6) for t in range(6)}


def composite_old(z):
    return {(h, t): (ODDS[z][t] if h == z else 0.0) for h in range(6) for t in range(6)}


# ---------------------------------------------------------------- F6/F7: the cash upgrades (requirement section 3)
def geo(base, growth, n):
    """Cost of buying level 2..n+1 (n purchases), rounded to two significant figures."""
    out = []
    for i in range(n):
        c = base * growth ** i
        p = 10 ** (int(math.log10(c)) - 1)
        out.append(round(c / p) * p)
    return out


# Effects per purchase (requirement section 3). Tuned so zones 2 to 4 land where today's numbers put them.
MULT_STEP = 0.05   # Strength Multiplier: x1.00 -> x2.00 over 20 purchases
CASH_STEP = 0.05   # Cash Boost: x1.00 -> x1.50 over 10 purchases
UP = {
    # id: (costs for levels 2..max, effect per level, note)
    'walk':   geo(300, 3.0, 8),      # +1.5 studs/s walk a level: 24 -> 36
    'carry':  geo(500, 4.0, 5),      # carry 75% -> 100% of run speed, +5 points a level
    'focus':  geo(2000, 2.8, 10),    # +3% perfect half-width a level: +30%
    'hearts': [50000, 4e6, 400e6],  # +1 heart a level: 3 -> 6
    'mult':   geo(4000, 2.6, 20),    # +MULT_STEP x Power gains a purchase
    'cash':   geo(10000, 5.0, 10),   # +CASH_STEP x boss income a purchase
    'vault':  [20000, 250000, 3e6, 40e6],  # +1 h pad cap a level: 2 h -> 6 h (offline; not modelled)
}


def walk(L): return 24 + 1.5 * (L - 1)
def carry(Lc, Lw=1): return walk(Lw) * (0.75 + 0.05 * (Lc - 1))


TRAIN_SHARE = 0.5  # the brief's assumption: half the session at the bag


def run(seed, new=True, T=7200, mix0=6.7, rmax0=1.0, log=False):
    rnd = random.Random(seed)
    t = 0.0; P = 0.0; cash = 0.0; earned = 0.0
    lv = {'S': 1, 'V': 1, 'walk': 1, 'carry': 1, 'focus': 1, 'hearts': 1, 'mult': 1, 'cash': 1, 'vault': 1}
    spent = {k: 0.0 for k in list(lv) + ['boss']}
    bosses = []
    rolls = {}; beaten = set(); marks = {}; events = {}
    nroll = 4 if new else 3
    life = 60.0 if new else 45.0

    def roll(z, k, now):
        idx = int((now + k * life / nroll) // life)
        key = (z, k, idx)
        if key not in rolls:
            tab = composite(z) if new else composite_old(z)
            r = rnd.random() * 100; acc = 0
            for c, p in tab.items():
                acc += p
                if r < acc:
                    break
            rolls[key] = c
        return idx, rolls[key]

    def inc(b):
        m = 1 + CASH_STEP * (lv['cash'] - 1) if new else 1
        return INC[b['c']] * (1 + 0.25 * (b['L'] - 1)) * m

    def rate(): return sum(inc(b) for b in bosses)

    def mix(): return mix0 + (0.04 * (lv['focus'] - 1) if new else 0)

    def pmult(): return 1 + MULT_STEP * (lv['mult'] - 1) if new else 1

    def gain_per_s(): return mix() / (HOLD_T[lv['V'] - 1] + BURST) * 1.35 ** (lv['S'] - 1) * pmult()

    def advance(dt, bag):
        nonlocal t, P, earned
        while dt > 0:
            step = min(1.0, dt)
            for m in (180, 600, 1800, 3600, 7200):
                if m not in marks and t >= m:
                    marks[m] = dict(rate=rate(), earned=earned, spent=dict(spent), P=P, lv=dict(lv), n=len(bosses))
            t += step; dt -= step
            r = rate() * step
            for b in bosses:
                b['pad'] += inc(b) * step
            earned += r
            if bag:
                P += gain_per_s() * step

    def buy(k, c):
        nonlocal cash
        cash -= c; spent[k] += c

    def at_base():
        nonlocal cash
        for b in bosses:
            cash += b['pad']; b['pad'] = 0
        while True:
            opts = []
            if lv['S'] < 30:
                opts.append((SCOST[lv['S']] * 0.5, 'S', SCOST[lv['S']]))  # Strength gates zones: weighted first
            if lv['V'] < 10:
                opts.append((VCOST[lv['V']], 'V', VCOST[lv['V']]))
            if new:
                for k, costs in UP.items():
                    if k == 'vault':
                        continue
                    L = lv[k]
                    if L - 1 < len(costs):
                        opts.append((costs[L - 1], k, costs[L - 1]))
            for b in bosses:
                if b['L'] < 20:
                    c = round(30 * INC[b['c']] * 1.3 ** (b['L'] - 1))
                    if c / (INC[b['c']] * 0.25) <= 600:
                        opts.append((c, b, c))
            opts = [o for o in opts if o[2] <= cash]
            if not opts:
                return
            _, k, c = min(opts, key=lambda o: o[0])
            if isinstance(k, dict):
                buy('boss', c); k['L'] += 1; events.setdefault('FirstBossUpgraded', t)
            else:
                buy(k, c); lv[k] += 1

    def fight_s(r):
        taps = math.ceil(10 * r / mix())
        return HOLD_T[lv['V'] - 1] + (taps - 1) * (HOLD_T[lv['V'] - 1] + BURST) + 0.4

    def rmax():
        return rmax0 + (0.2 * (lv['hearts'] - 1) if new else 0)

    first = True; bagT = 0.0; tripT = 0.0
    while t < T:
        if P >= 25 and bagT < tripT * TRAIN_SHARE / (1 - TRAIN_SHARE):
            advance(5, True); bagT += 5; at_base(); continue
        low = min(bosses, key=inc) if len(bosses) >= 10 else None
        best = None
        for z in range(6):
            for k in range(nroll + 1):
                if k == 0:
                    idx, c = ('anchor', int(t // 10)), (z, 0)
                else:
                    idx, c = roll(z, k, t)
                key = (z, k, idx)
                if key in beaten or P <= 0 or POW[c] / P > rmax():
                    continue
                # distance: hub 160 studs, then 120 a zone; roaming bosses stand 30..120 into the pad room (mean 75)
                d = 160 + 120 * z + (rnd.uniform(30, 120) if new else 40 + 20 * k)
                wk = walk(lv['walk']) if new else 24.0
                ck = carry(lv['carry'], lv['walk']) if new else 18.0
                trip = d / wk + fight_s(POW[c] / P) + d / ck + 4
                gain = INC[c] - (INC[low['c']] if low else 0)
                if gain <= 0:
                    continue
                score = gain / trip
                if best is None or score > best[0]:
                    best = (score, c, key, trip)
        if best is None:
            advance(5, True); bagT += 5; at_base(); continue
        _, c, key, trip = best
        advance(trip, False); tripT += trip
        beaten.add(key)
        if low:
            cash += 20 * inc(low); bosses.remove(low)
        bosses.append({'c': c, 'L': 1, 'pad': 0})
        if first:
            events['FirstBossPlaced'] = t; first = False
        for zz in range(1, 6):
            if c[0] >= zz:
                events.setdefault(f'Zone{zz + 1}BossPlaced', t)
        at_base()
    for m in (180, 600, 1800, 3600, 7200):
        if m not in marks:
            marks[m] = dict(rate=rate(), earned=earned, spent=dict(spent), P=P, lv=dict(lv), n=len(bosses))
    return marks, events


# ---------------------------------------------------------------- reports
def visit_ev(z, pmult_of_common, new, rmax=1.0, n_samples=20000, seed=1):
    """Expected income ($/s, level 1) of the best takeable boss seen on one visit to zone z,
    for a player whose Power is pmult x the zone's Common Power. Anchor always takeable at pmult >= 1."""
    rnd = random.Random(seed)
    tab = composite(z) if new else composite_old(z)
    items = list(tab.items())
    cum = []; acc = 0
    for c, p in items:
        acc += p; cum.append((acc, c))
    P = POW[(z, 0)] * pmult_of_common
    n = 4 if new else 3
    tot = 0.0
    for _ in range(n_samples):
        best = INC[(z, 0)] if pmult_of_common >= POW[(z, 0)] / P else 0
        for _ in range(n):
            r = rnd.random() * 100
            for a, c in cum:
                if r < a:
                    break
            if POW[c] / P <= rmax:
                best = max(best, INC[c])
        tot += best
    return tot / n_samples


def roll_ev(z, new):
    tab = composite(z) if new else composite_old(z)
    return sum(p / 100 * INC[c] for c, p in tab.items())


def fmt(x):
    for d, s in ((1e9, 'B'), (1e6, 'M'), (1e3, 'K')):
        if abs(x) >= d:
            return f"{x / d:.2f}{s}"
    return f"{x:.0f}"


if __name__ == '__main__':
    seeds = int(sys.argv[1]) if len(sys.argv) > 1 else 30
    print("== 1. zone mix (% by home zone, rows = zone visited)")
    for z in range(6):
        print(f"zone {z + 1}: " + "  ".join(f"{v:6.3f}" for v in zone_mix(z)))
    print("\n== composite % per creature, rows home zone h, cols tier (sum check)")
    for z in range(6):
        tab = composite(z)
        print(f"-- zone {z + 1} (total {sum(tab.values()):.4f})")
        for h in range(6):
            print(f"   h{h + 1}: " + "  ".join(f"{tab[(h, t)]:7.4f}" for t in range(6)))
    print("\n== roll EV ($/s at level 1) old vs new, and best-takeable per visit (P = 1x / 2x / 4x zone Common)")
    for z in range(6):
        o = [visit_ev(z, m, False) for m in (1, 2, 4)]
        n = [visit_ev(z, m, True) for m in (1, 2, 4)]
        print(f"zone {z + 1}: roll EV {roll_ev(z, False):9.1f} -> {roll_ev(z, True):9.1f} | visit "
              + " / ".join(f"{a:8.1f}->{b:8.1f}" for a, b in zip(o, n)))
    print("\n== upgrade costs")
    tot_new = 0
    for k, c in UP.items():
        print(f"{k:7s} {len(c):2d} levels, first {fmt(c[0])}, last {fmt(c[-1])}, total {fmt(sum(c))}")
        tot_new += sum(c)
    for k, c in UP.items():
        print(f"  {k}: " + ", ".join(fmt(x) for x in c))
    print(f"Strength total {fmt(sum(SCOST))}, Speed total {fmt(sum(VCOST))}; new tracks total {fmt(tot_new)}; "
          f"all {fmt(tot_new + sum(SCOST) + sum(VCOST))}")

    for label, new in (("M2/M3 today (no mix, no new upgrades)", False), ("with F1 mix + F6/F7 upgrades", True)):
        res = [run(s, new=new) for s in range(seeds)]
        print(f"\n== 2-hour greedy player, {label}, {seeds} seeds (medians)")
        for m in (600, 1800, 3600, 7200):
            med = lambda f: sorted(f(r[0][m]) for r in res)[len(res) // 2]
            line = (f"min {m // 60:3d}: income {fmt(med(lambda x: x['rate']))}/s  earned {fmt(med(lambda x: x['earned']))}"
                    f"  spent {fmt(med(lambda x: sum(x['spent'].values())))}  Power {fmt(med(lambda x: x['P']))}"
                    f"  S{med(lambda x: x['lv']['S'])} V{med(lambda x: x['lv']['V'])}")
            if new:
                line += "  " + " ".join(f"{k}{med(lambda x, k=k: x['lv'][k])}" for k in ('walk', 'carry', 'focus', 'hearts', 'mult', 'cash'))
                sp = {k: med(lambda x, k=k: x['spent'][k]) for k in res[0][0][m]['spent']}
                line += "\n           spent by track: " + ", ".join(f"{k} {fmt(v)}" for k, v in sp.items() if v)
            print(line)
        for e in ('FirstBossPlaced', 'Zone2BossPlaced', 'Zone3BossPlaced', 'Zone4BossPlaced', 'Zone5BossPlaced', 'Zone6BossPlaced'):
            v = sorted(r[1].get(e, 9e9) for r in res)
            mm = v[len(v) // 2]
            print(f"  {e}: median {'%.1f min' % (mm / 60) if mm < 9e9 else 'not by 2 h'}  range "
                  f"{v[0] / 60:.1f}-{(v[-1] / 60 if v[-1] < 9e9 else float('inf')):.1f}")
