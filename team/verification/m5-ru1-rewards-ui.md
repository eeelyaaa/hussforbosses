# M5-RU-1 + M5-ZC-1: the Rewards screen and the zone entry card (gui-designer, 2026-11-29)
Nothing was run in Studio (wave 2 rule: no lock, no sync); code re-read for syntax. Everything below is UNVERIFIED until G2 runs the checks.
(Also the evidence for ZC-1: `m5-zc1-zone-card.md` points here.)

## What changed
| File | Change |
|---|---|
| `Ui/Rewards.lua` | the screen: 7-day strip (today raised 10 px, green, one `Kit.attention` hop claim at priority 80; claimed tiles dim with `done`; day 7 large on the Epic colour with the boss portrait), CLAIM 160x52 then the "Next reward in" well (refreshed once a minute), the claim moment on the tile (chest shake, chest open + burst, reward rises + counts, six icons fly to the cash plate, CLAIMED stamp; a tap skips; reduced = ends at once; day 7 then the rarity reveal card), group card (JOIN / CLAIM / TRY AGAIN, CLAIMED), invite card (count line, INVITE, neutral after-prompt line, unavailable line). Server state only (Quote, State, Result); sends Claim once, GroupClaim after a Joined/AlreadyMember result or CLAIM as a member, analytics reports; never grants. Auto-opens on `State.autoOpen` (not in a fight or over a celebration) |
| `Ui/ZoneCard.lua` | `Zones.Entered` -> first-time card (4 s) / repeat banner (2 s) in `Hud.eventSlot()`; six odds chips ("RARE 12%"), visitors line, RARE RUSH / TITAN tags, "You" ink tag in the difficulty colour; way-in only (the server sends inward crossings only; the client also ignores the same zone inside `ENTERED_DEBOUNCE_S`, never shows over the fight plate, waits for a big event plate); `HFB_ZoneCardShow` hook; seams `_clock`, `_reduced`, `reset`, `snapshot` |
| `Ui/EventBanner.lua` | queue waits while `ZoneCard.busy()`; the small banner hides while a zone card shows |
| `Ui/Hud.lua` | `rewards` slot (`Hud.SLOTS`, icon `rewards`, white) built in `Hud.build` at order 4.5 |
| `Ui/Alerts.lua`, `Config/Alerts.lua` | `rewards` rule (`rewardsReady`: daily claimable, or group unclaimed / invite gift waiting until the screen is first opened), no badge in the tutorial (`QUIET_IN_TUTORIAL`), listens to `Rewards.State` and `Tutorial.State` |
| `Ui/Pets.lua` | `Pets.unfollowAll()` + an UNFOLLOW ALL button in the strip while anything follows (P1); pet portraits already draw (the seven `pet_<id>` icons are uploaded) |
| `studio/checks/ScreensRewards.lua`, `ScreensZoneCard.lua` | new checks (rows R1-R10, Z1-Z9) |
Not touched by design: `Ui/Counters.lua`, `Ui/Kit.lua`.

## G2 runs (edit mode, after one sync, and after the Names patch below)
| Run | Expect |
|---|---|
| `checks/ScreensRewards.lua` | `PASS`, 0 failed, at four viewports (about 75 rows each) |
| `checks/ScreensZoneCard.lua` | `PASS`, 0 failed |
| `checks/ScreensEvent.lua`, `ScreensPets.lua`, `Alerts.lua`, `TextFit.lua`, `HudViews.lua` | unchanged counts; HudViews: one more slot tile (Rewards) next to the still-present BAG tile |
| `checks/UiFun.lua` row A19 / A20 | A19: first 4.0 s, repeat 2.0 s from `Config.Zones` (the snapshot's `holdS`); A20: exactly one tile claim (`Kit.attention` hop) |
Show hooks for the phone emulator: `HFB_ZoneCardShow` = `3` (first), `3:repeat`, `2:rush`, `4:rush:titan` (set it to a different value each time; read once and cleared). The Rewards screen: press the REWARDS tile; with the server's R-1 in the place the claim, group card (`HFB_GroupMember`) and day (`HFB_DailyDay`) are the server's hooks.

## Names patch wanted at G2 (both `Skins/brickbrawl/Names.lua` and `Skins/stub/Names.lua`; stub = key names)
In `ui.rewards`: `boostTile = "2x {n}m"`, `claimDay = "CLAIM DAY {n}"`, `groupHead = "JOIN THE GROUP"`, `inviteHead = "INVITE FRIENDS"`, `thanks = "THANKS!"`, `newBoss = "NEW!"`, `timeHM = "{h}h {m}m"`, `timeM = "{m}m"`. In `ui.pets` section (the one `Ui/Pets` reads as `S`): `unfollowAll = "UNFOLLOW ALL"`. Until applied the code falls back to existing keys (`boostPower`, `claim`, `groupTitle`, `inviteTitle`, `claimed`, digits only for the time), which is long and will fail TextFit on the 76 px tiles; UNFOLLOW ALL stays hidden.

## Deviations (TEAM CALLs in decisions.md)
- Zone card taller than the spec's 156 (about 200 with six chips plus the visitors line); the well flows its three items into rows by measured width so nothing is cut at the text floor.
- Group and invite cards 112 tall (spec 92): the message/count well and a 112x44 button need their own row under the stickers. The emblem is the `group` icon, not `GetGroupInfoAsync(...).EmblemUrl`.
- Day 7 portrait: `portraitZ<z>T4` if uploaded, else the zone's own `portraitZ<z>T<z>`, else `bossBeaten` (only six portraits exist).
- No CLAIMED tag on a claimed tile at rest (76 px is too narrow for the word): the dimmed tile and the done tick say it; the stamp shows during the claim moment.
- Not built: the boost chip with minutes left (`Ui/Counters` is not mine to edit this wave without colliding with the fight overlay's rows; contract `Boosts.State` is ready). Needs a decision on where it sits.

## Patches wanted in others' files
- `Ui/BagPanel.lua` (UF-2): remove its `Hud.tile("bag", ...)` once the Rewards tile is accepted (D 10: the BAG tile goes).
- `Main.client.lua`: nothing (both modules already registered by C-1).
- `Controllers/Audio.kitSound`: branches for kinds `zone_card`, `chest_shake`, `chest_open`, `stamp` (sound map keys).
- `Shared/TestHooks.lua`: `ZoneCardShow` already listed.

## UNVERIFIED
Everything (no Studio). Risks to read first: `Kit.attention` hop base position (it reads the tile's Position when the claim starts; a stagger or open tween running then would capture a shifted base); `Kit.Chip` auto-size overrides in the odds chips; the zone card's text at 640x300 where the floor grows 14 px text; `Rewards._svc` real calls (`PromptJoinAsync` result enum string, `ExperienceInviteOptions`) and the group/invite flow only run in a published game (two-device list); `Counters.parts().cashPlate` as the fly target.
