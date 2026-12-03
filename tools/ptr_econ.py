"""PTR-ECON: the playtime ladder in the M5 tuned paper economy (game-designer, 2026-12-01; requirements/playtime-rewards.md 2.5).
Run: python tools/ptr_econ.py [seeds] [--scale X]
Leaves tools/m5_design_numbers.py untouched: imports its constants and fight model, and runs `p_run`, a copy of its
`e_run` (section 7, the M5 TUNED greedy non-payer) with five switches added:
  hours      played hours to simulate (the copy of e_run stops at 2 h; first rebirth needs longer)
  session    played seconds per UTC day (None = one continuous run, as e_run). Each new day: boosts left over expire
             (they run on the wall clock), the playtime clock resets, and the next daily card is claimed at once.
  daily7     the whole daily track (days 2-7, plus day 1 as e_run grants it). Day 7's Epic boss is left out (cash only).
  ladder     the 8 playtime gifts (Config.PlaytimeRewards.GIFTS as in the plan section 3), claimed the moment each unlocks,
             never before the first boss is placed (the model's stand-in for tutorialDone); cash x CASH_SCALE.
  offline    pads fill for min(away, 2 h) of income between days (Config.Base.PAD_CAP_S; timed boosts ignored).
Also added: the 2x Cash timed boost (income x2 online while it runs; e_run has none because day 5 never came in 2 h),
and the event 'Rebirth1' = bag Power reaches Config.Rebirth.REQUIRED[1] (the model never rebirths). Was 10M when written (PTR-ECON);
PACE-2 made it 1M (2026-12-01; not carried here then), M75-REBIRTH-2M made it 2M (2026-12-02): REBIRTH_1 follows the live value.
Self-check: with every switch off and 2 hours, p_run gives the same medians as m5_design_numbers.e_run (printed).
Nothing here ran in Studio; it is paper.
"""
import math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import m5_design_numbers as M  # noqa: E402

REBIRTH_1 = 2e6  # = Config.Rebirth.REQUIRED[1] (M75-REBIRTH-2M, 2026-12-02)
TIMED_CAP_S = 7200
PAD_CAP_S = 7200
DAILY = [(5, 100, None), (10, 250, None), (0, 0, ('P', 900)), (20, 750, None), (0, 0, ('C', 900)), (30, 2000, None),
         (30, 5000, None)]
# (unlock s, cash minutes, floor, boost) ; boost = ('P' | 'C', seconds)
LADDER = [(120, 1, 100, None), (300, 0, 0, ('P', 300)), (600, 2, 300, None), (900, 0, 0, ('C', 300)),
          (1200, 3, 750, None), (1800, 0, 0, ('P', 600)), (2700, 4, 2000, None), (3600, 5, 5000, ('C', 600))]
TUNE = dict(M.M5_BASE, name="M5 tuned", inc_table=M.M5_INCT)


