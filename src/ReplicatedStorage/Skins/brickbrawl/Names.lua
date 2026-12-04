--!strict
-- brickbrawl / Names: display names by id: game, zones (1..6), creatures (z<zone>_t<tier>), hazards, bag tiers, product keys. Source: brief.md, 'Content for version 1'
-- Filled at M1-02 (gui-designer) from the brief (Content for version 1, creatures table, shop tables) and the style guide.
-- All 36 creatures and the whole shop are listed now so later tasks add nothing. Names are in the brief's own case;
-- the views upper-case where the style guide says caps (tier chips, band word). grades and hudWords are stored as drawn (caps).
return {
	game = "Huss for Bosses",

	zones = { "Brick Meadow", "Sand Blocks", "Pirate Plates", "Ice Blocks", "Lava Bricks", "Space Baseplate", "Dino Studs" }, -- M7.5: zone 7 (M7-Z7-OK; shown only while ZONE7 is on)

	upgrades = { strength = "Punch Strength", speed = "Punch Speed", walk = "Run Speed", carry = "Carry Speed", focus = "Steady Hands", hearts = "Extra Hearts", mult = "Strength Multiplier", cash = "Cash Boost", vault = "Pad Vault" }, -- M3-F6-2: the Upgrades panel's track names (m3-feedback-design.md section 9)
	tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" },

	creatures = {
		z1_t1 = "Chomp Frog", z1_t2 = "Bop Bunny", z1_t3 = "Bumble Brute", z1_t4 = "Headbutt Ram", z1_t5 = "Timber Bear", z1_t6 = "Bloom Stag",
		z2_t1 = "Roll Beetle", z2_t2 = "Snap Scorpion", z2_t3 = "Prickle Gecko", z2_t4 = "Thump Camel", z2_t5 = "Dune Cobra", z2_t6 = "Sun Sphinx",
		z3_t1 = "Pinch Crab", z3_t2 = "Plunder Parrot", z3_t3 = "Bit Shark", z3_t4 = "Tangle Squid", z3_t5 = "Cannon Turtle", z3_t6 = "Tidal Kraken",
		z4_t1 = "Waddle Penguin", z4_t2 = "Tusk Walrus", z4_t3 = "Flurry Fox", z4_t4 = "Frost Byte", z4_t5 = "Glacier Mammoth", z4_t6 = "Aurora Owl",
		z5_t1 = "Cinder Newt", z5_t2 = "Ash Bat", z5_t3 = "Coal Boar", z5_t4 = "Molten Gorilla", z5_t5 = "Ember Drake", z5_t6 = "Magma Hydra",
		z6_t1 = "Moon Mite", z6_t2 = "Orbit Jelly", z6_t3 = "Comet Hound", z6_t4 = "Nebula Ray", z6_t5 = "Void Mantis", z6_t6 = "Star Golem",
		z1_t0 = "Bag Brute", -- M5 (D 3, Q-M5-7 default): the punching-bag boss, rarity Starter, never rolled
		sp_champ = "Champ Roo", -- M6-CT-1 (m6-design.md s1, TEAM CALL M6-GD1-1): the day-7 special, rarity Special, never rolled
		sp_giant = "Grumble Hill", -- M7 (W1 merge): the Boss Hour giant, rarity Special. PROVISIONAL working name until the manager picks (m7-giant-look.md)
		-- M7.5 (M75-ZONES): zone 7, Dino Studs, the approved sheets (requirements/m7-zone7-creatures.md, M7-Z7-OK). Shown only while ZONE7 is on.
		z7_t1 = "Nip Raptor", z7_t2 = "Bonk Dome", z7_t3 = "Club Tail", z7_t4 = "Triple Horn", z7_t5 = "Tower Neck", z7_t6 = "Rumble Rex",
		z7_t1b = "Munch Fern", z7_t2b = "Swoop Ptero", z7_t3b = "Sail Back", z7_t4b = "Spike Stego",
		sp_scrap = "Rascal Ringtail", -- M7.5 (M75-UI; M7-Z7-OK): the red panda, the day-7 special of week two (RED_PANDA). Shown only while the flag is on
	},

	hazards = { "Rolling Log", "Tumble Cactus", "Swinging Anchor", "Sliding Ice Block", "Lava Burst Row", "Orbit Meteor", "Big Stomp" }, -- M7.5: hazard 7 (contract section 3)

	-- LOAD-1 (gui-loading, 2026-12-01): the join loading screen (ReplicatedFirst/Loading.client.lua). line = while loading, slow = after Config.Loading.SLOW_S, done = the last beat.
	loading = { line = "Loading your bosses...", slow = "Still loading. Hang tight!", done = "Ready!" },

	bags = { "Starter Bag", "Sand Bag", "Plank Bag", "Ice Bag", "Lava Bag", "Star Bag", "Fossil Bag" }, -- M7.5: bag 7 (7A, PROVISIONAL, TEAM CALL M75-1); the Bag panel counts only the live ones (Config.Bag.tierMax)

	rarity = { starter = "Starter", special = "Special" }, -- M5-C-1: the 37th creature's rarity word (tiers 1..6 stay Names.tiers); M6-CT-1: the day-7 special's chip word (drawn SPECIAL)

	-- M6-CT-1 (m6-contract.md section 6; m6-design.md s1.3): the day-7 special's words. {x} marks a value the view fills in.
	-- special.<id>.joey: the small boxer in its pouch. day7: daysLeft under the Rewards track (from day 1), crate = the claim's toast,
	-- grows = the Boss panel's extra line ({zone} = B, the owner's best placed zone). Filled by D7-1 / UI-1's screens.
	m6 = {
		special = {
			sp_champ = { joey = "Lil Jab" },
			-- M7.5 (M75-UI; m7.5-economy.md 7.5): the red panda. growsShort = the Boss panel's one-line slot ({zone} = B); grows = the long form (kept
			-- with Champ Roo's, unread by the panel today); runner = the one short line under its picture ({s} = Config.Specials.ROWS.sp_scrap.collectEveryS)
			sp_scrap = {
				growsShort = "Earns like a Zone {zone} Rare",
				grows = "Earns like a Rare of Zone {zone}, your best zone. Every {s} seconds it runs to your fullest cash pad and collects it for you.",
				runner = "Every {s} s it runs to your fullest cash pad and collects it.",
			},
		},
		day7 = {
			daysLeft = "{name} in {n} days",
			tomorrow = "{name} tomorrow!",
			crate = "{name} is at your crate",
			grows = "Earns like an Epic of Zone {zone}, your best zone. Grows when you place a boss from a further zone.",
			growsShort = "Earns like a Zone {zone} Epic", -- M6-G1: the Boss panel's one-line slot (where a zone boss shows its zone)
		},
	},

	-- Fight difficulty words (brief, system 4), in the order of Tokens.colors.band
	bands = {
		easy = "Easy",
		fair = "Fair",
		hard = "Hard",
		veryHard = "Very hard",
		brutal = "Brutal",
		impossible = "Near impossible",
	},

	grades = { good = "GOOD", perfect = "PERFECT" },

	-- The words the HUD and prompts print (style guide 6: caps on buttons and labels)
	hudWords = { huss = "HUSS!", run = "RUN", place = "PLACE", grab = "GRAB", power = "POWER", cash = "CASH", fight = "FIGHT", hp = "HP" }, -- hp: the fight header's health mark (REL-FIGHT-HDR); fight: the Huss button inside a roaming boss's range (M3-F5-3)

	-- Shop products by Ids.PASSES / Ids.PRODUCTS key (brief, system 13). M2 uses them; declared now so nothing is added later.
	products = {
		pass_auto_punch = "Auto Punch",
		pass_perfect_auto_punch = "Perfect Auto Punch",
		pass_auto_collect = "Auto Collect", -- ACP-UI-3
		pass_2x_power = "2x Power",
		pass_2x_cash = "2x Cash",
		pass_fast_carry = "Fast Carry",
		pass_extra_spots = "Extra Spots",
		pass_starter_pack = "Starter Pack",
		-- the four new pet passes (Ids.PASSES since the W3 integration): the pet's own name
		pass_pet_brawler = "Brawl Badger",
		pass_pet_guard = "Heart Hedgehog",
		pass_pet_focus = "Zen Panda",
		pass_pet_vault = "Vault Hamster",
		product_cash_small = "Small Cash Pack",
		product_cash_medium = "Medium Cash Pack",
		product_cash_large = "Large Cash Pack",
		product_cash_huge = "Huge Cash Pack",
		product_spin_1 = "Lucky Boss Spin x1",
		product_spin_3 = "Lucky Boss Spin x3",
		product_spin_10 = "Lucky Boss Spin x10",
	},

	-- Pets (M3-F9-6, gui-designer): names by Ids.PETS (m3-pets-look.md section 2).
	pets = {
		pet_power = "Muscle Mole",
		pet_cash = "Penny Pig",
		pet_zoom = "Rocket Duck",
		pet_brawler = "Brawl Badger",
		pet_guard = "Heart Hedgehog",
		pet_focus = "Zen Panda",
		pet_vault = "Vault Hamster",
	},

	-- M4-F10-2 (gui-designer): the announcement texts by Ids.EVENT_ANNOUNCES key. Slots: {zone} number, {creature} display name, {player} display name,
	-- {count}, {seconds}, {minutes}. A slot the server leaves out is dropped (the banner collapses the gap). Caps are drawn as written.
	events = {
		titanSoon = "A TITAN IS COMING TO ZONE {zone}!",
		titanHere = "TITAN IN ZONE {zone}!",
		titanBeaten = "{player} beat the {creature}!",
		titanMore = "{count} more players beat the Titan!",
		titanLeaving = "The Titan leaves in {seconds} s!",
		titanGone = "The {creature} Titan is gone.",
		rushStart = "RARE RUSH IN ZONE {zone}!",
		rushEnd = "The Rare Rush in Zone {zone} is over.",
		titanBeatenGlobal = "A Mythic Titan was beaten in another server!",
		-- M7 W1 (gui-designer, 2026-12-02): the Boss Hour, Titan Hour and Rush Weekend announcements and the meter / underdog banners.
		-- {time} = M:SS from the announcement's seconds, {zone} = the giant's zone, {x} = the underdog ratio (count / 10), {player} {creature} as above.
		giantSoon = "THE GIANT WAKES IN {time}!",
		giantHere = "THE GIANT IS IN ZONE {zone}!",
		giantLeaving = "THE GIANT LEAVES IN {time}!",
		giantGone = "The giant has left. See you next Boss Hour.",
		titanHourStart = "TITAN HOUR! Titans keep coming.",
		rushWeekendStart = "RUSH WEEKEND! Rare Rushes all weekend.",
		underdog = "UNDERDOG! {player} beat {creature}, {x}x stronger!", -- M7.5 friction F5: was "... at {x}x their Power" (read as the player's Power)
		meterFull = "HUSS METER FULL! 2x POWER FOR EVERYONE",
	},

	-- The words of the M2 screens (boss, bag, away, rebirth, settings, toasts, numbers). {x} marks a number the view fills in.
	-- M2-13 (gui-designer, 2026-11-25). The stub skin has the same keys, each value its own key.
	ui = {
		close = "X",
		plotBoard = "{name}", -- the plot's name board (Controllers/NameBoards): the owner's Roblox display name; {name} is filled in. TEAM CALL release-name-board: the name alone, it reads biggest on a 16 x 4 stud board
		-- LB-W-1 (builder, 2026-12-01): the weekly leaderboard boards in the hub (Controllers/Leaderboards). {time} / {d} {h} {m} are filled in by the controller.
		leaderboards = {
			timeTitle = "TIME PLAYED",
			powerTitle = "MOST POWER",
			cashTitle = "MOST CASH EARNED",
			bossesTitle = "BOSSES CAPTURED", -- LB-W-10: the fourth board
			thisWeek = "THIS WEEK",
			resets = "Resets in {time}",
			you = "YOU",
			youRank = "YOU #{rank}", -- the pinned row when the server sends you.rank (top 100)
			youBeyond = "YOU 100+", -- you.beyond: a score, but outside the top 100
			youNone = "No score yet", -- value 0 and no rank
			empty = "Be the first this week!",
			unknownName = "Player", -- the server sends "" when a name cannot be resolved (verification/leaderboards.md, LB-S-5)
			days = "{d}d {h}h",
			hoursMins = "{h}h {m}m",
			mins = "{m}m",
		},
		suffix = { "K", "M", "B", "T" }, -- number shortening (B16)
		-- M4-F10-2 (gui-designer): the event banner (Ui/EventBanner). {tag} {zone} {time} {creature} {power} {income} {top} are filled by the banner from state and Config.
		events = {
			titanTag = "TITAN",
			rushTag = "RARE RUSH",
			banner = "{tag} ZONE {zone}",
			endsIn = "ENDS IN {time}",
			rushLine = "BIGGER BOSSES ARE SHOWING UP!",
			cardTitan = "TITAN",
			cardRush = "RARE RUSH",
			titanWhat = "A giant {creature} is roaming the zone. It has {power}x Power.",
			titanWhere = "WHERE: Zone {zone}",
			titanReward = "REWARD: carry it home and it earns {income}x income.",
			titanOnce = "Once per player.",
			rushWhat = "Zone {zone} is hot: bosses from higher zones show up much more often.",
			rushWhere = "WHERE: Zone {zone}",
			rushReward = "REWARD: {top}x more Legendary and Mythic bosses to beat. Free for everyone.",
			cardEnds = "Ends in {time}",
			unknownPlayer = "A player",
			-- M7 W1: the giant's brief plate and card (Ui/EventBanner kind "giant"); {power} = Config.Giant.POWER_MULT
			giantTag = "GIANT",
			giantLine = "BEAT IT TO TAKE ONE HOME!", -- M7R2-C/I: every 4 hours, and every win delivers a giant (was "BEAT IT FOR A STAR EVERY HOUR!")
			cardGiant = "THE GIANT",
			giantWhat = "A giant roams zone {zone} for 10 minutes every 4 hours. It fights {power}x as strong as you.", -- M7R2-C (was "every hour")
			giantWhere = "WHERE: Zone {zone}",
			giantReward = "REWARD: every win sends a giant to your crate. Wins 2 to 5 add a star to all your giants.", -- M7R2-I (every win delivers a giant; was "win once a Boss Hour to keep it. More wins add stars, then more income.")
		},
		-- M7 (W1 merge; m7-spec 1.6): the giant's Fight.Start refusals (Ui/Toasts). {time} = to the next Boss Hour start. A 'closed' while the
		-- giant is up is the player's own post-loss cooldown and says reasons.cooldown instead
		giantRefusals = {
			tutorial = "Beat your first boss first.",
			closed = "The giant is asleep. Back in {time}.",
			wonThisHour = "You beat it this hour! Next in {time}.",
		},
		-- M7 W1 (gui-designer, 2026-12-02): the event chip and the hours list (Ui/EventChip; spec 4.2, 4.3). {time} is filled by the chip:
		-- under an hour M:SS (fmtMS), from an hour "Xh Ym" (fmtHM), from a day "Xd Yh" (fmtDH). The day / month names, the 12-hour clock and the
		-- date shapes are here so the list is worded in one place; the times themselves are the player's LOCAL time, worked out from the server clock.
		calendar = {
			run = { giant = "GIANT HERE {time}", titan = "TITAN {time}", rush = "RARE RUSH {time}", titanHour = "TITAN HOUR {time}", rushWeekend = "RUSH WEEKEND" },
			nxt = { giant = "GIANT in {time}", titanHour = "TITAN HOUR in {time}", rushWeekend = "RUSH in {time}" },
			fmtMS = "{m}:{s}",
			fmtHM = "{h}h {m}m",
			fmtDH = "{d}d {h}h",
			title = "EVENT TIMES",
			hint = "Times are in your own time.",
			now = "NOW",
			rowGiant = "Giant  {day} {time}",
			rowWins = "Wins {n} / {max}",
			rowBeaten = "Wins {n} / {max}. You beat this one!",
			rowEnds = "Boss Hours end {date}",
			rowTitan = "Titan Hours  {day}",
			rowTitanLeft = "{times}",
			rowTitanNone = "None left today",
			rowRush = "Rush Weekend",
			rowRushSpan = "{d1} {t1} to {d2} {t2}",
			today = "today",
			tomorrow = "tomorrow",
			days = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" },
			months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
			fmtDate = "{day} {d} {mon}", -- "Sun 13 Dec"
			fmtTime = "{h}:{mm} {ap}", -- "2:30 PM"
			fmtTimeHour = "{h} {ap}", -- "2 PM" (on the hour)
			am = "AM",
			pm = "PM",
			timesJoin = ", ",
			chipLabel = "Events",
			tabEvents = "EVENTS", -- the Rewards screen's third tab (the hours list; the manager 2026-12-02: "Put it in Rewards")
		},
		-- M7 W2 (gui-designer A, 2026-12-02): zone goals (Ui/ZoneGoal, Controllers/Ring; spec m7-spec.md 6.1, 6.2). {n} the zone, {power} the number
		-- (Kit.commas). (ringGiant removed M7R2-B, the manager 2026-12-02.)
		zoneGoal = {
			next = "ZONE {n} at {power}",
			nextCompact = "ZONE {n}: {power}", -- {power} compact: 2.5K, 1M (M7 HUD: the bottom-right chip never truncates)
			nextShort = "ZONE {n}",
			rebirth = "REBIRTH at {power}",
			rebirthCompact = "REBIRTH: {power}",
			rebirthShort = "REBIRTH",
			ready = "ZONE {n} READY!",
		},
		-- M7 W2 (gui-designer A): the Huss Meter bar (Ui/MeterBar; spec 5). {n} / {max} the count, {time} M:SS.
		meter = {
			title = "SERVER HUSS METER", -- METER-NAME (the manager, 2026-12-02)
			count = "{n} / {max}",
			near = "ALMOST! {n} / {max}",
			rest = "RESTING {time}",
			full = "FULL! 2x POWER",
			fmtMS = "{m}:{s}",
			reward = "{what} {n} MIN", -- METER-REWARD: what a fill gives, from Config.Meter.REWARD ({what} = ui.boosts[key])
		},
		-- M7 W2 (gui-designer B's lines, applied by A): the pet tiles (Ui/PetTile), the bonus chips (Ui/BonusChips), the giant's FIGHT face (Ui/FightOverlay)
		petTile = {
			fightLost = { say = "2 more hearts would help.", free = "Extra Hearts upgrade: {price}", pet = "Heart Hedgehog: +2 hearts in every fight." },
			offlineCapped = { say = "Your pads were full for {t}.", free = "Pad Vault upgrade: {price}", pet = "Vault Hamster: pads hold 4 hours more." },
		},
		bonusChips = { hearts = "+{n}", vault = "Vault Hamster: +{cash}", mole = "x2", pig = "x2", duck = "FULL SPEED", badger = "x1.5" },
		couldHave = { cash = "With {pet}: {with} instead of {now}", power = "With {pet}: +{with} Power instead of +{now}" }, -- M7 COULD-HAVE (PET_PROMPTS): the line under a collect for a player without the pet
		giantBeaten = "BEATEN. Next in {time}",
		perSecond = "/s",
		cashPrefix = "$",
		percent = "%",
		tiles = { rebirth = "REBIRTH", settings = "SETTINGS", bag = "BAG", shop = "SHOP", upgrades = "UPGRADES", pets = "PETS", rewards = "REWARDS", speed = "SPEED", carry = "CARRY SPEED" }, -- speed / carry: REL-HUD-3 (the upgrade shortcut chip: Run Speed, and Carry Speed while carrying); rewards: M5 (D 10, the BAG tile's slot)
		robuxPrefix = "R$ ", -- Kit.Price (the Robux glyph stand-in, kit board 02)
		-- M2-12 (scripter, TEAM CALL M2-12-3): the plain words of the base and bag interact prompts and the Sell button.
		lockedSpots = { rebirth = "REBIRTH {n}", extra = "EXTRA SPOTS", robux = "R$", robuxPrice = "R$ {n}", rebirthAction = "REBIRTH", extraAction = "SEE PRICE" }, -- LOCKED-SPOTS: the world labels on a locked base spot
		baseActions = { sell = "SELL", swap = "SWAP", pickUp = "PICK UP", boss = "BOSS", bag = "BAG", crate = "CRATE", take = "TAKE", drop = "DROP" }, -- REL-CARRY-2 / 10: drop = the carried boss put on the ground
		boss = {
			zone = "ZONE {n}  {name}",
			level = "LEVEL {n}",
			earnsNow = "Earns now",
			after = "After",
			upgrade = "UPGRADE",
			pickUp = "PICK UP",
			maxLevel = "MAX LEVEL",
			sell = "SELL ${amount}", -- M6 N12: sell the placed boss from its panel
			capLine = "Beat {zone} to unlock more levels", -- M6-ORC-ROO: the day-7 special at its level cap ({zone} = the zone that opens more)
			capLevel = "Level {a} / {b}", -- M6-ORC-ROO: the day-7 special under its cap ({a} = level, {b} = the cap)
		},
		-- M5 UF-2 (applied at G3): the fun pass's words (Ui/ScreenFun.word)
		fun = { lv = "LV {n}", newBoss = "NEW!", multFmt = "x{n}", rebirthRibbon = "REBIRTH {n}!", youGot = "YOU GOT", rebirthSub = "Power on every huss",
			gotIt = "GOT IT!", thanks = "THANKS!", rebirthPower = "x{n} POWER", rebirthSpot = "+1 BOSS SPOT", rebirthCash = "x{n} CASH",
			rebirthNeed = "Reach {n} Power to rebirth", bannerStart = "BEST START", bannerCash = "MOST CASH", autoSticker = "AUTO", perHuss = "per huss", bagBar = "STRENGTH {a} / {b}" },
		-- M3-F6-2 (gui-designer, 2026-11-28): the Upgrades panel. {a} = now, {b} = next, {n} = level, {max} = top level.
		upgrades = {
			title = "UPGRADES",
			hint = "Everything you buy with cash is here: your bag, your training and your base.", -- M5 P5: the one place to spend cash
			withPet = "{label}, with {pet}", -- M6-PET-2: a row whose numbers include an owned pet's bonus says which pet
			sections = { punch = "PUNCH", move = "MOVE", fight = "FIGHT", cash = "CASH" }, -- M5 UF-2 (applied at G3): the four groups
			-- M5 UF-2 (applied at G3): the words under the numbers, then the NOW and NEXT strings; {a} = now, {b} = next
			nn = {
				strength = { label = "Power per punch", now = "x{a}", next = "x{b}" },
				speed = { label = "Seconds to fill the hold bar", now = "{a} s", next = "{b} s" },
				walk = { label = "Run speed", now = "{a}", next = "{b}" },
				carry = { label = "Carry speed, % of your run", now = "{a}%", next = "{b}%" },
				focus = { label = "Bigger Perfect zone", now = "+{a}%", next = "+{b}%" },
				hearts = { label = "Hearts in a fight", now = "{a}", next = "{b}" },
				mult = { label = "Power gain multiplier", now = "x{a}", next = "x{b}" },
				cash = { label = "Boss income multiplier", now = "x{a}", next = "x{b}" },
				vault = { label = "Hours of cash a pad holds", now = "{a} h", next = "{b} h" },
			},
			level = "LEVEL {n} / {max}",
			maxed = "MAX",
			badge = "!", -- on the HUD slot while something is affordable
			resetNote = "A rebirth sets these back to level 1.",
			effects = {
				strength = "Power per punch x{a} -> x{b}",
				speed = "Hold bar fills in {a} s -> {b} s",
				walk = "Run speed {a} -> {b}",
				carry = "Carrying runs at {a}% -> {b}% of your speed",
				focus = "Perfect zone +{a}% -> +{b}%",
				hearts = "{a} hearts in a fight -> {b}",
				mult = "Power gain x{a} -> x{b}",
				cash = "Boss income x{a} -> x{b}",
				vault = "Pads hold {a} h of cash -> {b} h",
			},
			effectsMax = {
				strength = "Power per punch x{a}",
				speed = "Hold bar fills in {a} s",
				walk = "Run speed {a}",
				carry = "Carrying runs at {a}% of your speed",
				focus = "Perfect zone +{a}%",
				hearts = "{a} hearts in a fight",
				mult = "Power gain x{a}",
				cash = "Boss income x{a}",
				vault = "Pads hold {a} h of cash",
			},
		},
		bag = {
			title = "PUNCHING BAG",
			strength = "PUNCH STRENGTH  LEVEL {n}",
			strengthBody = "Each bag punch gives x{v} Power.",
			strengthNext = "Next level: x{v}.",
			speed = "PUNCH SPEED  LEVEL {n}",
			speedBody = "The hold bar fills in {s} s.",
			speedNext = "Next level: {s} s, on the bag and in fights.",
			maxed = "MAX LEVEL",
			auto = "AUTO PUNCH",
			autoBody = "The bag punches itself while you stand on your bag pad.",
			perfect = "PERFECT AUTO PUNCH",
			perfectBody = "Every auto tap is a Perfect: twice Auto Punch's Power.",
			on = "ON",
			off = "OFF",
			buy = "BUY",
			-- M5 P5: the bag panel shows the bag only; Punch Strength and Speed are bought on the Upgrades screen
			tierTitle = "{name}  TIER {n} / {max}",
			tierBody = "Every bag punch gives x{v} Power. Your bag gets a new look every {k} Punch Strength levels.",
			nextTier = "Next: {name} at Punch Strength level {n}.",
			topTier = "This is the top bag.",
			upgrades = "UPGRADES",
		},
		-- M5 G9: the action badge on a HUD slot (Config.Alerts says when)
		alerts = { badge = "!" },
		away = {
			title = "WHILE YOU WERE AWAY",
			away = "Away for {t}.",
			earned = "Your bosses earned",
			collect = "COLLECT",
			hm = "{h} h {m} min",
			h = "{h} h",
			m = "{m} min",
		},
		rebirth = {
			title = "REBIRTH {n}",
			bar = "POWER {p} / {r}",
			barMax = "ALL REBIRTHS DONE",
			resets = "REBIRTH RESETS",
			keep = "YOU KEEP",
			get = "YOU GET",
			resetsBody = "Your Power\nYour earned cash and the cash on your pads\nPunch Strength, Speed and every upgrade\nEvery boss you beat, with its levels",
			keepBody = "Your passes\nYour {spin} spin tickets\nYour {bought} bought bosses at their levels (they go back on your spots; collect their pads first, pad cash resets)\n${cash} bought cash (bought cash you already spent is not returned)",
			getBody = "Bag Power x{power}\nBoss income x{income}\n{spots}{carry}A rebirth star by your name",
			spotsLine = "+1 boss spot ({n} spots)\n",
			button = "REBIRTH",
			confirmTitle = "REBIRTH NOW?",
			confirmText = "REBIRTH RESETS: your Power, your earned cash and the cash on your pads, Punch Strength, Speed and every upgrade, and every boss you beat, with its levels.\nYOU KEEP: your passes, your {spin} spin tickets, your {bought} bought bosses at their levels (they go back on your spots; collect their pads first, pad cash resets) and ${cash} bought cash (bought cash you already spent is not returned).\nYOU GET: bag Power x{power}, boss income x{income}, {spots}{carry}and a rebirth star by your name.\nThis can't be undone.",
			spotsInline = "+1 boss spot ({n} spots), ",
			carryLine = "Carry {n} bosses at once\n", -- M7 W2 (CARRY_STACK): one line of YOU GET at rebirth 1 (2 bosses) and rebirth 2 (3)
			carryInline = "carry {n} bosses at once, ",
			cancel = "CANCEL",
			done = "REBIRTH {n}! Your new run starts now.",
			-- M7.5 (spec 3.6, m7-numbers 2.2): the last line of YOU KEEP while ZONE7 is on ({zone} the newest zone, {n} the level its win opens for specials)
			zoneBeaten = "Zone {zone} beaten: your specials can reach level {n}",
			zoneNotBeaten = "Beat Zone {zone} once: specials go to level {n}", -- M7.5 friction F2: shown only once zone {zone} - 1 is beaten (was "Zone {zone} not beaten yet")
		},
		settings = { title = "SETTINGS", music = "MUSIC", effects = "EFFECTS", less = "-", more = "+", shake = "SCREEN SHAKE", reducedMotion = "REDUCED MOTION" }, -- shake, reducedMotion: UI look pass (m3-feel.md Settings rows)
		-- ADMIN-GIFT (scripter-gift, 2026-12-02): the creator's pet gift panel (only the creator ever sees it) and the receiver's toast.
		-- {from} = the giver's user name, {pet} = Names.pets, {name} = a player's name, {id} = a UserId.
		adminGift = {
			tile = "GIFT", title = "GIVE PETS", give = "GIVE", remove = "REMOVE", bought = "BOUGHT", none = "Nobody else is here.",
			toast = "{from} gave you {pet}!", gave = "Gave {pet} to {name}.", took = "Took {pet} back from {name}.",
			byId = "NOT IN THIS SERVER: USER ID", idHint = "user id", find = "FIND", pend = "SAVE GIFT", waiting = "WAITING",
			pended = "{pet} waits for {name} ({id}): it is theirs when they next join.", unpended = "{pet} is no longer waiting for {name}.",
			pendingNone = "No gifts waiting for {name} ({id}).", pendingFor = "Waiting for {name} ({id}):",
			reasons = { bad = "That did not work.", rate = "Slow down a little.", target = "That player left.", owned = "They already have it.",
				notGifted = "That pet was bought, not given.", save = "Could not save. Try again." },
		},
		-- M3-F9-6 (gui-designer): the Pets screen. {x} marks a number the view fills in.
		petsScreen = {
			unfollowAll = "UNFOLLOW ALL", -- M5 G2 (M5-ZC-1 patch)
			title = "PETS",
			following = "FOLLOWING {n} OF {max}",
			hint = "Every pet you own helps all the time. Up to {max} follow you.",
			owned = "OWNED",
			soon = "COMING SOON",
			follow = "FOLLOW ME",
			followOn = "FOLLOWING",
			limit = "Only {max} pets can follow you. Tap FOLLOWING on one to make room.",
			limitPad = "Only {max} pets can follow you. Choose FOLLOWING on one to make room.", -- REL-CONSOLE: the gamepad words (Kit.padText)
			reasons = { bad = "That didn't work.", notOwned = "Buy that pet first.", tooMany = "Only {max} pets can follow you.", save = "Couldn't save. Try again." },
			benefit = {
				pet_power = "2x POWER",
				pet_cash = "2x CASH",
				pet_zoom = "1.25x SPEED",
				pet_brawler = "1.5x DAMAGE",
				pet_guard = "+2 HEARTS",
				pet_focus = "PERFECT +25%",
				pet_vault = "PADS +4 HOURS",
			},
			desc = {
				pet_power = "Every bag punch gives double Power.",
				pet_cash = "Every boss you own earns double.",
				pet_zoom = "Run faster, and carry a boss at full run speed.",
				pet_brawler = "Your punches hit fight bosses 1.5x harder.",
				pet_guard = "Two extra hearts in every fight.",
				pet_focus = "The Perfect zone is 25% wider, on the bag and in fights.",
				pet_vault = "Pads hold 4 h 30 min of cash instead of 30 min.", -- REL75-OFF-1: base cap 30 min (Config.Base.PAD_CAP_S) + 4 h
			},
		},
		-- M2-17 (gui-designer, 2026-11-25): the wave B screens. {x} marks a number or name the view fills in.
		bought = "BOUGHT",
		prices = { pass_auto_punch = 249, pass_perfect_auto_punch = 399, pass_auto_collect = 99, pass_2x_power = 349, pass_2x_cash = 349, pass_fast_carry = 149, pass_extra_spots = 249, pass_starter_pack = 99, product_cash_small = 29, product_cash_medium = 79, product_cash_large = 199, product_cash_huge = 399, product_spin_1 = 49, product_spin_3 = 129, product_spin_10 = 399 }, -- display fallback; Config.Shop.PRICES wins when M2-18 fills it
		confirm = {
			sellTitle = "SELL THIS BOSS?",
			swapTitle = "SWAP BOSSES?",
			sellText = "{boss}, level {n}, is sold for ${amount}.\n\nYou can't get it back.",
			swapText = "{boss}, level {n}, is sold for ${amount} and the boss you carry takes its spot.",
			boughtLine = "\n\nThis boss was bought with Robux.\nSelling it is for good.",
			titanLine = "\n\nThis boss is a Titan.\nSelling it is for good.", -- M6 N12: the precious card (a Titan)
			preciousText = "{boss}, level {n}, earns ${income}/s.\n\nSell it for ${amount}? You can't get it back.", -- M6 N12: the precious card
			holdSell = "HOLD TO SELL ${amount}", -- M6 N12: the precious card's hold-to-sell button
			sell = "SELL ${amount}",
			swap = "SWAP",
			cancel = "CANCEL",
			-- REL-CARRY-2 / 10: the DROP card (Ui/DropConfirm). A fight boss lies on the ground for {seconds} (Config.Carry.GRAB_S), as
			-- after a hazard hit; a crate or spot boss goes back where it was
			dropTitle = "DROP THIS BOSS?",
			dropText = "{boss}, level {n}, goes on the ground.\n\nWalk into it or press GRAB within {seconds} seconds to pick it up again.\nAfter that it is gone.",
			dropCrateText = "{boss}, level {n}, goes back in your crate.",
			dropSpotText = "{boss}, level {n}, goes back on its spot.",
			dropBoughtLine = "\n\nThis boss was bought with Robux.\nIt stays yours.",
			dropTitanLine = "\n\nThis boss is a Titan.\nIf you don't pick it up in {seconds} seconds, it is gone for good.",
			dropPackLine = "\n\nYour raptor pack runs off. It won't come back for this carry.", -- M7.5 friction F3: a fight boss dropped in a Stampede
			holdDrop = "HOLD TO DROP",
			confirmDrop = "DROP",
		},
		notices = {
			notSaving = "Your progress is not being saved right now.",
			savingChip = "NOT SAVING", -- M6 UI-1 (save-fix A2): the short HUD chip while the profile is not saving
			saveFailed = "Saving failed. Trying again.",
			spotsFull = "Your base is full. Free a spot first.",
			spotsFullOffer = "Your base is full. Extra Spots in the shop adds two.",
			crateDelivered = "A boss was sent to your crate.",
			rebirthNotReady = "Not enough Power to rebirth yet.",
			quoteStale = "Cash pack prices were refreshed.",
			promptBusy = "You can't buy right now.",
		},
		-- M2-20 (gui-designer, 2026-11-26): the wave C screens (shop, Lucky Spin, Starter Pack offer). {x} marks a number the view fills in.
		shop = {
			title = "SHOP",
			passes = "PASSES: BOUGHT ONCE, KEPT THROUGH REBIRTH",
			spinSection = "THE LUCKY BOSS SPIN",
			packs = "CASH PACKS: THE AMOUNT YOU GET IS ON THE BUTTON",
			owned = "OWNED",
			seeOdds = "SEE THE ODDS",
			petsTitle = "PETS",
			seePets = "SEE THE PETS",
			robux = "R$ {n}",
			pack = "{amount}  R$ {n}",
			waiting = "...",
			boughtCash = "BOUGHT CASH",
			boughtCashBody = "Bought cash you have not spent comes with you through rebirth. Earned cash is always spent first.",
			desc = {
				pass_auto_punch = "The bag punches itself while you stand on its pad.",
				pass_perfect_auto_punch = "Every auto tap is a Perfect. Includes Auto Punch.",
				pass_auto_collect = "Your boss pads' cash comes to you every 10 seconds while you're in the game.",
				pass_2x_power = "Every bag punch gives double Power.",
				pass_2x_cash = "Every boss you own earns double.",
				pass_fast_carry = "Carry at full run speed on the lane.",
				pass_extra_spots = "+2 boss spots.",
				pass_starter_pack = "$100,000 and a Headbutt Ram. Kept through rebirth.",
				product_cash_small = "22 minutes of your boss income.",
				product_cash_medium = "90 minutes of your boss income.",
				product_cash_large = "6 hours of your boss income.",
				product_cash_huge = "18 hours of your boss income.",
				spin_card = "Six bosses a zone. See the odds, then spin.",
				pets_card = "Pets with perks: Power, cash, speed and more.",
			},
		},
		spin = {
			title = "LUCKY BOSS SPIN",
			zone = "ZONE {n}",
			beatFirst = "Beat a boss first",
			note = "Every spin gives one of these six bosses. The odds never change.",
			pickZone = "Pick a zone you have beaten.",
			spin = "SPIN",
			tickets = "TICKETS {n}",
			buy = "x{k}  R$ {n}",
			odds = "{p}%",
			won = "You won {boss}! It is in your crate.",
			again = "Spinning...",
		},
		starter = {
			title = "STARTER PACK",
			cash = "CASH",
			earns = "{n}/s",
			note = "Bought once. Both are kept through rebirth.",
			buy = "BUY R$ {n}",
		},
		-- M4-Q1 fix 5: Ui/Toasts on a lost fight (Fight.State loss, not a death or leave)
		-- M5-C-1 (m5-contract.md section 6): every M5 string. {x} marks a value the view fills in.
		fightBack = { counter = "COUNTER!", dodge = "DODGE!", letGo = "Tap or let go!", letGoPad = "RT or let go!" }, -- M5 W5 (friction F2): the tag on the Huss button says a tap counts too
		boosts = { power2x = "2x POWER", income2x = "2x CASH", left = "{n}m" },
		rewards = { boostChip = "{x}x {time}", title = "REWARDS", daily = "DAILY REWARDS", day = "DAY {n}", claim = "CLAIM", claimed = "CLAIMED", nextIn = "Next reward in {time}", afterTutorial = "Finish the tutorial to claim Day 1", cash = "+{cash}", boostPower = "2x Power {n} min", boostCash = "2x Cash {n} min", epicBoss = "Epic boss", groupTitle = "Join the group: +cash and 2x Power for 30 min", join = "JOIN", tryAgain = "TRY AGAIN", groupUpdating = "Roblox is still updating. Try again in a minute.", groupPending = "Your request is waiting for approval.", groupDone = "Group reward claimed", inviteTitle = "Invite friends: +cash and 2x Cash for each friend who joins and places a boss", invite = "INVITE", inviteUnavailable = "Invites aren't available on this account", inviteSent = "Invites go out as notifications", inviteCount = "Friends who joined: {n} (today {m}/{cap})", inviteHow = "Your friend gets {friend} when they finish the tutorial. You get {cash} + 2x Cash {n} min when they place their first boss.", inviteWaiting = "Rewards on the way: {p}", invitePrompt = "Come punch bosses with me!", friendJoined = "Your friend {name} joined! +{cash}", welcome = "A friend invited you: +{cash} and 2x Power for 15 min", reasonClaimed = "Already claimed today.", reasonOnce = "You already got the group reward.", reasonError = "Something went wrong. Try again.", reasonWait = "Wait a moment.", reasonState = "Not right now.", reasonStale = "Rewards were refreshed.", reasonSave = "Couldn't save. Try again.", nextWeek = "NEXT WEEK", nextUnknown = "???", comingSoon = "COMING SOON", giveStar = "+1 STAR", giveBack = "BACK!", boostTile = "2x {n}m", claimDay = "CLAIM DAY {n}", groupHead = "JOIN THE GROUP", inviteHead = "INVITE FRIENDS", thanks = "THANKS!", newBoss = "NEW!", timeHM = "{h}h {m}m", timeM = "{m}m" },
		playtime = { tabDaily = "DAILY", tabPlaytime = "PLAYTIME", played = "Played today: {time}", nextIn = "Next gift in {time}", at = "{m} MIN", claim = "CLAIM", claimed = "CLAIMED", chipReady = "GIFT!", allDone = "All gifts claimed! New gifts in {time}", held = "Finish the tutorial to open gifts", paused = "Paused: move to keep the clock going", readyIn = "Ready in {time}", cash = "+{cash}", boostPower = "2x Power {n}m", boostCash = "2x Cash {n}m", plusBoostCash = "+2x Cash {n}m", carryOver = "Gifts from yesterday: +{cash}", carryOverBoost = "Gifts from yesterday: {boost}", bigGift = "BIG GIFT!", reasonNotYet = "Not ready yet.", reasonClaimed = "Already claimed.", reasonState = "Not right now.", reasonSave = "Couldn't save. Try again.", reasonError = "Something went wrong. Try again.", timeMS = "{m}:{s}", timeHM = "{h}h {m}m", timeM = "{m}m" }, -- PTR-3 (requirements/playtime-rewards.md section 6.6): the PLAYTIME tab, the countdown chip and the claim lines
		tutorial = { distance = "{n} studs", walkToBag = "Walk to your punching bag", firstHuss = "Tap HUSS!", holdRelease = "Hold... let go on the YELLOW!", holdNice = "Nice! Keep practising", powerGoal = "Get {n} Power", powerChip = "Power {have} / {need}", goToBoss = "Go beat the {boss}!", counter = "It's attacking! Tap or let go NOW!", counterRetry = "Too slow! Tap while it's red!", counterLost = "Tap while it's red to win!", firstHussPad = "Press RT to HUSS!", counterPad = "It's attacking! Press RT or let go NOW!", counterRetryPad = "Too slow! Press RT while it's red!", counterLostPad = "Press RT while it's red to win!", winLost = "Get more Power, then try again", carryHome = "Carry it home!", carryHazard = "Watch the {hazard}! Go when it passes", carryDropped = "Pick it up again!", place = "Put it on a spot", collect = "Walk over your cash", bossUpgrade = "Upgrade your boss: it earns more", upgradesScreen = "Spend cash on upgrades here", upgradesStrength = "Strength = more Power every huss", petsTile = "Pets give you bonuses", rebirthTile = "Rebirth at {power} Power for 2x Power", done = "Tutorial done!", claim = "CLAIM", skip = "Skip", skipConfirm = "Skip the tutorial? You won't get its reward.", skipYes = "SKIP", skipNo = "KEEP GOING" },
		zoneCard = { newZone = "NEW ZONE!", zone = "ZONE {n}", from = "Bosses from {power} Power", you = "You: {power}", watchOut = "Watch out: {hazard}", visitors = "Visitors from other zones: {n}%", rush = "RARE RUSH", titan = "TITAN", pair = "{a} or {b}" }, -- M7.5: pair = a tier of zone 7 with two creatures (one odds row at the tier's share)
		-- M7.5 (M75-UI): the Stampede's two plates (Ui/Stampede). start: once per session (economy 7.4); packLost: spec 3.8, exactly these words (the world label over the boss reads it too)
		stampede = { start = "STAMPEDE! Run it home!", packLost = "PACK LOST" },
		carry = { stackFirst = "2 ON YOUR HEAD!", stackCount = "x{n}" }, -- M7 CARRY_STACK (W2 merge): the one-time pop on the first stacked win; the top label's count
		toasts = { fightLost = "Too strong! Get more Power at your bag.", nextGoal = "Next: get {power} Power, then beat a {boss}!", clockHurry = "Hurry! Beat it before time runs out!", timeUp = "Time's up! Get more Power and try again." }, -- M5 W5: nextGoal after the tutorial (friction F1); the fight clock's lines (m5-fight-rules-2)
		fightClock = { timeUp = "TIME!", secs = "{s}s" },
		reasons = {
			zone = "Beat a boss in that zone first.",
			tickets = "You have no spin tickets.",
			restricted = "Not right now.",
			cancelled = "Purchase cancelled.",
			stale = "Cash pack prices were refreshed.",
			upgradeStale = "Updated. Tap again.", -- REL-UPG-3: an Upgrades buy refused 'stale' (the panel's levels were behind; now they are not)
			busy = "You can't buy right now.",
			owned = "You already own that.",
			needAuto = "You need Auto Punch first.",
			unknown = "That isn't for sale yet.",
			cash = "Not enough cash.",
			cap = "Already at the top level.",
			specialCap = "Beat a new zone to unlock more levels.", -- M6-ORC-ROO: Boss.Upgrade on the day-7 special at its level cap
			range = "Move closer.",
			notYours = "That isn't yours.",
			place = "Stand on your bag pad.",
			pass = "You need the pass for that.",
			state = "Not right now.",
			spot = "That spot isn't free.",
			full = "Your base is full.",
			power = "Not enough Power.",
			max = "You are at the top rebirth.",
			cooldown = "Wait a moment.",
			taken = "Someone is already fighting that boss.", -- REL-BOSS-1: Fight.Start refused 'taken'
			save = "Couldn't save. Try again.",
			none = "Nothing to collect.",
			fight = "Not during a fight.",
			carrying = "Put your boss down first.",
			carryingFull = "Hands full! Place a boss first.", -- M7 CARRY_STACK: a 'carrying' refusal while the stack limit is 2+ (W2 merge)
			included = "A pet already gives you that.",
			bad = "That didn't work.",
			generic = "That didn't work.",
			notSaving = "Saving is paused. Try again in a moment.", -- M6-SAVE-FIX A2: a Robux product while the profile is not saving
			serverFull = "This server is full right now. Please rejoin.", -- M6-SAVE-FIX A1: the kick line when no plot frees in 40 s
		},
	},
}
