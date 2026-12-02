# M7: carry more than one boss, unlocked by rebirth (CARRY_STACK)

Game-designer (opus), 2026-12-02. For scripter E (opus: server, `Systems/Carry` is server authority), the gui-designer (the Rebirth
lines, the stack label, the refusal text), the animator-vfx (the stack on the head) and the qa-exploit-reviewer. Contract:
`m7-contract.md` (sections 0, 1, 3, 5: `Carry.State.stack`, Player `CarryCount` / `CarryStack`, `Config.CarryStack`, the
`CarryLimit` hook). Numbers and the pace check: `m7-numbers.md` section 4.

## 0. The manager's words (the spec)

- 2026-12-01: "we should add upgrades to carry limit. maybe with rebirth 1 we allow carrying 2. rebirth 2 we allow carrying 3 at a time.
  make that an m7 goal."
- 2026-12-01, answers: "it should stay at 3. hazards drop whole stack. no change in carry speed. stacked on head. place one by one."

So, fixed: **limit 1 with no rebirth, 2 from rebirth 1, 3 from rebirth 2 and it stays 3; a hazard hit (and DROP) drops the whole stack;
carry speed does not change with 2 or 3; the bosses stack on the head; placing is one at a time.**

Still open, each with the plan's default, used by the build as a TEAM CALL until the manager answers (`manager-todo.md`, Q-M7-GD-3):
- **How the 2nd and 3rd boss are picked up.** Default: **a fight won while carrying adds the beaten boss to the top of the stack, if the
  stack is under the limit**; at the limit a fight is refused as today (`carrying`).
- **Where the player learns it.** Default: **the Rebirth screen's reward lines** ("Carry 2 bosses at once", "Carry 3 bosses at once"),
  plus two cues in the moment (section 3): the FIGHT button stays live while there is room, and a one-time "2 ON YOUR HEAD!" pop at the
  first stacked win.

## 1. Loop sheet (what changes)

| | Before | With the stack (rebirth 1+) |
|---|---|---|
| Second to second | unchanged | unchanged |
| Minute to minute | out, win one boss, carry it home past the hazards, place | out, win one, **win another (and a third) in the same room**, carry the stack home, place them one by one |
| Session to session | rebirth: x2 bag Power, x1.5 income, +1 spot | **plus** a bigger carry, the first rebirth reward that changes what you DO, not only a number |
| What a second player adds | a shared zone (REL-BOSS-1, first come first served) | the same; a stacker stays longer in a room (section 6) |

Progression engine: rebirth now changes the trip itself (fewer walks per boss). That is the kind of progression the playbook asks for
(`core-loop-with-a-progression-engine.md`, docs). Minutes 1, 5, 10 and 20 of a new player do not change: the limit is 1 until the first
rebirth (bot: 36 min; a real player about 50 min to 1 h 45).

## 2. The rules

### 2.1 Limit
`Config.CarryStack.LIMIT_FROM = { [0] = 1, [1] = 2, [2] = 3 }`, rebirths 2 and more: 3 (`MAX = 3`). Read live from `profile.rebirths`.
Flag `CARRY_STACK` off: the limit is 1 for everyone and the game is exactly today's (every carry check passes unchanged). Studio hook
`HFB_CarryLimit` (1..3) replaces the limit for a check.

### 2.2 Getting the 2nd and 3rd boss (default, Q-M7-GD-3)
- `Fight.Start` while carrying: allowed when the stack holds fewer than the limit; refused `carrying` at the limit (today's reason;
  with a limit of 2+ the toast reads "Hands full! Place a boss first.", new skin line `ui.reasons.carryingFull`; at limit 1 the old
  "Put your boss down first." stays).
- A win while carrying: the beaten boss goes on **top** of the stack (same hop to the head as today). Titans included.
- The giant (M7): fightable under the limit by the same rule; its win goes to the crate and adds nothing to the stack.
- A loss or a RUN while carrying: the stack **stays on the head** (TEAM CALL M7-GD-5: a loss already costs the knockdown and the
  time; the manager named hazards and DROP as what drops the stack).
- `TakeCrate` and `PickUp` while carrying: allowed under the limit (contract section 3). While any crate or spot boss is in the stack the
  base rule holds for the carrier (`Carry.BASE_MARGIN`: a boss of your own cannot leave your base), so a mixed stack never leaves the plot.

