"""m5_build.py (M5-S-1, audio-specialist, 2026-11-28): the M5 sound additions from one manifest.
Run from the game repo root: C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/python.exe tools/audio/m5_build.py
Same pipeline and levelling as m4_build.py (it imports trim_level from it): earshot renders learned designs (several takes),
each take is trimmed (short fade-out), levelled (peak -1 dBFS; clips of 0.4 s or more no louder than -14 LUFS),
candidates go to assets-src/audio/m5/candidates/<slot>/, every take of the DEFAULT candidate to assets-src/audio/m5/final/<key>_<n>.wav,
and every number to assets-src/audio/m5/measurements.json. A candidate whose design is a LIST is a composite: [(design, delay_s), ...]
rendered separately and mixed with ffmpeg (used for the chain-snap-then-thud defeat). Nothing here is heard; every number is a measurement."""
import json, os, subprocess, sys, shutil
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from measure import measure
import numpy as np
from m4_build import EARSHOT
from _wav import load, db, lufs

def trim_level(src, dst, maxlen, loop, riser=False):
    """As m4_build.trim_level, plus: lead silence under -45 dB removed, and a longer fade-out (60 ms under 0.5 s, 150 ms from 0.5 s) so a
    cut tail does not end at full level; a riser (wind-up) keeps a 30 ms fade because it is meant to end at its loudest, at the strike."""
    tmp0 = dst + ".lead.wav"
    run(["ffmpeg", "-y", "-v", "error", "-i", src, "-af", "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.004", "-c:a", "pcm_s16le", tmp0])
    x, r = load(tmp0); L = len(x) / r
    t = L if (maxlen is None or L <= maxlen) else maxlen
    fo = 0.03 if riser else (0.15 if t >= 0.5 else 0.06)
    fo = min(fo, t / 3)
    flt = ["afade=t=in:st=0:d=0.002", "afade=t=out:st=%.4f:d=%.4f" % (max(0, t - fo), fo)]
    tmp = dst + ".tmp.wav"
    run(["ffmpeg", "-y", "-v", "error", "-i", tmp0, "-t", "%.4f" % t, "-af", ",".join(flt), "-ac", "2", "-c:a", "pcm_s16le", tmp])
    x2, _ = load(tmp); pk = float(db(np.max(np.abs(x2))))
    gain = -1.0 - pk
    if t >= 0.4: gain = min(gain, -14.0 - lufs(tmp))
    if pk + gain > -0.5: gain = -1.0 - pk
    run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-af", "volume=%.3fdB" % gain, "-c:a", "pcm_s16le", dst])
    os.remove(tmp); os.remove(tmp0)


ROOT = os.path.join("assets-src", "audio", "m5"); RAW = os.path.join(ROOT, "_raw")

def S(order, key, group, event, cands, n=1, maxlen=None, ask="", default="A"):
    return dict(order=order, key=key, group=group, event=event, cands=cands, n=n, maxlen=maxlen, ask=ask, default=default)

