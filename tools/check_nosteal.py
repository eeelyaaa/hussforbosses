"""No-stealing scan (M3-F8; gate row G18, `team/requirements/m3-gate.md`).

The manager's feedback of 2026-11-27 (F8): "change to NO STEALING allowed. that includes removing passes shields
anything like that". This scan proves nothing of stealing, the lock shield or their shop items is left in the code,
the checks, the tools or the player docs.

Run from anywhere:   python tools/check_nosteal.py      exit 0 = clean, 1 = hits

Scanned: src/, studio/, tools/, docs/, team/test-hooks.md (every text file). Not scanned: team/ history (decisions,
build-state, verification, requirements, lessons, assets, board), which records what was removed and why.

A hit is a word from WORDS (case-insensitive). ALLOWED lists the few lines that must keep a word, each with its reason;
PENDING lists lines in files other roles own right now (the Punch scripters' files): they print as PENDING and do not
fail the scan, so the owner can clear them; the orchestrator re-runs the scan after that wave.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCAN = [ROOT / "src", ROOT / "studio", ROOT / "tools", ROOT / "docs", ROOT / "team" / "test-hooks.md"]
WORDS = re.compile(
    r"steal|stole|thief|shield|breaker|iron[_ ]?grip|quick[_ ]?hands|long[_ ]?lock|lockboard|lock board|"
    r"transfernote|tradingallowed|policytrading|savefailbetween",
    re.I,
)

# (path suffix, substring of the line) -> reason
ALLOWED = [
    ("src/ServerScriptService/Data/Migrations.lua", "", "the v1 -> v2 step must name the keys it drops"),
    ("studio/checks/Saving.lua", "transferNote", "phase c loads a pre-removal v1 record (the migration check)"),
    ("studio/checks/Saving.lua", "shieldReadyAt", "phase c loads a pre-removal v1 record (the migration check)"),
    ("studio/checks/Saving.lua", "breakerCharges", "phase c loads a pre-removal v1 record (the migration check)"),
    # M7-R0 (data-m7v6, 2026-11-30): the save v6 check runs the same v1 fixture through every step to v6
    ("studio/checks/SaveV6.lua", "transferNote", "loads Saving/c's pre-removal v1 record through every step to v6 (M7-R0)"),
    ("studio/checks/SaveV6.lua", "shieldReadyAt", "loads Saving/c's pre-removal v1 record through every step to v6 (M7-R0)"),
    ("studio/checks/SaveV6.lua", "breakerCharges", "loads Saving/c's pre-removal v1 record through every step to v6 (M7-R0)"),
    # PTR-1 (2026-12-01): the save v7 check runs the same v1 fixture through every step to v7
    ("studio/checks/SaveV7.lua", "transferNote", "loads Saving/c's pre-removal v1 record through every step to v7 (PTR-1)"),
    ("studio/checks/SaveV7.lua", "shieldReadyAt", "loads Saving/c's pre-removal v1 record through every step to v7 (PTR-1)"),
    ("studio/checks/SaveV7.lua", "breakerCharges", "loads Saving/c's pre-removal v1 record through every step to v7 (PTR-1)"),
    # M6 (2026-11-30): a comment explaining why the fence blockers are no longer built names the retired mechanic
    ("studio/BuildPlots.lua", "no stealing since F8", "a comment on why the fence blockers are gone (M6-ORC-FENCE)"),
    ("studio/checks/ShopClient.client.lua", "retired shop key is unknown", "asserts the retired keys are gone"),
    ("studio/checks/Policy.lua", "no trading flag", "asserts the trading flag is gone"),
    ("tools/blender/make_m2_bosses.py", "shield-shaped chest plate", "a boss model's shape, not the mechanic"),
    # PRESAVE (2026-12-02): the zone 7 creature concepts describe a creature's frill and horns, not the mechanic
    ("tools/blender/concepts_m7/compose_z7.py", "a frill like a shield", "a zone 7 creature's shape (concept art), not the mechanic"),
    ("tools/blender/concepts_m7/compose_z7.py", "Shield Horn", "a zone 7 creature name idea (concept art), not the mechanic"),
    ("tools/blender/concepts_m7/concept_z7_t4.json", "a frill like a shield", "a zone 7 creature's shape (concept art), not the mechanic"),
    ("tools/blender/concepts_m7/make_z7_creatures.py", "a frill like a shield", "a zone 7 creature's shape (concept art), not the mechanic"),
    # M75-MERGE (2026-12-02): Triple Horn's move table describes its frill held like a shield (the creature's pose), not the mechanic
    ("src/ReplicatedStorage/Shared/Moves/sig/z7_t4.lua", "shield", "Triple Horn's frill-shield pose (a move, not the mechanic)"),
    ("src/ReplicatedStorage/Shared/Moves/sig/z7_t4.lua", "SHIELD", "Triple Horn's frill-shield pose (a move, not the mechanic)"),
    ("tools/check_nosteal.py", "", "this scan"),
    ("studio/RemoveRetiredPlotParts.lua", "", "removes the retired plot parts from the place"),
    ("tools/gate_scans.py", "", "the gate's driver runs this scan by name (M3-50)"),
    ("studio/checks/GateData.lua", "check_nosteal", "the gate row names the scan (M3-50)"),
    ("studio/checks/GateData.lua", "steal", "the gate row text names the retired mechanic (M3-50)"),
    ("studio/BuildPlots.lua", "asserts the retired", "the plot check asserts the retired parts and tags are gone (W3 integration)"),
    # M5 G0 (scripter-g0, 2026-11-28): earshot's own library category names (`<category>/<name>`) are sound-file
    # paths, not the mechanic; only the exact earshot path is allowed, so a new word in a slot label still fails.
    ("tools/audio/m5_build.py", "earshot shield/block", "earshot's library category `shield/block` (a sound candidate's file path, M5-S-1)"),
]
PENDING = [
    ("src/ReplicatedStorage/Shared/Net.lua", "Steal.OwnerPunch", "a comment in the Punch family entry (Punch owners)"),
    ("src/StarterPlayer/StarterPlayerScripts/Controllers/Audio.lua", "thief punch", "comments (huss audio owners)"),
    ("src/StarterPlayer/StarterPlayerScripts/Controllers/Hold.lua", "Steal punch", "a comment (Hold owners)"),
]


def match(rules, rel, line):
    for suffix, sub, why in rules:
        if rel.endswith(suffix) and (sub == "" or sub in line):
            return why
    return None


def files():
    for base in SCAN:
        if base.is_file():
            yield base
        elif base.is_dir():
            for p in sorted(base.rglob("*")):
                if p.is_file() and p.suffix in (".lua", ".py", ".md", ".json", ".txt"):
                    yield p


def main():
    hits, allowed, pending, n = [], [], [], 0
    for p in files():
        n += 1
        rel = p.relative_to(ROOT).as_posix()
        try:
            text = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for i, line in enumerate(text.splitlines(), 1):
            if not WORDS.search(line):
                continue
            why = match(ALLOWED, rel, line)
            if why:
                allowed.append((rel, i, why))
                continue
            why = match(PENDING, rel, line)
            if why:
                pending.append((rel, i, why, line.strip()[:110]))
                continue
            hits.append((rel, i, line.strip()[:140]))
    for rel, i, why, line in pending:
        print(f"PENDING {rel}:{i} ({why}): {line}")
    for rel, i, line in hits:
        print(f"HIT {rel}:{i}: {line}")
    print(f"check_nosteal: {n} files, {len(hits)} hits, {len(pending)} pending in other owners' files, {len(allowed)} allowed lines")
    return 1 if hits else 0


if __name__ == "__main__":
    sys.exit(main())
