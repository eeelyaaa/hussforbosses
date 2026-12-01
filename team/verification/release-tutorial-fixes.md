# Release record: tutorial fixes TUT-FIX-1 and TUT-FIX-2 (2026-12-01, gui-tutorial-fixes)
Files: `src/StarterPlayer/StarterPlayerScripts/Ui/Tutorial.lua` (ScreenInsets None, coverScreen, world-hole origin), `src/ReplicatedStorage/Shared/Config/Tutorial.lua`
(POWER_GOAL_MIN_S 0, POWER_GOAL_WALK_CAP_S 0), `studio/checks/Tutorial.lua` (j8), new `studio/checks/TutorialFixes.lua`. Nothing committed, saved or published.

## Scripted (Studio MCP, edit mode, studio lock held then released; synced with DevSync; no play mode, no profile touched)
`checks/TutorialFixes.lua`: all PASS (32 lines) at 640x300, 874x402, 1180x820, 1920x1080, each with simulated notch insets (Kit.testInsets) and without:
- F1a ScreenInsets None; overlay root at (0,0) and at least the full screen size (at most one design px over, clipped)
- F1b dim cells reach x 0 and the full width, y 0 and the full height
- F1c hole = target rect + HOLE_PAD, max error 0.00 screen px
- F2 Config POWER_GOAL_MIN_S 0, POWER_GOAL_WALK_CAP_S 0
Before the coverScreen change the same run FAILED F1b on 640x300, 1180x820 and 1920x1080 (1 to 2 px short at right and bottom): the sliver was real.
End state: no leftover test GUIs; Workspace attributes HFB_AgentGuard and HussForBosses (HFB_AgentGuard was already set, not set by this check).

## UNVERIFIED (needs Play and a look)
- Real notched device or Studio emulator in play: the dim reaching the notch strips (the script cannot make the engine report a real notch).
- Time from Power reaching 10 to the banner change (0 or 1 frame): server and client play only. Config proves the dwell is gone; the timing was not measured.
- Old checks that wait to observe T4 with Power already at the goal (studio/checks/Tutorial.lua h3, j6/j7, Playthrough 2e) were not re-run.

## On-screen checks (main session, computer use)
1. Play (HFB_SaveOff=true, stand-in store, new-tutorial test profile only), emulator: a notched phone landscape (iPhone 14/15 Pro, 874x402 or larger). T1 "WALK TO YOUR PUNCHING BAG": the dark dim reaches the left and right screen edges and the notch strips, no bright strips; the hole sits on the bag pad + bag; the banner, glove, Skip stay inside the safe area, clear of the notch.
2. Same on a small phone (640x300), a tablet (1180x820) and desktop (1920x1080): no bright line at the right or bottom edge.
3. T4 (Power goal chip): tap to 10 Power. The banner must change to "GO BEAT THE BAG BRUTE" in the same frame the Power number reaches 10 (no pause). Also try with the avatar standing still and walking.
4. T2/T3 and T5 to T11 still change at their usual moments; T12 / T13 / T14 unchanged (they keep their short minimums).
5. Clear HFB_ attributes afterwards (Workspace: HussForBosses only).
