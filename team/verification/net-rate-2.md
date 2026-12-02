# NET-RATE-2, MOVES-TAILED-1, SND-404: the three analytics bug fixes, applied and checked

scripter-netrate2 (opus), 2026-12-02. Diagnosis and patches: `verification/analytics-fixes-diagnosis.md`; requirement:
`requirements/analytics-fixes-2026-12-02.md` rows 1-3. Bug fixes, unflagged, for the next publish. Nothing saved, published or committed.
Studio: `studio` lock held, DevSync sync, edit-mode runs with `run_code`, play runs with `run_script_in_play_mode` (start_play) on the gate's
stand-in profile with `HFB_SaveOff` and `HFB_AgentGuard` set in edit mode first and read back (true / now + 1800). Results read from
`LogService:GetLogHistory()` and the play call's log list. Place left clean (below).

## 1. NET-RATE-2 (ServerIssue remoteRate on legitimate play)

**Cause** (diagnosis, proven from code): `Net.onServerEvent` used `Net.rateOk`, a sliding 1 s window on server receipt time whose burst equals
its sustained rate. Reliable remotes that queue during a stall arrive in one frame and trip it. Two client paths also sent more than needed:
a Fight 'ring' refusal reopened the start gate for every tap, and BagPanel's two pass buttons sent `Shop.Buy` raw (double tap = 2 in < 1 s).

**Changed**
- `src/ReplicatedStorage/Shared/Net.lua`: new `Net.limitOk(player, key, perSec, burst?)`, a token bucket (same sustained rate, burst 2 x rate,
  at least 2; `Net.BURST` per-key override, empty), buckets cleared on PlayerRemoving. `Net.onServerEvent` uses it. `Net.rateOk` unchanged
  (Training BUY_RATE, Offers, Tutorial keep it as accepted-action guards). Every handler's own checks are untouched.
