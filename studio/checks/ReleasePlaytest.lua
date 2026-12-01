if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-PT (gui-designer gui-playfix, 2026-11-30): what the orchestrator's new-user playtest found on screen (the manager: "make sure no buttons
-- overlay like the 'claim day 1 button'. make sure everything looks and works good."). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ReleasePlaytest.lua")
-- At 874x402, 640x300, 1024x768, 1280x720 and 1920x1080 (fake payloads only: no remote, no prompt, nothing saved):
--   P1 the tutorial overlay (its plate, progress bar, goal chip, rims, arrow, edge pointer, dim and Skip) draws nothing over an open screen that
--      is not the step's own (Rewards, Shop, Upgrades, Pets, Settings, Rebirth, Bag) at a world step (T5) and a screen step (T2), and comes back
--      when it closes; the step's own screen (T11 boss panel, T12 Upgrades) keeps its hole, rims and arrow, the arrow under the header, and the
--      plate clear of the panel (or hidden); toasts never cross an open screen's header; the zone odds panel sits under the screens' layer
--   P2 the day-7 SPECIAL tag clears the DAY 7 label and the tile (future and today)
--   P3 every claim-type button in Rewards, in every state (day 1..7 claimable, claimed, group join / claim / try again / claimed / pending,
--      invite available / unavailable): its outline keeps the kit's gap (U.gap) to its card's four inner edges, to the tile row, to the days line
--      and to the cards; it overlaps no label of its card
--   P4 the Shop's tail: the bought-cash strip spans the full width under the packs; every short row (passes, packs, the spin card) is centred
--   P5 the Pets badges: each benefit sticker (its tilted box) overlaps no button of its card and stays inside the card and the scroller
--   P6 a screen tile never answers a tap with silence (nothing opened: it shakes and toasts; it opened: no extra toast)
--   P7 the generic overlap row: in every screen and state above (and the HUD), no two interactive elements (Kit buttons with their lips and
--      outlines, the X, toggles, slider tracks with their knob) overlap, and no button's rect crosses the outlined card or panel it sits on
-- Leaves nothing behind.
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
local Rewards = require(Ui.Rewards)
local TutUi = require(Ui.Tutorial)
local ShopCtl = require(SPS.Controllers.Shop)
local SpinCtl = require(SPS.Controllers.Spin)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local C, U, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

local LOG = {}
local function say(line)
	print(line)
	table.insert(LOG, line)
end
local passed, failed = 0, 0
local counts = { P1 = { 0, 0 }, P2 = { 0, 0 }, P3 = { 0, 0 }, P4 = { 0, 0 }, P5 = { 0, 0 }, P6 = { 0, 0 }, P7 = { 0, 0 } }
local p7found = {}
local function check(ok, what, detail)
	local fam = string.match(what, ": (P%d)")
	if ok then
		passed += 1
		if fam and counts[fam] then counts[fam][1] += 1 end
	else
		failed += 1
		if fam and counts[fam] then counts[fam][2] += 1 end
		say("ReleasePlaytest: FAIL " .. what .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end
local function frames(n)
	for _ = 1, n or 2 do
		task.wait()
	end
end
local function tut(n)
	for _ = 1, n or 6 do
		pcall(TutUi._frame, 1 / 30)
		task.wait()
	end
end
local function modalFrame(name)
	return Hud.layer() and Hud.layer():FindFirstChild("Modal_" .. name)
end

-- ---------------------------------------------------------------- geometry (screen px)
local function drawn(o: Instance, stop: Instance?): boolean
	local cur = o
	while cur and cur ~= stop do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("ScreenGui") then
			return cur.Enabled
		end
		cur = cur.Parent
	end
	return true
end
local function strokeOf(o: Instance): number
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("UIStroke") and c.Enabled and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			return c.Thickness
		end
	end
	return 0
end
local function rect(o: GuiObject, stroke: boolean?)
	local t = if stroke then strokeOf(o) else 0
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X - t, y0 = p.Y - t, x1 = p.X + s.X + t, y1 = p.Y + s.Y + t }
end
local function union(a, b)
	if not a then return b end
	if not b then return a end
	return { x0 = math.min(a.x0, b.x0), y0 = math.min(a.y0, b.y0), x1 = math.max(a.x1, b.x1), y1 = math.max(a.y1, b.y1) }
end
local function inter(a, b)
	return { x0 = math.max(a.x0, b.x0), y0 = math.max(a.y0, b.y0), x1 = math.min(a.x1, b.x1), y1 = math.min(a.y1, b.y1) }
end
local function cross(a, b, tol: number?): boolean
	tol = tol or 0.5
	return math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > tol and math.min(a.y1, b.y1) - math.max(a.y0, b.y0) > tol
end
local function fmt(r)
	return r and ("%.0f,%.0f..%.0f,%.0f"):format(r.x0, r.y0, r.x1, r.y1) or "nil"
end
local function rotated(o: Instance, stop: Instance?): boolean
	local cur = o
	while cur and cur ~= stop and not cur:IsA("ScreenGui") do
		if cur:IsA("GuiObject") and math.abs(cur.Rotation) > 0.01 then
			return true
		end
		cur = cur.Parent
	end
	return false
