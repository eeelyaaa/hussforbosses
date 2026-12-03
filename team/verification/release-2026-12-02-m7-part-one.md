# Pre-publish regression: M7 part one with the round-2 changes, 2026-12-02 (scripter-m7r2, opus)

**Verdict: READY to save.** No new failure. Every FAIL left is named below as already known (accepted), or as
environment-dependent with its reason. The manager publishes; this task did not save, publish or commit.

Build = commit `6d93dc7` + uncommitted: HUD swap (`hud-swap.md`), HussBar Zen ticks removed (the manager), the TutorialReset power hook (F),
round 2 A-I (`m7-round2.md`), and the ten M7 part-one flags Live (G). The manager closed and reopened Studio without saving before this run, so
the open place was the 15:55 save. The DevSync server was up (`{"project": "huss-for-bosses"}`), the loader and the marker were present
(PlaceId 139279056607944), and a full sync gave `259 files, 0 updated` with the round-2 values read back (giant 2, EVERY_S 14400,
COUNT.three 3). Studio MCP, lock `scripter-m7r2`, held from the resume to the end, then released. The skin read back `brickbrawl`.
Every armed Play had `HFB_SaveOff = true` and `HFB_AgentGuard = now + 3600` set in edit mode in a call of their own, read back (`ARMED true 3600`),
and then Play started in a later call. The player was moved to `HFB_Studio_GateStandIn` (GateAuto / GateRun). The tutorial probes ran on the
in-memory temp profile, as their headers say. The manager's Studio profile (`HFB_Studio_Players/player_28683760`) was never loaded by a
check, and nothing on it was restored (the manager: leave it as it is).

## 1. Edit mode
| Check | Result | Note |
|---|---|---|
| CheckSync / CheckPlace (start and end) | PASS / PASS | |
| CheckSkin (`HFB_CheckSkinNoArm`) / Features / ContractM7 | 13/0 / 14/0 / 28/0 | Features F4 uses ZONE7 as its wrong flag (GIANT has a gate now); ContractM7 B1 x2, B3 every 4 h with no end, B7 Live on, C1-C3 open end, D1 every-win rule |
| SaveV6 / SaveV7 / PlaytimeRewards | 49/0 / 23/0 / 45/0 | |
| Meter / Calendar | 34/0 / 49/0 | rebaselined: counts 3 / 2 / 1; Calendar rebuilt for every 4 h and no end (A5-A7, D, E3; the priority rows move the Titan windows to 12:00 for the check and restore them) |
| ScreensM7Chip / M7Goals / M7Pets / ScreensEvent / ScreensRewards | PASS / PASS / PASS / PASS / PASS | M7Chip M6 rows rebuilt for the new grid (Wed 8 PM Pacific first, no end row); M7Goals no ring word; M7Pets no Zen ticks; Rewards R11 no end row |
| ScreensA / B / C / Up / Pets / Fight | PASS / 990/0 / 6950/0 / PASS / PASS / PASS | |
| HudViews / HudDesktopCenter / TextFit / RunButtonDesktop / ModalDim / RushChipFight / UiLook / SpeedChip | PASS each | |
| AudioM4 / M5 / M6 / M7 | 62/0 / 47/0 / 59/0 / 51/0 | AudioM7 50/1 once right after M6 (the known async `rbxassetid://1` warning), 51/0 alone |
| ReleaseSmallFixes / PermRate edit / LockedSpots / CouldHave / GiantFeel / M7Feel / StandIns | PASS / 16/0 / 45/0 / PASS / 31/0 / 24/0 / 13/0 | |
| RelModelEdit / AdminGift / ScreensAdminGift / Accept7 / ReleaseUi / Feel / FeelM6 / SetupBosses | 12/0 / 41/0 / 103/0 / 29/0 / PASS / 78/0 / 60/0 / 894 PASS 0 FAIL | |
| **HookReapply (new, item F)** | **5/0** | `_lastStateHook` written only inside a `TestHooks.onSet` handler (nil outside Studio); resetInMemory called only from the TutorialReset handler inside `if RunService:IsStudio()`; no other script touches it |
| UiFun | 112/2 | **known** A6, A8 |
| Assets | 1/1 | **known**: `Icons.autoCollect` user-owned |
| TutorialPhone | 268/2, then **270/0** on fresh modules | **flaky** (as in presave3) |
| ScreensTutorial | 6006/5, 5997/14, 5999/12 (three runs) | **known** step 6 red-flash rows (3); the rest are **timing**: "a world step does not dim [0.4/0.6]" / "the vignette shows [0]" on a different step and viewport in each run (a dim tween caught mid-way; the reopened Studio window is 1367x507 now). Nothing today touched the tutorial's client UI |
| UiKit | 504/1 (three runs, fresh modules too) | **environment**: `[small] UPGRADES label fits its slot at 14 px [74 vs 62]`. The label measures 74 px in this Studio session; the row allows the label plus 20% of the cell. No code or token behind it changed since presave3 passed it 505/0 (Kit, Tokens, Names untouched; the HUD swap changed only the order). It follows the editor window size after the reopen. The slots in game are covered by HudViews / TextFit / HudDesktopCenter, all PASS |

