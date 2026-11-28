# M3-F11-1 Feel layer: evidence

Agent: animator-vfx (`animator-feel`), 2026-11-28. Spec: `requirements/m3-feel.md`.

## Files (game repo)
- New: `src/StarterPlayer/StarterPlayerScripts/Controllers/Feel.lua`, `src/ReplicatedStorage/Shared/Config/Feel.lua`,
  `studio/checks/Feel.lua`.
- Changed (rows only): `src/ReplicatedStorage/Skins/brickbrawl/Effects.lua` and `stub/Effects.lua` (`feel` row),
  `src/ReplicatedStorage/Shared/TestHooks.lua` (`FeelShow`, `FeelOptions`), `team/test-hooks.md` (same two).
- Not changed: `Main.client.lua` (the AUTO_START seam starts Feel), `Config/init.lua` (auto-loads children),
  `Ui/Settings.lua` (no options table; rows specified for the gui-designer), `BossMoves.lua`, `BossFx.lua`.

## Repo scans (run 2026-11-28, no Studio needed)
| Scan | Result |
|---|---|
| `python tools/check_skin.py` | 130 files, 0 hits (no colour, name or asset id outside Skins) |
| `python tools/check_labels.py` | 2 BillboardGui creations, 0 problems (the damage number: studs, AlwaysOnTop off, MaxDistance 150) |
| `python tools/check_streaming.py` | 0 unmarked one-shot lookups (the `Plots` lookup is marked stream-ok) |
| `python tools/check_guard.py` | 110 studio scripts, 0 without the guard (the new check included) |

## Studio check `studio/checks/Feel.lua` (edit mode, after a sync)
Status: see "Runs" below. What it proves: every Config.Feel.EVENTS row fires exactly its channels once; camera back to
rest within 0.001 studs / 0.01 deg (still camera and a camera moved every frame by its owner: Feel's write = owner x
offset); stacked big events at rest within 1.5 s and under the cap; Screen shake off = camera untouched; Reduced motion
= no camera motion, hit stop, slow-mo or desaturate; overlay onsets <= 3 in any second under hits every 50 ms; 200
events + 200 damage numbers grow no pool; hit stop leaves the hold bar's fill exactly elapsed / barEnd (fake clock) and
within 5 ms of the wall clock (real time); edge gui under the HUD; the boss card clear of the Huss button and the bar on
a 874 x 402 phone; nothing left in Lighting or Workspace.

## Runs (Studio MCP, `studio` lock held 04:19 to 04:23, 2026-11-28)
1. Full DevSync after 3 quiet minutes in `src/` (146 files, 144 modules swapped). `checks/Feel.lua`: **48 PASS / 2 FAIL**.
   The two FAILs were real: the boss card at `CARD_Y = 0.3` overlapped the hold bar (x 592..616, y 136..320) and the Huss
   button holder (x 582..798, y 152..368) on the 874 x 402 phone (card y 81..160 at its 1.12 peak). Rects read back in
   Studio. Fix: `Config.Feel.POPS.CARD_Y = 0.22` (card y 49..127).
2. Others had edited `src/` in the meantime (Ids, Skin, Names, Passes, Ui/Pets), so no second full sync: the fix was
   applied as a runtime override of the same value (`Config.Feel.POPS.CARD_Y = 0.22`, equal to the file) and the
   check run again: **50 PASS / 0 FAIL**. Highlights: every one of the 20 events fires exactly its row once; camera
   back to rest 0.00000 studs / 0.0000 deg; stacked big events (hit + last heart + defeat + three) peak 0.701 studs /
   0.86 deg, at rest in 1.28 s; on a camera moved every frame Feel's write = owner x offset (worst 0.00000 studs);
   Screen shake off: 0 camera writes; Reduced motion: no camera motion, hit stop, slow-mo or desaturate; hits every 50 ms
   for 3 s gave 9 onsets, worst 3 in any second; heartbeat 2.35 thumps a second; 200 events + 200 numbers: pools
   10 -> 10, built 30 -> 30; hold bar after a 0.16 s hit stop: 0.3333 vs 0.3333 (fake clock), 0.00 ms off (wall clock);
   card clear of the button and the bar; nothing left in Lighting or Workspace.
3. Play mode, 17 s (`run_script_in_play_mode`, server side): `HFB_FeelShow` set to 12 events in turn, then
   `FeelOptions=shake=off` + `playerHit`. Server log: no errors. **The client's output is not visible through the MCP**
   (the console shows the server only), so the client-side effects in play are `UNVERIFIED` until the main session
   looks (list below). Attributes cleared, play stopped, lock released.
Note for the on-screen look: a client clears `HFB_FeelShow` locally after playing it, but the server's copy stays; set a
different value each time (or set nil, then the value) so the change replicates.

## On-screen checks for the main session (computer use; each UNVERIFIED until looked at)
Play mode, phone emulator 874 x 402 and desktop 1920 x 1080. Set `Workspace.HFB_FeelShow` to each value in the
command bar (client: it is read by the client, set it from the client view or with the server's attribute replicated).
Clear `HFB_FeelOptions` after.
1. On the own bag pad: hold and release in the perfect zone. Expect: a small camera push in, a short shake, the bar's
   outline flashes yellow (the yellow zone itself not covered), both gloves pop, the bag tilts and squashes away and
   throws grey dust; beat 3 a little bigger. A near-miss: a tiny push only. A tap: one glove pop, no camera move.
2. `FeelShow=playerHit` next to a boss (or a real Miss in a fight): red screen edges (three hard steps, middle clear),
   a hard shake pushing away from the boss, a brief grey-out; Huss button and hold bar drawn OVER the red.
3. `FeelShow=heartBreak` in a fight: the next heart pops and throws 4 red squares; the plate shakes. `heartbeat`: red
   lub-dub edges about once a second, `heartbeatOff` stops it.
4. `FeelShow=bossWindup` near a boss: orange edges and a slow camera lean.
5. `FeelShow=bossDefeated` near a boss (or win a fight): short freeze then slow avatar, camera eases back and up,
   confetti in the tier colour, the boss card pops at upper middle, clear of the button and the bar.
6. `FeelShow=damage` / `damageCrit` near a boss: "-1,234"-style number above the boss, rising; it shrinks as the camera
   backs off (world-label rule); crit is yellow and bigger.
7. `FeelShow=bossPlaced`, `incomeCollect`, `upgradeBought`, `petEquipped`, `carryPickup`, `zoneEntered`: dust / green
   squares / confetti / slight dip / white edge, nothing over the HUD.
8. `FeelOptions=shake=off` then a perfect release and `playerHit`: no camera motion, edges still. `FeelOptions=reduced=on`:
   no camera motion, no freeze, faint edges, steady heartbeat.
9. Busy scene: in zone 3 with 10+ bosses walking, fire `playerHit` and `bossDefeated` while holding the bar on a phone
   viewport: frame time stays where it was (BossFx's `HFB_FxReport frameMs` before and after), no hitch.
10. In a fight, check the fight camera returns exactly to its framing after a shake (no slow drift over a minute of
    hits) and that after leaving the fight the default camera turns normally (no drift).
Haptics: `UNVERIFIED` until a phone and a gamepad try a perfect release and a hit.
