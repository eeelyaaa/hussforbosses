# M7 no TOO STRONG (scripter-notoostrong, 2026-12-02)
Manager: no TOO STRONG labels or checks; every boss fightable, only the existing difficulty words show (decisions.md "No TOO STRONG").

## Removed
- Controllers/Ring.lua: the TOO STRONG ring-edge label, the FIGHT button text swap (updatePrompt, promptChanged/promptWhich), ratioLimit/RATIO_FALLBACK, bossPower, myPower, Ring._zoneGoalsOn, Ring._power. Ring.wantedFor(st) now returns "giant" or nil. Ring.snapshot has no promptWhich.
- Config/ZoneGoals.lua: TOO_STRONG_RATIO and tooStrong(). Kept: threshold, nextGoal, READY constants.
- Names (brickbrawl and stub): zoneGoal.tooStrong. Comments in Systems/ZoneGoals, Ui/ZoneGoal.
- Checks: ScreensM7Goals block T (ratio, 2.51x, 3x, zero Power, ZONE_GOALS off) replaced by one row "no ordinary boss gets a ring word"; giant rows kept. ZoneGoals a5 removed; a16 now "a fight at 3x starts" (f.ratio > 3).
## Kept
Giant ring "1.5x YOU" (own flag GIANT, own words; it never used the ratio, only the label plumbing). Next-zone chip, ZONE n READY. Difficulty words untouched (not edited). Loss toast fightLost "Too strong! Get more Power..." in Names toasts is the published after-a-loss line, not a boss label or check: left, flagged for the manager.
## Checks
- grep TOO_STRONG|tooStrong|TOO STRONG in src and studio: none.
- tools/check_skin.py: 0 hits.
- Studio checks (ScreensM7Goals, ZoneGoals, ScreensFight, CheckSkin, TextFit, FlagsOffM7, Features): see result line below.
- Studio checks: UNVERIFIED. Studio was in play mode for another agent and the studio lock queue did not reach me; the lock was not held, nothing ran. Orchestrator: after a sync run ScreensM7Goals, ZoneGoals (phase a), ScreensFight, CheckSkin, TextFit, FlagsOffM7, Features. Expect ScreensM7Goals block T: 2 rows fewer than before plus giant rows still pass.
