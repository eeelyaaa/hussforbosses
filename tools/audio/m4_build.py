"""m4_build.py (M4-01, audio-specialist, 2026-11-28): the whole M4 sound set from one manifest.
Run: C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/python.exe tools/audio/m4_build.py   (from the game repo root)
1. writes assets-src/audio/m4/_raw/spec.json and renders it with earshot (learned designs, several takes),
2. trims each take to its max length (8 ms fade out), levels it (peak -1 dBFS; one-shots no louder than -14 LUFS; beds -22 LUFS),
3. writes assets-src/audio/m4/candidates/<slot>/ (take 1 of each candidate + candidates.json for scripts/listening_page.py)
   and assets-src/audio/m4/final/<key>_<n>.wav (every take of the DEFAULT candidate: the upload set),
4. writes assets-src/audio/m4/measurements.json (length, peak, LUFS, lead, tail for every file).
Nothing here is heard by the build: every number is a measurement. """
import json, os, subprocess, sys, shutil
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from measure import measure
from _wav import load, db, lufs

ROOT = os.path.join("assets-src", "audio", "m4"); RAW = os.path.join(ROOT, "_raw")
EARSHOT = os.path.join("C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/earshot.exe")

# slot: dict(order, group, event, ask, n takes, maxlen s, loop, dur, cands=[(letter, design, source note, maxlen override)], default)
# group: UI / Gameplay / Pets / Events / Ambience
def S(order, key, group, event, cands, n=2, maxlen=None, loop=False, dur=None, default="A", ask="", fam=None):
    return dict(order=order, key=key, group=group, event=event, cands=cands, n=n, maxlen=maxlen, loop=loop, dur=dur, default=default, ask=ask)

