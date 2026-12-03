# M7.5 wave 2: rules every W2 agent follows (orchestrator, 2026-12-02 night)

The game is in AUTONOMOUS mode (`vault/playbooks/autonomous-build.md`). Don't ask the manager: decide with the ladder, log TEAM CALLs in `team/decisions.md`, put manager-only items in `team/manager-todo.md`. The manager reviews in the morning.

## Read first
- Your role's playbook in `vault/playbooks/`, plus `verification.md` and `quality-bar.md`.
- `team/CLAUDE.md` (skin rule, flags, remotes, DevSync, place guard).
- `team/requirements/m7.5-plan.md` (your task's row is the spec for scope, files, checks, evidence), `team/requirements/m7.5-contract.md` (quote it; don't re-decide it), `team/requirements/m7.5-economy.md` section 7 (wording and first-time lines) where your task shows text.
- What W1 left: `team/verification/m75-zones.md`, `m75-hazard-stampede.md`, `m75-world.md`, `m75-model-import.md`, `m75-creature-models.md`.

## What is true now
- The eleven creatures are IMPORTED (group-owned): 15 Models in `ServerStorage.BossScratch`, mesh ids and the one texture id in `team/verification/m75-model-import.md`. `Skins/*/Models.lua` still has stand-in rows for the ten zone creatures; `sp_scrap` has no rows yet.
- Zone 7's world is in `ServerStorage.FlagWorld.ZONE7`; `ZONE7` is on in Studio by default and off for Live. `Config.Zones.count()` / `isLive(n)` are the switch.
- Hooks for feel and sound: Player attributes `Stampede`, `StampedeLostAt`, `CarrySpeed`; `Controllers/Hazards.stompSnapshot()` and `Shared/Hazards.stompState(k, Clock.now())` (the slam is "warn" -> "down" at phase 0.9).
- Save stays v7. No new saved field, no new remote unless the contract names it.

## Hard rules
- `ZONE7`, `RED_PANDA`, `BAG7` stay `Live = false`. With them off the Live game behaves exactly as today; prove it with flag-off rows. Six-zone regressions run with the Live flag set (hook forces ZONE7 off), because ZONE7 is on in Studio (TEAM CALL M75-Z-3).
- Skin rule: no display name, colour literal or asset id outside `Skins/`. Both skins (brickbrawl and stub) get every new key.
- Every action works on touch, mouse and GAMEPAD (D-pad or stick to move, A to choose, B to close, the glyph for the input in use); update `docs/controls.md` if you add an action. Text readable at 640x300.
- UI: the stud look on panels, headers, buttons, counters, cards, toasts; text in clean wells (`Kit.textWell`); one stud grid per surface; scaled, never fixed pixel sizes that break at 874x402 or 640x300.
- World labels are sized in studs, never constant screen size. Check z-fighting on anything placed.
- You own only the files your brief lists. Need a line elsewhere: put it in your report. A sync pulls other agents' half-written files: report a broken file you don't own, don't fix it.

## Studio (one at a time; a lock slip wrote the manager's Studio profile tonight)
- Write ALL your code first. Then take ONE Studio turn for checks.
- `C:/Users/elya/Desktop/ro-team/scripts/lock.sh acquire studio --agent <your-id> --purpose "..."` with the Bash timeout at 600000. Exit 75 / QUEUED: call again within 5 minutes. Run the acquire in the FOREGROUND and note the time it printed ACQUIRED: the 20-minute lease starts then. Renew before it runs out.
- Before EVERY Studio MCP call: `lock.sh status` must show YOU as the holder. If it doesn't, stop and re-acquire. Never leave a call running when you release: wait for it to return.
- When you get the lock: `get_studio_mode` must be `stop`, and read the console once to see no other agent's check is still printing. If one is, wait for it to end.
- Before any Play: set `HFB_SaveOff` and `HFB_AgentGuard` in their own call as the LAST edit step, read them back, and read them back again in the first lines of the play script; if either is missing in play, stop the session and report. Stand-in profiles only; never the manager's profile (`player_28683760`).
- A play call stops near 60 s; one fresh session per batch; a skipped row must FAIL, never pass silently; `run_code` runs in the edit DataModel even during play.
- End state every time you release: Workspace attributes `HussForBosses` only, `get_studio_mode` = stop, nothing of yours left in `ServerStorage.TmpChecks`, StarterGui and SoundService empty of test objects. Do not Save to Roblox; do not commit.
- You have no computer use. Return an "on-screen checks" list (what to open, device size, what should be seen). Until the main session looks, the look is UNVERIFIED: say so.

## Report (short)
What changed per file; check results with counts; flag-off proof; what was NOT RUN; lines other owners need; on-screen checks owed; TEAM CALLs; anything blocked.
