# Huss for Bosses: two-device checklist (published game only)

Written 2026-11-30 by the producer. Merges every item the M2 to M6 records marked UNVERIFIED until published. Nothing on this
list has been run: Studio cannot prove it. Do it in one sitting on a published test build after the steps in "Before you start".

Devices: **Phone A** (a real phone, your main account, on mobile data for the network steps) and **Device B** (a desktop or a
second phone, a second account that is NOT the group owner and has never played; a brand-new account is best). Account B must
not be in group 432262304 for the group steps.

## Before you start (yours; the team never publishes)
1. Remove the review line: in Studio run `studio/RemoveReviewLine.lua` (through the sync), then save the place. A published game with it carries about 373 parts and two always-on costs.
2. Clear every `HFB_` attribute from Workspace (`HFB_SaveOff`, `HFB_TutorialReset`, `HFB_AgentGuard`), save, then publish.
3. Release rule (audit A7): nothing paid should be on sale while a stand-in creature can come out. CR-S3 reports 0 stand-ins; confirm `StandIns` reads 0 before you publish.
4. Do not publish older code over M6 later: M6 saves are version 5; older servers show a temporary profile that never saves.
5. Leave the group reward OFF on Live (default). Group join setting "Anyone can join" is yours; without it the card shows "request pending".
6. Keep a note of the Creator Hub: Analytics, Monetization, and the server log (Developer Console, F9) open on each device.

## The list, in order

### A. First join and the load (Phone A, then B)
| # | Step | What should be seen |
|---|---|---|
| 1 | Phone A: join on mobile data; do not touch anything for 10 s. | Hub appears with no long freeze; music (calm lobby track) plays; no "not saving" chip after the first seconds. Note frame rate and any hitch at join. |
| 2 | Phone A: stand at the hub centre, then the plot, 2 minutes each. | Steady frame rate; the phone is not hot afterward. Record rough fps, memory (Developer Console, Memory tab), heat. Lights stay off on touch (expected). |
| 3 | Phone A: run the lane hub to zone 6 (about 9 s a zone). Watch each gate. | Next zone is there when you arrive, no visible pop-in at radius 384; looking back from zone 1-3 the hub does not pop out; zone 2's far end shows through gate 2. Note memory after zone 6. |
| 4 | Phone A: walk hub to zone 1 and back, then to the lane, standing still and running. | Music changes at the hub gate and back and resumes where it left (does not restart); wind only while running on the lane. |
| 5 | Phone A and B: both open a mesh-heavy place: look at every boss and pet model, every zone wall piece, the Champ Roo card. | Account B (non-owner) sees every group-owned mesh, texture and sound: nothing missing, grey or silent; no asset permission errors in the log. |

### B. Purchases (account on Phone A; never complete a purchase you do not want; use small items)
| # | Step | What should be seen |
|---|---|---|
| 6 | On the Creator Dashboard check the five steal items read off sale. From a test account, try to prompt an old id (an old link). | No purchase dialog opens. |
| 7 | Phone A: open Shop. Compare every Robux number with the dashboard (Rocket Duck reads 149). Check on Device B too if it is in another region. | Prices match the dialog Roblox shows; BUY wording appears if the price is unknown. |
| 8 | Buy a small cash pack. Leave the dialog open 6 minutes, then confirm. | Granted amount equals the amount shown. |
| 9 | Buy a product, leave during the dialog, rejoin. | Granted once on the next join; no duplicate. |
| 10 | Buy a pet pass in game (for example Heart Hedgehog). | Pet owned within 10 s of the dialog closing; follows you; the +2 hearts boost shows; after rejoin still owned with no purchase hint. Time dialog close to owned. |
| 11 | Buy a pet pass on the game page while not in the game, then join. | Owned on join; no "bought" reorder. |
| 12 | Buy Vault Hamster while away more than 2 hours with a capped offline summary. | Shown amount equals the collected amount. |
| 13 | Buy the Starter Pack on the web page, then join; rejoin after a rebirth. | Contents granted once; not again. |
| 14 | Close the dialog on both Buy and Cancel several times. | The prompt frees at once, without a 120 s wait. |
| 15 | Restricted account (paid random items restricted), if you have one. | No Spin button and no spin products. |
| 16 | The four new pass icons and the 97 sounds. | Icons moderated and visible; sounds play on a device where you are not the owner. |

