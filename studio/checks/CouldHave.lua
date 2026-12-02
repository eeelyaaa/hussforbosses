if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- CouldHave (gui-couldhave, M7, 2026-12-02): the "you could have had" line (flag PET_PROMPTS; requirements/m7-could-have.md; decisions.md,
-- "The manager adds 'you could have had' lines" and TEAM CALLs M7-CH-1..). Two halves in one file, chosen by the mode:
--   PLAY MODE (server; installed by studio/checks/GoalsInstall.lua into ServerStorage.TmpChecks, after Gate "install"):
--     require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.CouldHave)({ phase = "a" })
--     a  Config.PetPrompts.COULD_HAVE lists only pets with a clean multiplier; the server's caps in order (off, bad pet, tutorial, stand-in id, price,
--        owned: NEVER for an owner, busy: a fight / an open Robux prompt / a pending line or tile, the first 5 minutes, session, gap, same pet, a
--        pet tile in the last 2 minutes); the ask records session counters only (nothing in the save, no tile cap used); reports (opened once, only
--        its pass, the window), Shop.Buy's offer = attribution only, "bought"; analytics OfferShown offer couldHave shown / opened / bought;
--        the flag off: nothing; OfferForce = couldHave lifts only the time caps; Net entry Shop.CouldHave
--   EDIT MODE (client; studio lock held, after a sync):  require(game.ServerStorage.DevSync:Clone()).run("checks/CouldHave.lua")
--     At 874x402, 640x300, 1024x768 and desktop 1280x720 with the seams (CouldHave._on / _owned / _sendFn / _now / _blocked, BonusChips._on):
--     U1 flag off / owner / blocked / a pet with no clean multiplier: nothing is asked and nothing drawn; U2 the words and the numbers (real amount x
--     the real multiplier of Config.Pets.BENEFITS, both pets, changes with the config, 0 / junk = no line); U3 one ask at a time, drawn only on { ok },
--     the refusals back off; U4 the line: gold, 14 px, 44 px target, inside the screen, clear of the thumbstick and the Huss / jump buttons, no string
--     cut, stud audit; U5 the tap opens that pet's card (Penny Pig / Muscle Mole), reports Shop.OfferSeen { key, offer = couldHave }, nothing
--     prompts until BUY, and a BUY carries the offer; U6 the line leaves by itself and when a screen opens; U7 both skins carry the words.
-- Leaves nothing behind (HUD destroyed, seams cleared).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local RunService = game:GetService("RunService")