SLOTS = [
  # ---- slots with candidates (the manager's picks that matter) ----
  S(1, "perfect_sting", "Gameplay", "hussThree: a perfect release (replaces the stand-in)", [("A", "tick/glass", "earshot tick/glass (the stand-in's design)"), ("B", "bell/desk", "earshot bell/desk, cut to 0.5 s"), ("C", "like/twinkle", "earshot like/twinkle")], n=2, maxlen=0.5, ask="Which says 'perfect' without getting tiring at every release?"),
  S(2, "hit_medium", "Gameplay", "bossHit: each punch that lands on a boss, medium (Good: small, Perfect: medium)", [("A", "hit/drop", "earshot hit/drop"), ("B", "hit/wood", "earshot hit/wood"), ("C", "hit/punch", "earshot hit/punch")], n=3, maxlen=0.25, ask="Which hit feels like punching a toy boss? (small and large are made from the same design family)"),
  S(3, "boss_defeat", "Gameplay", "bossDefeated: the defeat sting as the boss flashes white", [("A", "success/triad", "earshot success/triad"), ("B", "success/fifth", "earshot success/fifth"), ("C", "purchase/chime", "earshot purchase/chime, cut to 1.0 s")], n=2, maxlen=1.0, ask="Which one feels like beating a boss?"),
  S(4, "titan_arrive", "Events", "Titan arrival stinger (server announcement, 2D, once)", [("A", "gong/hit", "earshot gong/hit, cut to 2.0 s with a fade"), ("B", "rise/hit", "earshot rise/hit (reversed slam swelling into a cut)"), ("C", "riser/swell", "earshot riser/swell")], n=1, maxlen=2.0, ask="Which one says 'something big just arrived' without sounding scary?"),
  S(5, "rush_start", "Events", "Rare Rush starts (server announcement, 2D)", [("A", "notify/motif", "earshot notify/motif"), ("B", "success/triad", "earshot success/triad"), ("C", "bell/shop", "earshot bell/shop, cut to 1.0 s")], n=1, maxlen=1.0, ask="Which one says 'rare ones are out now'?"),
  S(6, "pet_equip", "Pets", "petEquipped: a pet is equipped", [("A", "success/fifth", "earshot success/fifth"), ("B", "like/twinkle", "earshot like/twinkle"), ("C", "pluck/kalimba_soft", "earshot pluck/kalimba_soft, cut to 0.8 s")], n=1, maxlen=0.8, ask="Which one is a friendly 'new friend' sound?"),
  S(7, "upgrade_buy", "Gameplay", "upgradeBought: a Strength, Speed or boss upgrade bought (the server's yes)", [("A", "success/rise", "earshot success/rise"), ("B", "send/lift", "earshot send/lift"), ("C", "success/done", "earshot success/done")], n=1, maxlen=0.8, ask="Which one is the 'level up' that stays pleasant when bought many times?"),
  S(8, "ui_press", "UI", "Any kit button press (one sound per press)", [("A", "tap/tone", "earshot tap/tone"), ("B", "click/thock", "earshot click/thock"), ("C", "knock/plastic", "earshot knock/plastic (a plastic stud)")], n=1, maxlen=0.2, ask="Which is a small plastic stud click?"),
  S(9, "music", "Music", "Hub and lane music (rotation; the build crossfades 2 s)", [], n=1, ask="Which track for the hub? (Higgsfield, 30 s each; the licence for shipped Higgsfield music is not settled: see the sound map)"),
  # ---- single design, default only (take 1 on the page, all takes in final/) ----
  S(20, "ui_open", "UI", "Panel opens", [("A", "open/lift", "earshot open/lift")], n=1, maxlen=0.4),
  S(21, "ui_close", "UI", "Panel closes", [("A", "close/drop", "earshot close/drop")], n=1, maxlen=0.35),
  S(22, "ui_refuse", "UI", "refusal / greyed press", [("A", "error/double", "earshot error/double")], n=1, maxlen=0.3),
  S(23, "ui_toggle", "UI", "Settings toggle", [("A", "toggle/up", "earshot toggle/up")], n=1, maxlen=0.2),
  S(24, "ui_hover", "UI", "Hover (desktop only)", [("A", "hover/tone", "earshot hover/tone")], n=1, maxlen=0.1),
  S(30, "hit_small", "Gameplay", "bossHit small", [("A", "knock/soft", "earshot knock/soft")], n=3, maxlen=0.2),
  S(31, "hit_large", "Gameplay", "bossHit large / bossHitPerfect / bagHitBig low layer", [("A", "boom/short", "earshot boom/short")], n=3, maxlen=0.3),
  S(32, "brick_thump", "Gameplay", "bossPlaced thump / the third thud's low layer", [("A", "thump/door", "earshot thump/door")], n=2, maxlen=0.25),
  S(33, "brick_snap", "Gameplay", "new bag tier / small snaps", [("A", "knock/snap", "earshot knock/snap")], n=2, maxlen=0.15),
  S(34, "pop_lift", "Gameplay", "carryPickup, Pick Up, grab: the lift pop; also the defeat pop", [("A", "pop/pluck", "earshot pop/pluck")], n=2, maxlen=0.3),
  S(35, "pop_deflate", "Gameplay", "dropped boss lost (5 s ran out)", [("A", "pop/bubble", "earshot pop/bubble")], n=1, maxlen=0.25),
  S(36, "crate_knock", "Gameplay", "delivery crate", [("A", "knock/hollow", "earshot knock/hollow")], n=2, maxlen=0.25),
  S(37, "carry_step", "Gameplay", "carry footsteps and the landing step", [("A", "land/wood", "earshot land/wood")], n=6, maxlen=0.3),
  S(38, "hazard_hit", "Gameplay", "hazardHit: a hazard knocks the carried boss off", [("A", "boom/door", "earshot boom/door")], n=2, maxlen=0.3),
  S(40, "heart_lost", "Gameplay", "playerHit: a heart lost (two-note drop, 2D)", [("A", "error/fall", "earshot error/fall")], n=1, maxlen=0.45),
  S(41, "heartbeat", "Gameplay", "heartbeat: one heart left, lub then dub, 0.85 s apart", [("A", "kick/soft", "earshot kick/soft (take 1 = lub, take 2 = dub)")], n=2, maxlen=0.2),
  S(42, "fight_start", "Gameplay", "Fight starts (boss call plays with it)", [("A", "notify/lift", "earshot notify/lift")], n=1, maxlen=0.6),
  S(43, "fight_lost", "Gameplay", "Fight lost: a short toy tumble", [("A", "person/fall", "earshot person/fall, cut to 0.9 s")], n=1, maxlen=0.9),
  S(44, "enrage_roar", "Gameplay", "BossFx enrage (tier 4+): a roar burst", [("A", "whoosh/heavy", "earshot whoosh/heavy, cut to 0.7 s")], n=2, maxlen=0.7),
  S(50, "cash_tick", "Gameplay", "incoming cash tick / boss number turns green", [("A", "tick/metal", "earshot tick/metal")], n=3, maxlen=0.25),
  S(51, "cash_collect", "Gameplay", "incomeCollect, collect a pad", [("A", "success/done", "earshot success/done")], n=1, maxlen=0.7),
  S(52, "cash_big", "Gameplay", "buy figure: pass, pack, offline earnings", [("A", "purchase/chime", "earshot purchase/chime")], n=1, maxlen=1.2),
  S(53, "coin_run", "Gameplay", "offline earnings / cash pack coin run", [("A", "coins/floor", "earshot coins/floor")], n=1, maxlen=0.8),
  S(54, "pet_chirp", "Pets", "pet idle chirp (own pet only; at most one per 20 s)", [("A", "pluck/kalimba_soft", "earshot pluck/kalimba_soft, cut to 0.3 s")], n=4, maxlen=0.3),
  S(60, "titan_soon", "Events", "titanSoon: 30 s warning banner", [("A", "notify/lift", "earshot notify/lift")], n=1, maxlen=0.8),
  S(61, "titan_leaving", "Events", "titanLeaving banner", [("A", "receive/drop", "earshot receive/drop")], n=1, maxlen=0.5),
  S(62, "rush_end", "Events", "Rare Rush ends", [("A", "notify/pair", "earshot notify/pair")], n=1, maxlen=0.9),
  S(63, "announce", "Events", "server announcement banner (titanBeaten, titanMore)", [("A", "notify/single", "earshot notify/single")], n=1, maxlen=0.6),
  S(64, "titan_step", "Events", "Titan footstep (heavier than a boss step)", [("A", "boom/deep", "earshot boom/deep")], n=3, maxlen=0.35),
]
# thud sets for the six bag tiers (bag1 exists as the stand-in, already uploaded); steps / wind-ups / impacts per body type; voices and element layers per zone
BAG = {2: "hit/drop", 3: "hit/wood", 4: "ice/crack", 5: "boom/short", 6: "boom/deep"}
for t, d in BAG.items(): SLOTS.append(S(70 + t, "thud_bag%d" % t, "Gameplay", "bag tier %d thud (Strength %d to %d)" % (t, 5 * t - 4, 5 * t), [("A", d, "earshot " + d)], n=3, maxlen=0.25))
STEP = {1: "thump/door", 2: "land/wood", 3: "step/twigs", 4: "hit/wood", 5: "step/lawn", 6: "whoosh/stick", 7: "pop/soft"}
WIND = {1: "swish/soft", 2: "zip_tie/pull", 3: "swish/flick", 4: "step/powder", 5: "swish/cane", 6: "wings/flap", 7: "pop/pluck"}
IMPA = {1: "hit/punch", 2: "slapstick/crack", 3: "whip/crack", 4: "hit/wood", 5: "whoosh/plank", 6: "hit/slap", 7: "hit/slap"}
for b in range(1, 8):
    SLOTS.append(S(100 + b, "step_b%d" % b, "Gameplay", "BossMoves walk 'step', body type %d" % b, [("A", STEP[b], "earshot " + STEP[b])], n=3, maxlen=0.25))
    SLOTS.append(S(110 + b, "windup_b%d" % b, "Gameplay", "BossFx windup, body type %d (0.12 s)" % b, [("A", WIND[b], "earshot " + WIND[b])], n=2, maxlen=0.12))
    SLOTS.append(S(120 + b, "impact_b%d" % b, "Gameplay", "BossFx impact, body type %d (0.2 s)" % b, [("A", IMPA[b], "earshot " + IMPA[b])], n=2, maxlen=0.2))
