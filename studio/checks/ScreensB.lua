if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M2-17 plain screens B check (gui-designer). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensB.lua")
-- Builds the HUD and the wave B screen left after M3-F8 (the sell / swap confirm; the M1 prompts beside it)
-- into StarterGui at five viewports, drives each with the contract's payloads through the modules' own handlers (the local fake: no remote, no hook),
-- reads layout back in screen px. On-screen mode: set workspace attribute ScreensBShow to
--   sell | swapBought
-- (and ScreensBVp to phone | small | tablet | desktop | desktop2); the run builds that one screen, LEAVES it in StarterGui for a look, and clears both attributes
-- (nothing is left armed). Run once more with neither set to remove it.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Confirm = require(Ui.Confirm)
local Prompts = require(Ui.Prompts)
local Toasts = require(Ui.Toasts)
local Counters = require(Ui.Counters)
local Skin = require(game:GetService("ReplicatedStorage").Shared.Skin)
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
		print(("ScreensB: FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or ""))
	end
end
local function rect(root, obj)
	local p = obj.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + obj.AbsoluteSize.X, y1 = p.Y + obj.AbsoluteSize.Y }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r)
	return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1)
end
local function shown(o, stop)
	local p = o
	while p and p ~= stop do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		p = p.Parent
	end
	return true
end
local function inScroll(o, stop)
	local p = o.Parent
	while p and p ~= stop do
		if p:IsA("ScrollingFrame") then
			return true
		end
		p = p.Parent
	end
	return false
end

-- M3-33: no flat surface (manager 2026-11-26). Stricter than Kit.studAudit: wells, chips, tags and glyph plates count too. Every Frame / TextButton with an ink
-- UIStroke, 20 px or more both ways, must hold a "Studs" child; only the kit's lips, hit areas and dims are exempt. Returns checked, flat (names).
local function strictStuds(container)
	local checked, flat = 0, {}
	for _, d in ipairs(container:GetDescendants()) do
		if (d:IsA("Frame") or d:IsA("TextButton")) and d:FindFirstChildWhichIsA("UIStroke") and d.AbsoluteSize.X >= 20 and d.AbsoluteSize.Y >= 20
			and d.Name ~= "Lip" and d.Name ~= "Hit" and d.Name ~= "Dim" and d.Name ~= "Inset" and d:GetAttribute("TextWell") ~= true then -- M5 P4: text wells are clean on purpose
			checked += 1
			if not d:FindFirstChild("Studs") then
				table.insert(flat, d:GetFullName())
			end
		end
	end
	return checked, flat