### 2.3 Dropping
- **A hazard hit or the DROP button drops the whole stack** (`CarryStack.DROP = "all"`): the carrier is pushed `Carry.DROP_PUSH` 6 studs
  as today; every fight boss in the stack lands in a small pile at the feet, keeping its own `uid` and its own `Carry.GRAB_S` 8 s timer
  (all start together); a crate or spot boss goes back where the profile has it (today's rule per origin).
- **Grabbing back takes the whole pile** (TEAM CALL M7-GD-4): one `Carry.Grab { uid }` naming any boss of the pile, or the walk-in grab,
  puts every still-live boss of the pile back on the head in its old order (never above the limit; the limit cannot fall mid-carry, so it
  always fits). Three separate grabs in a hazard's throat would be friction for nothing.
- After the timer: each boss in the pile is lost as one is today.
- REL-CARRY-1 stays: starting a fight while your dropped pile lies on the ground clears the whole pile (it is how the manager's report was
  fixed). The pile lies in a throat and bosses roam rooms, so this only happens when a player walks away from it on purpose.

### 2.4 Speed
Unchanged by the count (`SPEED_PER_BOSS = 1`). Carry speed stays `Boosts.carrySpeed` (run speed x carry share), so the Carry Speed track
and the Fast Carry pass / Rocket Duck keep exactly the meaning their text gives (REL-CARRY-14). The movement check and
`Hazards.toleranceFor` are unchanged.

### 2.5 Placing, swapping, selling (one by one)
- `Base.Place { spotIndex }` places the **top** boss (`PLACE = "top"`). The next one becomes the top; the player presses again on
  another spot. No "place all" button.
- `Base.Swap` on an occupied spot: the top goes to the spot and the spot's boss becomes the new top (the count does not change).
- The HUD SELL (carried) sells the **top** boss only, with the hold card as today (REL-SELL-1).
- Spots full: the "Spots full" toast as today; the rest of the stack stays on the head until the player sells, swaps or frees a spot.
- The Trip ends when the stack is empty (section 5).

### 2.6 Leaving, dying, rebirth
- **Leave or disconnect while carrying 2 or 3:** each boss ends as one does today, by origin: a fight boss is **lost** (it was never
  owned: not placed), a crate boss stays in the crate, a spot boss goes back to its spot (stamp moved to now). Nothing is saved for the
  stack; save v7 is unchanged (contract section 0).
  Why not send the fight bosses to the crate instead: a leave and rejoin would then be a free trip home past every hazard, which hollows
  out the carry. A crash costs at most three wins, the same rule as one today, three times. Said once, for the manager: this is the
  harshest moment of the feature; analytics counts it (section 5) so `/retro` can see whether it happens.
- **Death, reset, falling off:** the same as a leave, for the whole stack.
- **Rebirth:** refused while carrying anything (`Systems/Rebirth` 'state', unchanged).

### 2.7 How it looks (the animator-vfx and gui-designer; the manager: "stacked on head")
| Number | Value | Why |
|---|---|---|
| `STACK_GAP` | 0.5 studs | `Carry.HEAD_GAP`, between each boss's feet and the one below |
| Height per boss | 1 boss: 6 (today, `Carry.MAX_HEIGHT`); 2 bosses: 5 each; 3 bosses: 4 each | The stack grows, but slowly |
| `MAX_STACK_HEIGHT` | 13 studs (3 x 4 + 2 x 0.5) | About 2.6 avatar heights. Over that, a phone's camera behind the player loses the lane ahead. The orchestrator looks at it on the phone sizes before it is called done |
| Lean and rock | the stack leans back `LEAN_DEG` 8 and rocks `ROCK_DEG` 4 as one, each level lagging a little behind the one below | Reads as a wobbly pile; the animator sets the lag |
| Label | ONE studs-sized label over the top: the top boss's "LEVEL n" and, with 2 or 3, a "x2" / "x3" beside it | Three labels on a tall pile is clutter; world labels shrink with distance (the manager's rule) |
| Outline | the top boss keeps the always-on outline; the others are ranked candidates under `Config.Perf.OUTLINE_BUDGET` | Highlight budget |
| Other players | `CarryCount` (1..3) and `CarryStack` (bottom to top) Player attributes; `Controllers/CarryOthers` draws the same pile; a dropped pile shows ONE plate with the timer | Contract section 5 |

## 3. Where the player learns it (default, Q-M7-GD-3)
1. **The Rebirth screen** (`Ui/Rebirth`): the reward list gains "Carry 2 bosses at once" for rebirth 1 and "Carry 3 bosses at once" for
   rebirth 2, beside x2 Power, x1.5 income and +1 spot. The reason to rebirth gets more concrete. Shown only while `CARRY_STACK` is on.
2. **In the moment, no text needed:** while there is room on the head, a boss in range still shows FIGHT on the Huss button (today a
   carrier never sees it). That is the cue that you may fight.