VOICE = {1: "chirp/robin", 2: "dog/small", 3: "cat/meow", 4: "owl/hoot", 5: "frog/croak", 6: "laser/chip"}
ELEM = {1: "step/twigs", 2: "step/pebbles", 3: "floor/creak", 4: "ice/crack", 5: "water/sizzle", 6: "zap/laser"}
for z in range(1, 7):
    SLOTS.append(S(130 + z, "voice_z%d" % z, "Gameplay", "zone %d boss voice: call, grunt, defeat, gloat (speed and volume by tier and use)" % z, [("A", VOICE[z], "earshot " + VOICE[z] + ", cut to 0.5 s")], n=3, maxlen=0.5))
    SLOTS.append(S(140 + z, "element_z%d" % z, "Gameplay", "zone %d element layer on a signature impact (0.15 s)" % z, [("A", ELEM[z], "earshot " + ELEM[z])], n=2, maxlen=0.15))
BED = {"hub": ("wind/open", 31), "z1": ("wind/trees", 32), "z2": ("wind/gale", 33), "z3": ("waves/sand", 34), "z4": ("wind/mountain", 35), "z5": ("rumble/quake", 36), "z6": ("drone/dark", 37)}
for k, (d, sd) in BED.items(): SLOTS.append(S(160 + sd, "bed_" + k, "Ambience", "2D ambience bed, %s (looped, crossfaded 1.5 s)" % k, [("A", d, "earshot " + d + " (seamless loop)")], n=1, loop=True, dur=30))
SLOTS.sort(key=lambda s: s["order"])

