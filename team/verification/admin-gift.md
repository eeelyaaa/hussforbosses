# Verification: ADMIN-GIFT, the creator's pet gifts (with the offline path)
Date: 2026-12-02   Agent: scripter-gift (opus)   Resources used: studio (lock held, released). No computer use (subagent).

The manager's words (2026-12-02): "can you make a way for me the creator of the game, eeelya ... to give people pets? maybe a small simple
UI or something. give it to them for free basically", and later "can you use studio commands to give this guy Shnec1der the rocket duck
and zen panda pets 3201111213". Decisions: `decisions.md`, "Creator pet gifts", TEAM CALLs ADMIN-GIFT-1..3.

## What was built (game repo `projects/huss-for-bosses`)
- `src/ReplicatedStorage/Shared/Config/Admin.lua` (new): `CREATORS = { 28683760 }` (the one list), rates, the gift flag prefix, the
  pending store name and delay.
- `src/ServerScriptService/Systems/AdminGift.lua` (new): the creator check on every call, the Profile.Gift handler (list / give /
  remove / peek / pend / unpend), access and state sends to creators only, the receiver's toast message, pending gifts applied at load.
- `src/ServerScriptService/Systems/Passes.lua`: `Passes.owns` = gifted OR bought (`Passes.gifted`, `Passes.ownsBought`,
  `Passes.petOfPass`, `Passes.notifyGift`); listeners get a 5th argument `why` ("gift").
- `src/ServerScriptService/Systems/Shop.lua`: no "GOT IT" purchase card for `why == "gift"` (one early return).
- `src/ServerScriptService/Systems/Pets.lua`: `Pets.gifted` (a gift joins the followers by the purchase rule; counted in
  `Pets.stats.gifted`, never in `bought`).
- `src/ReplicatedStorage/Shared/Net.lua`: `Profile.Gift` (c2s), `Profile.GiftAccess`, `Profile.GiftState`, `Profile.Gifted` (s2c), one
  appended block; no new family.
- `src/ReplicatedStorage/Shared/TestHooks.lua`: hook `AdminAs`. `Config/Analytics.lua`: ISSUE_KINDS + `adminRefused`.
- `src/ReplicatedStorage/Skins/brickbrawl/Names.lua`, `stub/Names.lua`: `ui.adminGift` words.
- `src/StarterPlayer/StarterPlayerScripts/Ui/AdminGift.lua` (new, AUTO_START): the GIFT button, the panel, every player's gift toast.
- `studio/GiftPending.lua` (new): a pending gift from Studio (the only Studio path to the Live pending store).
- Checks: `studio/checks/AdminGift.lua`, `studio/checks/ScreensAdminGift.lua` (new). Docs: `docs/controls.md`, `team/test-hooks.md`.

## How the creator check works
`AdminGift.isCreator(player)` on the server: a `Player` parented to `Players` whose `UserId` is in `Config.Admin.CREATORS`. It runs at the
top of every `Profile.Gift` call and inside every send of `GiftAccess` / `GiftState`. The client sends no "who I am"; the GIFT button
exists only after the server sends `GiftAccess { on = true }`, which only creators get. Studio only: `AdminAs = creator | other`
replaces the answer; it is behind `RunService:IsStudio()` (a seam the check turns off) and `TestHooks.get` (nil on Live).
Note: UserId 28683760 is the account `@ixClassic` with display name `eeelya`; the toast uses the display name ("eeelya gave you ...").

