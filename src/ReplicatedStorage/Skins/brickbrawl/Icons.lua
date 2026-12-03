--!strict
-- brickbrawl / Icons: asset id per icon key (53 of the 64 icons on ui-kit board 04; the 11 retired at M3-F8 stay
-- uploaded, unreferenced: team/assets.md). Ids recorded in team/assets.md when uploaded
-- Declared at M1-02 (gui-designer): every key of board 04, in the board's order, id 0 = not uploaded, so the Kit draws a plain
-- stand-in. TEAM CALL: at M1 nothing is uploaded (the plan's M1 asset list has no icon); the Huss button shows "HUSS!" with no
-- glove. The uploads are M3; whoever uploads one replaces its 0 here and records it in team/assets.md. No key is ever added
-- that is not on the board.
-- Group order: stats (8), HUD and actions (19), status (6), zone badges (6), shop products (14) = 53.
return {
	-- stats
	power = 82071932816615,
	cash = 126151825903225,
	punchStrength = 125546664966908,
	punchSpeed = 104952071993793,
	spinTicket = 96504042106611,
	heart = 119057200600744,
	heartLost = 108800188745526,
	rebirthStar = 135891431610914,
	-- HUD and actions
	hussGlove = 118747318102429,
	shop = 116721983549020,
	rebirth = 139930723470300,
	upgrade = 136198210679466,
	pickUp = 107472873534686,
	place = 94275799823338,
	grab = 75424280607118,
	sell = 0,
	swap = 95490131328337,
	run = 71249295797054,
	done = 138349905212979,
	settings = 124286286375967,
	music = 134157430540930,
	effects = 140238127360913,
	bagPanel = 104421072154107,
	luckySpin = 99361683185175,
	firstArrow = 100307652968977,
	pointerArrow = 138024492390632,
	bossBeaten = 105282164389938,
	-- status
	locked = 74986762936208,
	timer = 90427216800712,
	hazard = 101042558997044,
	nearImpossible = 79487562487117,
	offlineEarnings = 121966438590143,
	deliveryCrate = 123310103253095,
	-- zone badges
	zone1 = 76894666508647,
	zone2 = 127703203806453,
	zone3 = 94282983023579,
	zone4 = 80652271733611,
	zone5 = 84739132931779,
	zone6 = 109110102742892,
	zone7 = 0, -- M7.5 (M75-SETUP): zone 7's badge (Dino Studs). 0 = not uploaded: the zone strip / goal chip draw the plain stand-in (owed: team/manager-todo.md, the upload list)
	-- shop products
	autoPunch = 138194846781544,
	perfectAutoPunch = 104250534482294,
	-- ACP-UI-2 (auto-collect pass): the real icon (Higgsfield from the cash icon, assets-src/icons/dashboard/autoCollect.png, uploaded 2026-12-01; it carries the idea,
	-- so the code-drawn "AUTO" sticker is OFF). To bring the stand-in back (cash icon id 126151825903225 + sticker), set that id and autoCollectSticker = true.
	autoCollect = 77865582015880,
	autoCollectSticker = false,
	power2x = 130777104391363,
	cash2x = 88019184782182,
	fastCarry = 98348462521276,
	extraSpots = 133354880442454,
	starterPack = 139800779542807,
	cashPackSmall = 117149089084348,
	cashPackMedium = 105323927285557,
	cashPackLarge = 138053984030623,
	cashPackHuge = 138001964813033,
	spin1 = 134991103228967,
	spin3 = 104906166296444,
	spin10 = 118178266570645,
	-- boss portraits (M3-39 renders, assets-src/renders/<id>_portrait.png; 0 = not uploaded, the well keeps the stand-in)
	portraitZ1T1 = 126143243315634,
	portraitZ2T2 = 88124053544007,
	portraitZ3T3 = 87170047847650,
	portraitZ4T4 = 85681916312676,
	portraitZ5T5 = 137706149120103,
	portraitZ6T6 = 72871339135327,
	portraitZ1T0 = 110849410048143, -- M5-B-2: the Bag Brute (z1_t0), image id from verification/m5-uploads-2.md (assets.md)
	portraitSpChamp = 0, -- M6-CT-1: the day-7 special (sp_champ; key = Ids.portraitKey). 0 = not uploaded: the reveal fallback draws, never an empty frame
	-- M7.5 (M75-SETUP): zone 7's ten portraits and the panda's. Like Champ Roo's and the giant's they are 0 (no uploaded picture): the Boss panel, the reveal card and the Book
	-- then draw the REAL MODEL in a viewport (Kit.ModelView through BossVisuals.portrait, the template the world draws), never an empty frame and no placeholder art. Keys
	-- are Ids.portraitKey's: z<zone>T<tier>, a second creature `...b`. Replace a 0 with the image id when a portrait render is uploaded (owed list in verification/m75-setup.md).
	portraitZ7T1 = 0, portraitZ7T2 = 0, portraitZ7T3 = 0, portraitZ7T4 = 0, portraitZ7T5 = 0, portraitZ7T6 = 0,
	portraitZ7T1b = 0, portraitZ7T2b = 0, portraitZ7T3b = 0, portraitZ7T4b = 0,
	portraitSpScrap = 0, -- the red panda (sp_scrap; Ids.PORTRAIT_SPECIAL)
	portraitSpGiant = 0, -- M7 (W1 merge): the Boss Hour giant (sp_giant; Ids.portraitKey). 0 = not uploaded: the reveal fallback draws, never an empty frame
	-- pet portraits (M3-F9-6; assets-src/renders/pet_<id>_portrait.png; 0 = not uploaded, the card keeps its stud well with the name)
	pet_power = 124252892826132,
	pet_cash = 93904547849772,
	pet_zoom = 110009438294306,
	pet_brawler = 75983659219563,
	pet_guard = 83566481716848,
	pet_focus = 80851978813097,
	pet_vault = 98768165853388,
	-- M3-36 new icons (assets-src/icons/<key>.png, accepted 2026-11-28; 0 = not uploaded yet: a HUD slot then shows its label only,
	-- a row its plain stud tile). UI look pass keys; the uploader replaces each 0 and records it in team/assets.md.
	pets = 77162024803312,
	focus = 123560501292743,
	vault = 80648637544233,
	mult = 84177955170396,
	event = 95597180108642,
	titan = 139440713509599,
	rareRush = 72822956508440,
	-- M5 I-1 / A-2 (assets-src/icons/m5/<key>.png, made 2026-11-28, NOT uploaded: id 0 until the uploader replaces it; Kit.Icon then falls
	-- back to Config.UiFun.ICON_FALLBACK or the plain stand-in square). crown: the MAX tag; chestClosed / chestOpen: the daily claim;
	-- rewards: the Rewards gift; group, invite: the two Rewards cards; counter: the COUNTER! burst; bossBag: the bag boss.
	crown = 77818183561978,
	chestClosed = 121132976532787,
	chestOpen = 101414578839845,
	rewards = 127656041440349,
	group = 102489994496127,
	invite = 92923869931160,
	counter = 120468093364434,
	bossBag = 100177052578868,
}
