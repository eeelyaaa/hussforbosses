"""m75_build.py (M75-SM, audio-specialist, 2026-12-02): the M7.5 (Zone 7, Dino Studs) sound additions, same pipeline as m5_build.py / m7_build.py
(earshot learned designs -> trim -> level -> candidates/<slot>/ + final/<key>_<n>.wav of the DEFAULT + measurements.json), plus loops and risers.
Run from the game repo root: C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/python.exe tools/audio/m75_build.py
Nothing here is heard: every number is a measurement. Output: assets-src/audio/m75/."""
import os, sys, json, shutil, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import m5_build as B
from m5_build import S, run, parts
from measure import measure
from m4_build import EARSHOT
from _wav import load, db, lufs
import numpy as np

_rm = os.remove
def _retry_remove(p):  # Windows: a scanner can hold a fresh file for a moment
    for i in range(20):
        try: return _rm(p)
        except PermissionError: time.sleep(0.25)
    return _rm(p)
os.remove = _retry_remove
ROOT = os.path.join("assets-src", "audio", "m75"); RAW = os.path.join(ROOT, "_raw")

def sl(order, key, group, event, cands, n=1, maxlen=None, ask="", loop=False, dur=None, riser=False, periodic=False):
    d = S(order, key, group, event, cands, n=n, maxlen=maxlen, ask=ask); d.update(loop=loop, dur=dur, riser=riser, periodic=periodic); return d

