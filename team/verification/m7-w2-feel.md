# M7 W2: the Feel pass for the meter, UNDERDOG, zone READY and the carry stack (anim-m7w2, animator-vfx, 2026-12-02)

Brief `requirements/m7-w2-common.md`; reads: `m7-goals-meter-ui.md`, `m7-goals-underdog-prompts.md`, `m7-carry-stack.md`, `m7-giant-feel.md`.
Files (mine): `Shared/Config/Feel.lua`, `Controllers/Feel.lua`, `studio/checks/M7Feel.lua`. Not saved, not committed. No sound, no UI layout, no server code.
Every moment is behind its feature's flag (`Features.client`): off = never played, nothing watched (HUSS_METER, UNDERDOG, ZONE_GOALS, CARRY_STACK).

## The Feel pass (what the player sees, hears, feels)
Row names are `Feel.onEvent` names. Sound already hangs on the Kit moments / announces (gui A, Audio), so none of these rows double a sound; `alias` keeps one name for a variant.
Shake stays special (Config.Feel scale note): no new row over trauma 0.2; none has hit stop or slow-mo. Screen shake off / Reduced motion cut the camera on every row; FxQuality scales the particles (the shared `emit`).

| Moment | Sees (gui / builder, not mine) | Feels (Feel row, mine) | Hears (Audio, existing) |
|---|---|---|---|
| Bar crosses 90% (`meterNear`; read from `ReplicatedStorage.HussMeter`, 2 Hz, join state is no moment; not in a fight) | the bar turns orange | `meterNear`: a faint warm edge (alpha 0.16), a light notification buzz | Kit `meterNear` |
| Bar fills (`FilledAt` moves) | the callout, the hub tube's flash | `meterFull`: a pull-in punch, a gold edge, 40 confetti at the avatar, a notification buzz. In a fight: `meterFullQuiet` (alias meterFull), a buzz only | Kit `meterFull`, announce `meter_full` |
| 2x Power starts (0.55 s after the fill; not in a fight) | the Power counter (gui) | `meterBoost`: a ring of 14 cubes + dust from the feet, a green edge, a small lift, a collision buzz | - |
| UNDERDOG win (Fight.State win with `underdog`, 0.5 s after the card lands) | the "UNDERDOG!" over the reveal (gui) | `underdog`: pull-in punch, trauma 0.18, gold edge, 40 confetti, a strong buzz | announce `underdog` |
| Zone READY (hung on `ZoneGoal.onReady(fn)`, so it plays only when the chip does) | the green chip, the arrow | `zoneReady`: a green edge, a punch, 28 confetti above the avatar, 12 cubes, a buzz | Kit `zoneReady` |
| A boss lands on the pile (a stacked win; waits for `Carry.snapshot().hop` to end, 0.35 to 1.2 s) | the hop to the top (Carry) | `stackHop` (pile 2) / `stackHopTall` (pile 3, alias stackHop): trauma 0.10 / 0.16, a downward punch, dust + cubes at the TOP boss, a buzz; **the wobble**: stock move `hitBig` on each boss of the pile, bottom to top, 0.07 s apart (a wave), on top of the carryRock loop; none with Reduced motion | Audio may hang `stackHop` |
| A hazard knocks the pile off (Carry.State carrying -> dropped with 2+ on the head) | the pile lying side by side (Carry) | `hazardHit` (unchanged) then `stackTopple` once per boss, 0.12 s apart: dust 8, cubes 8, a buzz | `stackTopple` per boss |

Numbers: `Config.Feel.M7` (METER, UNDERDOG, STACK). Every one a starting point for the manager's playtest.

