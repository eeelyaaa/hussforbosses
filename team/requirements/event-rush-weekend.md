# EVT-RUSH-1: the Rush Weekend Event card (cover image, shot brief, card text)

Written 2026-12-02 by the art-director (`artdir-rushcover`). For: the main session (captures with computer use, opens the
FigCraft file for the manager, creates the Event after approval).

The manager's words (`decisions.md`, "Rush Weekend Event card", 2026-12-02): "you have my yes, please create an icon, first
show it to me in figcraft, and after my approval create an event."
The agreed idea: a real capture of the game, a zone during a Rare Rush with several high-tier bosses in view, "RUSH WEEKEND" on it.
Standing rules: only real models from the game; a real capture first, Higgsfield may improve it; through FigCraft before Roblox;
not the flat dark-card look; nothing from Zone 7 (unreleased).

What Rush Weekend is (code, read today): Saturday 00:00 to Monday 06:00 UTC (`Config.Events.RUSH_WEEKEND`, 54 h). A Rare Rush
starts every 10 min +/- 2 instead of every 20 +/- 5. A Rare Rush (`Config.Events.RUSH`): one random zone that a present player has
beaten goes hot for 3 minutes; its Legendary and Mythic rolls x3, its higher-zone visitors x5, two extra roamers (4 instead of 2).
Behind the flag `CALENDAR` (`Config.Features`: Live = true "with the manager's next publish"), so **the card is only true if the
manager publishes before Sat 2026-12-05 00:00 UTC**.

Sources: `vault/roblox-docs/experience-events.md` and `experience-events-and-update-announcements.md` (both 2026-11-30, in date:
no image size documented, the image is treated as a 16:9 thumbnail, 1920 x 1080 under 3 MB, essentials in the middle 60%),
`requirements/release-art.md` (title treatment, section 4), `assets-src/page/captures/README.md` (capture method),
`studio/BuildPhotoMode.lua` + `studio/photo/` (the photo helper), `test-hooks.md`.

---

## 1. The FigCraft file (built, placeholder background)

- File: `assets-src/page/event-rush-weekend.figcraft`, built by `assets-src/page/build/build_event_rush.py` (FigCraft CLI; the MCP
  was down). One page: frames `event-rush-weekend-a`, `-b`, `-c` (1920 x 1080 each) and `tile-check`.
- Exports: `assets-src/page/export/event-rush-weekend-{a,b,c}-1920x1080.png` (2.4 to 2.6 MB, under 3 MB),
  `event-rush-weekend-{a,b,c}-tile-320x180.png`, and `_event-rush-weekend-tile-check.png` (all three plus the giant teaser at
  320 x 180 on a light and a dark ground).
- **Placeholder background:** `assets-src/page/generated/thumb2_fight.png` (the released fight thumbnail: the zone 3 beach, the
  Bit Shark Titan, the default boy). It is the right look and the right family, but the wrong content: one boss, a Titan of the
  Rare tier, not a Rush. It is a layout stand-in only and must not ship.
- **Swapping the background is one step:**
  `python assets-src/page/build/build_event_rush.py --bg <path to the final capture or improved render>`
  Run it twice (the second time as `PASS=2 python ...`) to refresh the tile check too. It rebuilds the file and every export; the
  picture is placed cover-fit (fills 1920 x 1080, centred). `--oy -60` moves the picture up 60 px, `--zoom 1.1` crops in.
  The picture is the layer `Picture/BACKGROUND` at the bottom of each option frame. Edits made by hand in the app are lost on a
  rebuild: change the script.

### The options (one title treatment each, the same picture)
All type is the style guide's one family, Montserrat Black, caps, white with an ink `#101820` outline and a hard ink shadow
straight down, as the thumbnails' captions, the ads' wordmark and the giant teaser's "???". Everything is inside the middle 60%
(x 384..1536, y 216..864; hidden guide layer `guide/middle-60pct`). No gradient, glow, soft shadow, dark card or tint.