## Checked
| Check | How | Result |
|---|---|---|
| `checks/AdminGift.lua` (edit mode, stand-ins -9801..-9806 on store `AdminGiftCheck`, pending in a memory store + one Studio-store round trip) | `require(game.ServerStorage.DevSync:Clone()).run("checks/AdminGift.lua")` | **41 PASS, 0 FAIL** (first run 39/2: the check's own pacing and a nil-insert in its counter; fixed in the check, code unchanged; then 41/0 three times) |
| `checks/ScreensAdminGift.lua` (edit mode, 6 viewports, remote stubbed, stand-in top bars) | `...run("checks/ScreensAdminGift.lua")` | **103 PASS, 0 FAIL** (first runs 76/5: the check read the HUD without the bar's offset; fixed in the check) |
| Play smoke (real player 28683760 on a temp profile, `HFB_SaveOff` + `HFB_AgentGuard` armed and read back) | `run_script_in_play_mode`, script in the session (P0-P11) | **11 PASS, 1 FAIL**: P8 (rebirth) refused 'save' on a temp profile (Rebirth refuses unsaved profiles), rerun on the stand-in store: PASS |
| Play smoke 2 (stand-in store `HFB_Studio_GateStandIn` via `TmpChecks.StandIn`) | P8 rebirth, P12/P13 pending | **3 PASS, 0 FAIL** |
| Play smoke 3 (display name) | P14 | **PASS**: `from = 'eeelya'` |
| `studio/GiftPending.lua` | no attributes; Studio store write / cancel / read for 3201111213; a bad pet id with Live | refuses (nothing written); `UserId 3201111213 is @Shnec1der`, wrote and read back pet_zoom + pet_focus from "eeelya", cancel left nothing, the Studio key removed; `pet_nope` refused before any store call. **The Live store was never written** |
| Regression: `FlagsOffM7` + LiveSafetyProbe (26 Live-off flags forced off) | play | **21/0** |
| Regression: `Pets` a / b / c / e | GateRun (play, stand-in store) | 24/0, 28/0, 17/0, 13/0 (Pets/d not run: 35 s, Roblox's real pass answers; no code it reads changed besides owns) |
| Regression: `Robux` a / b (the shop, receipts, pass hints, Shop.Grant) | GateRun (play) | 53/0, 10/0 |
| Regression: `SaveV7` | edit mode | **23/0** (17/6 when run with `HFB_SaveOff` still set from the play arming: stand-ins go temp; with it cleared 23/0) |
| `ContractM7` (FAMILY_COUNT stays 19) | edit mode | 28/0 |
| Repo scans | python | check_guard 0, check_skin 0 hits, check_analytics 0 problems, check_features 0 problems |

Rows of `checks/AdminGift.lua`: A1 remotes and no new family; A2 the creator list is `{ 28683760 }` in Config.Admin; A3 isCreator; N1 a
non-creator's 11 calls (every action and junk) each 'denied' and counted; N2 nothing written (profile, pending store); N3 no GiftAccess
or GiftState to them; N4 the creator gets access; H1 the hook in Studio; **H2 with the Studio gate off the hook does nothing** (a
non-creator with AdminAs = creator is denied; AdminAs = other does not stop the listed one); H3 junk hook value = unset; B1 11 malformed
creator calls 'bad'; B2 target not in the server 'target'; B3 refusals answered; G1 give: `flags.GiftPet_pet_cash = true`; G2 owned in
Passes.owns, Pets.owned, Boosts.ownsPet, Passes.ownedKeys (the shop), panel 'gift'; G3 Boosts' pets provider x2 income; **G4 no
Passes.onPurchased (no purchase analytics, no revenue), one onChanged with why 'gift'**; G5 give again 'owned'; G6 the record validates;
**G7 reload (leave, final write, join) keeps it; G8 rebirth keeps it**; G9 logged; **R1 remove restores (not owned anywhere)**; R2
remove again 'notGifted'; **R3 a bought pet: remove 'notGifted', stays owned; give 'owned'**; R4 given then bought ('both'): remove
takes back only the gift; **L1 10 instant give/remove: 3 applied (ACTION_RATE), 7 'rate'; L2 Net front door 8 of 20 (burst 2 x 4)**;
P1 a non-creator cannot write a pending gift; P2/P3 pend, unpend, peek; **P5 pending applied at load (two pets), unknown id dropped;
P6 entry cleared after the save; P7 rejoin applies nothing twice; P8 an entry whose clear failed is skipped and cleared**; P9 a failed
read / a temp profile wait; P10 the next join applies; P11 the Studio DataStore path; P12 bounded entry; C1 cleanup.

Play smoke rows: P0 armed, temp profile; P1 remotes exist; P2 join access only to the listed creator; P3 as non-creator: denied, no panel
data; P4 access back on; **P5 give self Penny Pig: GiftState ok, Gifted toast; P6 Pets.State owned has pet_cash, Shop.State passes has
pass_2x_cash, no Shop.Grant card; P7 income 1 -> 2 live**; P8 real Rebirth.request keeps it (stand-in store); P9 remove; P10 'pend' for a
UserId in the server gives at once; P11 a temp profile never reads pending gifts; P12/P13 pending on a live saving profile: applied
once, cleared, idempotent; P14 toast `from = 'eeelya'`.

End state of the place: Workspace attributes `HussForBosses` only; StarterGui empty; no `TmpChecks`, `TmpChecksData`, probes,
`ReplicatedStorage.FeatureFlags` or `Remotes` in edit mode; the Studio pending key for 3201111213 removed; nothing saved.

## The manager's gift for Shnec1der (UserId 3201111213): NOT run against the Live store
Pet ids: Rocket Duck = `pet_zoom`, Zen Panda = `pet_focus`. In Studio, edit mode, after a DevSync of this build, holding the studio lock:
```lua
workspace:SetAttribute("HFB_GiftUser", 3201111213); workspace:SetAttribute("HFB_GiftPets", "pet_zoom,pet_focus")
workspace:SetAttribute("HFB_GiftStore", "Live"); workspace:SetAttribute("HFB_GiftMode", "write")
require(game.ServerStorage.DevSync:Clone()).run("GiftPending.lua")
```
Expect: `UserId 3201111213 is @Shnec1der`, `store HFB_Live_PendingGifts`, `wrote pet_zoom,pet_focus (from "eeelya")`, the read back, and
`GiftPending PASS`. It is applied when Shnec1der next joins a server running the ADMIN-GIFT build, so it needs the next publish
(the published game reads pass ownership only). Writing it before the publish is safe: the entry waits.

## On-screen checks (main session, computer use; all UNVERIFIED until looked at)
Play in Studio as the manager's account (28683760 is the creator, so no hook is needed). For the non-creator look set
`HFB_AdminAs = "other"` in edit mode before Play and clear it after.
1. Phone (device emulator, iPhone-size landscape) and desktop: the white GIFT button sits in Roblox's top bar right of Roblox's own
   buttons; it overlaps nothing (counters, columns, event banner, chat button). Note the real top bar's height on the phone.
2. Press GIFT (or T): the GIVE PETS panel opens over the dim, your row "eeelya @ixClassic" with 7 pet cells (picture, name, green GIVE);
   names readable, nothing cut; the list scrolls if long; the "NOT IN THIS SERVER: USER ID" box and FIND at the bottom.
3. GIVE Penny Pig to yourself: the button turns to REMOVE, a green toast "eeelya gave you Penny Pig!" and "Gave Penny Pig to eeelya.",
   the Pets screen shows Penny Pig owned at once, no "GOT IT" shop card. REMOVE: the pet leaves the Pets screen.
4. Type 3201111213 in the box, FIND: "Waiting for Shnec1der (3201111213):" with 7 SAVE GIFT buttons (in Studio this is the Studio store;
   take back what you save with WAITING).
5. Gamepad (Controller Emulator): R1 opens the panel with a button selected; D-pad moves between GIVE buttons and to the box; A presses;
   B closes. Keyboard T toggles it.
6. With `HFB_AdminAs = "other"`: no GIFT button, T and R1 do nothing.

## Not checked / needs the manager
- Everything on screen above (no computer use in a subagent): UNVERIFIED.
- The real top bar height on a phone and on console (the check used stand-in bars of 36 and 58 px).
- A second real player receiving a gift (Studio "Server & Clients" with 2 players): the toast and Pets update on the OTHER client.
- The pending gift on Live (needs the publish, then Shnec1der joining): UNVERIFIED, published-only.
- ServerIssue `adminRefused` reaching Creator Hub analytics: published-only.
- The panel's typing on a console's on-screen keyboard: UNVERIFIED.
