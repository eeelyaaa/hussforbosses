#!/usr/bin/env python3
"""PTR-0 / W0-FLAGS: the repo half of the feature-flag check (studio/checks/Features.lua is the Studio half).

Reads src/ReplicatedStorage/Shared/Config/Features.lua. Fails (exit 1) when:
  * a flag is not written as  NAME = { Studio = true|false, Live = true|false },
  * a flag has Live = true and no GATES entry, or its GATES file is missing, has no line starting "GATE: PASS", or has a line
    starting "GATE: FAIL" (the release rule: a flag is turned on for Live only after its gate passed),
  * GATES names a flag that does not exist.
Prints one line per flag. Run from the game repo root:  python tools/check_features.py
"""
import re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
src = (ROOT / "src/ReplicatedStorage/Shared/Config/Features.lua").read_text(encoding="utf-8")
src_nc = re.sub(r"--[^\n]*", "", src)

def block(start):
    i = src_nc.index(start)
    j = src_nc.index("}", src_nc.index("{", i) + 1)
    # the FLAGS block holds nested braces: find the matching close
    depth, k = 0, src_nc.index("{", i)
    while True:
        c = src_nc[k]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return src_nc[i:k + 1]
        k += 1

flags_src = block("Features.FLAGS = {")
gates_src = block("Features.GATES = {")
problems = []
flags = {}
for m in re.finditer(r"^\s*(\w+)\s*=\s*\{([^}]*)\}", flags_src, re.M):
    name, body = m.group(1), m.group(2)
    st = re.search(r"Studio\s*=\s*(true|false)", body)
    lv = re.search(r"Live\s*=\s*(true|false)", body)
    if not st or not lv:
        problems.append(f"{name}: not {{ Studio = bool, Live = bool }}")
        continue
    flags[name] = (st.group(1) == "true", lv.group(1) == "true")
gates = dict(re.findall(r'^\s*(\w+)\s*=\s*"([^"]+)"', gates_src, re.M))

for g in gates:
    if g not in flags:
        problems.append(f"GATES names an unknown flag {g}")
for name in sorted(flags):
    studio, live = flags[name]
    status = "off for Live"
    if live:
        path = gates.get(name)
        if not path:
            problems.append(f"{name}: Live = true without a GATES entry")
            status = "ON for Live, NO GATE"
        else:
            f = ROOT / path
            if not f.exists():
                problems.append(f"{name}: gate file {path} missing")
                status = "ON for Live, gate file missing"
            else:
                lines = f.read_text(encoding="utf-8").splitlines()
                passed = any(l.strip().startswith("GATE: PASS") for l in lines)
                failed = any(l.strip().startswith("GATE: FAIL") for l in lines)
                if failed or not passed:
                    problems.append(f"{name}: gate file {path} has no 'GATE: PASS' line or has a 'GATE: FAIL' line")
                    status = "ON for Live, gate NOT passed"
                else:
                    status = "ON for Live, gate passed"
    print(f"  {name:18s} Studio={str(studio).lower():5s} Live={str(live).lower():5s} {status}")

# M7R2-G (the manager, 2026-12-02: "just enalbe all the flags. i will ship them with my next publish."): exactly these are on for Live.
# Anything else on for Live, or one of these off, is a problem (change this set at the next release, with its gate).
EXPECT_LIVE = {"PLAYTIME_REWARDS", "AUTO_COLLECT", "LEADERBOARDS", "GIANT", "BOSS_HOURS", "CALENDAR", "ZONE_GOALS", "UNDERDOG", "HUSS_METER",
               "PET_PROMPTS", "DAY7_ROTATION", "ZONE7_TEASE", "CARRY_STACK",
               # REL75 (the manager, 2026-12-03: "get rid of things behind a flag since everything we can get ready for a release with event,
               # instead of publishing earlier."): the three M7.5 flags, gate team/verification/m75-gate.md
               "ZONE7", "RED_PANDA", "BAG7"}
live_now = {n for n, (s_, l_) in flags.items() if l_}
for n in sorted(live_now - EXPECT_LIVE):
    problems.append(f"{n}: on for Live but not in the expected release set")
for n in sorted(EXPECT_LIVE - live_now):
    problems.append(f"{n}: expected on for Live (M7R2-G / REL75) but is off")

print(f"check_features: {len(flags)} flags, {sum(1 for s, l in flags.values() if l)} on for Live, {len(problems)} problem(s)")
for p in problems:
    print("  PROBLEM:", p)
sys.exit(1 if problems or not flags else 0)