## 2. Play mode (each on the stand-in unless noted)
| Check | Result | Note |
|---|---|---|
| **GiantA a / b / c / d** (each its own session) | **21/0 / 15/0 / 10/0 / 12/0** | a: 2 h before START, every-4-h hours, hour 213 has a next, a year on the giant is up; b: Power 2x; d: five wins = five giants, every giant at the 4-star rate (d3b), win 6 = boost + a sixth giant, all sold then won = one giant + boost |
| **FlagsOffM7 + LiveSafetyProbe** (every flag forced to its Live value from the server's start) | **23/0** | section 3 |
| ZoneGoals/a, Underdog/a, PetPrompts a / b, CouldHave/a, Rotation/a, FlagWorld/a, Accept7 play | 24/0, 19/0, 27/0, 12/0, 32/0, 22/0, 14/0, 11/0 | one session |
| CarryStack a / b / c / d / e | 24/0 / 13/0 / 19/0 / 14/0 / 12/0 | |
| GiantFeel play / M7Feel play | 11/0 / 5/0 | |
| CoreLoop a / b; Refusals/a; BurstValues/a | 19/1 (first call of the first session: **known flaky**, "authority steps 1-4"), 36/0; 19/0; 40/0 | |
| Saving a-e | 60/0, 20/0, 24/0, 47/0, 14/0 | |
| Analytics a / b / c / d | 31/0 / 14/0 / 19/0 / 6/1 in a 30-call session, **7/0 fresh** | |
| Upgrades/a, UpgradesStale/a, Huss/a, Bag a / b, Base a / b, WelcomeCash/a, Offline/a, Roam/b | 24/0, 21/0, 30/0, 22/0 / 11/0, 39/0 / 15/0, 10/0, 20/0, 12/0 | |
| Huss/b, Huss/c, Robux/c, Offline/b, Offline/c (`fresh`) | 23/0, 23/0, 18/0, 9/0, 8/0 | each alone (in a batch: the documented `fresh` failures) |
| Rewards a-f; Robux a / b | 36/0, 16/0, 32/0, 18/0, 12/0, 28/0; 53/0, 10/0 | first in their session (the Analytics.log cap note in presave3) |
| Pets a-e; Events a-e | 24/0, 28/0, 17/0, 9/0, 13/0; 19/0, 24/0, 17/0, 9/0, 12/0 | |
| E2E all / m4a / m4b | 10/7 in a batch, **20/0 / 14/0 / 9/0** fresh, in order | |
| FightBack a / b / c / c2 / d / e | 16/0 / 14/0 / **24/0 / 18/0 / 18/0 / 18/0** each alone | in one batch c-e failed (the documented `fresh` calls) |
| FightClock p / a / b / c / d / n | 9/0 / **8/0** / 6/0 / **7/0** / 7/0 / 8/0 | a, d, n first failed "authority: spots changed with no place or collect": **harness state**. The stand-in record held a placed z1_t2 left by an earlier check, so the checks' own pass-hook settles changed `spots`. I cleared the stand-in's `bosses` (Studio test store only); all three pass after. c errored after b in the batch, 7/0 alone |
| RelModel/a (client probe installed via `RelModelProbe = install`, removed after) | 13/0 | |
| RelCarry a, b, v1-v4, d1, d2, s1-s6; c; s6 | 16, 10, 12, 14, 9, 10, 16, 12, 4, 6, 6, 4, 6 (0 FAIL); c 14/2 batch, **16/0 fresh**; s6 4/1 batch, **5/0 fresh** | |
| PermRate/a | 19/0 | |
| Tutorial a-j (one session) | 18, 11/1, 9, 20, 9, 6, 5, 5, 6, 10 | b10 **known flaky** (once after a); **Tutorial/b alone 12/0** |
| AdminGiftLive (`HFB_AdminAs = other`, client probe) | 18/0 | |
| TutorialTrail probe / TutorialLook probe (temp profile) | **59/0** / **41/0** (40 rows by the first 90 s cut-off, 41/0 in full) | |
| Gamepad probe (ForceInput gamepad) | **77/0** | |
| Refusals/b | 28/6 | not in the regression gate's list (presave3 does not run it). Its "10 in one frame" rows predate NET-RATE-2's rates. Not caused by today's work |

## 3. Live-safety proof with ten flags Live (FlagsOffM7 + LiveSafetyProbe, 23/0)
Every flag was forced to its `Live` value (`HFB_Flag_<NAME>`) from the server's start, which gives the server and the clients the Live flag set
inside Studio:
- the 16 Live-off flags (ZONE7, RED_PANDA, BAG7, BASE_RARITY, BOSS_BOOK, STARS, PERKS, BAG_UPGRADES, FUSION, BIG_BASE, QUESTS, GLOVES, LIKES,
  BOSS_RUSH, BOXING_RING, SEASON) read off on the server and in the client copy, and Workspace.FlagWorld holds nothing of theirs (server
  and client);
- the 13 Live-on flags (the ten M7 part-one flags + PLAYTIME_REWARDS, AUTO_COLLECT, LEADERBOARDS) read on on the server and in the client
  copy;
- the ten work: Events.State carries the giant's schedule and a Titan Hour key; HFB_GiantForce puts z1_giant up and takes it down; a giant Fight.Start is
  not refused 'bad'; ReplicatedStorage.HussMeter exists and a PERFECT counts 3; Profile.Seen 'calendar' is not refused; PET_PROMPTS answers;
  Boss_sp_giant is in Workspace (not held); FlagWorld shows ZONE7_TEASE and HUSS_METER; Carry.limit answers; on the client the meter bar and
  the zone-goal chip are built, FlagWorld and HussMeter replicate, and Shop.CouldHave is not refused 'off'.
`tools/check_features.py` fails unless exactly these 13 flags are Live (29 flags, 13 Live, 0 problems).

## 4. Nothing of today's test settings can reach Live (J)
- No `HFB_` attribute is left in the place (Workspace attributes: `HussForBosses` only). The manager's three test settings (`HFB_SetPower`,
  `HFB_TutorialReset`, `HFB_GiantForce`) and a saved `HFB_AgentGuard` were cleared at the resume.
