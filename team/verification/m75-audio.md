# M75-SND evidence (audio-specialist, 2026-12-02)
Status: CODE WRITTEN, NOTHING RUN. No Studio turn was granted (queue position 4 behind M75-HZ, BAG7S, BOARD-PWR, UI); acquire stopped cleanly on the coordinator's word, never held the lock. Every row below is NOT RUN. How anything sounds is UNVERIFIED by ear (listening page: `assets-src/audio/m75/candidates/index.html`).

## What changed
- `Shared/Config/Audio.lua`: `KEYS_M75` (15 keys), `TIER_A_M75`, `Audio.M75` (FALLBACK, FLAGS, ZONE, STOMP, STAMPEDE, REX, RATTLE, PANDA, GATE), DUCK rows `rex_collapse` / `gate7_open` (x0.5, 2.0 s).
- `Skins/brickbrawl/Sounds.lua` and `Skins/stub/Sounds.lua`: `m75` (15 keys, 20 takes, all ids 0; stub volume 0).
- `Controllers/Audio.lua`: M75 row/cfg/flag/rolloff lookups; fall-back table merge; `bed_z7` in `setZone` (flag-gated, `rowOf`); `Audio.gate7Open` (ZONE7 flag copy turning on, via `Features.clientChanged`, never on join); Big Stomp (`Audio.stompTick/stompStep`, 0.04 s poll of `Hazards.stompSnapshot()` while in zone 7); Stampede (`Audio.stampedeSet/stampedeLost`, own Player attributes, loop 0.9 s after start, 0.15 s fade-out); creatures (`voice_z7`/`element_z7` through existing paths, `sig_rattle` on the windup of a signature move of `z7_t4b`, `rex_collapse` in `bossDefeated` for `z7_t6`); panda (`Audio.pandaRun` on every player's `PandaRun`, `Audio.pandaScary`); `thud_bag7` (flag-gated); bag tier from `Config.Bag.TIER(p.strengthLevel)` (scripter D's line); preload of tier A M75 only while ZONE7 is on; `_setup`/reset seams.
- `studio/checks/AudioM75.lua` (new). Upload lists: `assets-src/audio/m75/upload-list.md`, `assets-src/audio/upload-queue-2026-12-02.md`.

## Run list for the merge agent (edit mode, dry, after one sync; `run("checks/<name>.lua")`)
1. `checks/AudioM75.lua` (expect 0 FAIL; one NOTE about Spike Stego's sig row is fine).
2. `checks/AudioM4.lua`, `AudioM5.lua`, `AudioM6.lua`, `AudioM7.lua` regressions (preload counts are the likeliest to move: M75 adds pools only while ZONE7 is on; the checks pass `flags`).
3. Skin check (`CheckSkin`, `tools/check_skin.py`) for the new `m75` rows.
No play batch needed.

## Needed from other owners
- `PandaRun` attribute `"<spot>:<time>"` (M75-PANDA): wired as the contract names it. Panda spot found by tag `HFB_Spot` + `SpotIndex` + plot `OwnerUserId`; pad is `CashPad_<i>`.
- Big Scary (M75-MOVES): no contract signal. Audio accepts a BossMoves move named `bigScary` or `scary` (phase `start`) on a model with `CreatureId = "sp_scrap"`, or a Feel event `pandaScary` with `info.boss` or `info.at`. Name the one used and add it to `Config.Audio.M75.PANDA.SCARY_MOVES` if different.
- Spike Stego rattle (M75-MOVES): fires only when `Moves.sig("z7_t4b", bt)[moveName]` exists on its wind-up; the `sig/z7_t4b` row is needed.
- The cash for the panda's collect is the existing `Base.Collected` -> Feel `incomeCollect` -> `cash_collect`; no second play.
