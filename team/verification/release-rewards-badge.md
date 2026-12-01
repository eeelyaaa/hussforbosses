# REL-RWD-2: REWARDS "!" badge (2026-12-01, gui-rewards-badge)

Cause: see decisions.md REL-RWD-2. The badge counted the group card (off on Live, not drawn) and invite gift without asking the server whether they were claimable, and was not quiet at tutorial step 0.

Changes
- src/ServerScriptService/Systems/Rewards.lua, Rewards.state: `group.claimable`, `invite.claimable` (display flags; claim paths untouched).
- src/StarterPlayer/StarterPlayerScripts/Ui/Alerts.lua: onRewardsState reads `claimable` for group and invite; onTutorialState `tutorialActive = p.done ~= true`.
- studio/checks/RewardsBadge.lua (new), studio/checks/ScreensRewards.lua (state() helper adds the claimable fields).

Checks (Studio MCP, edit mode, DevSync, stand-in payloads; no profile touched, no HFB_ attribute set by this agent, HFB_SaveOff not needed)
- RewardsBadge: 13 passed, 0 failed (no "!" at tutorial step 0 / 3, none with group card off, "!" when Day 1 claimable and gone when the claim's State arrives, same for group and invite, server Rewards.claimable false before tutorial / true after / false after today's claim).
- ScreensRewards: 250 passed, 0 failed (regression).
- Not run: Play mode with a real server (the server-side `claimable` fields are covered by reading the code, not by a play run). A playtime reward does not exist in this game.
- Note: workspace attribute HFB_AgentGuard was present when I finished; I did not set it (another agent's). End state otherwise HussForBosses.

On-screen checks (main session, UNVERIFIED until looked at)
1. Play as a fresh profile (stand-in store): HUD REWARDS tile has no "!" through the tutorial. After the tutorial ends the Rewards screen auto-opens with Day 1 claimable, and the tile shows "!" if closed; claim, tile clears at once.
2. As an existing player who claimed today: no "!". Group card hidden on Live config: still no "!".
3. Studio (group card on): a player not rewarded and tutorial done shows "!"; after the group claim it clears.
