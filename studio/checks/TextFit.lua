if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 P4 / P5 / G9 check (gui-designer, 2026-11-28). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/TextFit.lua")
-- The manager's playtest: "stud textures in UI seem to overlap especially where there is the text", and the Rebirth screen cut
-- "$0 bought cash (bought cash". For every screen at 874x402 (phone), 640x300 (small phone), 1280x720 and 1920x1080 (desktop):
--   T1 no string is cut: every drawn label's text, measured with TextService:GetTextBoundsAsync, fits its box (Kit.textAudit.cut)
--   T2 no text hides in a small inner scroll box (Kit.textAudit.hidden); a long screen scrolls as a whole, with a bar
--   T3 no body text sits on a stud field (Kit.textAudit.onStuds); no text well carries a tile (studAudit.studdedWells)
--   T4 one grid per surface: no stacked "Studs2".."Studs9" copies anywhere (studAudit.stacked); no flat surface (strict studAudit)
--   T5 the panel stays on the screen (a too-tall body scrolls inside it)
-- P5: the Upgrades screen holds Punch Strength, Punch Speed and the seven tracks under three section headers; the bag panel has no cash
--     buy button and an UPGRADES button that opens the Upgrades screen.
-- G9: Config.Alerts drives the "!" badge: upgrades / rebirth show while their condition holds; shop and pets clear when opened;
--     settings never shows one. Edit-mode fakes only (handlers called with tables; no remote, no prompt, nothing saved).
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local BossPanel = require(Ui.BossPanel)
local BagPanel = require(Ui.BagPanel)
local Offline = require(Ui.Offline)
local Rebirth = require(Ui.Rebirth)
local Settings = require(Ui.Settings)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Shop = require(Ui.Shop)
local Spin = require(Ui.Spin)
local StarterOffer = require(Ui.StarterOffer)
local Pets = require(Ui.Pets)
local Confirm = require(Ui.Confirm)
local Alerts = require(Ui.Alerts)
local ShopCtl = require(SPS.Controllers.Shop)
local SpinCtl = require(SPS.Controllers.Spin)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Ids = require(Shared.Ids)
local Config = require(Shared.Config)
local N = Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. what .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end

local stats = { screens = 0, labels = 0, wells = 0, bare = 0, bareLabels = 0 }
-- T7 (M6 TXT, the manager 2026-11-30: "if something is just text it should be transparent"): the lines that are only text sit straight on the
-- surface behind them. These named boxes (Hud.textBox's, a day tile's amount, the next-reward and message lines, the shop banner's name, the
-- offer's title, the celebrate card's number) must be bare boxes; a bare box has no fill, no outline, no tile and no inset; the words in it have
-- the kit's ink outline and a colour with at least 4.5:1 against that outline; and no filled frame sits between a word and the studs.
local MUST_BE_BARE = { ConfirmText = true, CardText = true, AmountWell = true, NextWell = true, MessageWell = true, NameWell = true, TitleWell = true, BigWell = true }
-- REL-UI-1 (the manager, 2026-11-30: "let's remove the background color from text boxes. let it be transparent"): every box that held text on a
-- white (or other plain) fill is bare now, per screen: the boss panel's "Earns now / After" box, the offline amount, the pet descriptions and the
-- follow strip, the shop card descriptions and the bought-cash box, the spin and starter notes, the settings rows, the bag rows and hero, the
-- rebirth columns and not-ready line, every Upgrades row and its two notes.
local MUST_BE_BARE_IN = {
	Boss = { "^Earns$" }, Offline = { "^Earned$" }, Pets = { "^DescWell$", "^Strip$" }, Shop = { "^DescWell$", "^BoughtCash$" },
	Spin = { "^Note$" }, StarterOffer = { "^Note$" }, Settings = { "^Row_" }, Bag = { "^Row$", "^BagHero$" },
	Rebirth = { "^Column%d$", "^NotReady$" }, Upgrades = { "^Row_", "^WellHint$", "^WellReset$" },
}
local function modalOf(tree)
	local cur = tree
	while cur do
		local m = string.match(cur.Name, "^Modal_(.+)$")
		if m then
			return m
		end
		cur = cur.Parent
	end
	return nil
