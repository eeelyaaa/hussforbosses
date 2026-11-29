# Orchestrator look in PLAY MODE after G2, 2026-11-29 04:29 (sync 169 scripts, syntax 0 bad; hooks HFB_SaveOff + HFB_TutorialReset; desktop viewport ~840 x 296)
- fresh-player-no-tutorial.jpg: a fresh in-memory profile (Power 0, $0). Server log: `[funnel] Joined`, `[HFB-Analytics] onboarding Joined ... step=1`. HUD has the new Rewards button (gift icon).
- FAIL: NOTHING of the tutorial is on screen after 18 s: no dimming, no spotlight, no speech plate, no arrow/beacon. ScreensTutorial passed 6058/0 in edit mode, so the overlay builds when called; in a real session it is never shown (client not receiving/handling Tutorial.State on join? controller not started? the reset hook path skipping the client push? overlay parented or enabled wrong in play?). Reproduce in a REAL play session with a client log, not edit mode.
- Also seen: the fresh profile still has three pets following (the Studio account owns the old passes): fine. No zone card or reward chest seen (didn't walk).
- NOT SEEN this turn: a fight on a boss that holds, the counter, zone card, Rewards screen, hazards 2-6, Bag Brute.
PLACE SAVED to Roblox 04:31 (zones, hazards 2-6, Bag Brute templates, seven-boss review line).
