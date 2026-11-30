import subprocess, re, os, sys
P = "C:/Users/elya/Desktop/ro-team/projects/huss-for-bosses/assets-src/page/"
E = P + "export/"; FC = "C:/Program Files/ArtCraft/FigCraft/figcraft-cli.exe"; OUT = P + "release-art.figcraft"
SP = "C:/Users/elya/AppData/Local/Temp/claude/618afc978724aad5/a1def7d2-afcd-47a7-9f1e-cb358d274527/scratchpad"
os.environ["TMPDIR"] = SP
MAP = {"icon": ("icon-512.png", .5), "thumb-1-punch": ("thumb-1-punch-1920x1080", 1), "thumb-1-punch-caption": ("thumb-1-punch-1920x1080-caption", 1),
 "thumb-2-fight": ("thumb-2-fight-1920x1080", 1), "thumb-2-fight-caption": ("thumb-2-fight-1920x1080-caption", 1),
 "thumb-3-base": ("thumb-3-base-1920x1080", 1), "thumb-3-base-caption": ("thumb-3-base-1920x1080-caption", 1),
 "ad-1-fight": ("ad-1-fight-1920x1080", 1), "ad-2-base": ("ad-2-base-1920x1080", 1), "ad-3-punch": ("ad-3-punch-1920x1080", 1),
 "group-icon": ("group-icon-512.png", .5), "event-giant-teaser": ("event-giant-teaser-1920x1080", 1),
 "icon-preview-strip": ("icon-preview-strip.png", 1), "group-preview-strip": ("group-icon-preview-strip.png", 1),
 "tile-check": ("_tile-check-320x180.png", 1), "contact-sheet": ("_contact-sheet.png", 1)}
only = sys.argv[1:]  # optional frame names to export
for p in range(int(os.environ.get("PASSES", "3"))):
    r = subprocess.run([sys.executable, P + "build/build_release_art.py"], capture_output=True, text=True); print(r.stdout, r.stderr[-800:])
    r = subprocess.run([FC, "run", SP + "/release-art-script.json", "--out", OUT], capture_output=True, text=True)
    bad = [l for l in r.stdout.splitlines() if '"ok":true' not in l and l.startswith("{")]
    print("run:", r.stdout.splitlines()[-1][:100] if r.stdout else r.stderr[-300:], "errors:", bad[:5])
    info = subprocess.run([FC, "info", OUT], capture_output=True, text=True).stdout
    ids = {}
    for l in info.splitlines():
        m = re.match(r'\s*(\S+)\s+FRAME\s+"(.*)"\s+[\d.]+', l)
        if m: ids[m.group(2)] = m.group(1)
    if p == 0: print(ids)
    for nm, (fn, sc) in MAP.items():
        if nm not in ids: continue
        if only and nm not in only: continue
        base = fn if fn.endswith(".png") else fn + ".png"
        out = E + base
        r = subprocess.run([FC, "export", OUT, "--node", ids[nm], "--scale", str(sc), "-o", out], capture_output=True, text=True)
        if r.returncode: print("FAIL", nm, r.stderr[-200:]); continue
        sz = os.path.getsize(out)
        if sz > 3_000_000 and not fn.startswith("_"):
            j = out[:-4] + ".jpg"
            subprocess.run([FC, "export", OUT, "--node", ids[nm], "--scale", str(sc), "--format", "jpg", "-o", j], capture_output=True, text=True)
            os.remove(out); print(nm, "png", sz, "-> jpg", os.path.getsize(j))
        elif p == int(os.environ.get("PASSES", "3")) - 1: print(nm, sz)
