# M6 model imports (orchestrator, 2026-11-29)

**OWN-1 result: PASS.** File > Import, preset **Studio Default**, Creator **Huss for Bosses** puts meshes and textures on the GROUP
(`MarketplaceService:GetProductInfo(meshId).Creator` = `Group:432262304` for every model below). The Nov 28 imports that landed on the
user account used the "Last Imported" preset. Rule from now on: check the preset reads "Studio Default" before every import.
Multi-file import works: type the folder path, Enter, then quoted file names (<= 8 per go: the field cuts at ~259 characters), then
"Start Import" in the Import Queue.

All models are in `ServerStorage.BossScratch` / `ServerStorage.PetScratch` under the names below. The old user-owned copies are beside
them as `<name>_olduser` (delete after the rewire passes). NOT yet wired: `Skins/brickbrawl/Models.lua` still holds the old ids for
the re-imports and stand-in rows for batch A.

## Re-imports (were user-owned), now group-owned
```
arrow_voxel tex=122945619682059 Body=98812445471240
z1_t0_atlas tex=112007040486909 Body=97904801549414 FistL=129858358563130 FistR=95487667412256 Head=95712722131788 Sig=119065237486887 Upper=102672089166566
z2_t2_atlas tex=87329495141565 Body=139462328244535 FistL=107125250497941 FistR=127157850901948 Head=106148839740963 TailA=121340283922113 TailB=111706084534539
z3_t3_atlas tex=117996341077751 Body=81601070748932 FistL=85775880347079 FistR=95636257907718 Head=139630255700387 Upper=76333994880893
z4_t4_atlas tex=74068602503142 Body=124957167224235 FistL=79266231652762 FistR=89492829619253 Head=136939538977008
z5_t5_atlas tex=82275866413034 Body=103282921017611 FistL=126755404454839 FistR=98347028593174 Head=136161042446211 TailA=125370730709848 TailB=85125809869888
z6_t6_atlas tex=118160884059699 Body=114398831775686 FistL=83497953623611 FistR=73227556953251 Head=134528919090279 Sig=138718432503553
pet_brawler tex=73137128168240 Body=116202191237696 FistL=117401308635711 FistR=134315174224866 Head=105372465878995
pet_cash tex=87270915018092 Body=92571737693699 Head=108345314963899 WingL=101784295387716 WingR=105129943036275
pet_focus tex=103226395799509 Body=115209948582706 Head=102715902692307 Sig=73979486925335
pet_guard tex=134477908898214 Body=92224488101946 Head=71279079027045 Sig=89356882170292
pet_power tex=120943394916077 Body=122415170450804 FistL=125936436606170 FistR=70722866820215 Head=132497335633110
pet_vault tex=72727880585185 Body=96933996456730 Head=95269204708514 Sig=129470700198120
pet_zoom tex=130118476150359 Body=125370083693252 Head=123780440118840 Sig=105926974146419 SigFlame=128841078467695
```

## Batch A + the special (new), group-owned, one shared atlas tex=89695215380874
```
z1_t2_atlas Body=70783401987692 FistL=83425138802284 FistR=108683312744613 Head=137681048374496 LegL=132022784414858 LegR=134731979611588 Sig=90828133540284
z1_t3_atlas Body=123510628382511 FistL=76308989703696 FistR=88614117289611 Head=120681702255370 WingL=88899194956735 WingR=128982894722394
z1_t4_atlas Body=100301985124001 FistL=108713544074392 FistR=111165017193122 Head=131305498518755 LegL=82228735951446 LegR=138318623002722
z1_t5_atlas Body=122711432777853 FistL=98981819097552 FistR=71866576471446 Head=80295565518689 LegL=80909909222452 LegR=112573892273444 Sig=76667730403162
z1_t5_neon Head_Neon=94236666141616
z1_t6_atlas Body=78100433826877 FistL=106488930320715 FistR=78903564558818 Head=94627125393776 LegL=108590336982234 LegR=109682030919524 Sig=134186003100962
z1_t6_neon Sig_Neon=79432294543744
z2_t1_atlas Body=103909620757475 FistL=82494778269164 FistR=112587483107523 Head=109570772430694 Sig=107184116197960
z2_t3_atlas Body=82243240822557 FistL=104035439941186 FistR=129429862505202 Head=138255757154462 TailA=72703104236225 TailB=76898928628226
z2_t4_atlas Body=115956123523043 FistL=86948725632910 FistR=83470046721886 Head=94864222987143 LegL=105255181525441 LegR=119108083005712 Sig=73669913578057
z2_t5_atlas Body=91917123432334 FistL=109627867014603 FistR=87347519775837 Head=134419968985545 Sig=99070278641423 Upper=140580954059014
z2_t5_neon Sig_Neon=106015748167214
z2_t6_atlas Body=95870419283584 FistL=82530669362605 FistR=85419048531935 Head=117018426914268 LegL=87104893221446 LegR=135195228018245 Sig=112503119738723
z2_t6_neon Sig_Neon=121379481629585
sp_champ_atlas Body=120062524797531 FistL=90815114948831 FistR=88982555692955 Head=109868725859340 Sig=94126982473942
sp_champ_neon Body_Neon=91358533230576 Head_Neon=71212062907219
```

