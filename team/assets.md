# Huss for Bosses: assets

Every asset uploaded to Roblox, all **owned by the group Huss for Bosses (432262304)**. Uploads covered by the
approval: the build plan's "Asset list" only. Record the file, the id, who uploaded it, the date, and where it is
used (the skin table key). Ids go into `src/ReplicatedStorage/Skins/brickbrawl/` (Icons, Sounds, Models), never
anywhere else in `src/`.

| Kind | Source file | Asset id | Skin key | Uploaded by, date | Checked (loads, length, moderation) |
|---|---|---|---|---|---|
| Audio | `assets-src/audio/f_group1_no_breath.wav` (HFB Burst Voice F) | 127740860120528 | `Sounds.burstVoice` | main session (Creator Hub, Chrome), 2026-11-25 | listed under the group; **loads** (PreloadAsync Success, Studio edit + play 2026-11-25), TimeLength 0.5940 s (= local file); probe: loud parts at 0.004 / 0.237 / 0.418 s (`verification/m1-13-audio.md`); moderation state not visible to agents |
| Audio | `assets-src/audio/a_huss4_full_levelled.wav` (HFB Single Huss 02A) | 133382295573645 | `Sounds.singleHuss[1]` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.2390 s |
| Audio | `assets-src/audio/a_huss1.wav` (HFB Single Huss 01A) | 87792871818595 | `Sounds.singleHuss[2]` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.2400 s |
| Audio | `standin/standin_thud_bag1_1.wav` | 100565015513028 | `Sounds.thud.bag1[1]` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.1505 s |
| Audio | `standin/standin_thud_bag1_2.wav` | 108906304686894 | `Sounds.thud.bag1[2]` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.1506 s |
| Audio | `standin/standin_thud_bag1_3.wav` | 131000564218509 | `Sounds.thud.bag1[3]` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.1412 s |
| Audio | `standin/standin_swish.wav` | 120181524699792 | `Sounds.swish` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.2145 s |
| Audio | `standin/standin_sting.wav` | 92977560674627 | `Sounds.sting` | main session, 2026-11-25 | listed; **loads** (PreloadAsync Success, 2026-11-25), TimeLength 0.4000 s |
| Image | `assets-src/stud/stud-color-256.png` (HFB Stud Color 256) | 106741057264448 (decal upload; Image id) | `Tokens.stud.worldColorMapId` | main session, 2026-11-25 | listed under the group; load owed |
| Image | `assets-src/stud/stud-normal-256.png` | 106077758301166 (decal 89960411556173) | `Tokens.stud.worldNormalMapId` | main session, 2026-11-25 | listed; load owed |
| Image | `assets-src/stud/stud-normal-flipped-256.png` | 95643445290942 | `Tokens.stud.worldNormalMapFlippedId` | main session, 2026-11-25 | listed; load owed |
| Image | `assets-src/stud/stud-rough-256.png` | 106124900748892 | `Tokens.stud.worldRoughMapId` | main session, 2026-11-25 | listed; load owed |
| Image | `assets-src/stud/stud-ui-overlay-64.png` | 70915382854444 | `Tokens.stud.uiTileId` | main session, 2026-11-25 | listed; load owed |

Outside the list, for the record: the first group icon, uploaded by the main session on 2026-11-25 at the
manager's request (`pack/approval.md`).

Note: the Creator Hub lists new uploads after a lag of up to ~2 minutes; decal uploads make an Image asset with its own id, and the Image id is the one used.
| Animation | `ServerStorage.HFB_Clips` Jab3_R15 (HFB Jab3 R15) | 107079293119205 | `Models.clips.jab3` | main session (Studio, Save to Roblox, creator the group), 2026-11-25 | read back via KeyframeSequenceProvider: length 0.621, Hit at 0/0.213/0.401 |
| Animation | BigThird_R15 (HFB BigThird R15) | 85557599926728 | `Models.clips.bigThird` | main session, 2026-11-25 | read back: length 0.330, Hit at 0.080 (starts 0.08 s before beat 3) |
| Animation | Jab3_R6 (HFB Jab3 R6) | 131510122151794 | `Models.clipsR6.jab3` | main session, 2026-11-25 | read back: length 0.621, Hit at 0/0.213/0.401 |
| Animation | BigThird_R6 (HFB BigThird R6) | 112874224987934 | `Models.clipsR6.bigThird` | main session, 2026-11-25 | read back: length 0.330, Hit at 0.080 |
| Mesh x5 | `assets-src/models/z1_t1_atlas.fbx` (Studio 3D importer, creator the group) | Body 124930310883753, Head 111961754367044, Sig 110959131671988, FistL 123078999255876, FistR 109820571392209 | `Models.creatures.z1_t1.groups` (wired M1-17) | main session, 2026-11-25 | imported into `ServerStorage.BossScratch`; SetupBosses PASS 0 failed on them |
| Image | atlas texture uploaded by the importer with the FBX | 116542096217311 | `Models.creatures.z1_t1.textureId`, `Models.gloves.textureId` | importer, 2026-11-25 | texel read-back exact (cream 236,207,151); the grey-green was the MeshPart Color tint (default grey), fixed in SetupBosses/SetupGloves (white), M1-17 |
| Mesh x2 | `assets-src/models/gloves_atlas.fbx` | GloveL 76241603600658, GloveR 110446020050450 | `Models.gloves.groups` (wired M1-17) | main session, 2026-11-25 | in BossScratch; SetupGloves PASS 0 failed |
| Mesh x23 | `assets-src/models/z1_t1_perrole.fbx` | see the model in `ServerStorage.BossScratchPerRole` | for the B4 comparison only | main session, 2026-11-25 | imported; not wired |

## Passes and developer products (M2-00, main session in Chrome, 2026-11-25, the manager's yes in chat)
Created under the group's game (universe 10779089797), on sale at the brief's prices, no images yet (UI kit board 04 later), free trials off, managed pricing off. Code key -> id goes into `Config.Shop` (M2-01 / M2-18).

| Key | Name | R$ | Id |
|---|---|---|---|
| pass_auto_punch | Auto Punch | 249 | 2099520308 |
| pass_perfect_auto_punch | Perfect Auto Punch | 399 | 2099490208 |
| pass_2x_power | 2x Power | 349 | 2100054256 |
| pass_2x_cash | 2x Cash | 349 | 2099214230 |
| pass_fast_carry | Fast Carry | 149 | 2099688287 |
| pass_long_lock | Long Lock | 199 | 2100348165 |
| pass_extra_spots | Extra Spots | 249 | 2098776390 |
| pass_quick_hands | Quick Hands | 199 | 2101224215 |
| pass_iron_grip | Iron Grip | 299 | 2101823523 |
| pass_starter_pack | Starter Pack | 99 | 2099874270 |
| pass_auto_collect | Auto Collect | 99 | 2105488880 (icon image 77865582015880; created 2026-12-01 by the main session through the Creator Dashboard in Chrome; ON SALE at 99 since 2026-12-01 (ACP-DASH-2); was off sale until the release put it on sale; requirements/auto-collect-pass.md) |
| product_cash_small | Small Cash Pack | 29 | 3736423996 |
| product_cash_medium | Medium Cash Pack | 79 | 3736424184 |
| product_cash_large | Large Cash Pack | 199 | 3736424519 |
| product_cash_huge | Huge Cash Pack | 399 | 3736424302 |
| product_spin_1 | Lucky Boss Spin x1 | 49 | 3736424361 |
| product_spin_3 | Lucky Boss Spin x3 | 129 | 3736424608 |
| product_spin_10 | Lucky Boss Spin x10 | 399 | 3736424705 |
| product_instant_shield | Instant Shield | 19 | 3736424920 |
| product_shield_breaker | Shield Breaker | 39 | 3736425030 |

Server size (Maximum Visitor Count) set to 8 on place 139279056607944, read back after reload (M2-00).
| Image | `assets-src/stud/stud-color-baked-256.png` (HFB Stud Color Baked 256) | 134322499090979 (decal 95970853589864) | `Tokens.stud.worldColorBakedMapId` | main session (Creator Hub, Chrome), 2026-11-25 | group-owned, AssetTypeId 1 read back; PreloadAsync Failure right after upload (moderation likely pending); re-check before SetupStud |

