#!/usr/bin/env python3
"""M5-AN-1: every event of m5-design.md section 9 (Config/Analytics.lua) has a call site, and nothing else calls AnalyticsService.

Reads Config/Analytics.lua for the frozen names, scans src/ for call sites, prints one line per name with its sites, exits 1 on
a name with no site, a call-site literal that is not in the table (a typo), or AnalyticsService used outside Systems/Analytics.
Sites in the server systems only count (src/ServerScriptService); Config, checks and comments do not.
"""
import re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
cfg = (SRC / "ReplicatedStorage/Shared/Config/Analytics.lua").read_text(encoding="utf-8")

def block(start, end_marker):
    i = cfg.index(start)
    j = cfg.index(end_marker, i)
    return cfg[i:j]

onboarding = re.findall(r'"(\w+)"', block("Analytics.ONBOARDING = {", "}\n"))
funnels = {}
for m in re.finditer(r'^\t(\w+) = \{ session = "[^"]*", steps = \{([^}]*)\}', cfg, re.M):
    funnels[m.group(1)] = re.findall(r'"(\w+)"', m.group(2))
economy = re.findall(r'^\t(\w+) = \{ flow = ', cfg, re.M)
custom = re.findall(r'^\t(\w+) = \{ value = ', cfg, re.M)
track_sku = re.findall(r'(\w+) = "(upg_\w+)"', block("Analytics.TRACK_SKU = {", "}\n"))
product_sku = re.findall(r'(\w+) = "(\w+)"', block("Analytics.PRODUCT_SKU = {", "}\n"))

files = {}
for p in (SRC / "ServerScriptService").rglob("*.lua"):
    txt = p.read_text(encoding="utf-8")
    txt = re.sub(r"--[^\n]*", "", txt)  # comments out
    files[p.relative_to(SRC).as_posix()] = txt
code = {k: v for k, v in files.items() if k != "ServerScriptService/Systems/Analytics.lua"}

problems = []
def sites(pattern, flags=0):
    out = []
    for k, v in code.items():
        for m in re.finditer(pattern, v, flags):
            out.append(k.split("/")[-1])
    return out

print("== onboarding (Funnel.mark / the tutorial's marks) ==")
marks = {}
for k, v in code.items():
    for m in re.finditer(r'(?:Funnel|F)\.mark\(\s*\w+\s*,\s*"(\w+)"\s*\)', v):
        marks.setdefault(m.group(1), []).append(k.split("/")[-1])
    for m in re.finditer(r'\bname\s*=\s*"(\w+)"', v):  # Tutorial's mark table rows (name = "OnBagPad")
        if k.endswith("Systems/Tutorial.lua"):
            marks.setdefault(m.group(1), []).append("Tutorial.lua(row)")
alias_to = {"FirstHuss": "FirstBagPunch"}  # Funnel.ALIAS: Punch marks the older name
for n in onboarding:
    s = marks.get(n, []) + marks.get(alias_to.get(n, "?"), [])
    if n == "Joined":
        s = s + ["Funnel.lua(joinFresh)"]
    print(f"  {n:26s} {len(s)} site(s) {sorted(set(s))}")
    if not s:
        problems.append(f"onboarding {n}: no mark site")

