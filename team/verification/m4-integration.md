# M4 integration + M3 gate close (scripter-integ2, 2026-11-28, opus)
Studio MCP, `studio` lock `scripter-integ2` (renewed to 60 min). Every play call in its own fresh session unless noted.

## 1. Sync, syntax, play start
| Step | Result |
|---|---|
| mtimes | last `src/` write 07:46 (Audio), `studio/` 09:03 (GateData); no other agent editing |
| Full sync 09:07 | `DevSync: 152 files, 0 updated, 0 removed` (the place already held the 07:46 files) |
| Syntax, synced scripts (`loadstring` on every DevSync script, edit mode) | 152 compiled, 0 errors |
| Syntax, `studio/` scripts (fetched over the sync, wrapped as the loader does) | 116 compiled, 0 errors |
| Play start, 20 s, `HFB_ClientLogProbe` in ReplicatedFirst | server 0 errors, 0 warnings; client `err 0, warn 0` (`[HFB] client up: skin=brickbrawl`) |

## 2. M3 gate FAILs (each call alone in a fresh play session; edit checks after a sync that swapped every module)
| Call | Was | Now | Which side was stale, and the fix (TEAM CALL) |
|---|---|---|---|
| `Bag/b` | 10/15 | **11/0** | CHECK. It forged the ring-era `Punch.report`, which since M3-07 answers `retired` to every report. Phase b keeps Bag's own rows (toggles, Bag.State flags, Bag.value/gains x rebirth x 2x Power on the release grades); the auto burst rules are `Huss/d`, `d2` (M4-INT-1) |
| `Base/b` | 13/1 | **15/0** | CHECK. "$80 for the same 10 s" predates M3-06 SF2 (a pass flip settles every pad at the OLD values first). Now: the 10 s past stay $40, the next 10 s pay $80 (pad $120), income 8/s (M4-INT-1) |
| `Rebirth/a` | 17/2 | **19/0** | CHECK. Its setup wrote `settings = { music, effects }` without the M3 Feel booleans; `Schema.validate` now requires `shake`/`reducedMotion`, so the whole mutate was refused (`[HFB] Session.mutate refused, nothing applied: settings`) and the kept row compared stale values. No save key was missing |
| `Curves/a-good10` | 4/1 | **5/0** | CHECK. The paper 3.67 was the ring's (AutoTap good + 70 ms). AutoTap good is AutoRelease near (middle of the EARLY near band); the figure is now computed from `Config.Punch`: 4 / (h + busyAfter) = 4.49, measured 4.395 (-2.2%, one frame of latency) |
| `FightCamera/a`, `/b` | 5/5, 0/5 | **a 8/0, a2 8/0, b 8/0, b2 8/0** | BOTH. CHECK: the probe stood next to the pad-era template boss at `z1_fixed`; ported to the zone 1 anchor roamer (spots are fractions of its fight range; measures the boss the fight really holds); 2 spots a call (60 s limit). GAME: the fight camera was framed once at the start, before the roaming boss snapped to its held spot and turned, so a side start put its long side toward the camera (box bottom at 1.18 of the screen). `Controllers/Fight.lua` now follows `frameBoss` for `Config.Fight.CAMERA.SETTLE_S = 1.2` s (eased 0.25 a frame, RenderStep at Camera priority between Feel's undo and shake), then holds still as before (M4-INT-4). One earlier b2 run failed zpos-near on the REAL Studio viewport (2208x487) while the boss lunged; a traced rerun showed the camera steady at 10.4 studs for 3 s; b2 re-ran 8/0. Phone 874x402 and 1280x720 framings passed in every run |
| `scan:check_streaming` | 0/1 | **0 hits** | GAME. `Controllers/Audio.lua` looked its own client-made folder up by name in the streamed Workspace (271, 1465). It now keeps the folder by reference and never searches Workspace (M4-INT-2); no `stream-ok` marker added |
| `edit:ScreensA` | 2162/5 | **2167/0** | CHECK. `Hud.open("pets")` answered true because the Pets screen registers since M3-F9-6 and the row REALLY OPENED the Pets screen and never closed it. Now tests a slot nobody registers |
| `edit:ScreensC` | 4717/10 | **4927/0** | CHECK (caused by the ScreensA row above). The offer correctly waited: a `Modal_Pets` was open (detail added to the row: `modals=Modal_Pets`). The Pets modal state lives in the module and outlived ScreensA's GUI; after a sync that swapped the modules and the ScreensA fix it passes. No change to `Ui/StarterOffer` or `Controllers/Shop` |
| `edit:Feel` | 48/3 | **53/0** | GAME, `Controllers/Feel.lua` (not the `eventAnnounce` row: it has only a haptic). Each frame Feel took its offset back out with `lastWritten * lastOffset:Inverse()`; on a camera nobody rewrites (the fight camera, during a hit stop) float32 rounding shrank the rotation a little every frame, `|LookVector|^2` fell to 0.999999 after ~6 frames, `same()` (dot > 0.999999) said "the owner moved it", and Feel built its shake on its own shake, which then stayed in the camera (peak 13.67 studs, never at rest). Fix: keep the owner's base CFrame (`lastBase`) instead of re-deriving it, compare unit vectors (M4-INT-3). Now: stacked peak 0.687 <= 2.509, rest 1.28 s, exact; NEW row: a still fight camera through 30 perfect releases with hit stops and the hold bar running peaks 0.726 and returns exactly (0.00000 studs) |

## 3. The UNVERIFIED rows
| Row | Result | How |
|---|---|---|
| G10 assets | **FAIL (ownership only)** | NEW `studio/checks/Assets.lua` (edit): 151 non-zero ids in the brickbrawl skin (Image 73, Mesh 58, Animation 12, Audio 8). **Load: all 151 PASS** (preloaded through an instance of their kind; a bare content string fails for meshes in edit mode). **Owner: 93 group, 58 the manager's USER 28683760**: the 7 pet textures, 29 pet meshes and 22 meshes of z2_t5, z3_t3, z4_t5, z5_t3, z6_t5 (Studio's Importer uploads under the signed-in user). They work (no use restriction on meshes/images); the approval says group-owned, so a re-import under the group is the main session's (on-screen list). NEW `tools/check_assets.py`: 151/151 in `assets.md` after adding the 32 pet ids it lacked. **Not uploaded yet (id 0), listed, not failures:** Icons `event, focus, mult, pets, rareRush, sell, titan, vault` and the 7 pet portraits `pet_brawler, pet_cash, pet_focus, pet_guard, pet_power, pet_vault, pet_zoom`; all 83 `Sounds.m4` keys (167 take slots, music 2) |
| G21 section 13 | **UNVERIFIED (paper)** | Measurable parts are covered by scripted rows: lighting/property existence and Space Baseplate (`World`, `ZoneLighting` 32/0), 1-stud tile and UI tile (`UiKit` 495/0, `StudLookCheck` 6/0), 17 spots/pads/crate (`Plots8` 20/0), hazard looks (`Hazards`, `HazardWay`), icons in place (`Assets` above), triangle budgets (`Perf136`, section 6), safe areas and the gamepad order (`HudViews`, `ScreensEvent` 356/0, banner pad link below), shop instance count (`ScreensC` 4927/0). What only a reader can settle: that each item is WRITTEN DOWN as decided in the files `m3-gate.md` names, and that the 30 designs and three body types are listed BLOCKED (board line 87 says `BLOCKED: manager: M3-B30, M3-B32, M3-B33`). Orchestrator: read the section 13 list against those files |
| G22 stud look | **UNVERIFIED (eyes)** | Scripted half: `StudLookCheck` 6/0 (5,639 visible parts: 5,613 studded Plastic, 3 Stud-variant, the smooth list as the builders make it). Why only eyes: Roblox draws the stud surface and fades it with distance and graphics level on the GPU; no API reads the rendered pixels, so "studs visible at 5 / 40 / 100 studs, levels 1 / 5 / 10" and "matches the grey part" cannot be measured by a script. On-screen step OS7 below |

