"""M5 design arithmetic (game-designer, 2026-11-28; requirements/m5-design.md).
Run: python tools/m5_design_numbers.py [seeds]

1. Zones (G7): walk and carry times across the new zones and from the hub to each zone's room.
2. Fights that fight back (P3): releases, seconds and attacks per fight by band, Speed level and rebirths,
   for a skilled player and a middling one, with the boss wind-ups and counters of m5-design.md section 1.
3. Daily rewards (G10), group and invite rewards (G11, G12): values against income at each stage of a run.
4. The M3 economy model re-run with the M5 zone lengths and boss counts (patched copy of tools/m3_feedback_model.py).
Every constant below is the requirement's; change both together.
"""
import math, os, sys

# ---------------------------------------------------------------- the release huss (Config.Punch, as built)
HOLD_T = [1.05, .98, .91, .84, .77, .70, .63, .56, .48, .41, .37, .34]  # 11, 12: LVL-1
BURST = 0.61
TAP_MAX = 0.18
Z = dict(POWER_BASE=25, W3_MAX_MS=80, W3_FLOOR_MS=35, NARROW=0.85, W2_MULT=2.5, W2_GAP_MS=50,
         EARLY_BAND_MIN_MS=50, NEST_MS=25, REBIRTH_EASE=0.05, REBIRTH_CAP=10)
FIGHT_W3_FLOOR = 25
ZONE_MULT = dict(easy=1.15, fair=1.00, hard=0.75, veryHard=0.60, brutal=0.48, impossible=0.40)
BANDS = [("easy", .5), ("fair", 1.0), ("hard", 1.5), ("veryHard", 2.0), ("brutal", 3.0), ("impossible", 1e9)]


def band(r):
    for b, m in BANDS:
        if r <= m:
            return b


def zone(power, rebirths, L, zmult):
    T = HOLD_T[L - 1]
    d = math.log10(max(power, Z['POWER_BASE']) / Z['POWER_BASE'])
    w3 = max(Z['W3_FLOOR_MS'], Z['W3_MAX_MS'] * Z['NARROW'] ** d)
    w3 = max(FIGHT_W3_FLOOR, w3 * zmult)
    w3 *= 1 + Z['REBIRTH_EASE'] * min(rebirths, Z['REBIRTH_CAP'])
    w2 = max(Z['W2_MULT'] * w3, w3 + Z['W2_GAP_MS'])
    w2 = min(w2, (T - TAP_MAX) * 1000 - Z['EARLY_BAND_MIN_MS'])
    w3 = min(w3, w2 - Z['NEST_MS'])
    return T, w3 / 1000, w2 / 1000


# ---------------------------------------------------------------- M5 fight-back numbers (section 1)
WINDUP = dict(easy=1.40, fair=1.20, hard=1.00, veryHard=0.85, brutal=0.70, impossible=0.60)
GAP = dict(easy=2, fair=1, hard=1, veryHard=1, brutal=1, impossible=1)  # free slots after each attack
OPEN_LEAD = 1.0      # the first slot's wind-up starts this long after the fight starts (camera settles)
LEAD = 0.35          # later attack slots: wind-up starts this long after the slot opens
WINDUP_REBIRTH = 0.02
COUNTER_MULT = 1.5
VAL = dict(one=1, two=4, three=8)   # damage in units of the player's Power (HUSS_VALUE x hussies, beat 3 x2)
REACT_FIRST, REACT = 0.8, 0.3       # when the player presses after a slot opens (first slot: after the camera)
MARGIN = 0.05                       # a skilled player lets go this long before the strike


def busy(grade, L):
    return 0.5 * (HOLD_T[L - 1] + BURST) if grade == "one" else BURST


