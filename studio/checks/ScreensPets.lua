if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F9-6 Pets screen check (gui-designer). Edit mode, studio lock held by the orchestrator's wave gate, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensPets.lua")
-- Builds the HUD, the toasts and Ui/Pets into StarterGui at five viewports, drives the screen through the module's own handlers (Pets.onState,
-- Pets.onResult: the local fake, no remote), with the buy and send functions STUBBED (_setBuyFn, _setSendFn: no real prompt, no remote). Reads layout
-- back in screen px: stud tile on every surface (Kit.studAudit), 7 cards, names / benefits / prices from the skin and Config, text >= 14 px and targets
-- >= 44 px on screen (Kit.audit), card states (not owned + pass id, not owned + id 0 = COMING SOON, owned), the id-0 pet never prompts, the prompt runs
-- once per tap, the follow limit (3) and its explanation, a refused Show reverts, missing state does not error.
-- On-screen mode: workspace attribute ScreensPetsShow = mixed | full | none   (mixed: 2 owned, 2 follow; full: all 7 owned, 3 follow and the limit toast;
-- none: nothing owned) and ScreensPetsVp = phone | small | tablet | desktop | desktop2. The run LEAVES the screen in StarterGui, clears both
-- attributes. Run once more with neither set to remove it.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local Pets = require(Ui.Pets)
local Shared = game:GetService("ReplicatedStorage").Shared
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local Ids = require(Shared.Ids)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", key = "phone", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", key = "small", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", key = "tablet", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", key = "desktop", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", key = "desktop2", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensPets: FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or ""))
	end
end
local function rect(root, obj)
	local p = obj.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + obj.AbsoluteSize.X, y1 = p.Y + obj.AbsoluteSize.Y }
end
local function fmt(r)
	return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1)
end

local calls, sends = {}, {}
local function stubs()
	Pets.reset()
	calls, sends = {}, {}
	Pets._setBuyFn(function(key)
		table.insert(calls, key)
		return true, nil
	end)
	Pets._setSendFn(function(list)
		table.insert(sends, table.clone(list))
	end)
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	Toasts.build(Hud.root())
	stubs()
	Pets.build()
	return Hud.root()
end

local function frameOf()
	return Hud.layer():FindFirstChild("Modal_Pets")
end

local function drive(show)
	if show == "full" then
		Pets.onState({ owned = Ids.PETS, shown = { "pet_power", "pet_cash", "pet_zoom" } })
	elseif show == "mixed" then
		Pets.onState({ owned = { "pet_power", "pet_guard" }, shown = { "pet_power", "pet_guard" } })
	else
		Pets.onState({ owned = {}, shown = {} })
	end
	Pets.open()
	if show == "full" then
		Pets.toggle("pet_brawler") -- the 4th: the limit toast
	end
end

local show = workspace:GetAttribute("ScreensPetsShow")
if type(show) == "string" and show ~= "" then
	local vpKey = workspace:GetAttribute("ScreensPetsVp") or "phone"
	local v = VPS[1]
	for _, c in ipairs(VPS) do
		if c.key == vpKey then
			v = c
		end
	end
	setup(v)
	drive(show)
	workspace:SetAttribute("ScreensPetsShow", nil)
	workspace:SetAttribute("ScreensPetsVp", nil)
	print(("ScreensPets: left %s on screen at %s (run with neither attribute set to remove it)"):format(show, v.name))
