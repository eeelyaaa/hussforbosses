# Asset permissions audit (BUG-PERM-1)

Date: 2026-12-01 (evening). Read-only research. No Studio, no uploads, no dashboard changes. Method: every numeric asset id (9 to 16 digits) in `src/ReplicatedStorage/Skins/brickbrawl/{Sounds,Icons,Models,Dressing,Tokens}.lua` (559 distinct ids; the Shop ids, product ids and the zero placeholders are not assets) looked up with `https://economy.roblox.com/v2/assets/<id>/details` (Creator, AssetTypeId), 0.25 s apart, no user data sent. `src/ReplicatedFirst/Music.client.lua` holds no ids (it reads the `m6` music rows of Sounds.lua). Universe 10779089797 `games.roblox.com` creator = Group 432262304, so ownership matches.

## Result in one paragraph

Ownership is NOT the cause of the 95 sound, 5 mesh and 4 animation errors. 556 of 559 ids (all 118 team sounds, all 321 meshes, all 12 animations, 105 of 106 images and textures) are owned by group 432262304. The only exceptions are: the image `Icons.autoCollect` 77865582015880 (owned by user 28683760, created 2026-12-01 23:38 UTC = 15:38 PST, i.e. the afternoon build), and the two Creator Store music tracks 9046515443 and 9046513297 (user APMOfficial, public: an anonymous `assetdelivery` call returns a download location). Neither of those can produce "Requester does not have permission" for a Sound or a mesh: the Auto Collect icon is an image, the music tracks are public and the code logs a separate `[HFB] Music: ... did not load` warning that is not in the report. No asset id changed in the last 3 days except the Auto Collect icon added in 07f95b2 (16:00 PST, before V841); `git diff 07f95b2..HEAD -- src` contains no id.

So the errors are a **per-experience runtime grant** problem on group-owned assets, not an owner mismatch. See "Most likely explanation" and "Fix".

## Totals

| Kind | Ids | Group 432262304 | Not group |
|---|---|---|---|
| sound | 120 | 118 | 2 |
| mesh | 321 | 321 | 0 |
| texture | 24 | 24 | 0 |
| image | 82 | 81 | 1 |
| animation | 12 | 12 | 0 |
| all | 559 | 556 | 3 |

Errored or unavailable lookups: 0 of 559 (every id answered with details; none reported as moderated or removed by this endpoint). Note: the economy endpoint reports the owner only. It cannot show per-experience grants, and `assetdelivery` answers 403 "User is not authorized" anonymously for every group asset tested (a restricted asset, expected), so it cannot tell a granted asset from an ungranted one.

## Flagged ids (not group-owned)

| id | kind | used where | owner | status | fix |
|---|---|---|---|---|---|
| 77865582015880 | image (game pass icon) | Icons.lua:58 `autoCollect` (shop card for pass_auto_collect) | user 28683760 (the manager) | NOT group-owned. Loads for the owner, and its public thumbnail answered Completed. Not a sound or mesh, so not part of the 95/5/4 errors. | Re-upload the same art as an Image under the group (Studio importer with creator = group, or Creator Dashboard Asset Manager) and swap the id in Icons.lua; or, to keep this id, in Creator Dashboard open the asset, Permissions > Experiences > Add experiences, universe 10779089797. Images default to Open Use unless Asset Privacy is on; if it is Open Use no grant is needed. |
| 9046515443 | sound (Creator Store) | Sounds.lua:162 `music_lobby` (hub music) | user APMOfficial 7462718749 | Public marketplace audio, loads anonymously. | none |
| 9046513297 | sound (Creator Store) | Sounds.lua:163 `music_lane` (lane music) | user APMOfficial 7462718749 | Public marketplace audio, loads anonymously. | none |

## The three families named in the report

| Group of errors | Ids | Owner | Verdict |
|---|---|---|---|
| Cash pile meshes (Models.lua:257 `M.cashPile`, used by the Base build "cash pile S/M/B did not load") | 108300744517076 (S), 95367516286614 (M), 121316088414700 (B), all type Mesh, created 2026-11-30 16:53 UTC, "CashPile_S/M/B" | group 432262304 | Group-owned: ownership is fine. Texture 107484821578647 (Models.lua:197 `ATLAS`, zone 3 creatures and `cashPile.textureId`) is an Image, group-owned. |
| Sounds (95 errors) | 118 group sounds, 2 APM public | group, APM | All group-owned. Which of the 118 fail is not visible from outside: the dashboard row for "Failed to load sound" should list the asset id in its detail line or stack; ask the manager to open one in Creator Dashboard > Monitoring > Error report and read the ids. |
| Animations (4 errors) | clips and clipsR6 (Models.lua:119-120): 107079293119205, 85557599926728, 134871997175385, 104908826483350, 128104978695493, 105520069391796 (R15); 131510122151794, 112874224987934, 115934676015982, 115818486780894, 77300258469560, 135578946454442 (R6) | group | All type Animation, group-owned. flinch, carryHold, knockdown and stun were "published 2026-11-26 under the group by the main session, Explorer Save to Roblox". |

## Git history (last 3 days)

`git log -p --since=2026-11-29 -- src/ReplicatedStorage/Skins` shows ids added or swapped only for: the M6 model re-imports under the group (2026-11-29/30: creature groups and textureIds replaced, old user-owned copies dropped), batch B/C bosses and the kit_c hill meshes (2026-11-30), `M.cashPile` (9adff57, 2026-11-30 08:59), `ATLAS = 107484821578647` and `110086974207422` (zone atlases, 2026-11-30), `Icons.autoCollect` (07f95b2, 2026-12-01 16:00), and three unused sounds removed (titan_step, step_b1, step_b2). Nothing changed between 07f95b2 and HEAD (V841). The evening build only touched configs, UI and the Leaderboards system.

## Most likely explanation for the errors starting at V841

Evidence says the assets did not change, so what changed is who runs them and how they are asked for:

1. **First real traffic, not a code change (most likely).** The same ids shipped in earlier published versions. The dashboard error report groups by place version and needs players: V841 was the first version published and "servers restarted" (build-state 22:15 and 22:20) while the new ad campaign sends real players (universe visits 87, 7 playing at lookup). Earlier days were mostly the manager and team accounts, who own or can edit the group and so always pass the asset check. A non-member player's client asks the asset service with the experience as context, and an asset that was never explicitly granted to universe 10779089797 answers "Requester does not have permission". Roblox's docs: restricted assets need a grant per experience, and "scripts, saved or published templates, and runtime use also require the game to have permission". Group ownership gives Edit-access members use in Studio; community reports (a Roblox staff reply about group-owned assets and a bug log with the identical error on an unshared sound) show runtime failures for group-owned assets that were uploaded but never shared with the experience.
2. **Why sounds, cash piles and animations and not the rest.** Most meshes and images are embedded in the saved place file (MeshPart.MeshId, Decal) and are resolved at save/publish, so they load for everyone. The failing kinds are the ones requested by id at runtime from scripts: `Sound.SoundId` (Audio controller, Watchers), `Animation.AnimationId` (Models.lua clips) and the cash pile meshes (loaded by id in the Base build, the log says "did not load; the slabs stay"). That matches the three families and the "sanitized ID" animation message.
3. **Other possibilities to rule out (cheap):** the 2026-11-30 uploads (cash piles at 16:53 UTC and later uploads) may simply never have been granted if the grant step is manual and was only run for the earlier batches (same pattern as the Cat-Cafe report). The sound ids in the report may be one or two sounds played often (95 hits), not 118 failing ids, so it is worth reading the ids before granting everything.

Confidence: medium. The ownership data is certain; the grant-state explanation is a strong fit but cannot be confirmed from outside Roblox: only the Creator Dashboard (asset Permissions > Experiences) shows whether each id is granted.

## Fix (main session, Creator Dashboard; needs the manager's signed-in Chrome)

Docs (create.roblox.com/docs/projects/assets/privacy, read 2026-12-01): grant per asset at Configure > Permissions > Experiences > Add experiences > enter the universe ID > Done; or bulk with the Revamped Asset Manager beta. "Game grants are permanent". Audio is not affected by the Asset Privacy setting and shows under Development Items in the Creator Dashboard. Animations are not affected by Asset Privacy either but share the same Permissions flow. Images and meshes default to Open Use unless Asset Privacy is on.