SLOTS = [
  # ---- fight back (m5-design 1.7) ----
  S(1, "windup_swing", "Gameplay", "Boss wind-up cue, swinging bodies (types 1, 3, 5): plays from windupAt, speed fitted to the wind-up", [("A", "rise/tension", "earshot rise/tension"), ("B", "swing/heavy", "earshot swing/heavy"), ("C", "whoosh/low", "earshot whoosh/low")], n=1, maxlen=1.0, ask="Which one says 'it is winding up, get ready to let go'? Rising is the idea; it must not sound like a reward."),
  S(2, "windup_pull", "Gameplay", "Boss wind-up cue, stretching bodies (type 2)", [("A", "zip_tie/pull", "earshot zip_tie/pull, cut to 1.0 s")], n=1, maxlen=1.0),
  S(3, "windup_heavy", "Gameplay", "Boss wind-up cue, heavy bodies (type 4)", [("A", "rise/reverse", "earshot rise/reverse")], n=1, maxlen=1.0),
  S(4, "windup_flap", "Gameplay", "Boss wind-up cue, winged and light bodies (types 6, 7)", [("A", "wings/flap", "earshot wings/flap, cut to 1.0 s")], n=1, maxlen=1.0),
  S(5, "chain_rattle", "Gameplay", "Bag Brute wind-up: the chain rattles as it swings back", [("A", "chain/rattle", "earshot chain/rattle, cut to 0.9 s")], n=2, maxlen=0.9),
  S(6, "counter_sting", "Gameplay", "Fight.Attack countered: a counter lands, the boss is staggered (with the COUNTER! pop)", [("A", "clash/sword", "earshot clash/sword"), ("B", "shield/block", "earshot shield/block"), ("C", "hit/crit", "earshot hit/crit")], n=2, maxlen=0.5, ask="Which one says 'you beat its attack' (a clean parry, not a punch)?"),
  S(7, "strike_hit", "Gameplay", "Fight.Attack hit: the boss's strike lands on the player (plays with the heart break; the red edge flash)", [("A", "hurt/thud", "earshot hurt/thud"), ("B", "punch/body", "earshot punch/body"), ("C", "hit/metal", "earshot hit/metal")], n=2, maxlen=0.35, ask="Which one is 'it got me' without being scary (a toy boss)?"),
  S(8, "heart_break", "Gameplay", "A heart lost to a strike (replaces heart_lost for the fight-back hit; hearts left 2 or more)", [("A", "bulb/burst", "earshot bulb/burst"), ("B", "glass/break", "earshot glass/break, cut to 0.4 s"), ("C", "ice/crack", "earshot ice/crack")], n=2, maxlen=0.4, ask="Which one is a heart 'cracking' (short, not a shatter that startles)?"),
  S(9, "heart_last", "Gameplay", "The last heart lost (fight lost follows 0.05 s later, as in M4)", [("A", "power_down/fall", "earshot power_down/fall, cut to 0.6 s")], n=1, maxlen=0.6),
  S(10, "stagger", "Gameplay", "Boss staggered after a counter (the step back and fists dropped, 0.4 s)", [("A", "jump/spring", "earshot jump/spring"), ("B", "toy/squeak", "earshot toy/squeak"), ("C", "hit/slap", "earshot hit/slap")], n=2, maxlen=0.8, ask="Which one is a toy boss reeling back after you beat its attack?"),
  S(11, "dodge", "Gameplay", "ATTACK.MODE = dodge only: a strike dodged (fallback mode; silent in counter mode)", [("A", "swish/fast", "earshot swish/fast")], n=1, maxlen=0.5),
  # ---- rewards ----
  S(21, "streak_day7", "Gameplay", "Day 7 claimed (the Epic boss to the crate): bigger than the daily claim", [("A", "win/fanfare", "earshot win/fanfare"), ("B", "level_up/fanfare", "earshot level_up/fanfare"), ("C", "logo/bloom", "earshot logo/bloom")], n=1, maxlen=1.6, ask="Which one is the big 'week done' moment?"),
  S(22, "group_claim", "Gameplay", "Group reward claimed", [("A", "checkpoint/chime", "earshot checkpoint/chime")], n=1, maxlen=0.8),
  S(23, "invite_reward", "Gameplay", "Invite reward received (friend joined and placed a boss; inviter credited)", [("A", "heal/chime", "earshot heal/chime")], n=1, maxlen=0.8),
  S(24, "boost_start", "Gameplay", "A timed boost starts (2x Power or 2x Cash chip appears)", [("A", "power_up/synth", "earshot power_up/synth, cut to 1.1 s")], n=1, maxlen=1.1),
  S(25, "boost_end", "Gameplay", "A timed boost ends (chip leaves)", [("A", "power_down/synth", "earshot power_down/synth, cut to 0.5 s")], n=1, maxlen=0.5),
  # ---- tutorial ----
  S(31, "tut_done", "Gameplay", "Tutorial complete (T14): reward $100 + 2x Power 10 min", [("A", "level_up/fanfare", "earshot level_up/fanfare"), ("B", "success/triad", "earshot success/triad"), ("C", "logo/motif", "earshot logo/motif")], n=1, maxlen=1.4, ask="Which one is 'you finished the lesson'? Plays once per profile."),
  S(20, "chest_shake", "UI", "Daily claim: the chest card shakes before it opens (Kit chest_shake)", [("A", "rumble/quake", "earshot rumble/quake, cut to 0.5 s"), ("B", "keys/jingle", "earshot keys/jingle, cut to 0.5 s")], n=1, maxlen=0.5, ask="Which one is a chest rattling before it opens?"),
  S(21, "chest_open", "Gameplay", "Daily claim, days 1 to 6: the chest opens and the reward flies to the cash (Kit chest_open)", [("A", "chest/open", "earshot chest/open"), ("B", "gem/sparkle", "earshot gem/sparkle"), ("C", "power_up/rise", "earshot power_up/rise")], n=1, maxlen=0.9, ask="Which one is a happy 'daily gift' that stays pleasant once a day?"),
  S(26, "ui_stamp", "UI", "CLAIMED / OWNED / MAX stamp slams onto a card (Kit stamp)", [("A", "stamp/press", "earshot stamp/press")], n=1, maxlen=0.3),
  S(27, "reward_card", "Gameplay", "Kit.celebrate opens: the reward card moment", [("A", "success/click", "earshot success/click"), ("B", "like/twinkle", "earshot like/twinkle, cut to 0.7 s"), ("C", "note/glockenspiel", "earshot note/glockenspiel, cut to 0.7 s")], n=1, maxlen=0.7, ask="Which one is a bright 'you got something' without repeating the cash sounds?"),
  S(28, "reveal_sting", "Gameplay", "Rarity reveal slam; plays one tone step higher per tier above Rare (speed x1.059 per step)", [("A", "slam/title", "earshot slam/title"), ("B", "stab/chord", "earshot stab/chord"), ("C", "note/tubular_bell", "earshot note/tubular_bell, cut to 0.9 s")], n=1, maxlen=0.9, ask="Which one is the 'new boss revealed' slam?"),
  S(29, "rebirth_sting", "Gameplay", "The rebirth card (music is already ducked to 0 under rebirth, so this plays alone)", [("A", "swell/gong", "earshot swell/gong, cut to 2.5 s"), ("B", "riser/tone", "earshot riser/tone, cut to 2.5 s"), ("C", "logo/duo", "earshot logo/duo")], n=1, maxlen=2.5, ask="Which one is a big fresh-start moment?"),
  # ---- tutorial ----
  S(30, "tut_step", "UI", "Tutorial strip: the line changes to the next step (Kit tut_step). A step done is ui_pop", [("A", "tock/glass", "earshot tock/glass"), ("B", "note/celesta", "earshot note/celesta, cut to 0.5 s"), ("C", "note/kalimba", "earshot note/kalimba, cut to 0.5 s")], n=1, maxlen=0.5, ask="Which one is a small 'next' tick (14 times in a first session, so it must stay light)?"),
  # ---- fun layer (m5-fun-ui.md section 5 keys) ----
  S(60, "ui_pop", "UI", "Kit pop: a bar full, a button turning affordable, a pip filling, and the tutorial's step done", [("A", "like/pop", "earshot like/pop"), ("B", "tock/wood", "earshot tock/wood"), ("C", "note/marimba", "earshot note/marimba, cut to 0.3 s")], n=1, maxlen=0.3, ask="Which one is a small happy pop?"),
  S(61, "ui_tab", "UI", "Kit tab: a tab change", [("A", "click/tink", "earshot click/tink")], n=1, maxlen=0.15),
  S(62, "ui_count", "UI", "Kit tick: one step of a non-cash count-up (at most 6 a roll; wiring steps the speed up 4 % per tick)", [("A", "tick/soft", "earshot tick/soft"), ("B", "dial/click", "earshot dial/click, cut to 0.2 s"), ("C", "tick/wood", "earshot tick/wood")], n=1, maxlen=0.2, ask="Which one is one tick of a number counting up?"),
  S(63, "ui_badge", "UI", "Kit badge: a red '!' appears on a tile (at most one per 2 s; none in the tutorial)", [("A", "pop/soft", "earshot pop/soft")], n=1, maxlen=0.15),
  # ---- zone pop-up ----
  S(40, "zone_first", "Events", "Zone card, first time in a zone (4 s card)", [("A", "startup/rise", "earshot startup/rise, cut to 1.3 s"), ("B", "sting/reveal", "earshot sting/reveal"), ("C", "secret/reveal", "earshot secret/reveal")], n=1, maxlen=1.3, ask="Which one says 'new place' without sounding like a reward?"),
  S(41, "zone_repeat", "Events", "Zone banner, later visits (2 s banner)", [("A", "notify/pop", "earshot notify/pop")], n=1, maxlen=0.4),
  # ---- bag boss ----
  S(50, "bagboss_thud", "Gameplay", "Bag Brute hit: a thump (leather, heavier than the bag tiers)", [("A", "thump/book", "earshot thump/book"), ("B", "thump/appear", "earshot thump/appear"), ("C", "bag/drop", "earshot bag/drop")], n=3, maxlen=0.3, ask="Which one is a boxing bag taking a hit?"),
  S(51, "bagboss_defeat", "Gameplay", "Bag Brute defeated: the chain snaps, the bag thuds down and flops",
    [("A", [("chain/rattle", 0.0), ("heavy_drop/floor", 0.30)], "composite: earshot chain/rattle then heavy_drop/floor at 0.30 s"),
     ("B", [("metal/drop", 0.0), ("bag/drop", 0.25)], "composite: earshot metal/drop then bag/drop at 0.25 s"),
     ("C", "heavy_drop/floor", "earshot heavy_drop/floor alone")], n=1, maxlen=1.8, ask="Which one is 'the chain snaps and it drops'?"),
  # ---- UI fun layer (m5-fun-ui.md did not exist at this task; keys defined here) ----
]
SLOTS.sort(key=lambda s: s["order"])