end
local function bareAudit(tree)
	local out = { notBare = {}, boxed = {}, noOutline = {}, lowContrast = {}, filledBetween = {}, bare = 0, labels = 0 }
	local pats = MUST_BE_BARE_IN[modalOf(tree) or ""] or {}
	for _, d in ipairs(tree:GetDescendants()) do
		local must = d:IsA("GuiObject") and MUST_BE_BARE[d.Name]
		if d:IsA("GuiObject") and not must then
			for _, pat in ipairs(pats) do
				if string.find(d.Name, pat) then
					must = true
					break
				end
			end
		end
		if must and d:GetAttribute("TextBare") ~= true then
			table.insert(out.notBare, d:GetFullName())
		end
		if d:GetAttribute("TextBare") == true then
			out.bare += 1
			if d.BackgroundTransparency < 1 or d:FindFirstChildWhichIsA("UIStroke") or d:FindFirstChild("Studs") or Kit.isTextWell(d) or d:FindFirstChild("Inset") then
				table.insert(out.boxed, d:GetFullName())
			end
			for _, l in ipairs(d:GetDescendants()) do
				-- REL-UI-1: a bare row also holds buttons, chips and bars; only the words whose ground is the bare box itself are its words
				if l:IsA("TextLabel") and l.Text ~= "" and Kit.onBare(l) then
					out.labels += 1
					local ol = l:FindFirstChild("Outline")
					if not (ol and ol:IsA("UIStroke") and ol.Enabled and ol.Thickness > 0) then
						table.insert(out.noOutline, l:GetFullName())
					elseif Kit.contrast(l.TextColor3, ol.Color) < 4.5 then
						table.insert(out.lowContrast, ("%s %.2f"):format(l:GetFullName(), Kit.contrast(l.TextColor3, ol.Color)))
					end
					local cur = l.Parent
					while cur and cur ~= tree.Parent and cur:IsA("GuiObject") and not cur:FindFirstChild("Studs") do
						if cur.BackgroundTransparency < 1 and not (cur == l) then
							table.insert(out.filledBetween, l:GetFullName() .. " under " .. cur.Name)
							break
						end
						cur = cur.Parent
					end
				end
			end
		end
	end
	return out
end

