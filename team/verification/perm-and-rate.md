# BUG-PERM-1 and NET-RATE-1: asset fallbacks and remote rate limits

Scripter-permrate (opus), 2026-12-01. Requirement: `requirements/evening-fixes-2026-12-01.md` rows 1 and 5. Research input:
`verification/asset-permissions-audit.md`. Nothing published, the place not saved, nothing committed, nothing uploaded.

## A. BUG-PERM-1 (assets that fail to load for live players)

### What is knowable

- All three ids are group-owned (the audit, economy API) and their neighbours load live. In Studio they are asked for as the Studio
  user (a group member with edit rights), so a per-experience grant problem for ordinary players cannot reproduce there. The probe
  (`studio/checks/PermProbe.lua`) shows what the owner sees: see "Studio runs" below.
- **Root cause of the 95 sound errors in code:** the Audio controller already learned a failed take (`Audio.dead`, from
  PreloadAsync's status) but the M1 bag thud (`thud()`) never read it: take 1 (100565015513028) stayed in the 3-take rotation and was
  played on about every third bag punch, and each Play() of an unloadable Sound logs "Failed to load sound". The M4..M6 pools had
  the same gap (their take list was cached before the preload answered, and a dead voice could still be picked).
- **jab3 (107079293119205):** the punch's landing, count and Power never depend on the clip. Hit timing is the BurstClock's
  `Config.Punch.BEAT` clock; the clip's `Hit` markers only feed `Avatar.hitLog` (read by checks). `Avatar.startJab` is pcall'd by
  BurstClock and returns false with no track. The server (Systems/Punch, Bag, Fight, AutoPunch) holds no animation code at all.
  LoadAnimation is cached per character, which fits 4 errors = 4 character loads. No code change was needed.
- **Cash pile (108300744517076):** `Controllers/Base.pileTemplate` already falls back: a failed `CreateMeshPartAsync` sets the size
  to `failed` for the session and the green slabs stay. Confirmed by reading; no change (and Base.lua is off-limits to this task).

### What changed

- `Controllers/Audio.lua`: `markDead(contentId)` (also `Audio.markDead`): marks the id dead, clears the cached take lists, flags the
  pool voices of that id; `thud()` picks only live takes (silent, counted, when none); `Audio.play` never picks a dead voice; every new
  pool preloads its sounds and learns failures (`AssetFetchStatus` other than Success / Loading). `Audio.thudPicks` counts thud takes.

### Re-upload list (for the main session; nothing uploaded here)

The assets are not blocked for the owner (see the probe). The audit's grant explanation stands: the likeliest fix is granting
universe 10779089797 on these ids in the Creator Dashboard (asset > Permissions > Experiences), then a re-upload under the group
only if the grant is already there and errors continue:

| id | kind | where | action |
|---|---|---|---|
| 100565015513028 | Sound | Sounds.thud.bag1[1] | grant the experience; else re-upload the thud take and swap the id |
| 108300744517076 | Mesh | Models.cashPile.S | grant (and M 95367516286614, B 121316088414700, atlas 107484821578647) |
| 107079293119205 | Animation | Models.clips.jab3 (R15) | grant; else re-publish the clip under the group and swap the id |

## B. NET-RATE-1 (real inputs refused for rate)

### Each limit against fast legitimate play

| Remote | Was | Legit worst case | Now | Exploit guard behind it (unchanged) |
|---|---|---|---|---|
| Punch.Huss | 8/s (4 taps) | a down and an up per tap; mashing 5-9 taps/s = 10-18 msgs/s. A dropped `up` left a server hold open until auto-release | 20/s (Net + the Config.Punch.RATE mirror) | Punch's busy/seq/stamp rules and its own timing guard (`RATE_TOLERANCE`, reason 'rate'): extra messages earn nothing |
| Boss.Upgrade | 5/s | mashing UPGRADE 6-10/s | 12/s, and the client paces it (BossPanel `sendPaced`: one send per 0.12 s, up to 4 taps queued, never sent-and-dropped) | owner, range, cap, special cap, cash on the server |
| Upgrades.Buy | 5/s | several rows in a second, repeats after a 'stale' refusal | 12/s | `Training.BUY_RATE` 5 accepted buys/s, cash, cap, the expect level |
| Rewards.InviteReport | 2/s | one press sends 2-3 stages in well under a second | 8/s | telemetry only |
| Fight.Start | 2/s | taps in the ring right after a fight ends: each refusal ('beaten', 'closed', 'knocked') reset the client's pending gate, so every tap sent | 5/s, and the client holds new starts 0.35 s after a non-'ring' refusal (`Config.Fight.REFUSED_HOLD_S`) | Fight.canStartRoamer: state, range, cooldown, one fight |

Shape kept: Net's limiter is a sliding 1 s window, so the limit is both the burst and the sustained rate. Reshaping it would change
Net.lua's logic (another agent's file); with the numbers above the window is above every legitimate pattern measured below and a
flood is still cut at the limit.

