# Release fixes: the dropped-boss bug, the DROP button, the boss walk sound (2026-11-30)

Scripter-relfix (opus). The manager's three fixes from "ten fixes for release" (`decisions.md`, verbatim there). TEAM CALLs
REL-CARRY-1 to 5 and REL-AUDIO-1 in `decisions.md`.

**First pass (Studio closed):** traced from the code, nothing run. **Second pass (2026-11-30, Studio open, lock `scripter-relfix`):**
every row below RUN in play on the stand-in (`HFB_SaveOff` + `HFB_AgentGuard`, GateRun's StandIn; the manager's profile never loaded),
brickbrawl skin. Results in "Run results" at the end. The place was not saved; it ends with Workspace attribute `HussForBosses` only.

## 1. The bug: "beat a boss, drop it from the obstacles, then fight a different boss, it doesn't let you get it"

### What happens (traced from the code at 9f3dc93)
1. Win a fight: `Systems/Carry` `Carry.begin` puts the boss on the head (origin "fight") and `set()` writes the session key
   `carry = { uid, creatureId, origin, spot }`.
2. A hazard hits: `Systems/Hazards` calls `Carry.drop`; the carry becomes `state = "dropped"` with `graceEnds = now + 8 s`
   (`Config.Carry.GRAB_S`). `set()` writes the session `carry` key again: **it stays non-nil while the boss lies on the ground.**
3. Walk to a different boss within those 8 s and press FIGHT:
   - client: `Controllers/Fight` `carrying()` (line 115-121) is true only for state "carrying", so `inStartRing()` shows FIGHT and the
     press sends `Fight.Start`;
   - server: `Systems/Fight` `canStartRoamer` (line 823 at 9f3dc93) refused **`if p.carry ~= nil then return "carrying"`**: the
     dropped boss counts as carried;
   - client: the refusal is dropped silently (`Controllers/Fight` `onState`, line 416-427: only 'ring' is retried; Toasts speaks
     only 'cooldown' / 'closed' / 'beaten').
   - and even a fight that did start could not pay out: `Carry.begin` refuses `'busy'` while ANY record exists (line 257),
     dropped included, so a win would have put nothing on the head.
   From the player's side: the dropped boss blinks its timer, the button says FIGHT, nothing happens. After the 8 s the record is
   cleared (`step`, "grace") and fights work again, which is why it reads as "the game thinks you're still holding it".

**Stale state, named:** the server's session key `carry` (and `carries[player]`) with `state = "dropped"`, read by Fight's start
guard as "carrying"; the client's carrying flag was NOT stale (it said dropped, correctly), the mismatch between the two guards is
the bug. The dropped-boss record itself was correct (it ends with its timer).

### The rule chosen (REL-CARRY-1)
A dropped boss never blocks a fight. **Starting a fight clears your dropped boss** (it is gone, exactly as when its timer ends) and
the boss you beat goes on your head. One carried-or-dropped boss per player at any time; the old uid is never placed, never granted,
never grabbed after; nothing without a win. Picked over "keep the old drop on the ground through the fight" because the 8 s window
is shorter than any fight anyway, and that option needs two carry records per player (a duplicate risk).

### The fix (server)
- `Systems/Fight` `canStartRoamer`: refuses 'carrying' only when `p.carry.state ~= "dropped"`.
- `Systems/Carry`: the session `carry` key carries `state`; `Fight.onStart` -> a dropped record is cleared (`Carry.lose(player, "fight")`,
  runs inside the start, before any Heartbeat could walk the player into it); `tryGrab` refuses 'fight' while a fight runs.
- The client needed no change (it already offered FIGHT over a dropped boss; the server now agrees).

## 2. The DROP button (REL-CARRY-2)
- **Server:** `Carry.Drop { sure }` (Shared/Net, c2s, rate 1/s, owner REL-CARRY) -> `Base.tryDrop`. Refusals: `confirm` (sure is not
  `true`), `notCarrying` (none or dropped), `fight`, `state` (no profile, a failed write). Fight boss: gone. Crate boss: leaves the
  crate; picked-up spot boss: leaves `bosses` in one mutate, its pad's earned cash paid out (REL-CARRY-3), never a sale value.
  `Carry.discard` ends the carry ("discard"). Answer `Base.Result { action = 'drop' }`; a refusal shows the usual Toasts reason.
  Analytics custom `BossDropped` (value tier; origin, zone). Only the caller's own carry is read or written.
