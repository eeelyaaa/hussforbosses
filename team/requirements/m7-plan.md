# M7: the first update, "The Giant + Boss Hours" (ships Saturday 2026-12-05)

Added by the manager on 2026-11-30: "add it as a milestone I can run in another chat with build command." It is the
update the manager asked for on the same day: "we should do something cool like this as a first update for this saturday
let's say" (a Roblox Event card with a mystery teaser), and "I want this game to have a good core loop that is replayable,
and events that keep people wanting to play and keep going ... so that they can have something to look to".

Run it with: `/build huss-for-bosses until M7`

Source: `requirements/next-update-options.md`, section 4 "Update 1" and section 3 (the game-designer's recommendation,
2026-11-30). The manager asked for it as a milestone; they have not yet answered the five questions in section 5 of that
file. Each one has a default below, marked PROVISIONAL: the build uses the default, logs it, and the manager can change it
before Friday.

## What M7 builds

| Piece | Detail |
|---|---|
| The giant | One new event creature, about twice a Mythic's height (the animator and the triangle budget set the real size). The art-director proposes a name and look in this game's own style, the manager picks; nothing that resembles a known character. Modelled with the creature pipeline, imported group-owned, added to the review line. |
| Boss Hours | Every hour on the hour, for 10 minutes, from the event's start until Sunday 2026-12-13, so it covers two weekends. Server-owned clock. |
| The fight | Zone 1's room. The giant's Power is 1.5 x the player's own, floor 40, so any player can join. 30-second clock. One win per player per Boss Hour. Server decides every result. |
| Rewards | First win: the giant goes to the player's crate as a special (earns like an Epic of the player's best zone, kept through rebirth, under Champ Roo's rules and level cap). Wins 2 to 5: a star each, +25% income each. After that: 2x Power for 10 minutes per win. Nothing in the event is sold. |
| The clock on the HUD | A small chip: "GIANT in mm:ss" from the first minute of a session, and a list of the next hours in the player's local time. Text straight on the studs (the manager's text rule). |
| After the event | The same chip switches to daily Titan Hours at fixed UTC times (option 2), so the clock is never blank. |
| Zone goals (no lock) | A HUD chip with the next zone and the player's progress to it; "ZONE n READY" with a burst and the guide arrow when Power reaches a zone's first boss; the words TOO STRONG on bosses above 3x the player's Power (the fight still starts); a server-wide "UNDERDOG!" callout, no cash, for a first win at 2x Power or more. PROVISIONAL until the manager answers "open or locked". |
| The Event card | Teaser image: the real hub wall and zone 1 gate with the giant's real model blacked out above the wall, two lit eyes, "???" (lab shot, then Higgsfield, then FigCraft; cost stated first). Title "THE GIANT + BOSS HOURS", subtitle "Something huge wakes up on Saturday.". Text for before and after launch is in `requirements/release-page-text.md`, section 5. |

## Rules for this milestone

- No new save key if the giant can use Champ Roo's `special` rules and true-only flags for stars. The tech-lead confirms
  this first. If a save change turns out to be needed, it goes through the `roblox-data` skill with a migration and its
  own check, and the orchestrator tells the manager before building it.
- Nothing sold in the event. The end date on the card is the real end.
- Creating the Roblox Event card is a dashboard change the pack never approved: it waits in `manager-todo.md` for the
  manager's yes (or the manager creates it), with the exact text and image.
- Publishing is the manager's. The update must be published before the event's start minute.
- If launch week turns up a save or tutorial fault, that fix outranks the giant: the orchestrator says so and the manager
  decides whether the date moves.
- Everything else as `team/CLAUDE.md` and `vault/playbooks/autonomous-build.md`: the five quality passes, the stuck rule,
  a model set on every launch, local commits at accepted steps, never pushed.

## Waves

| Wave | Work | Roles (suggested model) |
|---|---|---|
| W0, Tue 1 Dec | Final numbers and the edge cases (leave mid-fight, two clients, server start mid-hour, rejoin, rebirth). Confirm the no-save-key assumption. Creature look, name options, model, import. Teaser picture. Event card text to `manager-todo.md`. | game-designer (opus), tech-lead (opus), art-director (opus), modeler-3d (opus), orchestrator (import, art) |
| W1, Wed 2 Dec | Server: the hourly clock, the event roamer, the scaled fight, rewards and stars, the after-event Titan Hours. Moves, arrival and defeat for the giant. The HUD chip and the hours list. | scripter (opus), animator-vfx (opus), gui-designer (sonnet) |
| W2, Thu 3 Dec | Zone goals (chip, READY, TOO STRONG, UNDERDOG). Sound for the arrival, the win and the callouts. Checks for every new rule, a security read of the new server paths, a two-client run, performance at the hub with the giant present. | gui-designer (sonnet), scripter (opus), audio-specialist (sonnet), qa-exploit-reviewer (opus), performance-optimizer (opus) |
| W3, Fri 4 Dec | The orchestrator's looks on screen at phone sizes. The manager plays one Boss Hour by test hook. Fixes. Review line updated with the giant. Handoff note `handoff-m7.md` and the published-only steps added to `two-device-checklist.md`. | orchestrator, producer (sonnet) |

## Gate (M7 is done when)

1. A Boss Hour starts on the hour by the server's clock, lasts 10 minutes, and a client that joins mid-hour sees the same
   time left (two clients agree within a second).
2. The giant's Power is 1.5 x each player's own (floor 40); one win per player per hour; a second claim in the same hour
   is refused by the server; nothing is granted on a loss, a leave or a timeout.
3. First win puts the giant in the crate once; wins 2 to 5 add one star each and the income rises 25% per star; later wins
   give the timed boost and nothing else; all of it survives rejoin and rebirth as stated.
4. No remote added without validation (type, range, rate, state, distance); the security read finds no CRITICAL or HIGH.
5. The HUD chip and list fit at 874x402 and 640x300, cover no HUD tile, the Huss button or the zone strip, and use the
   manager's text rule.
6. Zone goals: the chip, READY, TOO STRONG and UNDERDOG behave as the table says; no zone is locked.
7. The event ends at its stated end and the chip switches to Titan Hours; a server that starts after the end never shows
   the giant.
8. Hub triangles in view and client script time with the giant present are measured and reported against the M6 numbers.
9. The orchestrator has looked at: the giant on the review line and in zone 1, a whole Boss Hour by test hook on a phone
   size, the chip in the hub and in a fight. Motion, fun and sound are the manager's.
10. Full regression (the gate's play and edit lists) has no new failure; the place is saved; the game repo is committed.

## Provisional answers to the designer's five questions (the manager can change any)

| Question | Default the build uses |
|---|---|
| What is the giant? | No season, so it can come back; the art-director proposes three looks, the manager picks. The card says the event ends 13 December and does not promise it never returns. |
| What time on Saturday? | 14:00 UTC (6 AM Pacific, 9 AM Eastern), every Saturday. |
| Zones open or locked? | Open, with the goals above. |
| Does rebirth feel good? | Not answered; M7 does not change rebirth. |
| Is one hour to zone 6 the pace wanted? | Not answered; M7 does not change the pace. |

## After M7 (not part of this milestone)

Update 2, Saturday 2026-12-12 (small): the Server Huss Meter and a second day-7 special. Update 3, 2026-12-19: the Boss
Book and Star bosses (one save step). Zone 7 or daily quests in January, by what the numbers show. All from
`requirements/next-update-options.md`; each becomes a milestone when the manager asks for it.