SLOTS = sorted([
  sl(1, "bed_z7", "Ambience", "Zone 7 ambience bed: a lost valley (2D loop, crossfaded 1.5 s like bed_z1..z6)",
     [("A", "jungle/night", "earshot jungle/night (insects and frogs), seamless loop"), ("B", "forest/morning", "earshot forest/morning (birds), seamless loop"), ("C", "wind/trees", "earshot wind/trees (the zone 1 character, for contrast), seamless loop")],
     loop=True, dur=30, ask="Which one is 'a lost valley behind the wall'? A is bugs and frogs, B is birds, C is the same wind as zone 1."),
  sl(2, "gate7_open", "Gameplay", "Gate 7: the end wall cracks and opens (3D at the wall, heard to 160 studs)",
     [("A", [("rumble/quake", 0.0), ("break/rock", 0.45)], "composite: rumble/quake then break/rock at 0.45 s, cut to 2.4 s"), ("B", [("sub_drop/long", 0.0), ("break/rock", 0.30)], "composite: sub_drop/long then break/rock at 0.30 s, cut to 2.4 s"), ("C", "break/rock", "earshot break/rock alone")],
     maxlen=2.4, ask="Which one is 'a big wall cracks open'?"),
  sl(3, "stomp_warn", "Gameplay", "Big Stomp, the shadow grows for 0.9 s on a footprint pad (3D at the pad, heard to 80 studs); ends at its loudest, at the foot",
     [("A", "sub/swell", "earshot sub/swell, cut to 0.9 s"), ("B", "swell/air", "earshot swell/air, cut to 0.9 s"), ("C", "whoosh/low", "earshot whoosh/low, cut to 0.9 s")],
     maxlen=0.9, riser=True, ask="Which one says 'something heavy is about to land here' (it only has to be a clear warning, never loud)?"),
  sl(4, "stomp_foot", "Gameplay", "Big Stomp, the foot comes down (0.5 s; 3D at the pad, heard to 100 studs; 2 takes, never the same twice)",
     [("A", "boom/deep", "earshot boom/deep"), ("B", "land/heavy", "earshot land/heavy, cut to 0.6 s"), ("C", [("land/heavy", 0.0), ("break/rock", 0.05)], "composite: land/heavy with break/rock (grit) at 0.05 s, cut to 0.7 s")],
     n=2, maxlen=0.7, ask="Which one is a giant foot (it plays three times, 1.2 s apart, every 3.6 s: does it get tiring)?"),
  sl(5, "stampede_start", "Gameplay", "Stampede starts: a pack of three small raptors joins you on pickup in zone 7 (2D own, 1.3 s)",
     [("A", [("step/gravel", 0.0), ("step/gravel", 0.11), ("step/gravel", 0.23), ("step/gravel", 0.34), ("step/gravel", 0.47), ("dog/small", 0.55)], "composite: five step/gravel run then a dog/small yip at 0.55 s"),
      ("B", "horse/trot", "earshot horse/trot, cut to 1.3 s"), ("C", [("whoosh/pass", 0.0), ("dog/small", 0.25), ("dog/small", 0.5)], "composite: whoosh/pass then two dog/small yips")],
     maxlen=1.3, ask="Which one is 'a little pack runs up and joins you'?"),
  sl(6, "stampede_loop", "Gameplay", "Stampede, while it runs: the pack's feet under you (2D own; a short periodic loop, 8 ms fades at the seam; stops at once at the first hit)",
     [("A", "horse/trot", "earshot horse/trot as rendered, looped by Sound.Looped (seam is 8 ms fades)"), ("B", "step/pebbles", "earshot step/pebbles as rendered, looped"),
      ("C", [("step/gravel", 0.19 * i) for i in range(16)], "composite: sixteen step/gravel 190 ms apart (a steady run), 3.0 s, looped")],
     periodic=True, ask="Which one is a pack running beside you, low enough to sit under the music for 45 s (the loop point is the thing to listen for)?"),
  sl(7, "stampede_scatter", "Gameplay", "Stampede ends: the first hazard hit scatters the pack, PACK LOST (2D own, 0.9 s; the hit itself is hazard_hit)",
     [("A", [("dog/small", 0.0), ("dog/small", 0.13), ("toy/squeak", 0.22)], "composite: two dog/small yelps then toy/squeak at 0.22 s"), ("B", [("toy/squeak", 0.0), ("whoosh/pass", 0.05)], "composite: toy/squeak then whoosh/pass"), ("C", [("pop/pluck", 0.0), ("pop/bubble", 0.10), ("pop/bubble", 0.21)], "composite: three soft pops, a cartoon scatter")],
     maxlen=0.9, ask="Which one is 'the pack scatters' (it should be a little sad but never a boo)?"),
  sl(8, "voice_z7", "Gameplay", "Zone 7 creature voice: call, grunt, defeat, gloat by speed and volume (3D at the creature; 3 takes; same scheme as voice_z1..6)",
     [("A", "duck/quack", "earshot duck/quack, cut to 0.5 s"), ("B", "bear/growl", "earshot bear/growl, cut to 0.5 s"), ("C", "monkey/screech", "earshot monkey/screech, cut to 0.5 s")],
     n=3, maxlen=0.5, ask="Which one is a toy dinosaur's voice (A is a honk, B a low growl, C a screech)?"),
  sl(9, "element_z7", "Gameplay", "Zone 7 element layer on a signature impact (0.15 s, 3D at the creature; 2 takes)",
     [("A", "break/rock", "earshot break/rock, cut to 0.15 s"), ("B", "knock/hollow", "earshot knock/hollow, cut to 0.15 s (a bone clack)"), ("C", "tick/wood", "earshot tick/wood")],
     n=2, maxlen=0.15, ask="Which one is a stone or bone click under a creature's hit?"),
  sl(10, "rex_collapse", "Gameplay", "Rumble Rex defeated: it falls apart into a pile of bricks and one glove waves (3D at the creature, heard to 120 studs, 2.0 s)",
     [("A", [("break/rock", 0.0), ("break/crate", 0.25), ("knock/hollow", 0.60), ("knock/hollow", 0.74), ("toy/squeak", 1.25)], "composite: break/rock, break/crate at 0.25 s, two knocks, toy/squeak (the waving glove) at 1.25 s"),
      ("B", [("break/crate", 0.0), ("dice/roll", 0.20)], "composite: break/crate then dice/roll at 0.20 s (bricks tumbling)"), ("C", [("impact/car", 0.0), ("break/rock", 0.20), ("chips/stack", 0.50)], "composite: impact/car, break/rock at 0.20 s, chips/stack at 0.50 s (bricks clacking into a pile)")],
     maxlen=2.0, ask="Which one is 'it falls apart into a neat pile' (A ends with a small squeak for the waving glove)?"),
  sl(11, "panda_scary", "Gameplay", "Rascal Ringtail's Big Scary: rears up, wobbles, tips over, springs up (3D at the panda, heard to 60 studs, about every 14 s; 1.3 s)",
     [("A", [("swoosh/in", 0.0), ("toy/squeak", 0.45), ("toy/squeak", 0.62), ("land/soft", 0.95)], "composite: swoosh/in, two toy/squeak, land/soft at 0.95 s"), ("B", [("mouse/squeak", 0.0), ("land/soft", 0.70), ("pop/pluck", 1.0)], "composite: mouse/squeak, land/soft at 0.70 s, pop/pluck at 1.0 s"), ("C", [("whoosh/soft", 0.0), ("jump/spring", 0.35), ("land/soft", 0.85)], "composite: whoosh/soft, jump/spring at 0.35 s, land/soft at 0.85 s")],
     maxlen=1.3, ask="Which one is a small proud animal rearing up, wobbling and tipping over?"),
  sl(12, "panda_dash", "Gameplay", "Rascal Ringtail dashes to a pad (and again back): played once per dash, 3D at the panda, 0.6 s",
     [("A", "whoosh/fast", "earshot whoosh/fast"), ("B", [("step/leaves", 0.0), ("step/leaves", 0.08), ("step/leaves", 0.16), ("whoosh/soft", 0.05)], "composite: three step/leaves and a whoosh/soft"), ("C", "send/swoosh", "earshot send/swoosh")],
     maxlen=0.6, ask="Which one is a small animal dashing on all fours?"),
  sl(13, "panda_slap", "Gameplay", "Rascal Ringtail slaps the pad with a mitt, the cash pops to its owner (3D at the pad, 0.4 s; the owner's cash is cash_collect, reused)",
     [("A", "hit/slap", "earshot hit/slap"), ("B", [("hit/slap", 0.0), ("pop/bubble", 0.08)], "composite: hit/slap then pop/bubble at 0.08 s"), ("C", "slapstick/crack", "earshot slapstick/crack")],
     maxlen=0.4, ask="Which one is a boxing mitt slapping a pad?"),
  sl(14, "thud_bag7", "Gameplay", "Bag 7 (Strength 31 to 35) thud on each landed beat of the own player (2D own; 2 takes; the tier before it, thud_bag6, was never uploaded)",
     [("A", [("boom/deep", 0.0), ("hit/wood", 0.02)], "composite: boom/deep with hit/wood (a dry fossil knock) at 0.02 s, cut to 0.45 s"), ("B", "timpani/hit", "earshot timpani/hit, cut to 0.45 s"), ("C", "land/heavy", "earshot land/heavy, cut to 0.45 s")],
     n=2, maxlen=0.45, ask="Which one is the heaviest, driest thud of the bags?"),
  sl(15, "sig_rattle", "Gameplay", "Spike Stego's plates rattle down its back before the tail whip (nice-to-have; 3D at the creature, 0.8 s)",
     [("A", [("knock/hollow", 0.0), ("knock/hollow", 0.07), ("knock/hollow", 0.14), ("knock/hollow", 0.21), ("knock/hollow", 0.28), ("knock/hollow", 0.35)], "composite: six knock/hollow 70 ms apart (dominoes)"), ("B", "chain/rattle", "earshot chain/rattle, cut to 0.8 s"), ("C", "snake/rattle", "earshot snake/rattle, cut to 0.8 s")],
     maxlen=0.8, ask="Which one is plates rattling down a back like dominoes?"),
], key=lambda s: s["order"])

