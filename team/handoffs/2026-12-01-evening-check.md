# Evening check, 2026-12-01 about 21:00: first ad players, fixes overnight, publish in the morning

Written by the day session's orchestrator for a NEW chat. The manager asked for it in these words:
"let's do a check tonight after ads have been running for a bit to determine what users have been doing. see if we can improve
retention or something - maybe clear up confusion, and check group posts for bugs. then we can have overnight agent running with
fixes. and publish in morning. all while maybe working on m7."

## The goal for the new chat
1. **Read what the first real players did** (read only, in the manager's Chrome): Ads Manager, the experience's Analytics, the group's posts.
2. **Say plainly where players get stuck or leave**, and propose a short list of fixes that could lift retention or clear up confusion.
   The manager picks. Bugs are fixed without asking; anything that changes the game is the manager's call.
3. **Run the approved fixes overnight** with the agent team, verified, saved to Roblox, committed locally.
4. **Hand the manager a build to publish in the morning**, with a short list of what changed and what is unverified.
M7 is a separate chat (`/build huss-for-bosses until M7`), started by the manager. Do not start M7 in the evening chat.

## Where things stand (end of the day session; check each against the files before trusting it)
- **Live game:** published by the manager 2026-12-01 12:49 (the release build, save v6). Public, but open to **ages 16+ only** until the
  game reaches "100 highly engaged players" (Creator Dashboard > Manage audience). Devices: desktop, mobile, tablet, console; VR off.
- **Ads paused by the manager on 2026-12-01 (their words: "I'm pausing ads until you finish regression"), to be switched back on
  once today's build is published. Read the campaigns' real start time and on/off state in Ads Manager; do not assume 14:30.**
- **Ads (the manager created them, scheduled for 2026-12-01 14:30 PST):** "Qualify for Kids & Select", $10 a day, 6 images, ends Dec 7 23:59 PST;
  "Plays", $6 a day, 9 or more images, **no end date when last read** (the manager was told; check whether it now ends Dec 7).
  Both showed "Gameplay video not found" (the page video not uploaded or still in review). Plan and how to read results:
  `team/requirements/ad-campaign-1.md` (section 4 has the daily table to fill; day 1 is Roblox's learning period).
- **Analytics baseline before ads:** all six funnels (Onboarding 17 steps, Trip, Rewards, Upgrade, Shop, Rebirth) had data from the two
  test accounts only (the manager 28683760 and the alt 11985017792), every step 100%. So any drop-off seen tonight is from real players.
  The Rebirth funnel's first step showed a blank name (not looked into). A new funnel "Playtime" exists from today's build.
- **Today's build (in the working tree; ask `git log` and `team/build-state.md` whether it was committed, saved and published):**
  - Bug fixes from the manager's phone playtest: tutorial dim edge to edge on notched phones (TUT-FIX-1, 1b); no pause after 10 Power
    (TUT-FIX-2); other players see a carried or dropped boss (REL-CARRY-12); long names fit the plot board (REL-NB-3); the Rewards "!"
    only when something is claimable (REL-RWD-2); the group-join reward ON for Live (REL-RWD-3, cash + 2x Power; at M9 a glove is added
    and earlier claimers can claim it, REL-RWD-4). The carry slowdown STAYS (REL-CARRY-14; the no-slowdown idea was withdrawn).
  - **Playtime rewards** (plan `team/requirements/playtime-rewards.md`, approved "go with the recommendations", wanted live today):
    8 gifts at 2, 5, 10, 15, 20, 30, 45, 60 minutes played per UTC day, a PLAYTIME tab in Rewards, a countdown chip by the Rewards
    tile, idle pause after 3 minutes. Behind the flag `PLAYTIME_REWARDS` in `Shared/Config/Features.lua`. Security read PASS
    (`team/audits/playtime-rewards-security.md`). Economy model: first rebirth 13 to 17% earlier (`tools/ptr_econ.py`).
  - **The save is version 7 from this build on.** After publishing it the manager restarts servers ("Restart Servers for Updates" /
    "Migrate to latest update" on the game page). Never publish older code over it: a v6 server gives v7 players a temporary profile.
  - Regression record: `team/verification/release-2026-12-01-gate.md`. On-screen record: `team/decisions.md`, entry "on-screen gate".
- **Still unverified by anyone's eyes:** controller play on screen; a second player's view of a carry (two accounts); the playtime chip
  on a real phone (in the iPhone emulator the right-hand tiles wrap to two columns and the chip hides); idle pause and the midnight
  "gifts from yesterday" message; T4 to T5 timing in play.

## What to read tonight, in this order (read only; nothing in a dashboard is changed without the manager's word)
1. **Ads Manager** (create.roblox.com/advertise, experience Huss for Bosses): per campaign spent, impressions, clicks, CTR, plays, cost per
   play; per image the same. Note the 48-hour reporting delay the page states. Fill the daily table in `ad-campaign-1.md` section 4.
2. **Creator Dashboard > Huss for Bosses > Analytics:**
   - **Funnels > Onboarding**, by user: the step with the biggest drop is tonight's main answer. Then Trip, Rewards, Upgrade, Playtime.
     The page updates on a delay (it said "last updated 11:00" at 13:00), so say what time the data is from.
   - **Engagement** (average playtime, session length), **Retention** (day 1 will not exist yet: say so), **Acquisition** (where
     players came from), **Economy** if it has data, and Monitoring for errors or crashes (client and server error rates).
   - **Manage audience:** the count toward 100 highly engaged players.
3. **Group posts:** the group "Huss for Bosses" (id 432262304) wall / forum on roblox.com, and the experience's Feedback page in the
   dashboard (Audience > Feedback). Copy each bug report in the player's words with its time; do not reply or post.
4. **Error logs** if Monitoring shows any: the top messages and counts.

## How to report to the manager (short)
What the numbers say (with the sample size), the one weakest step, the bugs found, and a list of at most five fixes in order of
expected effect, each marked BUG (will be fixed) or CHANGE (needs the manager's yes). Say what is too early to conclude: with a few
dozen players a 10 to 20% gap is noise.

## Overnight work, once the manager has picked
- Rules as always: specialists build (set `model` on every launch), the main session looks on screen under the locks
  (`scripts/lock.sh`, `computer` then `studio`), the stand-in profile only (`HFB_SaveOff`, `HFB_AgentGuard`; never the manager's
  profile), Studio is already open (never start it), save with File > Save to Roblox, commit locally, **never publish, never push
  unless asked, no Robux, no sign-ins**.
- A bug-fix build must pass the bug-fix gate in `team/release-readiness.md` before it is offered. New features stay behind a flag in
  `Shared/Config/Features.lua`, off for Live.
- If M7 is being built in another chat at the same time: both chats edit the same working tree and share one Studio. Take turns through
  the locks, sync before every check, keep fixes to files M7 is not in, and tell the manager at once if the two collide. Commit fixes
  as their own commit so the morning publish can be told apart from M7 work.
- Morning handoff: what changed (in plain words), what was seen on screen, what is unverified, and the reminder to restart servers
  after publishing.