def fight(r, P, L=1, rebirths=0, skill="skilled", tutorial=False):
    """Seconds, releases, attacks, counters to empty 10 x r x P of health. skill: 'skilled' (perfect when there is
    time, two otherwise, a tap if neither) or 'middle' (two on free slots, a tap on every attack)."""
    b = band(r)
    T, w3, w2 = zone(P, rebirths, L, ZONE_MULT[b])
    wu = (2.0 if tutorial else WINDUP[b]) * (1 + WINDUP_REBIRTH * min(rebirths, 10))
    hp = 10 * r
    t = 0.0; i = 0; rel = 0; att = 0; free_left = 0
    while hp > 1e-9 and i < 200:
        i += 1
        open_ = t
        press = open_ + (REACT_FIRST if i == 1 else REACT)
        is_att = (i == 1) or free_left == 0
        if is_att:
            att += 1
            ws = open_ + (OPEN_LEAD if i == 1 else LEAD)
            strike = ws + wu
            avail = strike - MARGIN - press
            if skill == "skilled" and T <= avail:
                g, rt = "three", press + T
            elif skill == "skilled" and T - w2 * 0.8 <= avail:
                g, rt = "two", strike - MARGIN
            else:
                g, rt = "one", press + 0.1
            dmg = VAL[g] * COUNTER_MULT
            free_left = GAP[b]
        else:
            g = "three" if skill == "skilled" else "two"
            rt = press + T
            dmg = VAL[g]
            free_left -= 1
        hp -= dmg; rel += 1
        t = rt + busy(g, L)
    return dict(band=b, s=t - (busy(g, L)) + 0.4, releases=rel, attacks=att, wu=wu, T=T)


def fight_today(r, P, L=1, rebirths=0, skill="skilled"):
    b = band(r)
    T, w3, w2 = zone(P, rebirths, L, ZONE_MULT[b])
    hp = 10 * r; t = 0.0; rel = 0
    g = "three" if skill == "skilled" else "two"
    while hp > 1e-9:
        rel += 1; hp -= VAL[g]
        t += (REACT_FIRST if rel == 1 else REACT) + T + BURST
    return dict(s=t - BURST + 0.4, releases=rel)


# ---------------------------------------------------------------- zones (section 2)
HUB_TO_GATE1 = (121, 158)          # base-layout distances, plots 1/8 and 3/6
OLD = dict(step=120, throat=30, width=76)
NEW = dict(step=200, throat=30, width=92)
SPEEDS = [("walk 24 (new player)", 24), ("walk 30 (Rocket Duck)", 30), ("walk 36 (walk track max)", 36), ("45 (track max + zoom pet)", 45)]
CARRY = [("carry 18 (new player)", 18), ("carry 27 (walk 36, carry L1)", 27), ("carry 36 (both tracks max)", 36), ("carry 45 (zoom pet)", 45)]


def room_mid(cfg):
    return cfg['throat'] + (cfg['step'] - cfg['throat']) / 2


def dist_to_room(z, cfg, hub):
    return hub + cfg['step'] * (z - 1) + room_mid(cfg)


# ---------------------------------------------------------------- daily, group, invite (sections 4, 5)
DAILY = [  # (day, kind, minutes of income, floor $)
    (1, "cash", 5, 100), (2, "cash", 10, 250), (3, "boost power x2 15 min", 0, 0), (4, "cash", 20, 750),
    (5, "boost cash x2 15 min", 0, 0), (6, "cash", 30, 2000), (7, "cash + Epic boss", 30, 5000),
]
STAGES = [("new (no boss)", 0), ("min 3", 12), ("min 10", 348), ("min 30", 24.3e3), ("min 60", 933e3), ("min 120", 26.8e6)]
GROUP = (15, 1000)          # minutes of income, floor
INVITER = (10, 1000)
INVITEE_CASH = 500
PACK_SMALL = (15, 2500)
EPIC_INCOME = [8, 64, 480, 3600, 28000, 224000]  # tier 4 by zone, level 1


def fmt(x):
    for d, s in ((1e9, 'B'), (1e6, 'M'), (1e3, 'K')):
        if abs(x) >= d:
            return f"{x / d:.2f}{s}"
    return f"{x:.0f}"