## Checks (Studio MCP, lock `anim-m7w2`, DevSync 253 files; stand-in profile `HFB_SaveOff` + `HFB_AgentGuard` set last and read back before Play, cleared after)
| Check | Result |
|---|---|
| `checks/M7Feel.lua` edit rows A1-A5, B1-B5, C1-C14 (rows, phone-safe counts, trauma <= 0.2, no hit stop; the meter state machine; each row plays; Reduced motion and shake off; every flag OFF plays nothing; UNDERDOG field + delay; the pile found bottom to top, far pile ignored; topple one thud per boss; landing picks stackHop/stackHopTall) | **24 PASS, 0 FAIL** (first run 22/2: a `nil` in `_meterStep` for an empty memory, fixed; a check row using a target below the count; the pile row finding Studio's existing `HFB_ClientFx` folder, check fixed) |
| M7Feel play rows P1-P5 (server side, 3 giant stand-in rigs as the pile, real BossMoves: pile found; wobble on all 3; a wave 0.019 / 0.083 / 0.149 s; every wobble ended; nothing left playing) | **5 PASS, 0 FAIL**. The play part is pasted as a trimmed script (DevSync refuses to run during Play) |
| Cost: `Feel._stackLanded(3)` (punch, dust, 3 wobbles) x20 | median **0.151 ms**, worst **0.192 ms** on the playing thread |
| `checks/Feel.lua` (every Config.Feel row, the nine new ones included) | **78 passed, 0 failed** |
| `checks/FeelM6.lua` | 60 passed, 0 failed |
| `checks/GiantFeel.lua` edit rows (W1) | 31 PASS, 0 FAIL |
| `checks/FightBackFx.lua` | 0 failures |
| `checks/BossFx.lua` | no FAIL line |

Left: Studio in edit mode, Workspace attributes `HussForBosses` only, no check folder or flag-copy change left, lock released.

## Lines for other owners
- **scripter D (`Shared/TestHooks.lua`)**: nothing needed. `HFB_FeelShow = '<event>'` already plays any row of `Config.Feel.EVENTS`, the nine new ones included (the manager can see each now; the flag for the feature must be on only for the real triggers, not for FeelShow).
- **scripter E (Controllers/Carry)**: optional, to read well with the thud: the hop's landing is detected through `Carry.snapshot().hop` (exists). The wobble plays `BossMoves.play(model, "hitBig")` on every `workspace.HFB_ClientFx` model carrying `CarryUid` / `CarryStackUid` within 16 studs of the avatar. If you rename those attributes or move the pile out of `HFB_ClientFx`, tell the animator (`Feel._pileModels`).
- **audio-specialist**: new names for `Feel.onEvent`: `meterBoost`, `stackHop` (pile 2 and 3, `info.count`), `stackTopple` (once per boss, `info.n` / `info.count`), `underdog`, `zoneReady`, `meterNear`, `meterFull`. Audio's own Kit / announce sounds already cover the meter, UNDERDOG and READY, so hang only `stackHop`, `stackTopple` and `meterBoost` if wanted (hanging the others doubles a sound).

## On-screen checks owed (main session, computer use; UNVERIFIED until looked at; a flag copy with all four on: Studio default)
1. Desktop and phone landscape (874x402): `HFB_MeterSet = count=<n>` to 90% of the target: a faint warm edge and a tick, once. `full`: the burst of confetti around you, a gold edge, then 0.55 s later a ring of cubes from the feet with a green edge. Not readable as a flash storm (at most one edge onset per 0.34 s). In a fight: a buzz only.
2. Win a fight at 2x or more: the card lands, 0.5 s later a gold edge, confetti and a small shake (UNDERDOG).
3. Power over a zone's threshold: READY chip and, with it, the green edge, confetti and cubes on the avatar; with a fight or the slot busy the avatar burst waits with the chip.
4. `HFB_SetRebirths 1`, carry a boss, win a second: the boss hops on, then a thud at the top of the pile (dust, a small downward bump) and the two bosses wobble one after the other. Pile of 3 (`HFB_SetRebirths 2`): a slightly bigger thud. Does the wobble fight with carryRock (a visible snap back)? Does the pile read well at 13 studs?
5. A hazard hit with a pile of 3: the shake (hazardHit), then three small thuds 0.12 s apart where they land. A single carry: no extra thud.
6. Settings: Screen shake off and Reduced motion: no camera motion from any new row, no wobble; confetti, edge pulses (softened) and buzzes stay.
7. All four flags off: none of the above.