## 4. M4 work run for the first time
| Check | Result | Fixes on the way |
|---|---|---|
| `AudioM4` (edit) | **62/0** (first run 58/4) | Coin run only for cash packs; emitter parts built with the pool; check: 2x Cash pass key, bag tier set silently, voices = plays - takeovers; then `titanArrive` decision (M4-INT-5) |
| `SyncTest` 60 / 30 / 15 | **PASS / PASS / PASS** (15: one rerun) | Check moved to AutoRelease perfect (AutoTap good is a near release now). Worst beat lateness 16.0 / 32.0 / 66.0 ms against 20.7 / 37.3 / 70.7; F start after t0 0.005-0.012 ms. The first 15 fps run failed one burst while the server dropped 4 test reports at its rate limit; the rerun dropped 0 and passed. **Huss sync unchanged from M1** |
| `BossFx` incl. section 9 Titan (edit) | **106 PASS, 0 FAIL** | none |
| `Feel` (edit) | **54/0** | G15 fix above; `titanArrive` row added |
| `Events` a, s, s2, b, c, d, e | **15/0, 6/0, 10/0, 24/0, 17/0, 9/0, 12/0** | none (the stale `HFB_Build*Log` attributes that failed them before are gone) |
| `ScreensEvent` (edit) | **356/0** | none |
| Banner on the REAL Events server (play, NEW probe `checks/EventBannerProbe.client.lua`) | **PASS** | titanSoon notice -> titanHere queued behind it -> big plate in/hold -> small banner `TITAN ZONE 1` with a live timer -> card opens/closes -> late join (fresh banner + respawn): banner at once, no big plate replay -> EventStop: titanGone notice, banner gone. **Gamepad:** with the banner up, the 3 first-row slots' `NextSelectionUp` is the banner button, its `NextSelectionDown` is set, it is Selectable |
| Titan patches (M4-INT-6) | **PASS** in E2E m4a/m4b | carried (client model Variant titan, BossFx tracks it), placed (client), saved, x5 |

