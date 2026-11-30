"""m6_build.py (M6 AU-0, audio-specialist, 2026-11-29): boss-hit weight ladder, bag-hit chain layers, soft lane wind.
Run from the game repo root: C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/python.exe tools/audio/m6_build.py
earshot renders learned designs (3 takes each); composites are mixed with ffmpeg (low layer + body + debris); each take is lead-trimmed,
faded and levelled by m5_build.trim_level (peak -1 dBFS, 0.4 s or longer no louder than -14 LUFS). Weight differences are carried by the
in-game Volume, not by file level (see requirements/m6-sound-map.md). Candidates -> assets-src/audio/m6/candidates/<slot>/, default
take files -> assets-src/audio/m6/final/<finalname>_<n>.wav, numbers -> assets-src/audio/m6/measurements.json. Nothing is heard."""
import json, os, shutil, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from measure import measure
from m4_build import EARSHOT
from m5_build import trim_level, run, parts
import numpy as np
from _wav import load, db

ROOT = os.path.join("assets-src", "audio", "m6"); RAW = os.path.join(ROOT, "_raw")
def S(order, key, event, cands, n=3, maxlen=None, ask="", default="A", final=None):
    return dict(order=order, key=key, event=event, cands=cands, n=n, maxlen=maxlen, ask=ask, default=default, final=final or key)
SLOTS = [
  S(1, "hit_weight1", "A boss's hit on you, weight 1 (small): a body hit with a click and a short low thump", [
     ("A", [("hit/punch", 0.0), ("thump/book", 0.01)], "composite: earshot hit/punch + thump/book"),
     ("B", [("hit/drop", 0.0), ("knock/wood", 0.015)], "composite: earshot hit/drop + knock/wood")], maxlen=0.40,
     ask="Weight 1 is the smallest boss's hit. Does A or B read as a small solid thump (not glass)?"),
  S(2, "hit_weight2", "Weight 2 (medium): body + low layer + a little debris", default="B", cands=[
     ("A", [("hit/drop", 0.0), ("boom/short", 0.0), ("hit/wood", 0.03)], "composite: earshot hit/drop + boom/short + hit/wood (debris)"),
     ("B", [("impact/slam", 0.0), ("hit/punch", 0.0), ("knock/wood", 0.04)], "composite: earshot impact/slam + hit/punch + knock/wood")], maxlen=0.55),
  S(3, "hit_weight3", "Weight 3 (big, taller than you): deep low layer, body, rock debris", [
     ("A", [("boom/deep", 0.0), ("hit/drop", 0.0), ("cajon/bass", 0.0), ("break/rock", 0.05)], "composite: earshot boom/deep + hit/drop + cajon/bass + break/rock (debris)"),
     ("B", [("pro_impact/short", 0.0), ("hit/drop", 0.0), ("break/rock", 0.05)], "composite: earshot pro_impact/short + hit/drop + break/rock")], maxlen=0.90),
  S(4, "hit_weight4", "Weight 4 (huge / rare / Titan): sub impact, slam, door-slam body, long rock tail", [
     ("A", [("pro_impact/short", 0.0), ("slam/title", 0.0), ("boom/door", 0.0), ("kick/deep", 0.0), ("break/rock", 0.06)], "composite: earshot pro_impact/short + slam/title + boom/door + kick/deep + break/rock"),
     ("B", [("pro_impact/deep", 0.0), ("impact/car", 0.0), ("break/rock", 0.05)], "composite: earshot pro_impact/deep + impact/car + break/rock")], maxlen=1.20),
  S(5, "bag_hit_chain_1", "Bag hit layer for huss 1 of a chain: a small leather-slap accent on top of the bag thud", [
     ("A", "thump/soft", "earshot thump/soft")], n=1, maxlen=0.20, final="bag_hit_chain"),
  S(6, "bag_hit_chain_2", "Bag hit layer for huss 2: accent + a low thump", [
     ("A", [("thump/book", 0.0), ("hit/wood", 0.02)], "composite: earshot thump/book + hit/wood")], n=1, maxlen=0.30, final="bag_hit_chain"),
  S(7, "bag_hit_chain_3", "Bag hit layer for huss 3 (the end of a chain): the biggest, body + sub + knock", [
     ("A", [("boom/short", 0.0), ("hit/drop", 0.0), ("thump/door", 0.015)], "composite: earshot boom/short + hit/drop + thump/door")], n=1, maxlen=0.40, final="bag_hit_chain"),
]
# wind: (letter, earshot design, lowpass Hz, target LUFS, note)
WIND = [("A", None, None, None, "REUSE the uploaded M4 bed_z1 (earshot wind/trees) at Volume 0.05 (about -6 dB from today); no upload"),
        ("B", "wind/trees", 1300, -26.0, "earshot wind/trees, low-passed at 1.3 kHz, -26 LUFS (4 dB under the beds): a soft rustle, no whistle"),
        ("C", "wind/open", 800, -26.0, "earshot wind/open, low-passed at 800 Hz, -26 LUFS: a low, round breath of air")]

