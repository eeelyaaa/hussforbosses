"""m7_build.py (M7 W2, audio-specialist audio-m7w2, 2026-12-02): the M7 part-one sound additions, same pipeline as m5_build.py
(earshot learned designs -> trim -> level -> candidates/<slot>/ + final/<key>_<n>.wav of the DEFAULT + measurements.json).
Run from the game repo root: C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/python.exe tools/audio/m7_build.py
Nothing here is heard: every number is a measurement. Output: assets-src/audio/m7/."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import m5_build as B
S = B.S
import time
_rm = os.remove
def _retry_remove(p):  # Windows: a scanner can hold a fresh file for a moment (PermissionError 32)
    for i in range(20):
        try: return _rm(p)
        except PermissionError: time.sleep(0.25)
    return _rm(p)
os.remove = _retry_remove
B.ROOT = os.path.join("assets-src", "audio", "m7"); B.RAW = os.path.join(B.ROOT, "_raw")
B.SLOTS[:] = sorted([
  S(1, "giant_rumble", "Events", "giantSoon in the hub and zone 1: the 60 s warning rumble (the Feel row plays it three times over 1.2 s)",
    [("A", "rumble/quake", "earshot rumble/quake, cut to 1.8 s"), ("B", "sub/swell", "earshot sub/swell, cut to 1.8 s"), ("C", "thunder/distant", "earshot thunder/distant, cut to 1.8 s")], n=1, maxlen=1.8,
    ask="Which one is 'something huge is coming', felt more than heard (it repeats three times quickly, so it must not be a tune)?"),
  S(2, "giant_climb", "Gameplay", "Arrival, 0 to 1.6 s: the giant hauls itself over the far wall hand over hand (3D at the giant)",
    [("A", [("slide/sweep", 0.0), ("slide/sweep", 0.40), ("slide/sweep", 0.80), ("thump/door", 1.15)], "composite: three earshot slide/sweep scrapes then a thump/door lean"),
     ("B", "rise/breath", "earshot rise/breath (a reversed breath swelling)"), ("C", "riser/dark", "earshot riser/dark")], n=1, maxlen=1.5,
    ask="Which one is something big climbing over a wall (it ends just before the landing)?"),
  S(3, "giant_arrive", "Gameplay", "Arrival, the landing at 1.6 s: a huge thud (3D at the giant, heard to 160 studs)",
    [("A", "boom/wide", "earshot boom/wide (tam-tam over a bass drum), cut to 2.0 s"), ("B", "land/heavy", "earshot land/heavy"),
     ("C", [("land/heavy", 0.0), ("boom/deep", 0.04)], "composite: land/heavy with boom/deep under it")], n=1, maxlen=2.0,
    ask="Which one is the giant landing? It is the loudest sound in the game, so say if it is too much."),
  S(4, "giant_step", "Gameplay", "giantStep: each footfall within 80 studs (weight 4; 3D at the feet; 4 takes, never the same twice)",
    [("A", "boom/short", "earshot boom/short"), ("B", "hit/drop", "earshot hit/drop"), ("C", "land/heavy", "earshot land/heavy, cut to 0.5 s")], n=4, maxlen=0.5,
    ask="Which one is a giant's footstep (it repeats every second or two while it walks: does it get tiring)?"),
  S(5, "giant_slam", "Gameplay", "giantSlam: the two-fist slam lands in a fight (3D at the fists)",
    [("A", "impact/slam", "earshot impact/slam"), ("B", "pro_impact/deep", "earshot pro_impact/deep, cut to 1.0 s"), ("C", "hit/crit", "earshot hit/crit")], n=1, maxlen=1.0,
    ask="Which one is two fists hitting the ground? (The player's own hit is the weight-4 impact on top.)"),
  S(6, "giant_down", "Gameplay", "giantDown: the win, the giant topples onto its back (3D, heard to 120 studs)",
    [("A", [("land/heavy", 0.0), ("impact/car", 0.25), ("boom/deep", 0.6)], "composite: land/heavy, impact/car at 0.25 s, boom/deep at 0.6 s"),
     ("B", "boom/wide", "earshot boom/wide, cut to 2.2 s"), ("C", [("impact/suck", 0.0), ("pro_impact/deep", 0.55)], "composite: impact/suck then pro_impact/deep at 0.55 s")], n=1, maxlen=2.2,
    ask="Which one is a giant toppling over (a big crash, then it settles)?"),
  S(7, "giant_keep", "Gameplay", "giantKeep: the first win, it shrinks into a crate that flies to your plot (2D, own)",
    [("A", [("whoosh/pass", 0.0), ("like/pop", 0.5)], "composite: whoosh/pass then like/pop at 0.5 s"), ("B", [("swoosh/out", 0.0), ("pop/soft", 0.40)], "composite: swoosh/out then pop/soft at 0.40 s"),
     ("C", "send/lift", "earshot send/lift")], n=1, maxlen=1.3, ask="Which one is 'shrunk into a prize and sent to your base'?"),
  S(8, "giant_yawn", "Gameplay", "Hour end, first half: a big yawn before the leap (3D at the giant; the move starts it, the leap is 1.9 s later)",
    [("A", "yawn/person", "earshot yawn/person, cut to 1.8 s (the yawn move is 0 to 1.2 s, the leap at 1.9 s)"), ("B", "whoosh/deep", "earshot whoosh/deep (a long breath of air)")], n=1, maxlen=1.8,
    ask="Does A read as a yawn (it is the one yawn design earshot has, a person's)? B is only air."),
  S(9, "giant_leave", "Gameplay", "giantLeave: the leap away over the wall at the hour's end (3D, heard to 120 studs)",
    [("A", "whoosh_big/cape", "earshot whoosh_big/cape"), ("B", "whoosh/pass", "earshot whoosh/pass"), ("C", "swoosh/out", "earshot swoosh/out")], n=1, maxlen=1.4,
    ask="Which one is a giant leaping away?"),
  S(10, "giant_here", "Events", "giantHere: the Boss Hour start callout (2D, the whole server, with the banner)",
    [("A", "braam/swell", "earshot braam/swell, cut to 2.0 s"), ("B", "gong/hit", "earshot gong/hit, cut to 2.0 s"), ("C", "braam/brass", "earshot braam/brass, cut to 2.0 s")], n=1, maxlen=2.0,
    ask="Which one says 'the giant is here, go fight it' (it must be different from the Titan horn)?"),
  S(11, "giant_win", "Gameplay", "Giant win (Fight.State giant): the victory sting over the reveal; later wins play it a step higher per star (2D, own)",
    [("A", [("kick/deep", 0.0), ("success/fifth", 0.15)], "composite: kick/deep then success/fifth at 0.15 s"), ("B", "logo/bloom", "earshot logo/bloom, cut to 1.8 s"),
     ("C", [("tom/floor", 0.0), ("checkpoint/chime", 0.30)], "composite: tom/floor then checkpoint/chime at 0.30 s")], n=1, maxlen=1.8,
    ask="Which one is 'you beat the giant'? It must feel bigger than a normal boss win."),
  S(12, "meter_full", "Events", "meterFull: the Huss Meter fills, 2x Power for everyone (2D, the whole server)",
    [("A", "bell/shop", "earshot bell/shop, cut to 1.4 s"), ("B", [("riser/snatch", 0.0), ("bell/desk", 0.55)], "composite: riser/snatch then bell/desk at 0.55 s"), ("C", "note/fm_bell", "earshot note/fm_bell")], n=1, maxlen=1.4,
    ask="Which one is 'the meter is full, everyone gets a boost' (a bell, bright)?"),
  S(13, "underdog", "Events", "underdog: the UNDERDOG! callout (crowd ooh and a drum hit; 2D, the whole server)",
    [("A", [("tom/floor", 0.0), ("clap/group", 0.10), ("clap/group", 0.19)], "composite: tom/floor then two clap/group (no crowd voice)"), ("B", [("rim/shot", 0.0), ("crowd/cheer", 0.05)], "composite: rim/shot then crowd/cheer (the start of the cheer, a swell; cut to 1.4 s)"),
     ("C", [("kick/deep", 0.0), ("clap/group", 0.12)], "composite: kick/deep then clap/group")], n=1, maxlen=1.4,
    ask="Which one is 'someone beat the odds' (the crowd must not sound like booing)?"),
  S(14, "zone_ready", "Events", "zoneReady: 'ZONE n READY!' when Power first reaches a zone's threshold (2D, own)",
    [("A", "success/rise", "earshot success/rise"), ("B", "pickup/blip", "earshot pickup/blip"), ("C", "coin/bright", "earshot coin/bright")], n=1, maxlen=0.9,
    ask="Which one is a bright 'you can go to the next zone now'?"),
], key=lambda s: s["order"])
if __name__ == "__main__":
    B.main()