- **Inputs:** HUD tile **DROP** (`Names.ui.baseActions.drop`, skin icon `hazard`, white slot) in the Sell row: inside the base it sits
  left of SELL in the same row, outside the base it takes SELL's place (`HUD_COLUMNS.SIDE.drop = "S"`; the row is one cell tall, the
  Huss-holder trim test spans the whole row). Keyboard **G**, gamepad **Y** (both free, `docs/controls.md` lists what is in use).
  Gamepad D-pad: SELL left -> DROP; DROP right -> SELL. Shown while carrying and no fight plate is up.
- **Confirm:** `Ui/DropConfirm` (new): the precious-sale card's layout (boss name + rarity chip, BOUGHT tag on a bought boss), text
  "<boss>, level n, is thrown away. You get no cash for it. You can't get it back.", plus "This boss was bought with Robux. Dropping it
  is for good." (spin or pack) or the Titan line. **HOLD TO DROP** (alarm orange) fills over `Config.Base.SELL_HOLD_S`; letting go
  early empties it; only a full hold sends. The text box is bare (no filled background). Closes when the carry ends.
- Also fixed on the way (REL-CARRY-4): Sell's documented D-pad down was never bound; `Input.BINDINGS.sell = DPadDown`.

## 3. The boss walk sound (REL-AUDIO-1)
`Controllers/Audio` `onMove("walk")` returns at once: no roamer and no Titan plays a step. `step_b1..7` and `titan_step` have ids 0 in
both skins (key names kept so the skins and `Config.Audio.KEYS` keep their shape), `step_b1` left `TIER_A` (preload list, 30 -> 29).
The three uploads are marked unused in `team/assets.md`. Idle, wind-up, impact, defeat and fight sounds are untouched; the footfall dust
(BossFx, a look) stays.

## Rows (before = the code at 9f3dc93, by reading; after = run in play 2026-11-30)
`studio/checks/RelCarry.lua` (new, play mode, stand-in profile; Gate module + GateData calls RelCarry/a, /b, /c).
| Row | What | Before (traced) | After |
|---|---|---|---|
| R1a | dropped boss on the ground, `Fight.canStart` at another boss | FAIL: 'carrying' | PASS (nil) |
| R1b | the fight starts in the grab window; the drop is cleared at the start | FAIL: no start | PASS |
| R1c | the win puts the new boss on the head (new uid) | FAIL: no fight; `Carry.begin` would say 'busy' | PASS |
| R1 | (new contract) session `carry.state == "dropped"` | FAIL: no state field | PASS |
| R2a-c | drop, the timer runs out, win again; the old uid nowhere | PASS (worked after 8 s) | PASS |
| R3a-c | drop, leave + rejoin: no carry, nothing saved, a fight may start | PASS by reading (carry is never saved) | PASS |
| R4a | two drops of the same boss: one record, same uid, fresh window | PASS by reading | PASS |
| R4b-c | after two drops, a different boss's win reaches the head; the twice-dropped uid nowhere | FAIL inside the window | PASS |
| R5 | grab the first boss after winning the second: refused, carry unchanged | n/a before (could not win) | PASS |
| R6 | the new boss places once, the old uid never (no duplicate) | n/a before | PASS |
| R7 | drop, fight, lose on the clock: no carry, bosses and crate unchanged, nothing granted | FAIL before: no fight started | PASS |
| D1-D3 | tryDrop refused: not carrying, no `sure`, a dropped boss | (new) | PASS |
| D4 | outside the base a fight boss drops: gone, cash and bosses unchanged, one BossDropped | (new) | PASS |
| D5 | a fight may start right after a drop | (new) | PASS |
| D6 | in a fight: refused, the fight runs on | (new) | PASS |
| D7 | a crate boss drops: gone from the crate, cash unchanged | (new) | PASS |
| D8 | a picked-up spot boss drops: bosses -1, cash only by its pad cash, never the sale value | (new) | PASS |
| D9 | Carry.Drop rate 1 | (new) | PASS |
| Refusals/b | fuzz `Carry.Drop` (6 bad payloads -> 'confirm', carry unchanged); rate burst 10 -> 9 dropped | (new rows) | PASS |
| ScreensM6 M2d | DROP in the Sell row, left of SELL; alone in SELL's place; touches no slot, not the Huss tap area, not the ring holder; >= 44 px; on screen; at 874x402, 640x300, 1024x768, 1280x720 | (new rows) | PASS |
| AudioM4 | walk step of z1_t1 and of a Titan: no sound; TIER_A 29 | FAIL before (step played) | PASS |
| Analytics a15/a16, ContractM5 D12 | 10 custom events (BossDropped sample row added) | re-pinned | PASS |