| Option | Treatment | At the 320 x 180 tile |
|---|---|---|
| **A, Plate** | "RUSH WEEKEND" on a plate-blue `#1F6FD6` stud bar with its lip and ink outline (the ads' FOR BOSSES bar), line "RARE RUSHES ALL WEEKEND" under it | title reads; the line is small but reads |
| **B, Stacked** (recommended) | "RUSH" (236 px) over "WEEKEND" (152 px), no plate, no line | the biggest and clearest; reads like the giant teaser's "???" beside it |
| **C, Tier chips** | "RUSH WEEKEND" (126 px) and a row "MORE [LEGENDARY] [MYTHIC]", the two words on the game's own tier chips (Legendary `#FF9F1A`, Mythic `#FF3D7F`, each word written, as style guide 3 "Rarity tiers") | title reads; the chips read as orange and pink chips, the words just about |

**Recommendation: B.** The card's own title, subtitle and description fields (section 4) already say what a Rush Weekend is; the
picture's job on a small tile is the name and the bosses. B is the largest type of the three and sits with the giant teaser as one
family. C is the pick if the manager wants the picture itself to say what you get. The manager decides.

Self-check on the placeholder exports (looked at full size and at 320 x 180): title readable at tile size on both grounds; nothing
cropped; no HUD, cursor or Roblox buttons; type matches the giant cover. In all three the title covers the placeholder shark's
head: the real capture is framed with the bosses in the lower 55% (section 2), so this goes away.

---

## 2. Shot brief (one Studio turn, main session, `computer` then `studio` locks)

**Subject:** a Rare Rush in **Zone 5, Lava Bricks**, four high-tier bosses in view at once, seen from just inside the zone, the
volcano and the lava-lit walls behind, sky in the top 40% for the title. Why zone 5: the page's art is all zone 3 and the plot so
far; Lava Bricks is the most distinct zone, bright by the style guide ("No zone is dark"), and its Legendary and Mythic are big and
striking. Zone 6 visitors are honest: in a zone 5 Rush, zone 6's share is x5.

**Bosses (real ids, `Skins/brickbrawl/Names.lua`), what a zone 5 Rush really brings:**
| Roamer | Creature | Tier |
|---|---|---|
| `z5_roam1` | `z5_t6` Magma Hydra | Mythic |
| `z5_roam2` | `z5_t5` Ember Drake | Legendary |
| `z5_roam3` | `z6_t5` Void Mantis (visitor from zone 6) | Legendary |
| `z5_roam4` | `z5_t5` Ember Drake, or `z5_t4` Molten Gorilla (Epic) if two Drakes look like a copy | Legendary / Epic |
Never any `z7_*` creature, the Zone 7 gate, the dino room or the cracked wall.

**Not in frame:** every ScreenGui (HUD, tutorial banner, event banner and chip, toasts), CoreGui and Roblox's top-left buttons
(crop the top 78 native px), the mouse cursor (move it off the viewport before the grab), ProximityPrompts, the review line, Zone 7
anything, the `z5` Lava Burst Row erupting across the title area (fine low in frame).
**Boss name and LV plates** are world labels and stay (they are the real game; they also say the tier).
**Lighting:** as the game has it (zone 5's own shift, ClockTime as built, no edits). Studio Quality Level 21, `HFB_FxQuality = 3`,
desktop (no device emulator).

### Steps
Edit mode, holding `computer` then `studio`:
1. Sync (`require(game.ServerStorage.DevSync:Clone())()`), then `...run("BuildPhotoMode.lua")`. Workspace attributes:
   `HFB_SaveOff = true`, `HFB_TutorialStep = 14`, `HFB_FxQuality = 3`, `HFB_FightAttack = false`, `HFB_RoamLife = 3600` (the forced
   bosses do not re-roll for an hour), `HFB_EventTimes = "rushLife=3600"` (the Rush does not end mid-shot), `HFB_Photo = "icon"`
   (only to dress the default boy and hide the HUD; the icon shot's zone 1 set-up is harmless).
2. Play. When the server prints `Photo: the boy applied`, server command bar: `workspace:SetAttribute("HFB_Photo", nil)`.
   Then, one at a time, waiting for each to clear: `HFB_SetZonesBeaten = "1,2,3,4,5"`, `HFB_SetPower = 100000000`,
   `HFB_EventStart = "rush,zone=5"` (prints the Rush; the zone card and banner fire, they are hidden next),
   `HFB_ForceRoam = "z5_roam1=z5_t6"`, then `"z5_roam2=z5_t5"`, `"z5_roam3=z6_t5"`, `"z5_roam4=z5_t5"` (or `z5_t4`).
3. Client command bar: HUD off (release-art.md 0.6:
   `for _,g in ipairs(game.Players.LocalPlayer.PlayerGui:GetChildren()) do if g:IsA("ScreenGui") then g.Enabled=false end end game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All,false) game:GetService("ProximityPromptService").Enabled=false`),
   then the camera helper `_G.HFB_shot` from release-art.md 0.7, with FieldOfView 60.
4. Walk the boy into zone 5 (gate Z 1036, the Lava Burst Row is the throat Z 1036..1066) and stand on the lane at about
   `(206, ground, 1080)` facing down the lane (+Z), running pose or mid-jab (`P` is not bound without a shot; a run toward the bosses
   is enough).
5. **Main framing (F1), from behind and above the boy, looking down the room:**
   `_G.HFB_shot(function() return Vector3.new(206, 16, 1062) end, function() return Vector3.new(206, 4, 1150) end)`
   The boy small in the lower right third, back to camera; the four bosses spread across the lower 55%, the Hydra largest near the
   centre; volcano and sky in the top 40% (the title goes there). Grab a burst of 10 to 20 frames over 30 s (the bosses roam;
   keep the frame where all four are in view, none cut by the edge, none hidden behind another, none behind the boy).
   Native-pixel grab (`Graphics.CopyFromScreen`), crop the top 78 px. Save to `assets-src/page/captures/rush-z5-f1-<n>.png`.
6. **Alternative F2, low and wide from the side wall:** `eye (176, 6, 1100)`, `at (220, 10, 1160)`, FOV 70. Bosses tower over the
   lens, the lava channel and basalt columns behind. Title still in the sky band: keep the horizon below 45% of the height.
7. **Alternative F3, the boy in the fight:** start a fight with the Hydra (walk to it, punch; `HFB_FightAttack = false`,
   `HFB_AutoRelease = "perfect"`), camera behind the boy's left shoulder as release-art S3
   (`hrp.CFrame:PointToWorldSpace(Vector3.new(-6,2,7))` looking at the Hydra +2 up), the other three bosses roaming behind it.
   Fight overlay stays hidden (HUD off). Burst on a Perfect (yellow star).
8. Stop Play. Clear every `HFB_*` attribute set in step 1, and `...run("RemovePhotoMode.lua")` if nothing else needs the helper.
   Release `studio`, then `computer`.
9. Pick the best frame of F1 (or F2/F3 if clearly better), then run step 1 of section 1 (`--bg`), look at the three options and the
   tile check, open `event-rush-weekend.figcraft` in the FigCraft app for the manager, send the three PNG paths.

**Pixels.** The usual clean Studio area is 995 x 560 (captures/README.md): too small for 1920 x 1080 (1.93x; the FigCraft upscale
limit is 1.25x). Either get a bigger viewport (ask the manager to move the Claude window off Studio and maximise the viewport for
one grab: then 1920 wide is possible), or use the Higgsfield step (section 3), or ship the 995 x 560 grab upscaled and say so.

---

## 3. Higgsfield (not spent: balance about 1.99)

Only if the final capture is the small 995 x 560 grab, or looks flat. The main session decides; run `estimate_image_cost` first.

| Choice | Model, settings | Cost | Balance after |
|---|---|---|---|
| Recommended | `gpt_image_2_6`, image-to-image, one reference (the capture), 16:9, **2k**, quality medium | **1.75** (measured 2026-11-30 for the three thumbnails) | about 0.24 |
| Cheaper | Seedream 5.0 Lite edit (connector), same prompt, 16:9 | **1.00** (measured 2026-11-30) | about 0.99 |
The gpt route matches how the thumbnails and icon were made (one family). There is no credit for a retry on either: if the
result drifts (a creature changed, a cube count off, letters added), ship the capture instead.

Prompt (release-art.md section 3 template, shot line filled):
> Improve this Roblox game screenshot for a game page. It is the real game: keep it the same picture.
> KEEP EXACTLY: the camera angle and framing; every character, creature and object, with its shape, cube proportions, colours and
> position; the player's avatar, clothes and red boxing gloves; the square stud texture on every block and the plain un-studded
> cubes of the creatures; the sky. The four voxel bosses in the lava zone (the orange-red multi-headed hydra, the ember dragon, the
> purple space mantis, the second dragon) with their name plates, the volcano, the lava channel, the basalt walls.
> IMPROVE ONLY: lighting (warm early-afternoon sun, soft bluish shadows, a little rim light on the characters, the lava's own
> orange glow on nearby blocks), depth (a slight haze and soft blur on far things), crisp clean edges, slightly richer colour
> within the same hues.
> DO NOT: add or remove any character, creature, object, effect or building; change any face or expression; add text, letters,
> numbers, logos, watermarks, UI or frames; make surfaces glossy or plastic; add glows, lens flares, bokeh or gradients; change the
> style to 3D render, painting or cartoon drawing.
(Edit the creature line to what is really in the picked frame.) The name plates are real text in the game: if the model garbles
them, keep the capture's plates by masking them back in FigCraft, or ship the capture.

---

## 4. The Event card text (Creator Hub > the experience > Engagement > Events & Updates > Create Event)

Style of `release-page-text.md` section 5: the game's own words, nothing sold, no "free" in the title, no Robux, the real dates.

| Field | Text |
|---|---|
| Thumbnail | the approved option's export, `event-rush-weekend-<x>-1920x1080.png` (check the upload field's own size hint, `UNVERIFIED`) |
| Category | the closest to a time-limited in-game event in the form's list (the list is not documented, `UNVERIFIED`); not "Update" |
| Title | `RUSH WEEKEND` |
| Subtitle | `Rare Rushes all weekend.` (the game's own banner line, `Names.rushWeekendStart`) |
| Description | `All weekend a Rare Rush starts about every 10 minutes instead of every 20. In a Rare Rush one zone goes hot for 3 minutes: Legendary and Mythic bosses show up 3x as often, and bosses from higher zones wander in. Open to everyone.` |
| Start | Saturday 5 December 2026, 00:00 UTC |
| End | Monday 7 December 2026, 06:00 UTC |
| Place | the game's start place (139279056607944) |
| Visibility | Public |
| Submit for featuring | No (needs 7 days' notice; Saturday is 3 days away) |

The form takes local time: enter the UTC times converted to the browser's time zone and read them back.
**Honesty checks before creating it:** the CALENDAR flag is live in the published game before Sat 00:00 UTC (the manager
publishes); the numbers above match `Config.Events` on the day (RUSH_WEEKEND.EVERY_S 600, RUSH.EVERY_S 1200, LIFE_S 180,
TOP_TIER_MULT 3); the bosses in the picture are ones a Rush really brings (section 2 table). Rush Weekend repeats every week: this
card covers the first one; a new card per weekend (at most 10 live or upcoming at once).
