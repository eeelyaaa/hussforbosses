# Release: one fighter per boss, one capture, the tutorial's own boss (scripter-boss-lock, 2026-12-01)

**Follow-ups (same day):** REL-BOSS-2 the Titan is exempt (the manager: "exempt the titan"): it is back to M4-F10-1 (several fights at once, once per player, a win removes nothing, it leaves with its event). REL-BOSS-3 `RESPAWN_S` 6 -> 3 ("crowding sounds good"; the main session chose the smaller of the two options). Results of both are in "Follow-up checks" at the end. Where this file says the Titan is captured or RESPAWN_S is 6, the follow-ups win.

Decision: REL-BOSS-1 in `decisions.md`. Repo: the game repo (huss-for-bosses). Nothing committed, place not saved, nothing published. Save schema stays v7; no feature flag (bug fix).

## The manager's words
- "when one player is fighting a boss, another player in server should NOT be able to fight that same boss. they are able to at same time. also, when the boss is captured, for other players the boss still walks around and is able to be captured. no, one boss per player if captured that's it. first come first served in a way. please fix this."
- "make sure that tutorial boss is shown specific for user. and if another user takes that boss, you send them to another one or spawn another one for them in the area."

## Cause
- `Systems/Roam.hold` counted fights (`holds`, `nHolds`) and never refused a second one. The design said so (M3-F5, Roam header: "every player still fights their own copy, so others may start fights on it too"), and `Fight.canStartRoamer` had no "someone else is fighting it" check.
- Capture applied only to `kind == "roam"`. Anchors (`z<z>_anchor`, the Bag Brute `z1_anchor2`) were **per player** by design (M5-GD-3 / M5-D1-3): a win wrote `anchorBack[userId]` and hid the anchor for the winner only, for ANCHOR_BACK_S 10 s; everyone else still saw it walking and could fight and capture it. The Titan was "once per player" (M4-F10-1). Even a captured roller stayed on the map while another fight held it, and that fight could win its own copy.
- What the per-player anchors were for: (1) every player always has their zone's Common to fight, so nobody waits for a boss; (2) the tutorial (`Config.Tutorial.TARGET_ROAMERS`) could always send a new player to the Bag Brute: "another player's win or capture never hides the Bag Brute from a tutorial player"; (3) the economy model (m5-economy 4) showed no income difference either way.

