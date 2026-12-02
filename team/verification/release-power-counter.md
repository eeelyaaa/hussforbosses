# REL-HUD-2: Power counter at 0 after join (2026-12-01, scripter-power-zero)
Cause, fix and scope: see `decisions.md`, REL-HUD-2. Files: `src/ServerScriptService/Data/Session.lua` (Stat_ attribute mirror in sendChanged), `src/StarterPlayer/StarterPlayerScripts/Ui/Counters.lua` (lastStat, seedFrom, first value as is), `Main.client.lua` (seed after connecting).
## Ran (Studio MCP, edit mode, after a sync; HFB_SaveOff / AgentGuard set for the attempted play, all HFB_ attributes cleared, end state HussForBosses only)
- `checks/PowerCounter.lua` (new): 11 passed. Returning player with no snapshot ever (seeded from Stat_ attributes): first HUD frame shows 8,800 and $76.2K; value before the HUD exists; rebuild after the value arrived; four size classes; later rise still rolls.
- `checks/UiFun.lua`: 113 passed, 1 failed (A6, known and unrelated), 1 UNVERIFIED (as before). `checks/HudViews.lua`: 287 passed, 0 failed.
- The server's own Power: nothing server-side reads Stat_ (grep); Bag/Punch read the profile, so the bug was display only.
## UNVERIFIED (the MCP play mode has no client player; server mode has 0 players)
- The mirror in `sendChanged` and the client seed in a real join. On screen, main session, Play with HFB_SaveOff=true on the stand-in/test profile: give it Power (SetPower), leave and rejoin (Rejoin hook or stop/start), the Power plate reads the stored number on the first visible frame, no count-up from 0; in the Explorer, Players.<you> has attributes Stat_power, Stat_cash. Repeat on the phone emulator throttled to a slow CPU.