def trim_level(src, dst, s):
    maxlen, loop, riser = s["maxlen"], s["loop"], s["riser"]
    tmp0 = dst + ".lead.wav"
    if s.get("periodic"):
        tmp = dst + ".tmp.wav"; run(["ffmpeg", "-y", "-v", "error", "-i", src, "-ac", "2", "-c:a", "pcm_s16le", tmp0])
        x, r = load(tmp0); L = len(x) / r
        run(["ffmpeg", "-y", "-v", "error", "-i", tmp0, "-af", "afade=t=in:st=0:d=0.008,afade=t=out:st=%.4f:d=0.008" % (L - 0.008), "-c:a", "pcm_s16le", tmp])
        x2, _ = load(tmp); pk = float(db(np.max(np.abs(x2)))); gain = min(-24.0 - lufs(tmp), -1.0 - pk)
        run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-af", "volume=%.3fdB" % gain, "-c:a", "pcm_s16le", dst]); os.remove(tmp); os.remove(tmp0); return
    if loop:
        run(["ffmpeg", "-y", "-v", "error", "-i", src, "-ac", "2", "-c:a", "pcm_s16le", tmp0])
    else:
        run(["ffmpeg", "-y", "-v", "error", "-i", src, "-af", "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.004", "-c:a", "pcm_s16le", tmp0])
    x, r = load(tmp0); L = len(x) / r
    t = L if (maxlen is None or loop or L <= maxlen) else maxlen
    tmp = dst + ".tmp.wav"
    if loop:
        run(["ffmpeg", "-y", "-v", "error", "-i", tmp0, "-t", "%.4f" % t, "-ac", "2", "-c:a", "pcm_s16le", tmp])
    else:
        fo = 0.03 if riser else (0.15 if t >= 0.5 else 0.06); fo = min(fo, t / 3)
        run(["ffmpeg", "-y", "-v", "error", "-i", tmp0, "-t", "%.4f" % t, "-af", "afade=t=in:st=0:d=0.002,afade=t=out:st=%.4f:d=%.4f" % (max(0, t - fo), fo), "-ac", "2", "-c:a", "pcm_s16le", tmp])
    x2, _ = load(tmp); pk = float(db(np.max(np.abs(x2))))
    if loop:
        gain = (-22.0 if s["key"].startswith("bed_") else -24.0) - lufs(tmp)  # beds -22 LUFS (M4); the stampede loop sits 2 LU under
    else:
        gain = -1.0 - pk
        if t >= 0.4: gain = min(gain, -14.0 - lufs(tmp))
    if pk + gain > -0.5: gain = -1.0 - pk
    run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-af", "volume=%.3fdB" % gain, "-c:a", "pcm_s16le", dst])
    os.remove(tmp); os.remove(tmp0)

