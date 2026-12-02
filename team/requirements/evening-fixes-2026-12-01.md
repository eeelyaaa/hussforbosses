# Overnight fixes, 2026-12-01 (evening check chat)

The manager's words (22:3x): "fix the 5 bugs, yes run all overnight. in fact - go ahead and as soon as you verify those, and run a full
regression, and fix any issues that come up you save. then go ahead and run /build until m7 end. don't publish, only save to roblox."
"on desktop, put all the buttons keep them on the edges left and right, but move them centered. so they don't get covered by the players
and the roblox build in chat. so just center position of the screens"
"on my wifes playthrough... she left and rejoined the game. her cinder newt became a dragon, and other things were different models and
colors from what she had actually fought and caught... this should be fixed first"
"tell me what the issue with the bosses was when and if you find it."

## Order
| # | Id | What | Owner (model) | Status |
|---|---|---|---|---|
| 0 | REL-MODEL-1 | Bosses show a different model/colour after a rejoin (Cinder Newt -> dragon) | scripter (opus) | running |
| 1 | BUG-PERM-1 | Since V841 (22:04): 95 sound permission errors, 5 meshes, 4 animations, cash piles not loading. Audit (`verification/asset-permissions-audit.md`): 556 of 559 ids group-owned, so ownership is not it. The error rows name ONE asset each: sound 100565015513028 (`Sounds.thud.bag1[1]`, plays per punch: 95), mesh 108300744517076 (CashPile_S: 5; M and B warned once each), animation 107079293119205 (**Jab3 R15**, the punch: 4, likely 4 player loads). All group-owned, other takes load: per-asset or per-client, cause unknown. Task: diagnose in Studio (PreloadAsync status per id, asset state), and make it robust: the punch must still land and count if Jab3 fails, the thud picks a loading take, the cash pile falls back (already does). Re-upload under the group if an asset is blocked | scripter (after REL-MODEL-1: Base controller and Models overlap) | built + checked (scripter-permrate): thud/pool dead-take fix; jab3 and cash pile already safe; grant/re-upload list in `verification/perm-and-rate.md`. On-screen + live count UNVERIFIED |
| 2 | REL-HUD-5 | Desktop: HUD columns stay on the edges, centered vertically (phones unchanged) | gui-designer (sonnet) | running |
| 3 | TUT-ZONE1 | Quit points (Explore, SessionEnd by phase, 28 days, unique users): loop 16, **t5 goToBoss 4**, t1 walkToBag 3, **t11 bossUpgrade 3**, t8 carryHome 2, t2 firstHuss 1. Make the way from the bag to the tutorial boss unmistakable (T5) and check T11 for a blocker. The manager: "if you follow the tutorial when it tells you to open the upgrade screen you often don't immediately have enough cash for the first upgrade... maybe that's an issue". Check the cash a player holds at T11 (boss upgrade $15; T9 pad welcome $25, once per account) and T12 (Upgrades > Strength) against each cost, with the 1.5x walk and the shared bosses; make every step the tutorial points at affordable when it points | game-designer + gui (after REL-HUD-5, same files) | queued |
| 4 | ICON-AC | Auto Collect icon 77865582015880 is on the manager's account: re-upload under the group, swap the id | main session | NO CHANGE NEEDED (2026-12-02): images are not permission-gated like audio; its thumbnail loads and the error report shows no failure for it. Left as is |
| 5 | NET-RATE-1 | ServerIssue `remoteRate` x26 (28 days) on Boss.Upgrade, Fight.Start, Punch.Huss, Rewards.InviteReport, Upgrades.Buy: real players' inputs refused. Check each limit against fast legitimate play | scripter (after REL-MODEL-1) | built + checked (scripter-permrate): limits raised, UPGRADE paced, Fight refusal hold, analytics economy coalesce/retry; PermRate 10/10 edit, 17/17 play. On-screen UNVERIFIED |
| 6 | GATE | The evening gate's unrun play list (RelCarry, Huss, FightBack, E2E*, Tutorial e-j ...) + the full regression on the combined build; fix what fails | scripter (opus/sonnet) | RUN 2026-12-02 (scripter-gate): GATE FAIL, none from tonight's fixes; 6 fixes in; remaining fails are stale rows from REL-FIGHT-1 / REL-BOSS-3 / PACE-2, known UI rows, Curves/m5 band, SkinCheck3/load, PlayStop not run (`verification/release-2026-12-02-overnight-gate.md`) |
| 7 | PACE-3 | **Economy slower** (the manager, leaving: "it's a little fast on earn money. we should probably revisit how much they give you. my wife played for 1.5 hours or something like that, and was making already 1.4B total. we should make it a little slower on everything if possible."). Game-designer (opus) measures the current curve (cash and Power per minute at 15, 30, 60, 90 min of normal play; what makes $1.4B in 1.5 h: boss income x upgrades x pets x passes x boosts x offline x auto collect), proposes a slower curve "on everything" (cash income, Power gains, boss income growth), keeping the first-rebirth-at-1M table and the new upgrade levels consistent, then the scripter builds it. Existing players keep what they own; no save change. Before M7, after the bug fixes, inside the same regression. Write the numbers and the before/after in `requirements/pace-3-slower-economy.md` and decisions.md | game-designer (opus) -> scripter | queued |
| 8 | REL-UPG-3 | Upgrades refused with the shop's "Cash pack prices were refreshed." (Steady Hands, Hearts, Strength Multiplier...), maxed Carry Speed / Paid Vault still show a buy button: the client missed the join Upgrades.State (levels read as 1, server answers 'stale'). Fix: self-heal on refusal, forced resend, and the general "client ready, resend" handshake for every join-time state | scripter (opus) | DONE Function: UpgradesStaleUi 25/0, UpgradesStale 21/0, ScreensUp 3177/0, SpeedChip 195/0, PowerCounter 11/0 (`verification/upgrades-stale-levels.md`); on-screen look UNVERIFIED |
| 9 | LOAD-1 | Join loading screen (the manager: "at least some sort of loading to help when things are full"): shows from ReplicatedFirst, hides on `HFB_ClientReady` (set by REL-UPG-3's handshake) or a timeout | gui-designer (sonnet) | built, NOT run (no Studio turn). Ships only WITH REL-UPG-3's handshake: `Config.Loading.NEEDS_HANDSHAKE = true` makes every join wait the full 25 s otherwise. Its on-screen checks 1-5 are in `verification/loading-screen.md`: run them in the integration gate |
| 0b | REL-MODEL-1 | Second report: after a rejoin all her pads showed gorillas (different ones); a rejoin fixes it. Likely the same missed-join-state race (pads drawn before their data) | scripter-rejoin | told |

### Status 2026-12-02 ~01:00 (orchestrator)
- REL-MODEL-1 DONE in code + checks (verification/rejoin-model-bug.md): the client drew a neighbouring creature of the same zone
  when a boss's own model had not arrived, and never went back for the real one. Saves were always right. On screen: UNVERIFIED.
- REL-HUD-5 DONE in code + checks (verification/hud-desktop-centered.md). On screen: UNVERIFIED.
- PACE-3 DONE as Config numbers (requirements/pace-3-slower-economy.md). FELT LOSS for live players: placed bosses in zones 2-6
  earn 10-40% less. Tell the manager in the morning handoff with the costs-only alternative (half the effect, no felt loss; the
  INCOME rows of Zones.lua back to 1). Built as the manager's words say ("slower on everything"). Check expectations still old.
- LOAD-1 built, not run; ships with REL-UPG-3's handshake only.
- Running: REL-UPG-3 + handshake (scripter-upgstale), BUG-PERM-1 + NET-RATE-1 (scripter-permrate), TUT-ZONE1 (gui-tut5).
- NEXT when those three land: integration gate (scripter, opus): one sync; update check expectations for PACE-3 (spec section 7);
  the first-pad welcome for any first boss (Systems/Base ~398, PACE-3 spec); full regression + the evening gate's unrun play list
  + every new check; fix failures. Then the orchestrator's on-screen batch (HUD sizes, pads after a rejoin, loading screen,
  upgrades buy, tutorial T5 trail), File > Save to Roblox, local commit. Then /build until M7,
  then a second full regression (the manager's ask).
| - | ADS | Moving the Kids & Select budget to Plays: a spend change, the manager's own (not done by the team) | manager | told |
Then: on-screen look, Save to Roblox, local commit, then `/build huss-for-bosses until M7`. Never publish, never push.
The manager, leaving for the night: "go through with everything. after you finish m7 - go ahead and do a regression run too. aside
from your regular checks." So after M7's own gate: a FULL regression run on the combined build, fixes, save, commit.
Later finding (manager): after a second rejoin the wife's bosses were right again: the save is fine; the wrong models were a
client display glitch in one session.
