--!strict
-- stub / Names: every name is its own id, so a name leaking into the rules shows up as an id.
local Ids = require((script.Parent.Parent.Parent :: Instance):WaitForChild("Shared"):WaitForChild("Ids")) -- Shared beside Skins

local function byIndex(prefix: string, n: number): { string }
	local t = {}
	for i = 1, n do
		t[i] = prefix .. i
	end
	return t
end
local function byKey(keys: { string }): { [string]: string }
	local t = {}
	for _, k in ipairs(keys) do
		t[k] = k
	end
	return t
end
local products = byKey(Ids.PASSES)
for k, v in pairs(byKey(Ids.PRODUCTS)) do
	products[k] = v
end

return {
	game = "stub",
	zones = byIndex("zone", #Ids.ZONES_ALL), -- M7.5: zone 7's name row (shown only while ZONE7 is on)
	upgrades = byKey({ "strength", "speed", "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }),
	tiers = byIndex("tier", 6),
	creatures = (function() -- M6-CT-1: the 37 and the day-7 special; M7.5: + zone 7's ten (Ids.CREATURES_Z7)
		local t = byKey(Ids.ALL_CREATURES)
		t.sp_scrap = "sp_scrap" -- M7.5 (M75-UI): the red panda (Ids.SPECIALS gains it with M75-PANDA)
		for _, id in ipairs(Ids.CREATURES_Z7) do
			t[id] = id
		end
		return t
	end)(),
	hazards = byIndex("hazard", Ids.ZONE_MAX), -- M7.5: hazard 7 (Big Stomp; one hazard per zone)
	loading = { line = "loading.line", slow = "loading.slow", done = "loading.done" }, -- LOAD-1 mirror (integration gate 2026-12-02: CheckSkin B)
	bags = byIndex("bag", 7), -- M7.5: bag 7 (Fossil Bag in brickbrawl)
	bands = byKey(Ids.BANDS),
	grades = { good = "good", perfect = "perfect" },
	hudWords = byKey({ "huss", "run", "place", "grab", "power", "cash", "fight", "hp" }),
	products = products,
	pets = byKey(Ids.PETS), -- M3-F9-6
	rarity = { starter = "starter", special = "special" }, -- M5-C-1: the 37th creature's rarity word (tiers 1..6 stay Names.tiers); M6-CT-1 special
	-- M6-CT-1: brickbrawl's m6 keys, each value its own key
	m6 = {
		special = { sp_champ = { joey = "joey" }, sp_scrap = { growsShort = "growsShort", grows = "grows", runner = "runner" } }, -- M7.5: the red panda's panel lines
		day7 = { daysLeft = "daysLeft", tomorrow = "tomorrow", crate = "crate", grows = "grows", growsShort = "growsShort" },
	},

	events = (function() -- M4-F10-2; M7 W1: the eight new announce keys are listed here too, so the two skins keep one shape before and after the Ids edit lands
		local t = byKey(Ids.EVENT_ANNOUNCES)
		for _, k in ipairs({ "giantSoon", "giantHere", "giantLeaving", "giantGone", "titanHourStart", "rushWeekendStart", "underdog", "meterFull" }) do
			t[k] = k
		end
		return t
	end)(),

	-- M2 screens: every word is its own key.
	-- M2-13 (gui-designer, 2026-11-25). The stub skin has the same keys, each value its own key.
	ui = {
		close = "X",
		plotBoard = "plotBoard", -- mirrors brickbrawl (no {name}: the stub shows its own key)
		leaderboards = byKey({ "timeTitle", "powerTitle", "cashTitle", "bossesTitle", "thisWeek", "resets", "you", "youRank", "youBeyond", "youNone", "empty", "unknownName", "days", "hoursMins", "mins" }), -- LB-W-1 mirrors brickbrawl
		suffix = { "K", "M", "B", "T" }, -- number shortening (B16)
		events = byKey({ "titanTag", "rushTag", "banner", "endsIn", "rushLine", "cardTitan", "cardRush", "titanWhat", "titanWhere", "titanReward", "titanOnce", "rushWhat", "rushWhere", "rushReward", "cardEnds", "unknownPlayer", "giantTag", "giantLine", "cardGiant", "giantWhat", "giantWhere", "giantReward" }), -- M4-F10-2; M7 W1 giant words
		giantRefusals = byKey({ "tutorial", "closed", "wonThisHour" }), -- M7 W1 merge: mirrors brickbrawl
		calendar = { -- M7 W1: mirrors brickbrawl's ui.calendar, each value its own key (the arrays keep their length)
			run = byKey({ "giant", "titan", "rush", "titanHour", "rushWeekend" }),
			nxt = byKey({ "giant", "titanHour", "rushWeekend" }),
			fmtMS = "fmtMS", fmtHM = "fmtHM", fmtDH = "fmtDH", title = "title", hint = "hint", now = "now", rowGiant = "rowGiant", rowWins = "rowWins",
			rowBeaten = "rowBeaten", rowEnds = "rowEnds", rowTitan = "rowTitan", rowTitanLeft = "rowTitanLeft", rowTitanNone = "rowTitanNone",
			rowRush = "rowRush", rowRushSpan = "rowRushSpan", today = "today", tomorrow = "tomorrow",
			days = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }, months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
			fmtDate = "fmtDate", fmtTime = "fmtTime", fmtTimeHour = "fmtTimeHour", am = "am", pm = "pm", timesJoin = "timesJoin", chipLabel = "chipLabel", tabEvents = "tabEvents",
		},
		zoneGoal = { next = "next", nextShort = "nextShort", nextCompact = "nextCompact", rebirthCompact = "rebirthCompact", rebirth = "rebirth", rebirthShort = "rebirthShort", ready = "ready" }, -- M7 W2: mirrors brickbrawl
		meter = { title = "title", count = "count", near = "near", rest = "rest", full = "full", fmtMS = "fmtMS", reward = "reward" }, -- M7 W2: mirrors brickbrawl
		petTile = { fightLost = { say = "say", free = "free", pet = "pet" }, offlineCapped = { say = "say", free = "free", pet = "pet" } }, -- M7 W2: mirrors brickbrawl
		bonusChips = { hearts = "hearts", vault = "vault", mole = "mole", pig = "pig", duck = "duck", badger = "badger" },
		couldHave = { cash = "cash", power = "power" }, -- M7 COULD-HAVE: mirrors brickbrawl
		giantBeaten = "giantBeaten",
		perSecond = "perSecond",
		cashPrefix = "cashPrefix",
		percent = "percent",
		tiles = { rebirth = "rebirth", settings = "settings", bag = "bag", shop = "shop", upgrades = "upgrades", pets = "pets", rewards = "rewards", speed = "speed", carry = "carry" },
		robuxPrefix = "robuxPrefix",
		lockedSpots = { rebirth = "rebirth", extra = "extra", robux = "robux", robuxPrice = "robuxPrice", rebirthAction = "rebirthAction", extraAction = "extraAction" }, -- LOCKED-SPOTS
		baseActions = { sell = "sell", swap = "swap", pickUp = "pickUp", boss = "boss", bag = "bag", crate = "crate", take = "take", drop = "drop" }, -- REL-CARRY-2
		boss = {
			zone = "zone",
			level = "level",
			earnsNow = "earnsNow",
			after = "after",
			upgrade = "upgrade",
			pickUp = "pickUp",
			maxLevel = "maxLevel",
			sell = "sell",
			capLine = "capLine",
			capLevel = "capLevel",
		},
		fun = byKey({ "lv", "newBoss", "multFmt", "rebirthRibbon", "youGot", "rebirthSub", "gotIt", "thanks", "rebirthPower", "rebirthSpot", "rebirthCash", "rebirthNeed", "bannerStart", "bannerCash", "autoSticker", "perHuss", "bagBar" }), -- M5 UF-2 (applied at G3)
		upgrades = {
			title = "title",
			hint = "hint",
			withPet = "{label}+{pet}", -- M6-PET-2
			sections = byKey({ "punch", "move", "fight", "cash" }), -- M5 UF-2 (applied at G3)
			nn = (function() local t = {} for _, k in ipairs({ "strength", "speed", "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }) do t[k] = { label = "label", now = "{a}", next = "{b}" } end return t end)(), -- M5 UF-2
			level = "level",
			maxed = "maxed",
			badge = "badge",
			resetNote = "resetNote",
			effects = byKey({ "strength", "speed", "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }),
			effectsMax = byKey({ "strength", "speed", "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }),
		},
		bag = {
			title = "title",
			strength = "strength",
			strengthBody = "strengthBody",
			strengthNext = "strengthNext",
			speed = "speed",
			speedBody = "speedBody",
			speedNext = "speedNext",
			maxed = "maxed",
			auto = "auto",
			autoBody = "autoBody",
			perfect = "perfect",
			perfectBody = "perfectBody",
			on = "on",
			off = "off",
			buy = "buy",
			tierTitle = "tierTitle",
			tierBody = "tierBody",
			nextTier = "nextTier",
			topTier = "topTier",
			upgrades = "upgrades",
		},
		alerts = { badge = "badge" },
		away = {
			title = "title",
			away = "away",
			earned = "earned",
			collect = "collect",
			hm = "hm",
			h = "h",
			m = "m",
		},
		rebirth = {
			title = "title",
			bar = "bar",
			barMax = "barMax",
			resets = "resets",
			keep = "keep",
			get = "get",
			resetsBody = "resetsBody",
			keepBody = "keepBody",
			getBody = "getBody",
			spotsLine = "spotsLine",
			button = "button",
			confirmTitle = "confirmTitle",
			confirmText = "confirmText",
			spotsInline = "spotsInline",
			carryLine = "carryLine",
			carryInline = "carryInline",
			cancel = "cancel",
			done = "done",
			zoneBeaten = "zoneBeaten", zoneNotBeaten = "zoneNotBeaten", -- M7.5 (M75-UI)
		},
		settings = { title = "title", music = "music", effects = "effects", less = "-", more = "+", shake = "shake", reducedMotion = "reducedMotion" },
		-- ADMIN-GIFT: every word its own key ({from} and {pet} kept so the toast still fills)
		adminGift = {
			tile = "tile", title = "title", give = "give", remove = "remove", bought = "bought", none = "none",
			toast = "toast {from} {pet}", gave = "gave {pet} {name}", took = "took {pet} {name}",
			byId = "byId", idHint = "idHint", find = "find", pend = "pend", waiting = "waiting",
			pended = "pended {pet} {name} {id}", unpended = "unpended {pet} {name}", pendingNone = "pendingNone {name} {id}", pendingFor = "pendingFor {name} {id}",
			reasons = { bad = "bad", rate = "rate", target = "target", owned = "owned", notGifted = "notGifted", save = "save" },
		},
		-- M3-F9-6: the Pets screen, every word its own key.
		petsScreen = {
			unfollowAll = "unfollowAll", -- M5 G2 (M5-ZC-1 patch)
			title = "title", following = "following", hint = "hint", owned = "owned", soon = "soon", follow = "follow", followOn = "followOn", limit = "limit", limitPad = "limitPad",
			reasons = { bad = "bad", notOwned = "notOwned", tooMany = "tooMany", save = "save" },
			benefit = byKey(Ids.PETS),
			desc = byKey(Ids.PETS),
		},
		-- M2-17 (gui-designer, 2026-11-25): the wave B screens. {x} marks a number or name the view fills in.
		bought = "bought",
		prices = { pass_auto_punch = 249, pass_perfect_auto_punch = 399, pass_auto_collect = 99, pass_2x_power = 349, pass_2x_cash = 349, pass_fast_carry = 149, pass_extra_spots = 249, pass_starter_pack = 99, product_cash_small = 29, product_cash_medium = 79, product_cash_large = 199, product_cash_huge = 399, product_spin_1 = 49, product_spin_3 = 129, product_spin_10 = 399 }, -- display fallback; Config.Shop.PRICES wins when M2-18 fills it
		confirm = {
			sellTitle = "sellTitle",
			swapTitle = "swapTitle",
			sellText = "sellText",
			swapText = "swapText",
			boughtLine = "boughtLine",
			titanLine = "titanLine",
			preciousText = "preciousText",
			holdSell = "holdSell",
			sell = "sell",
			swap = "swap",
			cancel = "cancel",
			dropTitle = "dropTitle", -- REL-CARRY-2: the DROP card
			dropText = "dropText",
			dropCrateText = "dropCrateText", -- REL-CARRY-10
			dropSpotText = "dropSpotText",
			confirmDrop = "confirmDrop",
			dropBoughtLine = "dropBoughtLine",
			dropTitanLine = "dropTitanLine",
			dropPackLine = "dropPackLine", -- M7.5 friction F3
			holdDrop = "holdDrop",
		},
		notices = {
			notSaving = "notSaving",
			savingChip = "savingChip",
			saveFailed = "saveFailed",
			spotsFull = "spotsFull",
			spotsFullOffer = "spotsFullOffer",
			crateDelivered = "crateDelivered",
			rebirthNotReady = "rebirthNotReady",
			quoteStale = "quoteStale",
			promptBusy = "promptBusy",
		},
		-- M2-20 (gui-designer, 2026-11-26): the wave C screens (shop, Lucky Spin, Starter Pack offer). {x} marks a number the view fills in.
		shop = {
			title = "title",
			passes = "passes",
			spinSection = "spinSection",
			packs = "packs",
			owned = "owned",
			seeOdds = "seeOdds",
			petsTitle = "petsTitle",
			seePets = "seePets",
			robux = "robux",
			pack = "pack",
			waiting = "waiting",
			boughtCash = "boughtCash",
			boughtCashBody = "boughtCashBody",
			desc = {
				pass_auto_punch = "pass_auto_punch",
				pass_perfect_auto_punch = "pass_perfect_auto_punch",
				pass_auto_collect = "pass_auto_collect",
				pass_2x_power = "pass_2x_power",
				pass_2x_cash = "pass_2x_cash",
				pass_fast_carry = "pass_fast_carry",
				pass_extra_spots = "pass_extra_spots",
				pass_starter_pack = "pass_starter_pack",
				product_cash_small = "product_cash_small",
				product_cash_medium = "product_cash_medium",
				product_cash_large = "product_cash_large",
				product_cash_huge = "product_cash_huge",
				spin_card = "spin_card",
				pets_card = "pets_card",
			},
		},
		spin = {
			title = "title",
			zone = "zone",
			beatFirst = "beatFirst",
			note = "note",
			pickZone = "pickZone",
			spin = "spin",
			tickets = "tickets",
			buy = "buy",
			odds = "odds",
			won = "won",
			again = "again",
		},
		starter = {
			title = "title",
			cash = "cash",
			earns = "earns",
			note = "note",
			buy = "buy",
		},
		-- M5-C-1 (m5-contract.md section 6): every M5 string. {x} marks a value the view fills in.
		fightBack = { counter = "counter", dodge = "dodge", letGo = "let go", letGoPad = "letGoPad" },
		boosts = { power2x = "power2x", income2x = "income2x", left = "left" },
		rewards = { boostChip = "boostChip", title = "title", daily = "daily", day = "day", claim = "claim", claimed = "claimed", nextIn = "nextIn", afterTutorial = "afterTutorial", cash = "cash", boostPower = "boostPower", boostCash = "boostCash", epicBoss = "epicBoss", groupTitle = "groupTitle", join = "join", tryAgain = "tryAgain", groupUpdating = "groupUpdating", groupPending = "groupPending", groupDone = "groupDone", inviteTitle = "inviteTitle", invite = "invite", inviteUnavailable = "inviteUnavailable", inviteSent = "inviteSent", inviteCount = "inviteCount", inviteHow = "inviteHow", inviteWaiting = "inviteWaiting", invitePrompt = "invitePrompt", friendJoined = "friendJoined", welcome = "welcome", reasonClaimed = "reasonClaimed", reasonOnce = "reasonOnce", reasonError = "reasonError", reasonWait = "reasonWait", reasonState = "reasonState", reasonStale = "reasonStale", reasonSave = "reasonSave", nextWeek = "nextWeek", nextUnknown = "nextUnknown", comingSoon = "comingSoon", giveStar = "giveStar", giveBack = "giveBack", boostTile = "boostTile", claimDay = "claimDay", groupHead = "groupHead", inviteHead = "inviteHead", thanks = "thanks", newBoss = "newBoss", timeHM = "timeHM", timeM = "timeM" },
		playtime = { tabDaily = "tabDaily", tabPlaytime = "tabPlaytime", played = "played", nextIn = "nextIn", at = "at", claim = "claim", claimed = "claimed", chipReady = "chipReady", allDone = "allDone", held = "held", paused = "paused", readyIn = "readyIn", cash = "cash", boostPower = "boostPower", boostCash = "boostCash", plusBoostCash = "plusBoostCash", carryOver = "carryOver", carryOverBoost = "carryOverBoost", bigGift = "bigGift", reasonNotYet = "reasonNotYet", reasonClaimed = "reasonClaimed", reasonState = "reasonState", reasonSave = "reasonSave", reasonError = "reasonError", timeMS = "timeMS", timeHM = "timeHM", timeM = "timeM" },
		tutorial = { distance = "distance", walkToBag = "walkToBag", firstHuss = "firstHuss", holdRelease = "holdRelease", holdNice = "holdNice", powerGoal = "powerGoal", powerChip = "powerChip", goToBoss = "goToBoss", counter = "counter", counterRetry = "counterRetry", counterLost = "counterLost", firstHussPad = "firstHussPad", counterPad = "counterPad", counterRetryPad = "counterRetryPad", counterLostPad = "counterLostPad", winLost = "winLost", carryHome = "carryHome", carryHazard = "carryHazard", carryDropped = "carryDropped", place = "place", collect = "collect", bossUpgrade = "bossUpgrade", upgradesScreen = "upgradesScreen", upgradesStrength = "upgradesStrength", petsTile = "petsTile", rebirthTile = "rebirthTile", done = "done", claim = "claim", skip = "skip", skipConfirm = "skipConfirm", skipYes = "skipYes", skipNo = "skipNo" },
		zoneCard = { newZone = "newZone", zone = "zone", from = "from", you = "you", watchOut = "watchOut", visitors = "visitors", rush = "rush", titan = "titan", pair = "pair" },
		stampede = { start = "start", packLost = "packLost" }, -- M7.5 (M75-UI): the Stampede plates
		carry = { stackFirst = "stackFirst", stackCount = "stackCount" }, -- M7 CARRY_STACK (W2 merge): the one-time pop on the first stacked win; the top label's count
		toasts = { fightLost = "fightLost", nextGoal = "nextGoal", clockHurry = "clockHurry", timeUp = "timeUp" },
		fightClock = { timeUp = "timeUp", secs = "secs" },
		reasons = {
			zone = "zone",
			tickets = "tickets",
			restricted = "restricted",
			cancelled = "cancelled",
			stale = "stale",
			upgradeStale = "upgradeStale", -- REL-UPG-3
			busy = "busy",
			owned = "owned",
			needAuto = "needAuto",
			unknown = "unknown",
			cash = "cash",
			cap = "cap",
			specialCap = "specialCap",
			range = "range",
			notYours = "notYours",
			place = "place",
			pass = "pass",
			state = "state",
			spot = "spot",
			full = "full",
			power = "power",
			max = "max",
			cooldown = "cooldown",
			taken = "taken",
			save = "save",
			none = "none",
			fight = "fight",
			carrying = "carrying",
			carryingFull = "carryingFull", -- M7 CARRY_STACK: a 'carrying' refusal while the stack limit is 2+ (W2 merge)
			included = "included",
			bad = "bad",
			generic = "generic",
			notSaving = "notSaving",
			serverFull = "serverFull",
		},
	},
}
