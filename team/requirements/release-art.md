# Huss for Bosses: release artwork (icon, thumbnails, ads, group, Saturday event)

Written 2026-11-30 by the art-director (plan only: nothing captured, generated, uploaded or published).
For: the orchestrator (the only one with computer use), who captures, generates and lays out; the manager, who approves
and does the Creator Hub steps that are theirs.

The manager's words (2026-11-30): "I'll release the game today/tomorrow. after we get all the thumbnails/artwork and ads
done." For the first update on Saturday 2026-12-05: a Roblox Event card with a mystery teaser image ("???" over a scene,
a title, Notify Me).
Standing rules (manager): icons, thumbnails, ads and group art = **real Studio screenshots of the built game, improved by
Higgsfield**; only real models and skins; no hand-drawn art; not the flat dark-card "AI" look; state each Higgsfield cost
and the balance (now **10.24**); everything through FigCraft before Roblox.

Sources: `team/pack/game-page/game-page.md` (the approved concepts: the manager's words for the page),
`team/pack/style-guide.md` (sections 1, 3, 6 Type, 8 Never), `vault/roblox-docs/game-page-icon-description-genre-maturity-audience.md`
(2026-11-24), `vault/roblox-docs/discovery-thumbnails-referrals-ads.md` (2026-11-11), `vault/roblox-docs/badge-product-group-images.md`,
**new** `vault/roblox-docs/experience-events.md` (2026-11-30: events and ads re-read today), `team/requirements/m6-map-mockups.md`
section 8 (the Higgsfield route that worked), the M6 verification files for camera lines.
Patterns applied: `honest-clear-icon-thumbnail-and-title` (docs), `own-scene-and-approved-image-as-style-references` (own-dev),
`icons-judged-in-place-own-renders-first` (own-dev), `ad-creatives-compare-different-concepts-judge-by-who-stays` (docs, candidate),
`generated-looking-ui-tells-and-what-replaces-them` (multi-source).

---

## 0. Before any capture (preconditions)

1. **The hills.** `verification/m6-hill-step.md` (today) replaces `Hill_Mound` with `Hill_Step` / `Mound_Step` by re-running
   BuildSky and BuildZone1..6. If that re-run lands today, capture **after** it; otherwise every zone shot shows the old blob
   hills the manager just rejected. Ask the producer which state the place is in before shot 1.
2. **The review line** (Z -400) is Studio-only and is removed before publishing (`studio/RemoveReviewLine.lua`). Only the
   fallback icon shot (S1b) uses it: capture S1b, if needed, before the removal. No page art shows the review floor.
3. **Studio render quality at maximum** (Studio Settings > Rendering: Quality Level 21 for edit and play, not Automatic),
   `HFB_FxQuality = 3` on the client for play shots, Graphics on desktop (no device emulator: lights are off on touch,
   M6-PH-1, and page art is judged at full quality). The game's own lighting stays as built (ClockTime 14.5, no edits).
4. **Pixels.** The source must be at least **1920 x 1080 of 16:9** for thumbnails and **1080 x 1080** for the icon crop.
   Computer use's screenshot is downscaled: do not use it as the source. Maximise Studio, close side panels so the viewport
   is as large as the monitor allows, and grab the viewport rectangle at native pixels (PowerShell
   `System.Drawing.Graphics.CopyFromScreen` over the viewport's screen rectangle, saved as PNG). If the monitor can't give
   1920 wide, take the largest 16:9 crop and note its size: Higgsfield at 2k gives the final pixels; a no-generation piece
   is then upscaled in FigCraft (at most 1.25x, otherwise generate).
5. **Profile safety** (as `handoff-m6.md` section 2): before Play set Workspace `HFB_SaveOff = true`; the manager's profile is
   never loaded. Skip the tutorial with `HFB_TutorialStep = 14` (`test-hooks.md`; confirm 14 is "done" there). Clear every
   `HFB_*` attribute you set when finished.
6. **HUD off for every page shot** (client view, command bar):
   `for _,g in ipairs(game.Players.LocalPlayer.PlayerGui:GetChildren()) do if g:IsA("ScreenGui") then g.Enabled=false end end game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All,false)`
   World labels in studs (boss name and LV plates, bag sign) are part of the world and stay on unless the shot says otherwise.
7. **Camera in play mode.** The fight camera and the player camera rewrite `CurrentCamera` every frame. Override from the
   **client** command bar, and release afterwards:
   ```lua
   local RS=game:GetService("RunService") local cam=workspace.CurrentCamera
   local function shot(eyeFn, atFn) RS:UnbindFromRenderStep("HFB_Shot") RS:BindToRenderStep("HFB_Shot", Enum.RenderPriority.Last.Value, function() cam.CFrame=CFrame.lookAt(eyeFn(), atFn()) cam.FieldOfView=50 end) end
   _G.HFB_shot = shot  -- release: RS:UnbindFromRenderStep("HFB_Shot")
   ```
   Finding things at run time (client):
   ```lua
   local lp=game.Players.LocalPlayer local hrp=lp.Character.HumanoidRootPart
   local myPlot for _,p in ipairs(workspace.Plots:GetChildren()) do if p:GetAttribute("OwnerUserId")==lp.UserId then myPlot=p end end
   local function nearestBoss() local best,bd for _,m in ipairs(workspace:GetDescendants()) do if m:IsA("Model") and m.Name:sub(1,5)=="Boss_" and not m:IsDescendantOf(workspace:FindFirstChild("ReviewLine") or game) then local d=(m:GetPivot().Position-hrp.Position).Magnitude if not bd or d<bd then best,bd=m,d end end end return best end
   ```
   (If the fought boss is not named `Boss_*` in a zone, select it in the Explorer in client view and use that model.)
8. **The avatar.** Studio plays as the manager's own avatar, with the game's red gloves. Every shot shows it. **Question
   for the manager** (manager-todo): use their avatar on public art and ads, or a plain test avatar? Default: their avatar,
   since the game shows each player's own; nothing is shot until they say, if they object.
9. **Burst, then pick.** Motion shots (punches, carry) are taken as a burst of 10 to 20 grabs over two or three bursts;
   the orchestrator keeps the frame where the glove touches the target, eyes are open, and nothing clips.

---

## 1. Deliverables

Order = the order to make them in, and the order of the credit plan. Sizes and limits from the digests above.

| # | Piece | Size and limits (docs) | Says in one glance on a phone | Text on it (FigCraft only) | Pack concept it realises |
|---|---|---|---|---|---|
| D1 | **Game icon** | Square, >= 512 x 512 (make 1024, export 512 PNG); shown down to about 150 x 150; moderated; no rule on text | "You punch a block boss." | **HUSS** (pack: decided 2026-11-25) | `game-page/icon-concept.png` |
| D2 | **Thumbnail 1, the punch (first)** | 16:9, 1920 x 1080 PNG, under 3 MB; nothing essential in the bottom 15% (player-count overlay) | "Punch the bag, the bosses you beat stand behind you." | Optional caption **HUSS HUSS HUSS!**, top half | `thumb-1.png` ("train, then go get them"), corrected to the real place: the bag is on the plot |
| D3 | **Thumbnail 2, the fight** (replaces the steal concept, see section 6) | as D2 | "Punch a giant boss in a bright zone." | Optional **HUSS HUSS HUSS!** or none | The icon's idea at 16:9 (`icon-concept.png`); fills the slot `thumb-3.png` can no longer fill |
| D4 | **Thumbnail 3, the base** | as D2 | "Collect bosses, small to huge, and they earn for you." | Optional **36 BOSSES** (true: 36 zone bosses; Bag Brute and Champ Roo are extra) | `thumb-2.png` |
| D5 | Thumbnail 4, carry home (optional, 0 credits unless chosen) | as D2 | "Carry your boss home past the hazard." | None | Pack description "CARRY"; the suggestion of 4 or 5 thumbnails |
| D6 | **Group icon remake** | 512 x 512 PNG, cropped to a **circle** (keep everything in the middle 80%); 512 PNG accepted 2026-11-25; check at 64 to 150 px | "A glove landing on a boss." | None (wordmark only if the manager asks) | `game-page.md` "Group icon remake" |
| D7 | **Ad creatives x3** (Ads Manager sponsored tiles, Home and search) | 16:9 (others resized); no px limit stated: make 1920 x 1080 PNG under 3 MB; up to 10 per campaign | Each a different concept, readable on a small Home/search tile | Wordmark **HUSS FOR BOSSES** on all three; one line each from the pack: **HUSS HUSS HUSS!** / **36 BOSSES** / none | Recuts of D2, D3, D4 (three concepts, not colour variants) |
| D8 | **Saturday event image** ("???" teaser) | **No size in the docs.** Without one the event shows the primary thumbnail. Make 1920 x 1080 PNG under 3 MB, key content in the middle 60%; check the upload field's hint (`UNVERIFIED`) | "Something new is coming Saturday." | **???** only. The title and Notify Me are Roblox's fields and button, not in the image | The manager's words of 2026-11-30 (no pack concept) |

Not made: the cover photo (720 x 228 / 1440 x 456; pack: optional, none planned), a video thumbnail (pack suggestion,
unpicked), thumbnail 5. Order on the page: D2, D3, D4, (D5). **Home personalization:** activate D2, D3, D4 (3 active,
pack suggestion "3 or 4"). D2 is first because it is the first thing a player does, with the bosses they will collect in
the same frame.

---

## 2. Shot list (for the orchestrator)

Desktop viewport, HUD off (section 0.6), FieldOfView 50 for close shots, 70 for wide, game lighting untouched.
"Play" = needs Play mode (client view). Each shot names a **no-generation version**: if it already looks strong, ship it
without spending credits (crop, levels, sharpen in FigCraft).

### S1 icon source: glove on Chomp Frog (Play)
- Profile: `HFB_SaveOff = true`, `HFB_TutorialStep = 14`, `HFB_SetPower = 5000` (an Easy fight), `HFB_FightAttack = false`
  (the frog never hits back, so no flinch spoils the frame), client `HFB_AutoRelease = perfect`.
- Put the frog on the lane: `HFB_ForceRoam = z1_roam1=z1_t1`. Walk into zone 1 (gate Z 244..268) to it and start the fight.
- Camera (client): low, to the avatar's right front, at the frog's face height, so a 4-stud Common reads big:
  `_G.HFB_shot(function() local b=nearestBoss():GetPivot().Position local a=hrp.Position return b:Lerp(a,0.5)+ (hrp.CFrame.RightVector*7) + Vector3.new(0,1.5,0) end, function() local b=nearestBoss():GetPivot().Position return b:Lerp(hrp.Position,0.35)+Vector3.new(0,1.5,0) end)`
- Frame: glove and frog face fill the middle; grey stud lane under them, sky and the zone 1 wall top behind. Burst through
  three bursts; keep the frame where the glove meets the face and the yellow impact star shows.
- Square crop 1080 x 1080 or larger, glove-and-face centre at 45% from the left, 50% down.
- **Fallback S1b (Play, review line, before it is removed):** go `PivotTo(workspace.ReviewLine.LineSpawn.CFrame + Vector3.new(0,4,0))`,
  stand at Chomp Frog's stand, hold it in `hitPerfect` from the server command bar
  (`workspace.ReviewLine.Bosses.Boss_z1_t1:SetAttribute("ReviewHold","hitPerfect")`, confirm the model name in Explorer),
  stand the avatar 3 studs in front, and fire the jab from the client:
  `require(game.Players.LocalPlayer.PlayerScripts.Controllers.Avatar).startJab("perfect", os.clock())` (path as synced;
  `startJab(grade, t0)` in `Controllers/Avatar.lua`). Crop tight so only sky shows behind; never show the review floor or plates.

### S2 thumbnail 1: the punch on your plot (Play)
- Profile as S1, then fill the plot with bosses a player will meet: server `HFB_GrantBoss` once each:
  `z1_t1,to=1`, `z2_t2,to=2`, `z3_t3,to=3`, `z4_t4,to=4` (Chomp Frog, Snap Scorpion, Bit Shark, Frost Byte, as the concept).
- Stand at your bag (the spawn faces it); client `HFB_AutoRelease = perfect`; tap Huss so the three jabs play.
- Camera: front-left three-quarter, the avatar's face and the bag in the left half, the placed bosses and the plot fence
  behind on the right, the hub gate if it falls in frame:
  `_G.HFB_shot(function() return hrp.CFrame:PointToWorldSpace(Vector3.new(-9,3,-5)) end, function() return hrp.CFrame:PointToWorldSpace(Vector3.new(2,1,-2)) end)`
  Adjust the -9 / -5 by eye so the bag is not cut and the bosses on the spots are not hidden by the bag frame.
- Burst on the third jab (the bag swings furthest). FOV 50. Placed-boss LV plates stay on.

### S3 thumbnail 2: the fight with a Titan (Play)
- Profile as S1 plus `HFB_SetZonesBeaten = 1,2` (zone 3 open), `HFB_SetPower` high enough for the Titan (read its Power over
  its head; set double that).
- Start a Titan in zone 3: server `HFB_EventStart = titan,zone=3,creature=z3_t3,now=1` (a giant Bit Shark on the beach).
  Walk in from the zone 3 gate (Z 636); fight it with `HFB_AutoRelease = perfect`, `HFB_FightAttack = false`.
- Camera: wide, low and behind the avatar's left shoulder, the Titan filling the right two-thirds, the beach and water and
  the lighthouse wall behind:
  `_G.HFB_shot(function() return hrp.CFrame:PointToWorldSpace(Vector3.new(-6,2,7)) end, function() local b=nearestBoss():GetPivot().Position return b+Vector3.new(0,2,0) end)` FOV 60.
- Burst on a Perfect (yellow star). Second take from the side for choice:
  `hrp.CFrame:PointToWorldSpace(Vector3.new(-14,4,-3))`.
- If a Titan in zone 3 can't be started, the same shot with zone 1 and `creature=z1_t5` (Timber Bear).

### S4 thumbnail 3: the base (Play)
- Profile as S1; fill spots 1..8 small to big: `z1_t1,to=1`, `z2_t2,to=2`, `z3_t3,to=3`, `z4_t4,to=4`, `z5_t5,to=5` (Ember Drake),
  `z2_t6,to=6` (Sun Sphinx), `z6_t6,to=7` (Star Golem, **the pack's open question**: take one frame with it and one with
  spot 7 empty), `sp_champ,to=8` only if the manager wants Champ Roo shown (day-7; default: leave out).
- Let cash build on the pads: `HFB_ClockOffset = 3600` (moves income stamps), so the cash pads show cash.
- Avatar stands at the front of the plot facing the camera (walk there; a cheer is not needed).
- Camera: the plot from its front corner, high enough to see every spot:
  for plot 5 in edit-mode coordinates `CFrame.lookAt(Vector3.new(226,11,130), Vector3.new(244,7,100))` (`m6-b-hub.md`); in play use
  your own plot: `_G.HFB_shot(function() return myPlot:GetPivot():PointToWorldSpace(Vector3.new(-20,16,40)) end, function() return myPlot:GetPivot().Position end)`
  and adjust by eye (the plot's pivot axis is not recorded here). FOV 70.
- LV and name plates on (they are the real game's UI, pack: "name tags ... come from the real game's UI").

### S5 Saturday teaser scene (edit mode)
- Default scene, pending the manager's answer on what Saturday adds: the far end of the lane beyond zone 6, the last thing a
  player sees: `local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Scriptable c.CFrame=CFrame.lookAt(Vector3.new(206,9,1281),Vector3.new(206,15,1426))`
  If the update is not about what lies past zone 6, use the hub gate instead (the neutral "something is coming"):
  `CFrame.lookAt(Vector3.new(206,9,244),Vector3.new(206,26,268))` (`m6-b-z1.md`).
- No avatar, no bosses needed. FOV 70.

### S6 optional thumbnail 4: carry home (Play)
- `HFB_GrantBoss = z1_t4` (Headbutt Ram on your head, as if beaten), walk back through zone 1 towards the hub;
  `HFB_LogForce = clear` so the Rolling Log passes beside you, not into you.
- Camera: in front of the avatar, low, the log rolling past on one side:
  `_G.HFB_shot(function() return hrp.CFrame:PointToWorldSpace(Vector3.new(4,2,-12)) end, function() return hrp.Position+Vector3.new(0,3,0) end)`.

**Screenshots needed: 5** (S1 to S5). Up to 2 more if needed: S1b (fallback) and S6 (optional). Ads, the group icon and
every preview reuse these.

---

## 3. Higgsfield step

**Model:** `gpt_image_2_6`, image-to-image, **one reference: the capture itself**, quality medium (the route of M6-A1-1,
10 of 10 mockups used, no retries). Square 1:1 at 1k for the icon (1024 is enough for a 512 icon); 16:9 at **2k** for
thumbnails so no upscale is needed. **Run `estimate_image_cost` before every call**; the planning figures below are 1.0
for 1k medium (measured on 2026-11-29) and **2.0 for 2k (assumed: not measured)**. If 2k prices over 2.0, use 1k (1.0) and
upscale in FigCraft, or ship the no-generation version.

**Prompt (one template; only the KEEP line changes per shot):**
> Improve this Roblox game screenshot for a game page. It is the real game: keep it the same picture.
> KEEP EXACTLY: the camera angle and framing; every character, creature and object, with its shape, cube proportions,
> colours and position; the player's avatar, clothes and red boxing gloves; the square stud texture on every block and the
> plain un-studded cubes of the creatures; the sky. [shot line]
> IMPROVE ONLY: lighting (warm early-afternoon sun, soft bluish shadows, a little rim light on the characters), depth (a slight
> haze and soft blur on far things), crisp clean edges, slightly richer colour within the same hues.
> DO NOT: add or remove any character, creature, object, effect or building; change any face or expression; add text,
> letters, numbers, logos, watermarks, UI or frames; make surfaces glossy or plastic; add glows, lens flares, bokeh or
> gradients; change the style to 3D render, painting or cartoon drawing.

Shot lines: S1 "the red glove touching the green voxel frog's face, the flat yellow impact star between them, the grey studded
road below". S2 "the avatar punching the red punching bag, the four voxel bosses standing on their pads behind, the white
fence". S3 "the giant voxel shark boss on the beach, the avatar punching it, the yellow impact star, the water and the
lighthouse wall". S4 "every boss on its pad with its name plate, the green cash pads, the avatar at the front, the fence and
plot". S5: not generated by default.

| Rank | Piece | Source | Credits (plan) | Running total | Balance after |
|---|---|---|---|---|---|
| 1 | D1 icon | S1 | 1.0 (1k, 1:1) | 1.0 | 9.24 |
| 2 | D2 thumb 1 | S2 | 2.0 (2k, 16:9) | 3.0 | 7.24 |
| 3 | D3 thumb 2 | S3 | 2.0 | 5.0 | 5.24 |
| 4 | D4 thumb 3 | S4 | 2.0 | 7.0 | 3.24 |
| reserve | one retry of D1 and one of D2, only if the first drifts | | 3.0 | 10.0 | 0.24 |
| 0 | D6 group icon | the D1 result, re-cropped | 0 | | |
| 0 | D7 ads x3 | D2, D3, D4 results, re-laid | 0 | | |
| 0 | D8 event | S5, no generation (darkened in FigCraft) | 0 | | |
| 0 | D5 thumb 4 | S6, no generation | 0 | | |

**Total planned: 7.0 credits, 10.0 with both retries, against 10.24.** If credits run short, stop after rank 2: the icon and
the first thumbnail are generated, the rest ship as no-generation screenshots. Report each call's cost and the balance as
they go (manager's rule).
**What a top-up would buy** (at the planning figures, about 2.0 per 2k image): +10 credits = two candidates per thumbnail
for Roblox's A/B (D2 to D4 twice), or the event image generated (2.0) plus D5 (2.0) plus one dedicated ad concept per ad
(6.0). The vault's ad pattern asks for different concepts, not variants, so a top-up is best spent on more concepts.

---

## 4. FigCraft layout step

One file: `projects/huss-for-bosses/assets-src/page/release-art.figcraft`; exports to `projects/huss-for-bosses/assets-src/page/`.
Sources (captures and Higgsfield results) go in `assets-src/page/src/` named `S1-icon-capture.png`, `S1-icon-gen.png` and so on.

**Frames**
| Frame | Size | Safe area (hidden guide layer) | Export |
|---|---|---|---|
| `icon` | 1024 x 1024 | 8% margin each side (rounded corners on some surfaces); word clear of glove and face | `icon-512.png` (512), plus previews `icon-150.png`, `icon-100.png`, `icon-64.png` |
| `thumb-1-punch`, `thumb-2-fight`, `thumb-3-base`, (`thumb-4-carry`) | 1920 x 1080 | bottom 162 px (15%) empty of anything essential; captions in the top half | `thumb-1-punch.png` ... under 3 MB (PNG; JPG 92% if over) |
| `ad-1-fight`, `ad-2-base`, `ad-3-punch` | 1920 x 1080 | same as thumbnails; text at least 110 px cap height so it reads on a small tile | `ad-1-fight.png` ... |
| `group-icon` | 1024 x 1024 | circle of 80% diameter (as `group-icon.figcraft`) | `group-icon-512.png`, previews `group-icon-150.png`, `group-icon-64.png` (circular mask, preview only) |
| `event-sat` | 1920 x 1080 | everything essential in the middle 60% (undocumented event crops) | `event-2026-12-05.png` |
| `board` | any | all exports side by side, plus each pasted at real size on a Home-tile mock and a phone game-page mock | `release-art-board.png` (for the manager's approval) |

**Title treatment (style guide section 6 Type and section 3):** one family, Montserrat Black, caps, upright. White fill,
ink `#101820` outline and a hard ink shadow straight down (scale the kit's 2 px phone outline: about 10 px outline and 8 px
shadow at 1920 wide; 14 px and 10 px on the 1024 icon). No gradient, glow, bevel or soft shadow (section 8).
- **Icon:** the word **HUSS** only, bottom-centre or top-centre, whichever keeps the glove and face clear, about 30% of the
  icon's width, white with outline as the Huss label.
- **Wordmark (ads, optional on thumbnails):** **HUSS** on a Huss-red `#E02A2A` plate with its darker lip (red x 0.72) as on
  the Huss button, and **FOR BOSSES** in white on a plate-blue `#1F6FD6` header bar, both square plates with the stud tile
  and an ink outline, as the kit's plates. Red here is the punch's own colour (the Huss button); this is a team reading of
  the kit, shown to the manager on the board.
- **Captions** (pack wording only): HUSS HUSS HUSS!, 36 BOSSES. No other words. Never Robux, "free", rewards, timers,
  "#1", "new" or "update" (until Saturday's update is real).
- **Event:** a centred **???** in the title style, large (about 300 px cap height), over the scene darkened to about
  45% brightness with a flat colour overlay (Ink at 55%, not a gradient). No other text.
- **Not allowed in any frame** (the generated-looking tells): flat dark cards, pill tags, hairline strokes, thin outlined
  chips, accent bars, see-through panels, soft drop shadows.

**Group icon:** reuse the D1 image, re-centred so the glove and face sit in the circle; no word.

**Approval:** the orchestrator sends the manager `release-art-board.png` and the file path; nothing is uploaded until
they approve. The uploads (icon, thumbnails, activation, ads, event) are then the manager's steps or the main session's on
their word; publishing and ad credits are always the manager's.

---

## 5. Acceptance checks (every piece)

Run by the orchestrator on the exports; the art-director reviews the board.

| Check | Icon | Thumbs | Ads | Group | Event |
|---|---|---|---|---|---|
| Reads at small size: glove, boss and the word (if any) still read at 150 and 64 px (icon, group) / at a 320 x 180 tile (thumbs, ads, event), on a light and a dark ground | yes | yes | yes | yes | yes |
| Shows the core action, punching (a glove meeting a bag or a boss) | yes | D2, D3 yes; D4 shows the reward of it | each concept honest to its piece | yes | n/a |
| Matches the game the player then sees: put each export next to its capture; every model, colour, cube count and proportion is the same; no added creature, prop, effect or building; the avatar is the same | yes | yes | yes | yes | yes |
| Only real content: every creature named in `Skins/brickbrawl/Names.lua`, every place in the built map; nothing from the retired steal or shield systems | yes | yes | yes | yes | yes |
| Honest (Roblox policy: metadata and page that match the game, nothing implying a monetary reward): no Robux, rewards, timers, prices or claims; a Titan shown is a real event a player meets | yes | yes | yes | yes | the update is real and lands Saturday |
| Style guide: matte, square studs on the world, plain cubes on creatures, palette jobs held (no zone colour doubling as Huss red), Montserrat Black only, nothing from section 8 | yes | yes | yes | yes | yes |
| Layout: bottom 15% free of essentials (16:9); text in the top half; icon word clear of glove and face; group content inside the circle | yes | yes | yes | yes | middle 60% |
| File: size exactly as section 4, PNG (or JPG), under 3 MB for 16:9 | yes | yes | yes | yes | yes |
| No watermark from any source, no generated letters anywhere | yes | yes | yes | yes | yes |

`UNVERIFIED` until the page exists: how the icon and tiles look on the real Home and search; the event image's crop; each
image's moderation.

---

## 6. What in the pack's game-page concepts no longer matches the built game

1. **Thumbnail concept 3, "the steal", cannot be made.** Stealing, the lock and the shield were removed (the manager's F8,
   2026-11-27, `requirements/m3-no-stealing.md`). Its slot goes to D3, the fight (a team call within "make the pack's page from
   real screenshots"; the manager can swap it on the board). Its caption "STEAL BOSSES!" is dropped.
2. **The description** in `game-page.md` still sells stealing: the hook ("guard your base!"), the whole STEAL line, and "raise
   your lock shield". It also omits what exists now (pets, Titan and Rare Rush events, the day-7 Champ Roo, selling a boss) and
   says there are no pets. It must be rewritten before release (live-ops's job; not part of this art plan).
3. **The group description** says "steal from your friends". Same fix.
4. **The paid-item-trading questionnaire note** rests on steals; with no stealing there is no route for a bought boss to
   change hands, so the answer is likely "no" (the manager answers; re-read the policy).
5. **Thumbnail concept 1** stood the bag on the lane with bosses on the road; in the game the bag is on the plot and the
   bosses roam the zones, so D2 is shot on the plot with placed bosses behind. The map itself was rebuilt in M6, so the
   concept's scenery (windmill, pyramid, peaks, volcano on one horizon) is not one view in the game.
6. **The icon concept** draws Chomp Frog about twice the avatar's height; a Common is 4 studs. The real icon gets its size
   from a low camera, not by scaling the frog.
7. **Thumbnail concept 2**'s Star Golem question is still open (S4 takes both frames). Pets now follow the avatar and Champ
   Roo exists; neither was in the concept: both are real and may appear, but S4 leaves them out by default.
8. **The style guide's icon list and palette** still carry the steal and shield items (Steal, Lock shield, Shield Breaker,
   shield cyan's lock jobs). Not used in any release art; noted for the next style-guide cleanup.

## 7. Questions for the manager (also for `manager-todo.md`)

1. Saturday 2026-12-05: **what does the update add**, and what is the event's title? The "???" image hides it; the
   scene defaults to the lane's end past zone 6 (S5) if the update is about what comes after zone 6, else the hub gate.
2. Your own avatar on the public art and ads, or a plain test avatar? Default: yours.
3. Star Golem on the base thumbnail, or a base a new player can reach? (Pack question 1; both frames are taken.)
4. Thumbnail slot 3: the Titan fight (default) in place of the retired steal concept?
