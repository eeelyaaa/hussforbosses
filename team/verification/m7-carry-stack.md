# M7 W2: the carry stack (CARRY_STACK), scripter E (scripterE-m7w2, opus), 2026-12-02

Requirement `requirements/m7-carry-stack.md` (with the manager's answers), contract `m7-contract.md` sections 0, 1, 3, 5, 8. Flag
`CARRY_STACK` (`{ Studio = true, Live = false }`): off = the single carry, exactly today's.

## What changed (game repo `huss-for-bosses`, not committed)
| File | What |
|---|---|
| `src/ReplicatedStorage/Shared/Config/CarryStack.lua` | W0-GD keys filled: `STACK_GAP 0.5`, `MAX_STACK_HEIGHT 13`, `HEIGHT_BY_COUNT {6,5,4}`, `GRAB "all"`, `LOSS_KEEPS`, `FIRST_FLAG "StackSeen"`, `ROCK_LAG 0.12`; pure `limitFor(rebirths)`, `heightFor(n)` |
| `src/ServerScriptService/Systems/Carry.lua` | The stack (bottom to top, one shared state). `Carry.limit` (flag off 1; Studio `testLimit` seam, hook `HFB_CarryLimit`; else rebirths 0/1/2+ -> 1/2/3), `count`, `stack`, `hasRoom`, `holds`. `begin` pushes under the limit (refuses at the limit, a second spot boss, a duplicate uid); `drop` drops ALL (crate / spot back, fight bosses in one pile, one timer); `tryGrab` takes the whole pile back with ANY uid of the caller's own pile; `take` pops the top; `lose` ends every boss by origin. Session `carry` = spot boss if any else the top, + `count`, `uids`. Player attributes `CarryCount`, `CarryStack`, `CarryLimit` (flag on only). `Carry.State` + `stack` (2+), `stackFirst` (once, with `flags.StackSeen`). Speed and movement check stand aside while a fight holds the carrier (fight / knockdown). Analytics `CarryStack` (value placed, limit, held, end home/lost/left) when a stack that held 2+ ends |
| `src/ServerScriptService/Systems/Fight.lua` | `canStartRoamer`: 'carrying' only at `Carry.limit` (lazy require); `Fight.isFrozen(player)` |
| `src/ServerScriptService/Systems/Base.lua` | Place / Swap / Sell on the top; PickUp and TakeCrate under the limit (one spot boss per stack; TakeCrate needs a free spot per carried boss without one: `freeSpotCount`, `carriedNeedingSpots`); Swap refuses a spot whose boss is on the head; DROP logs BossDropped per boss; Trip `BossPlaced` only when the stack is empty |
| `src/ServerScriptService/Systems/Hazards.lua` | One `Carry.drop` per hit drops the stack; hit record carries `count` |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/Carry.lua` | The pile on the head (heights 6/5/4, gap 0.5, under 13 studs, each level's rock lagging ROCK_LAG), top keeps the always-on outline and the one label ("LEVEL n" + skin `ui.carry.stackCount` "x{n}" when present), the dropped pile side by side with one plate, the hop to the top of the pile on a stacked win; `Carry.full()`, `Carry.count()`, `Carry.info().stack/count/stackFirst`; `Carry.build` + heightFor, stackKey, raised, destroyDropped |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/CarryOthers.lua` | Another player's pile from `CarryCount` / `CarryStack`, their dropped pile with one plate |
| `docs/controls.md` | Notes per row (Place / Sell on the top; Drop / Grab the whole stack) and a "Carrying a stack" section; no new input |
| `studio/checks/CarryStack.lua`, `CarryStackInstall.lua`, `CarryStackVis.lua`, `CarryStackVis.client.lua` | New checks |

## Checks run (Studio MCP, holding `studio`, 2026-12-02 ~15:10-15:35 UTC; DevSync of `src/`; stand-in profile, `HFB_SaveOff` + `HFB_AgentGuard` read back true before every Play)
| Check | Mode | Result |
|---|---|---|
| CarryStack a (limits 0/1/2/5 -> 1/2/3/3; testLimit; hook CarryLimit 2; flag off -> 1; fight while carrying 1 at rebirth 1 starts, WalkSpeed 0 in the fight; the win on top, attributes, session carry, StackSeen; speed back after the win; 3rd start 'carrying'; Fight.begin x10 spam at the limit starts nothing; rebirth 0 'carrying'; RUN and loss keep 2, speed 0 in the knockdown then back; Titan on top; 4th over 3 'busy') | play | **24 PASS, 0 FAIL** |
| CarryStack b (hazard hit on 3: one drop, same uids in order, one timer, HazardHit once, push 6, attributes; grab by the MIDDLE uid takes all 3; foreign uid 'uid'; walk-in takes the pile; after GRAB_S all lost, CarryStack end=lost; late grab 'state') | play | **13 / 0** |
| CarryStack c (DROP 2: pile + BossDropped x2, grab back; TakeCrate under the limit; mixed stack held in the plot; DROP with crate on top: crate back, fight on the ground; crate uid not taken twice; place 3 one by one, counts 2/1/0, Trip BossPlaced once at the 3rd, CarryStack end=home; placed uid not grabbable; Swap with 2; SELL with 2 sells the top only; PickUp under the limit, session carry names the spot boss; 2nd spot boss refused; Swap onto the carried spot boss refused; DROP: spot boss back on its spot) | play | **19 / 0** |
| CarryStack d (leave with 2 fight + crate: end=left, fight bosses gone, crate boss in the crate once, save unchanged; WalkSpeed 1/2/3 equal, also with Fast Carry; Rebirth 'state' with 2; flag off at rebirth 5: 'carrying' with one, 2nd begin refused, no CarryCount/Stack/Limit attributes, TakeCrate refused; giant won while carrying 1: count stays 1, crate +1; death with 2: both gone) | play | **14 / 0** |
| CarryStackVis (client probe: own 3 drawn, pile height 13, top on the pile, Carry.full, label; own dropped pile of 3 with one plate; a stand-in rig as another player: 3 drawn, top on the pile 10 studs over the head, 2 after a place, dropped pile of 2 with one plate, a single carry as before, rig gone = nothing left) | play | **15 / 0** |
| RelCarry a, b, c, d1, d2, v1, v2, v3, v4, s1, s2, s3, s4, s5, s6 (all 15) | play | 16, 10, 16, 16, 12, 12, 14, 9, 10, 4, 6, 6, 4, 6, 5: **all 0 FAIL** |
| CarryVisible (server + client probe, stand-in rig) | play | **55 PASS lines, server fails 0, client fails 0** |
| Hazards a, b, c | play | 28/0, 26/0, 9/0 |
| Base a, b | play | 39/0, 15/0 |
| Rebirth a, b, c | play | 19/0, 7/0, 8/0 |
| E2E all, m4a, m4b | play | 20/0, **13/1**, 9/0. The m4a FAIL is E11 "banner shows the Titan with a timer": the client reported `big:titanHere:in` then `hold` then empty before the check sampled it. Event banner (Ui/EventBanner, gui owners), not the carry; every carry row in m4a passed (Titan won, carried, placed, x5) |
| Features (edit) | edit | all PASS (F0-F7); the old "Attempted to call require" stacks are the known stale edit-mode listeners |
| FlagsOffM7 (every Live-off flag forced off) | play | **10 / 0** |
| `tools/check_guard.py`, `gate_scans.py`, `check_features.py`, `check_skin.py` | repo | 0 unguarded / 7 of 7 / 29 flags 0 problems / 0 hits |

Left behind: Studio in edit mode (`stop`), Workspace attributes `HussForBosses` only, no TmpChecks, no probes, lock released. Place not saved.

## Not verified / blocked
- **A real punch cannot win a fight while carrying (BLOCKER for the feature in play; Punch.lua has no W2 owner).** `Systems/Punch.lua`
  `stateWhy` refuses every punch while `p.carry ~= nil`. The checks win with `Fight.finish(p, f, "win")` after a real `Fight.begin`. The
  line (Punch.lua, in `local function stateWhy`):
  ```lua
  	if not p or (p.carry ~= nil and not (p.carry.state == "carrying" and Fight.get(player) ~= nil)) then
  ```
  replacing `if not p or p.carry ~= nil then`. With the flag off no fight can start while carrying, so off stays today's.
- **The client hides FIGHT while carrying** (`Controllers/Fight.lua` `inStartRing`: `if id and carrying() then return nil end`). Line for
  its owner (gui A / orchestrator): replace `carrying()` there with `carryFull()` where
  ```lua
  local function carryFull(): boolean
  	local ok, Carry = pcall(require, script.Parent.Carry)
  	return ok and type(Carry) == "table" and type(Carry.full) == "function" and Carry.full() == true
  end
  ```
  (`Carry.full()` is false while there is room: `CarryLimit` attribute, 1 with the flag off.)
- Two real accounts seeing each other's pile: UNVERIFIED (published two-device test); the stand-in rig covers the drawing.

## Lines sent to other owners
- **scripter C (`Config/Analytics.lua`)**: `CarryStack = { value = "placed", fields = { "limit", "held", "end" } }, -- M7 CARRY_STACK (scripter E): a stack that held 2+ ended; value = bosses placed from it; end home|lost|left`. The check adds the row at runtime until it lands; without it the event is dropped by `Analytics.custom` (no error).
- **scripter D (`Shared/Net.lua`, Carry.State comment)**: append ` | M7: stack: { { uid, creatureId, level, bought, variant? } }? (2 or more, bottom to top), stackFirst: true? (the first stacked win ever) (CARRY_STACK)`; and the Carry attributes note: `+ CarryCount 1..3, CarryStack "<creatureId>:<level>:<variant>;..." (2+), CarryLimit 1..3, all only while CARRY_STACK is on`. The `CarryLimit` hook is already in TestHooks (a1 passed with it).
- **gui-designer A (Names, both skins; Ui/Rebirth; Huss button)**: `ui.reasons.carryingFull = "Hands full! Place a boss first."` (show it for a `carrying` refusal when `Players.LocalPlayer:GetAttribute("CarryLimit")` >= 2, else the old `carrying` line); `ui.carry.stackFirst = "2 ON YOUR HEAD!"` (the pop when `Carry.State.stackFirst` / `Carry.info().stackFirst` is true, once); `ui.carry.stackCount = "x{n}"` (read by Controllers/Carry for the label); `ui.rebirth.carry2 = "Carry 2 bosses at once"`, `ui.rebirth.carry3 = "Carry 3 bosses at once"` (rebirth 1 and 2 reward lines, only while `Features.client("CARRY_STACK")`; the limit per rebirth is `Config.CarryStack.limitFor(n)`). Stub skin: the same keys.

## On-screen checks owed (orchestrator, computer use; `UNVERIFIED` until looked at)
1. Rebirth 1 (`HFB_SetRebirths 1`), carry a boss, walk to a zone 1 boss: the Huss button still reads FIGHT (needs the Controllers/Fight line above). Win (needs the Punch line): the boss hops to the top of the pile; two bosses on the head.
2. Pile of 2 and of 3 (`HFB_SetRebirths 2`) at 874x402 and 640x300 (phone landscape) and desktop: does the pile (13 studs at 3) hide the lane ahead with the camera behind the player? Does it wobble as one (levels lagging) and not clip through itself?
3. The one label over the top: "LEVEL n" now (and "x2"/"x3" once gui A adds `stackCount`); readable, shrinks with distance.
4. A hazard hit with 3: the three lie side by side with ONE plate counting down from 8; GRAB prompt; walking in takes all three back.
5. Place one by one at the base: each press places the top; the rest stays on the head.
6. Another player's pile (two Studio clients via Test > Clients and Servers, or the stand-in): same pile, label over the top.
7. Gamepad: Place (X), Drop (Y), Grab (X) act as `docs/controls.md` says, with the stack.

## Team calls
M7-CS-1..5 in `team/decisions.md` (one spot boss per stack; Swap keeps selling the spot's boss; TakeCrate needs spots; a stack add does not replay the pickup feel; M7 attributes only while the flag is on).