3. **Once:** the first stacked win plays a small pop over the pile, "2 ON YOUR HEAD!" (skin line `ui.carry.stackFirst`, true-only flag
   `StackSeen`, never in the tutorial). After that nothing explains it again.

## 4. Pace check (the slower economy)
Paper, `m7-numbers.md` 4.2 (PACE-3 bot, 31 seeds, 3 h): after the first rebirth the stack raises bosses captured from **43 to 69 an hour**
(+60%) but moves the milestones only **1 to 2%** ($1.4B 75:01 -> 73:45; rebirth 3 157:00 -> 156:47): income is set by the best boss
held, not by how many are caught, and the stack mostly saves walking. It does not fight PACE-3.

## 5. Analytics (server-logged)
| Event | Change |
|---|---|
| `Trip` funnel | `BossPlaced` ends the Trip only when the stack is empty after the place (today: the first place). Steps unchanged |
| `BossCaptured` | unchanged, one per boss won |
| `HazardHit` | unchanged (`carryingTier` = the top boss) |
| **`CarryStack`** (new custom event, 17th of 100) | Logged when a stack of 2 or more ends: value = bosses placed from it (0..3); fields `limit` (2, 3), `held` (most held at once: 2, 3), `end` (`home` all placed, `lost` some lost to a timer, a leave or a death, `left` the player left with it on the head). Answers: do players stack, how often does a stack die, does leaving with a stack happen |
| `BossDropped` | unchanged per boss; a DROP of a stack logs one per boss |

## 6. REL-BOSS-1: shared bosses, roster and respawn
Since 2026-12-01 every roamer is first come, first served for the whole server (one fighter, one capture; the Titan and the giant
exempt), and a captured boss respawns after `Zones.M5.RESPAWN_S` 3 s (REL-BOSS-3). A zone holds its anchor plus 2 rolling bosses
(zone 1: 4), each rolling boss living 60 s with a new roll every 30 s.
- **Capacity:** with three live bosses and a 3 s respawn, one zone can hand out about **13 captures a minute** (fight about 8 s, walk 3 s,
  respawn 3 s per boss). The paper stacker takes about **1.2 a minute**. Eight stackers in the same room (about 9 a minute) still fit.
- **What does change:** a stacker stays in a room longer per trip, so rare rolls (Legendary, Mythic) there go to whoever is standing in
  the room more often. That is the first-come rule working, not a shortage.
- **Decision (TEAM CALL M7-GD-6): roster and respawn unchanged.** Watch `taken` refusals: if a later live read shows them climbing in
  busy servers, the first knob is `Zones.M5.ROAM.ROLLING` 2 -> 3 for zones 2 to 6 (the M5 economy model found the income change of a
  third roller small). Not changed now.

## 7. Files touched (scripter E unless named)
| File | What |
|---|---|
| `Shared/Config/CarryStack.lua` | fill the W0-GD keys: `PICKUP = "winWhileCarrying"`, `STACK_GAP = 0.5`, `MAX_STACK_HEIGHT = 13`, add `HEIGHT_BY_COUNT = { 6, 5, 4 }`, `GRAB = "all"`, `LOSS_KEEPS = true` (2.2), `FIRST_FLAG = "StackSeen"` |
| `Systems/Carry.lua` | the stack in the session's runtime `carry` (list, bottom to top); `begin` pushes under the limit; `drop` drops all (pile, per-uid timers); `tryGrab` / walk-in take the pile; `take` pops the top; `lose` by origin per boss; `publish` adds `CarryCount`, `CarryStack` (contract 5); base confinement while any crate / spot boss is held |
| `Systems/Fight.lua` | `Fight.Start` refusal `carrying` only at the limit (`Config.CarryStack` + `Features.on("CARRY_STACK")`); a win while carrying calls `Carry.begin` (push). A loss or run leaves the stack |
| `Systems/Hazards.lua` | a hit on a carrier calls `Carry.drop` once for the stack (unchanged call; `drop` does the rest); `HIT_COOLDOWN_S` unchanged |
| `Systems/Base.lua` | Place / Swap / Sell act on the top; TakeCrate and PickUp under the limit; the Trip end when empty; "Spots full" unchanged |
| `Systems/Analytics.lua`, `Config/Analytics.lua` | `CarryStack` custom event; Trip's end rule (section 5) |
| `Systems/Rebirth.lua` | nothing (still refuses while carrying); `Ui/Rebirth.lua` (gui-designer): the two reward lines behind the flag |
| `Controllers/Carry.lua`, `Controllers/CarryOthers.lua` (animator-vfx with scripter E) | the pile on the head (2.7), its label, own and others'; the dropped pile with one plate |
| `Ui/Hud` / Huss button (gui-designer) | FIGHT stays live under the limit; the "Hands full" toast at the limit; the one-time pop |
| `Skins/brickbrawl/Names.lua` and the stub skin | `ui.reasons.carryingFull`, `ui.carry.stackFirst`, `ui.rebirth.carry2`, `ui.rebirth.carry3`, the label's "x{n}" |
| `docs/controls.md` | no new input (Place / Sell / Drop / Grab are the same actions); one note per row: "acts on the top boss" (Place, Sell), "the whole stack" (Drop, Grab) |
| `Shared/TestHooks.lua`, `team/test-hooks.md` | `HFB_CarryLimit` (contract section 7) |
| `Shared/Config/Features.lua` | flag **`CARRY_STACK`** (exists since M7-CT-7; `{ Studio = true, Live = false }`; gate file to be named at its release) |

