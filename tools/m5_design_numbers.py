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
HOLD_T = [1.05, .98, .91, .84, .77, .70, .63, .56, .48, .41]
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


if __name__ == '__main__':
    main()