end
local studTotal, studOk = 0, 0
local function studCheck(tag, container)
	local n, flat = strictStuds(container)
	studTotal += n
	studOk += n - #flat
	check(n > 0 and #flat == 0, tag .. ": every surface carries the stud tile (" .. (n - #flat) .. " of " .. n .. ")", flat[1])
	local k = Kit.studAudit(container)
	check(#k.flat == 0, tag .. ": Kit.studAudit finds no flat surface", k.flat[1])
end

local smallest = math.huge
-- every shown label under `container`: text >= 13 px on screen, fits its box, inside the screen; every shown button >= 43.5 px (touch)
local function audit(tag, root, container, touch)
	studCheck(tag, container)
	local rr = rect(root, root)
	for _, o in ipairs(container:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text ~= "" and shown(o, root) then
			local px = o.TextSize * Kit.scale()
			smallest = math.min(smallest, px)
			check(px >= 13, tag .. ": text size " .. o.Name, ("%.1f px"):format(px))
			if not inScroll(o, root) then
				if o.TextWrapped then
					check(o.TextBounds.Y <= o.AbsoluteSize.Y + 1.5, tag .. ": wrapped label fits " .. o.Name .. " '" .. string.sub(o.Text, 1, 28):gsub("\n", "|") .. "'", ("%.0f > %.0f"):format(o.TextBounds.Y, o.AbsoluteSize.Y))
				else
					check(o.TextBounds.X <= o.AbsoluteSize.X + 1.5 and o.TextBounds.Y <= o.AbsoluteSize.Y + 1.5, tag .. ": label fits " .. o.Name .. " '" .. string.sub(o.Text, 1, 28):gsub("\n", "|") .. "'", ("%.0f x %.0f in %.0f x %.0f"):format(o.TextBounds.X, o.TextBounds.Y, o.AbsoluteSize.X, o.AbsoluteSize.Y))
				end
				local lr = rect(root, o)
				check(lr.x0 >= rr.x0 - 1 and lr.x1 <= rr.x1 + 1 and lr.y0 >= rr.y0 - 1 and lr.y1 <= rr.y1 + 1, tag .. ": label on screen " .. o.Name, fmt(lr))
			end
		elseif o:IsA("TextButton") and o.Name == "Face" and shown(o, root) then
			local r = rect(root, o)
			check(r.y1 - r.y0 >= 43.5 or not touch, tag .. ": touch target " .. o.Parent.Name, ("%.1f px tall"):format(r.y1 - r.y0))
			check(r.x1 - r.x0 >= 43.5 or not touch, tag .. ": touch target wide " .. o.Parent.Name, ("%.1f px wide"):format(r.x1 - r.x0))
			check(r.x0 >= rr.x0 - 1 and r.x1 <= rr.x1 + 1 and r.y0 >= rr.y0 - 1 and r.y1 <= rr.y1 + 1, tag .. ": button on screen " .. o.Parent.Name, fmt(r))
		end
	end
end

local function textOf(frame, name)
	local o = frame and frame:FindFirstChild(name, true)
	return o and o.Text or ""
end
local function disabled(frame, name)
	local b = frame and frame:FindFirstChild(name, true)
	local face = b and b:FindFirstChild("Face")
	return face ~= nil and face.BackgroundColor3 == C.disabledGrey
end
local function faceColor(frame, name)
	local b = frame and frame:FindFirstChild(name, true)
	local face = b and b:FindFirstChild("Face")
	return face and face.BackgroundColor3
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	-- the tile row M2-13's modules fill (REBIRTH, SETTINGS, BAG), so the alert slot is tested against the real thing
	Hud.tile("rebirth", N.ui.tiles.rebirth, 2, function() end)
	Hud.tile("settings", N.ui.tiles.settings, 3, function() end)
	Hud.tile("bag", N.ui.tiles.bag, 4, function() end)
	Toasts.build(root)
	Confirm.close()
	task.wait()
	return root
end

-- the HUD pieces a dialog or a prompt must stay clear of (screen rects)
local function hudRects(root)
	local out = {}
	local function add(name, o)
		if o and o.Visible then
			out[name] = rect(root, o)
		end
	end
	add("counters", Counters.instance())
	add("tiles", root:FindFirstChild("Tiles"))
	add("tilesR", root:FindFirstChild("TilesR")) -- M6 UI-1: the right column and the Sell column beside it
	add("tilesS", root:FindFirstChild("TilesS"))
	add("huss", Hud.huss.instance())
	return out
end
local function clearOf(tag, root, obj, names)
	local r = rect(root, obj)
	for name, hr in pairs(hudRects(root)) do
		if not names or table.find(names, name) then
			check(not overlap(r, hr), tag .. ": clear of " .. name, fmt(r) .. " vs " .. fmt(hr))
		end
	end
end

local function drive(show, root)
	if show == "sell" then
		Confirm.sell({ creatureId = "z1_t1", level = 3, amount = 30, bought = false })
	elseif show == "swapBought" then
		Confirm.swap({ creatureId = "z1_t1", level = 3, amount = 30, bought = "spin", spotIndex = 1 })
	end
end

local show = workspace:GetAttribute("ScreensBShow")
local vpKey = workspace:GetAttribute("ScreensBVp")
workspace:SetAttribute("ScreensBShow", nil) -- consumed: never left armed
workspace:SetAttribute("ScreensBVp", nil)
if type(show) == "string" and show ~= "" then
	local v = VPS[1]
	for _, c in ipairs(VPS) do if c.key == (vpKey or "phone") then v = c end end
	local root = setup(v)
	drive(show, root)
	print(("ScreensB: left %s on screen at %s (run again with neither attribute set to remove it)"):format(show, v.name))
else
	local ok, err = pcall(function()
		for _, v in ipairs(VPS) do
			local tag = v.name
			local touch = not v.mouse
			local root = setup(v)

			local rr = rect(root, root)
			local ph = Prompts.instance()
			-- the other prompts still work
			Prompts.show("place", "touch"); Prompts.show("grab", "keyboard")
			check(ph:FindFirstChild("Prompt_place").Visible and ph:FindFirstChild("Prompt_grab").Visible, tag .. ": M1 prompts unchanged")
			Prompts.show("start", "gamepad")
			audit(tag .. " prompts", root, ph, touch)
			do -- the glyph plate is a studded surface too; three prompts exist
				local n = 0
				for _ in pairs(Prompts.parts().kinds) do n += 1 end
				check(n == 3 and ph:FindFirstChild("Prompt_place") and ph:FindFirstChild("Prompt_grab") and ph:FindFirstChild("Prompt_start"), tag .. ": three prompts (place, grab, start)", n)
			end
			Prompts.hide("start")
			Prompts.hide("place"); Prompts.hide("grab")

			-- 6. the confirm dialog
			local function confirmCase(tag2, fn, want)
				fn()
				task.wait()
				local f = Hud.layer():FindFirstChild("Modal_Confirm")
				check(f ~= nil, tag2 .. ": opens")
				if not f then
					return
				end
				check(textOf(f, "Title") == want.title, tag2 .. ": title", textOf(f, "Title"))
				local body = f:FindFirstChild("ConfirmText", true)
				local t = body and body:FindFirstChild("Text", true)
				check(t and t.Text == want.text, tag2 .. ": text", t and t.Text:gsub("\n", "|"))
				local go = f:FindFirstChild("Confirm", true)
				check(go and go.Face.Label.Text == want.button, tag2 .. ": button text", go and go.Face.Label.Text)
				check(faceColor(f, "Confirm") == want.color, tag2 .. ": button colour")
				check((f:FindFirstChild("BoughtTag", true) ~= nil) == want.bought, tag2 .. ": BOUGHT tag " .. tostring(want.bought))
				check(f:FindFirstChild("Cancel", true).Face.Label.Text == "CANCEL", tag2 .. ": CANCEL")
				audit(tag2, root, f, touch)
				if t then
					check(t.TextBounds.Y <= t.Parent.AbsoluteSize.Y + 1, tag2 .. ": text needs no scrolling", ("%.0f > %.0f"):format(t.TextBounds.Y, t.Parent.AbsoluteSize.Y))
				end
				local panel = f:FindFirstChild("Panel")
				local pr = rect(root, panel)
				check(pr.x0 >= -0.5 and pr.y0 >= -0.5 and pr.x1 <= rr.x1 + 0.5 and pr.y1 <= rr.y1 + 0.5, tag2 .. ": panel inside the screen", fmt(pr))
				Confirm.close()
				check(not Confirm.isOpen(), tag2 .. ": closes")
			end
			confirmCase(tag .. " sell", function()
				Confirm.sell({ creatureId = "z1_t1", level = 3, amount = 30, bought = false })
			end, { title = "SELL THIS BOSS?", text = "Chomp Frog, level 3, is sold for $30.\n\nYou can't get it back.", button = "HOLD TO SELL $30", color = C.cashGreen, bought = false })
			confirmCase(tag .. " sell bought", function()
				Confirm.sell({ creatureId = "z1_t4", level = 1, amount = 240, bought = "pack" })
			end, { title = "SELL THIS BOSS?", text = "Headbutt Ram, level 1, is sold for $240.\n\nYou can't get it back.\n\nThis boss was bought with Robux.\nSelling it is for good.", button = "HOLD TO SELL $240", color = C.cashGreen, bought = true })
			confirmCase(tag .. " swap bought", function()
				Confirm.swap({ creatureId = "z1_t1", level = 3, amount = 30, bought = "spin", spotIndex = 1 })
			end, { title = "SWAP BOSSES?", text = "Chomp Frog, level 3, is sold for $30 and the boss you carry takes its spot.\n\nThis boss was bought with Robux.\nSelling it is for good.", button = "SWAP", color = C.alarmOrange, bought = true })
			confirmCase(tag .. " swap long", function()
				Confirm.swap({ creatureId = "z4_t5", level = 20, amount = 1.5e9, bought = "pack", spotIndex = 9 })
			end, { title = "SWAP BOSSES?", text = "Glacier Mammoth, level 20, is sold for $1.5B and the boss you carry takes its spot.\n\nThis boss was bought with Robux.\nSelling it is for good.", button = "SWAP", color = C.alarmOrange, bought = true })
			check(Confirm.estimate(1.5) == 30, tag .. ": estimate = income x 20 (the kit's $30 for $1.50/s)")
		end

		print(("ScreensB: smallest text on screen %.1f px; stud tile on %d of %d surfaces"):format(smallest, studOk, studTotal))
	end)
	if not ok then
		failed += 1
		print("ScreensB: ERROR " .. tostring(err))
	end
	for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
	Confirm.close()
	print(("ScreensB: %d passed, %d failed"):format(passed, failed))
end