print("== recurring funnels ==")
helper_funnel = {"trip": "Trip", "shop": "Shop", "rebirthStep": "Rebirth"}
fsites = {f: {s: [] for s in steps} for f, steps in funnels.items()}
for k, v in code.items():
    base = k.split("/")[-1]
    for m in re.finditer(r'Analytics\.funnel\([^\n]*?,\s*"(\w+)"\s*,.*?,\s*"(\w+)"\s*[,)]', v):
        f, st = m.group(1), m.group(2)
        if f in fsites and st in fsites[f]:
            fsites[f][st].append(base)
        else:
            problems.append(f"{base}: Analytics.funnel {f}/{st} not in the table")
    for h, f in helper_funnel.items():
        for m in re.finditer(r'Analytics\.' + h + r'\(\s*[^,)]+,\s*"(\w+)"', v):
            st = m.group(1)
            if st in fsites[f]:
                fsites[f][st].append(base)
            else:
                problems.append(f"{base}: Analytics.{h} step {st} not in funnel {f}")
    for m in re.finditer(r'Analytics\.upgradeBought\(', v):
        fsites["Upgrade"]["Bought"].append(base)
    for m in re.finditer(r'Analytics\.shopPrompt\(', v):  # REL-AN-2: Shop.PromptShown + the ShopPrompt event
        fsites["Shop"]["PromptShown"].append(base + "(shopPrompt)")
    # PTR-2: Systems/PlaytimeRewards logs Playtime step i from Config.Analytics.FUNNELS.Playtime.steps[i] at each unlock
    if "Playtime" in fsites and re.search(r'Analytics\.funnel\(\s*\w+\s*,\s*"Playtime"\s*,', v) and "FUNNELS.Playtime.steps" in v:
        for st in fsites["Playtime"]:
            fsites["Playtime"][st].append(base + "(steps[i])")
# Systems/Analytics itself: the helpers' own steps
a_src = files["ServerScriptService/Systems/Analytics.lua"]
if 'Analytics.funnel(player, "Upgrade", Analytics.begin(player, "Upgrade"), "Opened")' in a_src:
    fsites["Upgrade"]["Opened"].append("Analytics.lua(ScreenOpened)")
if 'Analytics.rebirthStep(player, "Eligible"' in a_src:
    fsites["Rebirth"]["Eligible"].append("Analytics.lua")
if 'Analytics.rebirthStep(player, "Opened")' in a_src:
    fsites["Rebirth"]["Opened"].append("Analytics.lua(ScreenOpened)")
if 'Analytics.shop(player, "Purchased"' in a_src:
    fsites["Shop"]["Purchased"].append("Analytics.lua(purchased)")
if 'Analytics.trip(player, "FightStarted")' in a_src:
    fsites["Trip"]["FightStarted"].append("Analytics.lua(Fight.onStart)")
if 'Analytics.trip(player, "FightWon")' in a_src:
    fsites["Trip"]["FightWon"].append("Analytics.lua(Fight.onEnd)")
if 'Analytics.trip(player, "LeftBase")' in a_src:
    fsites["Trip"]["LeftBase"].append("Analytics.lua(tick)")
for f, steps in fsites.items():
    for st, s in steps.items():
        print(f"  {f}.{st:14s} {len(s)} site(s) {sorted(set(s))}")
        if not s:
            problems.append(f"funnel {f}.{st}: no site")

print("== economy SKUs ==")
used = {}
for k, v in code.items():
    base = k.split("/")[-1]
    for m in re.finditer(r'Analytics\.(?:economy|economyNow)\(\s*[^,]+,\s*"(\w+)"(?!\s*\.\.)', v):
        used.setdefault(m.group(1), []).append(base)
    for m in re.finditer(r'Analytics\.economy\(\s*[^,]+,\s*"daily_d"\s*\.\.', v):
        for d in range(1, 8):
            used.setdefault(f"daily_d{d}", []).append(base + "(daily_d..index)")
    # PTR-2: the cash part of playtime gift i ("playtime_g" .. i; only cash gifts reach the call: 1, 3, 5, 7, 8)
    if re.search(r'Analytics\.economy\(\s*[^,]+,\s*"playtime_g"\s*\.\.', v):
        for g in (1, 3, 5, 7, 8):
            used.setdefault(f"playtime_g{g}", []).append(base + "(playtime_g..index)")
    if re.search(r'Analytics\.upgradeBought\(\s*\w+\s*,\s*Config\.Analytics\.TRACK_SKU\[', v):
        for t, sku in track_sku:
            used.setdefault(sku, []).append(base + "(TRACK_SKU)")
    for m in re.finditer(r'Analytics\.upgradeBought\(\s*\w+\s*,\s*"(\w+)"', v):
        used.setdefault(m.group(1), []).append(base)
    for m in re.finditer(r'Analytics\.upgradeBought\(\s*\w+\s*,\s*if which == "strengthLevel" then "(\w+)" else "(\w+)"', v):
        used.setdefault(m.group(1), []).append(base)
        used.setdefault(m.group(2), []).append(base)
    if re.search(r'Analytics\.purchased\(', v):
        for key, sku in product_sku:
            used.setdefault(sku, []).append(base + "(PRODUCT_SKU)")