def run(cmd): subprocess.check_call(cmd)

def trim_level(src, dst, maxlen, loop):
    x, r = load(src); L = len(x) / r
    t = L if (maxlen is None or loop or L <= maxlen) else maxlen
    fo = 0.012 if (t >= 0.5 and not loop) else 0.008
    flt = []
    if not loop:
        flt.append("afade=t=in:st=0:d=0.002")
        if t < L or L > 0.15: flt.append("afade=t=out:st=%.4f:d=%.4f" % (max(0, t - fo), fo))
    tmp = dst + ".tmp.wav"
    run(["ffmpeg", "-y", "-v", "error", "-i", src, "-t", "%.4f" % t] + (["-af", ",".join(flt)] if flt else []) + ["-ac", "2", "-c:a", "pcm_s16le", tmp])
    x2, _ = load(tmp)
    pk = float(db(np.max(np.abs(x2))))
    if loop:
        gain = -22.0 - lufs(tmp)
    else:
        gain = -1.0 - pk
        if t >= 0.4:
            g2 = -14.0 - lufs(tmp)
            gain = min(gain, g2)  # never louder than -14 LUFS
    if pk + gain > -0.5: gain = -1.0 - pk
    run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-af", "volume=%.3fdB" % gain, "-c:a", "pcm_s16le", dst])
    os.remove(tmp)

def main():
    os.makedirs(RAW, exist_ok=True)
    spec = {"format": "wav", "sounds": []}
    seed = 400
    for s in SLOTS:
        for (lt, design, note) in s["cands"]:
            seed += 1
            e = {"name": "%s__%s" % (s["key"], lt), "sound": design, "n": s["n"], "seed": seed}
            if s["loop"]: e.update(dur=s["dur"], loop=True)
            spec["sounds"].append(e)
    json.dump(spec, open(os.path.join(RAW, "spec.json"), "w"), indent=1)
    run([EARSHOT, "make", "--spec", os.path.join(RAW, "spec.json"), "-o", os.path.join(RAW, "out")])
    meas = {}
    cdir = os.path.join(ROOT, "candidates"); fdir = os.path.join(ROOT, "final")
    for d in (cdir, fdir): shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    for s in SLOTS:
        if not s["cands"]: continue
        slot_dir = os.path.join(cdir, "%02d %s" % (s["order"], s["key"])); os.makedirs(slot_dir)
        meta = {"event": s["event"], "feel": "group %s" % s["group"], "question": s["ask"] or "Default is marked; say only if you want another.", "candidates": []}
        for (lt, design, note) in s["cands"]:
            base = "%s__%s" % (s["key"], lt)
            for k in range(1, s["n"] + 1):
                src = os.path.join(RAW, "out", base + ("_%d.wav" % k if s["n"] > 1 else ".wav"))
                dst = os.path.join(slot_dir, "%s_%d.wav" % (lt.lower(), k))
                trim_level(src, dst, s["maxlen"], s["loop"])
                m = measure(dst); meas["%s/%s_%d" % (s["key"], lt, k)] = m
                if lt == s["default"]:
                    shutil.copy(dst, os.path.join(fdir, "%s_%d.wav" % (s["key"], k)))
                    meas["final/%s_%d" % (s["key"], k)] = m
            m1 = meas["%s/%s_1" % (s["key"], lt)]
            meta["candidates"].append({"label": lt, "file": "%s_1.wav" % lt.lower(), "source": note + (" [DEFAULT]" if lt == s["default"] else ""),
                "length": "%.2f s" % m1["length_s"], "notes": "%d takes; peak %.1f dBFS at %.3f s; LUFS %s; lead %.0f ms; tail %s" % (s["n"], m1["peak_dbfs"], m1["peak_at_s"], m1["lufs_integrated"], m1["lead_to_-30dB_under_loudest_5ms_s"] * 1000, "CUT" if m1["tail_cut_hard"] else "clean")})
        json.dump(meta, open(os.path.join(slot_dir, "candidates.json"), "w"), indent=1)
    json.dump(meas, open(os.path.join(ROOT, "measurements.json"), "w"), indent=1)
    print("slots", len(SLOTS), "files", len(meas))

if __name__ == "__main__": main()