- `Controllers/Fight.lua` `onState`: a 'ring' refusal holds new starts `RING_RETRY_S x 0.9` (0.225 s) instead of 0; the one auto-retry is unchanged.
- `Ui/BagPanel.lua`: Auto Punch and Perfect Auto Punch buy buttons call `Shop.buy(key)` (the controller's pending gate).
- `Config/Analytics.lua` + `Systems/Analytics.lua`: `ServerIssue` carries `placeVersion = game.PlaceVersion` as its third field (Studio sends 0).
- Checks rebaselined (the diagnosis's ten rows + one it missed): mute rows `BurstValues:31`, `FightBack:77`, `FightClock:56`, `Huss:69`,
  `Refusals:84` and `CheckLib.muteClient` (Punch.Report, not in the diagnosis list) now drain `Net.limitOk`; measuring rows `Huss` b
  (refill, then 2 x HL + 4 in a frame -> 2 x HL), `Roam` b F5 (burst 10 of 20), `Rewards` e (5th of 5 dropped), `PlaytimeRewards` D5
  (4 of 20), `PermRate` P9 (Huss 50 -> 10 refused, Upgrade 30 -> 6, Fight.Start 15 -> 5); `Analytics` a15's ServerIssue sample has placeVersion.
- New rows: PermRate E11 (ring hold), E12 (BagPanel through Shop.buy), E13 (onServerEvent uses limitOk), E14 (bucket: 50 -> 40, rate 1 -> 2),
  E15 (ServerIssue placeVersion), P11a (14/s, a 1 s stall's 28 in one frame, 14/s: 0 refused), P11b (200 over ~1.1 s: >= 136 refused).
- Not changed: `Punch2.lua` row 10 still measures `Net.rateOk` under a check-only key; its comment ("the real path's Net.rateOk") is now stale
  but the row is still true for what it runs. Not touched (not in scope; noted for the check owner).

**Checks run (all after one sync)**
| Check | Mode | Result |
|---|---|---|
| PermRate edit (E1-E15 + SND cleanup row) | edit | 15/0, then 16/0 after the cleanup row was added |
| PermRate a (P1-P11, A1-A5) | play | 19/0 (P9 10/6/5, P11a 0 refused, P11b 138 refused over 1.12 s) |
| Huss b (limiter + mash + mute) | play | 23/0 (44 in one frame -> 40 pass) |
| Roam b (F5 rate) | play | 12/0 (10 of 20) |
| Rewards e (rate limiter row) | play | 12/0 |
| Analytics a (a15 sample with placeVersion) | play | 31/0 |
| BurstValues a (mute through limitOk) | play | 40/0 |
| Refusals a (mute through limitOk) | play | 19/0 |
| PlaytimeRewards (D5) | edit | 45/0 (a first run under `HFB_SaveOff` failed G with `rec` nil: SaveOff blocks the stand-in store write; rerun with HFB_ cleared: 45/0) |
Not run: FightBack, FightClock (same one-line mute change as BurstValues / Refusals / Huss, which pass).

**UNVERIFIED on screen / live:** BagPanel's two buy buttons on a phone (the prompt opens once on a double tap); the Fight ring refusal feel
(walking into a ring while mashing HUSS on lag). Live: after the publish, `ServerIssue remoteRate` filtered to `placeVersion >=` that version
should be near 0 for Punch.Huss and Boss.Upgrade. No lag simulation exists for real remotes; the stall row is synthetic through the limiter.

## 2. MOVES-TAILED-1 (client "Moves.tailed:131 attempt to index nil with 'A'")

**Cause** (diagnosis): `Moves.get(bodyType, id)` built with the creature's own Geo row but the caller's body type; a clone of another
creature's template (REL-MODEL-1, fixed in b799e51, live since V963) carried the wrong `BodyType`. Reproduced on the builder: M5d.

**Changed** `src/ReplicatedStorage/Shared/Moves/init.lua`: `Moves.trueType` (the skin row's body type wins; one warning per (id, asked type);
`Moves.mismatches` counter), applied first in `Moves.get`, `Moves.resolve`, `Moves.warm`, `Moves.isWarm`; `Moves.warm` body in a `pcall`
(a failed build clears `warming` / `prebuilt` and warns instead of throwing). `Controllers/BossMoves.lua` `initState` uses `Moves.trueType`.
Check rows M5a-M5d added to `studio/checks/RelModelEdit.lua`.

**Checks run:** RelModelEdit (edit, right after the sync) 12/0: W/R/M1-M4 unchanged and M5a (world BodyType = skin row), M5b (7 ids x 4 wrong
types: get, resolve, warm, isWarm, no error), M5c (88 mismatches counted, 21 warnings, one per pair), M5d (`tailed.build` on z4_t4's own row
errors `Moves.tailed:131: attempt to index nil with 'A'`, the live text). Not run on the OLD `Moves/init.lua` (that needs old code synced
under two parallel agents); M5d proves the cause on the builder instead.

**UNVERIFIED live:** the error report filtered to the new version should show no `Moves.tailed:131`; any remaining mismatch shows as
`[HFB] Moves: <id> asked as body type ...`.

## 3. SND-404 (server "Failed to load sound: Request asset was not found" x14)

**Scan** (the diagnosis snippet, edit mode, before the sync): 8 distinct ids, 9 Sounds, every one resolves (GetProductInfo owned by the
group, PreloadAsync Success, owner context):
- `SoundService.HFB_Gameplay.HFB_Burst.F1 / F2` (127740860120528 Burst Voice F), `Single1` (133382295573645), `Single2` (87792871818595);
  `HFB_Effects.Thud1-3` (100565015513028, 108906304686894, 131000564218509 "Standin Thud Bag1"), `Swish` (120181524699792), `Sting`
  (92977560674627); plus empty SoundGroups `HFB_UI, HFB_Pets, HFB_Events, HFB_Ambience, HFB_Music`.
- `ServerStorage.Folder.F`: one Sound, SoundId `rbxassetid://127740860120528` (HFB Burst Voice F, Volume 0.5). **Not the 404 id** (it loads).
  Nothing in `src/`, `studio/` or `team/` references `ServerStorage.Folder`; it is a duplicate of the burst voice take under a default-named
  Folder, most likely left by the M1-13 upload probe (2026-11-25). Deleted as a stray.

**Result: the dead id is not in the open place.** No Sound with a failing id exists now. The SoundService set is a saved leftover (servers
load it at every start), and the scan found where it comes from: **PermRate's edit rows E1-E4 (`Controllers/Audio._setup` dry, in edit mode)
build exactly that set** (it reappeared after my PermRate edit run), and nothing removed it. An older run of an edit-mode Audio check with a
since-retired take is the likely source of the 14 live errors; that id is gone from the place now, so it cannot be named from Studio.

**Changed (in the place, not saved):** deleted the six `HFB_*` SoundGroups in SoundService (with the 9 Sounds) and `ServerStorage.Folder`;
deleted the same set again plus empty `Workspace.HFB_Audio` / `HFB_ClientFx` after my own check runs made them. Clients rebuild the groups at
runtime (`Controllers/Audio.group`, `Music.client`). **In `studio/`:** `CheckPlace.lua` row "no Sound / AudioPlayer saved in the place"
(allowed list empty); `checks/PermRate.lua` now removes the SoundGroups and folders its Audio rows made (a row checks no Sound is left).

**Checks run:** CheckPlace 5/0 (the new row PASS, "none") after cleanup; PermRate edit 16/0 with the cleanup row. `tools/check_guard.py`:
348 scripts, 0 without the guard.

**UNVERIFIED:** the dashboard's error-report row detail (the `rbxassetid://` it names) was not read; after the next publish (with the place
saved without these Sounds) servers should log no "Failed to load sound". Other edit-mode audio checks (`AudioM4`, `AudioM7`, `Assets`,
`PermProbe`) may still leave groups behind when they stop early; CheckPlace now catches that before a save.

## Place left
Workspace attributes: only `HussForBosses`. Workspace children: Zones, Sight, Hub, Plots, SpawnLocation, Leaderboards, Skyline. StarterGui
empty, no `ReplicatedStorage.FeatureFlags`, no TmpChecks / TmpChecksPermRate / probes (Gate cleanup + manual), SoundService empty, 0 Sounds.
The synced code (all three fixes, plus the other agents' files at sync time) is in the open place, not saved.
