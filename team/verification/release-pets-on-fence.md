# release-pets-on-fence (scripter, 2026-12-01)
The manager: "just have the pets sitting on the fence itself." Facing: "face people walking past (towards the pathways I guess so facing out)."

## What changed
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Pets.lua`: plot pets get a seat on the top rail of the owner's `Fence` (`fenceSections`, `layoutPlots`, `placePlot`); fallback row kept.
- `src/ReplicatedStorage/Shared/Config/PetsLook.lua`: new PLOT_* numbers; PLOT_SIDE_GAP / PLOT_STEP renamed PLOT_FALLBACK_*.
- `studio/checks/PetFence.lua` (installer) and `PetFence.client.lua` (probe); `team/test-hooks.md` (PetForce wording, `HFB_PetFencePlots`).
- Not touched: BuildPlots, the place, the server.

## Run (Studio MCP, studio lock held, HFB_SaveOff = true, HFB_AgentGuard armed by DevSync; the stand-in profile; nothing of the manager's profile read or written)
- PetFence probe, plots 1 (left), 3 (back), 7 (right), 1 / 2 / 4 parked pets each: 30 PASS, 0 FAIL per plot (3 x 30 = 90). Per case: every pet has a seat; base on the top rail's top (worst error 0.000; hover pets include the 0.25 float); centre over a top rail of THAT plot's Fence; no two pets overlap (3D boxes); no overlap with any post; clear of the name board, its posts and the entrance; inside the plot's fence line; on the front fence while it has room; looking out (dot > 0.9 with the section's outward normal and away from the plot centre). Per plot: order stable when pet 2 starts following (owner's order, none moves to a farther section); Fence hidden: the row beside the bag, no seat; Fence back: pets return to the rail.
- Seats with four pets (mole 4.5, pig 4.0, duck 2.5, badger 3.0 wide), plot 1: all on the front fence (x 96), z 176.9 / 185.1 / 208.9 / 217.1, looking +X (out toward the hub); plot 3 (front at z 114) looking +Z; plot 7 (front at x 316) looking -X.
- Existing: PetsClient probe 0 fails (all rows PASS); Pets/a 24, Pets/b 28, Pets/c 17, Pets/e 13 (0 fail; Pets/d, which uses Roblox's real pass answers, not run, no server code changed); CoreLoop/a 20 / 0; HudViews 287 / 0; ScreensPets 434 / 0; `tools/check_skin.py` 0 hits; `tools/check_guard.py` 277 scripts, 0 without the guard.
- End state: play stopped, probes and TmpChecks removed, no `HFB_` Workspace attribute left (`HussForBosses` kept), studio lock released. Nothing committed, saved or published.

## Notes
- The "warn once" of the fallback is by code (warnOnce); the probe checked the fallback positions, not the log line.
- The warn for streaming: the Fence is re-read every pick (0.25 s) and re-laid out when its child count changes.
- UNVERIFIED (on screen): how it looks. See the on-screen list in the hand-back.
