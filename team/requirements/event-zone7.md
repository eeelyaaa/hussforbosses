# EVT-Z7-1: the Zone 7 Event card (cover image, shot brief, card text)

Written 2026-12-03 by the art-director (`artdir-z7event`). For: the main session (captures with computer use, opens the
FigCraft file for the manager, creates the Event after approval). Template: `event-rush-weekend.md` (same layout, same script shape).

The manager's words (2026-12-03): "we should get things ready for a publish and create an event for this update. I say we target
Friday morning or evening with this event." On the card: "you prepare the details, and show me in figcraft", "yes prepare the roblox
event card." On Higgsfield: "you can use the unlimited models for now so we don't use credits". On the zone: "i like the dino theme of
zone 7. looks good." On Rush Weekend's cover: "yea rush weekend with subtitle is good. I like it." (option A: the title on the blue
stud bar, a subtitle line under it). This card leads with that same treatment so the two are one family.
Standing rules: only real models and captures from the game; through FigCraft before Roblox; not the flat dark-card look; type as the
style guide; essentials in the middle 60%; under 3 MB.

What Zone 7 is (`handoff-m75.md`, code read today): "Dino Studs", past the end of the lane (gate Z 1436). Ten creatures in six tiers
(`Skins/brickbrawl/Names.lua`): Nip Raptor and Munch Fern (Common), Bonk Dome and Swoop Ptero (Uncommon), Club Tail and Sail Back
(Rare), Triple Horn and Spike Stego (Epic), Tower Neck (Legendary), Rumble Rex (Mythic). Hazard "Big Stomp" in the throat. Carrying a
zone 7 win home brings the Stampede (three raptors run beside you, faster carry, one hit scatters them). Behind the flag `ZONE7`
(`Config/Features.lua`: Studio on, **Live off**). Bag 7 "Fossil Bag" (`BAG7`) and the red panda (`RED_PANDA`) are separate flags.
Power: zone 7's Common is **25M** (`Config/Zones.lua`, `Z7.POWER.z7_t1 = 25e6`), the Rex 225M. Gates are signs, never locks (style
guide: "a sign, never a lock"): anyone can walk in; a weak player gets the "Near impossible" fight word.

Sources: `vault/roblox-docs/experience-events.md` and `experience-events-and-update-announcements.md` (both 2026-11-30, in date: no
image size documented, 16:9 at 1920 x 1080 under 3 MB, essentials in the middle 60%; best events run 7 to 30 days; featuring needs
7 days), `requirements/release-art.md` (0.6 HUD off, 0.7 camera), `assets-src/page/captures/README.md`, `studio/BuildZone7.lua`
(coordinates), `test-hooks.md`, `verification/m75-looks/`.

---

## 1. The FigCraft file (built, PLACEHOLDER background)

- File: `assets-src/page/event-zone7.figcraft`, built by `assets-src/page/build/build_event_zone7.py` (FigCraft CLI; the MCP was
  down). One page: frames `event-zone7-a`, `-b`, `-c` (1920 x 1080 each) and `tile-check`.
- Exports: `assets-src/page/export/event-zone7-{a,b,c}-1920x1080.png` (1.68 to 1.71 MB, under 3 MB),
  `event-zone7-{a,b,c}-tile-320x180.png`, and `_event-zone7-tile-check.png` (the three at 320 x 180 beside the Rush Weekend cover,
  `event-rush-weekend-a-1920x1080.png`, on a light and a dark ground).
- **Placeholder background:** `verification/m75-looks/z7_creatures.jpg` (edit-mode look capture, 2026-12-03 night), cropped to its
  clean 900 x 506 middle (Studio chrome and view cube dropped), pushed in 1.3x and down 150 px so the creatures clear the title. It
  is the right room and real creatures, but: a 2.1x enlargement (soft), all ten creatures lined up for review (not how the room
  plays), the gate before today's BROKEN rebuild. Each export carries a yellow **PLACEHOLDER PICTURE** tag bottom left (outside the
  middle 60%) and the frame labels say so. It must not ship.