## Still user-owned (found by a scan of 164 unique mesh ids)
- `ReplicatedStorage.PetTemplates` (25 parts), `ServerStorage.BossStandIns` (130), `Workspace.Zones` (32), `Workspace.ReviewLine` (32):
  all built FROM the scratch models above by `SetupPets.lua` / `SetupBosses.lua` and the stand-in builder, so they turn group-owned when
  those scripts rerun after `Models.lua` carries the new ids.
- `ServerStorage.HFB_Clips` and 15 ReviewLine parts answered ERR to GetProductInfo (not mesh assets of ours, or rate limit): recheck.

## Also this turn
- Removed the misspelled Workspace attribute `HFP_SaveOff` (it was not a hook; the BUG scripter found it with `HFB_TutorialReset` armed
  and cleared that one before any run). Workspace attributes now: `HussForBosses` only.

## Map kit v2 (KIT-1b), imported 2026-11-29 22:14, group-owned (27 of 27), in `ServerStorage.KitScratch`
Kit v1 (`assets-src/models/m6/kit/`) was rejected and never imported. Mesh ids (no textures; colour by MeshPart.Color from the skin):
```
Arch=126617313518570 Awning_Round=97224601004782 Blob_A=96401236782703 Blob_B=111863162342912 Boat=125849990105466
Bunting_Run=105787922613595 Cactus=112207959939258 Cloth_Banner=93681793406101 Cone_Tier=121330721447236
Critter_Bird=122188920747478 Critter_Butterfly=80424221253316 Critter_Crab=78260600462091 Critter_Fish=136777533804568
Crystal=132591961414711 Dead_Tree=81127119331992 Flower_Heads=82096890895154 Frond_Fan=122261159315288
Hill_Mound=126657890740470 Mountain_Flat=70528671683494 Rock_A=74191692920530 Rock_B=95217221642215
Rope_Swag=137985852487362 Skull_Panel=80501467348894 Trunk_Curve=102827533940657 Tuft=100258203602094
Tyre=84168193748882 Vine_Hang=98807698224892
```
Open from KIT-1b: Critter_Fish is long on X but `Ambient.lua` jumps it facing -Z (it would leap sideways): the builder rotates the
placed fish 90 degrees or AMB fixes the axis at G2. Critters read as dots past ~20 studs.

## Kit v2c (KIT-1c), imported 2026-11-30 01:36, group-owned (3 of 3), swapped into `ServerStorage.KitScratch`
Lighter versions after PERF-H; same boxes and pivots. Ids in `Dressing.kit.meshes`, triangles in `FillKit.KIT_TRIS`.
```
Flower_Heads=108045512172656 (290 tris, was 680)  Blob_A=72552491405627 (294, was 678)  Blob_B=124564380826308 (294, was 698)
```
After rebuild: hub kit triangles 59,794 (was 107,942), zone 1 37,585 (was 59,951). BuildHub, BuildPlots, BuildZone1 0 failed; WorldHub 25/0; WorldZ1 20/0.
Triangles in view at the hub centre NOT re-measured yet (PerfHub probe): do it at PERF-F.

## Batch B (zones 3 and 4), imported 2026-11-30 02:26, group-owned (14 of 14), in `ServerStorage.BossScratch`
The same atlas PNG was uploaded more than once by the importer; use ONE texture for the batch: tex=107484821578647.
```
z3_t1_atlas Body=123665137938582 FistL=103889966323524 FistR=91466835000050 Head=139877283553474 Sig=96055983283943
z3_t2_atlas Body=115729901776308 FistL=84929418314711 FistR=132297359477982 Head=105381328115837 Sig=117233383311725 WingL=84973556402931 WingR=128384562733195
z3_t4_atlas Body=130577693148627 FistL=71664763270263 FistR=113140536506273 Head=106948273064461 Legs=82330695723981 Sig=130714799705641
z3_t5_atlas Body=128090164859446 FistL=84648779432190 FistR=136955468155103 Head=117176954099836 Sig=109421268995397
z3_t5_neon Sig_Neon=74081474024215
z3_t6_atlas Body=130581833289169 FistL2=130211040712834 FistL=122435881361975 FistR2=71758257403365 FistR=126421415799983 Head=123648589246596 Legs=138516075491594
z3_t6_neon Body_Neon=71750683390703 FistL_Neon=108007682180282 FistR_Neon=73926798342141
z4_t1_atlas Body=105895134630013 FistL=122698266848599 FistR=91935959047172 Head=70620393026288 Sig=86450110136555
z4_t2_atlas Body=86303718792734 FistL=94884229598571 FistR=128095310032235 Head=108528906986703 Sig=107643683013750
z4_t3_atlas Body=85925832594434 FistL=94171004644193 FistR=122295454668610 Head=84939849567647 TailA=103075295311037 TailB=97863835572537
z4_t5_atlas Body=104769431816493 FistL=85900952652837 FistR=86642852713273 Head=92697065070219 LegL=71014622335608 LegR=79503258263978 Sig=90235479727593
z4_t5_neon Sig_Neon=87471263015955
z4_t6_atlas Body=97996582203983 FistL=81344549069936 FistR=113693992494319 Head=115771331239816 WingL=118401832144654 WingR=124422084768142
z4_t6_neon WingL_Neon1=135395884970596 WingL_Neon2=124609247615574 WingL_Neon3=100084934277980 WingR_Neon1=72345042490262 WingR_Neon2=127899827871034 WingR_Neon3=135791011948300
```
Note: the squid (z3_t4) has no FistL2 / FistR2 in the file (the kraken has); the squid's spec asked for them: CR-S2 checks the spec against the mesh.
