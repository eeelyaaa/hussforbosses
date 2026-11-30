# Release fixes: the dropped-boss bug, the DROP button, the boss walk sound (2026-11-30)

Scripter-relfix (opus). The manager's three fixes from "ten fixes for release" (`decisions.md`, verbatim there). TEAM CALLs
REL-CARRY-1 to 5 and REL-AUDIO-1 in `decisions.md`.

**Studio was closed for this whole task** (no RobloxStudioBeta process; the orchestrator said not to wait). The studio lock was taken
once at the start and released at once; no MCP call was made; the place, its Workspace attributes and the manager's profile were not
touched. So: the bug is traced from the code, not reproduced in play, and **every Studio row below is NOT RUN**. The repo scans ran.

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

## Rows (before = the code at 9f3dc93, by reading; after = NOT RUN until Studio is open)
`studio/checks/RelCarry.lua` (new, play mode, stand-in profile; Gate module + GateData calls RelCarry/a, /b, /c).
| Row | What | Before (traced) | After |
|---|---|---|---|
| R1a | dropped boss on the ground, `Fight.canStart` at another boss | FAIL: 'carrying' | NOT RUN |
| R1b | the fight starts in the grab window; the drop is cleared at the start | FAIL: no start | NOT RUN |
| R1c | the win puts the new boss on the head (new uid) | FAIL: no fight; `Carry.begin` would say 'busy' | NOT RUN |
| R1 | (new contract) session `carry.state == "dropped"` | FAIL: no state field | NOT RUN |
| R2a-c | drop, the timer runs out, win again; the old uid nowhere | PASS (worked after 8 s) | NOT RUN |
| R3a-c | drop, leave + rejoin: no carry, nothing saved, a fight may start | PASS by reading (carry is never saved) | NOT RUN |
| R4a | two drops of the same boss: one record, same uid, fresh window | PASS by reading | NOT RUN |
| R4b-c | after two drops, a different boss's win reaches the head; the twice-dropped uid nowhere | FAIL inside the window | NOT RUN |
| R5 | grab the first boss after winning the second: refused, carry unchanged | n/a before (could not win) | NOT RUN |
| R6 | the new boss places once, the old uid never (no duplicate) | n/a before | NOT RUN |
| R7 | drop, fight, lose on the clock: no carry, bosses and crate unchanged, nothing granted | FAIL before: no fight started | NOT RUN |
| D1-D3 | tryDrop refused: not carrying, no `sure`, a dropped boss | (new) | NOT RUN |
| D4 | outside the base a fight boss drops: gone, cash and bosses unchanged, one BossDropped | (new) | NOT RUN |
| D5 | a fight may start right after a drop | (new) | NOT RUN |
| D6 | in a fight: refused, the fight runs on | (new) | NOT RUN |
| D7 | a crate boss drops: gone from the crate, cash unchanged | (new) | NOT RUN |
| D8 | a picked-up spot boss drops: bosses -1, cash only by its pad cash, never the sale value | (new) | NOT RUN |
| D9 | Carry.Drop rate 1 | (new) | NOT RUN |
| Refusals/b | fuzz `Carry.Drop` (6 bad payloads -> 'confirm', carry unchanged); rate burst 10 -> 9 dropped | (new rows) | NOT RUN |
| ScreensM6 M2d | DROP in the Sell row, left of SELL; alone in SELL's place; touches no slot, not the Huss tap area, not the ring holder; >= 44 px; on screen; at 874x402, 640x300, 1024x768, 1280x720 | (new rows) | NOT RUN |
| AudioM4 | walk step of z1_t1 and of a Titan: no sound; TIER_A 29 | FAIL before (step played) | NOT RUN |
| Analytics a15/a16, ContractM5 D12 | 10 custom events (BossDropped sample row added) | re-pinned | NOT RUN |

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