### Repo scans (RUN, 2026-11-30)
| Scan | Result |
|---|---|
| `python tools/check_guard.py` | PASS: 260 studio scripts, 0 without the guard |
| `python tools/check_skin.py` | PASS: 0 hits, every file lexes (no names, colours or ids outside Skins/) |
| `python tools/check_assets.py` | PASS: 558 skin ids, 558 in assets.md |
| `python tools/check_analytics.py` | PASS: 10 custom events, BossDropped 1 site, 0 problems |
| `python tools/check_labels.py`, `check_streaming.py` | PASS |
| `python tools/check_nosteal.py` | FAIL 1 hit, not from this task: `studio/BuildPlots.lua:197` (a comment saying "no stealing"; the file is unchanged here) |
| bracket lex of every edited check script (check_skin's lexer) | PASS |

## To run once Studio is open (in this order, holding `studio`)
1. Read the Workspace attributes first; note `HFB_Photo*` and leave them. Sync `src/`; arm `HFB_SaveOff = true` + `HFB_AgentGuard`
   (the stand-in), never the manager's profile.
2. Gate install (`Gate.lua` prepare/install: RelCarry is in MODULES), then GateRun `{ ids = { "RelCarry/a", "RelCarry/b", "RelCarry/c" } }`
   (fresh sessions), then the carry, fight, hazard and base set: `Hazards/a`, `Hazards/b`, `Hazards/c` (the Carry rows), `FightBack/a`-`/e`,
   `Base/a`, `Base/b`, `Roam/a`-`/c`, `CoreLoop/a`, `CoreLoop/b`, `Refusals/a`, `Refusals/b`, `SaveFix`, `Analytics/a`, `/b`.
3. Edit mode: `checks/HazardWay.lua`, `checks/HudViews.lua`, `checks/ScreensM6.lua`, `checks/AudioM4.lua`, `checks/AudioM6.lua`,
   `checks/ContractM5.lua`, `checks/ContractM6.lua` (the remote list), `CheckSkin.lua`.
4. Walk-sound row: AudioDry on, stand among roamers for 10 s; `Audio.counts` for `step_b*` and `titan_step` = 0 and no Sound named
   for them under the emitter folder (AudioM4 covers it in dry mode; this is the live look).
5. End: no `HFB_SaveOff` left set, `HussForBosses` the only HFB attribute (plus `HFB_Photo*` if it was set before), release the lock.
Optional "before" proof: the bug can be shown on the current place only by reverting the two server edits; the traced lines above
are the evidence instead.

## On-screen list for the orchestrator (computer use; all UNVERIFIED)
1. 874x402 and 640x300, carrying OUTSIDE the base: one DROP tile where SELL sits; not over the Huss button, the hold bar or the right column.
2. Same two sizes INSIDE the base: SELL then DROP to its left, same height; nothing covered; the left column untouched.
3. Tap DROP: the card (boss name, rarity chip, text with no filled box behind it, CANCEL, HOLD TO DROP). A short tap does nothing; a held
   press fills the button and the boss leaves the head. On a spin-bought crate boss: the BOUGHT tag and "Dropping it is for good."
4. Keyboard G opens the card; gamepad Y opens it, A held confirms, B closes; D-pad down opens SELL inside the base.
5. Hazard drop, then FIGHT at another boss at once: the fight starts, the dropped boss and its timer plate vanish, the win's boss hops on the head.
6. Walk among roaming bosses (and a Titan if one is up) for 10 s: no footsteps; their idle and fight sounds still play.
7. Feel pass owed (animator-vfx, audio-specialist): the drop has no sound or effect yet (Feel plays nothing for `Base.Result` action 'drop').

## Run results (2026-11-30, Studio open)
The bug rule in play: R1a with a z2_t3 lying dropped (session carry.state "dropped"), `Fight.canStart` at the zone 1 anchor answered nil;
the fight started inside the grab window, the dropped boss was cleared at the start, the win put z1_t1 (a new uid) on the head, the old uid
existed nowhere, and the new boss placed once.

| Check | Result |
|---|---|
| RelCarry/a (R1, R4, R5, R6) | PASS 16/0 |
| RelCarry/b (R2, R3, R7) | PASS 10/0 |
| RelCarry/c (D1-D9) | PASS 16/0 |
| CoreLoop/a, /b | PASS 20/0, 36/0 |
| Hazards/a, /b, /c (the carry, drop, grab rows) | PASS 28/0, 26/0, 9/0 |
| Base/a, /b | PASS 39/0, 15/0 |
| Roam/a | PASS 30/0 (a first run right at session start read 13 of 19 roamers live: the roll stagger; re-run after 40 s: 19 live) |
| Roam/b, /c | PASS 12/0, 34/0 |
| Refusals/a | PASS 19/0 in its own session (one FAIL "authority: spots changed" when it shared a session after Roam/a) |
| Refusals/b (Carry.Drop fuzz: 9 refused 'confirm', carry unchanged; burst 10 -> 9 dropped) | PASS 34/0 |
| Analytics/a | PASS 31/0 after one re-pin I had missed (a17: 10 -> 11 with BossDropped); Analytics/b PASS 13/0. (Another agent has since added five more events, REL-AN-2, and re-pinned a15-a17 again.) |
| FightBack/a | PASS 16/0 |
| FightBack/b, /c, /c2, /d, /e | every row PASS except one in each: "authority: phase x ... spots changed with no place or collect" (FightBack/c's two grace-edge rows failed once and passed on the re-run). **Not from this task**: traced in play to `Session.mutate` from `Income.settleAt` via `Boosts.refresh` (a pass-cache flip when CheckLib's `passesOff` sets PassOwned, and `Boosts.joinResume` after GateRun's stand-in rejoin), which writes `spots` after the check's ledger starts. Neither Boosts, Income, Passes nor CheckLib's ledger was changed here; carry writes only the `carry` key. Left for the data-engineer / check owner. |
| ScreensM6 | first run (by the gui-designer and me) FAIL 9: DROP sat right of SELL (the check passes SELL order 9) and the two 104-wide cells reached the zone strip at 640x300. Fixed in `Ui/Hud.lua`: the Sell row's order is fixed (SELL right, DROP left) and its cells are only as wide as its own labels and the face (+8): 874x402 SELL (716-768) DROP (662-714); 640x300 SELL (573-642) DROP (502-571), clear of the zone strip (ends at 475). Re-run PASS 365/0 |
| HudViews | PASS 287/0 |
| AudioM4, AudioM6 | PASS 62/0, 59/0 |
| ContractM5, ContractM6 | PASS 56/0, 42/0 |
| HazardWay | PASS 32/0 |
| CheckSkin | first run FAIL 1 (the stub skin lacked the six DROP names); stub `Names.lua` given them; re-run PASS 13/0 |
| SaveFix | PASS 32/0 with `HFB_SaveOff` unset (with it set, the stand-ins become temp profiles and A1.1-A1.9 fail: run it without SaveOff, as its header says) |
| Silent walk (REL-AUDIO-1), 12 s beside the zone 1 anchor, brickbrawl | 145 walk steps emitted by BossMoves; 0 step plays, 0 requests, 0 step Sounds existing or playing (temporary client probe, removed after) |

End state: Gate cleanup run (TmpChecks and probes removed), the walk probe removed, Workspace attributes `HussForBosses` only, place not saved.
On-screen items 1-7 above are still UNVERIFIED (computer use, the orchestrator).

## The head-carry visual bug (the manager's playtest, 2026-11-30 evening)
Scripter-carryfx (opus). The manager: "if you drop something, then fight another one and pick it up, it doesn't go on top of your character."
This morning's RelCarry rows read only the SERVER's carry (uid on the head, places once); nothing watched what the client draws. TEAM CALL
REL-CARRY-7..9 in `decisions.md`. All runs in play on the stand-in (`HFB_SaveOff` + `HFB_AgentGuard`, GateRun's StandIn; the manager's profile
never loaded), brickbrawl skin, lock `scripter-carryfx`.

### The client probe (new)
`studio/checks/CheckProbe.lua` mode `carry:<n>:<secs>:<walk>[:<drop point>]` (the gate's `HFB_CheckProbe` client script): every drawn frame
for 2 s, while the humanoid walks +X / -X (default controls switched off for the walk, ~18 studs covered), it looks at every boss model in
`Workspace.HFB_ClientFx` that is not a roamer and counts the ones whose box is over the head (centre flat <= 2.5, bottom 1 below to 4 above the
head's top) and the ones lying at the drop point. Rows (`studio/checks/RelCarry.lua` phases v1-v4, `GateData` `RelCarry/v1`..`/v4`): after a win
or pick-up the boss is drawn ONCE over the head on EVERY frame (flat <= 1.6, bottom 0..3 above the head, visible), and after drop / place /
sell / a run-out window nothing is on the head (and the dropped boss lies on the ground once, and is gone after).
**When to sample (measured):** with the Studio window in the background there are ~4 Heartbeats per drawn frame; BossMoves poses the carried
body in its own space on Heartbeat and Controllers/Carry re-bases it onto the head on RenderStepped. Sampling on Stepped or in a
BindToRenderStep callback (even priority Last + 1) sees the body BEFORE the re-base (12 studs off while walking while Carry's own after-write
error is 0). The probe samples from a `task.defer` queued in its RenderStepped handler: after the frame's other RenderStepped handlers,
before the frame is drawn (then the error is 0.0-0.1 and Carry's own write and the probe agree).

### The cases (before = the code at d5017b3, run; after = the fix, run)
| Case | What | Before | After |
|---|---|---|---|
| a | win (rolling roamer), DROP (Base.tryDrop sure), win another rolling roamer | **FAIL** both wins: 0 of 120 frames on the head, client state carrying, `hop` stuck true, `carried` false | PASS 31/31, 30/30 frames |
| b | win, hazard drop (on the ground, 1 model at the drop point), win the anchor inside the grab window | PASS (the anchor's hop completes) | PASS 30/30; the dropped one gone |
| c | the same after the grab window ran out, win a rolling roamer | **FAIL** 0/30 | PASS 30/30 |
| d | hazard drop, GRAB it back (Carry.Grab handler body) | PASS 31/31 (a grab draws the boss without a hop) | PASS 31/31 |
| e | DROP, win (anchor), DROP, win (rolling roamer) | anchor PASS; rolling **FAIL** 0/124 | PASS 31/31, 30/30 |
| f | the same creature id twice (z1_t1 anchor, its pooled model) | PASS 30/30 both | PASS 30/30 both |
| g | DROP, leave + rejoin, win (rolling roamer) | **FAIL** 0/122 | PASS 30/30 |
| h | win, DROP, take a crate boss within 3 s | **FAIL** 26/30: the first 4 frames empty (a crate carry within 3 s of a win played the defeat hop on a ROAMING z1_t2 and hid it) | PASS 31/31 |
| i | win, DROP, pick up a placed boss; then sell it | PASS 31/31; sold: nothing on the head | PASS 31/31; nothing after sell |
| - | after DROP, after place, after sell, after the window: nothing on the head | PASS | PASS |
Check totals after the fix: RelCarry/v1 12/0, /v2 14/0, /v3 9/0, /v4 10/0. Before, with the final (deferred) probe: v2 13/1, v3 8/1, v4 9/1; v1 was run before only with the earlier Stepped sampling (8/4: Va-0, Va-2, Ve-2 empty on every frame, the real bug; Ve-1 the probe's sampling fault, which passes with the final probe on the same code, as Vf-1/2 and Vb-2 show).

### The cause (stale client state, named)
- `Controllers/Carry.lua` (d5017b3) lines 307-320, `startCarrying`: after a fight win the head copy was built ONLY inside the defeat hop's
  `onDone`. `hopping = true` (line 308) and no `carried` model until then.
- A rolling roamer is CAPTURED at the win (`Systems/Roam.lua` 581-600 `markBeaten` -> `capture` 734-741 -> `leave`): it leaves for everyone at once
  (leg `x = true`). The client fades it out over `LEAVE_S` 0.5 s (`Controllers/BossVisuals.lua` 851-862, then 1174-1178 `dropRec`) and
  `destroyBoss` calls `BossMoves.stop` (`BossMoves.lua` 1056-1071), which drops the 0.8 s defeat overlay WITHOUT running its `onDone`
  (`Moves.LENGTHS.defeat = 0.8`, hop window 0.5-0.8).
- So every win over a rolling roamer left the client in `S.name = "carrying"`, `hopping = true`, `carried = nil` for the whole carry: the server
  said carrying, nothing was on the head. Nothing re-tried: only the next `Carry.State` rebuilt it. A hazard drop + GRAB (case d) or a pick-up
  draws it without a hop, which is why it looked tied to dropping and picking up. Wins over an anchor (not captured) were fine.
- Second, smaller: `recentWin(id)` ignored the carry's origin, so a crate or spot carry within 3 s of a win played the defeat hop on a world boss
  of that creature and hid that roamer for the player (case h).

### The fix (client only; server authority unchanged, no payload change needed: the server already sends `uid`)
`Controllers/Carry.lua`: a `reconcile()` every RenderStepped draws whatever the server's last `Carry.State` says, idempotently: carrying + no head
copy of that uid -> build one (after the hop, which may hold the first moment only while its source still exists and still plays `defeat`, at most
1.2 s); a head copy of another uid, or one destroyed -> removed and rebuilt; dropped -> one model on the ground for that uid, nothing on the head;
none / placed -> nothing. A failed build (no template yet, no head) retries 4 times a second. The hop's `onDone` only draws if nothing is drawn
for its uid; a new state cancels a waiting hop; a re-sent state for the same carry while its hop runs is ignored (no double model). Only a
`fight` carry hops. `sources` (roamers the hop hid) drops entries that were pooled or shown again. The head copy carries `CarryUid`.

### Regression runs (after the fix, 2026-11-30)
| Check | Result |
|---|---|
| RelCarry/v1, /v2, /v3, /v4 (new, client) | PASS 12/0, 14/0, 9/0, 10/0 |
| RelCarry/a, /c | PASS 16/0, 16/0 |
| RelCarry/b | FAIL 8/2 in one fresh session, PASS 10/0 in the next fresh one. The failing run's R7 found the server carrying (not dropped) before the fight: the walk-in grab took the boss back after `dropHere`'s teleport (server-side timing in the check; my change is client-only and sends no Grab). The R7 setup row now prints why, the carry state and the carry log (detail only, not loosened). Flaky, left for the check owner. |
| CoreLoop/a, /b | PASS 20/0 (fresh session; 19/1 "character at SpawnPoint" only when it shared a session after RelCarry/b), 36/0 |
| Hazards/a, /b, /c | PASS 28/0, 26/0, 9/0 |
| Base/a, /b | PASS 39/0, 15/0 |
| Roam/a | PASS 30/0 |
| FightBack/a | PASS 16/0 |
| HudViews, ScreensM6, ContractM6 (edit) | PASS 287/0, 365/0, 42/0 |
| `tools/check_guard.py`, `tools/check_skin.py` | PASS (261 scripts guarded; 0 hits) |
Not rerun: Roam/b-c, FightBack/b-e (server-only, untouched code). End state: Gate cleanup run (TmpChecks and probes removed), Workspace
attributes `HussForBosses` only, play stopped, place not saved.

### Other things the client attaches by state (looked at, not changed)
- Placed bosses (`Controllers/Base.lua` 485-523 `onState`): rebuilt per spot by uid from every `Base.State`; a failed build leaves no entry and
  the next state retries. Same class only if a state never comes again; not the same bug.
- Cash piles (`refreshPads`, 4 times a second from the last state): idempotent.
- Pets following (`Controllers/Pets.lua` `pick()` every `PICK_EVERY`): reconciled from `rows` on a timer: idempotent.
- The roamer the hop hid stays `CarryHidden` until BossVisuals pools it (anchor: its beaten fade; rolling: its leave). Unchanged.

### On-screen list for the orchestrator (computer use; all UNVERIFIED)
1. Beat a ROLLING boss (not the zone's fixed one): it hops, then sits on your head; walk around 10 s: it stays on the head, no flicker.
2. Press DROP (hold), beat another rolling boss: it lands on your head (this is the manager's report).
3. Get hit by a hazard while carrying, beat the fixed zone boss inside the 8 s: the dropped one vanishes, the new one on your head.
4. Hazard drop, walk back into it or press GRAB: it returns to your head, nothing left on the ground.
5. Beat a boss, DROP, take a boss from the crate at once: it is on your head at once and no roaming boss nearby vanishes.
6. Phone size 874x402: the carried boss and its LEVEL label over the head while walking.

## DROP stays on the ground (REL-CARRY-10, 10a, 10b, 11; scripter-dropstay, opus, 2026-11-30)
The manager: "it can stay for the regular 8 - 10 secfonds like when they run into an obstacle." TEAM CALLs in `decisions.md`.

### What DROP does now
- `Base.tryDrop` keeps its checks (live profile, `sure == true`, carrying, no fight; `Carry.Drop` rate 1/s) and calls `Carry.drop(player, Carry.feet(player), "button")`,
  the function a hazard hit calls. No push. `Carry.discard` is gone; no second drop path.
- A fight boss lies at the feet for `Config.Carry.GRAB_S` (8 s): GRAB or walking into it takes it back; the timer ends it; a new fight clears it
  (REL-CARRY-1). The walk-in grab counts once the dropper has stepped more than `WALK_IN_GRAB` (3 studs) away (`armed`); a hazard push arms it at once.
- A crate boss goes back in the crate, a spot boss back on its spot (as any other end of those carries); nothing leaves the profile, no cash moves.
- A dropped boss no longer blocks TAKE from the crate, PICK UP or selling a placed boss (REL-CARRY-11); taking or picking up clears it first.
- Client: no new drawing. `Carry.State` dropped goes through the existing `reconcile()`; the crate's TAKE shows while a boss lies dropped.
- Analytics: a DROP logs custom `BossDropped` (value tier; origin, zone), never `HazardHit` (N7: 3 drops -> 3 BossDropped, 0 HazardHit).
- Tutorial (run in play): DROP at T8 carryHome -> sub `carryDropped` ("Pick it up again!") with its arrow, still step 8; after the 8 s step 5
  (go to the boss) by the existing carry-gone path. Same as a hazard drop; nothing new triggered.
- Card (`Ui/DropConfirm`, one tap; a Titan fight boss holds): "<boss>, level n, goes on the ground. / Walk into it or press GRAB within 8 seconds to
  pick it up again. / After that it is gone." Crate: "... goes back in your crate." Spot: "... goes back on its spot." Titan line: "This boss is a
  Titan. If you don't pick it up in 8 seconds, it is gone for good." Bought line: "This boss was bought with Robux. It stays yours."

### Rows (run in play 2026-11-30, stand-in profile, lock `scripter-dropstay`)
Changed because the SPEC changed (not loosened; each still checks cash, bosses, crate and where the uid is):
| Row | Before (REL-CARRY-2) | Now |
|---|---|---|
| RelCarry D4 | fight boss gone, uid nowhere | on the ground at the feet (dropped, same uid, dropPos = root - 3, GRAB_S window), uid only in the dropped carry, cash/bosses unchanged |
| RelCarry D7 | crate boss gone from the crate | back in the crate (count unchanged, uid once), no carry, cash unchanged |
| RelCarry D8 | bosses -1, pad cash paid | back on spot 1 (bosses unchanged), cash unchanged |
| RelCarry Va-1 | server carry ends | the boss leaves the head (server dropped); client nothing on the head (unchanged row) |
| Playthrough 5c, 5d, 5g | DROP ends the carry, A nowhere | A dropped on the ground (server and client: 1 model at the drop point); B's fight start clears A, A nowhere, grab refused |
New rows: RelCarry d1 (N1 at the feet, no push, standing on it 1 s keeps it dropped, client 1 model on the ground; N2 GRAB back -> on the head 30/30 frames;
N3 a REAL walk 7 studs away and back in -> on the head 30/30; N4 the timer ends at 8.0 s -> gone everywhere, client clear; N7 analytics),
RelCarry d2 (N5 DROP A, beat B: B on the head 31/31, A gone, grab refused; N6 DROP then TAKE crate / PICK UP allowed, those go back on DROP),
`studio/checks/DropCard.lua` (edit mode, 874x402 and 1920x1080: each case's text, the seconds from Config, tap vs hold, BOUGHT tag, no cut, bare box).

| Check | Result |
|---|---|
| DropCard (edit) | PASS 122/0 |
| RelCarry/c (D1-D9) | PASS 16/0 |
| RelCarry/d1, /d2 (new) | PASS 16/0, 12/0 |
| RelCarry/a, /b | PASS 16/0, 10/0 |
| RelCarry/v1, /v4 (client draw) | PASS 12/0, 10/0 |
| Hazards/a, /b, /c | PASS 28/0, 26/0, 9/0 |
| CoreLoop/a, /b | PASS 20/0, 36/0 |
| Base/a, /b | PASS 39/0, 15/0 |
| Playthrough `drop` | PASS 13/0 (0 server / client warnings, 0 store calls) |
| Tutorial row (ad hoc, same play) | step carryHome, sub carryHazard -> carryDropped after DROP, step 8 -> 5 after the timer |
| `tools/check_guard.py`, `check_skin.py`, `check_analytics.py`, `check_labels.py` | PASS (269 guarded; 0 hits; 15 custom events, 0 problems) |
Not rerun: RelCarry v2, v3 (hazard-drop and same-creature cases, untouched paths), Refusals/b (the Carry.Drop fuzz; validation code unchanged),
Analytics/a (BossDropped name and fields unchanged).

## Standing in a hazard (REL-HAZ-1; the manager: "test out the standing")
Method: `RelCarry` phases s1-s6. One teleport into the path while the hazard is away, then nothing moves the character but the server's own pushes
(no PivotTo walking). Where a walk matters, the client's humanoid walks (CheckProbe `walkto:`, Humanoid:MoveTo). Per Heartbeat: the player's lane
position, whether the hazard overlaps it (a pass = a run of would-hit frames), the server's hits for this player, pushes, drops, HazardHit events,
the dropped boss's timer. Spots: log (0,0), cactus (0,-7.5), anchor (0,0), ice (0,0) and its side (13,0), lava tile 3 (-3,0), meteor (14,0).

### Result per hazard (after the fix; HIT_COOLDOWN_S 2)
| Hazard | No boss, standing still | With a boss, standing still |
|---|---|---|
| 1 Rolling Log (9 s) | 3 small pushes at 0.78, 4.78, 8.78 s (one per pass, 4 s apart), 2 studs each, ends 6 studs along: out of reach | 1 drop at 1.06 s, pushed 6 studs, no further hit; 1 HazardHit; timer set once |
| 2 Tumble Cactus (7 s) | 1 push | 1 drop, 1 HazardHit, timer once |
| 3 Swinging Anchor (7 s) | 1 push, then clear (2 studs is out of the head) | 1 drop, pushed out of the band |
| 4 Ice Block, centre (6 s) | 3 pushes, one per pass, min gap 2.01 s | 1 drop, 1 HazardHit, timer once |
| 5 Lava Row (8 s) | 2 pushes, 3.5 s apart | 1 drop, out of the band |
| 6 Orbit Meteor (9 s) | 2 pushes, one per lap (4.1 s) | 1 drop at 2.1 s, then 1 small push a lap later (not carrying), 1 HazardHit, timer once |
Nobody is trapped: a non-carrier is walked out of the path by 2-stud pushes, one per pass; a carrier is hit once, the boss drops, the carrier is
pushed 6 studs and is not hit again while standing; the dropped boss's timer is never reset by later passes; no analytics spam (HazardHit only on a
carrier's drop; pushes log nothing).

### Where it was NOT one hit per pass (before the fix, the same rows with HIT_COOLDOWN_S = 0 at runtime)
| Case | Before | After |
|---|---|---|
| Ice block, standing at its side (it waits 1 s there), no boss | 2 pushes in one pass, 1.01 s apart | 1 push |
| Ice block at its side, a carrier walks straight back into the dropped boss (real walk) | 3 drops in 0.75 s (0.88, 1.25, 1.63 s), 3 HazardHit, the timer reset 3 times, carrier shoved 2.4 studs further each time | 1 drop, 1 HazardHit |
| Log with `HFB_LogForce = hit` (the playthrough's finding 4), carrier walks back in | a drop every 0.38 s (4 in 1.2 s), 4 HazardHit, 4 timer resets | one every 2.0 s (3 in 5 s) |
| The real log at its side, carrier walks back in | (after only) | 1 drop in 5 s |
So the playthrough's "every 0.36 s" was the forced hook plus walking back into the boss; a real player standing still is hit once per pass. The real
gap was walking back into your own dropped boss while the hazard is still there (and the ice block's 1 s wait): fixed with the per-player cooldown.
Side effect, accepted: for 2 s after a hit a player who walks back in carries through the hazard (the after row ended carrying).

## On-screen list for the orchestrator (computer use; all UNVERIFIED)
1. Beat a boss, press DROP (tile / G / Y): the card says "goes on the ground ... within 8 seconds ... After that it is gone."; ONE tap on DROP
   confirms. The boss lies at your feet with the white timer plate counting 8 -> 0 and the GRAB prompt.
2. Press GRAB at once: back on the head. Drop again, walk away a few steps, walk back into it: back on the head. Standing on it does nothing.
3. Drop and walk off: at 0 it vanishes.
4. Drop A, beat another boss: A vanishes at the fight start, the new one hops on the head.
5. In the base: carry a crate boss, DROP: card says "goes back in your crate", one tap, it is back in the crate. Same for a picked-up boss
   ("goes back on its spot"). A bought one shows the BOUGHT tag and "It stays yours."
6. Drop a fight boss in your base, then TAKE from the crate at once: allowed (the dropped one vanishes).
7. A Titan: the card says HOLD TO DROP and the Titan line.
8. Phone 874x402: the card's text fits, no cut words.
9. Stand still in the Rolling Log's path without a boss: a small shove each time it passes, never two in one pass; with a boss: one drop, then nothing.
10. Feel pass still owed for the drop (no sound or effect on Base.Result action 'drop').
