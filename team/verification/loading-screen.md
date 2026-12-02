# LOAD-1 join loading screen (gui-loading, 2026-12-01)

Status: BUILT, NOT RUN. Not synced to Studio, no screenshots. The Studio MCP was not connected in this session (CONNECTION_CLOSED) and the
`studio` lock was held by scripter-rejoin with scripter-upgstale and gui-tut5 queued ahead; the request was withdrawn and the lock released
(never held). Everything below is UNVERIFIED until the main session runs it.

Files: `src/ReplicatedFirst/Loading.client.lua`, `src/ReplicatedStorage/Shared/Config/Loading.lua`, `Skins/brickbrawl/Names.lua` (`loading`),
`Shared/TestHooks.lua` + `team/test-hooks.md` (LoadingForce, LoadingDelay, LoadingTimeout).

Checks to run (sync first; play mode, Stand-in profile / SaveOff):
1. HFB_LoadingForce=ready, HFB_LoadingDelay=6 set before play: screen up from the first frame, bar fills, then fades at ~6 s; `LocalPlayer.HFB_LoadingDone` true; `HussLoading` gone; no errors.
2. HFB_LoadingForce=hold, HFB_LoadingTimeout=5: fades at 5 s with a `[HFB] Loading: timed out` warning; the "Still loading" line appears at 8 s if the timeout is longer.
3. Input blocked while up: tap/click does nothing underneath; WASD/Space/gamepad do not move the avatar; free right after the fade starts.
4. Real signal: unset hooks, `LocalPlayer:SetAttribute("HFB_ClientReady", true)` from the client command bar ends it once HussHud exists; HFB_ClientReadyProgress 0.5 moves the bar.
5. Sizes: 640x300 phone, 874x402, tablet, 1920x1080 desktop (mouse), gamepad: panel inside the screen, nothing clipped, title and line >= 14 px on screen, glove shows.
6. Hooks cleared afterwards (TestHooks.clearAll).