end
-- the rotated box's bounding rect (a tilted sticker), stroke included
local function rotBox(o: GuiObject)
	local t = strokeOf(o)
	local w, h = o.AbsoluteSize.X + 2 * t, o.AbsoluteSize.Y + 2 * t
	local a = math.rad(o.Rotation)
	local W = math.abs(w * math.cos(a)) + math.abs(h * math.sin(a))
	local H = math.abs(w * math.sin(a)) + math.abs(h * math.cos(a))
	local c = o.AbsolutePosition + o.AbsoluteSize / 2
	return { x0 = c.X - W / 2, y0 = c.Y - H / 2, x1 = c.X + W / 2, y1 = c.Y + H / 2 }
end

-- ---------------------------------------------------------------- P7: the interactive elements of a tree
local function clipWindow(o: Instance, tree: Instance)
	local win = nil
	local cur = o.Parent
	while cur and cur ~= tree.Parent and cur:IsA("GuiObject") do
		if cur:IsA("ScrollingFrame") or cur.ClipsDescendants then
			local w = { x0 = cur.AbsolutePosition.X, y0 = cur.AbsolutePosition.Y, x1 = cur.AbsolutePosition.X + (if cur:IsA("ScrollingFrame") then cur.AbsoluteWindowSize.X else cur.AbsoluteSize.X), y1 = cur.AbsolutePosition.Y + (if cur:IsA("ScrollingFrame") then cur.AbsoluteWindowSize.Y else cur.AbsoluteSize.Y) }
			win = if win then inter(win, w) else w
		end
		cur = cur.Parent
	end
	return win
end
local function elements(tree: Instance)
	local out = {}
	for _, d in ipairs(tree:GetDescendants()) do
		local el = nil
		if d:IsA("Frame") and d:FindFirstChild("Lip") and d:FindFirstChild("Face") and d.Face:IsA("GuiButton") then
			if drawn(d.Face, tree.Parent) and d.Face.AbsoluteSize.X > 0 then
				el = { root = d, r = union(rect(d.Face, true), rect(d.Lip, true)), name = d.Name }
			end
		elseif d:IsA("GuiButton") and d.Name == "Toggle" and strokeOf(d) > 0 then
			if drawn(d, tree.Parent) then
				el = { root = d, r = rect(d, true), name = "Toggle" }
			end
		elseif d:IsA("Frame") and d.Name == "Track" and d.Parent and d.Parent.Name == "Hit" and d.Parent:IsA("GuiObject") and d.Parent.Active then
			if drawn(d, tree.Parent) then
				local k = d:FindFirstChild("Knob")
				el = { root = d.Parent, r = union(rect(d, true), k and rect(k, true) or nil), name = "Slider" }
			end
		end
		if el then
			local win = clipWindow(el.root, tree)
			el.vis = if win then inter(el.r, win) else el.r
			if el.vis.x1 - el.vis.x0 > 0.5 and el.vis.y1 - el.vis.y0 > 0.5 then
				table.insert(out, el)
			end
		end
	end
	return out
end
-- the outlined surface a button sits on: the nearest ancestor with an outline (a card, a header, a panel) or a Card_ holder; nil past a scroller
local function containerOf(o: Instance, tree: Instance): GuiObject?
	local cur = o.Parent
	while cur and cur ~= tree.Parent and cur:IsA("GuiObject") do
		if cur:IsA("ScrollingFrame") then
			return nil
		end
		if strokeOf(cur) > 0 or string.match(cur.Name, "^Card_") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end