## What changed
| File | Change |
|---|---|
| `src/ServerScriptService/Systems/Roam.lua` | Header REL-BOSS-1. `Roam.hold` is an exclusive claim returning true/false; `Roam.takenBy`, `Roam.isTaken`; capture for every kind; `isBeaten`/`markBeaten` no anchor branch (no `anchorBack` written, no `backAt`); `respawnFor` (anchors read PadFastBack in Studio); stale-hold sweep in `step`; tutorial spares `spawnSpare` / `retireSpare` / `spares` (removed, never respawned); `Roam.get` adds `takenBy`, `spare`, `retire`; `simulate` only records a hold that was granted. |
| `src/ServerScriptService/Systems/Fight.lua` | `canStartRoamer`: `taken` after `beaten` / the Titan's `closed`; `beginRoamer` claims (`Roam.hold`) right after the checks, before the fight exists (same run, no yield): same-frame starts give one fight. |
| `src/ServerScriptService/Systems/Tutorial.lua` | Per-player T5 target `r.target`, `pickTarget` (free Bag Brute not targeted by another tutorial player, nearest -> spawn a spare -> shared Bag Brute -> Chomp Frog -> any free zone 1 boss), re-picked every POLL_S; `sweepSpares` (idle spares retire); `_rt`, `_pickTarget`, `_sweepSpares` check seams. |
| `src/ReplicatedStorage/Shared/Config/Tutorial.lua` | `TARGET_CREATURE = "z1_t0"`, `SPARE = { MAX = 3, IDLE_S = 20, AWAY = 8 }`, comment. |
| `src/ReplicatedStorage/Shared/Ids.lua` | Anchor ids k 2..9 (`z1_anchor3..` = spares) in `roamer` and `parseRoamer`. |
| `src/ReplicatedStorage/Shared/Net.lua` | Fight.Start comment: the `taken` reason, captures, no backAt. No new remote. |
| `src/ReplicatedStorage/Skins/brickbrawl/Names.lua`, `stub/Names.lua` | `ui.reasons.taken = "Someone is already fighting that boss."` (one string; stub "taken"). |
| `src/StarterPlayer/StarterPlayerScripts/Ui/Toasts.lua` | Refusal `taken` -> that toast. |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/BossVisuals.lua` | `takenFor(rec)`: a held leg (f) that is not this client's fight -> no FIGHT (`inRange`), ghost 0.75, ring and tag hidden; `roamState.taken`. |
| `Controllers/Arrow.lua`, `Controllers/Tutorial.lua` | Arrow / line fallbacks skip a taken boss. |
| Checks | New `studio/checks/BossLock.lua` (phases a, t; in Gate MODULES and GateData). Updated expectations: Roam/c C2, C5, C6 (stand-in hold now refused; SF1 with a runtime RESPAWN_S 40; next roll by ForceRoam), C8; Tutorial/a a10-a12; Events B9-B10; E2E E15. |

## The tutorial (worst-case wait)
- Each new player at T5 gets their own target; the arrow, the line's boss name and the target id are per player (`Tutorial.State.target.roamerId`).
- Another player fights or captures it: on the next 0.1 s poll the target moves to another free Bag Brute, or a spare is spawned for them in the Bag Brute's leash. Measured: **0.07 s** from the other player's claim to the new target (BossLock T2), the spare is fightable at once (T3).
- Worst case: 3 spares already out (4 Bag Brutes) and every Bag Brute, Chomp Frog and both zone 1 rollers all in other players' fights at once. That needs 7 other players in zone 1 fighting at the same moment (server size 8). Then the target is nil and the line still reads "Go beat the Bag Brute!" until the first boss frees: at most one fight, which is 30 s on the clock, or a tutorial fight that ends at its third missed counter (no clock); plus 6.5 s if that fight was a win (respawn + arrival). In practice the wait is the time to walk to the new boss (inside the 58 x 46 leash).

## Roster and respawn against the server size (unchanged)
- Server size 8 (`assets.md`, M2-00).
- Live bosses per zone: zone 1 = 4 (Chomp Frog anchor, the Bag Brute, 2 rollers) + up to 3 tutorial spares; zones 2-6 = 3 (1 anchor + 2 rollers). 19 in all. A Rare Rush zone has 4 rollers (5 live) for 3 min; a Titan is 1 extra while up.
- Respawn after a capture: RESPAWN_S 6 s, plus the 0.5 s arrival (anchors now too; they were 10 s per player). Rollers live 60 s, a new roll every 30 s a zone.
- One boss is busy for one fight (up to 30 s) and then 6.5 s if captured. With 8 players in one zone of 3 bosses, about 5 players have nothing to fight at a given moment.

## Checks run (Studio MCP, lock held; HFB_SaveOff + HFB_AgentGuard, the stand-in store; never the manager's profile)
| Run | Result |
|---|---|
| BossLock/a | 20 PASS / 0 FAIL: L1 taken refused + refusal sent; L2 f leg in the leg and the full (late joiner) set; L3 free at once after the other fight; L4-L5 this fight blocks a claim, a run frees it; L6 loss 'left' frees it; L7 stale hold swept in one step; L8 two claims in a frame -> one; real start + stand-in in a frame -> one; reverse order -> 'taken'; L9 roller captured gone for all, no second capture, respawn 6.00 s; L10 anchor captured for all, back same creature; L11 Titan taken / captured; L12 nothing left held |
| BossLock/t | 11 / 0: own target; retarget to a spare in 0.07 s; spare in the leash, Power 10, fightable; target kept; a second tutorial player is given the other Bag Brute; capture -> retarget; cap 3 spares then Chomp Frog; fight completes T5; idle spares removed |
| Roam/a, b, c | 30/0, 12/0, 34/0 |
| CoreLoop/a, b | 19/1, 36/0. The one FAIL is the known "authority ... spots changed with no place or collect" ledger row (`release-carry-fixes.md`: Boosts.refresh -> Income.settleAt after passesOff), not from this change |
| Tutorial/a, b, c | 18/0, 12/0, 9/0 (c: the real Bag Brute fight, counter, win, carry) |
| FightBack/a | 16/0 |
| RelCarry/v3, a | 9/0, 16/0 (anchor won twice with drops: client draws the carry once; drop + win elsewhere) |
| Scans | check_guard 290/0, check_skin 0 hits, check_streaming 0, check_features 0 problems |
| Not re-run | CarryVisible (carry code untouched), Events, E2E (expectations updated, not run) |
End state: Gate cleanup run, Workspace attributes `HussForBosses` only, TmpChecks gone, lock released. Note: the sync pushed every file in `src/` at the time, including the lighting agent's and Counters edits in progress.

## UNVERIFIED: two real accounts (BLOCKED: manager; published game or a Studio 2-player local server)
1. A and B in the same server, both in zone 1. A starts a fight on the Chomp Frog. On B's screen the Frog stands still, faded, no ring, no name tag; B standing next to it gets no FIGHT on the Huss button.
2. A and B press FIGHT on the same free boss at the same moment: one fights, the other sees "Someone is already fighting that boss."
3. A runs or loses: on B's screen the boss turns solid with its ring at once and B can FIGHT it.
4. A wins: the boss bursts away on both screens at once; nobody can fight it; about 6 s later it comes back (an anchor: the same boss).
5. B joins (or walks back into view) while A is fighting: B sees it faded and cannot FIGHT it.
6. A Titan: A fights it, B cannot; A wins, the Titan leaves for everyone.
7. Tutorial: two NEW accounts reach "Go beat the Bag Brute!" together: each arrow points at a different Bag Brute (a second one appears in the Bag Brute's area if needed). If A starts on B's Bag Brute first, B's arrow moves at once to another one; B's line names the boss it points at.

## On-screen checks for the main session (one Studio session)
1. Play, Power 1e6 (SetPower), stand by the Chomp Frog; in the server command bar `require(game.ServerScriptService.Systems.Roam).hold("z1_anchor", -1, nil)`: the Frog stops, fades to the ghost look, ring and tag go, the Huss button stops saying FIGHT. Then `.release("z1_anchor", -1)`: solid, ring, FIGHT back.
2. Same, then press the Huss button quickly after the hold: the "Someone is already fighting that boss." toast (phone 874x402 and gamepad).
3. Beat the Frog: it bursts away and returns about 6 s later (no per-player hide).
4. Tutorial at T5 (HFB_TutorialStep 5): arrow on the Bag Brute; server `hold("z1_anchor2", -1, nil)`: a second Bag Brute pops in inside the bag boss's area within a moment, the arrow moves to it, the line still reads "Go beat the Bag Brute!".

## Suggestions (optional, not changed)
- Zone 1 fills first with ads. With 8 players and 4 bosses (3 in other zones), a busy zone leaves players waiting. Optional: `Config.Zones.M5.RESPAWN_S` 6 -> 3 (a captured boss back in 3.5 s), the smallest lever; or zone 1 `ROLLING` 2 -> 3. Both are the manager's call.

## Follow-up checks (REL-BOSS-2 Titan exempt, REL-BOSS-3 respawn 3 s), 2026-12-01
- Code: `Systems/Roam.lua` (hold not exclusive, isTaken false, takenBy nil, capture skipped for kind 'titan'; header updated), `Controllers/BossVisuals.lua` (takenFor skips a Titan), `Shared/Config/Zones.lua` RESPAWN_S 3. Fight's 'taken' refusal is unchanged and never fires on a Titan (isTaken false).
- Checks restored to their pre-REL-BOSS-1 text: Events B9/B10, E2E E15 (git checkout of my edits). BossLock L11 rewritten (two fights on a Titan at once, no 'taken'), L13 added (both wins count in Events, the Titan stays up, each player 'beaten' once). Respawn rows: Roam/a numbers row (RESPAWN 3), ContractM5, Curves config readback, E2EM5 M10 now read 3 (or the config).
- Client timing at 3 s: leave burst 0.5 s and arrival pop 0.6 s; no "comes back in" text reads RESPAWN_S.

| Run (Studio MCP, lock held, stand-in store) | Result |
|---|---|
| BossLock/a | 22 / 0 (L9 respawn 3.00 s; L11, L13 Titan exempt: 2 fights at once, wins 0 -> 2, Titan stays) |
| BossLock/t | 11 / 0 (retarget 0.03 s) |
| Roam/a, Roam/c | 30 / 0 (simulated hour: 43 captures, respawn gap 3.00 s), 34 / 0 (C8 bag boss back in 3.00 s) |
| Events/b, Events/c | 24 / 0 (B9 'beaten' once per player, B10 EventStop), 17 / 0 (C4 six winners counted) |
| Not run | E2E, E2EM5, ContractM5, Curves (rows edited only) |
| Scans | check_guard 293/0, check_skin 0 hits |
End state: gate cleaned up, Workspace attributes `HussForBosses` only, lock released.

UNVERIFIED (two accounts) row 6 now reads: A and B fight the Titan at the same time; both can win it once each; it stays until its event ends. Row 4: the boss returns about 3 s after the win.
Open: the Fight.Start comment in `Shared/Net.lua` still says the Titan is captured ("Titan included"); Net.lua is another agent's file right now. Fix with the next Net.lua edit (comment only, no behaviour).