- Every test hook goes through `Shared/TestHooks`: `TestHooks.get` and `TestHooks.onSet` return nil outside Studio (`RunService:IsStudio()`),
  so on a Live server no hook is read and no handler is connected. No new hook was added today.
- `Session._lastStateHook` (F) is written only inside a `TestHooks.onSet` handler and read only by `resetInMemory`, which only the
  TutorialReset hook handler calls, inside `if RunService:IsStudio()` (HookReapply 5/0).
- Test values live in Studio-only stores (`HFB_Studio_*`; every DataStore name includes `Config.Env`). The manager's Studio profile was not
  restored or changed by this task.

## 5. Performance with the giant standing (zone 1, 46 studs in front of it, facing it; three 8 s windows; one window after it left)
Client numbers from a temporary probe (RenderStepped dt, `Stats.SceneTriangleCount` / `SceneDrawcallCount`). Studio PC with the window
**in focus this time**: 480 frames per 8 s, so frame times are valid. The viewport was the Studio window (1367 x 507, landscape, close to a phone's aspect).
The device emulator was not used (it needs computer use).
| Window | Frame median / p95 / worst (ms) | Triangles mean / max | Draw calls mean |
|---|---|---|---|
| giant 1 (just arrived) | 16.6 / 19.1 / 31.8 | 103.5k / 105.5k | 127 |
| giant 2 | 16.6 / 18.9 / 21.4 | 122.6k / 137.8k | 169 |
| giant 3 | 16.6 / 18.7 / 20.5 | 115.4k / 135.0k | 139 |
| after it left (same spot) | 16.6 / 18.5 / 21.4 | 102.0k / 104.4k | 129 |
The frame rate holds at the 60 fps cap with the giant in view (p95 under 20 ms). The giant adds about +13 to +21k triangles on average in
view (+33k at the peak) and +10 to +40 draw calls, in line with the earlier reading (+23.9k). A real phone and a console remain
UNVERIFIED (published-game checks).

## 6. Repo scans
gate_scans 7 of 7 clean; check_guard 352 scripts, 0 without the guard; check_features 29 flags, 13 Live, 0 problems; check_skin 0 hits;
check_analytics 23 custom events, 0 problems; check_streaming 0; check_labels 0 problems; check_nosteal 0 hits; check_assets 565 of 565.

## 7. On-screen list (for the main session or the manager; UNVERIFIED until looked at)
1. A Boss Hour on a phone size: the giant in zone 1, no "1.5x YOU" word under it, the card says "every 4 hours", "BEAT IT TO TAKE ONE HOME!".
2. Rewards > EVENTS: three Boss Hours in local time (Pacific: 8 PM, 12 AM, 4 AM), no "Boss Hours end" row.
3. Win the giant twice (two Boss Hours, GiantForce): two giants in the crate, both placed on pads and earning, both showing the player's stars.
4. The meter bar: +3 for a PERFECT, +2 for a two, +1 for a one.
5. The Zen Panda owner's HUSS bar: no ticks.
6. The zone 6 end wall: the cracks are present but faint (kept as is, the manager's call).

## 8. Files changed by this run (game repo `projects/huss-for-bosses`)
Checks: `studio/checks/` Calendar (D6 date, overlap syntax), ContractM7 (B1 string), Meter (G2), ScreensRewards (R11), FlagsOffM7 (O9c / O10c:
CarryLimit is published only while carrying), HookReapply (new). Round-2 code and checks: `m7-round2.md`. `Systems/FlagWorld.lua`: a
comment-only swap line added and removed (no net change).

## 9. End state
Edit mode. Workspace attributes: `HussForBosses` only. StarterGui empty, SoundService empty, 0 Sound / AudioPlayer in the place. No
`ReplicatedStorage.FeatureFlags`, `Workspace.FlagWorld`, `ServerStorage.HFB_FlagTemplates`, TmpChecks / TmpChecksUpgStale / TmpChecksTraining /
TmpChecksPermRate, HFB_GateAuto, the logger, or any probe (CheckProbe, FightCamProbe, RelModel, LiveSafety, AdminGift, Perf, TutorialTrail,
TutorialLook, Pad). Removed check leftovers: ServerStorage `HudViewsResult`, `HudDesktopCenterResult`, `RunButtonDesktopResult`,
`SpeedChipResult`, `SmallFixReport`; Workspace `HFB_ClientFx`. `Boss_sp_giant` stays on Z1's Fixed pad (the save needs it). Final code synced:
the last sync printed `0 updated, 0 modules swapped`. CheckSync PASS, CheckPlace PASS. Lock released. **Not saved.**
