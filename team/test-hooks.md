# Huss for Bosses: test hooks

Read only in Studio through `src/ReplicatedStorage/Shared/TestHooks.lua` (`TestHooks.get(name)` is nil on a live
server, which warns once if any is set). Each hook is a Workspace attribute `HFB_<Name>`. **This list and
`TestHooks.HOOKS` must match**; a task that adds a hook adds it to both. Tests set hooks from the play-mode script
and clear them afterwards (`TestHooks.clearAll()` clears every listed hook). (`vault/patterns/test-hooks-gated-to-studio-and-listed.md`)

Kinds (v1, M1-01, `requirements/m1-contract.md` section L):
- **state**: the server applies the value once and clears the attribute. Systems read them with
  `TestHooks.onSet(name, fn)` (fires now if set, and on every later set; clears before `fn`) or `TestHooks.consume(name)`.
- **config**: read with `TestHooks.get(name)` while set; the test clears it.
- **client**: read by the client with `TestHooks.get(name)`, never consumed; the test clears it.

The test player is the one player in a Studio play session (state hooks apply to every player in the server; a
two-player test passes the target through module seams, M2).

## In the code
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| ForceSkin | `HFB_ForceSkin` | config | string | Loads `Skins/<id>` instead of `Config.SkinId`; read once when `Shared/Skin` is first required, so set it **before play starts** (the skin check uses `stub`) | M0 | `Shared/Skin` |
| SaveOff | `HFB_SaveOff` | config | boolean | No DataStore reads or writes; fresh unsaved profiles | M0 | save module (M2); at M1 nothing is saved anyway |
| AgentGuard | `HFB_AgentGuard` | config | number | Unix expiry; while in the future a join never loads the REAL `Players` store (temp profile, nothing read or written). Armed for 30 min by DevSync on every `studio/checks/` run and by GateRun; cleared with the other `HFB_` attributes at the end of an agent run. The manager's own play (no checks run) has no guard | M5 G2 | `Data/Session` (the manager's profile guard) |
| SetPower | `HFB_SetPower` | state | number | Power becomes this; `Profile.Changed` sent | M1 | M1-06 `Data/Session` or `Systems/Bag` |
| SetCash | `HFB_SetCash` | state | number | Cash becomes this; `Profile.Changed` sent | M1 | M1-06 |
| SetStrength | `HFB_SetStrength` | state | number | Punch Strength level (1..30) | M1 | M1-06 |
| SetSpeed | `HFB_SetSpeed` | state | number | Punch Speed level (1..10); `Punch.Schedule` re-sent | M1 | M1-06 |
| Wipe | `HFB_Wipe` | state | boolean | Session becomes a fresh profile (contract K) | M1 | M1-06 `Data/Session` |
| GrantBoss | `HFB_GrantBoss` | state | string | `<creatureId>[,key=value...]`: that boss goes on the player's head as if beaten (`Carry.State carrying`). M2 keys: `to=head\|crate\|<spot 1..17>`, `level=<1..20>`, `bought=spin\|pack`, `buyer=<userId>` (default the player), `uid=<uid>`; M4: `variant=titan` | M1, extended M2, M4 | M1-11 `Systems/Carry`; M2-11 (spot, crate, level), M2-14 (bought, via `BoughtMark`) |
| PadFastBack | `HFB_PadFastBack` | config | number | Seconds; replaces `Config.Zones.ROAM.ANCHOR_BACK_S` (the anchor roamer's back time after a win) | M1 | `Systems/Roam` (was Zones' fixed pad) |
| LogForce | `HFB_LogForce` | config | string | `hit` = the log is on the carrier's path now; `clear` = it never reaches the carrier | M1 | M1-11 `Systems/Hazards` |
| ClockOffset | `HFB_ClockOffset` | config | number | Seconds added to the server's hazard and pad clock (income stamps, pad timers) | M1 | M1-11 `Systems/Hazards`, `Systems/Income`; M1-06 `Systems/Zones` |
| AutoTap | `HFB_AutoTap` | client | string | **RETIRING at M3** (replaced by AutoRelease; M3-07 removes it once no check sets it). `perfect` / `good` / `miss` / `mix` / `busy` / `early` / `lag` / `untimed` / `mash` (M2: untimed = one tap 0.3 s after landing, outside Good; mash = a tap every 0.1 s; honoured by M2-07): the real client path taps at landing + 0 (Perfect), + 70 ms (Good), not at all (Miss); busy = Good tap then a tap 100 ms into the burst (ignored); early = a tap 0.5 s before landing (ignored) then Good; lag = Good tap then one frame held 0.45 s (beats 2 and 3 fire together); with AutoTap set, standing in a boss ring with no fight presses Huss once a second (starts the fight) | M1 | M1-07 `Controllers/TestClient` |
| AutoMix | `HFB_AutoMix` | client | string | Percentages `perfect,good,miss` for `AutoTap = mix`, e.g. `45,45,10`; for `AutoRelease = mix` (M3): `perfect,near,far,tap`, e.g. `30,40,20,10` | M1 | M1-07 |
| ForceInput | `HFB_ForceInput` | client | string | `touch` / `gamepad` / `keyboard`: `Input.kind()` returns this | M1 | M1-07 `Controllers/Input` |
| FrameCap | `HFB_FrameCap` | client | number | 60, 30 or 15: a busy-wait in Heartbeat holds each frame to at least 1/cap s (RenderStepped runs too rarely in a Studio play client) | M1 | M1-07 `Controllers/TestClient` |
| AutoInteract | `HFB_AutoInteract` | client | boolean | The client presses interact through `Input.fire("interact", "auto")` every 0.6 s: sends Grab or Place only when the prompt is up | M1 (M1-14) | `Controllers/TestClient` |
| ReportBeats | `HFB_ReportBeats` | client | boolean | After each burst the client sends `Profile.TestReport` `beats` with `BurstClock.log`; M1-14 adds `carry`, `base`, `log` reports every 0.4 s | M1 | M1-07, M1-14 |
| SetBoughtCash | `HFB_SetBoughtCash` | state | number | `boughtCash` becomes this (cash raised to it if lower) | M2 | M2-09 `Data/Session` |
| SetRebirths | `HFB_SetRebirths` | state | number | Rebirth count 0..10; multipliers and spot count follow | M2 | M2-14 `Systems/Rebirth` |
| SetZonesBeaten | `HFB_SetZonesBeaten` | state | string | `1,2,3` (or empty for none): the saved `zonesBeaten` | M2 | M2-10 `Systems/Zones` |
| SetTickets | `HFB_SetTickets` | state | number | `spinTickets` becomes this | M2 | M2-18 `Systems/Spin` |
| LeaveAt | `HFB_LeaveAt` | state | number | Seconds: saved `leftAt` becomes now - n, every placed boss's pad stamp moves back by the same n (M2-14), and the join's offline computation runs again (`Offline.Summary` if >= 60 s) | M2 | M2-14 `Systems/Offline` |
| ForceSave | `HFB_ForceSave` | state | boolean | Save the test player's profile now; result in `TestHooks.reports.save` | M2 | M2-09 |
| Leave | `HFB_Leave` | state | boolean | The leave path for the test player (carried boss returned, `leftAt`, final save, lock released); the player stays without a profile until `Rejoin` | M2 | M2-09 |
| Rejoin | `HFB_Rejoin` | state | boolean | Load the test player's profile again as a join (lock, migrations, offline) | M2 | M2-09 |
| Shutdown | `HFB_Shutdown` | state | boolean | The `BindToClose` save-all path without closing; result in `TestHooks.reports.shutdown` | M2 | M2-09 |
| FakeReceipt | `HFB_FakeReceipt` | state | string | `<shopKey>[,purchaseId]`: a product key calls the one `ProcessReceipt` with a fake receipt (same id twice = granted once); a pass key acts as `PromptGamePassPurchaseFinished(true)`; result in `TestHooks.reports.receipt` | M2 | M2-18 `Systems/Receipts` |
| PassOwned | `HFB_PassOwned` | config | string | `<passKey>=on\|off[,...]`: replaces Roblox's answer for those passes | M2 | M2-18 `Systems/Passes` |
| PolicyRandom | `HFB_PolicyRandom` | config | string | `ArePaidRandomItemsRestricted`: `on` = restricted, `off` = not, `fail` = the call fails (= restricted); `<userId>:on` targets one player, comma-separated | M2 | M2-15 `Systems/Policy` |
| SpinSeed | `HFB_SpinSeed` | config | number | Seed for the spin's `Random` (the 100,000-roll test only) | M2 | M2-18 `Systems/Spin` |
| AutoPlayer | `HFB_AutoPlayer` | client | string | `perfect` / `good` / `mix` / `untimed`: the TestClient plays the first session itself at that grade (bag until the nearest beatable boss, fight, carry home, place, collect, upgrade, buy Strength, on into zone 2). M3: also `near` / `far` / `tap` (`good` = `near`, `untimed` = `tap` until M3-07 renames the callers) | M2 | M2-21; M3-04 `Controllers/TestClient` |
| AutoRelease | `HFB_AutoRelease` | client | string | Replaces AutoTap for the release huss: `perfect` / `near` / `far` / `tap` / `over` / `mash` / `mix` / `early` / `double`. The real client path (`Input.fire` press and release) holds to the middle of the client's perfect zone (perfect), the middle of one near band (near), 0.05 s past the near band (far), 0.05 s (tap), never releases (over: the server's expiry), press and release every 0.1 s (mash), by AutoMix percentages (mix), presses 0.1 s into its own burst (early), or presses twice with no release (double: the second refused `holding`). M5 G1: `redline` (in a wind-up: lets go on the first frame at or after strikeAt - AutoMix ms, default 0, pressing first when idle) and `react` (lets go, or taps, AutoMix ms after the wind-up frame, default 300); both play `perfect` outside a wind-up. With it set, standing in a boss ring with no fight presses Huss once a second (starts the fight) | M3 | M3-04 `Controllers/TestClient` |
| SendLag | `HFB_SendLag` | client | string | `pressMs,releaseMs`: the client waits this long before sending `Punch.Press` / `Punch.Release` (simulated latency and jitter; `heldS` stays the real hold) | M3 | M3-04 `Controllers/Hold` |
| FxShow | `HFB_FxShow` | client | string | `<creatureId>:<what>` on the nearest tracked boss of that creature: `aura` (forces the standing aura for 12 s), `windup`, `impact`, `lastHeart`, `enrage`, `defeat`; M4-F10-3: `titanArrive` (makes that boss a Titan by setting its `Variant`, then plays the arrival), `titanAura` (Titan + forced aura 12 s), `titanDefeat`; M5-F-4 (the fight-back pieces, no fight needed): `fightWindup` (the wind-up held 1.0 s: raised pose, shake, red ring, "!", tint), `fightCounter` (stagger + yellow ring + burst), `fightHit` (a 0.8 s wind-up, then the blow and the ring on the avatar), `fightUnwind` (lowers a held wind-up and clears the telegraph). BossFx clears it after use; `walk`, `turn`, `pad1` to `pad4`, `notice`, `cheer` are left for BossMoves | M3 | M3-F4-1 `Controllers/BossFx` |
| FxQuality | `HFB_FxQuality` | client | number | `0` to `3` pins BossFx's quality level and stops its frame-time governor (clear to release): 3 desktop, 2 mid, 1 phone, 0 off | M3 | M3-F4-1 `Controllers/BossFx` |
| FxTexture | `HFB_FxTexture` | client | string | `empty`: particle emitters get `Texture = ""` (the empty-texture test of the requirement, section 6); `square` or unset: the skin's `Effects.square` | M3 | M3-F4-1 `Controllers/BossFx` |
| FxReport | `HFB_FxReport` | client (written) | string | Written by BossFx each second in Studio: `level=..;full=..;lite=..;emitters=..;particles=..;parts=..;tracked=..;frameMs=..`. Read by `studio/checks/BossFx.lua` | M3 | M3-F4-1 `Controllers/BossFx` |
| MovesReport | `HFB_MovesReport` | client (written) | string | Written by BossMoves each second in Studio while anything animates: `animated=..;walkers=..;padExtras=..;quality=..;updates=..`. Read by `studio/checks/MovesM3.lua`. BossMoves also honours `FxShow` (`walk`, `turn`, `pad1`..`pad4`, `notice`, `cheer`; it clears the attribute for those) and `FxQuality` (0 counts as 1) | M3 | M3-F2-1 `Controllers/BossMoves` |
| ForceRoam | `HFB_ForceRoam` | state | string | `<roamerId>=<creatureId>` (e.g. `z1_roam1=z3_t2`): that rolling roamer re-rolls into this creature now, at a new spawn point, for every player | M3 | M3-F1-1+F5-1 `Systems/Roam` |
| RoamLife | `HFB_RoamLife` | config | number | seconds (1..3600): replaces `Config.Zones.ROAM.LIFE_S` for lives that start after it is set | M3 | M3-F1-1+F5-1 `Systems/Roam` |
| FightCamDist | `HFB_FightCamDist` | client | number | Multiplier on the fight camera's distance on top of `Config.FightCamera.DIST_MULT` (1 = as configured, 1.2 = 20% further out); read live while a fight runs, a change re-frames in 1.2 s | fight-cam 2026-11-30 | `Controllers/Fight` (frameAt) |
| FightCamAz | `HFB_FightCamAz` | client | number | Degrees added to `Config.FightCamera.AZ_DEG`: swing the camera from the side toward the line behind the player (more = more of the boss's front; the side used is max(SIDE_DEG - AZ, 0)); read live | fight-cam 2026-11-30 | `Controllers/Fight` (frameAt) |
| FightLook | `HFB_FightLook` | config | string | `<creatureId>[,titan]` (e.g. `z1_t1`, `z2_t6`, `z3_t3,titan`): the play script installed by `studio/checks/FightLook.lua` (`HFB_FightLookServer`) starts a fight against that boss about 10 s after spawn and restarts it when it ends, so the fight camera can be looked at (`HFB_AutoRelease` redline counters every attack, Power 1/20 of the boss's, clock 120 s). Cleared by `FightLookEnd.lua` | fight-cam 2026-11-30 | `ServerScriptService.HFB_FightLookServer` (Studio only) |
| EventStart | `HFB_EventStart` | state | string | `titan[,zone=Z][,creature=zZ_tT][,now=1]`: `titanSoon` now and the Titan `SOON_S` later (`now=1`: at once); zone defaults to the highest present `zonesBeaten`, creature to a `TIER_ODDS` roll; refused while one is coming or up. `rush[,zone=Z]`: a Rare Rush now (an older one ends first); zone defaults to a random present `zonesBeaten` zone, else 1 | M4 | M4-F10-1 `Systems/Events` |
| EventStop | `HFB_EventStop` | state | string | `titan` / `rush` / `all`: ends it now. A coming Titan is cancelled; an up one closes and Roam takes it away at once (a running fight still finishes and pays); a rush ends with `rushEnd` | M4 | M4-F10-1 `Systems/Events` |
| EventTimes | `HFB_EventTimes` | config | string | `key=seconds,...` replaces `Config.Events` timers while set: `titanRoll`, `titanChance` (0..1), `titanGap`, `titanSure`, `titanLife` (read at spawn), `titanSoon`, `titanLeaving`, `rushEvery`, `rushJitter`, `rushLife`, `moreBatch` | M4 | M4-F10-1 `Systems/Events` (W5-FIX-A: key `rushFirst` = the first rush after the first arrival; rushEvery / rushJitter without it keep the old first rule) |

(M3-F9-4, 2026-11-28: no new hook either. A pet is forced through its pass key (`Config.Pets.PASS`), and `studio/checks/Pets.lua` names EVERY key of `Passes.KEYS` in PassOwned (the account owns the three M2 pet passes for real); FakeReceipt now takes the four new pet pass keys too. Passes.setAskFn is the module seam for a failed or a Roblox-confirmed answer.)
(M3-F6-1, 2026-11-28: no new hook either; `studio/checks/Training.lua` sets levels with `Session.mutate(..., Session.claim("Training"))` from server-side check code and lifts `Config.Training.BUY_RATE` at runtime, restored at the end.)
(M3-FC-1, 2026-11-28: no new hook. The new pet passes are forced with the existing `PassOwned`, e.g. `pass_pet_guard=on`; Passes.owns honours it for any key. Event and upgrade hooks are added by M4-F10-1 / M3-F6-1.)

## Reports from the client (`Profile.TestReport`)
Studio only. `Main.server.lua` calls `TestHooks.listenReports(Net)` once after `Net.serverInit()`; each report is
stored as `TestHooks.reports[name] = { userId, json, at }` (json at most 1 KB) and `warn`ed with `[HFB] TestReport`.
`TestHooks.reports._dropped["Family.Name"]` counts calls dropped by the rate limit in `Net.onServerEvent`.

## Studio-script switches (read only by `studio/` scripts, not by game code; not in `TestHooks.HOOKS`)
| Attribute | Read by | What it does |
|---|---|---|
| `HFB_PerfMode` | `studio/checks/Perf136.lua` | `static` / `install` / `read` / `remove` (M3-41; the script clears it). `install` patches timing wrappers into the place's synced scripts: sync `src/` after `remove` |
| `HFB_PerfOnly` / `HFB_PerfLod` / `HFB_PerfCarried` | `studio/checks/Perf136.client.lua` | M3-50, set in edit mode before play and cleared by `Perf136.lua` mode `remove`: `HFB_PerfOnly = plots` ends the timeline after the plots windows (plus three shadow diagnosis windows); `HFB_PerfLod = off` draws the 136 clones without `PlacedLod` (the before run); `HFB_PerfCarried = 8` brings back the 8 carried clones (the game draws only the owner's) |
| `HFB_CheckSkinNoArm` | `studio/CheckSkin.lua` | `true`: run the checks without arming part 2 (the script clears it) |
| `HFB_CheckAllMode` | `studio/checks/CheckAll.lua` | `prepare` / `install` / `arm` / `disarm` / `summary` / `cleanup` (M1-16; the script clears it) |
| `HFB_M126Spots` | `studio/checks/FightCameraProbe.client.lua` | `a` / `b`: which set of fight start spots the probe walks to (M1-26b; the runner clears it) |
| `HFB_CheckAllRows` | `studio/checks/CheckAll.lua` | the CHECKALL rows for `summary`, `;;`-separated (cleared by the script) |
| `HFB_GateMode` | `studio/checks/Gate.lua` | `prepare` / `install` / `arm` / `disarm` / `summary` / `cleanup` / `list` (M2-28; the script clears it) |
| `HFB_GateOnly` | `studio/checks/Gate.lua` | M3-50: comma list of edit-check ids (`edit:World,edit:Plots8`) that mode `edit` runs; the script clears it. Mode `summary3` prints the M3 gate rows G1..G22 (`GateData.ROWS3`) |
| `HFB_GateRows` | `studio/checks/Gate.lua` | the `GATE row` lines of the play calls for `summary`, `;;`-separated (cleared by the script) |
| `HFB_PlayStopValue` | `studio/checks/PlayStop.lua` | a fresh random Power the PlayStop play copy sets and the next edit-mode run reads back (M2-09; the script clears it) |
| `HFB_M207Phase` | `studio/checks/ClientPunch.client.lua` | `bag` / `fight`: which half of the M2-07 client probe runs (the runner clears it) |
| `HFB_CA_Step`, `HFB_CA_Arg` | `studio/checks/ClientA.client.lua` | `<step>:<n>` and its argument: the M2-12 client probe's step switch (the driver clears them) |
| `HFB_PadRun` / `HFB_PadRemove` | `StarterPlayerScripts.HFB_PadProbe` (installed by `studio/checks/Gamepad.lua` from `Gamepad.client.lua`) | `HFB_PadRun = true`: the gamepad probe runs once at Play (with `HFB_ForceInput = gamepad`, `HFB_SaveOff`, `HFB_TutorialReset`, all set by the install). `HFB_PadRemove = true` then the same run removes the probe and clears all of them (REL-CONSOLE) |
| `HFB_PetFencePlots` | `StarterPlayerScripts.HFB_PetFenceProbe` (installed by `studio/checks/PetFence.lua`, removed with `HFB_PetFenceRemove = true`) | optional `7` or `1,7`: which plots (1 left, 3 back, 7 right) the parked-pets-on-the-fence probe runs (a full run takes about 45 s; the MCP returns nothing past about 60 s, so run a plot at a time if slow) |
| `HFB_CheckProbe` | `StarterPlayerScripts.HFB_CheckProbe` (installed by CheckAll from `studio/checks/CheckProbe.lua`, removed by `cleanup`) | `fuzz` / `rate` / `moves` / `buy:<track>:<expect>` (one valid Upgrades.Buy, `checks/E2E.lua`) / `carry:<n>:<secs>:<walk>[:<drop>]` (what the client draws, REL-CARRY-7) / `walkto:<n>:<x>,<z>:<secs>` (the client's humanoid walks there, MoveTo, no PivotTo: REL-CARRY-10 / REL-HAZ-1, RelCarry d1, s5, s6): the client probe of Refusals phase b, NoDelay, E2E and RelCarry (the checks clear it) |
| `HFB_GiftUser`, `HFB_GiftPets`, `HFB_GiftStore`, `HFB_GiftMode` | `studio/GiftPending.lua` | ADMIN-GIFT pending gift for a UserId not in the server: the UserId (>= 1), pet ids (comma list of `Config.Pets.ORDER`), `Live` or `Studio` (no default), `write` / `cancel` / `read`. The script reads and clears all four first and refuses unless each is given. The only Studio path to the LIVE pending store |

## Reports kept on the server (Studio)
`TestHooks.reports` also holds `funnel` (list of `{ name, userId, t }`, `Systems/Funnel`), `save`, `shutdown`,
`receipt` (each written by the hook's owner above).

All hooks the build plan's "Test hooks" planned are now listed (M2-01, `requirements/m2-contract.md` section G).

## M3-F9-6 Pets screen (`studio/checks/ScreensPets.lua`)
| Hook | Read by | Values |
|---|---|---|
| `ScreensPetsShow` | `studio/checks/ScreensPets.lua` | `mixed` (2 owned, 2 follow) / `full` (all 7 owned, 3 follow, the limit toast) / `none`: leaves the screen in StarterGui; the script clears it. Neither set = the full check |
| `ScreensPetsVp` | same | `phone` (874x402) / `small` (640x300) / `tablet` / `desktop` / `desktop2`; cleared by the script |
Seams in `Ui/Pets` (no workspace attribute): `Pets._setBuyFn(fn)` (replaces the shop controller's buy: no prompt), `Pets._setSendFn(fn)` (replaces the `Pets.Show` send), `Pets.reset()`.
- 2026-11-28 (M3-F6-2): `studio/checks/ScreensUp.lua` reads two plain Workspace attributes (not `HFB_` hooks, like ScreensA's): `ScreensUpShow` = rich | poor | max | hidden | hearts8 | hearts5 | hearts3 and `ScreensUpVp` = phone | small | tablet | desktop; it leaves that view in StarterGui, and `ScreensUpShow = ""` then a re-run removes it. Test seams on `Ui/Upgrades`: `_sender(family, name, payload)` replaces the remotes, `_noGamepad` skips the gamepad focus.

## M3-F9-5 Pet follow visuals (`Controllers/Pets`)
| Hook | Attribute | Kind | Type | What it does | Honoured by |
|---|---|---|---|---|---|
| PetForce | `HFB_PetForce` | client | string | Comma list of pet ids (e.g. `pet_zoom`, or all seven): the LOCAL player shows exactly these (first 3 follow, the rest sit on top of the owner's plot fence, facing out; the row beside the bag only if no fence part is streamed in) whatever the server says. Pure visuals. Clear it to return to the server's list | `Controllers/Pets` |
Seams in `Controllers/Pets` (no workspace attribute): `Pets.seam.setRows / registerRoot / unregisterRoot / setPhone / pick / step / records / stats / clear / removeOwner` (used by `studio/checks/PetsClient.client.lua`).

## M3 Feel layer (`Controllers/Feel`, animator-vfx; `requirements/m3-feel.md`)
| Hook | Attribute | Kind | Type | What it does | Honoured by |
|---|---|---|---|---|---|
| FeelShow | `HFB_FeelShow` | client | string | One event of `Config.Feel.EVENTS` (`hussThree`, `hussNear`, `hussTap`, `hussOver`, `bagHit`, `bagHitBig`, `bossHit`, `bossHitPerfect`, `bossWindup`, `playerHit`, `lastHeart`, `hazardHit`, `bossDefeated`, `carryPickup`, `bossPlaced`, `incomeCollect`, `upgradeBought`, `petEquipped`, `zoneEntered`, `refusal`, `eventAnnounce`) or `damage`, `damageCrit`, `heartBreak`, `heartbeat`, `heartbeatOff`: played once on the fight boss or the nearest boss (else 12 studs ahead of the camera); Feel clears the attribute | `Controllers/Feel` |
| FeelOptions | `HFB_FeelOptions` | client | string | `shake=on\|off,reduced=on\|off` (either part alone): `Feel.setOptions` while set; the test clears it (clearing does not reset the options) | `Controllers/Feel` |
| EventShow | `HFB_EventShow` | client | string | `<announceKey>[:<zone>[:<creatureId>[:<seconds>]]]` shows that announcement in the event banner (`titanHere` and `rushStart` also set the local state, default life from `Config.Events`); `titan:<zone>:<creatureId>:<seconds>` or `rush:<zone>:<seconds>` set the state only (the late-join small banner); `clear` ends both. Read once and cleared by `Ui/EventBanner`; display only, sends nothing | M4 | `Ui/EventBanner` (M4-F10-2) |
| AudioDry | `HFB_AudioDry` | client | boolean | `true`: `Controllers/Audio` makes no real sound. Every request runs the normal voice, group-cap, variation and ducking logic and is counted (`Audio.counts`, `Audio.dropped`, `Audio.log`); no `Sound:Play()` is called, so a check can run silently. Clear it afterwards | M4 | `Controllers/Audio` (M4-05) |
| AudioShow | `HFB_AudioShow` | client | string | An M4 sound key (`hit_small`, `boss_defeat`, `ui_open` ...): Audio plays it once, 2D, and clears the attribute. A key with no wired id plays nothing. For the manager's listening and for on-screen checks | M4 | `Controllers/Audio` (M4-05) |
Seams (no attribute): `Feel.setup{ manual = true, camera, guiParent, fxParent, lighting, character, bag, clock, viewport }`, `Feel.step(dt)`, `Feel.play`, `Feel.counts`, `Feel.stats`, `Feel.flashLog`, `Feel.poolSizes()`, `Feel.cameraOffset()` (used by `studio/checks/Feel.lua`).

Retired at the M3 W3 integration (2026-11-28, scripter-integ) with the pads: `ForceRoll`, `PadsFast` (use `ForceRoam` / `RoamLife`).

## M3-21 Zone lighting (`Controllers/ZoneLighting`)
| Hook | Attribute | Kind | Type | What it does | Honoured by |
|---|---|---|---|---|---|
| ZoneLightForce | `HFB_ZoneLightForce` | client | number | 0..6: eases to that zone's `Skin.Lighting.zones` row (0 = hub = the base values captured at start) whatever the avatar's position. Clear it to follow the position again | `Controllers/ZoneLighting` |
| ZoneLightPhone | `HFB_ZoneLightPhone` | client | boolean | true applies the phone fallback (DepthOfField off, Bloom intensity and SunRays per `Skin.Lighting.phone`); false restores what was there. The test clears it | `Controllers/ZoneLighting` |
Seams (no attribute): `ZoneLighting.setup{ lighting, skin, manual, touch }`, `.step(dt)`, `.setZone(z)`, `.state()`, `.destroy()` (used by `studio/checks/ZoneLighting.lua`).

## M5 (M5-C-1, `requirements/m5-contract.md` section 5)
Declared in `Shared/TestHooks.lua` by the contract; each is honoured by the task named once it lands (until then setting
it does nothing). **Tutorial and reward checks never touch the manager's saved profile** (TEAM CALL M5-PL-9): they use
`TutorialReset` (a fresh in-memory profile) or `SaveOff`, never `Wipe`.
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| FightAttack | `HFB_FightAttack` | config | boolean | `false`: bosses never attack (no `Fight.Attack`, no `hit` hearts), for the M3/M4 fight checks. Unset or `true` = the M5 fight-back | M5 | `Systems/Fight` (M5-F-1) |
| FightWindup | `HFB_FightWindup` | config | number | Seconds (0.2..5): every wind-up lasts this long instead of `Config.Fight.ATTACK.WINDUP_S` x the rebirth factor (the on-screen look uses 2.0) | M5 | `Systems/Fight` (M5-F-1) |
| DailyDay | `HFB_DailyDay` | config | number | A UTC day number: Rewards treats it as today (else `floor(os.time()/86400)`): the 7-day track, the pause, the invite day cap | M5 | `Systems/Rewards` (M5-R-1) |
| DailyReset | `HFB_DailyReset` | state | boolean | The test player's daily track back to day 1, never claimed (works on an in-memory profile) | M5 | `Systems/Rewards` (M5-R-1) |
| GroupMember | `HFB_GroupMember` | config | boolean | Replaces `player:IsInGroupAsync` at a GroupClaim: `true` member, `false` not yet (Studio only) | M5 | `Systems/Rewards` (M5-R-1) |
| ReferredBy | `HFB_ReferredBy` | config | number | A user id read as `GetJoinData().ReferredByPlayerId` on a first ever join (Studio join data is empty); set it, then `TutorialReset` | M5 | `Systems/Rewards` (M5-R-1) |
| TutorialStep | `HFB_TutorialStep` | state | number | 1..14: the tutorial jumps to that step (`tutorialDone` false); 0 = not started. Saved only if saving is on: use it on a `TutorialReset` or `SaveOff` profile | M5 | `Systems/Tutorial` (M5-T-1) |
| TutorialReset | `HFB_TutorialReset` | state | boolean | The test player's session becomes a FRESH IN-MEMORY profile that is never saved (tutorial at step 1, every flag clear) and the join path runs again; the saved record is never read or written by it. Leaving play ends it | M5 | `Systems/Tutorial` + `Data/Session` (M5-T-1) |
| ZoneCardShow | `HFB_ZoneCardShow` | client | string | `<zone>[:first\|repeat][:rush][:titan]`: the zone strip + odds panel (first, default) or the one-line repeat strip (M6-ZS) from Config as if `Zones.Entered` came; read once and cleared; display only | M5 | `Ui/ZoneCard` (M5-ZC-1) |
| FunShow | `HFB_FunShow` | client | string | `open\|press\|gain\|spend\|bump\|bar\|numbers\|max\|badge\|attention\|burst\|rebirth\|reveal\|celebrate\|toast\|reduced\|upgrade\|equip\|grant\|chip\|ring\|shop\|revealspin`: plays that one moment of the fun layer on the phone and leaves its last frame up for 3 s (reduced: Reduced motion on for 6 s); display only, no remote | M5 | `Ui/FunShow` (M5-U-1) |
| FightTimeS | `HFB_FightTimeS` | config | number | Seconds (3..120): the fight clock's limit instead of `Config.Fight.TIME.LIMIT_S` (30), read at each fight start; the tutorial fight still has no clock. `CheckLib.begin` sets 120 for the legacy (M2-M4) checks unless `fightClock = true` | M5 W5 | `Systems/Fight` (W5-FIX-A) |
| PingOverride | `HFB_PingOverride` | config | number | Seconds (0..1): the measured ping for the SF1 lag allowance instead of the max of `GetNetworkPing` over 5 s (Studio's `SendLag` is invisible to it); honest lag rows set it to their lag | M5 W5 | `Systems/Punch` (W5-FIX-A) |
| NewcomerFights | `HFB_NewcomerFights` | config | number | 0..3: replaces the saved count of newcomer-ramp fights (flags `NewcomerFight1..3`) at a fight start, nothing written; 3 = no ramp (`CheckLib.begin` sets it unless `newcomer = true`), 0 = the first fight's +0.40 s | M5 W5 | `Systems/Fight` (W5-FIX-A) |

## M6 (M6-CT-1, `requirements/m6-contract.md` section 5)
Declared in `Shared/TestHooks.lua` by the contract; each is honoured by the task named once it lands (until then setting
it does nothing). All four are client hooks: display and sound only, no remote, nothing saved or granted.
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| MusicArea | `HFB_MusicArea` | client | string | `hub` \| `lane`: the music and beds of that area (`Config.Audio.AREA`) whatever the avatar's zone; clear it to follow the zone again | M6 | `ReplicatedFirst/Music.client.lua`, `Controllers/Audio` (M6-AU-1) |
| HitWeight | `HFB_HitWeight` | client | number | 1..4: every boss hit on the player (and `bossImpact`) uses this weight in `Shared/Weights.hit` instead of the size/rarity/Titan rule; feel and sound both follow it. The test clears it | M6 | `Shared/Weights` (CT-1, live now); read through it by `Controllers/Feel` (M6-FE-1) and `Controllers/Audio` (M6-AU-1) |
| BagChain | `HFB_BagChain` | client | number | An int >= 0: the bag chain value used for every bag beat while set (`Shared/Weights.forcedChain`), so a check reads chain 1 and chain 6 without timing bursts. The test clears it | M6 | `Controllers/Feel` (M6-FE-1), `Controllers/Audio` (M6-AU-1) |
| Day7Show | `HFB_Day7Show` | client | string | `card` \| `claim`: the Rewards screen opens with the day-7 card as the special (name, SPECIAL chip, portrait or the drawn-model fallback); `claim` also plays its reveal. Display only, nothing granted; read once and cleared | M6 | `Ui/Rewards` (M6-UI-1; card data from `Systems/Rewards`, M6-D7-1) |

## M6-SAVE-FIX (data-engineer, 2026-11-29; `verification/m6-save-fix.md`)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| SlowSave | `HFB_SlowSave` | config | number | Seconds (0..20): every write (UpdateAsync on both backends, the stand-in memory store too; a load is a write) waits this long before its first try, so a check holds a leave's final write while a joiner arrives (audit A1). Only on the stand-in store with `HFB_AgentGuard` armed; the test clears it | M6 | `Data/Store` (M6-SAVE-FIX) |

## M6 review line (orchestrator, 2026-11-30; the manager's ask)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| StartAtReviewLine | `HFB_StartAtReviewLine` | config | boolean | Studio only: every spawn starts at the boss review line. The manager's switch: agents leave it as they found it (it is the one `HFB_` attribute that may stay set after a run) | M6 | `studio/review/Guard.lua` (the installed `HFB_ReviewLineGuard`) |

## M6 release art photo helper (scripter, 2026-11-30; `verification/m6-photo-mode.md`; STUDIO ONLY, `studio/BuildPhotoMode.lua`)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| Photo | `HFB_Photo` | config | string | `base` \| `punch` \| `fight` \| `icon` \| `carry` \| `flythrough` \| `bosses` \| `bagpower` \| `shot` (the camera rig; `HFB_PhotoShot` names the shot): the photo helper sets that release-art shot up on the server (`HFB_SaveOff` must be true, or it refuses) and frames it on the client (HUD off, no character fade, rig camera). Set in edit mode before Play; changed or cleared in play it switches shots. Nothing in the game reads it | M6 | `HFB_PhotoModeServer`, `HFB_PhotoModeClient` (installed by `studio/BuildPhotoMode.lua`, removed by `RemovePhotoMode.lua`) |
| PhotoVariant | `HFB_PhotoVariant` | config | number | `1` \| `2` \| `3`: the camera variant at the start of a shot (keys 1 / 2 / 3 switch it in play) | M6 | `HFB_PhotoModeClient` |
| PhotoSeconds | `HFB_PhotoSeconds` | config | number | `4`..`40`: the flythrough shot's length in seconds (default 12) | M6 | `HFB_PhotoModeClient` |
| PhotoTilt | `HFB_PhotoTilt` | config | number | `0`..`2`: how much the flythrough (variants 1 and 2) tilts, default 1: a bank into each lateral move (up to about 6.5 degrees at 1, V2 5) and a gentle downward pitch of the look; `0` = level, `2` = double. Variant 3 is not tilted | M6 | `HFB_PhotoModeClient` |
| PhotoBeat | `HFB_PhotoBeat` | config | number | `0.3`..`3`: seconds each creature stays on screen in the bosses shot (default 0.93 = two beats at 129.2 bpm) | M6 | `HFB_PhotoModeClient` |
| PhotoHud | `HFB_PhotoHud` | config | boolean | `true`: keep the counters, the Huss button with its hold bar and the fight overlay on screen in any photo shot (tiles, tutorial, toasts, screens, CoreGui stay off) | M6 | `HFB_PhotoModeClient` |
| PhotoShot | `HFB_PhotoShot` | config | string | a shot name from `studio/photo/Shots.lua`: `lane_low`, `lane_zone1`..`lane_zone7`, `bag_push`, `boss_orbit`, `boss_push`, `carry_follow`, `base_rise`, `titan_reveal`. Read when `HFB_Photo = shot` (the camera rig, `studio/photo/CamRig.lua`) | camera rig 2026-12-03 | `HFB_PhotoModeClient` |
| PhotoTimeScale | `HFB_PhotoTimeScale` | config | number | `0.02`..`4`: the rig plays the shot at that speed (`0.25` = quarter speed for slow capture, default 1). Set before Play | camera rig 2026-12-03 | `HFB_PhotoModeClient` |
| PhotoRot90 | `HFB_PhotoRot90` | config | boolean | `true`: camera rolled 90 degrees clockwise with the field of view set for a 9:16 picture from a landscape viewport; turn the video 90 degrees clockwise afterwards (ffmpeg `transpose=1`) | camera rig 2026-12-03 | `HFB_PhotoModeClient` |
| PhotoFrame | `HFB_PhotoFrame` | config | number | integer >= 0: frame-step mode, the camera is set to exactly time `frame / PhotoFps` and held; the player attribute `HFB_PhotoFrameShown` echoes the frame once applied | camera rig 2026-12-03 | `HFB_PhotoModeClient` |
| PhotoFps | `HFB_PhotoFps` | config | number | `1`..`240`: frames per second for `PhotoFrame` (default 60) | camera rig 2026-12-03 | `HFB_PhotoModeClient` |
| PhotoBossId | `HFB_PhotoBossId` | config | string | a boss id such as `z3_t6` (default `z1_t3`): the creature `boss_orbit` and `boss_push` film, stood on its lane | camera rig 2026-12-03 | `HFB_PhotoModeClient` |
| BossOutline | `HFB_BossOutline` | client | boolean | `true` / `false` overrides `Config.Perf.BOSS_OUTLINE` live: the black Highlight outline on bosses and following pets only (the manager, 2026-12-01) (at most `Config.Perf.OUTLINE_BUDGET`, 20); read every pick (4 a second), flip it in play for a side-by-side look; the test clears it | boss-outline 2026-12-01 | `Controllers/BossVisuals` (outline manager) |
| PlaytimeSeconds | `HFB_PlaytimeSeconds` | state | number | `0`..`86400`: every real player's playtime seconds TODAY become this (in memory and the profile); gifts whose `at` is at or under it unlock and a `PlaytimeRewards.State` follows. Edit-mode checks use the module seam `PlaytimeRewards._test` instead | PTR (2026-12-01) | `Systems/PlaytimeRewards` (PTR-2) |
| Flag_&lt;NAME&gt; (a family) | `HFB_Flag_<NAME>`, e.g. `HFB_Flag_PLAYTIME_REWARDS` | config | string | `"on"` / `"off"` forces the feature flag `<NAME>` of `Config.Features.FLAGS` in Studio (any other value = unset). The server's `Features.on` reads it; `Features.publish` re-publishes the clients' copy (`ReplicatedStorage.FeatureFlags`) when it changes, and `Features.onChanged` listeners start or stop the feature. One hook per flag, matched by the pattern `Flag_[A-Z][A-Z0-9_]*` in `TestHooks` (not listed name by name); `clearAll` clears every `HFB_Flag_*` and a live server warns about any | PTR-0 / W0-FLAGS (2026-12-01) | `Config/Features` |

## Leaderboards (scripter-leaderboards, 2026-12-01; `verification/leaderboards.md`)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| LbWeek | `HFB_LbWeek` | config | number | a week id (`floor((unix - 345600) / 604800)`; this week + 1 = next week): the current UTC week for the boards (store names, `endsAt`); set while players are in, the next tick rolls every tracked player over (old week flushed, new week from 0). The test clears it | Leaderboards (2026-12-01) | `Systems/Leaderboards` |
| LbFake | `HFB_LbFake` | config | number | `1`..`10`: every board's top list becomes that many fake rows (userId -1001.., names Tester1.., large power and cash values) at the next refresh; nothing is written. The display's look hook: set it, then `HFB_LbRefresh = true`; clear it (and refresh again) after | Leaderboards (2026-12-01) | `Systems/Leaderboards` |
| LbRefresh | `HFB_LbRefresh` | state | boolean | `true`: fetch the three top lists now and send `Leaderboards.State` to every tracked player (instead of waiting up to 120 s) | Leaderboards (2026-12-01) | `Systems/Leaderboards` |

## Join loading screen (gui-loading, 2026-12-01; `verification/loading-screen.md`; `ReplicatedFirst/Loading.client.lua`)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| LoadingForce | `HFB_LoadingForce` | client | string | `ready` = the loading screen treats the join as ready at once (no handshake signal needed); `hold` = it never becomes ready, so the hard timeout ends it; unset = the real signal (`Players.LocalPlayer` attribute `HFB_ClientReady`). Read live while the screen shows; set it BEFORE play starts to catch the first frame | LOAD-1 | `ReplicatedFirst/Loading.client.lua` |
| LoadingDelay | `HFB_LoadingDelay` | client | number | Seconds: the screen stays up at least this long (to look at it on a device size); the ready signal and the HUD are still required after it | LOAD-1 | `ReplicatedFirst/Loading.client.lua` |
| LoadingTimeout | `HFB_LoadingTimeout` | client | number | Seconds: replaces `Config.Loading.TIMEOUT_S` (25), to test the hard timeout without waiting | LOAD-1 | `ReplicatedFirst/Loading.client.lua` |

Also written by the screen: `Players.LocalPlayer` attribute `HFB_LoadingDone = true` once it has faded out (a check can wait on it).

## M7 part one (scripter A, W1, 2026-12-02; `requirements/m7-contract.md` section 8; `verification/m7-giant.md`)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| CalendarOffset | `HFB_CalendarOffset` | config | number | Seconds added to the server's CALENDAR clock (`os.time()`): Boss Hours, Titan Hours, Rush Weekend (`Systems/Giant.calNow`). `Events.State` follows (times are sent on the real clock), so every client agrees. Not `ClockOffset` (pads, hazards, roam legs) | M7 W1 | `Systems/Giant`, `Systems/Events` |
| GiantForce | `HFB_GiantForce` | state | string | `start[,s=<seconds left>]`: a Boss Hour now, ignoring the calendar (GIANT and BOSS_HOURS must be on; default s = 600; hour index = the calendar's inside the event, else the unix hour); `soon`: the 60 s warning now and that hour 60 s later; `stop`: the giant leaves now (running fights finish and count), this hour is not shown again | M7 W1 | `Systems/Giant` |
| SetGiant | `HFB_SetGiant` | state | string | `wins=<n>,window=<hour>`: every real player's `events.giant` = `{ window, wins }` (one claimed write); `window=none` removes the entry. `GiantWins` / `GiantWonHour` follow | M7 W1 | `Systems/Giant` |
| SetSpecial | `HFB_SetSpecial` | state | string | `<specialId>,stars=<0..4>,got=1|0`: every real player's `specials[<id>]` (an `Ids.SAVE_SPECIALS` id): `got=1` = `{ got (kept, or now), stars }`, `got=0` removes it (Schema.track adds it back while one is on the plot or in the crate) | M7 W1 | `Systems/Giant` |
| MeterSet | `HFB_MeterSet` | state | string | `count=<n>` / `full` / `rest` / `reset`: the server Huss Meter (declared by scripter A from the contract row; scripter B's) | M7 W1 | `Systems/Meter` |
| MeterTarget | `HFB_MeterTarget` | config | number | Replaces the meter's target for fills that start while it is set (declared by scripter A from the contract row; scripter B's) | M7 W1 | `Systems/Meter` |
| GiantShow | `HFB_GiantShow` | client | string | `arrive` / `slam` / `down` / `keep` / `getUp` / `leave` / `rumble` / `stars` / `walk` / `idle` / `standIn` / `standInOff`: Controllers/Giant plays that moment on the drawn giant, else on a stand-in rig 40 studs ahead of the camera (needs GIANT); cleared after use (the animator's line, added by scripter A) | M7 W1 | `Controllers/Giant` |

## M7 W2 (scripter D, the W2 owner of `Shared/TestHooks.lua`, 2026-12-02; rows from `requirements/m7-contract.md` section 8)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| ZoneReadyReset | `HFB_ZoneReadyReset` | state | boolean | `true`: clears the test player's `ZoneReady<n>` flags | M7 W2 | `Systems/ZoneGoals` (scripter C) |
| UnderdogGap | `HFB_UnderdogGap` | config | number | Seconds; replaces both UNDERDOG banner gaps (per player and per server); 0 for checks | M7 W2 | `Systems/Underdog` (scripter C) |
| OfferForce | `HFB_OfferForce` | config | string | `fightLost` / `offlineCapped`: that pet tile ignores the time caps (never the owned, price or first-session rules); `none` | M7 W2 | `Systems/Offers` (scripter C) |
| OfferReset | `HFB_OfferReset` | state | boolean | `true`: clears the test player's `offers` and this session's tile counters | M7 W2 | `Systems/Offers` (scripter C) |
| Day7Week | `HFB_Day7Week` | config | number | 0..999999: `daily.weeks` as the day-7 rotation reads it (this week's special = active[(weeks mod #active) + 1], next week's); a change drops the quote and re-sends `Rewards.State`. Flag DAY7_ROTATION | M7 W2 | `Systems/Rewards.day7Weeks` (scripter D) |
| CarryLimit | `HFB_CarryLimit` | config | number | 1..3: replaces the carry-stack limit for every player. Flag CARRY_STACK | M7 W2 | `Systems/Carry` (scripter E) |
| AdminAs | `HFB_AdminAs` | config | string | `creator` / `other`: replaces the `Config.Admin.CREATORS` answer for every player in `Systems/AdminGift` (act as the creator, or as anyone else); any other value = unset. Two gates: `AdminGift.seam.isStudio()` and `TestHooks.get` (nil on Live); a change re-sends `Profile.GiftAccess` | ADMIN-GIFT | `Systems/AdminGift` (scripter-gift) |


Seam in `Systems/Giant` (no workspace attribute; W2 merge, security L1): `Giant._failNextWrite = true` makes the next win's mutate error (nothing granted, the hour not used); it acts only under `RunService:IsStudio()`.

Check harness switch (not a hook; W2 merge): the server global `_G.HFB_CheckQuiet = true`, set by a play script before a batch, makes `studio/checks/CheckLib.lua` print FAIL lines only.

## M7.5 W1 (scripter A, M75-ZONES, the W1 owner of `Shared/TestHooks.lua`, 2026-12-02; rows from `requirements/m7.5-contract.md` section 7)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| StompForce | `HFB_StompForce` | config | string | `hit` = every character in Big Stomp's band (hazard 7) is hit now; `clear` = the stomp never hits; unset = its timing. Hazard 7 only (`LogForce` still covers all). Flag ZONE7 | M7.5 W1 | `Systems/Hazards` (M75-HZ, scripter B) |

## M7.5 W2 (scripter C, M75-PANDA, the W2 owner of `Shared/TestHooks.lua`, 2026-12-02; rows from `requirements/m7.5-contract.md` section 7)
| Hook | Attribute | Kind | Type | What it does | Added | Honoured by |
|---|---|---|---|---|---|---|
| PandaEvery | `HFB_PandaEvery` | config | number | seconds (1..3600): replaces `Config.Specials.ROWS.sp_scrap.collectEveryS` (45) for the red panda's runner; read at each tick, so a timer already running moves to the new interval (checks use 2). Flag RED_PANDA | M7.5 W2 | `Systems/RedPanda` (M75-PANDA, scripter C) |

Reused by M7.5 (no new row): `Flag_ZONE7` / `Flag_RED_PANDA` / `Flag_BAG7` (the `Flag_<NAME>` family), `ForceRoam` (zone 7 roamers by hook while ZONE7 is on), `SetZonesBeaten` (accepts 7 while ZONE7 is on), `GrantBoss`, `LogForce`, `SetSpecial`, `Day7Week`, `CarryLimit`.

## M7.5: reserved names, NOT in the code yet
Each owner adds its hook to `TestHooks.HOOKS` and to a table above in the same change, then deletes it here.
(none left)