## 5. End to end (`studio/checks/E2E.lua`, the real client; three calls, each a fresh session, in order)
| Phase | Result | Steps |
|---|---|---|
| `all` | **20/0** (31 s) | E1 join wiped and saving -> E2 tap/near/perfect = one/two/three, +13 -> E3 Run Speed via Upgrades.Buy -> E4 fight on the roaming anchor by the client's press -> E5 won by its releases -> E6 carried past the zone 1 log at carry speed, 0 hits -> E7 placed by E -> E8 $40 in 40 s, collected -> E9 pet_power: +16 perfect -> E10 leave/rejoin all saved |
| `m4a` (NEW) | **14/0** (23 s) | E11 Titan forced (EventStart): client got titanSoon + titanHere, banner `TITAN ZONE 1` -> E12 fight on `z1_titan` started by the client's press, won by its releases -> E13 carrying variant titan (server) and the client's model is a Titan tracked by BossFx -> E14 carried home at carry speed, placed by E: saved variant titan, pad $40/s = 5 x $8, the client's placed model is a Titan -> E15 a second fight refused `beaten` |
| `m4b` (NEW) | **9/0** (13 s) | E16 Rare Rush forced: client got rushStart, big plate `RARE RUSH ZONE 1` -> E17 Run Speed 2->3 and Hearts 1->2 through Upgrades.Buy from the client (Boosts hearts 3->4) -> E18 shop, spin, pets, upgrades, rebirth, settings, bag panel and the banner card each opened and closed by the client: 8/8, **0 client errors** -> E19 leave/rejoin: the Titan on spot 2 with variant titan, both levels, cash; the client draws it again |