## M2 imports and clips (main session, 2026-11-26)
| Kind | Source | Asset id | Skin key | Check |
|---|---|---|---|---|
| Image | `assets-src/models/boss-atlas.png` (HFB Boss Atlas M2, decal 97710172015828) | 108529045034445 | `Models.creatures.z2_t2..z6_t6.textureId` | group-owned, AssetTypeId 1; z1_t1 and gloves keep 116542096217311 (cells appended only) |
| Mesh x6 | `z2_t2_atlas.fbx` (Studio 3D importer, Last Imported preset, creator group) | Body 74817454597379, Head 81369259691429, FistL 137359375338333, FistR 107533493934104, TailA 84620791590064, TailB 109535509730296 | `creatures.z2_t2.groups` | models in `ServerStorage.BossScratch`; importer also uploaded its own atlas copy 74236253437666 (unused) |
| Mesh x5 | `z3_t3_atlas.fbx` | Body 130134962728242, Upper 93691925897161, Head 91170633650555, FistL 109655917514539, FistR 140550747084067 | `creatures.z3_t3.groups` | atlas copy 124639306128139 unused |
| Mesh x4 | `z4_t4_atlas.fbx` | Body 134595472358355, Head 117536241681869, FistL 110499296221904, FistR 118331184554897 | `creatures.z4_t4.groups` | atlas copy 89153673523900 unused |
| Mesh x6 | `z5_t5_atlas.fbx` | Body 131367176709138, Head 133730452918557, FistL 103833278107785, FistR 89968252463982, TailA 75606567259717, TailB 102741818269993 | `creatures.z5_t5.groups` | atlas copy 100672977156898 unused |
| Mesh x5 | `z6_t6_atlas.fbx` | Body 108321898599938, Head 103511935236798, FistL 112321661796987, FistR 134367753968255, Sig 104123716997259 | `creatures.z6_t6.groups` | atlas copy 121624406734270 unused |
| Animation x10 | `ServerStorage.HFB_Clips` (BuildClips2), Explorer Save to Roblox, creator group | Flinch R15 134871997175385 / R6 115934676015982; CarryHold 104908826483350 / 115818486780894; StealLift 98967342912981 / 112279758563479; Knockdown 128104978695493 / 77300258469560; Stun 105520069391796 / 135578946454442 | `Models.clips.*`, `Models.clipsR6.*` | all AssetTypeId 24, group 432262304 (GetProductInfo) |

## M2-24 fix-pass re-import (main session, 2026-11-26) — supersedes the z2..z6 rows above
| Kind | Source | Asset id | Skin key |
|---|---|---|---|
| Image | `boss-atlas.png` (HFB Boss Atlas M2b, decal 89243250183815) | 131662969906561 | `creatures.z2_t2..z6_t6.textureId` |
| Mesh | z2_t2_atlas.fbx | Body 86635252190823, Head 92480351659598, FistL 110304413948016, FistR 76594033350875, TailA 84620791590064, TailB 109535509730296 | `creatures.z2_t2.groups` |
| Mesh | z3_t3_atlas.fbx | Body 72958695042638, Upper 120223582736801, Head 101148513208139, FistL 119929680357524, FistR 99980588152630 | `creatures.z3_t3.groups` |
| Mesh | z4_t4_atlas.fbx | Body 121945055273244, Head 116859351158815, FistL 72856501334740, FistR 87415690784851 | `creatures.z4_t4.groups` |
| Mesh | z5_t5_atlas.fbx | Body 105363820205535, Head 73984879618041, FistL 127795680987940, FistR 75544402492491, TailA 81054688719818, TailB 91636845515290 | `creatures.z5_t5.groups` |
| Mesh | z6_t6_atlas.fbx | Body 80783494035999, Head 118805192049060, FistL 87353624750499, FistR 120847069623083, Sig 104123716997259 | `creatures.z6_t6.groups` |

