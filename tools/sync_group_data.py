"""Copy the modeler's *.groups.json into studio/data/ so the Studio setup scripts can read them over DevSync at run time.
The sync server serves only .lua files under studio/, so each copy is <id>.groups.lua: the place-guard line, then the JSON
inside a block comment (a valid studio/ script, so tools/check_guard.py passes). Run after the modeler changes a pivot:
    python tools/sync_group_data.py --check    (writes nothing; says what would change: run this first)
    python tools/sync_group_data.py --write    (writes studio/data/; REFUSES without --write)
2026-12-03 (scripter-presave2): the source list was a hand list that missed m6/b, m6/c and m7, and the script deleted studio/data first,
so a run removed every boss of batches B/C and the giant. Now every *.groups.json under assets-src/models/ (any depth) is a source, two
sources with the same name stop the run, and a data file is removed only when no source makes it AND the run would not lose more than
it writes (a guard against a moved or missing assets folder).
STILL UNSAFE TO --write (2026-12-03): 26 files differ from their sources. Batches B/C (z3..z6, m6/b, m6/c) in studio/data are hand-made
pivot-only copies ("M6-CR-S2"), and z2_t2's source JSON is a newer build than the data the imported model was set up with. Writing would
change the pivots SetupBosses gives imported models. Decide per file (modeler-3d) before any --write."""
import sys
from pathlib import Path

GUARD = 'if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end'
root = Path(__file__).resolve().parents[1]
dst = root / "studio" / "data"
check = "--check" in sys.argv[1:]
if not check and "--write" not in sys.argv[1:]:
    sys.exit("REFUSED: run with --check first (see the docstring: 26 data files differ from their sources on 2026-12-03); --write only after the modeler decides.")
sources = sorted((root / "assets-src" / "models").rglob("*.groups.json"))
seen = {}
for f in sources:
    if f.name in seen:
        sys.exit(f"REFUSED: two sources named {f.name}: {seen[f.name]} and {f}")
    seen[f.name] = f
want = {f.stem + ".lua": GUARD + "\n--[==[\n" + f.read_text(encoding="utf-8") + "\n]==]\n" for f in sources}
have = {p.name: p for p in dst.glob("*.lua")} if dst.exists() else {}
stale = sorted(n for n in have if n not in want)
if len(stale) > len(want) // 4:
    sys.exit(f"REFUSED: {len(stale)} of {len(have)} data files have no source (found {len(want)} sources); is assets-src/models complete? Nothing written.")
changed = [n for n, text in want.items() if n not in have or have[n].read_text(encoding="utf-8") != text]
for n in sorted(changed):
    print(("would write " if check else "wrote ") + n)
for n in stale:
    print(("would remove " if check else "removed ") + n + " (no source)")
if not check:
    dst.mkdir(exist_ok=True)
    for n in changed:
        (dst / n).write_text(want[n], encoding="utf-8")
    for n in stale:
        have[n].unlink()
print(f"{len(want)} sources, {len(changed)} to write, {len(stale)} to remove" + (" (check only)" if check else ""))