def p_run(seed, p, hours=2.0, session=None, daily7=False, ladder=False, scale=1.0, offline=False, mix0=6.7, log=None):
    T = hours * 3600
    MARKS = sorted(set(M.MARKS) | {120, 600, 1200, 2700, 3600})
    rnd = random.Random(seed)
    POW = {(z, t): M.E_POWT[t] * 10 ** z for z in range(6) for t in range(6)}
    tab = p.get('inc_table') or [[v * p['inc_mult'][z] for v in M.E_INCT[z]] for z in range(6)]
    INC = {(z, t): tab[z][t] for z in range(6) for t in range(6)}
    POW[M.BAG_BOSS] = 10; INC[M.BAG_BOSS] = 0.5 * p['inc_mult'][0]
    t = 0.0; P = 0.0; cash = 0.0; earned = 0.0; bonus = 0.0
    lv = {'S': 1, 'V': 1, 'walk': 1, 'carry': 1, 'focus': 1, 'hearts': 1, 'mult': 1, 'cash': 1}
    spent = {k: 0.0 for k in list(lv) + ['boss']}
    bosses = []; beaten = set(); marks = {}; events = {}
    boost_until = [0.0]; cboost_until = [0.0]
    nroll, life = p['nroll'], p['life']
    stagger = p['stagger'] or life / nroll
    slots = {}; serial = [0]
    st = dict(day=0, day_start=0.0, ladder_next=0, daily_next=1, tut=False)
    gifts = []   # (t, gift index, value, floor bound?, cash received so far, income/s)

    def draw(z):
        r = rnd.random() * 100; acc = 0
        for c, pr in M.E_COMPOSITE[z]:
            acc += pr
            if r < acc:
                return c
        return M.E_COMPOSITE[z][-1][0]

    def slot(z, k, now):
        s = slots.setdefault(z, {}).get(k)
        if s is None:
            dies = life - (k - 1) * stagger
            serial[0] += 1
            s = dict(c=draw(z), id=serial[0], born=dies - life, dies=dies, gap=0.0)
            slots[z][k] = s
        while now >= s['dies']:
            born = s['dies'] + s['gap']
            serial[0] += 1
            s = dict(c=draw(z), id=serial[0], born=born, dies=born + life, gap=0.0)
            slots[z][k] = s
        return s if now >= s['born'] else None

    def inc(b): return INC[b['c']] * (1 + 0.25 * (b['L'] - 1)) * (1 + 0.05 * (lv['cash'] - 1))
    def rate(): return sum(inc(b) for b in bosses)          # = Rewards.incomePerSecond: no timed boosts
    def cmult(): return 2 if t < cboost_until[0] else 1
    def mix(): return mix0 + 0.04 * (lv['focus'] - 1)

    def gain_per_s():
        g = mix() / (M.E_HOLD_T[lv['V'] - 1] + M.BURST) * 1.35 ** (lv['S'] - 1) * (1 + 0.05 * (lv['mult'] - 1))
        return g * (2 if t < boost_until[0] else 1)

    def snap():
        return dict(rate=rate(), earned=earned, bonus=bonus, spent=dict(spent), P=P, lv=dict(lv), n=len(bosses),
                    top=max((b['c'][0] for b in bosses), default=-1), cash=cash)

    def grant(x):
        nonlocal cash, bonus
        cash += x; bonus += x

    def add_boost(kind, secs):
        u = boost_until if kind == 'P' else cboost_until
        u[0] = min(max(u[0], t) + secs, t + TIMED_CAP_S)

    def daily_card():
        d = st['daily_next']; st['daily_next'] = d + 1
        mins, fl, bo = DAILY[(d - 1) % 7]
        if mins:
            grant(max(rate() * 60 * mins, fl))
        if bo:
            add_boost(*bo)

    def tick_rewards():
        if ladder and st['tut']:
            played = min(t - st['day_start'], session) if session is not None else t
            while st['ladder_next'] < len(LADDER) and played >= LADDER[st['ladder_next']][0]:
                at, mins, fl, bo = LADDER[st['ladder_next']]
                if mins:
                    rule = rate() * 60 * mins * scale
                    v = max(rule, fl); grant(v)
                    if st['day'] == 0:
                        gifts.append((t, st['ladder_next'] + 1, v, fl > rule, earned + bonus - v, rate()))
                if bo:
                    add_boost(*bo)
                st['ladder_next'] += 1
        # day change (played-time sessions); after the ladder, so a gift unlocking on the session's last second is claimed
        if session is not None and t >= st['day_start'] + session:
            st['day'] += 1; st['day_start'] += session; st['ladder_next'] = 0
            boost_until[0] = min(boost_until[0], t); cboost_until[0] = min(cboost_until[0], t)
            if offline:
                for b in bosses:
                    b['pad'] += inc(b) * PAD_CAP_S
            if daily7 and st['tut']:
                daily_card()

    def advance(dt, bag):
        nonlocal t, P, earned
        while dt > 0:
            step = min(1.0, dt)
            for m in MARKS:
                if m not in marks and t >= m:
                    marks[m] = snap()
            t += step; dt -= step
            earned += rate() * step * cmult()
            for b in bosses:
                b['pad'] += inc(b) * step * cmult()
            if bag:
                P += gain_per_s() * step
            for z in range(6):
                if P >= POW[(z, 0)]:
                    events.setdefault(f'Power{z + 1}', t)
            if P >= REBIRTH_1:
                events.setdefault('Rebirth1', t)
            tick_rewards()

    def buy(k, c):
        nonlocal cash
        cash -= c; spent[k] += c

    def at_base():
        nonlocal cash
        for b in bosses:
            cash += b['pad']; b['pad'] = 0
        while True:
            opts = []
            if lv['S'] < 35:
                opts.append((M.E_SCOST[lv['S']] * 0.5, 'S', M.E_SCOST[lv['S']]))
            if lv['V'] < 12:
                opts.append((M.E_VCOST[lv['V']], 'V', M.E_VCOST[lv['V']]))
            for k, costs in M.E_UP.items():
                if lv[k] - 1 < len(costs):
                    opts.append((costs[lv[k] - 1], k, costs[lv[k] - 1]))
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
        s = M.E_HOLD_T[lv['V'] - 1] + (taps - 1) * (M.E_HOLD_T[lv['V'] - 1] + M.BURST) + 0.4
        return s * M.fight_ratio(r, lv['V']) if p['fight'] == "m5" else s

    def rmax(): return p['rmax'] + 0.2 * (lv['hearts'] - 1)
    def walk(): return 36 + 2.25 * (min(lv['walk'], 9) - 1) + 1.5 * max(0, lv['walk'] - 9)  # LVL-1: x1.5, then +1.5 from 10
    def carry(): return walk() * (0.75 + 0.05 * (lv['carry'] - 1))

    first = True; bagT = 0.0; tripT = 0.0; captures = 0
    while t < T:
        if P >= p['first_goal'] and bagT < tripT:
            advance(5, True); bagT += 5; at_base(); continue
        low = min(bosses, key=inc) if len(bosses) >= 10 else None
        best = None
        for z in range(6):
            cands = []
            anchors = [(z, 0)] + ([M.BAG_BOSS] if (p['bagboss'] and z == 0) else [])
            for a in anchors:
                cands.append((a, ('anchor', a, int(t // 10)), None))
            for k in range(1, nroll + 1):
                s = slot(z, k, t)
                if s is not None:
                    cands.append((s['c'], ('roll', z, k, s['id']), (z, k, s['id'])))
            for c, key, sref in cands:
                if key in beaten or P <= 0 or POW[c] / P > rmax():
                    continue
                d = 160 + p['step'] * z + rnd.uniform(*p['along'])
                fs = fight_s(POW[c] / P)
                trip = d / walk() + fs + d / carry() + 4
                gain = INC[c] - (INC[low['c']] if low else 0)
                if gain <= 0:
                    continue
                score = gain / trip
                if best is None or score > best[0]:
                    best = (score, c, key, trip, sref, d / walk() + fs)
        if best is None:
            advance(5, True); bagT += 5; at_base(); continue
        _, c, key, trip, sref, to_win = best
        if sref and p['capture']:
            z, k, sid = sref
            s = slot(z, k, t + to_win)
            if s is not None and s['id'] == sid:
                s['dies'] = t + to_win; s['gap'] = p['respawn']; captures += 1
        else:
            beaten.add(key)
        advance(trip, False); tripT += trip
        if low:
            cash += 20 * inc(low); bosses.remove(low)
        bosses.append({'c': c, 'L': 1, 'pad': 0})
        if first:
            events['FirstBossPlaced'] = t; first = False
            if p['early']:
                grant(25)
                grant(100); boost_until[0] = max(boost_until[0], t) + 600 + 35
                grant(max(rate() * 300, 100)); st['daily_next'] = 2      # daily day 1, as e_run
                if p['group']:
                    grant(max(rate() * 900, 1000)); boost_until[0] += 1800
                if p['invitee']:
                    grant(500); boost_until[0] += 900
            st['tut'] = True
            tick_rewards()
        for zz in range(1, 6):
            if c[0] >= zz:
                events.setdefault(f'Zone{zz + 1}BossPlaced', t)
        at_base()
    for m in MARKS:
        if m not in marks:
            marks[m] = snap()
    return marks, events, captures, gifts


def med(xs):
    xs = sorted(xs); return xs[len(xs) // 2]


EVS = ['FirstBossPlaced'] + [f'Zone{z}BossPlaced' for z in range(2, 7)] + ['Rebirth1']


def summary(seeds, **kw):
    res = [p_run(s, TUNE, **kw) for s in range(seeds)]
    out = {'ev': {e: med([r[1].get(e, 9e9) for r in res]) for e in EVS}, 'marks': {}, 'gifts': {}}
    for m in res[0][0]:
        out['marks'][m] = {k: med([r[0][m][k] for r in res]) for k in ('rate', 'earned', 'bonus', 'cash', 'P')}
        out['marks'][m]['got'] = med([r[0][m]['earned'] + r[0][m]['bonus'] for r in res])
    for g in range(1, 9):
        rows = [x for r in res for x in r[3] if x[1] == g]
        if rows:
            out['gifts'][g] = dict(t=med([x[0] for x in rows]), v=med([x[2] for x in rows]),
                                   floor=sum(x[3] for x in rows) / len(rows), so_far=med([x[4] for x in rows]),
                                   rate=med([x[5] for x in rows]),
                                   ratio=med([x[2] / max(x[4], 1) for x in rows]))
    return out


def hm(s):
    if s >= 9e9:
        return "not reached"
    return f"{int(s // 3600)}:{int(s % 3600 // 60):02d}:{int(s % 60):02d}"


def main():
    args = [a for a in sys.argv[1:]]
    scale = 1.0
    if '--scale' in args:
        i = args.index('--scale'); scale = float(args[i + 1]); del args[i:i + 2]
    seeds = int(args[0]) if args else 30

    # self-check against m5_design_numbers.e_run (every switch off, 2 hours)
    ref = M.e_summary(TUNE, seeds)
    mine = summary(seeds)
    print(f"== self-check, {seeds} seeds: e_run (m5_design_numbers) vs p_run, switches off")
    print("   income/s at 5/15/30/60/120: e_run " + ", ".join(M.fmt(ref['marks'][m]['rate']) for m in M.MARKS)
          + " | p_run " + ", ".join(M.fmt(mine['marks'][m]['rate']) for m in M.MARKS))
    print("   zone 6 placed: e_run " + M.mm(ref['ev']['Zone6BossPlaced']) + " | p_run " + M.mm(mine['ev']['Zone6BossPlaced']))

    players = [("continuous", dict(session=None)), ("1 h a day", dict(session=3600)), ("20 min a day", dict(session=1200))]
    for off in (False, True):
        print(f"\n== played time (h:mm:ss) to each event; daily track days 1-7 on both sides; offline earnings "
              f"{'ON (2 h of pad income a day)' if off else 'OFF (as the M5 model)'}; CASH_SCALE {scale}")
        print("   " + "event".ljust(18) + "".join(f"{n} before".rjust(20) + "after".rjust(12) + "change".rjust(9)
                                                  for n, _ in players))
        res = {}
        for n, kw in players:
            res[n] = (summary(seeds, hours=4, daily7=True, offline=off, **kw),
                      summary(seeds, hours=4, daily7=True, offline=off, ladder=True, scale=scale, **kw))
        for e in EVS:
            line = "   " + e.ljust(18)
            for n, _ in players:
                b, a = res[n][0]['ev'][e], res[n][1]['ev'][e]
                ch = f"{(a - b) / b * 100:+.0f}%" if b < 9e9 and a < 9e9 and b > 0 else ""
                line += hm(b).rjust(20) + hm(a).rjust(12) + ch.rjust(9)
            print(line)
        if not off:
            r1 = res["1 h a day"]
            print("-- first session of the 1 h player: cash received (income + rewards), income/s, cash on hand")
            for m in (1800, 3600):
                b, a = r1[0]['marks'][m], r1[1]['marks'][m]
                print(f"   min {m // 60}: received {M.fmt(b['got'])} -> {M.fmt(a['got'])} ({(a['got'] / b['got'] - 1) * 100:+.0f}%),"
                      f" income {M.fmt(b['rate'])}/s -> {M.fmt(a['rate'])}/s, Power {M.fmt(b['P'])} -> {M.fmt(a['P'])},"
                      f" on hand {M.fmt(b['cash'])} -> {M.fmt(a['cash'])}")
            print("-- cash gifts on day 1 (1 h player; medians): when, value, share of seeds where the floor decides,"
                  " cash received before it, gift / cash so far, income/s then")
            for g, d in r1[1]['gifts'].items():
                print(f"   gift {g} at {M.mm(d['t'])}: ${M.fmt(d['v'])}, floor decides in {d['floor'] * 100:.0f}% of seeds,"
                      f" received before ${M.fmt(d['so_far'])}, gift/so far {d['ratio'] * 100:.0f}%,"
                      f" income ${M.fmt(d['rate'])}/s (rule = ${M.fmt(d['rate'] * 60 * [0, 1, 0, 2, 0, 3, 0, 4, 5][g] * scale)})")
    print(f"\n== CASH_SCALE sensitivity: first rebirth (Rebirth1), offline OFF; the boosts are not scaled")
    for n, kw in players[1:]:
        b = summary(seeds, hours=4, daily7=True, **kw)['ev']['Rebirth1']
        row = f"   {n:13s} before {hm(b)}"
        for sc in (0.0, 0.5, 1.0, 1.5):
            a = summary(seeds, hours=4, daily7=True, ladder=True, scale=sc, **kw)['ev']['Rebirth1']
            row += f" | scale {sc}: {hm(a)} ({(a - b) / b * 100:+.0f}%)"
        print(row)
    return 0


if __name__ == '__main__':
    main()