def run(cmd): subprocess.check_call(cmd)

def parts(design):
    return design if isinstance(design, list) else [(design, 0.0)]

def main():
    os.makedirs(RAW, exist_ok=True)
    spec = {"format": "wav", "sounds": []}; seed = 500
    for s in SLOTS:
        for (lt, design, note) in s["cands"]:
            for pi, (d, _) in enumerate(parts(design)):
                seed += 1
                spec["sounds"].append({"name": "%s__%s_p%d" % (s["key"], lt, pi), "sound": d, "n": s["n"], "seed": seed})
    json.dump(spec, open(os.path.join(RAW, "spec.json"), "w"), indent=1)
    run([EARSHOT, "make", "--spec", os.path.join(RAW, "spec.json"), "-o", os.path.join(RAW, "out")])
    meas = {}
    cdir = os.path.join(ROOT, "candidates"); fdir = os.path.join(ROOT, "final")
    keep = os.path.join(cdir, "000 now_in_game")  # written by m5_nowpage.py; survives a rebuild
    for d in (fdir,): shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    os.makedirs(cdir, exist_ok=True)
    for name in os.listdir(cdir):
        p = os.path.join(cdir, name)
        if os.path.isdir(p) and not name.startswith("000"): shutil.rmtree(p)
    for s in SLOTS:
        slot_dir = os.path.join(cdir, "%02d %s" % (s["order"], s["key"])); os.makedirs(slot_dir)
        meta = {"event": s["event"], "feel": "group %s" % s["group"], "question": s["ask"] or "Default is marked; say only if you want another.", "candidates": []}
        for (lt, design, note) in s["cands"]:
            ps = parts(design)
            for k in range(1, s["n"] + 1):
                def raw(pi): return os.path.join(RAW, "out", "%s__%s_p%d" % (s["key"], lt, pi) + ("_%d.wav" % k if s["n"] > 1 else ".wav"))
                dst = os.path.join(slot_dir, "%s_%d.wav" % (lt.lower(), k))
                if len(ps) == 1: src = raw(0)
                else:
                    src = dst + ".mix.wav"
                    inputs = []; fc = []
                    for pi, (d, delay) in enumerate(ps):
                        inputs += ["-i", raw(pi)]; ms = int(delay * 1000)
                        fc.append("[%d]adelay=%d|%d[a%d]" % (pi, ms, ms, pi))
                    fc.append("".join("[a%d]" % i for i in range(len(ps))) + "amix=inputs=%d:normalize=0[o]" % len(ps))
                    run(["ffmpeg", "-y", "-v", "error"] + inputs + ["-filter_complex", ";".join(fc), "-map", "[o]", "-ac", "2", "-c:a", "pcm_s16le", src])
                trim_level(src, dst, s["maxlen"], False, riser=s["key"].startswith("windup_"))
                if len(ps) > 1: os.remove(src)
                m = measure(dst); meas["%s/%s_%d" % (s["key"], lt, k)] = m
                if lt == s["default"]:
                    shutil.copy(dst, os.path.join(fdir, "%s_%d.wav" % (s["key"], k))); meas["final/%s_%d" % (s["key"], k)] = m
            m1 = meas["%s/%s_1" % (s["key"], lt)]
            meta["candidates"].append({"label": lt, "file": "%s_1.wav" % lt.lower(), "source": note + (" [DEFAULT]" if lt == s["default"] else ""),
                "length": "%.2f s" % m1["length_s"], "notes": "%d take(s); peak %.1f dBFS at %.3f s; LUFS %s; lead %.0f ms; tail %s" % (s["n"], m1["peak_dbfs"], m1["peak_at_s"], m1["lufs_integrated"], m1["lead_to_-30dB_under_loudest_5ms_s"] * 1000, "CUT" if m1["tail_cut_hard"] else "clean")})
        json.dump(meta, open(os.path.join(slot_dir, "candidates.json"), "w"), indent=1)
    json.dump(meas, open(os.path.join(ROOT, "measurements.json"), "w"), indent=1)
    print("slots", len(SLOTS), "files", len(meas))

if __name__ == "__main__": main()