def main():
    os.makedirs(RAW, exist_ok=True)
    spec = {"format": "wav", "sounds": []}; seed = 750
    for s in SLOTS:
        for (lt, design, note) in s["cands"]:
            for pi, (d, _) in enumerate(parts(design)):
                seed += 1
                e = {"name": "%s__%s_p%d" % (s["key"], lt, pi), "sound": d, "n": s["n"], "seed": seed}
                if s["loop"]: e.update(dur=s["dur"], loop=True)
                spec["sounds"].append(e)
    json.dump(spec, open(os.path.join(RAW, "spec.json"), "w"), indent=1)
    run([EARSHOT, "make", "--spec", os.path.join(RAW, "spec.json"), "-o", os.path.join(RAW, "out")])
    meas = {}; cdir = os.path.join(ROOT, "candidates"); fdir = os.path.join(ROOT, "final")
    for d in (cdir, fdir): shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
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
                    src = dst + ".mix.wav"; inputs = []; fc = []
                    for pi, (d, delay) in enumerate(ps):
                        inputs += ["-i", raw(pi)]; ms = int(delay * 1000)
                        fc.append("[%d]adelay=%d|%d[a%d]" % (pi, ms, ms, pi))
                    fc.append("".join("[a%d]" % i for i in range(len(ps))) + "amix=inputs=%d:normalize=0:duration=longest[o]" % len(ps))
                    run(["ffmpeg", "-y", "-v", "error"] + inputs + ["-filter_complex", ";".join(fc), "-map", "[o]", "-ac", "2", "-c:a", "pcm_s16le", src])
                trim_level(src, dst, s)
                if len(ps) > 1: os.remove(src)
                m = measure(dst); meas["%s/%s_%d" % (s["key"], lt, k)] = m
                if lt == "A":
                    shutil.copy(dst, os.path.join(fdir, "%s_%d.wav" % (s["key"], k))); meas["final/%s_%d" % (s["key"], k)] = m
            m1 = meas["%s/%s_1" % (s["key"], lt)]
            meta["candidates"].append({"label": lt, "file": "%s_1.wav" % lt.lower(), "source": note + (" [DEFAULT]" if lt == "A" else ""),
                "length": "%.2f s" % m1["length_s"], "notes": "%d take(s); peak %.1f dBFS at %.3f s; LUFS %s; lead %.0f ms; tail %s" % (s["n"], m1["peak_dbfs"], m1["peak_at_s"], m1["lufs_integrated"], m1["lead_to_-30dB_under_loudest_5ms_s"] * 1000, "CUT" if m1["tail_cut_hard"] else "faded")})
        json.dump(meta, open(os.path.join(slot_dir, "candidates.json"), "w"), indent=1)
    json.dump(meas, open(os.path.join(ROOT, "measurements.json"), "w"), indent=1)
    print("slots", len(SLOTS), "files", len(meas))

if __name__ == "__main__": main()
