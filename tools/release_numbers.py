"""M3-01 release-huss numbers: recomputes every table in team/requirements/m3-release-huss-numbers.md.
Run: python tools/release_numbers.py   (on paper; nothing here has run in Studio)
The economy model (tools/econ_model.py) is unchanged: a hold cycle equals the M2 ring cycle, so its Power a second is the same."""
import math

RING = [1.05, .98, .91, .84, .77, .70, .63, .56, .48, .41]   # Config.Punch.RING, reused as the hold target T
BURST = 0.61            # Config.Punch.BURST_LEN, after a two- or three-huss release
TAP_MAX = 0.18          # release before this = a tap (one huss, no bar shown)
ONE_BUSY_FRAC = 0.5     # after a one-huss release the button is busy ONE_BUSY_FRAC x CYCLE
W3_MAX, W3_FLOOR, NARROW = 80.0, 35.0, 0.85   # bag perfect half-width ms: start, floor, factor per x10 Power above 25
W2_MULT, W2_GAP = 2.5, 50.0                   # near-miss half-width = max(W3 x 2.5, W3 + 50)
FIGHT_W3_FLOOR = 25.0
REBIRTH_EASE, REBIRTH_CAP = 0.05, 10
EARLY_BAND_MIN = 50.0   # ms of one-huss band kept between TAP_MAX and the near-miss zone
BAR_END_MULT, BAR_LATE_MIN = 1.30, 60.0
BAND = {'easy': 1.15, 'fair': 1.0, 'hard': 0.75, 'veryHard': 0.60, 'brutal': 0.48, 'impossible': 0.40}
VALUE = {'one': 1, 'two': 4, 'three': 8}       # bag punches' worth (x Strength x multipliers); fight x Power

def cycle(s): return RING[s - 1] + BURST
def one_busy(s): return ONE_BUSY_FRAC * cycle(s)

def zones(P, R=0, band=None, s=1):
    """(w3, w2) half-widths in ms for Power P, rebirths R, fight band (None = bag), Speed s."""
    d = math.log10(max(P, 25) / 25)
    b3 = max(W3_FLOOR, W3_MAX * NARROW ** d)
    w3 = b3 if band is None else max(FIGHT_W3_FLOOR, b3 * BAND[band])
    w3 *= 1 + REBIRTH_EASE * min(R, REBIRTH_CAP)
    w2 = max(w3 * W2_MULT, w3 + W2_GAP)
    T = RING[s - 1] * 1000
    w2 = min(w2, T - TAP_MAX * 1000 - EARLY_BAND_MIN)
    w3 = min(w3, w2 - 25)
    return round(w3, 1), round(w2, 1)

def bar_end(s, w2):
    T = RING[s - 1]
    return max(BAR_END_MULT * T, T + (w2 + BAR_LATE_MIN) / 1000)

def phi(x): return 0.5 * (1 + math.erf(x / math.sqrt(2)))
def mix(w3, w2, sigma_ms, fps=30):
    """Shares (three, two, one) for a release error ~ normal(0, sigma) plus press+release frame quantization."""
    q = 1000 / fps
    s = math.sqrt(sigma_ms ** 2 + 2 * q * q / 12)
    p3 = 2 * phi(w3 / s) - 1
    p2 = 2 * phi(w2 / s) - 1 - p3
    return p3, p2, 1 - p3 - p2

def per_sec(m, s):
    p3, p2, p1 = m
    return (8 * p3 + 4 * p2 + 1 * p1) / cycle(s)   # a mistimed hold still costs about a cycle

def fight(r, mode, s=1, tap_hold=0.08):
    H = 10 * r; T = RING[s - 1]; c = cycle(s); dmg = 0; n = 0
    if mode == 'tap':
        t = tap_hold
        while True:
            n += 1; dmg += 1
            if dmg >= H - 1e-9: return n, round(t, 2)
            t += one_busy(s) + tap_hold
    beats = {'two': [(0, 2), (0.213, 2)], 'three': [(0, 2), (0.213, 2), (0.401, 4)]}[mode]
    t = T
    while True:
        n += 1
        for off, v in beats:
            dmg += v
            if dmg >= H - 1e-9: return n, round(t + off, 2)
        t += c

if __name__ == '__main__':
    print('== Bag zones (w3 / w2 ms) by Power and rebirths, Speed 1')
    for P in [0, 25, 250, 2500, 25000, 250000, 2.5e6, 1e7, 6.5e8]:
        print(f'{P:>12,.0f}', '  '.join(f'R{R}: {zones(P, R)}' for R in (0, 1, 3, 5, 10)))
    print('== Fight zones by band')
    for P in (25, 2500, 25000, 2.5e6):
        print(f'P {P:,.0f}', {b: zones(P, 0, b) for b in BAND})
    print('== Speed: T, cycle, one-huss busy, bar end (at w2 = 200 and 87.5)')
    for s in range(1, 11):
        print(s, RING[s-1], round(cycle(s), 3), round(one_busy(s), 3), round(bar_end(s, 200), 3), round(bar_end(s, 87.5), 3))
    print('== Power a second, Strength 1 (tap floor = no hold time; tap real = +0.08 s hold)')
    for s in (1, 10):
        c = cycle(s)
        print(f'S{s}: tap floor {1/one_busy(s):.2f}, tap real {1/(one_busy(s)+0.08):.2f}, all two {4/c:.2f}, '
              f'all three {8/c:.2f}, 45/45/10 {5.5/c:.2f}, late two (+0.14 s) {4/(c+0.14):.2f}')
    print('== Modelled mixes (sigma ms: new 80, practised 45, skilled 30; 30 fps)')
    for label, P, sig in (('new, P 0-25', 25, 80), ('practised, P 2,500', 2500, 45),
                          ('practised, P 25,000', 25000, 45), ('skilled, P 2.5M', 2.5e6, 30), ('skilled, P 2.5M, R5', 2.5e6, 30)):
        R = 5 if 'R5' in label else 0
        w3, w2 = zones(P, R)
        m = mix(w3, w2, sig)
        print(f'{label}: w3 {w3} w2 {w2} -> three {m[0]:.0%} two {m[1]:.0%} one {m[2]:.0%}; '
              f'per cycle {8*m[0]+4*m[1]+m[2]:.2f}; S1 {per_sec(m,1):.2f}/s S10 {per_sec(m,10):.2f}/s')
    for label, P, sig in (('new P25 fights', 25, 80), ('practised P25k fights', 25000, 45)):
        print(label, {b: tuple(round(x, 2) for x in mix(*zones(P, 0, b), sig)) for b in BAND})
    print('== Fights at Speed 1: (releases, seconds) all two / all three / all tap')
    for r in (0.5, 1, 1.5, 2, 3, 5):
        print(r, fight(r, 'two'), fight(r, 'three'), fight(r, 'tap'))
    print('== Cheat ceiling: forged three every 0.75 x cycle vs flawless', round(1 / 0.75, 2))
