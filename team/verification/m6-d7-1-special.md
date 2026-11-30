# M6-D7-1 evidence: the day-7 special (Champ Roo) in the server rules (scripter, opus, 2026-11-29)

Spec: `requirements/m6-contract.md` s6 (the M6-D7-1 paragraph), s0-s3; `requirements/m6-design.md` GD-1 s1.2 (the numbers);
`vault/inbox/notes/2026-11-28-settle-accruals-before-rate-or-cap-upgrades.md`. The manager's words: "the day 7 boss should be
something unique and crazy. not just the basic frog" (N7). This task is the server half: the grant, the income, the settle,
the keep. The look (model, aura, jab, cheer, card) is CR/MO/UI-1's.

Code only (rule 3): no Studio lock, no sync, nothing ran in Studio. The Studio MCP was not connected in this session. Every
Luau change was re-read by hand for syntax; `check_skin.py` lexes every file and passed.

## What changed (the game repo, `projects/huss-for-bosses`)
| File | Change |
|---|---|
| `Shared/Config/Rewards.lua` | **The switch**: `DAY7.LIVE = true`, and after the block `if DAY7.LIVE then DAILY[7] = DAY7.ROW end` (kind `special`, 30 min, $5,000, no tier). `DAY7.SWEEP_POLL_S = 1` (Income's leave sweep) |
| `Systems/Rewards.lua` | `cards()`: kind `special` -> `creatureId = Ids.SPECIAL` (+ cash, no tier). Claim: a special card gets a uid and goes into the crate in the SAME mutate as the cash and the track (`nextIndex` / `lastDay` / `weeks`); a special card naming any other id is refused `stale`. `Rewards.Result` carries `creatureId`, `uid`, `cash` (already did for boss) |
| `Systems/Income.lua` | TEAM CALL M6-CT1-4: `Income.perSecond(creatureId, level, variant, bestZone?)`; new `Income.bestZone(p)` (highest `Ids.homeZone` of placed bosses that are not specials and not carried off their spot; 1 if none), `Income.baseOf(id, bz?)`, `Income.baseFor(p, b)`, `Income.settleSpecials(p, now, mult, cap?, bz?)`, `Income.refreshBest(player)`. `rate` / `settleOp` take an optional B override. A `Session.onChanged` listener (bosses, carry) + `onJoin`: when B moves it settles every special pad at the OLD B (one mutate), then sets the plot attribute **`BestZone`** (int 1..6) |
| `Systems/Base.lua` | `payload.nextCost` from the live base (`Income.baseFor`); `sellValue` at B; `precious`' top-earner test at B; `Income.settleSpecials` first in the place, pick-up, swap, carried-sell, placed-sell and GrantBoss-hook mutates (old B, before the placed set changes) |
| `Systems/Upgrades.lua` | `Upgrades.cost(id, level, bestZone?)` via `Income.baseOf`; `tryUpgrade` passes `Income.bestZone(p)` |
| `Systems/Offline.lua` | comment only: offline uses B at logout (Income reads it from the saved bosses; no carry is saved) |
| `Systems/Rebirth.lua` | `Rebirth.keeps(b, userId)` = own bought OR (special and `DAY7.KEEP_ON_REBIRTH`); `op` keeps specials like bought bosses (lowest spot first, level kept, pad 0 from now, `bought` only if present); `keptCount` counts them |
| `Controllers/Base.lua` (client) | `baseIncomeAt(id, bz)` / `baseIncome(id, plotId)` (the server rule, B from the plot's `BestZone`), used by `incomeFactor` and the carried-sell estimate (old lines 494, 530); exported for the probe |
| `studio/checks/Rewards.lua` | phase a: the d7 rows moved to the special (4 rows); new **phase f** (22 rows, below) |
| `studio/checks/ContractM5.lua` | D9, F3, F4 moved to the special card |
| `studio/checks/Saving.lua` | phase d: +5 rows, the special on a spot and in the crate through leave / record / rejoin, then removed |
| `studio/checks/Day7Probe.client.lua` (new) | the real-play client probe (row f12) |

Why both a pre-settle in Base and a listener (TEAM CALL M6-D71-2): a mutate can change B and then settle the special in the same
write (a swap that removes the zone-6 boss and then moves the special pays the special at the new B). The pre-settle closes that.
The listener closes every path that changes B outside Base's mutates: `Carry.begin` / `Carry.lose` set `p.carry` outside a
mutate, the GrantBoss hook, rebirth, a future caller. With the pre-settle first, the listener's settle finds the stamp at now and
adds 0.

## Gate runs (G1; stand-in profile, AgentGuard armed, never the manager's profile)
| Run | Mode | Expected |
|---|---|---|
| sync, then `loadstring` compile of the 8 changed src files + 4 check files | edit | all compile |
| `checks/ContractM6.lua` | edit | **42 PASS, 0 FAIL**; B4 now the `LIVE` branch (kind special, sp_champ); C2 LIVE a boolean; E7 $240 / $8 (no B = 1) |
| `checks/ContractM5.lua` | edit | as at M5 close: **D9, F3, F4 PASS** on the special card (they go red without this task's Config flip) |
| `checks/Rewards.lua` `{ phase = "a" }` | play, GateRun | the M5 count, 4 rows renamed `d7 ...` and reading the special: card 7, pure cards, day-7 grant x2, the card "whatever zone is beaten" |
| `checks/Rewards.lua` `{ phase = "f" }` | play, GateRun, **with `Day7Probe.client.lua` installed as `StarterPlayer.StarterPlayerScripts.HFB_Day7Probe`** | **23 PASS, 0 FAIL** (stand-in row + f1-f22) + the CheckLib "no errors" row. Without the probe f12 fails with "no 'day7' report" |
| `checks/Rewards.lua` phases b-e | play | unchanged |
| `checks/Saving.lua` `("d")` | play | the old count **+5** (`D7 ...` rows) |
| `checks/Saving.lua` a-c, `MigrateV3`, `SaveFix` | as before | unchanged |
| repo scans (rule 7), run here 2026-11-29 | files | all clean: guard 187 / 0, skin 0 hits / 0 unlexed, streaming 0, labels 0, nosteal 0, assets 0 missing, analytics 0 problems |

Phase f rows: f1 GD-1's table B 1..6 ($8 / 80 / 680 / 5,800 / 50K / 400K; upgrade $240 .. $12M; sell $160 .. $8M); f2 other ids
ignore B, no B = $8; f3 `bestZone` (specials and starter count 1, carried-off-spot excluded, fight carry not); f4 alone on spot 1:
State income $8 x mult, next cost $240, `BestZone` 1; f5 100 s at B 1 then a zone-6 boss placed: paid ~$800 x mult, not $40M;
f6 B 6: attribute, rate, next cost $12M, sell 20 x $400K; f7 `Upgrades.cost` at B; f8 zone-6 boss carried off (Carry.begin, no
Base mutate): 50 s at old B 6, then `BestZone` 1; f9 the carry ends: 30 s at B 1, then 6; f10 `Income.stats.bestZone` 1>6, 6>1,
1>6; f11 precious; f12 **real play** (client: `BestZone` 6, `baseIncome` $400K, $8 at B 1, z2_t3 its row); f13 the claim is ONE
write (crate +1 special, cash = quoted card, track moved, one mutate); f14 Result `creatureId` / `uid` / cash, level 1, no mark;
f15 cycle restarts; f16 same day again `claimed`, no second special; f17 a quote edited to another id refused `stale`; f18 days
1-6 give no creature; f19 `Rebirth.op` (stand-in table) keeps both specials at levels 4 / 1, spots 2 / 3, pads 0, the unbought
z6 goes; f20 B after it = 2 ($80/s); f21 `KEEP_ON_REBIRTH = false` keeps only the bought one; f22 `Rebirth.keeps`.

## Patches wanted in others' files (G1 / the owner applies)
1. **`Ui/ScreenFun.lua:210` (UI-1)**: the new-boss reveal shows `Config.Zones.INCOME[creatureId]` = $8/s for the special at any
   B. Use the plot's B: `local BaseCtl = require(script.Parent.Parent.Controllers.Base)` (lazily, to avoid a cycle) and
   `local income = if Ids.isSpecial(creatureId) then BaseCtl.baseIncome(creatureId, <own plot id>) else Config.Zones.INCOME[creatureId]`
   (or read `BestZone` off the own plot and call `BaseCtl.baseIncomeAt(creatureId, bz)`). Names `grows` with `{zone}` = the same attribute.
2. **`Ui/BossPanel.lua` (UI-1)**: any upgrade-cost or income number it computes itself must come from `Base.State` (`income`,
   `nextCost`, both now at B) or `BaseCtl.baseIncome`. Not read in full here; grep `Zones.INCOME` found none in it.
3. `Controllers/Arrow.lua:108` reads `Zones.INCOME` for the tutorial's first boss only: not the special, no change.

## On-screen list for the orchestrator (main session, computer use)
1. Rewards screen on a stand-in at day 7 (`HFB_DailyDay`, track at index 7): the card is the special (UI-1 draws it; `HFB_Day7Show card`). Claim: toast, Champ Roo in the crate, cash added once.
2. Take it from the crate and place it alone: pad fills at $8/s (x rebirth); panel says next upgrade $240.
3. Grant a zone-6 boss to another spot (`HFB_GrantBoss z6_t1,to=2`): the special's pad rate jumps to $400K/s from that moment (no jump in the cash already on the pad); its panel cost $12M. Pick the zone-6 boss up: rate drops back.
4. Rebirth with the special placed: it comes back on spot 1 (or after the bought bosses), level kept, pad 0.

## UNVERIFIED
- Nothing above has run: every count is expected, not seen (no Studio in this task). G1 runs it.
- The nested mutate from Income's `onChanged` listener (a write inside another write's change fan-out) is read-safe (the outer
  commit has finished writing `p` before it fires) but has not run under load; the `inSettle` guard stops recursion.
- Offline at B at logout: by reading `Offline.compute` (Income reads B from the loaded record); no row runs a real leave with a special.
- Economy in real play (special share of income at day 28, GD-1 s1.5) waits for `/retro`.
