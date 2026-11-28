# M4 gate run (M4-50), scripter-m4gate, 2026-11-28 (sonnet)
Studio MCP, `studio` lock `scripter-m4gate`. Everything below ran on one sync of `src/` (152 files, 13 updated, the Pets resend and the Audio triggers) and `studio/` as of 10:2x-11:3x. Each play call is its own fresh session (budget 35 to 52 s; `MovesM2Real/z2z5` split in two because the pair ran past 60 s). Wiring: `GateData.ROWS4` (F1 to F14), `Gate.lua` mode `summary4`, `tools/gate_scans.py` (+`check_assets`). The lock lapsed once at ~10:55 (20-minute lease, no renewal) and `scripter-friction` held `studio` for about 14 minutes; the gate's TmpChecks stayed installed meanwhile (see lessons). After that I synced again (nothing of mine changed) and went on.

## The pets finding (item 1)
Not reproduced as a server fault. On a fresh profile Roblox's real pass answers land 1.9 s after the join, `Pets.shown` = `pet_power, pet_cash, pet_zoom` and `Pets.State` is sent at once (new check `Pets/d` 8/0); a client with the Pets controller up draws the three pets 3.1 s after the join (probe, fresh profile). Most likely causes of the orchestrator's look: (a) the join's `Pets.State`/`Pets.Followers` reached the client before its handlers were connected and nothing sent them again until a change (a RemoteEvent with no handler yet is dropped), (b) an unfocused Studio window: the pets are only parented to the world by the RenderStepped follow step. Fix: `Systems/Pets` sends State + Followers again 4 s and 10 s after the profile is live (`Config.Pets.RESEND_S`); idempotent on the client. After buying one: `Pets/c` (confirmed purchase puts it first, once). TEAM CALL M4-GATE-1.

## Sound triggers (item 2)
Built in `Controllers/Audio` (all silent, ids 0): carry steps + landing step, `pop_deflate`, `crate_knock`, spin ticks, pet chirp (budget one per 20 s). Not built: "boss number turns green" (no such UI element; the affordable-dot tick exists). `AudioM4` 62/0 with a row for each. TEAM CALL M4-GATE-2.