else
	local ok, err = pcall(function()
		local S = N.ui.petsScreen
		for _, v in ipairs(VPS) do
			local tag = v.name
			local root = setup(v)
			local touch = not v.mouse
			-- the three states at once: pet_power owned and following, pet_cash buyable (id set), pet_brawler COMING SOON (id 0)
			Pets.onState({ owned = { "pet_power" }, shown = { "pet_power" } })
			Pets.open()
			task.wait()
			local frame = frameOf()
			check(frame ~= nil, tag .. ": the screen opens")
			if not frame then
				continue
			end
			local panel = frame:FindFirstChild("Panel")
			local pr, rr = rect(root, panel), rect(root, root)
			check(panel:FindFirstChild("Studs") ~= nil, tag .. ": panel carries the stud tile")
			check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": panel inside the screen", fmt(pr) .. " of " .. fmt(rr))
			local sa = Kit.studAudit(frame)
			check(#sa.flat == 0 and sa.checked + sa.wells >= 20 and #sa.studdedWells == 0, tag .. ": every surface carries the stud tile (" .. sa.studded .. " of " .. sa.checked .. "; " .. sa.wells .. " clean text wells, M5 P4)", sa.flat[1])
			local au = Kit.audit(frame)
			check(#au.smallText == 0, tag .. ": every text is 14 px or more on screen (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. " " .. string.format("%.1f", au.smallText[1].px)))
			check(#au.smallTarget == 0 or not touch, tag .. ": every target is 44 px or more on screen (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. " " .. string.format("%.0fx%.0f", au.smallTarget[1].w, au.smallTarget[1].h)))
			check(#au.smallTarget == 0, tag .. ": desktop targets too (the hit area)", au.smallTarget[1] and au.smallTarget[1].name)
			-- seven cards in Config order, each with the skin's name and benefit, and a portrait slot
			local scroll = frame:FindFirstChild("Scroll", true)
			check(scroll ~= nil, tag .. ": the scroll exists")
			local cards = 0
			for _, id in ipairs(Config.Pets.ORDER) do
				local c = frame:FindFirstChild("Card_" .. id, true)
				check(c ~= nil, tag .. ": card " .. id)
				if c then
					cards += 1
					check(c:FindFirstChild("Backing") ~= nil and c.Backing:FindFirstChild("Studs") ~= nil and math.abs(c.Backing.Rotation) <= 3, tag .. ": card " .. id .. " is studded (the Backing tilts at most 3 degrees; the text on it stays straight)")
					check(c.Name:len() > 0 and c:FindFirstChild("Name").Text == string.upper(N.pets[id]), tag .. ": " .. id .. " name from the skin", c:FindFirstChild("Name").Text)
					local sticker = c:FindFirstChild("Benefit")
					local stText = sticker and sticker:FindFirstChild("Text", true)
					-- REL-PT-5: a badge wider than the picture breaks at its first space onto two lines (the same words; only the line break differs)
					check(stText ~= nil and (string.gsub(stText.Text, "%s+", " ")) == S.benefit[id] and S.benefit[id] ~= "" and math.abs(sticker.Rotation) <= 8, tag .. ": " .. id .. " benefit in plain words, on a tilted sticker", stText and stText.Text)
					check(c.Portrait.Position.Y.Offset == -Config.UiScreens.PETS.PIC_OVER and c.Portrait.Size.X.Offset == Config.UiScreens.PETS.PIC and c.Portrait:FindFirstChild("Shelf") ~= nil, tag .. ": " .. id .. " the picture is 128, 10 px over the card's top, on a shelf")
					check(c:FindFirstChild("Portrait") ~= nil and c.Portrait:GetAttribute("TextWell") == true, tag .. ": " .. id .. " has its portrait slot, a clean well (M5 P4)")
					check(c:FindFirstChild("DescWell") ~= nil and c.DescWell:FindFirstChild("Studs") == nil and c.DescWell:GetAttribute("TextBare") == true and c.DescWell.BackgroundTransparency == 1, tag .. ": " .. id .. " one-line description is a bare box (REL-UI-1: no fill)")
					if Skin.Icons[id] == 0 then
						check(c.Portrait:FindFirstChild("PortraitName") ~= nil, tag .. ": " .. id .. " (icon id 0) draws the well with its name")
					end
					local passId = (Config.Shop.IDS[Config.Pets.PASS[id]] or 0)
					if id == "pet_power" then
						-- M5 G3: the OWNED tag gives its room to the FOLLOW / FOLLOWING word where both do not fit (Ui/Pets; TextFit); then the button spans the column
						local fb = c:FindFirstChild("Follow")
						local wide = fb ~= nil and c:FindFirstChild("DescWell") ~= nil and math.abs(fb.Size.X.Offset - c.DescWell.Size.X.Offset) < 1
						check((c:FindFirstChild("OwnedTag") ~= nil or wide) and fb ~= nil and c:FindFirstChild("Buy") == nil, tag .. ": owned card: OWNED tag (or the full-width FOLLOW button where both do not fit) and Follow, no Buy")
						check(c.Follow.Face.Label.Text == S.followOn, tag .. ": a following pet reads " .. S.followOn, c.Follow.Face.Label.Text)
					elseif passId == 0 then
						check(c:FindFirstChild("ComingSoon") ~= nil and c:FindFirstChild("Buy") == nil and c:FindFirstChild("Follow") == nil, tag .. ": " .. id .. " (pass id 0): COMING SOON, no Buy")
					else
						local b = c:FindFirstChild("Buy")
						-- W3 integration: the LIVE price of the pet's pass (the shop's Shop.price), never Config.Pets.PROPOSED_ROBUX
						local ShopUi = require(Ui.Shop)
						local price = ShopUi.price(Config.Pets.PASS[id])
						local proposed = Config.Pets.PROPOSED_ROBUX[id]
						local want = if price then Skin.Names.ui.robuxPrefix .. Kit.commas(price) else nil
						check(b ~= nil and (want == nil or b.Face.Label.Text == want), tag .. ": " .. id .. " price tag is the pass's live price (" .. tostring(price) .. ")", b and b.Face.Label.Text)
						check(b ~= nil and (price == proposed or b.Face.Label.Text ~= Skin.Names.ui.robuxPrefix .. Kit.commas(proposed)), tag .. ": " .. id .. " never shows the proposed price " .. tostring(proposed) .. " when the live one differs", b and b.Face.Label.Text)
					end
					if scroll then
						local cr, sr = rect(root, c), rect(root, scroll)
						check(cr.x0 >= sr.x0 - 1 and cr.x1 <= sr.x1 + 1, tag .. ": card " .. id .. " inside the list width", fmt(cr) .. " of " .. fmt(sr))
					end
				end
			end
			check(cards == 7, tag .. ": 7 cards", tostring(cards))
			check(frame:FindFirstChild("Strip", true) ~= nil and frame:FindFirstChild("Strip", true):GetAttribute("TextBare") == true, tag .. ": the follow strip is a bare box (REL-UI-1: no fill)")
			check(frame:FindFirstChild("Count", true).Text == Hud.fill(S.following, { n = 1, max = Config.Pets.FOLLOW_MAX }), tag .. ": the strip counts the followers")
			-- 2026-12-02 (the manager, on a phone: the Pets header band was taller than Upgrades' and Shop's, the list hard to scroll): the title band and
			-- the scroll's height equal Upgrades' and Shop's at every size (within 2 px), and the panel's frame sits where theirs does.
			local mine = { head = panel.Header.AbsoluteSize.Y, scroll = scroll and scroll.AbsoluteSize.Y or 0, panelY = panel.AbsolutePosition.Y, panelW = panel.AbsoluteSize.X, panelX = panel.AbsolutePosition.X }
			check(scroll ~= nil and frame:FindFirstChild("Strip", true).Parent == scroll, tag .. ": the follow strip is inside the scroll (it does not take the list's height)")
			local room = Hud.modalRoom() * Kit.scale()
			check(math.abs(mine.scroll - room) <= 2, tag .. ": the list fills the modal's room, as Shop and Upgrades do", ("%.1f vs %.1f"):format(mine.scroll, room))
			Pets.close()
			for _, other in ipairs({ "Shop", "Upgrades" }) do
				local okO, errO = pcall(function()
					local M = require(Ui[other])
					M.build()
					M.open()
					task.wait()
					local fo = Hud.layer():FindFirstChild("Modal_" .. other)
					local po = fo and fo:FindFirstChild("Panel")
					local so = po and (po:FindFirstChild("Scroll", true) or po:FindFirstChildWhichIsA("ScrollingFrame", true))
					local dh = po and (po.Header.AbsoluteSize.Y - mine.head)
					check(po ~= nil and math.abs(dh) <= 2, tag .. ": the title band is as tall as " .. other .. "'s", po and (("%.1f vs %.1f"):format(mine.head, po.Header.AbsoluteSize.Y)))
					if so then
						check(math.abs(so.AbsoluteSize.Y - mine.scroll) <= 2, tag .. ": the list is as tall as " .. other .. "'s", ("%.1f vs %.1f"):format(mine.scroll, so.AbsoluteSize.Y))
					else
						print("ScreensPets: INFO " .. other .. " has no Scroll here (" .. tag .. ")")
					end
					if po then
						-- the same top edge as theirs (Upgrades is a narrower panel by design, 640 against 780, so only Shop's width and x must match)
						check(math.abs(po.AbsolutePosition.Y - mine.panelY) <= 2 and (other ~= "Shop" or (math.abs(po.AbsoluteSize.X - mine.panelW) <= 2 and math.abs(po.AbsolutePosition.X - mine.panelX) <= 2)), tag .. ": the panel is placed as " .. other .. "'s", ("y %.1f vs %.1f"):format(mine.panelY, po.AbsolutePosition.Y))
					end
					M.close()
				end)
				if not okO then
					print("ScreensPets: INFO " .. other .. " comparison skipped at " .. tag .. ": " .. tostring(errO))
				end
			end
			check(frameOf() == nil, tag .. ": closes")
			Hud.destroy()
		end

		-- ---- behaviour, once (on the phone size)
		local root = setup(VPS[1])
		-- registers on the slot: Hud.open("pets") opens it
		Pets.start({})
		task.wait()
		check(Hud.open("pets") == true, "Hud.open(pets) reaches the screen")
		task.wait()
		check(Pets.isOpen(), "the HUD slot opens the Pets screen")
		Pets.close()
		-- the id-0 pet never prompts; an unowned pet with an id prompts once per tap; an owned pet never prompts
		-- M6-G1 (changed row, K22): the four new pet passes have ids now (pet_brawler included); the id-0 row uses any pet still at 0
		local soonId = nil
		for _, pid in ipairs(Ids.PETS) do
			if (Config.Shop.IDS[Config.Pets.PASS[pid]] or 0) == 0 then soonId = pid break end
		end
		if soonId then
			local okSoon, why = Pets.buy(soonId)
			check(okSoon == false and why == "soon" and #calls == 0, soonId .. " (pass id 0): no prompt", tostring(why))
		else
			print("ScreensPets: INFO every pet has a pass id (M6 K22): the id-0 'no prompt' row has no subject")
		end
		check(Config.Shop.IDS[Config.Pets.PASS.pet_cash] ~= nil, "pet_cash has a pass id in Config (the test pet)")
		local ok1 = Pets.buy("pet_cash")
		local ok2, why2 = Pets.buy("pet_cash") -- a double tap
		check(ok1 == true and ok2 == false and why2 == "busy" and #calls == 1 and calls[1] == Config.Pets.PASS.pet_cash, "double tap: the prompt function ran once with the pet's pass", #calls .. " calls")
		Pets.onState({ owned = { "pet_cash" }, shown = {} })
		local n = #calls
		local okOwned, whyOwned = Pets.buy("pet_cash")
		check(okOwned == false and whyOwned == "owned" and #calls == n, "an owned pet never prompts")
		-- follow: up to 3, the 4th says why
		Pets.onState({ owned = Ids.PETS, shown = {} })
		Pets.open()
		task.wait()
		local ids = { "pet_power", "pet_cash", "pet_zoom" }
		for i, id in ipairs(ids) do
			local okT = Pets.toggle(id)
			check(okT == true and #sends == i and #sends[i] == i, "follow " .. id .. " sends Pets.Show with " .. i, tostring(okT))
			task.wait(0.55) -- Pets.Show is 2 a second
		end
		task.wait()
		check(frameOf():FindFirstChild("Count", true).Text == Hud.fill(S.following, { n = 3, max = 3 }), "the strip says 3 of 3")
		local toastsBefore = #Toasts.instance():GetChildren()
		local ok4, why4 = Pets.toggle("pet_brawler")
		check(ok4 == false and why4 == "limit" and #sends == 3, "the 4th follow is refused and sends nothing", tostring(why4))
		task.wait()
		check(#Toasts.instance():GetChildren() > toastsBefore, "the 4th tap gives a toast that explains why")
		local okOff = Pets.toggle("pet_cash")
		check(okOff == true and #sends == 4 and #sends[4] == 2 and not Pets.following("pet_cash"), "unfollow sends the shorter list")
		task.wait(0.55)
		-- the server refuses: the screen goes back to what was true
		Pets.toggle("pet_cash")
		check(Pets.following("pet_cash"), "follow shows at once")
		Pets.onResult({ ok = false, reason = "save", shown = { "pet_power", "pet_zoom" } })
		check(not Pets.following("pet_cash") and Pets.following("pet_power"), "a refused Show puts the old followers back")
		Pets.onResult({ ok = true, shown = { "pet_zoom" } })
		check(#Pets.state().shown == 1 and Pets.following("pet_zoom"), "Pets.Result ok keeps the server's list")
		-- a bad payload is ignored; a screen with no Pets.State yet still opens
		local okBad = pcall(function()
			Pets.onState(nil); Pets.onState("x"); Pets.onResult(nil); Pets.onResult({ ok = false })
		end)
		check(okBad, "bad payloads do not error")
		Pets.close()
		Pets.reset()
		stubs()
		local okOpen = pcall(Pets.open)
		task.wait()
		local f2 = frameOf()
		check(okOpen and f2 ~= nil and #f2:FindFirstChild("Scroll", true):GetChildren() >= 7, "no Pets.State yet: the screen opens with every card")
		Pets.close()
		-- Names and Icons rows exist in the skin for all seven
		for _, id in ipairs(Ids.PETS) do
			check(type(N.pets[id]) == "string" and N.pets[id] ~= "" and Skin.Icons[id] ~= nil, "skin rows for " .. id)
		end
	end)
	if not ok then
		failed += 1
		print("ScreensPets: ERROR " .. tostring(err))
	end
	pcall(function() Pets.close(); Pets.reset(); Hud.destroy() end)
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then
			g:Destroy()
		end
	end
	print(("ScreensPets: %d passed, %d failed"):format(passed, failed))
	print(failed == 0 and "ScreensPets: PASS" or "ScreensPets: FAIL")
end