## 8. Checks (scripter E; `studio/checks/CarryStack.lua`, new)
Function (play mode, with `CARRY_STACK` forced on unless said):
1. Limit: rebirths 0 / 1 / 2 / 5 -> 1 / 2 / 3 / 3; hook `CarryLimit` overrides; flag off -> 1 at every rebirth count.
2. Rebirths 1: carrying one, Fight.Start on another boss starts; the win puts it on top (`CarryCount` 2, `CarryStack` bottom to top);
   a third Fight.Start is refused `carrying`. Rebirths 0: refused `carrying` with one (today).
3. A loss and a RUN while carrying 2: still 2 on the head.
4. A hazard hit while carrying 3: all three on the ground at the feet, each with its uid and an 8 s timer; the carrier pushed 6 studs;
   `HazardHit` once.
5. Grab any one uid of the pile within 8 s: all three back, same order. Walk-in grab, same. After 8 s: all lost, `CarryStack end=lost`.
6. DROP with 2 (fight origin): both on the ground (as 4). DROP with a crate boss in the stack: it goes back to the crate, the fight boss
   to the ground.
7. Place with 3: the top goes to the spot, `CarryCount` 2; again: 1; again: none; Trip ends at the third place only.
8. Swap with 2 on an occupied spot: top to the spot, the spot's boss on top, count 2. SELL with 2: only the top sold.
9. Leave with 2 fight bosses + 1 crate boss: both fight bosses gone, the crate boss in the crate after the rejoin; nothing else in the save
   changed (save check). Death: the same.
10. Speed: `WalkSpeed` with 1, 2 and 3 equal (Carry Speed track 1 and 6, Rocket Duck hook on and off).
11. Rebirth.Request while carrying 2: refused 'state'.
12. Mixed stack (a crate boss on top of a fight boss, inside the base): the carrier is held inside the plot.
13. A Titan won while carrying 1 goes on top with its Titan look; the giant won while carrying 1 goes to the crate, count stays 1.
14. Exploit reads: no client value is believed (the stack lives on the server; Carry.Grab's uid must belong to the caller's pile);
    Fight.Start spam at the limit stays inside Net's rate; no duplicate uid can be placed twice (place a uid, then grab the same uid:
    refused).
15. Regression with the flag OFF: RelCarry (a, b, c, d1, d2, v1-v4), CarryVisible, Hazards a-c, CoreLoop a-b, Base a-b, DropCard,
    Playthrough drop: no change from today.

On-screen (the orchestrator, `UNVERIFIED` until looked at): the pile of 2 and 3 on the head at 874x402 and 640x300 and on desktop (does it
hide the lane ahead?), the label, the drop pile and its plate, another player's pile (two clients), the Rebirth screen lines, the
"Hands full" toast, the one-time pop. Feel (animator-vfx, audio-specialist): a stack-add hop and thud, the pile's wobble, the drop
scatter. Manager playtest questions:
1. After your first rebirth, did you notice you could fight a second boss while carrying one, without being told?
2. Did carrying 3 home feel worth the risk of the hazards?
3. Did the pile on your head ever block your view of where you were going?

## 9. Patterns applied
`core-loop-with-a-progression-engine.md` (docs): rebirth changes the trip, not only a number. `first-session-funnel-with-visual-cues.md`
(docs): taught by the live FIGHT button and one pop, not a paragraph. `interact-with-other-players-progress.md` (multi-source): shared
bosses, checked against capacity. `funnels-logged-on-server-named-by-action.md` (docs): the `CarryStack` event and the Trip end rule.
**Unverified:** whether the stack's danger (lose all at a hazard) feels fair; only the playtest and `CarryStack end=lost` settle it.