Feedback: a refused-for-rate message gets no answer from Net. So the fix is that a real tap never reaches the limit: Boss.Upgrade is
queued on the client (the button press shows; the result follows in order), Fight.Start waits on the client, Huss swallows a tap
during busy with Hold's existing shake. Upgrades.Buy keeps the panel's one-press-per-track lock (Ui/Upgrades, not this task's file).

### Analytics economy events

The per-player analytics bucket (40 burst, 30/min) was emptied by one `boss_upgrade` economy event per tap, so later events dropped
("rate: economy boss_upgrade" x5, "pad_collect" x1). Now (`Systems/Analytics.lua`, `Config.Analytics.ECONOMY_COALESCE`, `_S` = 15):
the SKUs that fire per tap (boss_upgrade, upg_*, spin_use) send their first event at once and sum the same (sku, fields) for 15 s into
one event; ANY economy event the limiter refuses waits in that table and the 0.5 s tick sends it when allowed; at the leave
everything waiting goes out past the per-player bucket (only the global per-minute budget can still drop it, with a warning).
Custom and funnel events keep the old limits.

## Studio runs (2026-12-01, `studio` lock held by scripter-permrate; sync 229 files, 3 updated)

Stand-in profile: `HFB_SaveOff` and `HFB_AgentGuard` set in edit mode and read back (true / true) before every play call; each play
call started with `TmpChecks.StandIn` ("StandIn: OK HFB_Studio_GateStandIn ... notSaving:temp"). Cleaned up after: TmpChecks,
TmpChecksTraining, TmpChecksPermRate and the gate's client probes removed, `HFB_SaveOff` cleared (`HFB_AgentGuard` left, as the gate keeps it).

### Probe (`checks/PermProbe.lua`, edit mode, as the Studio user)

| id | kind | PreloadAsync | GetProductInfo | extra |
|---|---|---|---|---|
| 100565015513028 | thud take 1 (live 95 x) | Success | Audio, Group 432262304, created 2026-11-26 03:12 | |
| 108906304686894, 131000564218509 | thud takes 2, 3 | Success | Audio, Group, same upload batch (03:13) | |
| 108300744517076 | CashPile_S (live 5 x) | Success | Mesh, Group, 2026-11-30 16:53 | CreateMeshPartAsync ok, 2.75 x 0.65 x 4.86 |
| 95367516286614, 121316088414700 | CashPile_M, B | Success | Mesh, Group, same second | CreateMeshPartAsync ok |
| 107079293119205 | jab3 R15 (live 4 x) | Success | Animation, Group, 2026-11-26 04:00 | 12 keyframes, 0.621 s, 3 Hit markers |
| 85557599926728, 131510122151794 | bigThird R15, jab3 R6 | Success | Animation, Group | 5 kf / 1 Hit; 12 kf / 3 Hit |

Reading: none of the three is moderated, deleted or broken; each loads for the owner, and each sits in the same upload batch as a
neighbour that loads live. So the failure is per requester (ordinary players), consistent with a missing experience grant or a
per-asset privacy state the Dashboard shows and the API does not. Not decidable from Studio.

### Scripted checks

| Run | Result |
|---|---|
| PermRate edit (E1-E10) | **10 / 10** (a first run failed E7: the check indexed the gap table wrongly; a second failed E1: the first play held the live voice; both check bugs, fixed) |
| PermRate/a play (P1-P10, A1-A5 + 2 standard) | **17 / 17** |
| Analytics/a, /b | 31 / 0, 14 / 0 |
| Huss/b (rules, Net limiter 24 -> 20 pass, 6 s mash = 6 punches at the one-huss pace) | 23 / 0 |
| Rewards/c (invite), Rewards/e (rates row updated to InviteReport 8) | 32 / 0, 12 / 0 |
| Roam/b (Fight.Start refusals, 5/s limiter) | 12 / 0 |
| Base/a (place, pick up, sell, crate, Boss.Upgrade remote) | 39 / 0 |
| Training/a (Upgrades.Buy rate 12 row; BUY_RATE spam 8 -> 5) | 22 / **1** |
| Upgrades/b (boss upgrade server) | 19 / **5** |

The 6 FAILs are not from this task: the working tree's `Config/Upgrades.lua` and `Config/Training.lua` (PACE-3 / LVL-1 edits by other
agents, uncommitted) changed the cost curves; the failing rows pin the old brief numbers (boss cost 30/39/51 now 30/40/53; the track
totals). Every refusal, range, cap, rate and authority row in those phases passes. Flagged to the orchestrator for the PACE-3 owner.

Not run: Bag, Fight (FightBack/FightClock), CoreLoop and the full gate (the lease and the other agents' queue); Huss phases a and c,
Analytics in a real burst of Boss.Upgrade remotes from the client. They belong in the evening GATE regression.

## On-screen checks (main session, computer use) — UNVERIFIED until looked at

1. Phone (874 x 402) and desktop: place a boss, open its panel, mash UPGRADE 10+ times fast with cash for many levels. Expect: every
   upgrade lands in order (level climbs one per ~0.12 s, the buy moment plays each time), no tap that "does nothing" while cash remains;
   no `[HFB]` warnings; Output shows `boss_upgrade` economy lines once per 15 s per tier, not one per tap.
2. Gamepad (controller emulator): hold A on UPGRADE / press it rapidly: same as 1.
3. Bag pad: mash HUSS (click, F, touch, right trigger) as fast as possible for 10 s. Expect: taps during the busy time give the small
   shake, punches keep landing at the one-huss pace, no stuck bar (the old symptom of a dropped `up`).
4. Win a fight, stay in the ring and keep tapping HUSS: no new fight starts on the beaten boss, no errors, and walking to another
   boss starts a fight on the first press.
5. Rewards > INVITE twice quickly: the prompt opens; no ServerIssue `remoteRate` line in Output (Studio prints it as
   `[HFB-Analytics] custom ServerIssue`).
6. Live, after publish (manager): Creator Dashboard error report: "Failed to load sound ... 100565015513028" should fall to about one
   per affected player session (the first preload) instead of one per punch; `remoteRate` ServerIssue should stop for these five remotes.
   Caveat: this assumes PreloadAsync reports a non-Success status for a permission-denied sound (it does for a missing id, measured:
   "Request asset was not found" -> dropped). If the live count does not fall, the status is not reported that way and the next step is
   the grant (re-upload list above).