local function sweep(tag: string, tree: Instance?, screen: string)
	if not tree then
		return
	end
	local els = elements(tree)
	local bad = {}
	for i = 1, #els do
		for j = i + 1, #els do
			local a, b = els[i], els[j]
			if not (a.root:IsAncestorOf(b.root) or b.root:IsAncestorOf(a.root)) and cross(a.vis, b.vis, 0.5) then
				table.insert(bad, ("%s [%s] x %s [%s]"):format(a.root:GetFullName(), fmt(a.vis), b.root.Name, fmt(b.vis)))
			end
		end
	end
	check(#bad == 0, ("%s: P7 %s no two interactive elements overlap (%d)"):format(tag, screen, #els), bad[1] and (bad[1] .. (if #bad > 1 then (" (+" .. (#bad - 1) .. ")") else "")))
	for _, b in ipairs(bad) do
		p7found[screen .. ": overlap " .. b:gsub("%[.-%]", "")] = true
	end
	local out = {}
	for _, e in ipairs(els) do
		local c = containerOf(e.root, tree)
		if c and not rotated(e.root, c) and not rotated(c, tree) then
			local cr = rect(c, false)
			if e.r.x0 < cr.x0 - 0.5 or e.r.y0 < cr.y0 - 0.5 or e.r.x1 > cr.x1 + 0.5 or e.r.y1 > cr.y1 + 0.5 then
				table.insert(out, ("%s [%s] crosses %s [%s]"):format(e.root:GetFullName(), fmt(e.r), c.Name, fmt(cr)))
			end
		end
	end
	check(#out == 0, ("%s: P7 %s no button crosses the border of its card or panel"):format(tag, screen), out[1] and (out[1] .. (if #out > 1 then (" (+" .. (#out - 1) .. ")") else "")))
	for _, b in ipairs(out) do
		p7found[screen .. ": border " .. b:gsub("%[.-%]", "")] = true
	end
end

-- ---------------------------------------------------------------- setup
local BASE = {
	plotId = 1, ownerUserId = 4242, spotsCap = 10, crateCount = 1,
	spots = { [1] = { uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, stamp = 0, padCash = 0, capSeconds = 7200, bought = false } },
}
local QUOTES = { packs = {
	product_cash_small = { amount = 4500, quoteKey = "q1", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_medium = { amount = 18000, quoteKey = "q2", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_large = { amount = 72000, quoteKey = "q3", expiresAt = workspace:GetServerTimeNow() + 300 },
	product_cash_huge = { amount = 216000, quoteKey = "q4", expiresAt = workspace:GetServerTimeNow() + 300 },
} }

local sent = {}
local svcState = { member = false, join = "None", can = true }
Rewards._fire = function(family, name, payload) table.insert(sent, { family = family, name = name, payload = payload }) end
Rewards._svc = {
	isMember = function() return svcState.member end,
	joinPrompt = function() return svcState.join end,
	canInvite = function() return svcState.can end,
	invite = function() return true end,
}
Rewards._now = function() return 1000000 end
local function quote(index, claimable)
	local cards = {}
	for i, row in ipairs(Config.Rewards.DAILY) do
		local c = { kind = row.kind }
		if row.kind == "boost" then c.boost, c.seconds = row.boost, row.seconds else c.cash = 1000 * i end
		if row.kind == "boss" then c.creatureId = "z2_t4" end
		cards[i] = c
	end
	return { quoteKey = "k" .. index, expiresAt = 1000300, day = 20000, index = index, claimable = claimable, cards = cards, nextDayAt = 1000000 + 5 * 3600 + 12 * 60 }
end
local function rstate(index, claimable, lastDay, groupRewarded, canInvite)
	return { daily = { index = index, claimable = claimable, lastDay = lastDay, weeks = 0, nextDayAt = 1000000 + 5 * 3600 + 12 * 60 }, group = { rewarded = groupRewarded or false, cash = 1500, seconds = 1800 }, invite = { total = 2, today = 1, cap = 5, cash = 1200, pending = 1 } }
end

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
	Spin.build()
	StarterOffer.build()
	Pets.reset()
	Pets._setBuyFn(function() return true, nil end)
	Pets._setSendFn(function() end)
	Pets.build()
	Rewards.reset()
	Rewards.start({ Hud = Hud })
	if not wired and not ShopCtl._releasePtWired then
		wired = true
		ShopCtl._releasePtWired = true
		ShopCtl.onChange(Shop.refresh)
		SpinCtl.onChange(Spin.refresh)
	end
	Counters.setPower(10.4e6); Counters.setCash(1240)
	frames(2)
	return root
end
local function cleanup()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" or g.Name == "HFB_Tutorial" then
			g:Destroy()
		end
	end
end

-- the screens P1 opens (name, open, close)
local function shopState(autoOwned, restricted)
	ShopCtl._onQuotes(QUOTES)
	local st = { passes = { pass_auto_punch = autoOwned or nil }, policy = { randomItemsRestricted = restricted == true }, starterPackGiven = false, promptOpen = false }
	ShopCtl._onState(st)
	SpinCtl._onState(st)
	ShopCtl._onProfile({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
	SpinCtl._onProfile({ boughtCash = 5000, spinTickets = 2, zonesBeaten = { 1, 2 } })
	Shop.onProfile({ boughtCash = 5000 })
end
local SCREENS = {
	{ "Rewards", function() Rewards.onQuote(quote(1, true)); Rewards.onState(rstate(1, true, 0, false)); Rewards.open() end, function() Rewards.close() end },
	{ "Shop", function() shopState(false, false); ShopCtl.open() end, function() ShopCtl.close() end },
	{ "Upgrades", function()
		Upgrades.onProfile({ cash = 50000 })
		Upgrades.onBagState({ strengthLevel = 2, speedLevel = 1, nextStrengthCost = 400, nextSpeedCost = 100 })
		Upgrades.onState({ levels = {}, next = {}, hidden = {}, affordable = true })
		Hud.open("upgrades")
	end, function() Upgrades.close() end },
	{ "Pets", function() Pets.onState({ owned = { "pet_power" }, shown = { "pet_power" } }); Pets.open() end, function() Pets.close() end },
	{ "Settings", function() Settings.onProfile({ settings = { music = 0.8, effects = 1 } }); Settings.open() end, function() Settings.close() end },
	{ "Rebirth", function() Rebirth.onProfile({ power = 1000, rebirths = 0, spinTickets = 0, boughtCash = 0, cash = 0 }); Rebirth.onBaseState(BASE); Rebirth.onCrate({ items = {} }); Rebirth.open() end, function() Rebirth.close() end },
	{ "Bag", function() BagPanel.onState({ tier = 1, strengthLevel = 1, speedLevel = 1, autoOwned = false, perfectOwned = false }); BagPanel.open() end, function() BagPanel.close() end },
}

-- every drawn, non-see-through piece of the tutorial overlay
local function tutPieces()
	local root = TutUi.root()
	local out = {}
	if not root then
		return out
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") and drawn(d, nil) and d.AbsoluteSize.X > 1 and d.AbsoluteSize.Y > 1 then
			local seen = d.BackgroundTransparency < 0.98 or (d:IsA("ImageLabel") and d.ImageTransparency < 0.98 and d.Image ~= "") or (d:IsA("TextLabel") and d.Text ~= "" and d.TextTransparency < 0.98) or strokeOf(d) > 0
			if seen then
				table.insert(out, d)
			end
		end
	end
	return out
end
local function headerRect(name)
	local f = modalFrame(name)
	local h = f and f:FindFirstChild("Header", true)
	return h and rect(h, true)
end
local function panelRect(name)
	local f = modalFrame(name)
	local p = f and f:FindFirstChild("Panel")
	return p and rect(p, true)
end

local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		cleanup()
		local root = setup(v)
		TutUi.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		frames(2)

		-- P7: the HUD on its own
		sweep(tag, root, "HUD")

		-- ------------------------------------------------ P1: the tutorial overlay against every open screen
		local worldSpec = { kind = "world", target = function() return workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -30).Position end, line = string.upper(Hud.fill(N.ui.tutorial.goToBoss or "GO", { boss = "Bag Brute" })), skip = true, progress = 5 / 14, key = "5:1" }
		local screenSpec = { kind = "screen", target = "hussButton", line = N.ui.tutorial.firstHuss or "HUSS", skip = false, progress = 2 / 14, key = "2:1" }
		for _, spec in ipairs({ worldSpec, screenSpec }) do
			local stag = tag .. (if spec == worldSpec then " T5" else " T2")
			TutUi.show(spec)
			tut(4)
			local before = TutUi.snapshot()
			check(before.plate ~= nil, stag .. ": P1 the plate shows before any screen opens")
			for _, sc in ipairs(SCREENS) do
				local name = sc[1]
				sc[2]()
				frames(3)
				tut(8)
				local pr = panelRect(name)
				check(pr ~= nil, stag .. ": P1 " .. name .. " opens")
				if pr then
					local over = {}
					for _, d in ipairs(tutPieces()) do
						if cross(rect(d, true), pr, 0.5) then
							table.insert(over, d.Name)
						end
					end
					check(#over == 0, stag .. ": P1 " .. name .. " nothing of the tutorial (plate, bar, chip, rims, arrow, pointer, dim, Skip) over the open screen", table.concat(over, ","))
					local snap = TutUi.snapshot()
					check(not snap.skipShown and not snap.arrowShown, stag .. ": P1 " .. name .. " Skip and the arrow wait while the screen is open", ("skip %s arrow %s"):format(tostring(snap.skipShown), tostring(snap.arrowShown)))
					-- a toast while the screen is open never crosses its header
					Toasts.show(N.ui.reasons.cash or "Not enough cash.", "warn")
					frames(3)
					local hr = headerRect(name)
					local th = Toasts.instance()
					local crossT = {}
					if th and hr then
						for _, t in ipairs(th:GetChildren()) do
							if t:IsA("GuiObject") and t.AbsoluteSize.Y > 0 and cross(rect(t, true), hr, 0.5) then
								table.insert(crossT, fmt(rect(t, true)) .. " vs header " .. fmt(hr))
							end
						end
					end
					check(#crossT == 0, stag .. ": P1 " .. name .. " a toast never crosses the screen's header", crossT[1])
					for _, t in ipairs(th and th:GetChildren() or {}) do
						if t:IsA("GuiObject") then t:Destroy() end
					end
				end
				sc[3]()
				frames(2)
				task.wait(0.2)
				tut(8)
				local after = TutUi.snapshot()
				check(after.plate ~= nil and after.skipShown == (spec.skip == true), stag .. ": P1 " .. name .. " closed: the plate (and Skip) come back", ("plate %s skip %s"):format(tostring(after.plate ~= nil), tostring(after.skipShown)))
			end
		end
		-- the step's own screens: T12 Upgrades (strength row), T11 the boss panel (UPGRADE)
		for _, own in ipairs({
			{ "Upgrades", "upgrades.strength", SCREENS[3][2], SCREENS[3][3], 12 },
			{ "Boss", "bossPanel.upgrade", function() BossPanel.onProfile({ cash = 1240 }); BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 1 }) end, function() BossPanel.close() end, 11 },
		}) do
			local stag = tag .. " T" .. own[5]
			own[3]()
			frames(3)
			TutUi.show({ kind = "screen", target = own[2], line = "TAP HERE", skip = true, progress = own[5] / 14, key = own[5] .. ":2" })
			tut(14)
			local snap = TutUi.snapshot()
			local hr, pr = headerRect(own[1]), panelRect(own[1])
			check(#snap.holes > 0 and snap.arrowShown and snap.rimsShown == true, stag .. ": P1 the step's own screen keeps its hole, rims and arrow", ("holes %d arrow %s"):format(#snap.holes, tostring(snap.arrowShown)))
			local ar = TutUi.root():FindFirstChild("Arrow")
			check(ar ~= nil and hr ~= nil and not cross(rect(ar, false), hr, 0.5), stag .. ": P1 the arrow stays under the screen's header", ar and hr and (fmt(rect(ar, false)) .. " vs " .. fmt(hr)))
			local pw = TutUi.root():FindFirstChild("PlateWrap")
			local plateOver = false
			local pg = TutUi.root():FindFirstChild("PlateGroup", true)
			if pg and drawn(pg, nil) and pr then
				plateOver = cross(rect(pg, true), pr, 0.5)
			end
			check(not plateOver and not snap.skipShown, stag .. ": P1 the plate is clear of the panel (or hidden) and Skip waits", ("over %s skip %s wrap %s"):format(tostring(plateOver), tostring(snap.skipShown), tostring(pw and pw.Visible)))
			own[4]()
			frames(2)
		end
		TutUi.hide()
		-- the zone odds panel sits under the screens' layer
		do
			local okZ, ZoneCard = pcall(require, Ui.ZoneCard)
			if okZ and type(ZoneCard) == "table" then
				pcall(function()
					ZoneCard.reset()
					ZoneCard._reduced = true
					ZoneCard.show({ zone = 4, first = true, power = Config.Zones.POWER.z4_t1, odds = table.clone(Config.Zones.ROLL_ODDS[4]), homeShare = Config.Zones.ZONE_MIX[4][4] })
				end)
				frames(3)
				local odds = root:FindFirstChild("ZoneOdds", true)
				local layer = Hud.layer()
				if odds and layer then
					local top = odds
					while top.Parent and top.Parent ~= root do top = top.Parent end
					check(top.ZIndex < layer.ZIndex, tag .. ": P1 the zone odds panel is under the screens' layer (an open screen covers it)", ("%d vs %d"):format(top.ZIndex, layer.ZIndex))
				end
				pcall(function() ZoneCard.dismiss(true) end)
				pcall(function() ZoneCard.reset() end)
			end
		end

		-- ------------------------------------------------ P6: a tile never answers with silence
		do
			local base = Hud.silentTaps or 0
			local t = Hud.tile("rebirth", N.ui.tiles.rebirth, 2, function() end)
			for _, cb in ipairs(t.button.callbacks or {}) do cb() end
			task.wait(0.6)
			check((Hud.silentTaps or 0) == base + 1, tag .. ": P6 a screen tile that opens nothing shakes and says why", (Hud.silentTaps or 0) - base)
			local said = false
			local th = Toasts.instance()
			for _, c in ipairs(th and th:GetChildren() or {}) do
				local l = c:FindFirstChild("Text", true)
				if l and l:IsA("TextLabel") and l.Text == (N.ui.reasons.restricted or N.ui.reasons.generic) then said = true end
				if c:IsA("GuiObject") then c:Destroy() end
			end
			check(said, tag .. ": P6 the toast uses the skin's words")
			local t2 = Hud.tile("rebirth", N.ui.tiles.rebirth, 2, Rebirth.toggle)
			base = Hud.silentTaps or 0
			for _, cb in ipairs(t2.button.callbacks or {}) do cb() end
			task.wait(0.6)
			check(Rebirth.isOpen() and (Hud.silentTaps or 0) == base, tag .. ": P6 the REBIRTH tile opens its screen (no extra toast)")
			Rebirth.close()
			frames(2)
		end

		-- ------------------------------------------------ P2 / P3 / P7: Rewards in every state
		local G = U.gap
		local function rewardsRows(stag: string)
			local m = modalFrame("Rewards")
			if not m then
				check(false, stag .. ": P3 the Rewards screen opens")
				return
			end
			sweep(stag, m, "Rewards")
			local s = Kit.scale()
			local need = G * s
			-- P2: the day-7 tag
			local d7 = m:FindFirstChild("Day7", true)
			local chip = d7 and d7:FindFirstChild("SpecialChip", true)
			if chip then
				local lab = d7:FindFirstChild("DayLabel")
				local cr = rect(chip, true)
				check(lab ~= nil and not cross(cr, rect(lab, false), 0.5), stag .. ": P2 the SPECIAL tag clears the DAY 7 label", lab and (fmt(cr) .. " vs " .. fmt(rect(lab, false))))
				check(cr.y1 <= rect(d7, true).y0 + 0.5, stag .. ": P2 the SPECIAL tag sits above the day-7 tile (outlines clear)", fmt(cr) .. " vs " .. fmt(rect(d7, true)))
				local body = m:FindFirstChild("Body", true)
				local sf = body and body.Parent
				if sf and sf:IsA("ScrollingFrame") then
					local cy0 = sf.AbsolutePosition.Y - sf.CanvasPosition.Y
					check(cr.y0 >= cy0 - 0.5, stag .. ": P2 the SPECIAL tag inside the scroll's canvas", ("%.1f vs %.1f"):format(cr.y0, cy0))
				else
					check(body ~= nil and cr.y0 >= body.AbsolutePosition.Y - 0.5, stag .. ": P2 the SPECIAL tag inside the screen's body", body and ("%.1f vs %.1f"):format(cr.y0, body.AbsolutePosition.Y))
				end
			end
			-- P3: the card buttons: four sides to the card, no label
			for _, cname in ipairs({ "GroupCard", "InviteCard" }) do
				local card = m:FindFirstChild(cname, true)
				if card then
					local c = rect(card, false)
					for _, d in ipairs(card:GetDescendants()) do
						if d:IsA("Frame") and d:FindFirstChild("Face") and d:FindFirstChild("Lip") and drawn(d, card) then
							local b = union(rect(d.Face, true), rect(d.Lip, true))
							local gT, gR, gB, gL = b.y0 - c.y0, c.x1 - b.x1, c.y1 - b.y1, b.x0 - c.x0
							check(gT >= need - 0.5 and gR >= need - 0.5 and gB >= need - 0.5 and gL >= need - 0.5, stag .. ": P3 " .. cname .. " " .. d.Name .. " keeps the kit's gap to the card on all four sides (outline included)",
								("top %.1f right %.1f bottom %.1f left %.1f, needs %.1f"):format(gT, gR, gB, gL, need))
							local hit = {}
							for _, l in ipairs(card:GetDescendants()) do
								if l:IsA("TextLabel") and l.Text ~= "" and drawn(l, card) and not l:IsDescendantOf(d) and cross(rect(l, false), b, 0) then
									table.insert(hit, l.Name .. " " .. fmt(rect(l, false)))
								end
							end
							for _, st in ipairs(card:GetDescendants()) do
								if st.Name == "Stickers" and st:IsA("GuiObject") then
									for _, sk in ipairs(st:GetChildren()) do
										if sk:IsA("GuiObject") and cross(rotBox(sk), b, 0) then
											table.insert(hit, "sticker " .. fmt(rotBox(sk)))
										end
									end
								end
							end
							check(#hit == 0, stag .. ": P3 " .. cname .. " " .. d.Name .. " touches no label or sticker", hit[1] and (hit[1] .. " vs " .. fmt(b)))
						end
					end
				end
			end
			-- P3: the CLAIM DAY button: the kit's gap to the tiles (or the days line) above and the cards below
			local claim = m:FindFirstChild("Claim", true)
			local strip = m:FindFirstChild("Strip", true)
			local cards = { m:FindFirstChild("GroupCard", true), m:FindFirstChild("InviteCard", true) }
			if claim and claim:FindFirstChild("Face") and drawn(claim, m) then
				local b = union(rect(claim.Face, true), rect(claim.Lip, true))
				local above = -math.huge
				if strip then
					for _, t in ipairs(strip:GetChildren()) do
						if t:IsA("GuiObject") and string.match(t.Name, "^Day%d$") then
							above = math.max(above, rect(t, true).y1)
						end
					end
				end
				local dl = m:FindFirstChild("DaysLeft", true)
				if dl and dl.Visible then
					above = math.max(above, rect(dl, false).y1)
				end
				local below = math.huge
				for _, cd in ipairs(cards) do
					if cd then below = math.min(below, rect(cd, true).y0) end
				end
				check(b.y0 - above >= need - 0.5, stag .. ": P3 CLAIM DAY keeps the kit's gap to the tile row and the days line above it", ("%.1f, needs %.1f"):format(b.y0 - above, need))
				check(below == math.huge or below - b.y1 >= need - 0.5, stag .. ": P3 CLAIM DAY keeps the kit's gap to the cards below it", ("%.1f, needs %.1f"):format(below - b.y1, need))
			end
			local nw = m:FindFirstChild("NextWell", true)
			if nw and drawn(nw, m) then
				local r = rect(nw, false)
				local hit = false
				for _, cd in ipairs(cards) do
					if cd and cross(rect(cd, true), r, 0) then hit = true end
				end
				check(not hit, stag .. ": P3 the 'Next reward in' line touches no card")
			end
		end
		local function ropen(index, claimable, lastDay, groupRewarded, member, phase)
			Rewards.reset()
			Rewards.close()
			task.wait()
			svcState.member = member == true
			Rewards.onQuote(quote(index, claimable))
			Rewards.onState(rstate(index, claimable, lastDay, groupRewarded))
			Rewards.open()
			task.wait(0.25)
			if phase == "again" then
				Rewards.onResult({ action = "group", ok = false, reason = "notMember" })
				task.wait(0.2)
			elseif phase == "pending" then
				svcState.join = "JoinRequestPending"
				local gb = Rewards.snapshot().refs.groupButton
				if gb then for _, cb in ipairs(gb.callbacks) do cb() end end
				task.wait(0.25)
				svcState.join = "None"
			elseif phase == "noinvite" then
				svcState.can = false
				Rewards.close() task.wait()
				Rewards.open() task.wait(0.3)
				svcState.can = true
			end
		end
		for day = 1, 7 do
			ropen(day, true, if day == 1 then 0 else 19999, false, false)
			rewardsRows(("%s Rewards day %d claimable"):format(tag, day))
		end
		ropen(2, false, 20000, false, false); rewardsRows(tag .. " Rewards claimed today (next line), JOIN")
		ropen(2, false, 20000, false, true); rewardsRows(tag .. " Rewards group CLAIM")
		ropen(2, false, 20000, false, true, "again"); rewardsRows(tag .. " Rewards group TRY AGAIN")
		ropen(2, false, 20000, false, false, "pending"); rewardsRows(tag .. " Rewards group pending")
		ropen(2, false, 20000, true, true); rewardsRows(tag .. " Rewards group claimed")
		ropen(1, true, 0, true, false, "noinvite"); rewardsRows(tag .. " Rewards invite unavailable")
		ropen(7, true, 19999, true, true); rewardsRows(tag .. " Rewards day 7 Champ Roo, all claimed")
		Rewards.reset()
		Rewards.close()
		frames(2)

		-- ------------------------------------------------ P4 / P7: the Shop
		for _, st in ipairs({ { "new player", false, false }, { "Auto Punch owner", true, false }, { "restricted", false, true } }) do
			local stag = tag .. " Shop " .. st[1]
			shopState(st[2], st[3])
			ShopCtl.open()
			frames(3)
			local sf = modalFrame("Shop")
			check(sf ~= nil, stag .. ": P4 Shop opens")
			if sf then
				sweep(stag, sf, "Shop")
				local scroll = sf:FindFirstChild("Scroll", true)
				local cards = {}
				for _, d in ipairs(scroll:GetChildren()) do
					if d:IsA("GuiObject") and (string.match(d.Name, "^Card_") or d.Name == "Featured") then
						table.insert(cards, d)
					end
				end
				local x0, x1 = math.huge, -math.huge
				for _, c in ipairs(cards) do
					x0, x1 = math.min(x0, c.AbsolutePosition.X), math.max(x1, c.AbsolutePosition.X + c.AbsoluteSize.X)
				end
				local bc = scroll:FindFirstChild("BoughtCash")
				check(bc ~= nil and math.abs(bc.AbsolutePosition.X - x0) <= 1.5 and math.abs(bc.AbsolutePosition.X + bc.AbsoluteSize.X - x1) <= 1.5, stag .. ": P4 the bought-cash strip spans the full width under the packs", bc and ("%.0f..%.0f of %.0f..%.0f"):format(bc.AbsolutePosition.X, bc.AbsolutePosition.X + bc.AbsoluteSize.X, x0, x1))
				-- rows: cards that share a top
				local rows = {}
				for _, c in ipairs(cards) do
					if c.Name ~= "Featured" then
						local k = math.floor(c.AbsolutePosition.Y + 0.5)
						rows[k] = rows[k] or {}
						table.insert(rows[k], c)
					end
				end
				local off = {}
				for _, r in pairs(rows) do
					local l, rr = math.huge, -math.huge
					for _, c in ipairs(r) do
						l, rr = math.min(l, c.AbsolutePosition.X), math.max(rr, c.AbsolutePosition.X + c.AbsoluteSize.X)
					end
					if math.abs((l - x0) - (x1 - rr)) > 1 + 2 * Kit.scale() then -- whole design px placement: within a design px each side
						table.insert(off, ("%d cards at y %.0f: left %.0f right %.0f"):format(#r, r[1].AbsolutePosition.Y, l - x0, x1 - rr))
					end
				end
				check(#off == 0, stag .. ": P4 every row of cards is full or centred (no card alone in the first column)", off[1])
			end
			ShopCtl.close()
			frames(2)
		end

		-- ------------------------------------------------ P5 / P7: Pets
		for _, st in ipairs({ { "following", { "pet_power", "pet_guard" }, { "pet_power" } }, { "none owned", {}, {} } }) do
			local stag = tag .. " Pets " .. st[1]
			Pets.reset()
			Pets._setBuyFn(function() return true, nil end)
			Pets._setSendFn(function() end)
			Pets.onState({ owned = st[2], shown = st[3] })
			Pets.open()
			frames(3)
			local pf = modalFrame("Pets")
			if pf then
				sweep(stag, pf, "Pets")
				local scroll = pf:FindFirstChild("Scroll", true)
				local bad, clip = {}, {}
				for _, id in ipairs(Config.Pets.ORDER) do
					local c = pf:FindFirstChild("Card_" .. id, true)
					local sk = c and c:FindFirstChild("Benefit")
					if sk then
						local sb = rotBox(sk)
						for _, d in ipairs(c:GetDescendants()) do
							if d:IsA("Frame") and d:FindFirstChild("Face") and d:FindFirstChild("Lip") and drawn(d, c) then
								local b = union(rect(d.Face, true), rect(d.Lip, true))
								if cross(sb, b, 0) then
									table.insert(bad, id .. " " .. fmt(sb) .. " vs " .. d.Name .. " " .. fmt(b))
								end
							end
						end
						local cs = c:FindFirstChild("ComingSoon")
						if cs and cross(sb, rect(cs, true), 0) then
							table.insert(bad, id .. " over COMING SOON")
						end
						local cr = rect(c, false)
						if scroll then
							local wx0, wx1 = scroll.AbsolutePosition.X, scroll.AbsolutePosition.X + scroll.AbsoluteWindowSize.X
							local cy0 = scroll.AbsolutePosition.Y - scroll.CanvasPosition.Y
							local cy1 = cy0 + scroll.AbsoluteCanvasSize.Y
							if sb.x0 < wx0 - 0.5 or sb.x1 > wx1 + 0.5 or sb.y0 < cy0 - 0.5 or sb.y1 > cy1 + 0.5 or sb.y1 > cr.y1 + 0.5 or sb.x0 < cr.x0 - 0.5 then
								table.insert(clip, id .. " " .. fmt(sb) .. " card " .. fmt(cr))
							end
						end
					end
				end
				check(#bad == 0, stag .. ": P5 no benefit badge covers a button of its card", bad[1])
				check(#clip == 0, stag .. ": P5 every benefit badge stays inside its card and the scroller (not clipped)", clip[1])
			end
			Pets.close()
			frames(2)
		end

		-- ------------------------------------------------ P7: the rest of the screens and states
		local function one(name, open, close)
			open()
			frames(3)
			sweep(tag .. " " .. name, modalFrame(name), name)
			close()
			frames(2)
		end
		BossPanel.onProfile({ cash = 1240 })
		one("Boss", function() BossPanel.open({ uid = "4242-1", creatureId = "z1_t1", level = 3, income = 1.5, spot = 1 }) end, function() BossPanel.close() end)
		one("Upgrades", SCREENS[3][2], SCREENS[3][3])
		shopState(true, false)
		one("Spin", function() SpinCtl.selectZone(1); SpinCtl.open() end, function() SpinCtl.close() end)
		one("Bag", SCREENS[7][2], SCREENS[7][3])
		one("Settings", function() Settings.onProfile({ settings = { music = 0, effects = 1 } }); Settings.open() end, function() Settings.close() end)
		one("Settings", function() Settings.onProfile({ settings = { music = 0.5, effects = 0.3 } }); Settings.open() end, function() Settings.close() end)
		one("Rebirth", SCREENS[6][2], SCREENS[6][3])
		one("Rebirth", function() Rebirth.onProfile({ power = 10.4e6, rebirths = 0, spinTickets = 12, boughtCash = 125000, cash = 1240 }); Rebirth.open() end, function() Rebirth.close() end)
		Rebirth.open(); frames(2)
		one("RebirthConfirm", function() Rebirth.openConfirm() end, function() Rebirth.close() end)
		one("StarterOffer", function() StarterOffer.show(true) end, function() StarterOffer.close() end)
		one("Offline", function() Offline.show({ seconds = 4320, total = 21600, perBoss = {} }) end, function() Hud.destroy(); setup(v) end)
		local okD, DropConfirm = pcall(require, Ui:FindFirstChild("DropConfirm"))
		if okD and type(DropConfirm) == "table" and DropConfirm.open then
			one("DropConfirm", function() DropConfirm.open({ creatureId = "z1_t4", level = 3, bought = "pack" }) end, function() DropConfirm.close() end)
		end
		pcall(function() TutUi.destroy() end)
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	say("ReleasePlaytest: ERROR " .. tostring(err))
end
Rewards._fire, Rewards._svc, Rewards._now = nil, nil, nil
pcall(function() Rewards.reset() end)
pcall(function() Upgrades._sender = nil end)
pcall(function() TutUi.destroy() end)
pcall(function() Hud.destroy() end)
pcall(function() ShopCtl._noSend(false); SpinCtl._noSend(false) end)
cleanup()
local fams = {}
for _, k in ipairs({ "P1", "P2", "P3", "P4", "P5", "P6", "P7" }) do
	table.insert(fams, ("%s %d/%d"):format(k, counts[k][1], counts[k][2]))
end
say("ReleasePlaytest: families (pass/fail) " .. table.concat(fams, ", "))
local found = {}
for k in pairs(p7found) do table.insert(found, k) end
table.sort(found)
for _, k in ipairs(found) do say("ReleasePlaytest: P7 found " .. k) end
say(("ReleasePlaytest: %d passed, %d failed"):format(passed, failed))
say(failed == 0 and "ReleasePlaytest: PASS" or "ReleasePlaytest: FAIL")
-- the run outlives an MCP call: the lines are kept in ServerStorage.ReleasePlaytestLog (read it, then destroy it)
do
	local old = game:GetService("ServerStorage"):FindFirstChild("ReleasePlaytestLog")
	if old then old:Destroy() end
	local sv = Instance.new("StringValue")
	sv.Name = "ReleasePlaytestLog"
	sv.Value = table.concat(LOG, string.char(10))
	sv.Parent = game:GetService("ServerStorage")
end