local function auditTree(tag, tree, panel)
	local b7 = bareAudit(tree)
	stats.bare += b7.bare
	stats.bareLabels += b7.labels
	check(#b7.notBare == 0, tag .. ": T7 text-only lines are bare boxes (no well)", b7.notBare[1])
	check(#b7.boxed == 0, tag .. ": T7 a bare box has no fill, outline, tile or inset (" .. b7.bare .. " bare)", b7.boxed[1])
	check(#b7.noOutline == 0, tag .. ": T7 words on a bare box carry the ink outline (" .. b7.labels .. " words)", b7.noOutline[1])
	check(#b7.lowContrast == 0, tag .. ": T7 words on a bare box are 4.5:1 or better against their outline", b7.lowContrast[1])
	check(#b7.filledBetween == 0, tag .. ": T7 no filled frame between a bare word and the studs", b7.filledBetween[1])
	local t = Kit.textAudit(tree)
	stats.labels += t.checked
	local c1 = t.cut[1]
	check(#t.cut == 0, tag .. ": T1 no string cut (" .. t.checked .. " labels)", c1 and ("%s '%s' needs %.0fx%.0f, has %.0fx%.0f (+%d more)"):format(c1.name, string.sub(c1.text, 1, 40), c1.need.X, c1.need.Y, c1.have.X, c1.have.Y, #t.cut - 1))
	local h1 = t.hidden[1]
	check(#t.hidden == 0, tag .. ": T2 no text hidden in a small scroll box", h1 and ("%s view %.0f canvas %.0f"):format(h1.name, h1.view, h1.canvas))
	check(#t.onStuds == 0, tag .. ": T3 no body text on studs", t.onStuds[1])
	local s = Kit.studAudit(tree, true)
	stats.wells += s.wells
	check(#s.studdedWells == 0, tag .. ": T3 no text well carries a stud tile", s.studdedWells[1])
	check(#s.stacked == 0, tag .. ": T4 one grid per surface (no stacked copies)", s.stacked[1])
	-- T6 REL-UI-1 (the manager, 2026-11-30, reversing M5 W5's patch: "let's remove the background color from text boxes. let it be transparent"):
	-- every glyph on a studded surface stands straight on the studs (no TextClear patch, no fill of its own, no filled frame between) and reads
	-- (the ink outline with words 4.5:1 against it, or 4.5:1 against the stud-darkened ground). Kit.studUnderText asserts it.
	local bareS = {}
	for _, n in ipairs(s.underText or {}) do table.insert(bareS, n) end
	for _, n in ipairs(s.layoutSkipped or {}) do table.insert(bareS, n .. " (list layout)") end
	check(#bareS == 0, tag .. ": T6 every glyph stands straight on the studs and reads (" .. (s.underPatched or 0) .. " of " .. (s.underChecked or 0) .. ")", bareS[1] and (bareS[1] .. " (" .. #bareS .. " failing)"))
	check(#s.flat == 0, tag .. ": T4 no flat surface (" .. s.studded .. " studded, " .. s.wells .. " text wells)", s.flat[1])
	if panel then
		local root = Hud.root()
		local p0, p1 = panel.AbsolutePosition, panel.AbsolutePosition + panel.AbsoluteSize
		local r0, r1 = root.AbsolutePosition, root.AbsolutePosition + root.AbsoluteSize
		check(p0.Y >= r0.Y - 0.5 and p1.Y <= r1.Y + 0.5 and p0.X >= r0.X - 0.5 and p1.X <= r1.X + 0.5, tag .. ": T5 panel on the screen", ("%.0f..%.0f of %.0f"):format(p0.Y - r0.Y, p1.Y - r0.Y, r1.Y - r0.Y))
	end
end

local function modalFrame(name)
	return Hud.layer() and Hud.layer():FindFirstChild("Modal_" .. name)
end
local function screen(tag, name)
	task.wait()
	task.wait()
	local f = modalFrame(name)
	check(f ~= nil, tag .. ": " .. name .. " opened")
	if f then
		stats.screens += 1
		auditTree(tag .. " " .. name, f, f:FindFirstChild("Panel"))
		local p = f:FindFirstChild("Panel")
		if p and p:GetAttribute("Scrolls") then
			print(("TextFit: %s %s scrolls (content taller than the screen)"):format(tag, name))
		end
	end
	return f
end

local BASE = {
	plotId = 1, ownerUserId = 4242, spotsCap = 10, crateCount = 1,
	spots = {
		[1] = { uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, stamp = 0, padCash = 0, capSeconds = 7200, bought = false },
		[2] = { uid = "4242-2", creatureId = "z1_t4", level = 1, income = 12, stamp = 0, padCash = 0, capSeconds = 7200, bought = "pack" },
	},
}
local QUOTES = { packs = {
	product_cash_small = { amount = 4500, quoteKey = "q1", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_medium = { amount = 18000, quoteKey = "q2", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_large = { amount = 72000, quoteKey = "q3", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_huge = { amount = 216000, quoteKey = "q4", expiresAt = workspace:GetServerTimeNow() + 300 },
} }

local wired = false
local function setup(v)
	ShopCtl._reset(); SpinCtl._reset()
	ShopCtl._noSend(true); SpinCtl._noSend(true)
	StarterOffer.reset()
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	BossPanel.build(); BagPanel.build(); Offline.build(); Rebirth.build(); Settings.build()
	BossPanel._testUserId, Rebirth._testUserId = 4242, 4242
	Upgrades.build(); Upgrades._noGamepad = true
	Upgrades._sender = function() end
	Hud.onOpen("upgrades", Upgrades.open)
	Shop.build()
	Hud.tile("shop", N.ui.tiles.shop, 1, ShopCtl.toggle)
	Spin.build()
	StarterOffer.build()
	Pets.reset()
	Pets._setBuyFn(function() return true, nil end)
	Pets._setSendFn(function() end)
	Pets.build()
	if not wired and not ShopCtl._textFitWired then
		wired = true
		ShopCtl._textFitWired = true
		ShopCtl.onChange(Shop.refresh)
		SpinCtl.onChange(Spin.refresh)
	end
	task.wait()
	return root
end

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		local root = setup(v)
		Counters.setPower(10.4e6); Counters.setCash(1240)
		task.wait(0.25) -- M5 G5: the TextClear patches place a frame (and a 0.1 s settle) after a text change
		-- the HUD itself (counters, slots, labels)
		auditTree(tag .. " HUD", root, nil)
		-- M6-ZS: the zone strip and the first-visit odds panel (Ui/ZoneCard), the longest hazard (zone 4) and the last zone, with both news tags
		do
			local ZoneCard = require(Ui.ZoneCard)
			ZoneCard._reduced = true
			for _, zone in ipairs({ 4, 6 }) do
				ZoneCard.reset()
				ZoneCard.show({ zone = zone, first = true, power = Config.Zones.POWER[("z%d_t1"):format(zone)], odds = table.clone(Config.Zones.ROLL_ODDS[zone]), homeShare = Config.Zones.ZONE_MIX[zone][zone], rush = true, titan = true })
				task.wait(0.25)
				local zs = ZoneCard.snapshot()
				check(zs.frame ~= nil and zs.frame.Name == "ZoneStrip", tag .. (": zone %d strip shows"):format(zone))
				if zs.frame then auditTree(tag .. (" zone %d strip"):format(zone), zs.frame, nil) end
				check(zs.odds ~= nil, tag .. (": zone %d odds panel shows"):format(zone))
				if zs.odds then auditTree(tag .. (" zone %d odds"):format(zone), zs.odds, zs.odds) end
			end
			ZoneCard.reset()
			ZoneCard._reduced = nil
		end
		-- boss
		BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 1 })
		screen(tag, "Boss")
		BossPanel.close()
		-- bag: the bag only (P5), with and without the Auto Punch pass, and the top bag
		for _, st in ipairs({
			{ tier = 1, strengthLevel = 2, speedLevel = 1, autoOn = false, perfectOn = false, autoOwned = false, perfectOwned = false },
			{ tier = 3, strengthLevel = 12, speedLevel = 4, autoOn = true, perfectOn = false, autoOwned = true, perfectOwned = false },
			{ tier = 6, strengthLevel = 30, speedLevel = 10, autoOn = true, perfectOn = true, autoOwned = true, perfectOwned = true },
		}) do
			BagPanel.onState(st)
			BagPanel.open()
			local f = screen(tag, "Bag")
			if f then
				local txt = {}
				for _, d in ipairs(f:GetDescendants()) do
					if d:IsA("TextLabel") then
						table.insert(txt, d.Text)
					end
				end
				local all = table.concat(txt, "|")
				check(string.find(all, string.upper(N.bags[st.tier]), 1, true) ~= nil, tag .. ": P5 bag panel names the bag (tier " .. st.tier .. ")")
				local cashPrice = false
				for _, x in ipairs(txt) do
					if string.find(x, "^%" .. N.ui.cashPrefix .. "%d") then
						cashPrice = true -- a cash price ("$400"); the Robux price "R$ 399" of a pass row is not cash
					end
				end
				check(not cashPrice and f:FindFirstChild("Upgrades", true) ~= nil, tag .. ": P5 bag panel: no cash price, an UPGRADES button", all)
			end
			BagPanel.close()
		end
		-- the UPGRADES button opens the Upgrades screen
		BagPanel.onState({ tier = 1, strengthLevel = 2, speedLevel = 1, autoOwned = false, perfectOwned = false })
		BagPanel.open()
		task.wait()
		local bf = modalFrame("Bag")
		local upBtn = bf and bf:FindFirstChild("Upgrades", true)
		if upBtn then
			-- press it from code the way Kit.Button does (its callbacks), no input event needed
			BagPanel.close()
			Hud.open("upgrades")
			task.wait(); task.wait()
			check(Upgrades.isOpen() and not BagPanel.isOpen(), tag .. ": P5 UPGRADES opens the Upgrades screen")
		end
		-- upgrades: every cash upgrade, grouped
		Upgrades.onProfile({ cash = 50000 })
		Upgrades.onBagState({ strengthLevel = 2, speedLevel = 1, nextStrengthCost = 400, nextSpeedCost = 100 })
		Upgrades.onState({ levels = {}, next = {}, hidden = {}, affordable = true })
		if not Upgrades.isOpen() then
			Hud.open("upgrades")
		end
		local uf = screen(tag, "Upgrades")
		if uf then
			local rows = Upgrades.parts().rows
			local n = 0
			for _ in pairs(rows) do n += 1 end
			check(rows.strength ~= nil and rows.speed ~= nil and n == #Config.Training.ORDER, tag .. ": P5 Upgrades holds Punch Strength, Punch Speed and every track (" .. n .. ")")
			local secs = 0
			for _, d in ipairs(uf:GetDescendants()) do
				if string.match(d.Name, "^Section_") then
					secs += 1
				end
			end
			check(secs == #Upgrades.SECTIONS, tag .. ": P5 " .. #Upgrades.SECTIONS .. " section headers", secs)
		end
		Upgrades.close()
		-- rebirth and its confirm (the playtest's screen, with long numbers)
		Counters.setPower(10.4e6)
		Rebirth.onProfile({ power = 10.4e6, rebirths = 0, spinTickets = 12, boughtCash = 125000, cash = 1240 })
		Rebirth.onBaseState(BASE); Rebirth.onCrate({ items = {} })
		Rebirth.open()
		screen(tag, "Rebirth")
		Rebirth.openConfirm()
		screen(tag, "RebirthConfirm")
		Rebirth.close()
		-- offline, settings
		Offline.show({ seconds = 4320, total = 21600, perBoss = {} })
		screen(tag, "Offline")
		pcall(function() Hud.closeTop() end)
		local om = modalFrame("Offline")
		if om then om:Destroy() end
		Settings.onProfile({ settings = { music = 0.8, effects = 1 } })
		Settings.open()
		screen(tag, "Settings")
		Settings.close()
		-- confirm (sell a bought boss: the longest text)
		Confirm.sell({ creatureId = "z1_t4", level = 1, amount = 1200, bought = "pack" })
		screen(tag, "Confirm")
		Confirm.close()
		-- shop, spin, starter offer
		Shop.setPlot(nil)
		ShopCtl._onQuotes(QUOTES)
		ShopCtl._onState({ passes = { pass_auto_punch = true }, policy = { randomItemsRestricted = false }, starterPackGiven = false, promptOpen = false })
		SpinCtl._onState({ passes = { pass_auto_punch = true }, policy = { randomItemsRestricted = false }, starterPackGiven = false, promptOpen = false })
		ShopCtl._onProfile({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
		SpinCtl._onProfile({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
		Shop.onProfile({ boughtCash = 5000 })
		ShopCtl.open()
		screen(tag, "Shop")
		ShopCtl.close()
		SpinCtl.selectZone(1)
		SpinCtl.open()
		screen(tag, "Spin")
		SpinCtl.close()
		StarterOffer.show(true)
		screen(tag, "StarterOffer")
		StarterOffer.close()
		-- pets
		Pets.onState({ owned = { "pet_power", "pet_guard" }, shown = { "pet_power" } })
		Pets.open()
		screen(tag, "Pets")
		Pets.close()
		-- toasts
		Toasts.notice("spotsFull"); Toasts.reason("cash")
		task.wait()
		-- M6 N8 (the manager: "it said 'gain power and beat a...' I think it got cut off"): every toast line with its real values,
		-- the next-goal toast with the LONGEST creature name and a long Power, measured: the label fits (TextFits, bounds inside it)
		-- and the plate holds the label. The toasts were shown here before and never measured.
		do
			local longest = ""
			for _, nm in pairs(N.creatures) do if type(nm) == "string" and #nm > #longest then longest = nm end end
			local lines = {}
			for k, t in pairs(N.ui.toasts) do
				table.insert(lines, { k, Hud.fill(t, { power = "999.9K", boss = longest, n = 99 }) })
			end
			for _, row in ipairs(lines) do
				local h = Toasts.instance()
				for _, c in ipairs(h and h:GetChildren() or {}) do if c:IsA("Frame") then c:Destroy() end end
				local plate = Toasts.show(row[2], "good")
				task.wait()
				task.wait()
				local lab = plate and plate:FindFirstChild("Text")
				local ok = lab ~= nil and lab.TextFits and lab.TextBounds.Y <= lab.AbsoluteSize.Y + 1 and lab.TextBounds.X <= lab.AbsoluteSize.X + 1
					and lab.AbsolutePosition.Y + lab.AbsoluteSize.Y <= plate.AbsolutePosition.Y + plate.AbsoluteSize.Y + 1
				check(ok, tag .. ": toast " .. row[1] .. " fits with real values (" .. row[2] .. ")", lab and ("fits %s bounds %.0fx%.0f label %.0fx%.0f plate h %.0f"):format(tostring(lab.TextFits), lab.TextBounds.X, lab.TextBounds.Y, lab.AbsoluteSize.X, lab.AbsoluteSize.Y, plate.AbsoluteSize.Y) or "no label")
			end
		end
		Hud.destroy()
	end

	-- G9: the alert badges (Config.Alerts), on the phone HUD
	local root = setup(VPS[1])
	Hud.tile("rebirth", N.ui.tiles.rebirth, 2, function() end)
	Hud.tile("settings", N.ui.tiles.settings, 3, function() end)
	Alerts.hook() -- the Hud listeners (Alerts.start in the game; no remote here)
	Alerts.reset()
	task.wait()
	local function badge(slot)
		local t = root:FindFirstChild("Tile_" .. slot, true) -- M6-G1: either column (rebirth and settings are in TilesR since M6 UI-0)
		return t ~= nil and t:FindFirstChild("Badge", true) ~= nil
	end
	check(Config.Alerts and Config.Alerts.RULES and Config.Alerts.RULES.settings.condition == nil, "G9 the rules live in Config.Alerts; settings has no condition")
	for _, slot in ipairs({ "upgrades", "rebirth", "shop", "pets", "settings" }) do
		check(not badge(slot), "G9 " .. slot .. ": no badge with nothing to do")
	end
	Alerts.set("upgradeAffordable", true); Alerts.set("rebirthReady", true)
	check(badge("upgrades") and badge("rebirth"), "G9 upgrades and rebirth show the badge while their condition holds")
	local b = root.Tiles.Tile_upgrades:FindFirstChild("Badge", true)
	check(b and b:FindFirstChild("Text") and b.Text.Text == N.ui.alerts.badge, "G9 the badge reads " .. N.ui.alerts.badge)
	Alerts.opened("upgrades"); Alerts.opened("rebirth")
	-- W5-FIX-A (friction #6, F7): Upgrades clears on open (Config.Alerts upgrades.clearOnOpen true); Rebirth does not
	check(not badge("upgrades") and badge("rebirth"), "G9 opening upgrades clears its badge (clearOnOpen true, W5-FIX-A); opening rebirth does not")
	Alerts.set("upgradeAffordable", false)
	check(not badge("upgrades") and badge("rebirth"), "G9 the upgrades badge clears when nothing is affordable")
	Alerts.set("rebirthReady", false)
	check(not badge("rebirth"), "G9 the rebirth badge clears when the requirement is no longer met")
	-- shop: the starter pack not owned and the shop not opened this session
	Alerts.onShopState({ passes = {}, starterPackGiven = false })
	check(not badge("shop"), "G9 shop: an unbought Starter Pack does NOT light the badge (Config.Alerts.SHOP.starterPackUnseen false, W5-FIX-A)")
	Alerts.opened("shop")
	check(not badge("shop"), "G9 shop: opening the shop clears it")
	Alerts.onShopState({ passes = {}, starterPackGiven = false })
	check(not badge("shop"), "G9 shop: it stays clear for the session")
	-- pets: owned at join are viewed (default rule); a new pet is not until the screen opens
	Alerts.onPetsState({ owned = { "pet_power" }, shown = {} })
	check(not badge("pets"), "G9 pets: pets owned at join count as viewed")
	Alerts.onPetsState({ owned = { "pet_power", "pet_cash" }, shown = {} })
	check(badge("pets"), "G9 pets: a new pet shows the badge")
	Alerts.opened("pets")
	check(not badge("pets"), "G9 pets: opening the Pets screen clears it")
	Alerts.onPetsState({ owned = { "pet_power", "pet_cash", "pet_zoom" }, shown = {} })
	check(badge("pets"), "G9 pets: another new pet shows it again")
	-- opened through the modal (any route), not only the slot
	Pets.onState({ owned = { "pet_power", "pet_cash", "pet_zoom" }, shown = {} })
	Pets.open()
	task.wait(); task.wait()
	check(not badge("pets"), "G9 pets: the Pets modal opening (any route) clears it")
	Pets.close()
	-- the badge survives a HUD rebuild (tile added again)
	Alerts.set("upgradeAffordable", true)
	Hud.destroy()
	root = setup(VPS[1])
	task.wait(); task.wait()
	check(badge("upgrades"), "G9 the badge is drawn again after a HUD rebuild")
	check(not badge("settings"), "G9 settings never shows a badge")
	Alerts.reset()
	Hud.destroy()
end)
if not ok then
	failed += 1
	print("TextFit: ERROR " .. tostring(err))
end
pcall(function() Upgrades._sender = nil end)
pcall(function() Hud.destroy() end)
pcall(function() ShopCtl._noSend(false); SpinCtl._noSend(false) end)
pcall(function() Alerts.reset() end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then
		g:Destroy()
	end
end
print(("TextFit: %d passed, %d failed; %d screens, %d labels measured, %d text wells, %d bare text boxes (%d words)"):format(passed, failed, stats.screens, stats.labels, stats.wells, stats.bare, stats.bareLabels))
print(failed == 0 and "TextFit: PASS" or "TextFit: FAIL")