## Result: M4 rows F1 to F14: 7 PASS, 3 FAIL, 4 UNVERIFIED
| Row | Status | Detail |
|---|---|---|
| F1 feedback list fires | PASS | `edit:Feel` 54/0, `edit:AudioM4` 62/0 (alone). Seen/heard parts: UNVERIFIED, hooks `HFB_FeelShow`, `HFB_AudioShow`, `HFB_FxShow` |
| F2 sound wiring, ids load, mix | **UNVERIFIED** | counts only (AudioM4 62/0, dry mode); all 83 M4 ids are 0, nothing is audible or loadable. Manager/orchestrator: after the upload, `HFB_AudioShow = <key>` per key and listen |
| F3 sync 60/30/15 | PASS | `SyncTest` 60: 2/0 (worst beat lateness 16.0 ms, F start 0.006 ms), 30: 2/0, 15: 2/0 |
| F4 particles, no soft texture/light/flash | PASS | `BossFx` 105/0, `Feel` 54/0 |
| F5 avatar clips on every client | **UNVERIFIED** | a second client cannot run through the MCP; owner's clips: E2E all 20/0. On screen: second client sees the jabs and the carry |
| F6 sound files measured | **UNVERIFIED** | nothing uploaded; `tools/audio` measures `assets-src/audio/m4/final/` before the upload |
| F7 events server | PASS | `Events` a 15/0, s 6/0, s2 10/0, b 24/0, c 17/0, d 9/0, e 12/0 |
| F8 event banner | PASS | `ScreensEvent` 356/0, `E2E/m4a` 14/0, `E2E/m4b` 9/0. Look and gamepad focus UNVERIFIED, hook `HFB_EventStart` (`titan,zone=1,now=1`, `rush,zone=1`) |
| F9 pets on a new profile | **FAIL** | server rows PASS: `Pets` a 24/0, b 27/0, c 17/0, **d 8/0**. FAIL is the client probe `PetsClient`: 28 PASS then `FAIL probe ran without error (HFB_PetsProbe:266: attempt to index nil with 'Position')`: step 7 reads `fakes[r.owner]` for every pet record and now meets the REAL account's own default pets (its three real passes show pets with no hook). A probe isolation problem, not a game assertion; owner `studio/checks/PetsClient.client.lua` (skip records whose owner is the local player). The same probe passed 36/0 at M4 integration, before the follow default was wired in the client probe's run |
| F10 end to end | PASS | `E2E` all 20/0, m4a 14/0, m4b 9/0 |
| F11 performance, 136 placed | **UNVERIFIED** | `Perf136` is a 7-minute timeline, not re-run; M4 integration measured every budget met (`m4-integration.md` section 6). Changed since: `Systems/Pets` (a resend), `Controllers/Audio` (timed loops). Phone FPS/heat: manager's two-device list |
| F12 asset ids | **FAIL** | `edit:Assets` 1/1: `every non-zero id belongs to the group 432262304` (58 of 151 ids owned by the manager's USER: 7 pet textures, 29 pet meshes, 22 meshes of z2_t5, z3_t3, z4_t5, z5_t3, z6_t5); all 151 LOAD; `check_assets` 151/151 in `assets.md`. Fix is the main session's re-import under the group (on-screen list 7 in `m4-integration.md`) |
| F13 scans | PASS | check_guard 132/0, check_skin 0 hits, check_labels 0 problems, check_streaming 0, check_nosteal 0, check_assets 151/151 |
| F14 M3 rows G1 to G22 still pass | **FAIL** | 15 PASS, 3 FAIL, 4 UNVERIFIED, see below |

## M3 rows G1 to G22 again: 15 PASS, 3 FAIL, 4 UNVERIFIED
| Row | Status | Detail |
|---|---|---|
| G1 | PASS | Huss a 30/0, b 23/0, c 22/0, d 17/0, e 6/0, e2 6/0; NoDelay 10/0 |
| G2 | **FAIL** | only `FightCamera`: `a` 7/1, `a2` 6/2, `b2` 5/3 (`b` 8/0). First failing line: `M126/zneg-press-on-entry FAIL real 2208x487 box[0.49,0.31,0.62,1.09] ... boss box corners outside the viewport by WorldToViewportPoint`: on the REAL Studio viewport (2208x487, aspect 4.5) the boss box's bottom is 1.01 to 1.13 of the screen height (its feet just under the bottom edge) in the lunge; phone 874x402 and 1280x720 pass in every call. Integ2 saw the same one-off on this viewport (`b2`) and then passed 8/0; today 3 of 4 calls fail, so it is not a one-off. Owner `Controllers/Fight.lua` camera framing / `Config.Fight.CAMERA`, or the check's real-viewport row. A look item: an extreme-wide window |
| | | Every other G2 call PASS: CoreLoop a 20/0 and b 36/0, Refusals 19/32, BurstValues 32/29, NoDelay 10, Punch2 2/2/2, Bag 22/11, Zones 8/6, WalkSpeed 11, Base 37/15, Upgrades 18, Offline 20/9, Rebirth a 19, b 7, c 8, Robux 53/10/18, Spin 21, FirstSession 33/0, Saving a 59, b 20, c 24, d 42, FrogMoves 15, Curves 5, edit: CheckSync 7, CheckSkin 13, Refusals live 6, BoughtScan 2, HudViews 287, PerfectFloat 74; scans clean |
| G3 hub | PASS | `BuildHub` 21/0 (re-run in the place). Jump over a wall not re-run |
| G4 plots, G5, G6 world | PASS | `Plots8` 20/0, `World` 30/0 |
| G7 hazards | PASS | Hazards a 28, b 26, c 9; `HazardWay` 32/0 |
| G8 models | PASS | `StandIns` 10/0, `CheckSkin` 13/0, `MovesM2Real` z4z6 53/0, z2 28/0, z5 28/0, z3 28/0, `FrogMoves` 15/0 |
| G9 stud look, UI | PASS | `UiKit` 495, `UiLook` 346, `HudViews` 287, `ScreensA` 2167, `B` 990, `C` 4927, `Up` 1776, `Pets` 415; check_labels clean |
| G10 assets | **FAIL** | ownership, as F12 |
| G11 run times | PASS | `Plots8`, `Hazards/c`; `HubMeasure` not re-run |
| G12 boss moves | PASS | `MovesM3` 179/179/13, 0 FAIL |
| G13 rarity mix | PASS | Zones a 8/0, Roam a 19/0 |
| G14 roaming | UNVERIFIED | Roam a 19/0, b 12/0, c 25/0 PASS; the client probe `RoamClient` was not re-run (carried 19/0 at integ2) |
| G15 auras | PASS | `BossFx` 105/0, `Feel` 54/0 |
| G16 cash upgrades | PASS | Training a 22, b 24, c 14 |
| G17 pets | **FAIL** | as F9: server PASS, client probe error at its line 266 |
| G18 no stealing | PASS | check_nosteal 0, Saving c 24/0, Robux b 10/0 |
| G19 skin check | PASS | CheckSkin 13/0, SkinCheck3 save 5/0 then load 7/0 back to back, stub CoreLoop a 20/0, b 36/0, check_skin 0 |
| G20 performance | UNVERIFIED | `Perf136` not re-run (as F11) |
| G21 section 13 | UNVERIFIED | paper row, the orchestrator reads |
| G22 stud look | UNVERIFIED | eyes (OS7); `StudLookCheck` 6/0 at integ2 |

## Transient FAILs on the first pass, each PASS on its own rerun (state or ordering, not a code change)
`CoreLoop/a` 19/1 (`authority: steps 1-4 ...`) then 20/0; `FirstSession/all` 32/1 (`13a the arrow stays on the cash pad while the wallet is $1 short ... upgrade at cash 38, cost 39`: the friction agent was changing the first-session arrow at that time) then 33/0; `Saving/a` 58/1 (`a/ForceSave hook`, flaky as at M3) then 59/0; `edit:AudioM4` FAIL (`Feel bossHit got {}`) when run after ScreensUp/ScreensPets in one batch, 62/0 alone: it depends on no Pets/Spin modal state left by the screen checks.

## On-screen and listen list (UNVERIFIED until someone looks or listens; hooks)
1. Sound: all 83 ids are 0. After the upload, `HFB_AudioShow = <key>` plays a key once; new triggers: carry a boss and walk (steps, landing, drop it and wait 5 s for the deflate), spin (ticks then the reveal), a boss arriving in the crate, a pet chirp (about one per 20 s with a pet out).
2. Feel: `HFB_FeelShow = <event>`, `HFB_FxShow`, `HFB_PetForce` (pets without owning).
3. Events: `HFB_EventShow`, `HFB_EventStart` (`titan,zone=1,now=1` / `rush,zone=1`): look, banner, gamepad focus.
4. Fight camera at 2208x487 (G2): start fights from the side and head-on at that window size.
5. Pets on a new profile: join, count three pets within about 4 s (the resend covers a lost first send); keep the Studio window focused.
6. The stud look (OS7) and the 58 ids' re-import under the group.

## End state
Test profile: WIPED, new player (power 0, cash 0, no petsShown, no zones). `get_studio_mode` = stop. Gate cleanup: 0 `HFB_` attributes, no TmpChecks, no probes (HFB_PetsProbe, HFB_EBProbe removed), marker true. Lock released. Repo scans after the last edit: all 6 clean. Not saved in the place; nothing committed. Changed (game repo): `Systems/Pets.lua`, `Config/Pets.lua`, `Controllers/Audio.lua`, `Config/Audio.lua`; checks and gate: `studio/checks/Pets.lua` (phase d), `AudioM4.lua`, `GateData.lua`, `Gate.lua`, `tools/gate_scans.py`; docs: `decisions.md`, `lessons.md`, `board.md`, `m4-05-sound-wiring.md`.
