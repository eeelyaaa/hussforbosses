if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- ScreensAdminGift (ADMIN-GIFT; scripter-gift, 2026-12-02): the creator's GIFT button and gift panel, laid out at five viewports. EDIT MODE,
-- after a sync, holding the studio lock:  require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensAdminGift.lua")
-- Builds the HUD (with every slot of both columns), the toasts and Ui/AdminGift into StarterGui with the remote STUBBED (_setSendFn) and
-- drives it with fake server messages (onAccess / onState). AdminGift.testBar stands in for each device's top bar (Studio's edit
-- viewport has none). Reads back in screen px: no button before access; the button inside the top bar and the screen, 44 px tall, touching
-- no HUD slot, the counters or the event slot; the panel inside the screen; every text >= 14 px, every target >= 44 px (Kit.audit); 3
-- players x 7 cells; GIVE / REMOVE / BOUGHT per state; the id box; access off removes the button. Removes everything.
local StarterGui = game:GetService("StarterGui")
local Ui = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local AG = require(Ui.AdminGift)
local Shared = game:GetService("ReplicatedStorage").Shared
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local N = Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false, bar = Rect.new(108, 0, 766, 58), insets = { left = 0, top = 0, right = 0, bottom = 0 } },
	{ name = "notched phone 932x430", vp = Vector2.new(932, 430), mouse = false, bar = Rect.new(170, 0, 870, 58), insets = { left = 62, top = 0, right = 62, bottom = 21 } },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false, bar = Rect.new(108, 0, 532, 58), insets = { left = 0, top = 0, right = 0, bottom = 0 } },
	{ name = "phone, a 36 px top bar 874x402", vp = Vector2.new(874, 402), mouse = false, bar = Rect.new(108, 0, 766, 36), insets = { left = 0, top = 0, right = 0, bottom = 0 } },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false, bar = Rect.new(108, 0, 916, 58), insets = { left = 0, top = 0, right = 0, bottom = 0 } },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true, bar = Rect.new(120, 0, 1800, 58), insets = { left = 0, top = 0, right = 0, bottom = 0 } },
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1; print(("ScreensAdminGift: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function rect(o)
	return { x0 = o.AbsolutePosition.X, y0 = o.AbsolutePosition.Y, x1 = o.AbsolutePosition.X + o.AbsoluteSize.X, y1 = o.AbsolutePosition.Y + o.AbsoluteSize.Y }
end
local function hit(a, b) return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5 end
local function fmt(r) return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1) end

local sends = {}
local function fakeState(pending)
	local rows = {
		{ userId = 101, name = "Alpha", user = "alpha_player", pets = { pet_cash = "gift", pet_power = "bought", pet_zoom = "both" } },
		{ userId = 102, name = "A very long display name here", user = "a_very_long_user_name_20", pets = {} },
		{ userId = 103, name = "Gamma", user = "gamma", pets = { pet_vault = "gift" } },
	}
	return { ok = true, action = "list", players = rows, pending = pending }
end
local ok, err = pcall(function()
	for _, v in ipairs(VPS) do
		local tag = v.name
		Kit.testInsets = v.insets
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		Toasts.build(Hud.root())
		for _, t in ipairs({ { "shop", 1 }, { "bag", 1.8 }, { "rebirth", 2 }, { "settings", 3 } }) do
			pcall(Hud.tile, t[1], N.ui.tiles[t[1]] or t[1], t[2], function() end)
		end
		AG.testBar = v.bar
		AG.build()
		sends = {}
		AG._setSendFn(function(p) table.insert(sends, p) end)
		task.wait(0.1)
		check(AG.button() == nil, tag .. ": no GIFT button before the server grants access")
		AG.onAccess({ on = true })
		task.wait(0.2)
		local b = AG.button()
		check(b ~= nil, tag .. ": GiftAccess on builds the GIFT button")
		if b then
			local root = Hud.root()
			local rr, br = rect(root), rect(b.root)
			local barR = { x0 = v.bar.Min.X, y0 = v.bar.Min.Y, x1 = v.bar.Max.X, y1 = v.bar.Max.Y }
			check(br.x0 >= barR.x0 - 0.5 and br.x1 <= barR.x1 + 0.5, tag .. ": the button sits in the top bar's free span (right of Roblox's buttons)", fmt(br) .. " bar " .. fmt(barR))
			check(br.x1 <= rr.x1 + 0.5 and br.y1 <= rr.y1 + 0.5, tag .. ": the button is on screen", fmt(br))
			check(b.root.AbsoluteSize.Y >= 43.5, tag .. ": the button is 44 px or taller on screen", b.root.AbsoluteSize.Y)
			-- Hud lays the counters and both slot columns from GuiService.TopbarInset.Max.Y down (cy = bar + gap; the left column under the
			-- counters, the right column from cy). Studio's edit viewport has no bar (0), so the HUD is read here and moved down by the stand-in
			-- bar's height, which is where Hud.place puts it on that device.
			local dy = v.bar.Max.Y
			local function shifted(r) return { x0 = r.x0, x1 = r.x1, y0 = r.y0 + dy, y1 = r.y1 + dy } end
			local touches = {}
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 0 and (string.sub(d.Name, 1, 5) == "Tile_" or d.Name == "Counters" or d.Name == "EventSlot") and not d:IsDescendantOf(b.root) then
					if hit(br, shifted(rect(d))) then table.insert(touches, d.Name .. " " .. fmt(shifted(rect(d)))) end
				end
			end
			local c = Hud.counters.instance and Hud.counters.instance()
			if c and hit(br, shifted(rect(c))) then table.insert(touches, "counters " .. fmt(shifted(rect(c)))) end
			local es = Hud.eventSlot()
			if es and hit(br, shifted(rect(es))) then table.insert(touches, "event slot " .. fmt(shifted(rect(es)))) end
			check(c ~= nil and c.AbsolutePosition.Y >= 0 and br.y0 >= -0.5 and br.y1 <= dy + Skin.Tokens.ui.safeGapPx - 1, tag .. ": the button starts on screen and ends above the HUD's first row (bar " .. dy .. " + gap " .. Skin.Tokens.ui.safeGapPx .. "; ends " .. string.format("%.0f", br.y1) .. ")")
			check(#touches == 0, tag .. ": the button touches no HUD slot, the counters or the event slot", table.concat(touches, "; "))
		end
		-- the panel with three players and a pending row
		AG.open()
		task.wait(0.1)
		check(#sends >= 1 and sends[#sends].action == "list", tag .. ": opening asks the server for the list", #sends)
		AG.onState(fakeState(nil))
		task.wait(0.2)
		local frame = Hud.layer():FindFirstChild("Modal_AdminGift")
		check(frame ~= nil, tag .. ": the panel opens")
		if frame then
			local panel = frame:FindFirstChild("Panel")
			local pr, rr = rect(panel), rect(Hud.root())
			check(pr.x0 >= rr.x0 - 0.5 and pr.y0 >= rr.y0 - 0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag .. ": the panel is inside the screen", fmt(pr))
			local au = Kit.audit(frame)
			check(#au.smallText == 0, tag .. ": every text 14 px or more (" .. au.texts .. ")", au.smallText[1] and (au.smallText[1].name .. " " .. string.format("%.1f", au.smallText[1].px)))
			check(#au.smallTarget == 0, tag .. ": every target 44 px or more (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. string.format(" %.0fx%.0f", au.smallTarget[1].w, au.smallTarget[1].h)))
			local cells = 0
			for _, d in ipairs(frame:GetDescendants()) do if string.sub(d.Name, 1, 4) == "Pet_" then cells += 1 end end
			check(cells == 21, tag .. ": 3 players x 7 pet cells", cells)
			local function actText(userIndex, petId)
				local pl = frame:FindFirstChild("Player_" .. (100 + userIndex), true)
				if not pl then return nil end
				local cellsIn = {}
				for _, d in ipairs(pl.Parent:GetChildren()) do if d.Name == "Pet_" .. petId then table.insert(cellsIn, d) end end
				table.sort(cellsIn, function(a, b2) return a.AbsolutePosition.Y < b2.AbsolutePosition.Y end)
				-- the cell of row userIndex: the cells of one pet in player order
				local cell = cellsIn[userIndex]
				local act = cell and cell:FindFirstChild("Act")
				local label = act and act:FindFirstChildWhichIsA("TextLabel", true)
				return label and label.Text, act
			end
			local w = N.ui.adminGift
			check(actText(1, "pet_cash") == w.remove and actText(1, "pet_power") == w.bought and actText(1, "pet_zoom") == w.bought and actText(2, "pet_cash") == w.give and actText(3, "pet_vault") == w.remove,
				tag .. ": button words: given = REMOVE, bought / both = BOUGHT, not owned = GIVE", tostring(actText(1, "pet_cash")) .. "," .. tostring(actText(1, "pet_power")) .. "," .. tostring(actText(2, "pet_cash")))
			-- cells of one block never overlap
			local rs = {}
			for _, d in ipairs(frame:GetDescendants()) do if string.sub(d.Name, 1, 4) == "Pet_" and d:IsA("GuiObject") then table.insert(rs, rect(d)) end end
			local over = 0
			for i = 1, #rs do for k = i + 1, #rs do if hit(rs[i], rs[k]) then over += 1 end end end
			check(over == 0, tag .. ": no two pet cells overlap", over)
			check(frame:FindFirstChild("IdBox", true) ~= nil and frame:FindFirstChild("Find", true) ~= nil, tag .. ": the user-id box and FIND are there")
		end
		AG.onAccess({ on = false })
		task.wait(0.2)
		check(AG.button() == nil and not AG.isOpen(), tag .. ": access off removes the button and closes the panel")
		AG._setSendFn(nil)
		AG.testBar = nil
		Kit.testInsets = nil
		Hud.destroy()
	end
end)
if not ok then check(false, "the check ran to the end", err) end
pcall(function() AG._setSendFn(nil); AG.testBar = nil; Kit.testInsets = nil; Hud.destroy() end)
local left = {}
for _, g in ipairs(StarterGui:GetChildren()) do table.insert(left, g.Name) end
check(#left == 0, "StarterGui is empty again", table.concat(left, ","))
print(("ScreensAdminGift summary: %d PASS, %d FAIL"):format(passed, failed))
