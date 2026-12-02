# Evening analytics check, 2026-12-02 (and any evening after)

## The prompt to paste into a new chat (launched from the ro-team root)
```
Evening check for huss-for-bosses. Read projects/huss-for-bosses/team/handoffs/2026-12-02-evening-check.md first and follow it,
then team/build-state.md (last blocks), team/requirements/evening-fixes-2026-12-01.md and git log to see what the overnight
and M7 work left. Using my Chrome (read only, change nothing): fill today's row in team/requirements/ad-campaign-1.md, read the
Analytics as the note lists, the group posts and the Feedback page. Then tell me briefly what players did, where they got stuck
or left, the bugs you found, and up to five fixes in order of expected effect, each marked BUG or CHANGE, and what is too early
to conclude. Do not publish, do not push.
```

## What to read, in this order (all read only; the experience is GameId 10779089797, group 432262304)
Compare every number with the Tue 1 row and notes in `team/requirements/ad-campaign-1.md` (section 4) and say what changed.
1. **Ads Manager** (Creator Hub > Ads > Manage ads; opens at `create.roblox.com/advertise/manage?universeId=10779089797`).
   Both campaigns: on/off, status, spent, impressions, CTR, clicks, plays, CPP, playtime (plays lag up to 48 h). Open each
   campaign for its schedule and the per-image rows; add the image table under the day's row.
   - **Qualify for Kids & Select ($10/day):** on Tue 1 it spent $0.06 in 8 h (227 impressions). The manager decided (2026-12-01):
     keep it, do not raise the budget until it spends its full $10 a day. If it is still spending only cents, find out why it does
     not serve (audience, learning, the 16+ setting, the form's own messages) and tell the manager; do not change it.
2. **Manage audience:** the count toward "Reach 100 highly engaged players" (0 as of Dec 1 18:00).
3. **Funnels** (Analytics > Funnels, By user, last 7 days; note "Data last updated"): Onboarding first (the biggest drop), then
   Trip, Playtime, Upgrade, Rewards, Shop, Group, Invite, Rebirth. Tue 1 baseline: 20 users, ReachedFirstBossPower 19 ->
   EnteredZone1 15; Playtime 13 -> 8 at 5 min -> 2 at 30 min.
4. **Explore** (Analytics > Explore), the two charts that found tonight's problems:
   - Custom events > `SessionEnd`, Aggregation "Count Unique Users", Breakdown "Custom field 1", Horizontal bar, Cumulative: the
     tutorial step players quit at (`t5` = goToBoss, `t11` = bossUpgrade, `loop` = after the tutorial; step ids in
     `src/ReplicatedStorage/Shared/Config/Tutorial.lua`). Tue 1: loop 16, t5 4, t1 3, t11 3, t8 2, t2 1. Say whether the
     overnight tutorial fix moved t5 and t11 (only players after the morning publish count).
   - Custom events > `ServerIssue`, Count, Breakdown "Custom field 1" then "Custom field 2": Tue 1 had `remoteRate` x26 on
     Boss.Upgrade, Fight.Start, Punch.Huss, Rewards.InviteReport, Upgrades.Buy (NET-RATE-1). Any new kind is a bug.
   - Also worth a look: `FightEnd` by result, `HazardHit`, `BossDropped`, `ReturnedNextDay` (the first D1 signal).
5. **Engagement, Retention** (day 1 should exist by now), **Acquisition** (Sponsored Ads row), **Economy**.
6. **Monitoring > Error report** (Last 1 day, Half Hours): the top messages, counts, first-seen version. Tue 1: 111 errors after
   V841 (95 sound permission). After the morning publish they should be gone (BUG-PERM-1); any left is the first bug to report.
7. **Monetization > Passes > Analytics:** sales (0 on Tue 1).
8. **Community posts** (`roblox.com/communities/432262304`, Posts: Bugs, Requests/Ideas, Feedback, General) and
   **Audience > Feedback**: copy each bug report in the player's words with its time. Do not reply or post.
9. Funnels > **View events** (live, last hour only): useful to see players right now and recent `SessionEnd` rows.

## How to report (short)
What the numbers say with the sample size, the one weakest step, the bugs found, at most five fixes in order of expected effect
(BUG = fixed without asking, CHANGE = the manager's yes), and what is too early to conclude (with a few dozen players a 10 to 20%
gap is noise). Then fixes run with the agent team: verified, saved to Roblox, committed locally, for the manager to publish.