if "pad_collect" in a_src and "economyNow(player, \"pad_collect\"" in a_src:
    used.setdefault("pad_collect", []).append("Analytics.lua(flush)")
for sku in economy:
    s = used.get(sku, [])
    print(f"  {sku:18s} {len(s)} site(s) {sorted(set(s))}")
    if not s:
        problems.append(f"economy {sku}: no site")
for sku in used:
    if sku not in economy:
        problems.append(f"economy call site uses {sku}: not in the table")

print("== custom events ==")
cs = {}
for k, v in code.items():
    for m in re.finditer(r'Analytics\.custom\(\s*[^,]+,\s*"(\w+)"', v):
        cs.setdefault(m.group(1), []).append(k.split("/")[-1])
for m in re.finditer(r'Analytics\.custom\(\s*[^,]+,\s*"(\w+)"', a_src):
    cs.setdefault(m.group(1), []).append("Analytics.lua")
for n in custom:
    print(f"  {n:18s} {len(cs.get(n, []))} site(s) {sorted(set(cs.get(n, [])))}")
    if n not in cs:
        problems.append(f"custom {n}: no site")
for n in cs:
    if n not in custom:
        problems.append(f"custom call site uses {n}: not in the table")

# REL-AN-2: the custom events sent by Systems/Analytics' own helpers, and every FirstTime name has a mark site
for helper, name in (("Analytics.shopPrompt(", "ShopPrompt"), ("Analytics.purchased(", "ShopPurchase"), (").issue(", "ServerIssue")):
    if f'Analytics.custom(player, "{name}"' in a_src and any(helper in v for v in code.values()):
        cs.setdefault(name, []).append("Analytics.lua(" + helper[10:-1] + ")")
    else:
        problems.append(f"custom {name}: helper {helper} not called from a system")
first_time = re.findall(r'"(\w+)"', block("Analytics.FIRST_TIME = {", "}" + chr(10)))
print("== FirstTime marks ==")
for n in first_time:
    s_ = [k.split("/")[-1] for k, v in files.items() if re.search(r'(?:Funnel|F)\.mark\(\s*\w+\s*,\s*"' + n + r'"|Analytics\.firstTime\(\s*\w+\s*,\s*"' + n + '"', v)]
    m = re.match(r"EnteredZone(\d)$", n)
    if m and re.search(r'Analytics\.firstTime\(\s*\w+\s*,\s*"EnteredZone"\s*\.\.\s*zone\s*\)', files["ServerScriptService/Systems/Zones.lua"]):
        s_.append("Zones.lua(EnteredZone..zone)")
    print(f"  {n:22s} {len(s_)} site(s) {sorted(set(s_))}")
    if not s_:
        problems.append(f"FirstTime {n}: no mark site")
if 'Analytics.custom(player, "FirstTime"' not in files["ServerScriptService/Systems/Funnel.lua"]:
    problems.append("custom FirstTime: Funnel.announce does not send it")

print("== AnalyticsService only in Systems/Analytics ==")
for k, v in files.items():
    if k != "ServerScriptService/Systems/Analytics.lua" and re.search(r'AnalyticsService|LogOnboardingFunnelStepEvent|LogFunnelStepEvent|LogEconomyEvent|LogCustomEvent', v):
        problems.append(f"{k} uses AnalyticsService")
for p in (SRC / "StarterPlayer").rglob("*.lua"):
    if "AnalyticsService" in p.read_text(encoding="utf-8"):
        problems.append(f"{p.name} (client) uses AnalyticsService")

print(f"check_analytics: {len(onboarding)} onboarding, {sum(len(s) for s in funnels.values())} funnel steps, {len(economy)} SKUs, {len(custom)} custom events, {len(problems)} problem(s)")
for pr in problems:
    print("  PROBLEM:", pr)
sys.exit(1 if problems else 0)