- **Swapping the background is one step** (the tag goes away with `--bg`):
  `python assets-src/page/build/build_event_zone7.py --bg <final capture or improved render> --tmp <scratch folder>`
  then the same line as `PASS=2 python ...` to refresh the tile check. Cover-fit, centred; `--oy -60` moves the picture up,
  `--ox`, `--zoom 1.1` crops in. Text widths are measured in FigCraft at the start of each run, so the centring stays exact.
  Without `--tmp` the script's scratch files (`_event-zone7-*`) land in `assets-src/page/`: delete them or pass `--tmp`.
  Edits made by hand in the app are lost on a rebuild: change the script.

### The options (the Rush card's treatment for all three; only the words change)
Plate-blue `#1F6FD6` stud bar 1152 x 172 at y 216 with its lip and ink outline (the Rush card's bar, the style guide's job for plate
blue: header bars), a white line under it. Montserrat Black caps, white, ink `#101820` outline, hard ink shadow straight down.
Everything inside the middle 60% (hidden guide `guide/middle-60pct`). No gradient, glow, soft shadow, dark card or tint. The bar is
not recoloured for zone 7 (amber is the Legendary chip's colour and the zone's Neon accent, not a header colour).

| Option | Bar | Line under it | At the 320 x 180 tile |
|---|---|---|---|
| **A** (recommended) | `ZONE 7 IS OPEN` (116 px, the Rush title's size; 862 vs 890 px wide, so the two bars look alike) | `DINO STUDS: 10 NEW BOSSES` (70 px) | title reads; line small but reads, as the Rush line |
| B | `DINO STUDS` (136 px) | `ZONE 7 IS OPEN` (80 px) | biggest title; reads as a place name, the "new" is in the line |
| C | `ZONE 7: DINO STUDS` (90 px) | `10 NEW BOSSES` (84 px) | title reads but is the smallest; line is the biggest |

**Recommendation: A.** It matches the Rush card word for word in shape (title on the bar, what-you-get in the line), says the news
("is open") in the biggest type, and names the theme the manager liked in the line. B is the pick if the manager wants "Dino Studs" to
be the headline. C puts both in the bar at the cost of size. "10 NEW BOSSES", not "10 DINO BOSSES": Munch Fern is a plant
(`m7-zone7-creatures.md`), so "dino" would be untrue for one of the ten.

Self-check on the placeholder exports (looked at full size and at 320 x 180): titles readable on both grounds; C's bar first came out
at 98 px with 16 px to spare and the outline nearly touching the bar ends: cut to 90 px. Nothing cropped; no HUD, cursor or Studio
chrome. Side by side with Rush Weekend the cards read as one family (same bar, same line), told apart by the words and by the picture:
zone 7 is bright sky, bone white and moss green; Rush is warm purple and lava. On the placeholder the line sits on the end wall and
the Rex's head is just under it: the real capture keeps the creatures in the lower 55% (section 2).

---

## 2. Shot brief (one Studio turn, main session, `computer` then `studio` locks)

**Subject:** inside zone 7 looking down the room from just past the throat: five creatures in view (the Rumble Rex the largest), the
skull cliff with its amber eyes on the left edge, the ribcage arch rising on the right edge, sky, end wall and the Big Bag in the
upper part where the title goes. A normal zone 7 has four rolling roamers plus the anchor (`Zones.ROAM.ROLLING = 4`), so five is
what a player can really see at once; no Rare Rush.

**Creatures (real ids; force with `HFB_ForceRoam`):**
| Roamer | Creature | Tier | Why |
|---|---|---|---|
| `z7_roam1` | `z7_t6` Rumble Rex | Mythic | the largest; orange with red gloves |
| `z7_roam2` | `z7_t5` Tower Neck | Legendary | tallest silhouette, teal |
| `z7_roam3` | `z7_t4` Triple Horn | Epic | pink and bone frill |
| `z7_roam4` | `z7_t3b` Sail Back (or `z7_t4b` Spike Stego, green) | Rare / Epic | a different body |
| anchor | `z7_t1` Nip Raptor | Common | always there, yellow |
Swoop Ptero (`z7_t2b`, blue) is the swap if two greens or two teals read as one. Nothing else: no other zone's bosses, no panda.

**Geometry used (from `studio/BuildZone7.lua` and `Config/Zones.lua`):** gate Z 1436 (36 wide, BROKEN since today: snapped lintel,
one ragged tower, cracks, rubble); throat 1436..1466 (Big Stomp); room 1466..1636, X 160..252 (92 wide), lane X 188..224, centre 206;
walls 32 tall. Skull cliff behind the higher-X wall: X 266..298, Z 1580..1612, 72 tall, face toward the gate, amber eyes at Y 45..51.
Ribcage arch over the bay on the lower-X side: X about 144..160, Z 1539..1563, 56 to 58 tall. End wall Z 1634..1636; the Big Bag hangs
over it (beam Y 104..112, bag axis X 206, Z 1676 with ZONE7 on). Looking down the lane (+Z), higher X is screen LEFT: the skull is on
the left, the ribcage on the right (the handoff's question 1).

**Not in frame:** every ScreenGui, CoreGui and Roblox's top-left buttons (crop the top 78 native px), the mouse cursor (move it off the
viewport), ProximityPrompts, the boss lab and its pads, any Studio chrome. **Boss name and LV plates** stay (world labels, the real game).
**Lighting:** as built (zone 7's own), no edits. Quality Level 21, `HFB_FxQuality = 3`, desktop (no device emulator).

### Steps
Edit mode, holding `computer` then `studio`:
1. Check `Workspace.FlagWorld.ZONE7` is shown (ZONE7 is on in Studio by default). Sync, then `...run("BuildPhotoMode.lua")`.
   Workspace attributes: `HFB_SaveOff = true`, `HFB_TutorialStep = 14`, `HFB_FxQuality = 3`, `HFB_FightAttack = false`,
   `HFB_RoamLife = 3600` (forced creatures do not re-roll for an hour; set BEFORE the ForceRoam lines), `HFB_StompForce = "clear"`
   (Big Stomp never hits the boy in the throat), `HFB_Photo = "icon"` (only to dress the default boy and hide the HUD). Take the
   profile backup first (handoff-m75 section 8: one agent in play at a time).
2. Play. When the server prints `Photo: the boy applied`, server command bar: `workspace:SetAttribute("HFB_Photo", nil)`. Then one at
   a time, waiting for each to clear: `HFB_SetZonesBeaten = "1,2,3,4,5,6"`, `HFB_SetPower = 100000000`,
   `HFB_ForceRoam = "z7_roam1=z7_t6"`, then `"z7_roam2=z7_t5"`, `"z7_roam3=z7_t4"`, `"z7_roam4=z7_t3b"`.
3. Client command bar: HUD off (release-art.md 0.6, plus
   `game:GetService("ProximityPromptService").Enabled=false`), then the camera helper with a field of view:
   `local RS=game:GetService("RunService") local cam=workspace.CurrentCamera _G.HFB_shot=function(e,a,fov) RS:UnbindFromRenderStep("HFB_Shot") RS:BindToRenderStep("HFB_Shot",Enum.RenderPriority.Last.Value,function() cam.CFrame=CFrame.lookAt(e(),a()) cam.FieldOfView=fov or 60 end) end`
4. Walk the boy through the throat into the room and stand him at about `(186, ground, 1488)` facing down the lane (+Z), mid-run. He
   is optional in F1 (small, lower right, back to camera); the creatures are the subject.
5. **Main framing F1, from the room's start, looking down the room:**
   `_G.HFB_shot(function() return Vector3.new(180, 9, 1470) end, function() return Vector3.new(190, 8, 1590) end, 60)`
   Worked out for a 16:9 frame at FOV 60: the skull cliff's face falls at x 6..18% of the width, top near y 10%, eyes near y 24%
   (left edge, beside the title bar, which starts at x 20%); the ribcage at x 65..82%, rising to the top edge; the floor of the room
   from y 55% down, creatures standing in the lower 55%; sky, end wall and the Big Bag in the top 45% under the title.
   The Big Bag may sit partly behind the title bar: that is fine (the bar covers it on the Rush card too); lower the eye to Y 6 to lift
   it above the bar if it looks cut. Grab a burst of 10 to 20 frames over 60 s (creatures walk 3 to 5 studs a second and pause):
   keep the frame where the Rex and at least three others are in view, none cut by the edge, none behind another or the boy, none
   under the title band (y 20..44%). Save to `assets-src/page/captures/z7-f1-<n>.png`.
6. **Alternative F2, through the broken gate:** `eye (206, 12, 1400)`, `at (206, 14, 1520)`, FOV 55. The two gate towers frame the
   left and right edges, cracks and rubble at the foot, Big Stomp's shadow and pads in the throat, the room and creatures beyond in the
   lower middle; the snapped lintel is above the frame (the wall top is out of view at this distance), the title sits over the sky and
   the far room. Reads as "open". The creatures are smaller here: use it only if F1's creatures are cluttered.
7. **Alternative F3, the boy against Rumble Rex:** walk to the Rex and punch to start a fight (`HFB_FightAttack = false`,
   `HFB_AutoRelease = "perfect"`), camera behind the boy's left shoulder as release-art S3:
   `_G.HFB_shot(function() return hrp.CFrame:PointToWorldSpace(Vector3.new(-6,2,7)) end, function() return nearestBoss():GetPivot().Position+Vector3.new(0,4,0) end, 60)`
   (`hrp`, `nearestBoss` from release-art.md 0.7). Rex large right of centre, skull cliff behind. Burst on a Perfect. Do not win the
   fight (the Rex falls apart into bricks on defeat).
8. Stop Play. Clear every `HFB_*` attribute set in step 1, `...run("RemovePhotoMode.lua")`, restore the profile backup if the stamp
   changed. Release `studio`, then `computer`.
9. Pick the best frame of F1 (or F2/F3 if clearly better), run section 1's `--bg` line (twice), look at the three options and the tile
   check, open `event-zone7.figcraft` in the FigCraft app for the manager, send the three PNG paths.

**Pixels.** The viewport the main session can grab is about 1008 x 567 (16:9). 1920 x 1080 needs 1.9x; the FigCraft upscale limit
(release-art.md 0.4) is 1.25x. In order of preference:
1. A bigger grab: ask the manager, once, to move the Claude window off Studio and maximise the viewport for the one burst (the screen
   is 2560 wide: a 1920 x 1080 native grab fits). No generation needed.
2. The Higgsfield step (section 3) on the 1008 x 567 grab, run by the manager on the website (unlimited).
3. Ship the 1008 x 567 grab enlarged, as the Rush card did, and say it is soft up close (it reads fine at tile size).

---

## 3. Higgsfield (nothing generated; for sharpening the final capture only)

Measured 2026-12-03 through the Higgsfield MCP from this Claude Code session. **Balance 0.49 credits** (plan "pro").
- Models that support unlimited generations and take a reference image (`models_explore`, `unlim: true`, `input: image`):
  `gpt_image_2_6`, `gpt_image_2_5`, `gpt_image_2`, `nano_banana_pro`, `nano_banana_2`, `nano_banana_2_1`, `seedream_v5_pro`
  (`soul_2` / `soul_v2` are for people, not this).
- **But no unlimited model can be used from Claude Code.** `models_explore` returns `unlim.available: false`, and every
  `estimate_image_cost` with `use_unlim: true` is refused by the server: "You are using Higgsfield from Claude Code, where unlimited
  generations are not available. They are available in: Claude chat, Claude Cowork, ChatGPT." There is **no 0-credit estimate** from
  here. Credit costs measured instead (16:9, 2k): `gpt_image_2_6` medium **1.75**, `nano_banana_pro` **2.0**, `seedream_v5_pro` **2.5**.
  The balance (0.49) covers none of them. So the main session must not generate this; the 0-credit route is **the manager, on the
  Higgsfield website (or Claude chat / Cowork) with Unlimited on**.

What to run (the manager, or a Claude chat session), one generation:
| Setting | Value |
|---|---|
| Model | **GPT Image 2.6** (`gpt_image_2_6`): the model the thumbnails and the icon were improved with (one family). Fallback: Nano Banana Pro |
| Mode | image-to-image, one reference: the picked capture (`assets-src/page/captures/z7-f1-<n>.png`) |
| Aspect / size | 16:9, **2k**, quality **medium** |
| Unlimited | ON (must show 0 credits before pressing Generate; if it shows a credit cost, stop: the balance is 0.49) |

Prompt (release-art.md section 3 template, zone 7 line filled; edit the creature line to what is really in the picked frame):
> Improve this Roblox game screenshot for a game page. It is the real game: keep it the same picture.
> KEEP EXACTLY: the camera angle and framing; every character, creature and object, with its shape, cube proportions, colours and
> position; the player's avatar, clothes and red boxing gloves; the square stud texture on every block and the plain un-studded cubes
> of the creatures; the sky. The voxel dinosaur bosses in the room (the big orange tyrannosaur with red boxing gloves, the teal
> long-necked one, the pink and white three-horned one, the blue sail-backed one, the small yellow raptor) with their name plates;
> the white stepped skull cliff with its amber eyes; the white ribcage arch; the dark tar walls with their bone-white band; the ferns;
> the pale lane; the big red punching bag hanging over the end wall.
> IMPROVE ONLY: lighting (warm early-afternoon sun, soft bluish shadows, a little rim light on the creatures), depth (a slight haze and
> soft blur on far things), crisp clean edges, slightly richer colour within the same hues.
> DO NOT: add or remove any character, creature, object, effect or building; change any face or expression; add text, letters,
> numbers, logos, watermarks, UI or frames; make surfaces glossy or plastic; add glows, lens flares, bokeh or gradients; change the
> style to 3D render, painting or cartoon drawing.

Check the result against the capture before using it: same creatures in the same places, cube counts and faces unchanged, no letters
invented. The name plates are real text: if the model garbles them, put the capture's plates back (mask in FigCraft) or ship the
capture. If it drifts, ship the capture (option 3 above).

---

## 4. The Event card text (Creator Hub > the experience > Engagement > Events & Updates > Create Event)

The game's own words, nothing sold, no "free" in the title, no Robux, the real dates.

### Name (picture and title field match)
| Candidate | For | Against |
|---|---|---|
| **`ZONE 7 IS OPEN`** (recommended) | the news in four words; the handoff's name; same length as RUSH WEEKEND on the bar | does not say "dino" (the line and subtitle do) |
| `DINO STUDS` | the theme the manager liked; reads as a place | a stranger can't tell it is new or that it is a zone |
| `ZONE 7: DINO STUDS` | both | smallest type on the bar |

| Field | Text |
|---|---|
| Thumbnail | the approved option's export, `event-zone7-<x>-1920x1080.png` (check the upload field's own size hint, `UNVERIFIED`) |
| Category | **New location** (recommended). Why: zone 7 is a new place in the same world, which is what the form's "New location" names. Not "New map" (the map is the same lane, one room longer), not "Expansion" (reads as a big paid add-on), not "New content" (true but says nothing). Second choice: New content |
| Title | `ZONE 7 IS OPEN` |
| Subtitle | `Dino Studs: 10 new bosses past Big Stomp.` |
| Description | `Zone 7, Dino Studs, opens at the end of the lane, past Zone 6. Ten new bosses roam the dino room, from Nip Raptor to Rumble Rex. Get past Big Stomp at the gate, beat them, and carry them home with a raptor pack running beside you. Zone 7 bosses start at 25M Power, so it is for players who have reached Zone 6, but anyone can walk in and look.` |
| Add only if that flag goes Live in the same publish | `BAG7`: `Reach Punch Strength 31 for the new Fossil Bag.` (check the wording against `Config.Bag` on the day) |
| Place | the game's start place (139279056607944) |
| Visibility | Public |
| Submit for featuring | No (needs 7 days' notice; Friday is 1 day away) |

### Start and end (both of the manager's choices; Pacific is PST, UTC-8, in December)
Length: **7 days** (recommended). An "update is live" card keeps a Join Event button for late players; the docs say the best events
run 7 to 30 days; a week ends it before the next Saturday's piece of Update 1 and keeps the 10-card limit clear.

| Choice | Start (Pacific / UTC) | End, 7 days (Pacific / UTC) | Publish by |
|---|---|---|---|
| **Friday morning** (recommended) | Fri 4 Dec 2026, 9:00 AM PST / **Fri 4 Dec 17:00 UTC** | Fri 11 Dec, 9:00 AM PST / **Fri 11 Dec 17:00 UTC** | Fri 8:30 AM PST |
| Friday evening | Fri 4 Dec 2026, 5:00 PM PST / **Sat 5 Dec 01:00 UTC** | Fri 11 Dec, 5:00 PM PST / **Sat 12 Dec 01:00 UTC** | Fri 3:30 PM PST (the Rush card needs it by 4 PM anyway) |

Why morning: the Rush Weekend card starts Fri 4:00 PM PST (Sat 00:00 UTC) and needs `CALENDAR` live by then; a morning publish with
`ZONE7` on makes both cards true from one publish, gives the manager the day to watch for bugs before the weekend crowd, and 17:00
UTC is Friday evening in Europe and lunchtime on the US East Coast. Evening (5 PM PST = 8 PM ET) is the US's Friday-night peak but
starts an hour after Rush Weekend, after the weekend's first notifications have gone out; if chosen, the publish still has to land
before 4 PM PST for Rush, so zone 7 is live about an hour before its own card (true, just early).
The form takes local time: type the Pacific times and read them back against the UTC column.

### Two cards at once
Rush Weekend (id 2459887242389357329) runs Sat 5 Dec 00:00 UTC to Mon 7 Dec 06:00 UTC (Fri 4 PM to Sun 10 PM PST); this card runs a
week from Friday, so they overlap all weekend. That is fine: 2 of the 10 allowed, two different things (a new zone for a week, a
weekend event inside it). At tile size they read as one family (same blue bar and line) and apart by word and colour (bright moss,
bone and sky against warm lava purple; `_event-zone7-tile-check.png`). In Rare Rushes a zone a present player has beaten goes hot, so
zone 7 may itself go hot on the weekend for players who have beaten it (`UNVERIFIED`; not claimed on either card).

### Honesty checks before creating it
- The card is only true once the manager has **published the build with `ZONE7` Live** (`Config/Features.lua`
  `ZONE7 = { Studio = true, Live = true }`, its gate `verification/m75-gate.md` passed) before the start minute. Publishing and the
  flip are the manager's ("turn on Zone 7").
- Numbers on the day: `Zones.Z7.POWER.z7_t1 = 25e6` (the description's 25M); ten ids in `Names.creatures` z7_*; the Stampede is part
  of `ZONE7`. If the manager says "no Stampede" first, drop "with a raptor pack running beside you".
- Who can enter: everyone can walk in (gates are signs, not locks); bosses start at 25M Power, which a new player does not have. The
  description says so.
- The picture: five creatures forced on at once by hook in one session. All are real models in the real room, and five is the room's
  normal count (four rolling plus the anchor); the Rex and Tower Neck together are rarer than the picture suggests (2.5% and 8.5% of
  rolls). The text does not claim they come together.
- Not mentioned (not live with this card unless flipped too): the red panda, bag 7.

---

## 5. TEAM CALLs (for `decisions.md`; the orchestrator logs them)
- **EVT-Z7-1** All three options use the Rush card's plate-blue bar and line; alternatives change the words only (plate blue is the
  header bar's job; amber would read as the Legendary chip). Reversible: one constant.
- **EVT-Z7-2** "10 NEW BOSSES", not "10 DINO BOSSES": Munch Fern is a plant.
- **EVT-Z7-3** Placeholder = `m75-looks/z7_creatures.jpg` cropped to 900 x 506, zoom 1.3, down 150 px, tagged PLACEHOLDER PICTURE.
- **EVT-Z7-4** Recommended start Friday 9:00 AM PST (17:00 UTC), 7 days. The manager picks morning or evening.
- **EVT-Z7-5** Shot creatures: Rumble Rex, Tower Neck, Triple Horn, Sail Back, plus the Nip Raptor anchor; no Rare Rush (five is the
  room's real count).
- **EVT-Z7-6** Category New location (second: New content).
- **EVT-Z7-7** Higgsfield: unlimited is refused from Claude Code; the sharpen pass is the manager's on the website (0 credits), or
  skipped (bigger grab, or ship the enlarged capture). Nothing generated by the team.