## 6. Performance after M4 (`Perf136`, full timeline; phone profile = `HFB_FxQuality 1` + pets phone; Studio desktop, one client, 60 fps)
| Line | Budget | M3-50 | Now (M4 controllers live: Audio, EventBanner, Feel, BossFx Titan code) | Verdict |
|---|---|---|---|---|
| Scene triangles, 136 placed (+1 placed Titan), phone | <= 300k | 214,570 | **214,570** | PASS |
| Shadow draw calls, plots, phone | <= 120 | 73 | **73** | PASS |
| Scene draw calls, plots, phone | <= 150 | 54 | **54** | PASS |
| Client scripts per frame, plots, phone | <= 2 ms | 0.89 | **0.877** (Pets 0.285, BossMoves 0.182, Hazards 0.131; EventBanner 0.004, BossFx 0.016) | PASS |
| Client scripts per frame, zone 1, phone (4 forced tier 5/6 roamers) | <= 2 ms | - | **0.883** (BossMoves 0.321, BossVisuals 0.203); shadows 69, triangles 61,834 | PASS |
| Desktop plots | note | shadows 126 | shadows 65, scripts 0.998 ms (max frame 69 ms once, Pets 3.26 ms max) | note only (not chased) |
| Next to a live Titan with the banner up, phone (targeted 6 s window) | - | - | banner shown; BossFx Titans 1, full 1, 6.6 particles, 1 emitter; scripts 0.55 ms; shadows 5-23; triangles ~89k | no budget lost |
**No budget is lost.** Not seen: the ROAMING Titan's full aura in the camera's view in the timeline (the forced Titan roamed out of the probe's view, `titansFull 0` in the zone windows; its phone budget is the BossFx edit rows: 40 of 40 particles with a Titan and tier 6 bosses, the Titan keeps its aura). Shadow numbers need a focused window (an unfocused Studio reports 0). FPS and heat on a phone: not seen.

## 7. End state
- Repo scans after the last edit: check_guard 132/0, check_skin 0 hits, check_streaming 0, check_labels 0 problems, check_nosteal 0 hits, check_assets 151/151.
- Final play start (after the last sync, 152 files, 29 restored from the perf wrappers): server 0 errors / 0 warnings, client `err 0, warn 0`.
- **The Studio test profile (user 28683760, Studio DataStores) was WIPED at the end** (my checks had left Power 1e9, $9.9M and a Titan): the manager's play test starts as a new player. Live data untouched (Studio env only).
- Gate cleanup PASS (no TmpChecks, probes, HFB_ attributes; marker true); `get_studio_mode` = stop; lock released 10:20. **Place not saved** (File > Save is the main session's): it holds the 10:18 sync.
- New files: `studio/checks/Assets.lua`, `studio/checks/EventBannerProbe.client.lua`, `tools/check_assets.py`. Changed game code: `Controllers/Feel.lua`, `Controllers/Fight.lua`, `Controllers/Audio.lua`, `Controllers/Base.lua`, `Controllers/Carry.lua`, `Config/Fight.lua`, `Config/Feel.lua`. Changed checks: Bag, Base, Rebirth, Curves, ScreensA, ScreensC (detail only), Feel (+2 rows), AudioM4, SyncTest, StudLookCheck, FightCameraProbe, E2E (+m4a, m4b), Perf136.client, Perf136Srv, Gate, GateData. Nothing committed.

## 8. On-screen list for the main session (computer lock; each UNVERIFIED until looked at)
1. **The perfect huss in a fight at 874x402 and desktop** (the G15 fix): 20 perfect releases on a boss; the camera shakes and comes back to the same framing every time; no slow drift over a minute. Then leave the fight: the default camera turns normally.
2. **Fight camera settle** (M4-INT-4): start fights from the side and from very close on a roaming boss: the camera eases onto the boss in about a second while it turns, then holds still; the boss's feet stay on screen during its lunge; nothing over the Huss button.
3. **Titan** (`HFB_EventStart = titan,zone=1,now=1`): the gold-white aura and tint on the roaming Titan, the arrival (slam rings, rising cubes, sky beam) and its camera kick, the banner big plate then the small banner; carry it home (tint + modest aura on the head) and place it (modest aura, tinted) - placed size the plot's.
4. **Banner gamepad focus**: with the banner up, d-pad up from the first HUD row reaches the banner button, A opens the card, B/X closes, d-pad down returns to the first slot (Controller Emulator).
5. **Rare Rush** (`HFB_EventStart = rush,zone=1`): the blue big plate, the small banner, `rushEnd` notice at the end.
6. **OS7 stud look (G22)**: a built wall beside the manager's grey studded part at 5, 40 and 100 studs, graphics level 1, 5 and 10; and the plot from the bag pad.
7. **G10 ownership**: re-import the 7 pets (meshes + textures) and the five creatures z2_t5, z3_t3, z4_t5, z5_t3, z6_t5 with the Importer's creator set to the group, paste the new ids into `Skins/brickbrawl/Models.lua`, then run `checks/Assets.lua` (expect 2/0). Until then they work and are owned by the manager's account.
8. Listening (manager): nothing new is audible (all 83 M4 sound ids are 0).