if RunService:IsRunning() then
	-- ======================================================= SERVER =======================================================
	local L = {}
	require(game.ServerStorage.TmpChecks.CheckLib)(L)
	local Config, Fight, Carry, Session, Ids, Shop = L.Config, L.Fight, L.Carry, L.Session, L.Ids, L.Shop
	local SSS = game:GetService("ServerScriptService")
	local Offers = require(SSS.Systems.Offers)
	local Passes = require(SSS.Systems.Passes)
	local Analytics = require(SSS.Systems.Analytics)
	local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
	local PP = Config.PetPrompts
	local CH = PP.COULD_HAVE
	local s = L.s
	local ctx = L.begin("CouldHave", ARGS)
	local p = ctx.p
	local CASH, POWER, GUARD = "pass_2x_cash", "pass_2x_power", "pass_pet_guard"
	local function prof() return Session.get(p) :: any end
	local p0 = prof()
	local saved = { leftAt = p0.leftAt, tutorialDone = p0.tutorialDone, tutorialStep = p0.tutorialStep, offers = table.clone(p0.offers or {}) }
	local ids0 = { cash = Config.Shop.IDS[CASH], power = Config.Shop.IDS[POWER] }
	local ch0 = { GAP_S = CH.GAP_S, PER_PET_S = CH.PER_PET_S, PER_SESSION = CH.PER_SESSION, MIN_SESSION_S = CH.MIN_SESSION_S, AFTER_TILE_S = CH.AFTER_TILE_S }

	local function stubPrices()
		Shop.setInfoFn(function(_kind, _id) return { PriceInRobux = 99 } end)
		for _, k in ipairs({ CASH, POWER, GUARD }) do if Shop.cachedPrice(k) == nil then Shop.readPrice(k) end end
		Shop.setInfoFn(nil)
	end
	local function setLeftAt(t) Session.mutate(p, function(x: any) x.leftAt = t end) end
	local function setTutorial(done)
		Session.mutate(p, function(x: any) x.tutorialDone = done; x.tutorialStep = if done then #Ids.TUTORIAL_STEPS else 1 end, Session.claim("Tutorial"))
	end
	local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
	local function ready()
		clearCarry()
		L.passesOff(ctx)
		Offers.forceForTest(nil)
		Offers.resetForTest(p)
		Offers.setJoinAtForTest(p, os.clock() - 400)
		setLeftAt(os.time() - 3600)
		setTutorial(true)
		stubPrices()
		for k, v in pairs(ch0) do CH[k] = v end
		task.wait(0.1)
	end
	local function lines(n0, result)
		local n = 0
		for i = n0 + 1, #Analytics.log do
			local e = Analytics.log[i]
			if e.kind == "custom" and e.name == "OfferShown" and e.fields and e.fields.CustomField01 == "couldHave" and e.fields.CustomField02 == result then n += 1 end
		end
		return n
	end
	local function closePrompt() local pr = Shop.promptOpen(p); if pr then Shop.promptClosed(p, pr.id, false) end end

	-- 0. config and the remote
	local clean = true
	for pet, spec in pairs(CH.PETS) do
		local b = Config.Pets.BENEFITS[pet] and Config.Pets.BENEFITS[pet][spec.field]
		clean = clean and b ~= nil and typeof(b.mult) == "number" and b.mult > 1 and b.add == nil and Config.Pets.PASS[pet] ~= nil and (spec.gain == "cash" or spec.gain == "power")
	end
	L.check(ctx, "a1 COULD_HAVE lists only pets whose benefit is a clean multiplier of the gain (Penny Pig x2 cash, Muscle Mole x2 Power), each with its pass",
		clean and CH.PETS.pet_cash ~= nil and CH.PETS.pet_power ~= nil and CH.PETS.pet_zoom == nil and CH.PETS.pet_vault == nil and CH.PETS.pet_guard == nil)
	local spec = Net.FAMILIES.Shop.CouldHave
	L.check(ctx, "a2 Net: Shop.CouldHave is a two-way event with a rate and a payload comment", spec ~= nil and spec.dir == "both" and typeof(spec.rate) == "number" and typeof(spec.payload) == "string")

	-- 1. caps, in order
	ready()
	L.check(ctx, "a3 ready: Penny Pig's line may show (nil)", Offers.canShowCouldHave(p, "pet_cash") == nil, Offers.canShowCouldHave(p, "pet_cash"))
	L.check(ctx, "a4 a pet that is not a clean multiplier of a collect (Rocket Duck, Vault Hamster, junk): 'bad'",
		Offers.canShowCouldHave(p, "pet_zoom") == "bad" and Offers.canShowCouldHave(p, "pet_vault") == "bad" and Offers.canShowCouldHave(p, "nope") == "bad")
	setTutorial(false)
	L.check(ctx, "a5 the tutorial not done: 'tutorial'", Offers.canShowCouldHave(p, "pet_cash") == "tutorial")
	setTutorial(true)
	Config.Shop.IDS[CASH] = 0
	L.check(ctx, "a6 the pass id a stand-in: 'standIn'", Offers.canShowCouldHave(p, "pet_cash") == "standIn")
	Config.Shop.IDS[CASH] = ids0.cash
	Shop._resetPrices()
	L.check(ctx, "a7 the real price not loaded: 'price' (the line never shows without it)", Offers.canShowCouldHave(p, "pet_cash") == "price")
	stubPrices()
	L.passesOff(ctx, { [CASH] = "on" })
	L.check(ctx, "a8 NEVER for an owner: the pet owned = 'owned' (the other pet still allowed)", Offers.canShowCouldHave(p, "pet_cash") == "owned" and Offers.canShowCouldHave(p, "pet_power") == nil)
	local okAsk, whyAsk = Offers.askCouldHave(p, "pet_cash")
	L.check(ctx, "a9 an ask for an owner: refused 'owned', nothing pending, nothing counted", okAsk == false and whyAsk == "owned" and Offers.pending(p) == nil and Offers.session(p).couldHave.n == 0)
	L.passesOff(ctx)
	local okP = Shop.prompt(p, POWER)
	L.check(ctx, "a10 an open Robux prompt: 'busy'", okP and Offers.canShowCouldHave(p, "pet_cash") == "busy", s(okP))
	closePrompt()
	Offers.setJoinAtForTest(p, os.clock() - 100)
	L.check(ctx, "a11 the first 5 minutes of a session: 'early'", Offers.canShowCouldHave(p, "pet_cash") == "early")
	setLeftAt(0)
	Offers.setJoinAtForTest(p, os.clock() - 400)
	L.check(ctx, "a12 a first session (never left) is held to the same 5 minutes, then allowed (the manager: the first 5 minutes of a first session)", Offers.canShowCouldHave(p, "pet_cash") == nil)
	Offers.setJoinAtForTest(p, os.clock() - 100)
	L.check(ctx, "a13 a first session's first 5 minutes: 'early'", Offers.canShowCouldHave(p, "pet_cash") == "early")
	ready()

	-- 2. the ask: pending, counters, no save write, no tile cap used
	local an0 = #Analytics.log
	local offers0 = table.clone(prof().offers or {})
	local ok1 = Offers.askCouldHave(p, "pet_cash")
	local sess = Offers.session(p)
	local pd = Offers.pending(p)
	L.check(ctx, "a14 the ask: true, one line counted, pending as 'couldHave' for Penny Pig's pass, analytics shown once",
		ok1 == true and sess.couldHave.n == 1 and sess.shown == 0 and pd ~= nil and pd.key == "couldHave" and pd.pass == CASH and lines(an0, "shown") == 1, s(ok1))
	local offers1 = prof().offers or {}
	local same = true
	for k, v in pairs(offers1) do same = same and offers0[k] == v end
	for k, v in pairs(offers0) do same = same and offers1[k] == v end
	L.check(ctx, "a15 nothing is written to the save (profile.offers unchanged) and no tile cap is used (session.shown 0)", same and sess.shown == 0)
	L.check(ctx, "a16 a second ask while it is open: 'busy'; a pet tile cannot show over it ('busy'); the tile's own caps are untouched",
		Offers.canShowCouldHave(p, "pet_power") == "busy" and Offers.canShow(p, "fightLost") == "busy")
	Offers.closePendingForTest(p)
	L.check(ctx, "a17 the line closed: the pet tile may show again (its caps untouched)", Offers.canShow(p, "fightLost") == nil, Offers.canShow(p, "fightLost"))
	L.check(ctx, "a18 any two lines at least GAP_S apart: the next ask (the other pet) is 'gap'", Offers.canShowCouldHave(p, "pet_power") == "gap")
	CH.GAP_S = 0
	L.check(ctx, "a19 gap passed: the other pet is allowed; the SAME pet within PER_PET_S is 'pet'", Offers.canShowCouldHave(p, "pet_power") == nil and Offers.canShowCouldHave(p, "pet_cash") == "pet")
	CH.PER_PET_S = 0
	Offers.askCouldHave(p, "pet_power"); Offers.closePendingForTest(p)
	Offers.askCouldHave(p, "pet_cash"); Offers.closePendingForTest(p)
	L.check(ctx, "a20 the session cap: after PER_SESSION (3) lines, 'session' for either pet", Offers.session(p).couldHave.n == 3 and Offers.canShowCouldHave(p, "pet_cash") == "session" and Offers.canShowCouldHave(p, "pet_power") == "session")
	-- a pet tile shown just before
	ready()
	Offers.forceForTest("fightLost")
	local tileOk = Offers.try(p, "fightLost")
	Offers.forceForTest(nil)
	Offers.closePendingForTest(p)
	L.check(ctx, "a21 a pet tile in the last AFTER_TILE_S: the line waits ('tile')", tileOk and Offers.canShowCouldHave(p, "pet_cash") == "tile", s(Offers.canShowCouldHave(p, "pet_cash")))
	-- OfferForce lifts the time caps only
	ready()
	Offers.askCouldHave(p, "pet_cash"); Offers.closePendingForTest(p)
	Offers.forceForTest("couldHave")
	local forcedOk = Offers.canShowCouldHave(p, "pet_cash") == nil
	L.passesOff(ctx, { [CASH] = "on" })
	local forcedOwned = Offers.canShowCouldHave(p, "pet_cash")
	Offers.forceForTest(nil)
	L.check(ctx, "a22 OfferForce = couldHave lifts the time caps (gap / same pet) but never 'owned'", forcedOk and forcedOwned == "owned", s(forcedOwned))

	-- 3. reports and attribution
	ready()
	an0 = #Analytics.log
	Offers.askCouldHave(p, "pet_cash")
	L.check(ctx, "a23 opened: a wrong pass key, the other tile's key, a junk offer: refused",
		not Offers.opened(p, { key = POWER, offer = "couldHave" }) and not Offers.opened(p, { key = CASH, offer = "fightLost" }) and not Offers.opened(p, { key = CASH, offer = 42 }))
	L.check(ctx, "a24 opened { key pass_2x_cash, offer couldHave } accepted ONCE; analytics opened once",
		Offers.opened(p, { key = CASH, offer = "couldHave" }) and not Offers.opened(p, { key = CASH, offer = "couldHave" }) and lines(an0, "opened") == 1)
	local pd2 = Offers.pending(p)
	L.check(ctx, "a25 tapping the line keeps the report window open for the card (window = OPEN_WINDOW_S)", pd2 ~= nil and pd2.window == CH.OPEN_WINDOW_S)
	table.clear(ctx.prompts)
	local why = Shop.buy(p, { key = CASH, offer = "couldHave" })
	local pd3 = Offers.pending(p)
	L.check(ctx, "a26 Shop.Buy { key, offer couldHave }: the usual prompt for pass_2x_cash (the pass's own id, one), attributed; the offer changes no price",
		why == nil and #ctx.prompts == 1 and ctx.prompts[1].id == Shop.id(CASH) and pd3 ~= nil and pd3.buyKey == CASH, s(why))
	local pr = Shop.promptOpen(p); if pr then Shop.promptClosed(p, pr.id, true) end
	L.passesOff(ctx, { [CASH] = "on" })
	Passes.hint(p, CASH)
	L.waitFor(function() return lines(an0, "bought") >= 1 end, 3)
	L.check(ctx, "a27 the pass confirmed: analytics bought once (offer couldHave)", lines(an0, "bought") == 1)
	L.passesOff(ctx)
	ready()
	table.clear(ctx.prompts)
	local why2 = Shop.buy(p, { key = CASH, offer = "couldHave" })
	L.check(ctx, "a28 Shop.Buy with a couldHave offer that was never shown: the prompt opens as without it, nothing attributed", why2 == nil and #ctx.prompts == 1 and Offers.pending(p) == nil)
	closePrompt()
	-- an unopened line's own window closes the slot
	ready()
	Offers.askCouldHave(p, "pet_cash")
	local pdw = Offers.pending(p)
	L.check(ctx, "a29 an unopened line's report window is short (LIFE_S + 6), so a tile is not held back for two minutes", pdw ~= nil and pdw.window == CH.LIFE_S + 6)

	-- 4. the flag off
	ready()
	L.hook(ctx, "Flag_PET_PROMPTS", "off"); task.wait(0.3)
	local anOff = #Analytics.log
	local okOff, whyOff = Offers.askCouldHave(p, "pet_cash")
	L.check(ctx, "a30 PET_PROMPTS off: canShowCouldHave 'off', the ask refused, nothing pending, nothing counted, no analytics",
		Offers.canShowCouldHave(p, "pet_cash") == "off" and okOff == false and whyOff == "off" and Offers.pending(p) == nil and Offers.session(p).couldHave.n == 0 and lines(anOff, "shown") == 0)
	workspace:SetAttribute("HFB_Flag_PET_PROMPTS", nil); task.wait(0.3)

	-- put the stand-in back
	for k, v in pairs(ch0) do CH[k] = v end
	Offers.forceForTest(nil)
	Config.Shop.IDS[CASH] = ids0.cash
	Config.Shop.IDS[POWER] = ids0.power
	clearCarry()
	L.passesOff(ctx)
	Offers.resetForTest(p)
	Session.mutate(p, function(x: any) x.offers = saved.offers end, Session.claim("Offers"))
	setLeftAt(saved.leftAt)
	Session.mutate(p, function(x: any) x.tutorialDone = saved.tutorialDone; x.tutorialStep = saved.tutorialStep end, Session.claim("Tutorial"))
	workspace:SetAttribute("HFB_Flag_PET_PROMPTS", nil)
	L.finish(ctx)
else
	-- ======================================================= CLIENT (edit mode) =======================================================
	local StarterGui = game:GetService("StarterGui")
	local StarterPlayer = game:GetService("StarterPlayer")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
	local Hud = require(Ui.Hud)
	local Kit = require(Ui.Kit)
	local Toasts = require(Ui.Toasts)
	local Pets = require(Ui.Pets)
	local BonusChips = require(Ui.BonusChips)
	local CouldHave = require(Ui.CouldHave)
	local HussBar = require(Ui.HussBar)
	local Skin = require(ReplicatedStorage.Shared.Skin)
	local Config = require(ReplicatedStorage.Shared.Config)
	local N = Skin.Names
	local CH = Config.PetPrompts.COULD_HAVE

	local VPS = {
		{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
		{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
		{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
		{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	}
	local passed, failed = 0, 0
	local function check(ok, what, detail)
		if ok then
			passed += 1
		else
			failed += 1
			print(("CouldHave: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
		end
	end
	local function rect(root, o)
		local sc = Kit.scale()
		local q, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
		return { x0 = q.X / sc, y0 = q.Y / sc, x1 = (q.X + a.X) / sc, y1 = (q.Y + a.Y) / sc }
	end
	local function overlap(a, b)
		return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
	end
	local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

	-- the skin's lines, filled for the run when not applied yet
	local filled = {}
	if N.ui.couldHave == nil then
		N.ui.couldHave = { cash = "With {pet}: {with} instead of {now}", power = "With {pet}: +{with} Power instead of +{now}" }
		table.insert(filled, function() N.ui.couldHave = nil end)
	end

	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then g:Destroy() end
	end
	local sent = {}
	local clock = 1000
	local function reset()
		CouldHave._on, CouldHave._owned, CouldHave._blocked = nil, nil, nil
		CouldHave._now = function() return clock end
		CouldHave._sendFn = function(kind, payload) table.insert(sent, { kind = kind, payload = payload }) end
		BonusChips._on, BonusChips._owned = nil, nil
		CouldHave.reset()
		Pets.reset()
		sent = {}
	end
	local function asks()
		local n = 0
		for _, e in ipairs(sent) do if e.kind == "ask" then n += 1 end end
		return n
	end

	local ok, err = pcall(function()
		-- U2 the words and the numbers (no screen needed)
		reset()
		CouldHave._on = true
		check(CouldHave.text("pet_cash", 12400) == "With Penny Pig: $24,800 instead of $12,400", "U2 a pad collect of $12,400: the line says $24,800 instead of $12,400", CouldHave.text("pet_cash", 12400))
		check(CouldHave.text("pet_power", 1200) == "With Muscle Mole: +2,400 Power instead of +1,200", "U2 a burst of +1,200 Power: +2,400 Power instead of +1,200", CouldHave.text("pet_power", 1200))
		check(CouldHave.text("pet_cash", 5000000000) == "With Penny Pig: $10B instead of $5B", "U2 from a billion the counters' one rule shortens it", CouldHave.text("pet_cash", 5000000000))
		check(CouldHave.text("pet_cash", 0) == nil and CouldHave.text("pet_cash", -5) == nil and CouldHave.text("pet_cash", 0 / 0) == nil and CouldHave.text("pet_cash", "x") == nil, "U2 0, negative, NaN, junk: no line")
		check(CouldHave.text("pet_zoom", 100) == nil and CouldHave.text("pet_vault", 100) == nil and CouldHave.text("pet_brawler", 100) == nil, "U2 a pet with no clean multiplier of a collect: no line")
		local pc = Config.Pets.BENEFITS.pet_cash.income
		local real = pc.mult
		local frozen = pcall(function() pc.mult = 3 end)
		if frozen and pc.mult == 3 then
			check(CouldHave.text("pet_cash", 1000) == "With Penny Pig: $3,000 instead of $1,000", "U2 the number follows the pet's real multiplier in the config (x3 here)", CouldHave.text("pet_cash", 1000))
			pc.mult = real
		end
		check(CouldHave.mult("pet_cash") == 2 and CouldHave.mult("pet_power") == 2 and CouldHave.mult("pet_zoom") == nil, "U2 the multipliers are the config's (2, 2; none for the Duck)")

		for _, v in ipairs(VPS) do
			local tag = v.name
			local touch = not v.mouse
			reset()
			Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
			local root = Hud.root()
			Toasts.build(root)
			for i, n in ipairs({ "shop", "upgrades", "pets", "rewards", "rebirth", "settings", "bag" }) do
				Hud.tile(n, N.ui.tiles[n], i, function() end)
			end
			Pets.build()
			task.wait()
			local rootW, rootH = root.AbsoluteSize.X / Kit.scale(), root.AbsoluteSize.Y / Kit.scale()
			local function plate() return root:FindFirstChild("CouldHaveLine", true) end

			-- U1 nothing asked, nothing drawn
			CouldHave._on = false
			CouldHave.consider("pet_cash", 12400)
			check(asks() == 0 and CouldHave.show("pet_cash", 12400) == nil and plate() == nil, tag .. ": U1 flag off: nothing asked, nothing drawn")
			CouldHave._on, CouldHave._owned = true, { pet_cash = true }
			CouldHave.consider("pet_cash", 12400)
			check(asks() == 0 and CouldHave.show("pet_cash", 12400) == nil and plate() == nil, tag .. ": U1 an owner: never asked, never drawn")
			CouldHave._owned = nil
			CouldHave._blocked = function() return true end
			CouldHave.consider("pet_cash", 12400)
			check(asks() == 0, tag .. ": U1 a fight / a screen / the tutorial on screen: nothing asked")
			CouldHave._blocked = function() return false end
			CouldHave.consider("pet_zoom", 12400)
			check(asks() == 0, tag .. ": U1 a pet with no clean multiplier: nothing asked")

			-- U3 one ask at a time, drawn only on { ok }
			clock += 10
			CouldHave.consider("pet_cash", 12400)
			CouldHave.consider("pet_cash", 5000)
			check(asks() == 1 and sent[1].payload.pet == "pet_cash", tag .. ": U3 one ask { pet } in flight at a time (the second collect did not ask again)")
			check(plate() == nil, tag .. ": U3 nothing is drawn before the server answers")
			CouldHave.onAnswer({ pet = "pet_power", ok = true })
			check(plate() == nil, tag .. ": U3 an answer for another pet is ignored")
			CouldHave.onAnswer({ pet = "pet_cash", ok = false, reason = "early" })
			check(plate() == nil, tag .. ": U3 a refusal draws nothing")
			sent = {}
			CouldHave.consider("pet_cash", 12400)
			check(asks() == 0, tag .. ": U3 after a refusal the client does not ask again at once (backs off 30 s)")
			clock += 31
			CouldHave.consider("pet_cash", 12400)
			check(asks() == 1, tag .. ": U3 after the back-off it asks again")
			CouldHave.onAnswer({ pet = "pet_cash", ok = false, reason = "session" })
			clock += 100
			sent = {}
			CouldHave.consider("pet_power", 100)
			check(asks() == 0, tag .. ": U3 'session' (the cap is used): no more asks this session")
			CouldHave.reset()
			sent = {}
			clock += 5
			CouldHave.consider("pet_cash", 12400)
			CouldHave.onAnswer({ pet = "pet_cash", ok = false, reason = "owned" })
			clock += 100
			sent = {}
			CouldHave.consider("pet_cash", 12400)
			CouldHave.consider("pet_power", 100)
			check(asks() == 1 and sent[1].payload.pet == "pet_power", tag .. ": U3 'owned': that pet is never asked again, the other still is")
			CouldHave.reset()
			sent = {}

			-- U4 the line
			clock += 5
			CouldHave.consider("pet_cash", 12400)
			CouldHave.onAnswer({ pet = "pet_cash", ok = true })
			task.wait(0.1)
			local line = plate()
			check(line ~= nil and line.Visible, tag .. ": U4 { ok } draws the line")
			if line then
				local label = line:FindFirstChild("Label", true)
				check(label and label.Text == "With Penny Pig: $24,800 instead of $12,400", tag .. ": U4 the words: the real amount and the pet's", label and label.Text)
				local r = rect(root, line)
				check(r.x0 >= 0 and r.y0 >= 0 and r.x1 <= rootW and r.y1 <= rootH, tag .. ": U4 inside the screen", fmt(r) .. " of " .. rootW .. "x" .. rootH)
				check((r.y1 - r.y0) >= Kit.minDesign(44) - 0.5 or not touch, tag .. ": U4 the target is 44 px tall", fmt(r))
				if touch and rootW < 1100 then
					local stick = { x0 = 0, y0 = rootH - 205, x1 = 205, y1 = rootH }
					local right = { x0 = rootW - 215, y0 = rootH - 205, x1 = rootW, y1 = rootH }
					check(not overlap(r, stick) and not overlap(r, right), tag .. ": U4 clear of the thumbstick and the Huss / jump buttons", fmt(r))
				end
				check(math.abs((r.x0 + r.x1) / 2 - rootW / 2) < 1.5, tag .. ": U4 centred", fmt(r))
				local a = Kit.audit(line)
				check(#a.smallText == 0, tag .. ": U4 no text under 14 px on screen", a.smallText[1] and (a.smallText[1].name .. (" %.1f px"):format(a.smallText[1].px)))
				check(not touch or #a.smallTarget == 0, tag .. ": U4 touch target 44 px", a.smallTarget[1] and (a.smallTarget[1].name .. (" %.0fx%.0f"):format(a.smallTarget[1].w, a.smallTarget[1].h)))
				local fit = Kit.textAudit(line)
				check(#fit.cut == 0, tag .. ": U4 no string cut", fit.cut[1] and (fit.cut[1].name .. " " .. fit.cut[1].text))
				local st = Kit.studAudit(line, true)
				check(#st.flat == 0 and #(st.underText or {}) == 0, tag .. ": U4 stud audit: the surface carries the tile, the glyphs are readable", st.flat[1] or (st.underText or {})[1])
				-- only one line at a time
				CouldHave.show("pet_power", 1200)
				local n = 0
				for _, d in ipairs(root:GetDescendants()) do if d.Name == "CouldHaveLine" then n += 1 end end
				check(n == 1, tag .. ": U4 a new line replaces the old (one at a time)", n)
				local l2 = plate()
				local lab2 = l2 and l2:FindFirstChild("Label", true)
				check(lab2 and lab2.Text == "With Muscle Mole: +2,400 Power instead of +1,200", tag .. ": U4 Muscle Mole's line", lab2 and lab2.Text)
				if l2 then
					local fit2 = Kit.textAudit(l2)
					check(#fit2.cut == 0, tag .. ": U4 Muscle Mole's line is not cut", fit2.cut[1] and fit2.cut[1].text)
				end
			end

			-- U5 the tap opens the card; nothing prompts until BUY
			sent = {}
			CouldHave.show("pet_cash", 12400)
			local bought = 0
			local gotKey, gotOffer
			Pets._setBuyFn(function(k, o) bought += 1; gotKey, gotOffer = k, o; return true end)
			check(CouldHave.press(plate()), tag .. ": U5 the line is pressable")
			task.wait(0.25)
			check(Pets.isOpen() and plate() == nil, tag .. ": U5 the tap opens the Pets screen and the line is gone")
			local rep = sent[#sent]
			check(rep and rep.kind == "opened" and rep.payload.key == "pass_2x_cash" and rep.payload.offer == "couldHave", tag .. ": U5 Shop.OfferSeen { key = pass_2x_cash, offer = couldHave } reported", rep and (tostring(rep.payload.key) .. " " .. tostring(rep.payload.offer)))
			check(bought == 0, tag .. ": U5 nothing was bought or prompted by the tap")
			check(Pets.offerFor("pet_cash") == "couldHave" and Pets.offerFor("pet_power") == nil, tag .. ": U5 a BUY on Penny Pig's card carries the offer, another pet's does not")
			local card = root:FindFirstChild("Card_pet_cash", true) or root:FindFirstChild("PetCard_pet_cash", true)
			local sawPrice = false
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("TextLabel") and d.Visible and (string.find(d.Text, "R$", 1, true) ~= nil or string.find(d.Text, "Robux", 1, true) ~= nil) then sawPrice = true break end
			end
			check(sawPrice or card ~= nil, tag .. ": U5 the card is open with a Robux price on it (or the card itself is found)")
			Pets.buy("pet_cash")
			check(bought == 1 and gotKey == "pass_2x_cash" and gotOffer == "couldHave", tag .. ": U5 BUY (and only BUY) hands the shop the pass and the offer", tostring(gotOffer))
			Pets._setBuyFn(nil)
			Pets.close()
			task.wait(0.15)

			-- U6 leaves by itself; leaves when a screen opens
			local life0 = CH.LIFE_S
			CH.LIFE_S = 0.8
			CouldHave._now = nil
			CouldHave._blocked = function() return false end
			CouldHave.show("pet_cash", 12400)
			task.wait(2)
			check(plate() == nil, tag .. ": U6 the line leaves by itself after LIFE_S")
			CH.LIFE_S = 30
			CouldHave.show("pet_cash", 12400)
			CouldHave._blocked = function() return true end
			task.wait(1.2)
			check(plate() == nil, tag .. ": U6 a screen / fight / the tutorial taking over removes it")
			CH.LIFE_S = life0
			CouldHave._now = function() return clock end
			CouldHave._blocked = nil

			-- the held look: nothing else changed when the flag is off
			reset()
			BonusChips._on = false
			CouldHave.consider("pet_cash", 12400)
			check(asks() == 0 and plate() == nil, tag .. ": U1 flags off (client copy): the released look, nothing")
			Hud.destroy()
		end

		-- U7 both skins carry the words
		local Skins = ReplicatedStorage:WaitForChild("Skins")
		for _, name in ipairs({ "brickbrawl", "stub" }) do
			local okN, Names = pcall(function() return require(Skins[name].Names) end)
			local T = okN and Names.ui and Names.ui.couldHave
			check(T ~= nil and typeof(T.cash) == "string" and typeof(T.power) == "string", "U7 skin " .. name .. " has ui.couldHave.cash and .power", okN and "no keys" or tostring(Names))
		end
		local BB = require(Skins.brickbrawl.Names).ui.couldHave
		check(BB and string.find(BB.cash, "{pet}", 1, true) and string.find(BB.cash, "{with}", 1, true) and string.find(BB.cash, "{now}", 1, true) and not string.find(string.lower(BB.cash .. BB.power), "only") and not string.find(string.lower(BB.cash .. BB.power), "last chance") and not string.find(string.lower(BB.cash .. BB.power), "hurry"),
			"U7 the words use the three slots and carry no pressure words (policy)")
	end)
	if not ok then
		failed += 1
		print("CouldHave: ERROR " .. tostring(err))
	end
	reset()
	CouldHave._sendFn, CouldHave._now = nil, nil
	for _, undo in ipairs(filled) do undo() end
	pcall(function() Hud.destroy() end)
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then g:Destroy() end
	end
	print(("CouldHave: %d passed, %d failed"):format(passed, failed))
	print(failed == 0 and "CouldHave: PASS" or "CouldHave: FAIL")
end