1. In the error report, open one "Failed to load sound" row and one "could not fetch" row and write down the exact ids (first step; it narrows the list).
2. Cash piles: grant universe 10779089797 on 108300744517076, 95367516286614, 121316088414700 and on texture 107484821578647 (Dashboard > Development Items > Meshes/Images > asset > Permissions > Experiences).
3. Animations: grant the same universe on the 12 clip ids above.
4. Sounds: grant the same universe on the failing ids found in step 1; if they cannot be read, grant on all 118 group sounds (Asset Manager bulk). The two APM tracks need nothing.
5. Autocollect icon: grant universe 10779089797 on 77865582015880, or re-upload under the group and swap the id (single line in Icons.lua; this one is the manager's own account and is a code change, so the scripter does it).
6. Verify after granting: restart servers is not needed for grants (they apply at the next load); a new join should show no new "Requester does not have permission" entries after about 30 minutes of traffic. If the grants all exist already and the errors continue, the next suspects are moderated or deleted assets (none seen: all 559 answered) and the account state of the players hitting them (the report shows the user's country and device; ask the manager to look).

## Full table (559 ids)
All rows: owner = group 432262304 unless the Flagged table above says otherwise. Status OK = group-owned, details answered. Fix: none for ownership; the grant fix above applies to the runtime-loaded kinds (sound, animation, cash pile mesh).

| id | kind | used where | name (Roblox) | created (UTC) |
|---|---|---|---|---|
| 129263485800494 | sound | Sounds.lua:100 | HFB sfx voice_z3 | 2026-11-29 |
| 100035429662391 | sound | Sounds.lua:101 | HFB sfx voice_z4 | 2026-11-29 |
| 79271676377791 | sound | Sounds.lua:102 | HFB sfx voice_z5 | 2026-11-29 |
| 135267603971269 | sound | Sounds.lua:103 | HFB sfx voice_z6 | 2026-11-29 |
| 84512244113727 | sound | Sounds.lua:110 | HFB sfx bed_hub | 2026-11-29 |
| 136562055887312 | sound | Sounds.lua:111 | HFB sfx bed_z1 | 2026-11-29 |
| 134139499394078 | sound | Sounds.lua:112 | HFB sfx bed_z2 | 2026-11-29 |
| 118433130725133 | sound | Sounds.lua:113 | HFB sfx bed_z3 | 2026-11-29 |
| 106093889723311 | sound | Sounds.lua:114 | HFB sfx bed_z4 | 2026-11-29 |
| 101002906632877 | sound | Sounds.lua:115 | HFB sfx bed_z5 | 2026-11-29 |
| 92455796200750 | sound | Sounds.lua:116 | HFB sfx bed_z6 | 2026-11-29 |
| 101440895296554 | sound | Sounds.lua:122 | HFB sfx windup_swing | 2026-11-29 |
| 73377547572136 | sound | Sounds.lua:123 | HFB sfx windup_pull | 2026-11-29 |
| 86773201285299 | sound | Sounds.lua:124 | HFB sfx windup_heavy | 2026-11-29 |
| 111488099882235 | sound | Sounds.lua:125 | HFB sfx windup_flap | 2026-11-29 |
| 80455625679753 | sound | Sounds.lua:126 | HFB sfx chain_rattle | 2026-11-29 |
| 80878116862205 | sound | Sounds.lua:126 | HFB sfx chain_rattle 2 | 2026-11-29 |
| 98184469612584 | sound | Sounds.lua:127 | HFB sfx counter_sting | 2026-11-29 |
| 95078309197298 | sound | Sounds.lua:127 | HFB sfx counter_sting 2 | 2026-11-29 |
| 101771723513091 | sound | Sounds.lua:128 | HFB sfx strike_hit | 2026-11-29 |
| 107455607694353 | sound | Sounds.lua:128 | HFB sfx strike_hit 2 | 2026-11-29 |
| 79319785708219 | sound | Sounds.lua:129 | HFB sfx heart_break | 2026-11-29 |
| 84319692017309 | sound | Sounds.lua:129 | HFB sfx heart_break 2 | 2026-11-29 |
| 120071010070320 | sound | Sounds.lua:130 | HFB sfx heart_last | 2026-11-29 |
| 98372111094094 | sound | Sounds.lua:131 | HFB sfx stagger | 2026-11-29 |
| 138276293489543 | sound | Sounds.lua:131 | HFB sfx stagger 2 | 2026-11-29 |
| 110095573307527 | sound | Sounds.lua:132 | HFB sfx dodge | 2026-11-29 |
| 131902062895271 | sound | Sounds.lua:133 | HFB sfx chest_shake | 2026-11-29 |
| 125900589131326 | sound | Sounds.lua:134 | HFB sfx streak_day7 | 2026-11-29 |
| 77343785252703 | sound | Sounds.lua:135 | HFB sfx chest_open | 2026-11-29 |
| 77995687584586 | sound | Sounds.lua:136 | HFB sfx group_claim | 2026-11-29 |
| 81829352990980 | sound | Sounds.lua:137 | HFB sfx invite_reward | 2026-11-29 |
| 83967498066981 | sound | Sounds.lua:138 | HFB sfx boost_start | 2026-11-29 |
| 104942899693469 | sound | Sounds.lua:139 | HFB sfx boost_end | 2026-11-29 |
| 133382295573645 | sound | Sounds.lua:14 | HFB Single Huss 02A | 2026-11-26 |
| 87792871818595 | sound | Sounds.lua:14 | HFB Single Huss 01A | 2026-11-26 |
| 107384215150074 | sound | Sounds.lua:140 | HFB sfx ui_stamp | 2026-11-29 |
| 94460181946180 | sound | Sounds.lua:141 | HFB sfx reward_card | 2026-11-29 |
| 125394734917664 | sound | Sounds.lua:142 | HFB sfx reveal_sting | 2026-11-29 |
| 91251738469053 | sound | Sounds.lua:143 | HFB sfx rebirth_sting | 2026-11-29 |
| 107158063041972 | sound | Sounds.lua:144 | HFB sfx tut_step | 2026-11-29 |
| 86138299125037 | sound | Sounds.lua:145 | HFB sfx tut_done | 2026-11-29 |
| 102868997347663 | sound | Sounds.lua:146 | HFB sfx zone_first | 2026-11-29 |
| 87223302898724 | sound | Sounds.lua:147 | HFB sfx zone_repeat | 2026-11-29 |
| 121593076764338 | sound | Sounds.lua:148 | HFB sfx bagboss_thud | 2026-11-29 |
| 86020834435517 | sound | Sounds.lua:148 | HFB sfx bagboss_thud 2 | 2026-11-29 |
| 99594616171228 | sound | Sounds.lua:148 | HFB sfx bagboss_thud 3 | 2026-11-29 |
| 70546438753019 | sound | Sounds.lua:149 | HFB sfx bagboss_defeat | 2026-11-29 |
| 136350250170348 | sound | Sounds.lua:150 | HFB sfx ui_pop | 2026-11-29 |
| 131570275344840 | sound | Sounds.lua:151 | HFB sfx ui_tab | 2026-11-29 |
| 131676942664785 | sound | Sounds.lua:152 | HFB sfx ui_count | 2026-11-29 |
| 114092587621944 | sound | Sounds.lua:153 | HFB sfx ui_badge | 2026-11-29 |
| 9046515443 | sound | Sounds.lua:162 | Just A Normal Day Underscore B **User APMOfficial** | 2022-03-08 |
| 9046513297 | sound | Sounds.lua:163 | In A Pickle Underscore C **User APMOfficial** | 2022-03-08 |
| 86760244798184 | sound | Sounds.lua:164 | HFB sfx lane_wind | 2026-11-30 |
| 108043831409515 | sound | Sounds.lua:165 | HFB sfx hit_weight1 | 2026-11-30 |
| 120654594959011 | sound | Sounds.lua:165 | HFB sfx hit_weight1 2 | 2026-11-30 |
| 139899600195512 | sound | Sounds.lua:165 | HFB sfx hit_weight1 3 | 2026-11-30 |
| 94409629935880 | sound | Sounds.lua:166 | HFB sfx hit_weight2 | 2026-11-30 |
| 120658514484149 | sound | Sounds.lua:166 | HFB sfx hit_weight2 2 | 2026-11-30 |
| 118854092675410 | sound | Sounds.lua:166 | HFB sfx hit_weight2 3 | 2026-11-30 |
| 96781158821119 | sound | Sounds.lua:167 | HFB sfx hit_weight3 | 2026-11-30 |
| 95883602865410 | sound | Sounds.lua:167 | HFB sfx hit_weight3 2 | 2026-11-30 |
| 129846864026202 | sound | Sounds.lua:167 | HFB sfx hit_weight3 3 | 2026-11-30 |
| 83127183919271 | sound | Sounds.lua:168 | HFB sfx hit_weight4 | 2026-11-30 |
| 117772399810671 | sound | Sounds.lua:168 | HFB sfx hit_weight4 2 | 2026-11-30 |
| 110554468048862 | sound | Sounds.lua:168 | HFB sfx hit_weight4 3 | 2026-11-30 |
| 90410054972884 | sound | Sounds.lua:169 | HFB sfx bag_hit_chain | 2026-11-30 |
| 108417269428608 | sound | Sounds.lua:169 | HFB sfx bag_hit_chain 2 | 2026-11-30 |
| 122126008990610 | sound | Sounds.lua:169 | HFB sfx bag_hit_chain 3 | 2026-11-30 |
| 100565015513028 | sound | Sounds.lua:18 | HFB Standin Thud Bag1 1 | 2026-11-26 |
| 108906304686894 | sound | Sounds.lua:18 | HFB Standin Thud Bag1 2 | 2026-11-26 |
| 131000564218509 | sound | Sounds.lua:18 | HFB Standin Thud Bag1 3 | 2026-11-26 |
| 120181524699792 | sound | Sounds.lua:19 | HFB Standin Swish | 2026-11-26 |
| 92977560674627 | sound | Sounds.lua:20 | HFB Standin Perfect Sting | 2026-11-26 |
| 119305121482932 | sound | Sounds.lua:31 | HFB sfx perfect_sting | 2026-11-29 |
| 89071751147163 | sound | Sounds.lua:32 | HFB sfx hit_medium | 2026-11-29 |
| 84071918054298 | sound | Sounds.lua:33 | HFB sfx boss_defeat | 2026-11-29 |
| 125794108527184 | sound | Sounds.lua:34 | HFB sfx titan_arrive | 2026-11-29 |
| 83182481738431 | sound | Sounds.lua:35 | HFB sfx rush_start | 2026-11-29 |
| 136082531750263 | sound | Sounds.lua:36 | HFB sfx pet_equip | 2026-11-29 |
| 125579696577432 | sound | Sounds.lua:37 | HFB sfx upgrade_buy | 2026-11-29 |
| 81934109244857 | sound | Sounds.lua:38 | HFB sfx ui_press | 2026-11-29 |
| 85369734431988 | sound | Sounds.lua:40 | HFB sfx ui_open | 2026-11-29 |
| 125790563049576 | sound | Sounds.lua:41 | HFB sfx ui_close | 2026-11-29 |
| 110414808019913 | sound | Sounds.lua:42 | HFB sfx ui_refuse | 2026-11-29 |
| 140540135426554 | sound | Sounds.lua:43 | HFB sfx ui_toggle | 2026-11-29 |
| 119648573180024 | sound | Sounds.lua:44 | HFB sfx ui_hover | 2026-11-29 |
| 99826381498558 | sound | Sounds.lua:45 | HFB sfx hit_small | 2026-11-29 |
| 129967830095813 | sound | Sounds.lua:46 | HFB sfx hit_large | 2026-11-29 |
| 123666326152912 | sound | Sounds.lua:47 | HFB sfx brick_thump | 2026-11-29 |
| 113144802462890 | sound | Sounds.lua:48 | HFB sfx brick_snap | 2026-11-29 |
| 106268678305677 | sound | Sounds.lua:49 | HFB sfx pop_lift | 2026-11-29 |
| 98127888560341 | sound | Sounds.lua:50 | HFB sfx pop_deflate | 2026-11-29 |
| 91424893577015 | sound | Sounds.lua:51 | HFB sfx crate_knock | 2026-11-29 |
| 123586504068023 | sound | Sounds.lua:52 | HFB sfx carry_step | 2026-11-29 |
| 140097614664275 | sound | Sounds.lua:53 | HFB sfx hazard_hit | 2026-11-29 |
| 80741075047686 | sound | Sounds.lua:54 | HFB sfx heart_lost | 2026-11-29 |
| 136249719598141 | sound | Sounds.lua:55 | HFB sfx heartbeat | 2026-11-29 |
| 82155616477136 | sound | Sounds.lua:55 | HFB sfx heartbeat 2 | 2026-11-29 |
| 85493863688259 | sound | Sounds.lua:56 | HFB sfx fight_start | 2026-11-29 |
| 92441557593681 | sound | Sounds.lua:57 | HFB sfx fight_lost | 2026-11-29 |
| 108829831629670 | sound | Sounds.lua:58 | HFB sfx enrage_roar | 2026-11-29 |
| 110055581044366 | sound | Sounds.lua:59 | HFB sfx cash_tick | 2026-11-29 |
| 132940986460221 | sound | Sounds.lua:60 | HFB sfx cash_collect | 2026-11-29 |
| 71821988422384 | sound | Sounds.lua:61 | HFB sfx cash_big | 2026-11-29 |
| 72735259752098 | sound | Sounds.lua:62 | HFB sfx coin_run | 2026-11-29 |
| 135246277662015 | sound | Sounds.lua:63 | HFB sfx pet_chirp | 2026-11-29 |
| 130271242218797 | sound | Sounds.lua:64 | HFB sfx titan_soon | 2026-11-29 |
| 88323822515684 | sound | Sounds.lua:65 | HFB sfx titan_leaving | 2026-11-29 |
| 106773007828511 | sound | Sounds.lua:66 | HFB sfx rush_end | 2026-11-29 |
| 109369507011133 | sound | Sounds.lua:67 | HFB sfx announce | 2026-11-29 |
| 99278071812466 | sound | Sounds.lua:72 | HFB sfx thud_bag2 | 2026-11-29 |
| 79892769391297 | sound | Sounds.lua:84 | HFB sfx windup_b1 | 2026-11-29 |
| 133332164867494 | sound | Sounds.lua:85 | HFB sfx windup_b2 | 2026-11-29 |
| 127740860120528 | sound | Sounds.lua:9 | HFB Burst Voice F | 2026-11-26 |
| 133554568354816 | sound | Sounds.lua:91 | HFB sfx impact_b1 | 2026-11-29 |
| 133327231075141 | sound | Sounds.lua:92 | HFB sfx impact_b2 | 2026-11-29 |
| 127872389155410 | sound | Sounds.lua:98 | HFB sfx voice_z1 | 2026-11-29 |
| 97014618743804 | sound | Sounds.lua:99 | HFB sfx voice_z2 | 2026-11-29 |
| 126617313518570 | mesh | Dressing.lua:51 Arch | Arch | 2026-11-30 |
| 97224601004782 | mesh | Dressing.lua:51 Awning_Round | Awning_Round | 2026-11-30 |
| 72552491405627 | mesh | Dressing.lua:51 Blob_A | Blob_A | 2026-11-30 |
| 124564380826308 | mesh | Dressing.lua:51 Blob_B | Blob_B | 2026-11-30 |
| 125849990105466 | mesh | Dressing.lua:51 Boat | Boat | 2026-11-30 |
| 105787922613595 | mesh | Dressing.lua:51 Bunting_Run | Bunting_Run | 2026-11-30 |
| 112207959939258 | mesh | Dressing.lua:51 Cactus | Cactus | 2026-11-30 |
| 93681793406101 | mesh | Dressing.lua:51 Cloth_Banner | Cloth_Banner | 2026-11-30 |
| 121330721447236 | mesh | Dressing.lua:51 Cone_Tier | Cone_Tier | 2026-11-30 |
| 122188920747478 | mesh | Dressing.lua:51 Critter_Bird | Critter_Bird | 2026-11-30 |
| 80424221253316 | mesh | Dressing.lua:51 Critter_Butterfly | Critter_Butterfly | 2026-11-30 |
| 78260600462091 | mesh | Dressing.lua:51 Critter_Crab | Critter_Crab | 2026-11-30 |
| 136777533804568 | mesh | Dressing.lua:51 Critter_Fish | Critter_Fish | 2026-11-30 |
| 132591961414711 | mesh | Dressing.lua:51 Crystal | Crystal | 2026-11-30 |
| 81127119331992 | mesh | Dressing.lua:51 Dead_Tree | Dead_Tree | 2026-11-30 |
| 108045512172656 | mesh | Dressing.lua:51 Flower_Heads | Flower_Heads | 2026-11-30 |
| 122261159315288 | mesh | Dressing.lua:51 Frond_Fan | Frond_Fan | 2026-11-30 |
| 126657890740470 | mesh | Dressing.lua:51 Hill_Mound | Hill_Mound | 2026-11-30 |
| 70528671683494 | mesh | Dressing.lua:51 Mountain_Flat | Mountain_Flat | 2026-11-30 |
| 74191692920530 | mesh | Dressing.lua:51 Rock_A | Rock_A | 2026-11-30 |
| 95217221642215 | mesh | Dressing.lua:51 Rock_B | Rock_B | 2026-11-30 |
| 137985852487362 | mesh | Dressing.lua:51 Rope_Swag | Rope_Swag | 2026-11-30 |
| 80501467348894 | mesh | Dressing.lua:51 Skull_Panel | Skull_Panel | 2026-11-30 |
| 102827533940657 | mesh | Dressing.lua:51 Trunk_Curve | Trunk_Curve | 2026-11-30 |
| 100258203602094 | mesh | Dressing.lua:51 Tuft | Tuft | 2026-11-30 |
| 84168193748882 | mesh | Dressing.lua:51 Tyre | Tyre | 2026-11-30 |
| 98807698224892 | mesh | Dressing.lua:51 Vine_Hang | Vine_Hang | 2026-11-30 |
| 92224488101946 | mesh | Models.lua:102 Body | Body | 2026-11-30 |
| 71279079027045 | mesh | Models.lua:102 Head | Head | 2026-11-30 |
| 89356882170292 | mesh | Models.lua:102 Sig | Sig | 2026-11-30 |
| 115209948582706 | mesh | Models.lua:107 Body | Body | 2026-11-30 |
| 102715902692307 | mesh | Models.lua:107 Head | Head | 2026-11-30 |
| 73979486925335 | mesh | Models.lua:107 Sig | Sig | 2026-11-30 |
| 96933996456730 | mesh | Models.lua:112 Body | Body | 2026-11-30 |
| 95269204708514 | mesh | Models.lua:112 Head | Head | 2026-11-30 |
| 129470700198120 | mesh | Models.lua:112 Sig | Sig | 2026-11-30 |
| 124930310883753 | mesh | Models.lua:15 Body | Body | 2026-11-26 |
| 111961754367044 | mesh | Models.lua:15 Head | Head | 2026-11-26 |
| 110959131671988 | mesh | Models.lua:15 Sig | Sig | 2026-11-26 |
| 97904801549414 | mesh | Models.lua:156 Body | Body | 2026-11-30 |
| 129858358563130 | mesh | Models.lua:156 FistL | FistL | 2026-11-30 |
| 95487667412256 | mesh | Models.lua:156 FistR | FistR | 2026-11-30 |
| 95712722131788 | mesh | Models.lua:156 Head | Head | 2026-11-30 |
| 119065237486887 | mesh | Models.lua:156 Sig | Sig | 2026-11-30 |
| 102672089166566 | mesh | Models.lua:156 Upper | Upper | 2026-11-30 |
| 123078999255876 | mesh | Models.lua:16 FistL | FistL | 2026-11-26 |
| 109820571392209 | mesh | Models.lua:16 FistR | FistR | 2026-11-26 |
| 70783401987692 | mesh | Models.lua:173 Body | Body | 2026-11-30 |
| 83425138802284 | mesh | Models.lua:173 FistL | FistL | 2026-11-30 |
| 108683312744613 | mesh | Models.lua:173 FistR | FistR | 2026-11-30 |
| 137681048374496 | mesh | Models.lua:173 Head | Head | 2026-11-30 |
| 132022784414858 | mesh | Models.lua:173 LegL | LegL | 2026-11-30 |
| 134731979611588 | mesh | Models.lua:173 LegR | LegR | 2026-11-30 |
| 90828133540284 | mesh | Models.lua:173 Sig | Sig | 2026-11-30 |
| 123510628382511 | mesh | Models.lua:174 Body | Body | 2026-11-30 |
| 76308989703696 | mesh | Models.lua:174 FistL | FistL | 2026-11-30 |
| 88614117289611 | mesh | Models.lua:174 FistR | FistR | 2026-11-30 |
| 120681702255370 | mesh | Models.lua:174 Head | Head | 2026-11-30 |
| 88899194956735 | mesh | Models.lua:174 WingL | WingL | 2026-11-30 |
| 128982894722394 | mesh | Models.lua:174 WingR | WingR | 2026-11-30 |
| 100301985124001 | mesh | Models.lua:175 Body | Body | 2026-11-30 |
| 108713544074392 | mesh | Models.lua:175 FistL | FistL | 2026-11-30 |
| 111165017193122 | mesh | Models.lua:175 FistR | FistR | 2026-11-30 |
| 131305498518755 | mesh | Models.lua:175 Head | Head | 2026-11-30 |
| 82228735951446 | mesh | Models.lua:175 LegL | LegL | 2026-11-30 |
| 138318623002722 | mesh | Models.lua:175 LegR | LegR | 2026-11-30 |
| 122711432777853 | mesh | Models.lua:176 Body | Body | 2026-11-30 |
| 98981819097552 | mesh | Models.lua:176 FistL | FistL | 2026-11-30 |
| 71866576471446 | mesh | Models.lua:176 FistR | FistR | 2026-11-30 |
| 80295565518689 | mesh | Models.lua:176 Head | Head | 2026-11-30 |
| 80909909222452 | mesh | Models.lua:176 LegL | LegL | 2026-11-30 |
| 112573892273444 | mesh | Models.lua:176 LegR | LegR | 2026-11-30 |
| 76667730403162 | mesh | Models.lua:176 Sig | Sig | 2026-11-30 |
| 94236666141616 | mesh | Models.lua:177 Head | Head_Neon | 2026-11-30 |
| 78100433826877 | mesh | Models.lua:178 Body | Body | 2026-11-30 |
| 106488930320715 | mesh | Models.lua:178 FistL | FistL | 2026-11-30 |
| 78903564558818 | mesh | Models.lua:178 FistR | FistR | 2026-11-30 |
| 94627125393776 | mesh | Models.lua:178 Head | Head | 2026-11-30 |
| 108590336982234 | mesh | Models.lua:178 LegL | LegL | 2026-11-30 |
| 109682030919524 | mesh | Models.lua:178 LegR | LegR | 2026-11-30 |
| 134186003100962 | mesh | Models.lua:178 Sig | Sig | 2026-11-30 |
| 79432294543744 | mesh | Models.lua:179 Sig | Sig_Neon | 2026-11-30 |
| 103909620757475 | mesh | Models.lua:180 Body | Body | 2026-11-30 |
| 82494778269164 | mesh | Models.lua:180 FistL | FistL | 2026-11-30 |
| 112587483107523 | mesh | Models.lua:180 FistR | FistR | 2026-11-30 |
| 109570772430694 | mesh | Models.lua:180 Head | Head | 2026-11-30 |
| 107184116197960 | mesh | Models.lua:180 Sig | Sig | 2026-11-30 |
| 82243240822557 | mesh | Models.lua:181 Body | Body | 2026-11-30 |
| 104035439941186 | mesh | Models.lua:181 FistL | FistL | 2026-11-30 |
| 129429862505202 | mesh | Models.lua:181 FistR | FistR | 2026-11-30 |
| 138255757154462 | mesh | Models.lua:181 Head | Head | 2026-11-30 |
| 72703104236225 | mesh | Models.lua:181 TailA | TailA | 2026-11-30 |
| 76898928628226 | mesh | Models.lua:181 TailB | TailB | 2026-11-30 |
| 115956123523043 | mesh | Models.lua:182 Body | Body | 2026-11-30 |
| 86948725632910 | mesh | Models.lua:182 FistL | FistL | 2026-11-30 |
| 83470046721886 | mesh | Models.lua:182 FistR | FistR | 2026-11-30 |
| 94864222987143 | mesh | Models.lua:182 Head | Head | 2026-11-30 |
| 105255181525441 | mesh | Models.lua:182 LegL | LegL | 2026-11-30 |
| 119108083005712 | mesh | Models.lua:182 LegR | LegR | 2026-11-30 |
| 73669913578057 | mesh | Models.lua:182 Sig | Sig | 2026-11-30 |
| 91917123432334 | mesh | Models.lua:183 Body | Body | 2026-11-30 |
| 109627867014603 | mesh | Models.lua:183 FistL | FistL | 2026-11-30 |
| 87347519775837 | mesh | Models.lua:183 FistR | FistR | 2026-11-30 |
| 134419968985545 | mesh | Models.lua:183 Head | Head | 2026-11-30 |
| 99070278641423 | mesh | Models.lua:183 Sig | Sig | 2026-11-30 |
| 140580954059014 | mesh | Models.lua:183 Upper | Upper | 2026-11-30 |
| 106015748167214 | mesh | Models.lua:184 Sig | Sig_Neon | 2026-11-30 |
| 95870419283584 | mesh | Models.lua:185 Body | Body | 2026-11-30 |
| 82530669362605 | mesh | Models.lua:185 FistL | FistL | 2026-11-30 |
| 85419048531935 | mesh | Models.lua:185 FistR | FistR | 2026-11-30 |
| 117018426914268 | mesh | Models.lua:185 Head | Head | 2026-11-30 |
| 87104893221446 | mesh | Models.lua:185 LegL | LegL | 2026-11-30 |
| 135195228018245 | mesh | Models.lua:185 LegR | LegR | 2026-11-30 |
| 112503119738723 | mesh | Models.lua:185 Sig | Sig | 2026-11-30 |
| 121379481629585 | mesh | Models.lua:186 Sig | Sig_Neon | 2026-11-30 |
| 120062524797531 | mesh | Models.lua:188 Body | Body | 2026-11-30 |
| 90815114948831 | mesh | Models.lua:188 FistL | FistL | 2026-11-30 |
| 88982555692955 | mesh | Models.lua:188 FistR | FistR | 2026-11-30 |
| 109868725859340 | mesh | Models.lua:188 Head | Head | 2026-11-30 |
| 94126982473942 | mesh | Models.lua:188 Sig | Sig | 2026-11-30 |
| 91358533230576 | mesh | Models.lua:189 Body | Body_Neon | 2026-11-30 |
| 71212062907219 | mesh | Models.lua:189 Head | Head_Neon | 2026-11-30 |
| 123665137938582 | mesh | Models.lua:203 Body | Body | 2026-11-30 |
| 103889966323524 | mesh | Models.lua:203 FistL | FistL | 2026-11-30 |
| 91466835000050 | mesh | Models.lua:203 FistR | FistR | 2026-11-30 |
| 139877283553474 | mesh | Models.lua:203 Head | Head | 2026-11-30 |
| 96055983283943 | mesh | Models.lua:203 Sig | Sig | 2026-11-30 |
| 115729901776308 | mesh | Models.lua:204 Body | Body | 2026-11-30 |
| 84929418314711 | mesh | Models.lua:204 FistL | FistL | 2026-11-30 |
| 132297359477982 | mesh | Models.lua:204 FistR | FistR | 2026-11-30 |
| 105381328115837 | mesh | Models.lua:204 Head | Head | 2026-11-30 |
| 117233383311725 | mesh | Models.lua:204 Sig | Sig | 2026-11-30 |
| 84973556402931 | mesh | Models.lua:204 WingL | WingL | 2026-11-30 |
| 128384562733195 | mesh | Models.lua:204 WingR | WingR | 2026-11-30 |
| 130577693148627 | mesh | Models.lua:205 Body | Body | 2026-11-30 |
| 71664763270263 | mesh | Models.lua:205 FistL | FistL | 2026-11-30 |
| 113140536506273 | mesh | Models.lua:205 FistR | FistR | 2026-11-30 |
| 106948273064461 | mesh | Models.lua:205 Head | Head | 2026-11-30 |
| 82330695723981 | mesh | Models.lua:205 Legs | Legs | 2026-11-30 |
| 130714799705641 | mesh | Models.lua:205 Sig | Sig | 2026-11-30 |
| 128090164859446 | mesh | Models.lua:206 Body | Body | 2026-11-30 |
| 84648779432190 | mesh | Models.lua:206 FistL | FistL | 2026-11-30 |
| 136955468155103 | mesh | Models.lua:206 FistR | FistR | 2026-11-30 |
| 117176954099836 | mesh | Models.lua:206 Head | Head | 2026-11-30 |
| 109421268995397 | mesh | Models.lua:206 Sig | Sig | 2026-11-30 |
| 74081474024215 | mesh | Models.lua:207 Sig | Sig_Neon | 2026-11-30 |
| 130581833289169 | mesh | Models.lua:208 Body | Body | 2026-11-30 |
| 122435881361975 | mesh | Models.lua:208 FistL | FistL | 2026-11-30 |
| 130211040712834 | mesh | Models.lua:208 FistL2 | FistL2 | 2026-11-30 |
| 126421415799983 | mesh | Models.lua:208 FistR | FistR | 2026-11-30 |
| 71758257403365 | mesh | Models.lua:208 FistR2 | FistR2 | 2026-11-30 |
| 123648589246596 | mesh | Models.lua:208 Head | Head | 2026-11-30 |
| 138516075491594 | mesh | Models.lua:208 Legs | Legs | 2026-11-30 |
| 71750683390703 | mesh | Models.lua:209 Body | Body_Neon | 2026-11-30 |
| 108007682180282 | mesh | Models.lua:209 FistL | FistL_Neon | 2026-11-30 |
| 73926798342141 | mesh | Models.lua:209 FistR | FistR_Neon | 2026-11-30 |
| 105895134630013 | mesh | Models.lua:210 Body | Body | 2026-11-30 |
| 122698266848599 | mesh | Models.lua:210 FistL | FistL | 2026-11-30 |
| 91935959047172 | mesh | Models.lua:210 FistR | FistR | 2026-11-30 |
| 70620393026288 | mesh | Models.lua:210 Head | Head | 2026-11-30 |
| 86450110136555 | mesh | Models.lua:210 Sig | Sig | 2026-11-30 |
| 86303718792734 | mesh | Models.lua:211 Body | Body | 2026-11-30 |
| 94884229598571 | mesh | Models.lua:211 FistL | FistL | 2026-11-30 |
| 128095310032235 | mesh | Models.lua:211 FistR | FistR | 2026-11-30 |
| 108528906986703 | mesh | Models.lua:211 Head | Head | 2026-11-30 |
| 107643683013750 | mesh | Models.lua:211 Sig | Sig | 2026-11-30 |
| 85925832594434 | mesh | Models.lua:212 Body | Body | 2026-11-30 |
| 94171004644193 | mesh | Models.lua:212 FistL | FistL | 2026-11-30 |
| 122295454668610 | mesh | Models.lua:212 FistR | FistR | 2026-11-30 |
| 84939849567647 | mesh | Models.lua:212 Head | Head | 2026-11-30 |
| 103075295311037 | mesh | Models.lua:212 TailA | TailA | 2026-11-30 |
| 97863835572537 | mesh | Models.lua:212 TailB | TailB | 2026-11-30 |
| 104769431816493 | mesh | Models.lua:213 Body | Body | 2026-11-30 |
| 85900952652837 | mesh | Models.lua:213 FistL | FistL | 2026-11-30 |
| 86642852713273 | mesh | Models.lua:213 FistR | FistR | 2026-11-30 |
| 92697065070219 | mesh | Models.lua:213 Head | Head | 2026-11-30 |
| 71014622335608 | mesh | Models.lua:213 LegL | LegL | 2026-11-30 |
| 79503258263978 | mesh | Models.lua:213 LegR | LegR | 2026-11-30 |
| 90235479727593 | mesh | Models.lua:213 Sig | Sig | 2026-11-30 |
| 87471263015955 | mesh | Models.lua:214 Sig | Sig_Neon | 2026-11-30 |
| 97996582203983 | mesh | Models.lua:215 Body | Body | 2026-11-30 |
| 81344549069936 | mesh | Models.lua:215 FistL | FistL | 2026-11-30 |
| 113693992494319 | mesh | Models.lua:215 FistR | FistR | 2026-11-30 |
| 115771331239816 | mesh | Models.lua:215 Head | Head | 2026-11-30 |
| 118401832144654 | mesh | Models.lua:215 WingL | WingL | 2026-11-30 |
| 124422084768142 | mesh | Models.lua:215 WingR | WingR | 2026-11-30 |
| 135395884970596 | mesh | Models.lua:216 WingL_Neon1 | WingL_Neon1 | 2026-11-30 |
| 124609247615574 | mesh | Models.lua:216 WingL_Neon2 | WingL_Neon2 | 2026-11-30 |
| 100084934277980 | mesh | Models.lua:216 WingL_Neon3 | WingL_Neon3 | 2026-11-30 |
| 72345042490262 | mesh | Models.lua:216 WingR_Neon1 | WingR_Neon1 | 2026-11-30 |
| 127899827871034 | mesh | Models.lua:216 WingR_Neon2 | WingR_Neon2 | 2026-11-30 |
| 135791011948300 | mesh | Models.lua:216 WingR_Neon3 | WingR_Neon3 | 2026-11-30 |
| 117388154499656 | mesh | Models.lua:230 Body | Body | 2026-11-30 |
| 113606926093832 | mesh | Models.lua:230 FistL | FistL | 2026-11-30 |
| 121509382670288 | mesh | Models.lua:230 FistR | FistR | 2026-11-30 |
| 124837622509050 | mesh | Models.lua:230 Head | Head | 2026-11-30 |
| 99257662861388 | mesh | Models.lua:230 TailA | TailA | 2026-11-30 |
| 120590617371061 | mesh | Models.lua:230 TailB | TailB | 2026-11-30 |
| 101298125679004 | mesh | Models.lua:231 Body_Neon1 | Body_Neon1 | 2026-11-30 |
| 75589839903496 | mesh | Models.lua:231 Body_Neon2 | Body_Neon2 | 2026-11-30 |
| 121947179715163 | mesh | Models.lua:231 Body_Neon3 | Body_Neon3 | 2026-11-30 |
| 101461495085380 | mesh | Models.lua:231 TailB_Neon1 | TailB_Neon1 | 2026-11-30 |
| 136909673913827 | mesh | Models.lua:231 TailB_Neon2 | TailB_Neon2 | 2026-11-30 |
| 103013811772664 | mesh | Models.lua:232 Body | Body | 2026-11-30 |
| 96412378678465 | mesh | Models.lua:232 FistL | FistL | 2026-11-30 |
| 93961849130942 | mesh | Models.lua:232 FistR | FistR | 2026-11-30 |
| 134990177056952 | mesh | Models.lua:232 Head | Head | 2026-11-30 |
| 96816815843012 | mesh | Models.lua:232 Sig | Sig | 2026-11-30 |
| 77272984550021 | mesh | Models.lua:232 WingL | WingL | 2026-11-30 |
| 122559300124489 | mesh | Models.lua:232 WingR | WingR | 2026-11-30 |
| 135025143449038 | mesh | Models.lua:233 Body | Body_Neon | 2026-11-30 |
| 127222537779196 | mesh | Models.lua:234 Body | Body | 2026-11-30 |
| 134428304852493 | mesh | Models.lua:234 FistL | FistL | 2026-11-30 |
| 95815281565542 | mesh | Models.lua:234 FistR | FistR | 2026-11-30 |
| 109897862437458 | mesh | Models.lua:234 Head | Head | 2026-11-30 |
| 120619710280786 | mesh | Models.lua:234 LegL | LegL | 2026-11-30 |
| 125182107683587 | mesh | Models.lua:234 LegR | LegR | 2026-11-30 |
| 136881213848335 | mesh | Models.lua:234 Sig | Sig | 2026-11-30 |
| 101421071121126 | mesh | Models.lua:235 Body | Body_Neon | 2026-11-30 |
| 82224648991507 | mesh | Models.lua:236 Body | Body | 2026-11-30 |
| 79047595408948 | mesh | Models.lua:236 FistL | FistL | 2026-11-30 |
| 140696146029439 | mesh | Models.lua:236 FistR | FistR | 2026-11-30 |
| 104852687209412 | mesh | Models.lua:236 Head | Head | 2026-11-30 |
| 101770561497567 | mesh | Models.lua:237 Body | Body_Neon | 2026-11-30 |
| 120223265098594 | mesh | Models.lua:237 FistL | FistL_Neon | 2026-11-30 |
| 100225212027024 | mesh | Models.lua:237 FistR | FistR_Neon | 2026-11-30 |
| 140589876693928 | mesh | Models.lua:237 Head | Head_Neon | 2026-11-30 |
| 90620133072130 | mesh | Models.lua:238 Body | Body | 2026-11-30 |
| 125424423020844 | mesh | Models.lua:238 FistL | FistL | 2026-11-30 |
| 133317350606388 | mesh | Models.lua:238 FistR | FistR | 2026-11-30 |
| 130724967217680 | mesh | Models.lua:238 Head | Head | 2026-11-30 |
| 129411637529889 | mesh | Models.lua:238 Upper | Upper | 2026-11-30 |
| 116104010695621 | mesh | Models.lua:239 Body | Body_Neon | 2026-11-30 |
| 111874399602083 | mesh | Models.lua:239 FistL | FistL_Neon | 2026-11-30 |
| 115402149026799 | mesh | Models.lua:239 FistR | FistR_Neon | 2026-11-30 |
| 110754017785272 | mesh | Models.lua:239 Head | Head_Neon | 2026-11-30 |
| 129922502463919 | mesh | Models.lua:240 Body | Body | 2026-11-30 |
| 100457287172034 | mesh | Models.lua:240 FistL | FistL | 2026-11-30 |
| 78794742746613 | mesh | Models.lua:240 FistR | FistR | 2026-11-30 |
| 93383202811213 | mesh | Models.lua:240 Head | Head | 2026-11-30 |
| 110961610532663 | mesh | Models.lua:240 Sig | Sig | 2026-11-30 |
| 133811880057720 | mesh | Models.lua:241 Sig | Sig_Neon | 2026-11-30 |
| 84472635337750 | mesh | Models.lua:242 Body | Body | 2026-11-30 |
| 99021873753822 | mesh | Models.lua:242 FistL | FistL | 2026-11-30 |
| 83769455481487 | mesh | Models.lua:242 FistR | FistR | 2026-11-30 |
| 93375835068907 | mesh | Models.lua:242 Head | Head | 2026-11-30 |
| 112495950639712 | mesh | Models.lua:242 Legs | Legs | 2026-11-30 |
| 114086203161059 | mesh | Models.lua:242 Sig | Sig | 2026-11-30 |
| 77954139406700 | mesh | Models.lua:243 Head | Head_Neon | 2026-11-30 |
| 90373738305154 | mesh | Models.lua:244 Body | Body | 2026-11-30 |
| 82848635730400 | mesh | Models.lua:244 FistL | FistL | 2026-11-30 |
| 79473566143390 | mesh | Models.lua:244 FistR | FistR | 2026-11-30 |
| 122411776177789 | mesh | Models.lua:244 Head | Head | 2026-11-30 |
| 84369527089149 | mesh | Models.lua:244 TailA | TailA | 2026-11-30 |
| 123278424470198 | mesh | Models.lua:244 TailB | TailB | 2026-11-30 |
| 118995305252377 | mesh | Models.lua:245 Body | Body_Neon | 2026-11-30 |
| 130522502068881 | mesh | Models.lua:245 TailA | TailA_Neon | 2026-11-30 |
| 75563066164577 | mesh | Models.lua:245 TailB | TailB_Neon | 2026-11-30 |
| 107295347089218 | mesh | Models.lua:246 Body | Body | 2026-11-30 |
| 77531104099266 | mesh | Models.lua:246 FistL | FistL | 2026-11-30 |
| 79389359748527 | mesh | Models.lua:246 FistR | FistR | 2026-11-30 |
| 71351416741660 | mesh | Models.lua:246 Head | Head | 2026-11-30 |
| 102671441682063 | mesh | Models.lua:246 Upper | Upper | 2026-11-30 |
| 96956470572582 | mesh | Models.lua:247 Upper | Upper_Neon | 2026-11-30 |
| 103136247501881 | mesh | Models.lua:248 Body | Body | 2026-11-30 |
| 106233632191834 | mesh | Models.lua:248 FistL | FistL | 2026-11-30 |
| 78037307601170 | mesh | Models.lua:248 FistR | FistR | 2026-11-30 |
| 114179974934949 | mesh | Models.lua:248 Head | Head | 2026-11-30 |
| 106695423247951 | mesh | Models.lua:248 LegL | LegL | 2026-11-30 |
| 84507923080879 | mesh | Models.lua:248 LegR | LegR | 2026-11-30 |
| 91151113761354 | mesh | Models.lua:248 Sig | Sig | 2026-11-30 |
| 111975625689850 | mesh | Models.lua:249 Body | Body_Neon | 2026-11-30 |
| 117984139129743 | mesh | Models.lua:249 Head | Head_Neon | 2026-11-30 |
| 98812445471240 | mesh | Models.lua:253 meshId | Body | 2026-11-30 |
| 121316088414700 | mesh | Models.lua:257 B | CashPile_B | 2026-11-30 |
| 95367516286614 | mesh | Models.lua:257 M | CashPile_M | 2026-11-30 |
| 108300744517076 | mesh | Models.lua:257 S | CashPile_S | 2026-11-30 |
| 139462328244535 | mesh | Models.lua:27 Body | Body | 2026-11-30 |
| 107125250497941 | mesh | Models.lua:27 FistL | FistL | 2026-11-30 |
| 127157850901948 | mesh | Models.lua:27 FistR | FistR | 2026-11-30 |
| 106148839740963 | mesh | Models.lua:27 Head | Head | 2026-11-30 |
| 121340283922113 | mesh | Models.lua:27 TailA | TailA | 2026-11-30 |
| 111706084534539 | mesh | Models.lua:27 TailB | TailB | 2026-11-30 |
| 81601070748932 | mesh | Models.lua:36 Body | Body | 2026-11-30 |
| 85775880347079 | mesh | Models.lua:36 FistL | FistL | 2026-11-30 |
| 95636257907718 | mesh | Models.lua:36 FistR | FistR | 2026-11-30 |
| 139630255700387 | mesh | Models.lua:36 Head | Head | 2026-11-30 |
| 76333994880893 | mesh | Models.lua:36 Upper | Upper | 2026-11-30 |
| 124957167224235 | mesh | Models.lua:45 Body | Body | 2026-11-30 |
| 79266231652762 | mesh | Models.lua:45 FistL | FistL | 2026-11-30 |
| 89492829619253 | mesh | Models.lua:45 FistR | FistR | 2026-11-30 |
| 136939538977008 | mesh | Models.lua:45 Head | Head | 2026-11-30 |
| 103282921017611 | mesh | Models.lua:54 Body | Body | 2026-11-30 |
| 126755404454839 | mesh | Models.lua:54 FistL | FistL | 2026-11-30 |
| 98347028593174 | mesh | Models.lua:54 FistR | FistR | 2026-11-30 |
| 136161042446211 | mesh | Models.lua:54 Head | Head | 2026-11-30 |
| 125370730709848 | mesh | Models.lua:54 TailA | TailA | 2026-11-30 |
| 85125809869888 | mesh | Models.lua:54 TailB | TailB | 2026-11-30 |
| 114398831775686 | mesh | Models.lua:63 Body | Body | 2026-11-30 |
| 83497953623611 | mesh | Models.lua:63 FistL | FistL | 2026-11-30 |
| 73227556953251 | mesh | Models.lua:63 FistR | FistR | 2026-11-30 |
| 134528919090279 | mesh | Models.lua:63 Head | Head | 2026-11-30 |
| 138718432503553 | mesh | Models.lua:63 Sig | Sig | 2026-11-30 |
| 76241603600658 | mesh | Models.lua:73 GloveL | GloveL | 2026-11-26 |
| 110446020050450 | mesh | Models.lua:73 GloveR | GloveR | 2026-11-26 |
| 122415170450804 | mesh | Models.lua:82 Body | Body | 2026-11-30 |
| 125936436606170 | mesh | Models.lua:82 FistL | FistL | 2026-11-30 |
| 70722866820215 | mesh | Models.lua:82 FistR | FistR | 2026-11-30 |
| 132497335633110 | mesh | Models.lua:82 Head | Head | 2026-11-30 |
| 92571737693699 | mesh | Models.lua:87 Body | Body | 2026-11-30 |
| 108345314963899 | mesh | Models.lua:87 Head | Head | 2026-11-30 |
| 101784295387716 | mesh | Models.lua:87 WingL | WingL | 2026-11-30 |
| 105129943036275 | mesh | Models.lua:87 WingR | WingR | 2026-11-30 |
| 125370083693252 | mesh | Models.lua:92 Body | Body | 2026-11-30 |
| 123780440118840 | mesh | Models.lua:92 Head | Head | 2026-11-30 |
| 105926974146419 | mesh | Models.lua:92 Sig | Sig | 2026-11-30 |
| 128841078467695 | mesh | Models.lua:92 SigFlame | SigFlame | 2026-11-30 |
| 116202191237696 | mesh | Models.lua:97 Body | Body | 2026-11-30 |
| 117401308635711 | mesh | Models.lua:97 FistL | FistL | 2026-11-30 |
| 134315174224866 | mesh | Models.lua:97 FistR | FistR | 2026-11-30 |
| 105372465878995 | mesh | Models.lua:97 Head | Head | 2026-11-30 |
| 134477908898214 | texture | Models.lua:103 textureId | base_color_texture | 2026-11-30 |
| 103226395799509 | texture | Models.lua:108 textureId | base_color_texture | 2026-11-30 |
| 72727880585185 | texture | Models.lua:113 textureId | base_color_texture | 2026-11-30 |
| 112007040486909 | texture | Models.lua:157 textureId | base_color_texture | 2026-11-30 |
| 89695215380874 | texture | Models.lua:167 ATLAS | base_color_texture | 2026-11-30 |
| 116542096217311 | texture | Models.lua:19 textureId; Models.lua:74 textureId | base_color_texture | 2026-11-26 |
| 107484821578647 | texture | Models.lua:197 ATLAS; Models.lua:257 textureId | base_color_texture | 2026-11-30 |
| 110086974207422 | texture | Models.lua:224 ATLAS | base_color_texture | 2026-11-30 |
| 122945619682059 | texture | Models.lua:253 textureId | base_color_texture | 2026-11-30 |
| 87329495141565 | texture | Models.lua:28 textureId | base_color_texture | 2026-11-30 |
| 117996341077751 | texture | Models.lua:37 textureId | base_color_texture | 2026-11-30 |
| 74068602503142 | texture | Models.lua:46 textureId | base_color_texture | 2026-11-30 |
| 82275866413034 | texture | Models.lua:55 textureId | base_color_texture | 2026-11-30 |
| 118160884059699 | texture | Models.lua:64 textureId | base_color_texture | 2026-11-30 |
| 120943394916077 | texture | Models.lua:83 textureId | base_color_texture | 2026-11-30 |
| 87270915018092 | texture | Models.lua:88 textureId | base_color_texture | 2026-11-30 |
| 130118476150359 | texture | Models.lua:93 textureId | base_color_texture | 2026-11-30 |
| 73137128168240 | texture | Models.lua:98 textureId | base_color_texture | 2026-11-30 |
| 70915382854444 | texture | Tokens.lua:188 uiTileId | HFB Stud UI Overlay 64 | 2026-11-26 |
| 106741057264448 | texture | Tokens.lua:189 worldColorMapId | HFB Stud Color 256 | 2026-11-26 |
| 106077758301166 | texture | Tokens.lua:190 worldNormalMapId | HFB Stud Normal 256 | 2026-11-26 |
| 95643445290942 | texture | Tokens.lua:191 worldNormalMapFlippedId | HFB Stud Normal Flipped 256 | 2026-11-26 |
| 106124900748892 | texture | Tokens.lua:192 worldRoughMapId | HFB Stud Rough 256 | 2026-11-26 |
| 134322499090979 | texture | Tokens.lua:193 worldColorBakedMapId | HFB Stud Color Baked 256 | 2026-11-26 |
| 77818183561978 | image | Icons.lua:101 crown | HFB icon crown | 2026-11-29 |
| 121132976532787 | image | Icons.lua:102 chestClosed | HFB icon chestClosed | 2026-11-29 |
| 101414578839845 | image | Icons.lua:103 chestOpen | HFB icon chestOpen | 2026-11-29 |
| 127656041440349 | image | Icons.lua:104 rewards | HFB icon rewards | 2026-11-29 |
| 102489994496127 | image | Icons.lua:105 group | HFB icon group | 2026-11-29 |
| 92923869931160 | image | Icons.lua:106 invite | HFB icon invite | 2026-11-29 |
| 120468093364434 | image | Icons.lua:107 counter | HFB icon counter | 2026-11-29 |
| 100177052578868 | image | Icons.lua:108 bossBag | HFB icon bossBag | 2026-11-29 |
| 82071932816615 | image | Icons.lua:11 power | HFB icon power | 2026-11-26 |
| 126151825903225 | image | Icons.lua:12 cash | HFB icon cash | 2026-11-26 |
| 125546664966908 | image | Icons.lua:13 punchStrength | HFB icon punchStrength | 2026-11-26 |
| 104952071993793 | image | Icons.lua:14 punchSpeed | HFB icon punchSpeed | 2026-11-26 |
| 96504042106611 | image | Icons.lua:15 spinTicket | HFB icon spinTicket | 2026-11-26 |
| 119057200600744 | image | Icons.lua:16 heart | HFB icon heart | 2026-11-26 |
| 108800188745526 | image | Icons.lua:17 heartLost | HFB icon heartLost | 2026-11-26 |
| 135891431610914 | image | Icons.lua:18 rebirthStar | HFB icon rebirthStar | 2026-11-26 |
| 118747318102429 | image | Icons.lua:20 hussGlove | HFB icon hussGlove | 2026-11-26 |
| 116721983549020 | image | Icons.lua:21 shop | HFB icon shop | 2026-11-26 |
| 139930723470300 | image | Icons.lua:22 rebirth | HFB icon rebirth | 2026-11-26 |
| 136198210679466 | image | Icons.lua:23 upgrade | HFB icon upgrade | 2026-11-26 |
| 107472873534686 | image | Icons.lua:24 pickUp | HFB icon pickUp | 2026-11-26 |
| 94275799823338 | image | Icons.lua:25 place | HFB icon place | 2026-11-26 |
| 75424280607118 | image | Icons.lua:26 grab | HFB icon grab | 2026-11-26 |
| 95490131328337 | image | Icons.lua:28 swap | HFB icon swap | 2026-11-26 |
| 71249295797054 | image | Icons.lua:29 run | HFB icon run | 2026-11-26 |
| 138349905212979 | image | Icons.lua:30 done | HFB icon done | 2026-11-26 |
| 124286286375967 | image | Icons.lua:31 settings | HFB icon settings | 2026-11-26 |
| 134157430540930 | image | Icons.lua:32 music | HFB icon music | 2026-11-26 |
| 140238127360913 | image | Icons.lua:33 effects | HFB icon effects | 2026-11-26 |
| 104421072154107 | image | Icons.lua:34 bagPanel | HFB icon bagPanel | 2026-11-26 |
| 99361683185175 | image | Icons.lua:35 luckySpin | HFB icon luckySpin | 2026-11-26 |
| 100307652968977 | image | Icons.lua:36 firstArrow | HFB icon firstArrow | 2026-11-26 |
| 138024492390632 | image | Icons.lua:37 pointerArrow | HFB icon pointerArrow | 2026-11-26 |
| 105282164389938 | image | Icons.lua:38 bossBeaten | HFB icon bossBeaten | 2026-11-26 |
| 74986762936208 | image | Icons.lua:40 locked | HFB icon locked | 2026-11-26 |
| 90427216800712 | image | Icons.lua:41 timer | HFB icon timer | 2026-11-26 |
| 101042558997044 | image | Icons.lua:42 hazard | HFB icon hazard | 2026-11-26 |
| 79487562487117 | image | Icons.lua:43 nearImpossible | HFB icon nearImpossible | 2026-11-26 |
| 121966438590143 | image | Icons.lua:44 offlineEarnings | HFB icon offlineEarnings | 2026-11-26 |
| 123310103253095 | image | Icons.lua:45 deliveryCrate | HFB icon deliveryCrate | 2026-11-26 |
| 76894666508647 | image | Icons.lua:47 zone1 | HFB icon zone1 | 2026-11-26 |
| 127703203806453 | image | Icons.lua:48 zone2 | HFB icon zone2 | 2026-11-26 |
| 94282983023579 | image | Icons.lua:49 zone3 | HFB icon zone3 | 2026-11-26 |
| 80652271733611 | image | Icons.lua:50 zone4 | HFB icon zone4 | 2026-11-26 |
| 84739132931779 | image | Icons.lua:51 zone5 | HFB icon zone5 | 2026-11-26 |
| 109110102742892 | image | Icons.lua:52 zone6 | HFB icon zone6 | 2026-11-26 |
| 138194846781544 | image | Icons.lua:54 autoPunch | HFB icon autoPunch | 2026-11-26 |
| 104250534482294 | image | Icons.lua:55 perfectAutoPunch | HFB icon perfectAutoPunch | 2026-11-26 |
| 77865582015880 | image | Icons.lua:58 autoCollect | Game Pass Icon **User ixClassic** | 2026-12-01 |
| 130777104391363 | image | Icons.lua:60 power2x | HFB icon power2x | 2026-11-26 |
| 88019184782182 | image | Icons.lua:61 cash2x | HFB icon cash2x | 2026-11-26 |
| 98348462521276 | image | Icons.lua:62 fastCarry | HFB icon fastCarry | 2026-11-26 |
| 133354880442454 | image | Icons.lua:63 extraSpots | HFB icon extraSpots | 2026-11-26 |
| 139800779542807 | image | Icons.lua:64 starterPack | HFB icon starterPack | 2026-11-26 |
| 117149089084348 | image | Icons.lua:65 cashPackSmall | HFB icon cashPackSmall | 2026-11-26 |
| 105323927285557 | image | Icons.lua:66 cashPackMedium | HFB icon cashPackMedium | 2026-11-26 |
| 138053984030623 | image | Icons.lua:67 cashPackLarge | HFB icon cashPackLarge | 2026-11-26 |
| 138001964813033 | image | Icons.lua:68 cashPackHuge | HFB icon cashPackHuge | 2026-11-26 |
| 134991103228967 | image | Icons.lua:69 spin1 | HFB icon spin1 | 2026-11-26 |
| 104906166296444 | image | Icons.lua:70 spin3 | HFB icon spin3 | 2026-11-26 |
| 118178266570645 | image | Icons.lua:71 spin10 | HFB icon spin10 | 2026-11-26 |
| 126143243315634 | image | Icons.lua:73 portraitZ1T1 | HFB Portrait Chomp Frog | 2026-11-26 |
| 88124053544007 | image | Icons.lua:74 portraitZ2T2 | HFB Portrait Snap Scorpion | 2026-11-26 |
| 87170047847650 | image | Icons.lua:75 portraitZ3T3 | HFB Portrait Bit Shark | 2026-11-26 |
| 85681916312676 | image | Icons.lua:76 portraitZ4T4 | HFB Portrait Frost Byte | 2026-11-26 |
| 137706149120103 | image | Icons.lua:77 portraitZ5T5 | HFB Portrait Ember Drake | 2026-11-26 |
| 72871339135327 | image | Icons.lua:78 portraitZ6T6 | HFB Portrait Star Golem | 2026-11-26 |
| 110849410048143 | image | Icons.lua:79 portraitZ1T0 | HFB portrait z1_t0 | 2026-11-29 |
| 124252892826132 | image | Icons.lua:82 pet_power | HFB portrait pet_power | 2026-11-29 |
| 93904547849772 | image | Icons.lua:83 pet_cash | HFB portrait pet_cash | 2026-11-29 |
| 110009438294306 | image | Icons.lua:84 pet_zoom | HFB portrait pet_zoom | 2026-11-29 |
| 75983659219563 | image | Icons.lua:85 pet_brawler | HFB portrait pet_brawler | 2026-11-29 |
| 83566481716848 | image | Icons.lua:86 pet_guard | HFB portrait pet_guard | 2026-11-29 |
| 80851978813097 | image | Icons.lua:87 pet_focus | HFB portrait pet_focus | 2026-11-29 |
| 98768165853388 | image | Icons.lua:88 pet_vault | HFB portrait pet_vault | 2026-11-29 |
| 77162024803312 | image | Icons.lua:91 pets | HFB icon pets | 2026-11-29 |
| 123560501292743 | image | Icons.lua:92 focus | HFB icon focus | 2026-11-29 |
| 80648637544233 | image | Icons.lua:93 vault | HFB icon vault | 2026-11-29 |
| 84177955170396 | image | Icons.lua:94 mult | HFB icon mult | 2026-11-29 |
| 95597180108642 | image | Icons.lua:95 event | HFB icon event | 2026-11-29 |
| 139440713509599 | image | Icons.lua:96 titan | HFB icon titan | 2026-11-29 |
| 72822956508440 | image | Icons.lua:97 rareRush | HFB icon rareRush | 2026-11-29 |
| 85557599926728 | animation | Models.lua:119 bigThird | HFB BigThird R15 | 2026-11-26 |
| 104908826483350 | animation | Models.lua:119 carryHold | HFB_CarryHold_R15 | 2026-11-26 |
| 134871997175385 | animation | Models.lua:119 flinch | HFB_Flinch_R15 | 2026-11-26 |
| 107079293119205 | animation | Models.lua:119 jab3 | HFB Jab3 R15 | 2026-11-26 |
| 128104978695493 | animation | Models.lua:119 knockdown | HFB_Knockdown_R15 | 2026-11-26 |
| 105520069391796 | animation | Models.lua:119 stun | HFB_Stun_R15 | 2026-11-26 |
| 112874224987934 | animation | Models.lua:120 bigThird | HFB BigThird R6 | 2026-11-26 |
| 115818486780894 | animation | Models.lua:120 carryHold | HFB_CarryHold_R6 | 2026-11-26 |
| 115934676015982 | animation | Models.lua:120 flinch | HFB_Flinch_R6 | 2026-11-26 |
| 131510122151794 | animation | Models.lua:120 jab3 | HFB Jab3 R6 | 2026-11-26 |
| 77300258469560 | animation | Models.lua:120 knockdown | HFB_Knockdown_R6 | 2026-11-26 |
| 135578946454442 | animation | Models.lua:120 stun | HFB_Stun_R6 | 2026-11-26 |