## M3-35 icons and portraits (main session, 2026-11-26)
| Kind | Source | Asset id | Skin key | Uploaded | Checked |
|---|---|---|---|---|---|
| Image | `assets-src/icons/...` (HFB icon autoPunch) | 138194846781544 (decal 127619644097214) | `Icons.autoPunch` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon bagPanel) | 104421072154107 (decal 128954154404001) | `Icons.bagPanel` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon bossBeaten) | 105282164389938 (decal 76149615167984) | `Icons.bossBeaten` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon cash) | 126151825903225 (decal 134833070251151) | `Icons.cash` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon cash2x) | 88019184782182 (decal 109954504651287) | `Icons.cash2x` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon cashPackHuge) | 138001964813033 (decal 96277097220129) | `Icons.cashPackHuge` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon cashPackLarge) | 138053984030623 (decal 115153435527620) | `Icons.cashPackLarge` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon cashPackMedium) | 105323927285557 (decal 100599149918435) | `Icons.cashPackMedium` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon cashPackSmall) | 117149089084348 (decal 82612026321462) | `Icons.cashPackSmall` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon deliveryCrate) | 123310103253095 (decal 131935866922463) | `Icons.deliveryCrate` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon done) | 138349905212979 (decal 123426759952850) | `Icons.done` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon effects) | 140238127360913 (decal 105790925022621) | `Icons.effects` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon extraSpots) | 133354880442454 (decal 108083229080885) | `Icons.extraSpots` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon fastCarry) | 98348462521276 (decal 140256022454794) | `Icons.fastCarry` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon firstArrow) | 100307652968977 (decal 96259368473865) | `Icons.firstArrow` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon grab) | 75424280607118 (decal 97083116735217) | `Icons.grab` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon hazard) | 101042558997044 (decal 134206549188537) | `Icons.hazard` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon heart) | 119057200600744 (decal 104611876016763) | `Icons.heart` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon heartLost) | 108800188745526 (decal 111268545987814) | `Icons.heartLost` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon hussGlove) | 118747318102429 (decal 70845457254514) | `Icons.hussGlove` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon instantShield) | 87972976499165 (decal 102650281082490) | `Icons.instantShield` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon ironGrip) | 108985595336674 (decal 121246717714650) | `Icons.ironGrip` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon lockShield) | 121536416738414 (decal 90076440425378) | `Icons.lockShield` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon locked) | 74986762936208 (decal 138651549865728) | `Icons.locked` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon longLock) | 94154770168559 (decal 119239230161954) | `Icons.longLock` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon luckySpin) | 99361683185175 (decal 97826149426937) | `Icons.luckySpin` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon music) | 134157430540930 (decal 111067999987983) | `Icons.music` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon nearImpossible) | 79487562487117 (decal 107539471589324) | `Icons.nearImpossible` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon offlineEarnings) | 121966438590143 (decal 136025903568365) | `Icons.offlineEarnings` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon perfectAutoPunch) | 104250534482294 (decal 123160282239083) | `Icons.perfectAutoPunch` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon pickUp) | 107472873534686 (decal 85711958742715) | `Icons.pickUp` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon place) | 94275799823338 (decal 109026476983396) | `Icons.place` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon pointerArrow) | 138024492390632 (decal 114754747145351) | `Icons.pointerArrow` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/renders/...` (HFB Portrait portraitZ1T1) | 126143243315634 (decal 127865588400296) | `Icons.portraitZ1T1` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/renders/...` (HFB Portrait portraitZ2T2) | 88124053544007 (decal 103890037041722) | `Icons.portraitZ2T2` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/renders/...` (HFB Portrait portraitZ3T3) | 87170047847650 (decal 79843920168030) | `Icons.portraitZ3T3` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/renders/...` (HFB Portrait portraitZ4T4) | 85681916312676 (decal 77634778251134) | `Icons.portraitZ4T4` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/renders/...` (HFB Portrait portraitZ5T5) | 137706149120103 (decal 139551023693698) | `Icons.portraitZ5T5` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/renders/...` (HFB Portrait portraitZ6T6) | 72871339135327 (decal 95082311844067) | `Icons.portraitZ6T6` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon power) | 82071932816615 (decal 102400689865724) | `Icons.power` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon power2x) | 130777104391363 (decal 133392592669726) | `Icons.power2x` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon punchSpeed) | 104952071993793 (decal 132667889958048) | `Icons.punchSpeed` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon punchStrength) | 125546664966908 (decal 83994376789288) | `Icons.punchStrength` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon quickHands) | 129143425359631 (decal 72618577180415) | `Icons.quickHands` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon rebirth) | 139930723470300 (decal 74629865484522) | `Icons.rebirth` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon rebirthStar) | 135891431610914 (decal 133684287160756) | `Icons.rebirthStar` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon run) | 71249295797054 (decal 87294550319504) | `Icons.run` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon settings) | 124286286375967 (decal 88815944164865) | `Icons.settings` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon shield) | 127995858536970 (decal 125005324983962) | `Icons.shield` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon shieldBreaker) | 130014557210647 (decal 121269712365234) | `Icons.shieldBreaker` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon shieldBroken) | 77903073898222 (decal 99359463640619) | `Icons.shieldBroken` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon shieldDown) | 89742623437213 (decal 131031333522873) | `Icons.shieldDown` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon shop) | 116721983549020 (decal 92008284459698) | `Icons.shop` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon spin1) | 134991103228967 (decal 110244688509632) | `Icons.spin1` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon spin10) | 118178266570645 (decal 118795745908623) | `Icons.spin10` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon spin3) | 104906166296444 (decal 135009549067154) | `Icons.spin3` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon spinTicket) | 96504042106611 (decal 76534684111472) | `Icons.spinTicket` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon starterPack) | 139800779542807 (decal 86357891870471) | `Icons.starterPack` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon steal) | 125367290981656 (decal 90472119456278) | `Icons.steal` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon stealAlert) | 134951521241021 (decal 123419923806664) | `Icons.stealAlert` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon swap) | 95490131328337 (decal 140691434862582) | `Icons.swap` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon timer) | 90427216800712 (decal 92226771675620) | `Icons.timer` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon upgrade) | 136198210679466 (decal 132954126371388) | `Icons.upgrade` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon zone1) | 76894666508647 (decal 107058467172865) | `Icons.zone1` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon zone2) | 127703203806453 (decal 106700014748400) | `Icons.zone2` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon zone3) | 94282983023579 (decal 98936813418901) | `Icons.zone3` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon zone4) | 80652271733611 (decal 72550071117741) | `Icons.zone4` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon zone5) | 84739132931779 (decal 106963222334154) | `Icons.zone5` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/...` (HFB icon zone6) | 109110102742892 (decal 87518133795512) | `Icons.zone6` | main session (Creator Hub, Chrome), 2026-11-26 | group-owned; image id read back via InsertService |
| Image | `assets-src/icons/zone7.png` (HFB icon zone7) | 80733652129325 (decal 81758175043029) | `Icons.zone7` | main session (Creator Hub, Chrome), 2026-12-03 | group-owned; image id read back via InsertService; made in Higgsfield (0.5 credits) |
| Image | `assets-src/icons/sell.png` (HFB icon sell) | PENDING (decal 90875514344468; first upload silently missing, re-uploaded) | `Icons.sell` (0 until resolved) | main session, 2026-11-26 | image id to read at the next Studio turn |

Dashboard: the 19 pass/product icons (`assets-src/icons/dashboard/*.png`, 512 px) set on each pass and developer product page (Basic Settings, Change image, Save), 2026-11-26; prices and managed pricing unchanged; thumbnails pending moderation.

## M6 dashboard (main session, Chrome, 2026-11-29; `verification/m6-dashboard.md`)
Retired items now OFF SALE (the "still ON SALE" note below is superseded): Long Lock, Quick Hands, Iron Grip, Instant Shield, Shield Breaker.
Pet passes: Muscle Mole 2100054256 (349), Penny Pig 2099214230 (349), Rocket Duck 2099688287 (149) are the renamed old passes; new: Brawl Badger 2100302392 (299), Heart Hedgehog 2100320261 (249), Zen Panda 2099132306 (199), Vault Hamster 2098658341 (149), pet portraits as icons.

## Unused since M3-F8, no stealing (tech-lead, 2026-11-27)
Still uploaded and owned by the group; no code or skin references them any more (`requirements/m3-no-stealing.md`).
Nothing is deleted; reuse or archive is the manager's call.
- Shop items, still ON SALE until the manager takes them off (`manager-todo.md`): passes Long Lock 2100348165, Quick
  Hands 2101224215, Iron Grip 2101823523; products Instant Shield 3736424920, Shield Breaker 3736425030 (the two product
  ids stay in `Config.Shop.RETIRED_PRODUCT_IDS` so a late receipt is answered).
- Icons (M3-35 uploads, image ids): steal 125367290981656, lockShield 121536416738414, shield 127995858536970,
  shieldDown 89742623437213, shieldBroken 77903073898222, stealAlert 134951521241021, longLock 94154770168559,
  quickHands 129143425359631, ironGrip 108985595336674, instantShield 87972976499165, shieldBreaker 130014557210647.
  The three pass icons and two product icons are also set on their dashboard items.
- Animation: StealLift R15 98967342912981, R6 112279758563479 (MS-B1 / M2-23).

## M3-F9-3 pet models (main session, 2026-11-28) — see `verification/m3-f9-pet-import.md` for the id table
7 pets, 25 meshes, 7 atlas copies, imported under the group into `ServerStorage.PetScratch`. To wire into `Skins/*/Models.lua` pet rows by M3-F9-5.

## Pets: meshes and textures (M3-F9-3 import, 2026-11-28; recorded at M4 integration from Skins/brickbrawl/Models.lua)
Imported through Studio by the manager's account: **owned by the user 28683760, not the group** (checks/Assets.lua, 2026-11-28). They load; re-upload under the group is open (manager-todo).
| Pet | Group / texture | Asset id |
|---|---|---|
| pet_power | Body | 83900062237181 |
| pet_power | Head | 81555873851374 |
| pet_power | FistL | 126418237717738 |
| pet_power | FistR | 133062544417882 |
| pet_power | textureId | 110221857072688 |
| pet_cash | Body | 87262301729968 |
| pet_cash | Head | 115980511955986 |
| pet_cash | WingL | 120256733943318 |
| pet_cash | WingR | 75492084214465 |
| pet_cash | textureId | 126367386882295 |
| pet_zoom | Body | 132643929359479 |
| pet_zoom | Head | 90286052640387 |
| pet_zoom | Sig | 82927700775504 |
| pet_zoom | SigFlame | 109583608307031 |
| pet_zoom | textureId | 82677085445930 |
| pet_brawler | Body | 123802319162478 |
| pet_brawler | Head | 110336607731639 |
| pet_brawler | FistL | 81029143070633 |
| pet_brawler | FistR | 107855578339173 |
| pet_brawler | textureId | 81191028060902 |
| pet_guard | Body | 103025947236096 |
| pet_guard | Head | 87385762018804 |
| pet_guard | Sig | 118536482003718 |
| pet_guard | textureId | 105246990030462 |
| pet_focus | Body | 113916653140794 |
| pet_focus | Head | 131446435277638 |
| pet_focus | Sig | 85921863847787 |
| pet_focus | textureId | 107058375766290 |
| pet_vault | Body | 84116227671432 |
| pet_vault | Head | 101457264987030 |
| pet_vault | Sig | 81295943938305 |
| pet_vault | textureId | 100991053607070 |

## M5 uploads 2026-11-28 (group 432262304; decal ids, resolve to image ids in Studio)
| Key | Kind | Asset id |
|---|---|---|
| icon/portrait focus | decal | 98103286987864 |
| icon/portrait vault | decal | 87839749760281 |
| icon/portrait mult | decal | 134192294779733 |
| icon/portrait event | decal | 96454796335576 |
| icon/portrait titan | decal | 97976216818682 |
| icon/portrait rareRush | decal | 80826762952217 |
| icon/portrait pet_power | decal | 136114976481307 |
| icon/portrait pet_cash | decal | 111956856709045 |
| icon/portrait pet_zoom | decal | 127494694859980 |
| icon/portrait pet_brawler | decal | 134122916559543 |
| icon/portrait pet_guard | decal | 100291747553427 |
| icon/portrait pet_focus | decal | 74992198768767 |
| icon/portrait pet_vault | decal | 139592545764146 |
| sfx perfect_sting_1 | audio | 119305121482932 |
| sfx hit_small_1 | audio | 99826381498558 |
| sfx hit_medium_1 | audio | 89071751147163 |
| sfx hit_large_1 | audio | 129967830095813 |
| sfx heart_lost_1 | audio | 80741075047686 |
| sfx fight_start_1 | audio | 85493863688259 |
| sfx fight_lost_1 | audio | 92441557593681 |
| sfx boss_defeat_1 | audio | 84071918054298 |
| sfx pop_lift_1 | audio | 106268678305677 |
| sfx hazard_hit_1 | audio | 140097614664275 |
| sfx upgrade_buy_1 | audio | 125579696577432 |
| sfx cash_collect_1 | audio | 132940986460221 |
| sfx cash_tick_1 | audio | 110055581044366 |
| sfx cash_big_1 | audio | 71821988422384 |
| sfx ui_press_1 | audio | 81934109244857 |
| sfx ui_open_1 | audio | 85369734431988 |
| sfx ui_close_1 | audio | 125790563049576 |
| sfx ui_refuse_1 | audio | 110414808019913 |
| sfx pet_equip_1 | audio | 136082531750263 |
| sfx brick_thump_1 | audio | 123666326152912 |
| sfx carry_step_1 | audio | 123586504068023 |
| sfx titan_arrive_1 | audio | 125794108527184 |
| sfx rush_start_1 | audio | 83182481738431 |
| sfx announce_1 | audio | 109369507011133 |
| sfx voice_z1_1 | audio | 127872389155410 |
| sfx windup_b1_1 | audio | 79892769391297 |
| sfx impact_b1_1 | audio | 133554568354816 |
| sfx step_b1_1 **UNUSED since 2026-11-30 (REL-AUDIO-1: the manager removed boss walk sounds; not in any skin)** | audio | 90090231629007 |
| sfx bed_hub_1 | audio | 84512244113727 |

## M5 image ids resolved (main session, 2026-11-28, InsertService in Studio) and wired in `Skins/brickbrawl/Icons.lua`
event 95597180108642, focus 123560501292743, mult 84177955170396, rareRush 72822956508440, titan 139440713509599, vault 80648637544233; portraits pet_brawler 75983659219563, pet_cash 93904547849772 (also `Icons.pets`: the Pets button uses the Penny Pig picture), pet_focus 80851978813097, pet_guard 83566481716848, pet_power 124252892826132, pet_vault 98768165853388, pet_zoom 110009438294306. Decal ids: `verification/m5-uploads.md`.

## M5 uploads 2 (2026-11-28; details `verification/m5-uploads-2.md`)
| Asset | Kind | Id |
|---|---|---|
| HFB icon pets | decal | 102446701525893 |
| HFB icon rewards | decal | 90384296735975 |
| HFB icon group | decal | 134776846984967 |
| HFB icon invite | decal | 81396717654989 |
| HFB icon counter | decal | 129292128097193 |
| HFB icon bossBag | decal | 125342909687547 |
| HFB icon crown | decal | 76534566885319 |
| HFB icon chestClosed | decal | 121013020277133 |
| HFB icon chestOpen | decal | 87610167367929 |
| HFB portrait z1_t0 | decal | 116178491705748 |
| sfx windup_swing_1 (m5) | audio | 101440895296554 |
| sfx windup_pull_1 (m5) | audio | 73377547572136 |
| sfx windup_heavy_1 (m5) | audio | 86773201285299 |
| sfx windup_flap_1 (m5) | audio | 111488099882235 |
| sfx chain_rattle_1 (m5) | audio | 80455625679753 |
| sfx counter_sting_1 (m5) | audio | 98184469612584 |
| sfx strike_hit_1 (m5) | audio | 101771723513091 |
| sfx heart_break_1 (m5) | audio | 79319785708219 |
| sfx heart_last_1 (m5) | audio | 120071010070320 |
| sfx stagger_1 (m5) | audio | 98372111094094 |
| sfx chest_open_1 (m5) | audio | 77343785252703 |
| sfx streak_day7_1 (m5) | audio | 125900589131326 |
| sfx reward_card_1 (m5) | audio | 94460181946180 |
| sfx reveal_sting_1 (m5) | audio | 125394734917664 |
| sfx rebirth_sting_1 (m5) | audio | 91251738469053 |
| sfx tut_step_1 (m5) | audio | 107158063041972 |
| sfx tut_done_1 (m5) | audio | 86138299125037 |
| sfx zone_first_1 (m5) | audio | 102868997347663 |
| sfx bagboss_thud_1 (m5) | audio | 121593076764338 |
| sfx bagboss_defeat_1 (m5) | audio | 70546438753019 |

## M5 batch 2 image ids resolved (main session, 2026-11-29) and wired in `Skins/brickbrawl/Icons.lua`
bossBag 100177052578868, chestClosed 121132976532787, chestOpen 101414578839845, counter 120468093364434, crown 77818183561978, group 102489994496127, invite 92923869931160, rewards 127656041440349, pets 77162024803312 (the generated Penny Pig icon; replaces the portrait on the Pets slot); portrait z1_t0 110849410048143 (wired by M5-B-2 as `portraitZ1T0`). Decal ids: `verification/m5-uploads-2.md`.

## M5 model import (main session, 2026-11-28; `verification/m5-model-import.md`); arrow rows by W1-FIX
| Asset | Kind | Id |
|---|---|---|
| arrow_voxel Body (voxel guide arrow) | mesh | 97226383534612 |
| arrow_voxel atlas | texture | 110415555418961 |
| z1_t0 Bag Brute Body | mesh | 133892211961204 |
| z1_t0 Bag Brute Upper | mesh | 84581896071166 |
| z1_t0 Bag Brute Head | mesh | 120964791495910 |
| z1_t0 Bag Brute Sig (chain and hook) | mesh | 86887274327743 |
| z1_t0 Bag Brute FistL | mesh | 105311667460403 |
| z1_t0 Bag Brute FistR | mesh | 136911108164789 |
| z1_t0 Bag Brute atlas | texture | 113112061048743 |

## M5 uploads 3, sounds (2026-11-29; details `verification/m5-uploads-3.md`)
| Asset | Kind | Id |
|---|---|---|
| sfx dodge_1 (m5) | audio | 110095573307527 |
| sfx chest_shake_1 (m5) | audio | 131902062895271 |
| sfx group_claim_1 (m5) | audio | 77995687584586 |
| sfx invite_reward_1 (m5) | audio | 81829352990980 |
| sfx boost_start_1 (m5) | audio | 83967498066981 |
| sfx boost_end_1 (m5) | audio | 104942899693469 |
| sfx ui_stamp_1 (m5) | audio | 107384215150074 |
| sfx zone_repeat_1 (m5) | audio | 87223302898724 |
| sfx ui_pop_1 (m5) | audio | 136350250170348 |
| sfx ui_tab_1 (m5) | audio | 131570275344840 |
| sfx ui_count_1 (m5) | audio | 131676942664785 |
| sfx ui_badge_1 (m5) | audio | 114092587621944 |
| sfx chain_rattle_2 (m5) | audio | 80878116862205 |
| sfx counter_sting_2 (m5) | audio | 95078309197298 |
| sfx strike_hit_2 (m5) | audio | 107455607694353 |
| sfx heart_break_2 (m5) | audio | 84319692017309 |
| sfx stagger_2 (m5) | audio | 138276293489543 |
| sfx bagboss_thud_2 (m5) | audio | 86020834435517 |
| sfx bagboss_thud_3 (m5) | audio | 99594616171228 |
| sfx ui_toggle_1 (m4) | audio | 140540135426554 |
| sfx ui_hover_1 (m4) | audio | 119648573180024 |
| sfx heartbeat_1 (m4) | audio | 136249719598141 |
| sfx rush_end_1 (m4) | audio | 106773007828511 |
| sfx titan_soon_1 (m4) | audio | 130271242218797 |
| sfx titan_leaving_1 (m4) | audio | 88323822515684 |
| sfx titan_step_1 (m4) **UNUSED since 2026-11-30 (REL-AUDIO-1: the manager removed boss walk sounds; not in any skin)** | audio | 72512124092588 |
| sfx pet_chirp_1 (m4) | audio | 135246277662015 |
| sfx coin_run_1 (m4) | audio | 72735259752098 |
| sfx crate_knock_1 (m4) | audio | 91424893577015 |
| sfx pop_deflate_1 (m4) | audio | 98127888560341 |
| sfx brick_snap_1 (m4) | audio | 113144802462890 |
| sfx enrage_roar_1 (m4) | audio | 108829831629670 |
| sfx bed_z1_1 (m4) | audio | 136562055887312 |
| sfx bed_z2_1 (m4) | audio | 134139499394078 |
| sfx bed_z3_1 (m4) | audio | 118433130725133 |
| sfx bed_z4_1 (m4) | audio | 106093889723311 |
| sfx bed_z5_1 (m4) | audio | 101002906632877 |
| sfx bed_z6_1 (m4) | audio | 92455796200750 |
| sfx voice_z2_1 (m4) | audio | 97014618743804 |
| sfx voice_z3_1 (m4) | audio | 129263485800494 |
| sfx voice_z4_1 (m4) | audio | 100035429662391 |
| sfx voice_z5_1 (m4) | audio | 79271676377791 |
| sfx voice_z6_1 (m4) | audio | 135267603971269 |
| sfx windup_b2_1 (m4) | audio | 133332164867494 |
| sfx impact_b2_1 (m4) | audio | 133327231075141 |
| sfx step_b2_1 (m4) **UNUSED since 2026-11-30 (REL-AUDIO-1: the manager removed boss walk sounds; not in any skin)** | audio | 98158422461394 |
| sfx thud_bag2_1 (m4) | audio | 99278071812466 |
| sfx heartbeat_2 (m4) | audio | 82155616477136 |
| sfx hit_weight1_1 (m6) | audio | 108043831409515 |
| sfx hit_weight1_2 (m6) | audio | 120654594959011 |
| sfx hit_weight1_3 (m6) | audio | 139899600195512 |
| sfx hit_weight2_1 (m6) | audio | 94409629935880 |
| sfx hit_weight2_2 (m6) | audio | 120658514484149 |
| sfx hit_weight2_3 (m6) | audio | 118854092675410 |
| sfx hit_weight3_1 (m6) | audio | 96781158821119 |
| sfx hit_weight3_2 (m6) | audio | 95883602865410 |
| sfx hit_weight3_3 (m6) | audio | 129846864026202 |
| sfx hit_weight4_1 (m6) | audio | 83127183919271 |
| sfx hit_weight4_2 (m6) | audio | 117772399810671 |
| sfx hit_weight4_3 (m6) | audio | 110554468048862 |
| sfx bag_hit_chain_1 (m6) | audio | 90410054972884 |
| sfx bag_hit_chain_2 (m6) | audio | 108417269428608 |
| sfx bag_hit_chain_3 (m6) | audio | 122126008990610 |
| sfx lane_wind_1 (m6) | audio | 86760244798184 |

## Creator Store music, referenced (not uploaded, not owned by the group)
M6-CT-1, 2026-11-29: the manager's blocker 4 ("use whatever is free on roblox"); picks and store records in
`requirements/m6-sound-map.md` s1 and `assets-src/audio/m6/store/`. Wired in `Skins/brickbrawl/Sounds.lua` `m6` with
`store = true`, so `studio/checks/Assets.lua` should list them as store references, not as "not owned" (patch in
`verification/m6-ct1-contract.md`). G1 load-tests each in place (`IsLoaded`, `TimeLength` > 0, no permission error).
| Name | Type | Asset id | Creator |
|---|---|---|---|
| music_lobby: Just A Normal Day Underscore B (The Box) | audio (Creator Store, free) | 9046515443 | APMOfficial (verified partner) |
| music_lane: In A Pickle Underscore C (The Box) | audio (Creator Store, free) | 9046513297 | APMOfficial (verified partner) |

## M6 model re-imports and batch A (group-owned), ids wired into Models.lua by M6-CR-S1 (animator-vfx, 2026-11-29)

Source: verification/m6-model-import.md (File > Import, Studio Default preset, creator Huss for Bosses). Append to team/assets.md so tools/check_assets.py passes.

| id | where wired |
|---|---|
| 92224488101946 | Skins/brickbrawl/Models.lua:102 |
| 71279079027045 | Skins/brickbrawl/Models.lua:102 |
| 89356882170292 | Skins/brickbrawl/Models.lua:102 |
| 134477908898214 | Skins/brickbrawl/Models.lua:103 |
| 115209948582706 | Skins/brickbrawl/Models.lua:107 |
| 102715902692307 | Skins/brickbrawl/Models.lua:107 |
| 73979486925335 | Skins/brickbrawl/Models.lua:107 |
| 103226395799509 | Skins/brickbrawl/Models.lua:108 |
| 96933996456730 | Skins/brickbrawl/Models.lua:112 |
| 95269204708514 | Skins/brickbrawl/Models.lua:112 |
| 129470700198120 | Skins/brickbrawl/Models.lua:112 |
| 72727880585185 | Skins/brickbrawl/Models.lua:113 |
| 97904801549414 | Skins/brickbrawl/Models.lua:156 |
| 102672089166566 | Skins/brickbrawl/Models.lua:156 |
| 95712722131788 | Skins/brickbrawl/Models.lua:156 |
| 119065237486887 | Skins/brickbrawl/Models.lua:156 |
| 129858358563130 | Skins/brickbrawl/Models.lua:156 |
| 95487667412256 | Skins/brickbrawl/Models.lua:156 |
| 112007040486909 | Skins/brickbrawl/Models.lua:157 |
| 89695215380874 | Skins/brickbrawl/Models.lua:167 |
| 70783401987692 | Skins/brickbrawl/Models.lua:173 |
| 83425138802284 | Skins/brickbrawl/Models.lua:173 |
| 108683312744613 | Skins/brickbrawl/Models.lua:173 |
| 137681048374496 | Skins/brickbrawl/Models.lua:173 |
| 132022784414858 | Skins/brickbrawl/Models.lua:173 |
| 134731979611588 | Skins/brickbrawl/Models.lua:173 |
| 90828133540284 | Skins/brickbrawl/Models.lua:173 |
| 123510628382511 | Skins/brickbrawl/Models.lua:174 |
| 76308989703696 | Skins/brickbrawl/Models.lua:174 |
| 88614117289611 | Skins/brickbrawl/Models.lua:174 |
| 120681702255370 | Skins/brickbrawl/Models.lua:174 |
| 88899194956735 | Skins/brickbrawl/Models.lua:174 |
| 128982894722394 | Skins/brickbrawl/Models.lua:174 |
| 100301985124001 | Skins/brickbrawl/Models.lua:175 |
| 108713544074392 | Skins/brickbrawl/Models.lua:175 |
| 111165017193122 | Skins/brickbrawl/Models.lua:175 |
| 131305498518755 | Skins/brickbrawl/Models.lua:175 |
| 82228735951446 | Skins/brickbrawl/Models.lua:175 |
| 138318623002722 | Skins/brickbrawl/Models.lua:175 |
| 122711432777853 | Skins/brickbrawl/Models.lua:176 |
| 98981819097552 | Skins/brickbrawl/Models.lua:176 |
| 71866576471446 | Skins/brickbrawl/Models.lua:176 |
| 80295565518689 | Skins/brickbrawl/Models.lua:176 |
| 80909909222452 | Skins/brickbrawl/Models.lua:176 |
| 112573892273444 | Skins/brickbrawl/Models.lua:176 |
| 76667730403162 | Skins/brickbrawl/Models.lua:176 |
| 94236666141616 | Skins/brickbrawl/Models.lua:177 |
| 78100433826877 | Skins/brickbrawl/Models.lua:178 |
| 106488930320715 | Skins/brickbrawl/Models.lua:178 |
| 78903564558818 | Skins/brickbrawl/Models.lua:178 |
| 94627125393776 | Skins/brickbrawl/Models.lua:178 |
| 108590336982234 | Skins/brickbrawl/Models.lua:178 |
| 109682030919524 | Skins/brickbrawl/Models.lua:178 |
| 134186003100962 | Skins/brickbrawl/Models.lua:178 |
| 79432294543744 | Skins/brickbrawl/Models.lua:179 |
| 103909620757475 | Skins/brickbrawl/Models.lua:180 |
| 82494778269164 | Skins/brickbrawl/Models.lua:180 |
| 112587483107523 | Skins/brickbrawl/Models.lua:180 |
| 109570772430694 | Skins/brickbrawl/Models.lua:180 |
| 107184116197960 | Skins/brickbrawl/Models.lua:180 |
| 82243240822557 | Skins/brickbrawl/Models.lua:181 |
| 104035439941186 | Skins/brickbrawl/Models.lua:181 |
| 129429862505202 | Skins/brickbrawl/Models.lua:181 |
| 138255757154462 | Skins/brickbrawl/Models.lua:181 |
| 72703104236225 | Skins/brickbrawl/Models.lua:181 |
| 76898928628226 | Skins/brickbrawl/Models.lua:181 |
| 115956123523043 | Skins/brickbrawl/Models.lua:182 |
| 86948725632910 | Skins/brickbrawl/Models.lua:182 |
| 83470046721886 | Skins/brickbrawl/Models.lua:182 |
| 94864222987143 | Skins/brickbrawl/Models.lua:182 |
| 105255181525441 | Skins/brickbrawl/Models.lua:182 |
| 119108083005712 | Skins/brickbrawl/Models.lua:182 |
| 73669913578057 | Skins/brickbrawl/Models.lua:182 |
| 91917123432334 | Skins/brickbrawl/Models.lua:183 |
| 109627867014603 | Skins/brickbrawl/Models.lua:183 |
| 87347519775837 | Skins/brickbrawl/Models.lua:183 |
| 134419968985545 | Skins/brickbrawl/Models.lua:183 |
| 99070278641423 | Skins/brickbrawl/Models.lua:183 |
| 140580954059014 | Skins/brickbrawl/Models.lua:183 |
| 106015748167214 | Skins/brickbrawl/Models.lua:184 |
| 95870419283584 | Skins/brickbrawl/Models.lua:185 |
| 82530669362605 | Skins/brickbrawl/Models.lua:185 |
| 85419048531935 | Skins/brickbrawl/Models.lua:185 |
| 117018426914268 | Skins/brickbrawl/Models.lua:185 |
| 87104893221446 | Skins/brickbrawl/Models.lua:185 |
| 135195228018245 | Skins/brickbrawl/Models.lua:185 |
| 112503119738723 | Skins/brickbrawl/Models.lua:185 |
| 121379481629585 | Skins/brickbrawl/Models.lua:186 |
| 120062524797531 | Skins/brickbrawl/Models.lua:188 |
| 90815114948831 | Skins/brickbrawl/Models.lua:188 |
| 88982555692955 | Skins/brickbrawl/Models.lua:188 |
| 109868725859340 | Skins/brickbrawl/Models.lua:188 |
| 94126982473942 | Skins/brickbrawl/Models.lua:188 |
| 91358533230576 | Skins/brickbrawl/Models.lua:189 |
| 71212062907219 | Skins/brickbrawl/Models.lua:189 |
| 98812445471240 | Skins/brickbrawl/Models.lua:193 |
| 122945619682059 | Skins/brickbrawl/Models.lua:193 |
| 139462328244535 | Skins/brickbrawl/Models.lua:27 |
| 106148839740963 | Skins/brickbrawl/Models.lua:27 |
| 107125250497941 | Skins/brickbrawl/Models.lua:27 |
| 127157850901948 | Skins/brickbrawl/Models.lua:27 |
| 121340283922113 | Skins/brickbrawl/Models.lua:27 |
| 111706084534539 | Skins/brickbrawl/Models.lua:27 |
| 87329495141565 | Skins/brickbrawl/Models.lua:28 |
| 81601070748932 | Skins/brickbrawl/Models.lua:36 |
| 76333994880893 | Skins/brickbrawl/Models.lua:36 |
| 139630255700387 | Skins/brickbrawl/Models.lua:36 |
| 85775880347079 | Skins/brickbrawl/Models.lua:36 |
| 95636257907718 | Skins/brickbrawl/Models.lua:36 |
| 117996341077751 | Skins/brickbrawl/Models.lua:37 |
| 124957167224235 | Skins/brickbrawl/Models.lua:45 |
| 136939538977008 | Skins/brickbrawl/Models.lua:45 |
| 79266231652762 | Skins/brickbrawl/Models.lua:45 |
| 89492829619253 | Skins/brickbrawl/Models.lua:45 |
| 74068602503142 | Skins/brickbrawl/Models.lua:46 |
| 103282921017611 | Skins/brickbrawl/Models.lua:54 |
| 136161042446211 | Skins/brickbrawl/Models.lua:54 |
| 126755404454839 | Skins/brickbrawl/Models.lua:54 |
| 98347028593174 | Skins/brickbrawl/Models.lua:54 |
| 125370730709848 | Skins/brickbrawl/Models.lua:54 |
| 85125809869888 | Skins/brickbrawl/Models.lua:54 |
| 82275866413034 | Skins/brickbrawl/Models.lua:55 |
| 114398831775686 | Skins/brickbrawl/Models.lua:63 |
| 134528919090279 | Skins/brickbrawl/Models.lua:63 |
| 83497953623611 | Skins/brickbrawl/Models.lua:63 |
| 73227556953251 | Skins/brickbrawl/Models.lua:63 |
| 138718432503553 | Skins/brickbrawl/Models.lua:63 |
| 118160884059699 | Skins/brickbrawl/Models.lua:64 |
| 122415170450804 | Skins/brickbrawl/Models.lua:82 |
| 132497335633110 | Skins/brickbrawl/Models.lua:82 |
| 125936436606170 | Skins/brickbrawl/Models.lua:82 |
| 70722866820215 | Skins/brickbrawl/Models.lua:82 |
| 120943394916077 | Skins/brickbrawl/Models.lua:83 |
| 92571737693699 | Skins/brickbrawl/Models.lua:87 |
| 108345314963899 | Skins/brickbrawl/Models.lua:87 |
| 101784295387716 | Skins/brickbrawl/Models.lua:87 |
| 105129943036275 | Skins/brickbrawl/Models.lua:87 |
| 87270915018092 | Skins/brickbrawl/Models.lua:88 |
| 125370083693252 | Skins/brickbrawl/Models.lua:92 |
| 123780440118840 | Skins/brickbrawl/Models.lua:92 |
| 105926974146419 | Skins/brickbrawl/Models.lua:92 |
| 128841078467695 | Skins/brickbrawl/Models.lua:92 |
| 130118476150359 | Skins/brickbrawl/Models.lua:93 |
| 116202191237696 | Skins/brickbrawl/Models.lua:97 |
| 105372465878995 | Skins/brickbrawl/Models.lua:97 |
| 117401308635711 | Skins/brickbrawl/Models.lua:97 |
| 134315174224866 | Skins/brickbrawl/Models.lua:97 |
| 73137128168240 | Skins/brickbrawl/Models.lua:98 |

## M6 map kit v2: 27 meshes (group-owned, imported 2026-11-29 by the main session into ServerStorage.KitScratch; ids wired into `Skins/brickbrawl/Dressing.lua` `kit.meshes` by M6-B-HUB)
| id | piece | where wired |
|---|---|---|
| 126617313518570 | Arch | Skins/brickbrawl/Dressing.lua:51 |
| 97224601004782 | Awning_Round | Skins/brickbrawl/Dressing.lua:51 |
| 72552491405627 | Blob_A (kit_c) | Skins/brickbrawl/Dressing.lua:51 |
| 124564380826308 | Blob_B (kit_c) | Skins/brickbrawl/Dressing.lua:51 |
| 125849990105466 | Boat | Skins/brickbrawl/Dressing.lua:51 |
| 105787922613595 | Bunting_Run | Skins/brickbrawl/Dressing.lua:51 |
| 112207959939258 | Cactus | Skins/brickbrawl/Dressing.lua:51 |
| 93681793406101 | Cloth_Banner | Skins/brickbrawl/Dressing.lua:51 |
| 121330721447236 | Cone_Tier | Skins/brickbrawl/Dressing.lua:51 |
| 122188920747478 | Critter_Bird | Skins/brickbrawl/Dressing.lua:51 |
| 80424221253316 | Critter_Butterfly | Skins/brickbrawl/Dressing.lua:51 |
| 78260600462091 | Critter_Crab | Skins/brickbrawl/Dressing.lua:51 |
| 136777533804568 | Critter_Fish | Skins/brickbrawl/Dressing.lua:51 |
| 132591961414711 | Crystal | Skins/brickbrawl/Dressing.lua:51 |
| 81127119331992 | Dead_Tree | Skins/brickbrawl/Dressing.lua:51 |
| 108045512172656 | Flower_Heads (kit_c) | Skins/brickbrawl/Dressing.lua:51 |
| 122261159315288 | Frond_Fan | Skins/brickbrawl/Dressing.lua:51 |
| 126657890740470 | Hill_Mound | Skins/brickbrawl/Dressing.lua:51 |
| 70528671683494 | Mountain_Flat | Skins/brickbrawl/Dressing.lua:51 |
| 74191692920530 | Rock_A | Skins/brickbrawl/Dressing.lua:51 |
| 95217221642215 | Rock_B | Skins/brickbrawl/Dressing.lua:51 |
| 137985852487362 | Rope_Swag | Skins/brickbrawl/Dressing.lua:51 |
| 80501467348894 | Skull_Panel | Skins/brickbrawl/Dressing.lua:51 |
| 102827533940657 | Trunk_Curve | Skins/brickbrawl/Dressing.lua:51 |
| 100258203602094 | Tuft | Skins/brickbrawl/Dressing.lua:51 |
| 84168193748882 | Tyre | Skins/brickbrawl/Dressing.lua:51 |
| 98807698224892 | Vine_Hang | Skins/brickbrawl/Dressing.lua:51 |

## M6 creature batch B, zones 3 and 4 (group-owned), wired into Models.lua by M6-CR-S2 (animator-vfx, 2026-11-30)
Source: verification/m6-model-import.md "Batch B" (imported 2026-11-30 02:26, File > Import, Studio Default preset, creator Huss for Bosses, in
`ServerStorage.BossScratch`). One texture for the batch: the importer uploaded `m6b-atlas.png` more than once; the one wired is below.
| Kind | Source | Ids | Where wired |
|---|---|---|---|
| Image (atlas) | `m6b-atlas.png` | 107484821578647 | every batch B row's `textureId` (not the owl's wing tips) |
| Mesh x5 | `z3_t1_atlas.fbx` Pinch Crab | Body 123665137938582, FistL 103889966323524, FistR 91466835000050, Head 139877283553474, Sig 96055983283943 | `creatures.z3_t1.groups` |
| Mesh x7 | `z3_t2_atlas.fbx` Plunder Parrot | Body 115729901776308, FistL 84929418314711, FistR 132297359477982, Head 105381328115837, Sig 117233383311725, WingL 84973556402931, WingR 128384562733195 | `creatures.z3_t2.groups` |
| Mesh x6 | `z3_t4_atlas.fbx` Tangle Squid | Body 130577693148627, FistL 71664763270263, FistR 113140536506273, Head 106948273064461, Legs 82330695723981, Sig 130714799705641 | `creatures.z3_t4.groups` |
| Mesh x5 + 1 | `z3_t5_atlas.fbx`, `z3_t5_neon.fbx` Cannon Turtle | Body 128090164859446, FistL 84648779432190, FistR 136955468155103, Head 117176954099836, Sig 109421268995397; Sig_Neon 74081474024215 | `creatures.z3_t5.groups`, `.neon` |
| Mesh x7 + 3 | `z3_t6_atlas.fbx`, `z3_t6_neon.fbx` Tidal Kraken | Body 130581833289169, FistL2 130211040712834, FistL 122435881361975, FistR2 71758257403365, FistR 126421415799983, Head 123648589246596, Legs 138516075491594; Body_Neon 71750683390703, FistL_Neon 108007682180282, FistR_Neon 73926798342141 | `creatures.z3_t6.groups`, `.neon` |
| Mesh x5 | `z4_t1_atlas.fbx` Waddle Penguin | Body 105895134630013, FistL 122698266848599, FistR 91935959047172, Head 70620393026288, Sig 86450110136555 | `creatures.z4_t1.groups` |
| Mesh x5 | `z4_t2_atlas.fbx` Tusk Walrus | Body 86303718792734, FistL 94884229598571, FistR 128095310032235, Head 108528906986703, Sig 107643683013750 | `creatures.z4_t2.groups` |
| Mesh x6 | `z4_t3_atlas.fbx` Flurry Fox | Body 85925832594434, FistL 94171004644193, FistR 122295454668610, Head 84939849567647, TailA 103075295311037, TailB 97863835572537 | `creatures.z4_t3.groups` |
| Mesh x7 + 1 | `z4_t5_atlas.fbx`, `z4_t5_neon.fbx` Glacier Mammoth | Body 104769431816493, FistL 85900952652837, FistR 86642852713273, Head 92697065070219, LegL 71014622335608, LegR 79503258263978, Sig 90235479727593; Sig_Neon 87471263015955 | `creatures.z4_t5.groups`, `.neon` |
| Mesh x6 + 6 | `z4_t6_atlas.fbx`, `z4_t6_neon.fbx` Aurora Owl | Body 97996582203983, FistL 81344549069936, FistR 113693992494319, Head 115771331239816, WingL 118401832144654, WingR 124422084768142; WingL_Neon1 135395884970596, WingL_Neon2 124609247615574, WingL_Neon3 100084934277980, WingR_Neon1 72345042490262, WingR_Neon2 127899827871034, WingR_Neon3 135791011948300 (untextured) | `creatures.z4_t6.groups`, `.neon` |

## M6 creature batch C, zones 5 and 6 (group-owned), wired into Models.lua by M6-CR-S3 (animator-vfx, 2026-11-30)
Source: verification/m6-model-import.md "Batch C" (imported 2026-11-30 03:14, File > Import, Studio Default preset, creator Huss for Bosses, in
`ServerStorage.BossScratch`). One texture for the batch: the importer uploaded `m6c-atlas.png` more than once; the one wired is below.
| Kind | Source | Ids | Where wired |
|---|---|---|---|
| Image (atlas) | `m6c-atlas.png` | 110086974207422 | every batch C row's `textureId` (not the newt's fuse pieces) |
| Mesh x6 + 5 | `z5_t1_atlas.fbx`, `z5_t1_neon.fbx` Cinder Newt | Body 117388154499656, FistL 113606926093832, FistR 121509382670288, Head 124837622509050, TailA 99257662861388, TailB 120590617371061; Body_Neon1 101298125679004, Body_Neon2 75589839903496, Body_Neon3 121947179715163, TailB_Neon1 101461495085380, TailB_Neon2 136909673913827 (untextured) | `creatures.z5_t1.groups`, `.neon` |
| Mesh x7 + 1 | `z5_t2_atlas.fbx`, `z5_t2_neon.fbx` Ash Bat | Body 103013811772664, FistL 96412378678465, FistR 93961849130942, Head 134990177056952, Sig 96816815843012, WingL 77272984550021, WingR 122559300124489; Body_Neon 135025143449038 | `creatures.z5_t2.groups`, `.neon` |
| Mesh x7 + 1 | `z5_t3_atlas.fbx`, `z5_t3_neon.fbx` Coal Boar | Body 127222537779196, FistL 134428304852493, FistR 95815281565542, Head 109897862437458, LegL 120619710280786, LegR 125182107683587, Sig 136881213848335; Body_Neon 101421071121126 | `creatures.z5_t3.groups`, `.neon` |
| Mesh x4 + 4 | `z5_t4_atlas.fbx`, `z5_t4_neon.fbx` Molten Gorilla | Body 82224648991507, FistL 79047595408948, FistR 140696146029439, Head 104852687209412; Body_Neon 101770561497567, FistL_Neon 120223265098594, FistR_Neon 100225212027024, Head_Neon 140589876693928 | `creatures.z5_t4.groups`, `.neon` |
| Mesh x5 + 4 | `z5_t6_atlas.fbx`, `z5_t6_neon.fbx` Magma Hydra | Body 90620133072130, FistL 125424423020844, FistR 133317350606388, Head 130724967217680, Upper 129411637529889; Body_Neon 116104010695621, FistL_Neon 111874399602083, FistR_Neon 115402149026799, Head_Neon 110754017785272 | `creatures.z5_t6.groups`, `.neon` |
| Mesh x5 + 1 | `z6_t1_atlas.fbx`, `z6_t1_neon.fbx` Moon Mite | Body 129922502463919, FistL 100457287172034, FistR 78794742746613, Head 93383202811213, Sig 110961610532663; Sig_Neon 133811880057720 | `creatures.z6_t1.groups`, `.neon` |
| Mesh x6 + 1 | `z6_t2_atlas.fbx`, `z6_t2_neon.fbx` Orbit Jelly | Body 84472635337750, FistL 99021873753822, FistR 83769455481487, Head 93375835068907, Legs 112495950639712, Sig 114086203161059; Head_Neon 77954139406700 | `creatures.z6_t2.groups`, `.neon` |
| Mesh x6 + 3 | `z6_t3_atlas.fbx`, `z6_t3_neon.fbx` Comet Hound | Body 90373738305154, FistL 82848635730400, FistR 79473566143390, Head 122411776177789, TailA 84369527089149, TailB 123278424470198; Body_Neon 118995305252377, TailA_Neon 130522502068881, TailB_Neon 75563066164577 | `creatures.z6_t3.groups`, `.neon` |
| Mesh x5 + 1 | `z6_t4_atlas.fbx`, `z6_t4_neon.fbx` Nebula Ray | Body 107295347089218, FistL 77531104099266, FistR 79389359748527, Head 71351416741660, Upper 102671441682063; Upper_Neon 96956470572582 | `creatures.z6_t4.groups`, `.neon` |
| Mesh x7 + 2 | `z6_t5_atlas.fbx`, `z6_t5_neon.fbx` Void Mantis | Body 103136247501881, FistL 106233632191834, FistR 78037307601170, Head 114179974934949, LegL 106695423247951, LegR 84507923080879, Sig 91151113761354; Body_Neon 111975625689850, Head_Neon 117984139129743 | `creatures.z6_t5.groups`, `.neon` |

## M6 kit_d (stud-style hills, 2026-11-30; group-owned, checked by GetProductInfo)
| Id | What | Used by |
|---|---|---|
| 82023321772806 | Hill_Step (kit_d, replaced by kit_e; unused) | - |
| 97645888841773 | Mound_Step (kit_d, replaced by kit_e; unused) | - |

## M6 kit_e (stud-textured hills with UVs, cash piles, 2026-11-30; group-owned, checked by GetProductInfo)
| Id | What | Used by |
|---|---|---|
| 80747186811478 | Hill_Step (unused since M6-HP-1: the hills are studded Block Parts) | - |
| 93449025465359 | Hill_Step_W (unused since M6-HP-1) | - |
| 110676821688203 | Mound_Step (unused since M6-HP-1) | - |
| 108300744517076 | CashPile_S | Skins/brickbrawl/Models.lua (cashPile) |
| 95367516286614 | CashPile_M | Skins/brickbrawl/Models.lua (cashPile) |
| 121316088414700 | CashPile_B | Skins/brickbrawl/Models.lua (cashPile) |

## M7 giant (W0-MOD, modeler-giant, 2026-12-02): PENDING import (`verification/m7-model-import.md`)
| Kind | Source | Asset id | Skin key | Check |
|---|---|---|---|---|
| Meshes Body, FistL, FistR, Sig + texture | `assets-src/models/m7/sp_giant_atlas.fbx`, `m7-atlas.png` | imported 2026-12-02 (group): Body 75560447697384, FistL 135119128654217, FistR 117492775478339, Sig 115298731416138, texture 78242115033255; wired in Models.lua W3 | `Models.creatures.sp_giant.groups`, `.textureId` | group-owned read back after import |
| Mesh Body_Neon | `assets-src/models/m7/sp_giant_neon.fbx` | 140095054117459 (wired W3; untextured, Color from Effects.creatureFx.sp_giant.eye) | `Models.creatures.sp_giant.neon.Body` | as above |

- 2026-12-02 M7 giant `sp_giant` (Grumble Hill, PROVISIONAL look), imported by the main session, all Group:432262304: Body 75560447697384, FistL 135119128654217, FistR 117492775478339, Sig 115298731416138, Body_Neon 140095054117459, texture 78242115033255. Source `assets-src/models/m7/`.

- 2026-12-02 M7.5 Zone 7 creatures (ten + `sp_scrap`), imported by the main session, all `Group:432262304`: 78 meshes + texture 108460924455373. Ids: `team/verification/m75-model-import.md`. Source `assets-src/models/m7/`. In `ServerStorage.BossScratch`; wiring in M75-SETUP.

  Mesh ids per model (copied from `m75-model-import.md` by M75-MERGE so `tools/check_assets.py` finds them; wired by M75-SETUP in `Models.creatures`):

  | Model | Mesh ids |
  |---|---|
  | z7_t1_atlas | Body 82610208642512, FistL 83526061299983, FistR 84926620832265, Head 109242714275948, LegL 133936255881444, LegR 70751729878856 |
  | z7_t1b_atlas | Body 88486827855624, FistL 135685954008016, FistR 94778850980940, Head 89040708245479, Sig 120446646234576 |
  | z7_t2_atlas | Body 72514205778184, FistL 114272254898159, FistR 139901254987028, Head 94518009778853, LegL 126021663652537, LegR 108693866455825 |
  | z7_t2b_atlas | Body 135815307283019, FistL 78047124284213, FistR 140701953778810, Head 99476341032814, WingL 130445897852021, WingR 139965012715747 |
  | z7_t3_atlas | Body 102118951079644, FistL 115355412026104, FistR 133579084088513, Head 81101572092140, LegL 93225637018405, LegR 103105854802989, TailA 140022086840101, TailB 134719695084138 |
  | z7_t3b_atlas | Body 119866322906360, FistL 83006498663748, FistR 97505392571439, Head 108540250588846, LegL 104225757830836, LegR 105757759245731, Sig 119105469049837 |
  | z7_t3b_neon | Sig_Neon 88152687771390 |
  | z7_t4_atlas | Body 140429079404034, FistL 137229846801936, FistR 129681914467838, Head 127527087324714, LegL 74631345278553, LegR 133442404646601 |
  | z7_t4b_atlas | Body 78042545694285, FistL 98853666014260, FistR 111089831214456, Head 86575952116421, LegL 123591567201016, LegR 110303642828023, TailA 101964943355255, TailB 78492966130747 |
  | z7_t4b_neon | Body_Neon 75600081687275, TailB_Neon 138867899286246 |
  | z7_t5_atlas | Body 77396035921198, FistL 73837769530383, FistR 116781360292177, Head 109897239668359, LegL 85029579296219, LegR 80132256123661, Upper 92753888143809 |
  | z7_t5_neon | Body_Neon 87372894350028, Upper_Neon 104455834894457 |
  | z7_t6_atlas | Body 102742182628052, FistL 135676252781521, FistR 107144293184775, Head 140393216078436, LegL 118044502101753, LegR 119789666184835 |
  | z7_t6_neon | Body_Neon 109337401041759, Head_Neon 83018787705145 |
  | sp_scrap_atlas | Body 81584169026738, FistL 115454640925138, FistR 122007255951617, Head 81119037222773, TailA 105107590874982, TailB 112813500220533 |
- 2026-12-02 (main session): 37 audio files uploaded to group 432262304 from the manager's Chrome (M7's 17 pending renders + M7.5's 20; earshot renders, `tools/audio/m7_build.py` / `m75_build.py`; licence box ticked under the manager's standing yes for audio). Key, take and id per file: `team/verification/m75-audio-uploads.md`. Pasted into `Skins/brickbrawl/Sounds.lua` (`m7`, `m75` rows). Owner read-back and load check: AudioM7 / AudioM75.

- 2026-12-02 night: the 37 M7 / M7.5 sound uploads (main session, Creator Dashboard, all `Group:432262304`, AssetType 3, PreloadAsync Success 37/37 read back by M75-MERGE). Full table: `team/verification/m75-audio-uploads.md`. Ids (key take: id): giant_arrive 1: 93374724585668; giant_step 1: 105257822119617; giant_step 2: 93956307396497; giant_step 3: 94223489184074; giant_step 4: 95633522782166; giant_slam 1: 132958843287326; giant_down 1: 87384175540151; giant_climb 1: 98433326058729; bed_z7 1: 122150646327458; gate7_open 1: 86880223004469; stomp_warn 1: 73945346250986; stomp_foot 1: 137228503258599; stomp_foot 2: 116137003697370; stampede_start 1: 139583911436427; stampede_scatter 1: 102482344408023; rex_collapse 1: 134687035482228; panda_slap 1: 108900844679840; giant_rumble 1: 116686036642954; giant_here 1: 108766059417631; giant_win 1: 84811287723393; meter_full 1: 138293386268105; underdog 1: 78422806158378; zone_ready 1: 90609803122432; stampede_loop 1: 118729939963614; panda_dash 1: 108117925356414; panda_scary 1: 102466653117389; voice_z7 1: 117698910932960; voice_z7 2: 97537485624131; voice_z7 3: 76100821721904; element_z7 1: 79163442550383; element_z7 2: 100616797425690; thud_bag7 1: 118078196295882; thud_bag7 2: 129831276171615; sig_rattle 1: 125725940849744; giant_keep 1: 73417315368376; giant_yawn 1: 98324661928469; giant_leave 1: 85524868926432