def main():
    seeds = int(sys.argv[1]) if len(sys.argv) > 1 else 20
    print("== 2. Zones: one zone end to end, and hub (mean of plots) to the middle of zone z's room")
    for name, cfg in (("today", OLD), ("M5", NEW)):
        print(f"-- {name}: zone {cfg['step']} long (throat {cfg['throat']}, room {cfg['step'] - cfg['throat']}), "
              f"room {cfg['width']} wide; lane end at Z {236 + 6 * cfg['step']}")
        for sname, v in SPEEDS:
            hub = sum(HUB_TO_GATE1) / 2
            row = "  ".join(f"z{z} {dist_to_room(z, cfg, hub) / v:5.1f}s" for z in range(1, 7))
            print(f"   {sname:28s} across one zone {cfg['step'] / v:4.1f}s | to room: {row}")
        for sname, v in CARRY:
            hub = sum(HUB_TO_GATE1) / 2
            row = "  ".join(f"z{z} {dist_to_room(z, cfg, hub) / v:5.1f}s" for z in range(1, 7))
            print(f"   {sname:28s} back home:  {row}")
    print("   zone 1 round trip, new player (walk 24, carry 18), +fight 4 s +place 4 s:")
    for name, cfg in (("today", OLD), ("M5", NEW)):
        for hub in HUB_TO_GATE1:
            d = dist_to_room(1, cfg, hub)
            print(f"     {name:5s} plot {hub}: {d:.0f} studs, trip {d / 24 + d / 18 + 8:.1f} s")
    area_old = (OLD['step'] - OLD['throat']) * OLD['width']
    area_new = (NEW['step'] - NEW['throat']) * NEW['width']
    print(f"   room floor area {area_old} -> {area_new} studs^2 (x{area_new / area_old:.2f}); "
          f"roam area {(114 - 34) * 68} -> {(196 - 34) * 84} (x{(162 * 84) / (80 * 68):.2f})")
    print(f"   boss density per 1,000 studs^2 of roam area: today 5/{80 * 68} = {5000 / (80 * 68):.2f}, "
          f"M5 3/{162 * 84} = {3000 / (162 * 84):.2f} (zone 1: 4 -> {4000 / (162 * 84):.2f})")

    print("\n== 1. Fights (P3): seconds / releases / attacks; today = no attacks. Power P = the zone's scale.")
    for P, L, rb in ((25, 1, 0), (250, 1, 0), (2500, 4, 0), (25000, 7, 0), (2.5e6, 10, 3), (2.5e6, 10, 10)):
        print(f"-- player Power {fmt(P)}, Speed {L} (T {HOLD_T[L - 1]}), rebirths {rb}")
        for r in (0.4, 1.0, 1.4, 1.9, 2.8, 4.0):
            a = fight(r, P, L, rb); m = fight(r, P, L, rb, "middle"); o = fight_today(r, P, L, rb)
            print(f"   r {r:3.1f} {a['band']:10s} wind-up {a['wu']:.2f}s | skilled {a['s']:5.1f}s {a['releases']:2d} rel "
                  f"{a['attacks']} att | middling {m['s']:5.1f}s {m['releases']:2d} rel {m['attacks']} att | "
                  f"today skilled {o['s']:5.1f}s {o['releases']} rel, middling {fight_today(r, P, L, rb, 'middle')['s']:5.1f}s")
    t = fight(1.0, 10, 1, 0, "skilled", tutorial=True)
    print(f"-- tutorial fight (Punching Bag boss, Power 10, player 10, wind-up 2.0): {t['s']:.1f}s, {t['releases']} release(s)")
    # at which Speed level can a skilled player land a perfect counter (press at REACT after the slot opens)?
    print("-- perfect counter possible (T <= LEAD + wind-up - REACT - MARGIN) from Speed level:")
    for b in WINDUP:
        need = LEAD + WINDUP[b] - REACT - MARGIN
        lv = next((i + 1 for i, T in enumerate(HOLD_T) if T <= need), None)
        lvr = next((i + 1 for i, T in enumerate(HOLD_T) if T <= LEAD + WINDUP[b] * 1.2 - REACT - MARGIN), None)
        print(f"   {b:10s} wind-up {WINDUP[b]:.2f}s: time to hold {need:.2f}s -> Speed {lv} (10 rebirths: Speed {lvr})")

    print("\n== 3/4/5. Daily, group and invite rewards against income ($/s of placed bosses)")
    hdr = "   stage            income/s  " + "  ".join(f"d{d}" .rjust(8) for d, *_ in DAILY) + "   week cash   group   inviter  small pack"
    print(hdr)
    for name, inc in STAGES:
        vals = []; week = 0
        for d, kind, mins, floor in DAILY:
            if mins:
                v = max(inc * 60 * mins, floor); week += v; vals.append(fmt(v))
            else:
                vals.append("boost")
        g = max(inc * 60 * GROUP[0], GROUP[1]); iv = max(inc * 60 * INVITER[0], INVITER[1])
        sp = max(inc * 60 * PACK_SMALL[0], PACK_SMALL[1])
        mins_of_income = (week / inc / 60) if inc else float('nan')
        print(f"   {name:15s} {fmt(inc):>8s}  " + "  ".join(v.rjust(8) for v in vals)
              + f"  {fmt(week):>9s}  {fmt(g):>6s}  {fmt(iv):>7s}  {fmt(sp):>9s}   (= {mins_of_income:.0f} min of income)")
    print("   day 7 Epic boss income by highest zone beaten: " + ", ".join(f"z{z + 1} ${fmt(v)}/s" for z, v in enumerate(EPIC_INCOME)))
    print("   first upgrades for scale: Speed 2 $100, Strength 2 $150, Run 2 $300, Strength 5 $1.8K, Speed 4 $1.6K")

    print(f"\n== 6. Economy re-run: tools/m3_feedback_model.py with M5 zones (200 long, bosses 34..196 into the zone),"
          f" 2 rolling roamers, plus 1 s a fight for the opening wind-up; {seeds} seeds")
    here = os.path.dirname(os.path.abspath(__file__))
    src = open(os.path.join(here, "m3_feedback_model.py"), encoding="utf-8").read()
    src = src.split("# ---------------------------------------------------------------- reports")[0]
    old_d = "d = 160 + 120 * z + (rnd.uniform(30, 120) if new else 40 + 20 * k)"
    assert old_d in src and "nroll = 4 if new else 3" in src and "+ 0.4\n" in src
    variants = {"M3 (today)": src,
                "M5": src.replace(old_d, "d = 160 + 200 * z + rnd.uniform(34, 196)")
                         .replace("nroll = 4 if new else 3", "nroll = 2 if new else 3")
                         .replace("(taps - 1) * (HOLD_T[lv['V'] - 1] + BURST) + 0.4\n",
                                  "(taps - 1) * (HOLD_T[lv['V'] - 1] + BURST) + 1.4\n")}
    for name, code in variants.items():
        ns = {"__name__": "m5patch"}
        exec(compile(code, "m3_feedback_model(patched)", "exec"), ns)
        res = [ns['run'](s, new=True) for s in range(seeds)]
        print(f"-- {name}")
        for m in (600, 1800, 3600, 7200):
            med = lambda f: sorted(f(r[0][m]) for r in res)[len(res) // 2]
            print(f"   min {m // 60:3d}: income {fmt(med(lambda x: x['rate']))}/s  earned {fmt(med(lambda x: x['earned']))}"
                  f"  Power {fmt(med(lambda x: x['P']))}")
        for e in ('FirstBossPlaced', 'Zone2BossPlaced', 'Zone3BossPlaced', 'Zone4BossPlaced', 'Zone5BossPlaced', 'Zone6BossPlaced'):
            v = sorted(r[1].get(e, 9e9) for r in res)
            mm = v[len(v) // 2]
            print(f"   {e}: median {'%.1f min' % (mm / 60) if mm < 9e9 else 'not by 2 h'}")


# ================================================================ 7. M5-D-1 economy tune (requirements/m5-economy.md)
# A self-contained copy of tools/m3_feedback_model.py's 2-hour greedy player, generalised so the same code runs
#   "M4 as built" (zones 120 long, anchor + 4 rolling on a fixed 60 s / 15 s schedule, a beaten roller stays beaten for
#    you until its life ends, no fight-back, no tutorial or reward cash) and
#   "M5" (zones 200 long, roam along 34..196, anchor(s) + 2 rolling, capture -> leaves -> respawn RESPAWN_S later with a
#    fresh life, the bag boss as zone 1's second anchor, fight-back fight lengths, tutorial/pad/daily cash, timed 2x
#    Power boosts, optional group and invite rewards, a per-zone income multiplier).
# With M4 parameters it reproduces m3_feedback_model.run(new=True) (checked in the output: "self-check").
# Not modelled on either side (so the comparison stays like for like): Rare Rush, Titan, offline, rebirth, pets, passes.
import random

E_HOLD_T = HOLD_T
E_SCOST = [0, 150, 400, 900, 1800, 3200, 5800, 10000, 19000, 34000, 61000, 110000, 200000, 360000, 640000, 1.2e6,
           2.1e6, 3.7e6, 6.7e6, 12e6, 22e6, 39e6, 71e6, 130e6, 230e6, 410e6, 740e6, 1.3e9, 2.4e9, 4.3e9,
           7.8e9, 14e9, 25e9, 46e9, 82e9]  # 31..35: LVL-1
E_VCOST = [0, 100, 400, 1600, 6500, 26000, 100000, 400000, 1.6e6, 6.5e6, 26e6, 100e6]  # 11, 12: LVL-1
E_POWT = [25, 40, 65, 100, 150, 225]
E_INCT = [[1, 2, 4, 8, 20, 60], [8, 16, 32, 64, 160, 480], [60, 120, 240, 480, 1200, 3600],
          [450, 900, 1800, 3600, 9000, 27000], [3500, 7000, 14000, 28000, 70000, 210000],
          [28000, 56000, 112000, 224000, 560000, 1680000]]
E_ODDS = [[50, 28, 14, 6, 1.7, .3], [46, 28, 15, 8, 2.5, .5], [42, 28, 16, 10, 3.3, .7], [38, 27, 18, 12, 4, 1],
          [34, 26, 20, 13, 5.5, 1.5], [30, 25, 21, 15, 7, 2]]
E_LOWER = [20, 7, 2.5, 1, 0.5]
E_HIGHER = [3, 0.5, 0.1, 0.02, 0.005]
E_UP = {  # Config.Training COST lists (as built)
    'walk': [300, 900, 2700, 8100, 24000, 73000, 220000, 660000, 2.0e6, 5.9e6, 18e6, 53e6],  # LVL-1: 13 levels
    'carry': [500, 2000, 8000, 32000, 130000],
    'focus': [2000, 5600, 16000, 44000, 120000, 340000, 960000, 2.7e6, 7.6e6, 21e6, 59e6, 165e6, 460e6, 1.3e9],  # LVL-1
    'hearts': [50000, 4e6, 400e6, 40e9],  # LVL-1
    'mult': [4000, 10000, 27000, 70000, 180000, 480000, 1.2e6, 3.2e6, 8.4e6, 22e6, 56e6, 150e6, 380e6, 990e6,
             2.6e9, 6.7e9, 17e9, 45e9, 120e9, 310e9],
    'cash': [10000, 50000, 250000, 1.2e6, 6.2e6, 31e6, 160e6, 780e6, 3.9e9, 20e9],
}
BAG_BOSS = (0, -1)          # z1_t0: Power 10, $0.50/s (m5-design section 3)
MARKS = (300, 900, 1800, 3600, 7200)
# The D-1 pick (m5-economy.md section 3): Config.Zones.INCOME for M5. Zone 1 unchanged; zones 2-6 about x1.25, x1.4,
# x1.6, x1.8, x1.8, rounded to two significant figures so the shop and pads show clean numbers.
M5_INCT = [[1, 2, 4, 8, 20, 60], [10, 20, 40, 80, 200, 600], [85, 170, 340, 680, 1700, 5000],
           [720, 1450, 2900, 5800, 14500, 43000], [6300, 12500, 25000, 50000, 125000, 375000],
           [50000, 100000, 200000, 400000, 1000000, 3000000]]


def e_zone_mix(z):
    row = [0.0] * 6
    for h in range(6):
        if h < z:
            row[h] = E_LOWER[z - h - 1]
        elif h > z:
            row[h] = E_HIGHER[h - z - 1]
    row[z] = 100 - sum(row)
    return row


E_COMPOSITE = []
for _z in range(6):
    _m = e_zone_mix(_z)
    E_COMPOSITE.append([((h, t), _m[h] * E_ODDS[_z][t] / 100) for h in range(6) for t in range(6)])

M4 = dict(name="M4 as built", step=120, along=(30, 120), nroll=4, life=60.0, stagger=None, capture=False,
          respawn=0.0, bagboss=False, first_goal=25, fight="m4", inc_mult=[1] * 6, early=False, group=False,
          invitee=False, rmax=1.0)
M5_BASE = dict(M4, name="M5 base (m5-design as written)", step=200, along=(34, 196), nroll=2, life=60.0, stagger=30.0,
               capture=True, respawn=6.0, bagboss=True, first_goal=10, fight="m5", early=True)

_fight_cache = {}


def fight_ratio(r, L):
    """M5 fight length / today's, for the same r and Speed level: mean of the skilled and middling players of section 1."""
    key = (round(r, 2), L)
    if key not in _fight_cache:
        P = 25.0; r = max(key[0], 0.01)   # computed at the rounded r, so the cache gives the same answer whatever asks first
        a = (fight(r, P, L, 0, "skilled")['s'] + fight(r, P, L, 0, "middle")['s']) / 2
        b = (fight_today(r, P, L, 0, "skilled")['s'] + fight_today(r, P, L, 0, "middle")['s']) / 2
        _fight_cache[key] = a / b
    return _fight_cache[key]


def e_run(seed, p, T=7200, mix0=6.7):
    rnd = random.Random(seed)
    POW = {(z, t): E_POWT[t] * 10 ** z for z in range(6) for t in range(6)}
    tab = p.get('inc_table') or [[v * p['inc_mult'][z] for v in E_INCT[z]] for z in range(6)]
    INC = {(z, t): tab[z][t] for z in range(6) for t in range(6)}
    POW[BAG_BOSS] = 10; INC[BAG_BOSS] = 0.5 * p['inc_mult'][0]
    t = 0.0; P = 0.0; cash = 0.0; earned = 0.0; bonus = 0.0
    lv = {'S': 1, 'V': 1, 'walk': 1, 'carry': 1, 'focus': 1, 'hearts': 1, 'mult': 1, 'cash': 1}
    spent = {k: 0.0 for k in list(lv) + ['boss']}
    bosses = []; beaten = set(); marks = {}; events = {}
    boost_until = [0.0]   # 2x Power boost expiry (sim time)
    nroll, life = p['nroll'], p['life']
    stagger = p['stagger'] or life / nroll
    # rolling slots: z -> k -> dict(c, id, born, dies, gap)
    slots = {}
    serial = [0]

    def draw(z):
        r = rnd.random() * 100; acc = 0
        for c, pr in E_COMPOSITE[z]:
            acc += pr
            if r < acc:
                return c
        return E_COMPOSITE[z][-1][0]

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
    def rate(): return sum(inc(b) for b in bosses)
    def mix(): return mix0 + 0.04 * (lv['focus'] - 1)

    def gain_per_s():
        g = mix() / (E_HOLD_T[lv['V'] - 1] + BURST) * 1.35 ** (lv['S'] - 1) * (1 + 0.05 * (lv['mult'] - 1))
        return g * (2 if t < boost_until[0] else 1)

    def snap():
        return dict(rate=rate(), earned=earned, bonus=bonus, spent=dict(spent), P=P, lv=dict(lv), n=len(bosses),
                    top=max((b['c'][0] for b in bosses), default=-1))

    def advance(dt, bag):
        nonlocal t, P, earned
        while dt > 0:
            step = min(1.0, dt)
            for m in MARKS:
                if m not in marks and t >= m:
                    marks[m] = snap()
            t += step; dt -= step
            earned += rate() * step
            for b in bosses:
                b['pad'] += inc(b) * step
            if bag:
                P += gain_per_s() * step
            for z in range(6):
                if P >= POW[(z, 0)]:
                    events.setdefault(f'Power{z + 1}', t)

    def grant(x):
        nonlocal cash, bonus
        cash += x; bonus += x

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
                opts.append((E_SCOST[lv['S']] * 0.5, 'S', E_SCOST[lv['S']]))
            if lv['V'] < 12:
                opts.append((E_VCOST[lv['V']], 'V', E_VCOST[lv['V']]))
            for k, costs in E_UP.items():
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
        s = E_HOLD_T[lv['V'] - 1] + (taps - 1) * (E_HOLD_T[lv['V'] - 1] + BURST) + 0.4
        return s * fight_ratio(r, lv['V']) if p['fight'] == "m5" else s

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
            anchors = [(z, 0)] + ([BAG_BOSS] if (p['bagboss'] and z == 0) else [])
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
                grant(25)                                  # welcome pad cash (T9)
                grant(100); boost_until[0] = max(boost_until[0], t) + 600 + 35   # tutorial T14 (about 35 s later)
                grant(max(rate() * 300, 100))              # daily day 1
                if p['group']:
                    grant(max(rate() * 900, 1000)); boost_until[0] += 1800
                if p['invitee']:
                    grant(500); boost_until[0] += 900
        for zz in range(1, 6):
            if c[0] >= zz:
                events.setdefault(f'Zone{zz + 1}BossPlaced', t)
        at_base()
    for m in MARKS:
        if m not in marks:
            marks[m] = snap()
    return marks, events, captures


def e_summary(p, seeds):
    res = [e_run(s, p) for s in range(seeds)]
    med = lambda xs: sorted(xs)[len(xs) // 2]
    out = {'marks': {}, 'ev': {}, 'captures': med([r[2] for r in res])}
    for m in MARKS:
        out['marks'][m] = {k: med([r[0][m][k] for r in res]) for k in ('rate', 'earned', 'P', 'n', 'top', 'bonus')}
        out['marks'][m]['spent'] = med([sum(r[0][m]['spent'].values()) for r in res])
        out['marks'][m]['S'] = med([r[0][m]['lv']['S'] for r in res])
        out['marks'][m]['V'] = med([r[0][m]['lv']['V'] for r in res])
    for e in ['FirstBossPlaced', 'FirstBossUpgraded'] + [f'Zone{z}BossPlaced' for z in range(2, 7)] + \
             [f'Power{z}' for z in range(1, 7)]:
        out['ev'][e] = med([r[1].get(e, 9e9) for r in res])
    return out


def mm(s):
    return "  -  " if s >= 9e9 else f"{int(s // 60)}:{int(s % 60):02d}"


def e_report(rows):
    names = [r[0] for r in rows]
    print("   " + "metric".ljust(26) + "".join(n.rjust(14) for n in names))
    for m in MARKS:
        print(f"   min {m // 60:3d} income/s".ljust(29) + "".join(fmt(r[1]['marks'][m]['rate']).rjust(14) for r in rows))
    for m in MARKS:
        print(f"   min {m // 60:3d} earned".ljust(29) + "".join(fmt(r[1]['marks'][m]['earned']).rjust(14) for r in rows))
    for m in MARKS:
        print(f"   min {m // 60:3d} Power".ljust(29) + "".join(fmt(r[1]['marks'][m]['P']).rjust(14) for r in rows))
    for m in MARKS:
        print(f"   min {m // 60:3d} spent/earned".ljust(29) + "".join(
            f"{r[1]['marks'][m]['spent'] / max(r[1]['marks'][m]['earned'] + r[1]['marks'][m]['bonus'], 1) * 100:.0f}%".rjust(14) for r in rows))
    for m in MARKS:
        print(f"   min {m // 60:3d} Str/Spd lv".ljust(29) + "".join(
            f"S{r[1]['marks'][m]['S']} V{r[1]['marks'][m]['V']}".rjust(14) for r in rows))
    for e in rows[0][1]['ev']:
        print(f"   {e}".ljust(29) + "".join(mm(r[1]['ev'][e]).rjust(14) for r in rows))
    print("   captures in 2 h".ljust(29) + "".join(str(r[1]['captures']).rjust(14) for r in rows))


def econ(seeds):
    print(f"\n== 7. M5-D-1 economy tune: 2-hour greedy non-payer, {seeds} seeds, medians (m5-economy.md)")
    # self-check against the M3 model (M4 as built)
    here = os.path.dirname(os.path.abspath(__file__))
    src = open(os.path.join(here, "m3_feedback_model.py"), encoding="utf-8").read()
    src = src.split("# ---------------------------------------------------------------- reports")[0]
    ns = {"__name__": "m3copy"}
    exec(compile(src, "m3_feedback_model", "exec"), ns)
    ref = [ns['run'](s, new=True) for s in range(seeds)]
    med = lambda xs: sorted(xs)[len(xs) // 2]
    mine = e_summary(M4, seeds)
    print("-- self-check, M4 parameters: this copy vs tools/m3_feedback_model.py (income/s at 10/30/60/120 min; zone 6)")
    print("   m3 model: " + ", ".join(fmt(med([r[0][m]['rate'] for r in ref])) for m in (600, 1800, 3600, 7200))
          + f"; zone 6 {mm(med([r[1].get('Zone6BossPlaced', 9e9) for r in ref]))}")
    print("   this copy: (marks 5/15/30/60/120) " + ", ".join(fmt(mine['marks'][m]['rate']) for m in MARKS)
          + f"; zone 6 {mm(mine['ev']['Zone6BossPlaced'])}")

    TUNE = dict(M5_BASE, name="M5 tuned", inc_table=M5_INCT)
    variants = [
        ("M4 built", M4),
        ("M5 no capt.", dict(M5_BASE, capture=False, early=False, bagboss=False, first_goal=25)),
        ("M5 design", M5_BASE),
        ("M5 roll 3", dict(M5_BASE, nroll=3, stagger=20.0)),
        ("M5 TUNED", TUNE),
        ("TUNED+group", dict(TUNE, group=True)),
        ("TUNED+invitee", dict(TUNE, invitee=True)),
    ]
    rows = [(n, e_summary(p, seeds)) for n, p in variants]
    print("-- before / after (median of seeds; 'M5 no capt.' = m5-design 2.4's re-run: 2 rolling on a schedule, no "
          "capture respawn, no bag boss, no early cash)")
    e_report(rows)
    print("-- TUNED values: " + ", ".join(f"{k}={TUNE[k]}" for k in ('nroll', 'life', 'stagger', 'respawn')) + f", INCOME {M5_INCT}")
    # sensitivity of the tuned set to each lever alone (one at a time back to the design value)
    sens = [("tuned", TUNE), ("life 40/20", dict(TUNE, life=40.0, stagger=20.0)), ("respawn 3", dict(TUNE, respawn=3.0)),
            ("respawn 12", dict(TUNE, respawn=12.0)), ("no capture", dict(TUNE, capture=False)),
            ("no early cash", dict(TUNE, early=False))]
    srows = [(n, e_summary(p, seeds)) for n, p in sens]
    print("-- sensitivity (one lever changed from TUNED)")
    e_report(srows)
    return rows


def rewards_recheck(rows):
    tuned = dict(rows)["M5 TUNED"]; m4 = dict(rows)["M4 built"]
    print("\n== 8. Rewards in minutes of income, re-checked against the TUNED income (and M4's)")
    print("   stage      M4 inc/s  TUNED inc/s   daily d1  d2      d4      d6      d7 cash   group   inviter  "
          "tutorial+pad  small pack")
    for m in MARKS:
        inc4 = m4['marks'][m]['rate']; inc = tuned['marks'][m]['rate']
        vals = [max(inc * 60 * mins, fl) for mins, fl in ((5, 100), (10, 250), (20, 750), (30, 2000), (30, 5000))]
        g = max(inc * 900, 1000); iv = max(inc * 600, 1000); sp = max(inc * 900, 2500)
        print(f"   min {m // 60:3d}   {fmt(inc4):>8s}  {fmt(inc):>10s}   " + "  ".join(fmt(v).ljust(6) for v in vals)
              + f"  {fmt(g):>6s}  {fmt(iv):>7s}  {'$125':>12s}  {fmt(sp):>10s}")
    first_up = 100
    print(f"   early cash for a new player: tutorial $100 + pad $25 + daily day 1 $100 = $225 "
          f"(Speed 2 ${first_up}, Strength 2 $150, Walk 2 $300); group +$1,000; invitee +$500")
    # Titan and Rare Rush
    print("\n== 9. Titan and Rare Rush values against TUNED income")
    for zi, m in ((1, 900), (2, 1800), (3, 3600), (5, 7200)):
        inc = tuned['marks'][m]['rate']
        tit = sum(w / 100 * M5_INCT[zi][t - 1] * 5 for t, w in ((4, 60), (5, 30), (6, 10)))
        tit4 = sum(w / 100 * E_INCT[zi][t - 1] * 5 for t, w in ((4, 60), (5, 30), (6, 10)))
        print(f"   min {m // 60:3d}: income {fmt(inc)}/s, Titan of zone {zi + 1} EV {fmt(tit)}/s at level 1 "
              f"= {tit / inc * 100:.0f}% of income (M4: {fmt(tit4)}/s = {tit4 / max(m4['marks'][m]['rate'], 1) * 100:.0f}% of M4 income)")
    for z in range(6):
        base = sum(p / 100 * M5_INCT[c[0]][c[1]] for c, p in E_COMPOSITE[z])
        # rush: higher-zone mix x5 (own pays), tiers 5,6 x3 (common pays)
        mix = e_zone_mix(z); hi = [mix[h] * (5 if h > z else 1) for h in range(6)]
        hi[z] = 100 - sum(hi[h] for h in range(6) if h != z)
        odds = list(E_ODDS[z]); add = odds[4] * 2 + odds[5] * 2; odds[4] *= 3; odds[5] *= 3; odds[0] -= add
        rush = sum(hi[h] / 100 * odds[t] / 100 * M5_INCT[h][t] for h in range(6) for t in range(6))
        print(f"   zone {z + 1}: roll EV ${fmt(base)}/s -> Rare Rush ${fmt(rush)}/s (x{rush / base:.2f}); rolls seen in the "
              f"3 min: M4 4 + 4 x 3 = 16; M5 RUSH_ROLLING 4 (stagger 15 while it runs) = 16, + 1 a capture")


if __name__ == '__main__':
    if '--econ' in sys.argv:
        args = [a for a in sys.argv[1:] if a != '--econ']
        rows = econ(int(args[0]) if args else 20)
        rewards_recheck(rows)
    else:
        main()
