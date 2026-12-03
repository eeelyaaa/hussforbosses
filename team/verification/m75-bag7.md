# M75-BAG7S evidence (scripter D, 2026-12-02)

Status: CODE WRITTEN, NOTHING RUN IN STUDIO. Every Studio row is UNVERIFIED (the Studio lock was held by scripter-m75hz with five agents queued, and the Studio MCP showed "connection closed" at launch). The queue place was dropped, not the work: rerun the batch below.

## What changed
- `src/ReplicatedStorage/Shared/Config/Bag.lua`: `TIER_MAX = 7`, `LIVE_TIER_MAX = 6`, `BAG7_FLAG`, `bag7On(on?)` (server/edit `Features.on`, running client `Features.client`), `tierMax(on?)`, `TIER(level, tierMax?)` clamps to it (31..35 -> 7 on, 6 off).
- `src/ServerScriptService/Systems/Bag.lua`: state/plot tier come from `Config.Bag.TIER` (server Strength); `Features.onChanged` for BAG7 resends every player's state, so a flag flip re-tiers the plot.
- `src/ServerScriptService/Systems/BagSwap.lua`: tier clamped to `Config.Bag.tierMax()`; tier 7 template missing -> tier 6's look, no error; Look's `Tier` attribute = the look shown; `BagSwap.stats {swaps, fallbacks, last}` and `BagSwap.refresh(plot)` for checks.
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Base.lua` line 982 only: `math.clamp(tier, 1, Config.Bag.tierMax())`.
- `studio/checks/Bag7.lua` (new, play mode, server; rows T1-T5, S1-S5, W0-W5, C1-C3); `studio/checks/Bag.lua` rebased: phase a forces `HFB_Flag_BAG7 = "off"` (six-bag rows are today's), clears it at the end.

## Run
- `python tools/check_features.py`: 29 flags, 13 on for Live, 0 problems (BAG7 off for Live). `python tools/check_guard.py`: 367 scripts, 0 without the guard.

## UNVERIFIED (to run in one Studio turn)
Install Bag7.lua next to CheckLib in `ServerStorage.TmpChecks` like Bag.lua; HFB_SaveOff / HFB_AgentGuard set last. Then: Bag7; Bag a/b/c; Huss a/c; Upgrades; Meter (bag punches 3/2/1); FlagsOff rows with `HFB_Flag_BAG7=off` (and Live-flag set for six-zone runs). Bag7 W1/W2 pass only if the tier 7 template exists (else W1 asserts the fallback and a note says so).

## For the builder (M75-BAG7B)
- Template: a Model in `ServerStorage.BagModels` with attribute `Tier = 7` (same shape as tiers 1..6; BuildBags writes them). BagSwap clones it, names it `Look`, pivots to `Bag.Plinth.CFrame * CFrame.new(0, 7.5, 0)` like the others, sets Look attributes `Tier` and `BuiltBy`. No other attribute or name is read.
- Part budget: the code has no part limit; only BuildBags' own check (16/tier, the look is ~23) matters: the budget call is yours.
- The proxy `Bag.Body` stays the transparent body; the client grows it 6% per tier (tier 7 = x1.36) only while BAG7 is on.

## Lines for other owners
- gui A: `Ui/BagPanel.lua` 99 uses `#N.bags` as maxTier; once `N.bags[7]` ("Fossil Bag") exists it would show 7 with the flag off. Use `Config.Bag.tierMax()` there; `Hud.fill` text "n = tier * per + 1" works for 7 (31).
- audio: `Controllers/Audio.lua` 1623 still clamps 1..6 with `LEVELS_PER_TIER`; use `Config.Bag.TIER(p.strengthLevel)` (key `thud_bag7`).
- scripter C: no Ids/Net/TestHooks/Features lines needed (`Flag_BAG7` hook exists).

## TEAM CALLs
- M75-BAG7S-1: Look `Tier` attribute records the look shown (6 when falling back), so a later-built template 7 swaps in on the next apply.