def main():
    os.makedirs(RAW, exist_ok=True)
    spec = {"format": "wav", "sounds": []}; seed = 900
    for s in SLOTS:
        for (lt, design, note) in s["cands"]:
            for pi, (d, _) in enumerate(parts(design)):
                seed += 1; spec["sounds"].append({"name": "%s__%s_p%d" % (s["key"], lt, pi), "sound": d, "n": s["n"], "seed": seed})
    for (lt, d, lp, lu, note) in WIND:
        if d: seed += 1; spec["sounds"].append({"name": "wind__%s" % lt, "sound": d, "dur": 24, "loop": True, "n": 1, "seed": seed})
    json.dump(spec, open(os.path.join(RAW, "spec.json"), "w"), indent=1)
    run([EARSHOT, "make", "--spec", os.path.join(RAW, "spec.json"), "-o", os.path.join(RAW, "out")])
    cdir = os.path.join(ROOT, "candidates"); fdir = os.path.join(ROOT, "final")
    for d in (fdir,): shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    os.makedirs(cdir, exist_ok=True)
    for name in os.listdir(cdir):
        p = os.path.join(cdir, name)
        if os.path.isdir(p) and not name.startswith("000"): shutil.rmtree(p)
    meas = {}
    for s in SLOTS:
        slot_dir = os.path.join(cdir, "%02d %s" % (s["order"], s["key"])); os.makedirs(slot_dir)
        meta = {"event": s["event"], "feel": "group Gameplay; Volume by weight (see sound map)", "question": s["ask"] or "Default is marked; say only if you want another.", "candidates": []}
        for (lt, design, note) in s["cands"]:
            ps = parts(design)
            for k in range(1, s["n"] + 1):
                def raw(pi): return os.path.join(RAW, "out", "%s__%s_p%d" % (s["key"], lt, pi) + ("_%d.wav" % k if s["n"] > 1 else ".wav"))
                dst = os.path.join(slot_dir, "%s_%d.wav" % (lt.lower(), k))
                if len(ps) == 1: src = raw(0)
                else:
                    src = dst + ".mix.wav"; inputs = []; fc = []
                    for pi, (d, delay) in enumerate(ps):
                        inputs += ["-i", raw(pi)]; ms = int(delay * 1000); fc.append("[%d]adelay=%d|%d[a%d]" % (pi, ms, ms, pi))
                    fc.append("".join("[a%d]" % i for i in range(len(ps))) + "amix=inputs=%d:normalize=0[o]" % len(ps))
                    run(["ffmpeg", "-y", "-v", "error"] + inputs + ["-filter_complex", ";".join(fc), "-map", "[o]", "-ac", "2", "-c:a", "pcm_s16le", src])
                trim_level(src, dst, s["maxlen"], False)
                if len(ps) > 1: os.remove(src)
                m = measure(dst); meas["%s/%s_%d" % (s["key"], lt, k)] = m
                if lt == s["default"]:
                    n_out = k if s["final"] == s["key"] else int(s["key"].rsplit("_", 1)[1])
                    shutil.copy(dst, os.path.join(fdir, "%s_%d.wav" % (s["final"], n_out))); meas["final/%s_%d" % (s["final"], n_out)] = m
            m1 = meas["%s/%s_1" % (s["key"], lt)]
            meta["candidates"].append({"label": lt, "file": "%s_1.wav" % lt.lower(), "source": note + (" [DEFAULT]" if lt == s["default"] else ""), "length": "%.2f s" % m1["length_s"],
                "notes": "%d take(s); peak %.1f dBFS at %.3f s; LUFS %s; lead %.0f ms; tail %s" % (s["n"], m1["peak_dbfs"], m1["peak_at_s"], m1["lufs_integrated"], m1["lead_to_-30dB_under_loudest_5ms_s"] * 1000, "CUT" if m1["tail_cut_hard"] else "clean")})
        json.dump(meta, open(os.path.join(slot_dir, "candidates.json"), "w"), indent=1)
    # wind slot
    wdir = os.path.join(cdir, "08 lane_wind"); os.makedirs(wdir)
    wmeta = {"event": "Soft wind bed on the lane (the long corridor), only while the player runs; fades in 0.6 s, out 1.0 s", "feel": "group Ambience; 2D loop; Volume 0.06 (B, C) or 0.05 (A)",
             "question": "Softer than before? A is the old wind turned down 6 dB; B and C are new, rounder, quieter. Default is B.", "candidates": []}
    for (lt, d, lp, lu, note) in WIND:
        dst = os.path.join(wdir, "%s.wav" % lt.lower())
        if d is None:
            shutil.copy(os.path.join("assets-src", "audio", "m4", "final", "bed_z1_1.wav"), dst)
        else:
            src = os.path.join(RAW, "out", "wind__%s.wav" % lt); tmp = dst + ".tmp.wav"
            run(["ffmpeg", "-y", "-v", "error", "-i", src, "-af", "lowpass=f=%d:poles=2" % lp, "-ac", "2", "-c:a", "pcm_s16le", tmp])
            from _wav import lufs
            g = lu - lufs(tmp); x, r = load(tmp)
            run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-af", "volume=%.3fdB" % g, "-c:a", "pcm_s16le", dst]); os.remove(tmp)
        m = measure(dst)
        x, r = load(dst); w = int(r * 0.05)
        seam = float(db(np.sqrt(np.mean(x[-w:] ** 2)))) - float(db(np.sqrt(np.mean(x[:w] ** 2))))
        m["seam_rms_last50ms_minus_first50ms_db"] = round(seam, 2); meas["lane_wind/%s" % lt] = m
        if lt == "B": shutil.copy(dst, os.path.join(fdir, "lane_wind_1.wav")); meas["final/lane_wind_1"] = m
        wmeta["candidates"].append({"label": lt, "file": "%s.wav" % lt.lower(), "source": note + (" [DEFAULT]" if lt == "B" else ""), "length": "%.1f s" % m["length_s"],
            "notes": "peak %.1f dBFS; LUFS %s; start-to-end level step %.1f dB (seam)" % (m["peak_dbfs"], m["lufs_integrated"], seam)})
    json.dump(wmeta, open(os.path.join(wdir, "candidates.json"), "w"), indent=1)
    json.dump(meas, open(os.path.join(ROOT, "measurements.json"), "w"), indent=1)
    print("files", len(meas))
if __name__ == "__main__": main()
