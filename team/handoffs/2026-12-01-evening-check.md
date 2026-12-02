# Evening check, 2026-12-01 about 21:00: publish the evening build, read the first ad players, fixes overnight, short videos

Written by the day session's orchestrator for a NEW chat, last rewritten about 17:50. The manager's words for tonight:
- "let's do a check tonight after ads have been running for a bit to determine what users have been doing. see if we can improve
  retention or something - maybe clear up confusion, and check group posts for bugs. then we can have overnight agent running with
  fixes. and publish in morning. all while maybe working on m7."
- "make note that tonight we should make youtube shorts and tiktok format videos to advertise."
- "tonight at 9pm when we check the stats I will want to publish this new stuff" (the evening build, below).

## The goal for the new chat, in order
1. **The evening build.** Read `team/build-state.md` (last block) and `git log` first. If the day session finished it: it is saved to
   Roblox and waiting for the manager to publish; say so and remind them to restart servers after publishing. If it did NOT finish
   (no "ready to publish" block after 17:00, or uncommitted changes in `git status`): finish it before anything else, see
   "The evening build" below. The manager publishes; the main session only saves.
2. **Read what the first real players did** (read only, in the manager's Chrome): Ads Manager, the experience's Analytics, the group's
   posts and the Feedback page.
3. **Say plainly where players get stuck or leave**, and propose at most five fixes. Bugs are fixed without asking; anything that
   changes the game is the manager's call.
4. **Run the approved fixes overnight**, verified, saved to Roblox, committed locally, for a morning publish.
5. **Short vertical videos** for YouTube Shorts and TikTok (section below).
M7 is a separate chat (`/build huss-for-bosses until M7`), started by the manager. Do not start M7 in the evening chat.

## What is LIVE (published by the manager 2026-12-01, last publish about 16:15, servers restarted)
- Save schema **v7**. Never publish older code over it: a v6 server gives v7 players a temporary profile.
- Morning build: tutorial dim and no pause after 10 Power, other players see a carried or dropped boss, long names on the plot board,
  the Rewards "!" rule, the group-join reward on (cash + 2x Power; the glove is added at M9), **playtime rewards** (8 gifts, flag
  `PLAYTIME_REWARDS` on). The carry slowdown stays.
- Afternoon build (commit `07f95b2`): **bosses are shared** (one fighter, one capture, respawn 3 s, the Titan exempt, a per-player
  tutorial target with spares: REL-BOSS-1/2/3); Upgrades header cash (REL-UI-9); walk and carry upgrades while carrying (REL-UPG-1);
  the small phone tutorial with on-screen arrows (TUT-PHONE-1, TUT-ARROW-1); events as a 3 s plate then a timer chip (EVT-UI-1);
  hold to sell for every boss (REL-SELL-1/2); the "2x" label on boost chips (REL-HUD-1); the **Auto Collect pass** (id 2105488880,
  on sale at 99 Robux, flag `AUTO_COLLECT` on; the manager's screenshot showed a "+$72" auto collect pop in the live game).
  Lighting was tried and reverted.
- Audience: public, **ages 16+ only** until "100 highly engaged players" (Manage audience). Devices: desktop, mobile, tablet, console.
- Ads: the manager paused them during the day and was to switch them back on after publishing. Two campaigns: "Qualify for Kids &
  Select" $10 a day, 6 images, ends Dec 7; "Plays" $6 a day, 9 or more images, **no end date when last read**. Both showed "Gameplay
  video not found". Read the real on/off state and start time in Ads Manager; do not assume. Plan: `team/requirements/ad-campaign-1.md`.

## The evening build: last saved to Roblox 21:59, commit `2e7f340` (`team/build-state.md`, last block)
Update, about 22:05: after 20:21 two small changes went in and were saved (21:59): the Carry Speed row is always listed (MAX look for a
Rocket Duck owner) and the Speed chip always reads SPEED (REL-UPG-2, REL-HUD-4; `team/decisions.md`). The manager tested the top speed
(75) in Studio and said "this speed feels good": no cap. PUBLISHED: the manager, about 22:15, "yea game has been published and servers restarted" (they
used the restart option, "Restart Servers for Updates", not Shut Down All Servers; watch group posts for a lost upgrade level). This build is LIVE. Two new M7 notes are in `team/requirements/m7-plan.md` (rarity on bosses in a base; the fight's RUN
button lower on PC), commit `832302e`. The top-speed test line below is done.
After the manager publishes: **Shut Down All Servers**, not the gentle restart (old servers cut the new upgrade levels down and save).
Then the manager's top-speed test: 75 studs a second (Run Speed 13 with Rocket Duck); they decide on a cap.
Left for overnight: the play checks the evening gate did not run (list in `build-state.md`), the S3 check row, the badge-hop cap,
the phone tutorial pointer rows, the chip's CARRY SPEED state on screen. What follows is the 17:50 picture, kept for the wording.

## The evening build as it stood at 17:50
The manager: "okay keep going, let me know when it's ready to publish. if you finish before 9 i'll publish it then. just make sure to
save yourself". Pieces and where each stood at 17:50 (trust `build-state.md` and the verification files over this list):
- **Power counter shows 0 after a rejoin** (REL-HUD-2): fixed in code, scripted check 11/0, a real rejoin not seen. Known remainder:
  other listeners of the first `Profile.Changed` (Pads, BossVisuals, the Upgrades panel) can miss it the same way; the full fix is a
  "client ready, resend" step in `Shared/Net.lua`, not done.
- **Four weekly leaderboards** (flag `LEADERBOARDS`, Live = false until its gate): time played, most Power (the week's peak), most cash
  earned (bought cash excluded), bosses captured. Server `Systems/Leaderboards.lua` (OrderedDataStores per board per UTC week, no save
  change; checks 63/0), four physical boards on the old market-stall spots in the yard (the manager approved the spot and top 5 rows:
  "looks good", "top 5 acceptable"), a gold YOU row with the player's rank to 100 then "100+". Seen on screen with three boards; the
  fourth not yet seen. Contract, budget and the two-device test: `team/verification/leaderboards.md`, `leaderboards-world.md`.
  Note for the manager: the bosses board can be farmed at about 10 to 12 captures a minute on the weakest boss (told; not changed).
- **First rebirth at 1,000,000 Power, later rebirths progressively harder** (PACE-2; the manager went 2M, then 3M, then "ok, let's
  change it to 1 million for first rebirth. then make it progressively harder with further rebirts."): in progress with an Opus
  scripter at 17:50. The new table must rise in real effort at every step (each rebirth multiplies bag Power by 1 + n). At 1M the
  player rebirths before zone 6: the agent was asked to report anything that assumes otherwise. Numbers and reasoning:
  `team/requirements/first-rebirth-pacing.md`.
- **A HUD button to the speed upgrade** (REL-HUD-3; "players aren't finding the walk speed upgrade"): opens Upgrades at the Run Speed
  row; reads "Carry Speed" and opens that row while carrying ("make it say 'carry speed' when the person is carrying"). In progress at
  17:50; placement on a phone is the open risk (the HUD is tight).
- **Walk speed 1.5x and a few extra levels on every upgrade track** ("walkspeed feels a little slow. let's make it 1.5x whatever it is
  now. and make more upgrades. also make more levels for all the bag/punching/speed/cash upgrades. basically few extra levels to
  everything"): spec being written at 17:50 (`team/requirements/more-levels-and-walk-speed.md`), then built. Risks named to the
  manager: hazards tuned to the old speed, control on a phone at the top speed, the server's speed check, tracks that cannot extend
  (Punch Speed, Carry Speed at 100%), agreement with the new rebirth table. **The manager will test the top speed themselves:** "i
  will have you give me the top maximum possible speed later to test, with all pets and stuff enabled for walkspeed and i'll see how
  fast it moves and tell you if we need to put a maximum top speed", "after you finish your regression". So after the regression
  gate: tell them the maximum speed (every level, pet, pass and boost counted) and how to reach it in a test; they decide on a cap.
- **Before it is offered for publishing:** the FULL regression gate on the combined build (`team/release-readiness.md`; the afternoon
  build shipped on each agent's own checks only, and the manager was told the full gate would run this time), the leaderboards gate
  line and flag, an on-screen look (four boards, the Rebirth card with the new number, the speed button on a phone, a run down a zone
  lane at the new speed), Save to Roblox, a local commit, then tell the manager. After their publish: restart servers.

## What to read tonight, in this order (read only; nothing in a dashboard is changed without the manager's word)
1. **Ads Manager** (create.roblox.com/advertise, experience Huss for Bosses): per campaign spent, impressions, clicks, CTR, plays, cost
   per play; per image the same. Note the 48-hour reporting delay. Fill the daily table in `ad-campaign-1.md` section 4.
2. **Creator Dashboard > Huss for Bosses > Analytics:**
   - **Funnels > Onboarding**, by user: the step with the biggest drop is tonight's main answer. Then Trip, Rewards, Upgrade, Shop,
     Rebirth, Playtime. Say what time the data is from (the page lags by hours). Baseline before ads: only the two test accounts
     (28683760 and 11985017792), every step 100%; the Rebirth funnel's first step showed a blank name (not looked into).
   - **Engagement**, **Retention** (day 1 will not exist yet: say so), **Acquisition**, **Economy**, and Monitoring for errors.
   - **Manage audience:** the count toward 100 highly engaged players.
   - **Monetization > Passes:** any Auto Collect or other sales.
3. **Group posts:** the group "Huss for Bosses" (id 432262304) wall on roblox.com, and Audience > Feedback in the dashboard. Copy each
   bug report in the player's words with its time; do not reply or post.
4. **Error logs** if Monitoring shows any: the top messages and counts.

## How to report to the manager (short)
What the numbers say (with the sample size), the one weakest step, the bugs found, and at most five fixes in order of expected
effect, each marked BUG (will be fixed) or CHANGE (needs the manager's yes). Say what is too early to conclude: with a few dozen
players a 10 to 20% gap is noise.

## Short vertical videos (tonight)
Vertical 9:16 cuts for YouTube Shorts and TikTok. Start from `assets-src/page/video/` (the 16:9 promo, build scripts `src/build_v*.sh`,
clips in `clips/hq/` and `clips/hq2/`, the photo helper `studio/BuildPhotoMode.lua` with `HFB_Photo` modes) and its README (recording:
ffmpeg gdigrab of the maximised Studio viewport, mouse parked, 60 fps). For vertical: 1080 x 1920, the hook in the first second, the
manager's "huss huss huss" audio up front, captions inside each platform's safe area, 10 to 20 seconds, several variants.
Lines (the manager: "we need to include lines like 'build your huss', capture powerful bosses, earn cash. build huss empire or
something like that"), in the order of the game's loop: "Build your huss" (the bag, Power going up), "Capture powerful bosses" (a
fight, the boss carried home), "Earn cash" (bosses on the base), "Build your huss empire" (a full base, the end card). Offer two or
three wordings per line and let them pick. Claims true to the game. The manager uploads and posts; the music licence is theirs to
confirm; each platform's own rules apply.

## Overnight work, once the manager has picked
- Specialists build (set `model` on every launch); the main session looks on screen under the locks (`scripts/lock.sh`, `computer`
  then `studio`); the stand-in profile only (`HFB_SaveOff`, `HFB_AgentGuard`; never the manager's profile); Studio is already open
  (never start it); save with File > Save to Roblox; commit locally; **never publish, never push unless asked, no Robux, no sign-ins**.
- A bug-fix build must pass the bug-fix gate in `team/release-readiness.md`. New features stay behind a flag in
  `Shared/Config/Features.lua`, off for Live until their gate.
- If M7 is being built in another chat at the same time: both chats share one working tree and one Studio. Take turns through the
  locks, sync before every check, keep fixes to files M7 is not in, commit fixes as their own commit, and tell the manager at once if
  the two collide. M7 must build on save v7, the existing `Features.lua`, the shared-boss rule and the new rebirth table.
- Morning handoff: what changed (plain words), what was seen on screen, what is unverified, and the restart-servers reminder.

## Open items and things nobody has seen
- Two real players: the "taken" boss look and refusal, a capture disappearing on both screens, an owner's auto collect never touching
  another's pads, real leaderboard lists across servers.
- Controller play on screen (scripted navigation checks only). The playtime chip on a real phone. The idle pause and the midnight
  "gifts from yesterday" message. A real Auto Collect purchase prompt.
- Decisions waiting on the manager: more bosses per zone as well as the 3 s respawn (they said "crowding sounds good" without
  choosing); whether the bosses leaderboard should count only bosses carried home; the M7 carry limit by rebirth
  (`team/requirements/m7-plan.md`, last section, their answers recorded).
- Worth an audit: about a dozen client tables keyed weakly by Instances (`__mode = "k"` in Kit, Feel, BossMoves, BossVisuals, Avatar).
- Higgsfield balance 0.99 credits (one icon was generated today): not enough for another image at the same setting.