### C. Invites and the group (Phone A inviter, Device B the new friend)
| # | Step | What should be seen |
|---|---|---|
| 17 | Phone A: open Rewards, press Invite, send the invite to account B. B joins from the notification. | Server log notes B was invited by A. B finishes or skips the tutorial: B gets $500 and 2x Power for 15 minutes once. |
| 18 | B places a first boss while A is in the same server. | A gets the greater of $1,000 or 10 minutes of income plus 2x Cash 15 minutes within a few seconds; the invite card's count goes up. This is the invite cash reward you asked to verify (N6). |
| 19 | Repeat with A in another server (credit within 120 s) and with A offline (credit about 5 s after A's next join). | Credit arrives each time; credits are at least 60 s apart; a sixth invitee the same UTC day waits until the next day. |
| 20 | B rejoins. A friend who already played before is invited. | No second credit for B; no gift or credit for the old player. |
| 21 | Share-link invite, if the game shows one. | Record whether `ReferredByPlayerId` carries over. |
| 22 | Group (only if you turned the group reward on): account B not in the group presses JOIN. | Roblox join prompt; after joining, CLAIM gives cash and 2x Power once; second CLAIM says "once"; a non-member CLAIM says "notMember". With the reward off on Live the group card is hidden, not a dead button. |

### D. Two players and the world (Phone A and Device B in one server)
| # | Step | What should be seen |
|---|---|---|
| 23 | A punches and fights; B watches. | B sees A's gloves and punches; bags of others animate at a distance only (no camera shake for B). |
| 24 | A and B fight the same Titan (Titan hook or wait). | Both are paid; banner on both; A wins first and B's fight goes on; after both end the Titan leaves; a third player gets "beaten". |
| 25 | A carries a boss, resets the character, then rejoins mid-carry. | The boss returns to A's spot, in one place, once; the plot is free and a joiner gets a plot. |
| 26 | Server fills to 8; one leaves while another joins in the same second. | The joiner waits up to 40 s then gets a plot, or a clear kick line; nothing is lost. |
| 27 | Quick rejoin to another server. | "Not saving" shows only briefly; the real profile swaps in; no progress lost. |
| 28 | Shut a server down from the dashboard with players in it. | Every profile saved inside 25 s; each player sees a sensible message. |
| 29 | Carry a boss held above the lane (jump apex) on A. | A carrier held above the lane is pulled back as for a teleport (audit A9; only if that fix was built). |

### E. Timing and audio on the phone
| # | Step | What should be seen |
|---|---|---|
| 30 | Phone A on mobile data with 300 ms or more latency: 20 attacks in a hard band, release just before the ring meets. | Honest players keep counters; 50 aimed perfects keep their share. |
| 31 | Phone A: Perfect Auto Punch, Speed 1, Strength 1, 5 minutes on the bag. | Power per second within 1% of 4.82. |
| 32 | Phone A: hold a counter in a real fight. | The wind-up reads; the counter feels like your move. |
| 33 | Phone A and B: listen at the lobby, the lane and at a heavy hit. | Music audible and not on top of effects; hit weights clearly differ; wind soft; haptics on the phone at weight 3-4. |
| 34 | Phone A: music re-entry. Leave the hub for the lane and return. | The track resumes, not restarts; no seam at the crossfade. |
| 35 | Phone A: lights. | Lanterns are off on touch; if you want them on, flip `Config.Ambient.LIGHTS_ON_TOUCH` and re-measure frame time. |

### F. Real UTC and the dashboard
| # | Step | What should be seen |
|---|---|---|
| 36 | Claim the daily at 23:58 UTC and stay online. | At 00:00 the card is claimable within 30 s without rejoining; a second server gives no second claim that day. |
| 37 | Claim day 5 (2x income 15 min), leave 5 minutes, away 5, rejoin. | About 5 minutes left; offline summary at 1x; pads 2x again after the join. |
| 38 | Creator Hub, Analytics, View Events, after a session by a fresh account. | Onboarding steps 1-19, a Shop open then prompt then purchase, an upgrade, a fight, `pad_collect` about once a minute, a SessionEnd after leaving. Funnels take about 24 h. Do not rename events after publishing. |
| 38b | **Analytics, after publishing and before the ads** (REL-AN, `verification/release-analytics.md` section 4). Device B (a fresh account): play 10 minutes: the tutorial to the CLAIM, open the Shop and tap a cash pack (cancel the prompt), enter zone 2 if you can, leave. Then Creator Hub > Creations > Huss for Bosses > Analytics. Check the next day (the docs: up to 24 h); if the analytics page shows a "View Events" button, it may show them sooner. | **Funnels** page: the onboarding tab shows 1 player at Joined and drop-off through the steps you did (step names as in the table); tabs Trip, Shop, Upgrade, Rewards, Group, Invite, Rebirth. **Explore** (custom events): SessionStart (visit first), FightEnd, BossCaptured, ShopPrompt (item product_cash_small, source), FirstTime (what = EnteredZone2 if you went), SessionEnd. **Economy**: Cash sources tutorial_reward, pad_collect; sinks upg_* if you bought one. Nothing named that is not in `Config/Analytics.lua`. ServerIssue should be rare: a few remoteRate rows are normal; any saveFailed or tempProfile is a bug to report. |
| 39 | Day 7 on a real account later. | Champ Roo granted once; a placed Champ Roo earns like an Epic of your best placed zone. |

### G. Badges
No Roblox badges are built in the game (only HUD alert badges). Nothing to check here unless you ask for badges (audit
suggestion S5). If you add them, check that they award once on the published game only.

### H. M6 security review: published-game items
SLOT. `team/audits/m6-security.md` did not exist when this list was written (the M6 security review of the new server paths has
not run). When it lands, add its "published game only" items here, under the next numbers, and put them in this order: purchases,
invites, saving, then the rest.

## After the sitting
- Write the results beside each row (PASS, FAIL, note) and send the file back; `/retro` turns them into vault lessons.
- Anything that fails goes on `team/manager-todo.md` with its row number.

## Sources
`verification/m2-18-robux.md`, `audits/m2-02-contract-review.md`, `verification/m2-09-data.md`, `audits/m3-06-exploit-review.md`,
`verification/m4-f10-events-server.md`, `audits/m5-exploit-review.md`, `verification/m5-an1-analytics.md`,
`verification/m5-r1-rewards-server.md`, `verification/m5-gate-run.md`, `verification/m6-playtest-bugs.md`,
`verification/m6-perf-h.md`, `verification/m6-perf-f.md`, `verification/m6-au1-audio.md`, `verification/m6-g1-gate.md`,
`audits/m6-audit.md` section 10, `review-m5.md` section 6.
