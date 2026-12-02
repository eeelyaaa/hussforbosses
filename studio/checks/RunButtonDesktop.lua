if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FIX-RUN (the manager, 2026-12-01 evening: on PC the fight's RUN button shows over the chat; "more in the middle of the left side ... just a little
-- lower"). Edit mode, studio lock held, after a sync:   require(game.ServerStorage.DevSync:Clone()).run("checks/RunButtonDesktop.lua")
-- Builds the HUD with a fight showing at four desktop sizes (mouse: 1280x720, 1366x768, 1920x1080, 2560x1440) and measures the Run button against
-- Roblox's default chat window (top left under the top bar: 0.4 of the width, 0.25 of the height, plus a 44 px input bar), the fight plate, the
-- counters, the Huss button and its band, the hold bar's zone, the bottom-centre prompts and any left slot still showing. At 874x402, 640x300
-- (phones) and 1024x768 (tablet) and with the gamepad's non-mouse layout the button keeps its old place (right under the counter row).
-- Edit mode, stand-in payloads only; builds and removes its own HUD.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local HussButton = require(Ui.HussButton)
local FightOverlay = require(Ui.FightOverlay)
local Prompts = require(Ui.Prompts)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local N = Skin.Names

local VPS = {
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1366x768", vp = Vector2.new(1366, 768), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
	{ name = "desktop 2560x1440", vp = Vector2.new(2560, 1440), mouse = true },
	{ name = "phone 874x402 notch", vp = Vector2.new(874, 402), mouse = false, insets = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "gamepad 1920x1080 (no mouse)", vp = Vector2.new(1920, 1080), mouse = false },
}
local passed, failed = 0, 0
local lines = {}
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		local l = ("FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or "")
		print("RunButtonDesktop: " .. l)
		table.insert(lines, l)
	end
end
local function info(s)
	print("RunButtonDesktop: INFO " .. s)
	table.insert(lines, "INFO " .. s)
end
local function rect(root, o)
	local p = o.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + o.AbsoluteSize.X, y1 = p.Y + o.AbsoluteSize.Y }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r)
	return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1)
end
local function noop() end
local ZONE = Config.Punch.zone(25, 0, 1)

local function walkOnce(v)
	local tag = v.name
	Kit.testInsets = v.insets
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, noop)
	end
	Hud.tile("sell", "SELL", 6, noop)
	Hud.tile("drop", "DROP", 7, noop)
	Hud.slotVisible("speed", true)
	task.wait(2.4) -- the slots' stagger window
	local s = Kit.scale()
	local W, H = v.vp.X, v.vp.Y
	local counters = Counters.instance()
	local cr = rect(root, counters)
	-- before the fight: remember where the left block of slots is (its place with nothing hiding)
	Hud.huss.setMode("fight")
	Hud.fight.show({ creatureId = "z1_t1", band = "brutal", health = 150, maxHealth = 250, hearts = 3 })
	HussButton.setZone(ZONE)
	task.wait(0.4)
	local parts = Hud.fight.parts()
	local run = parts and parts.run and parts.run.root
	check(run ~= nil and run.Visible, tag .. ": Run shows in a fight")
	if not (run and run.Visible) then
		Hud.destroy()
		return
	end
	local rr = rect(root, run)
	local inset = GuiService.TopbarInset.Max.Y
	-- Roblox's default chat window, screen px: top left under the top bar, 0.4 x 0.25 of the screen, and its input bar below the window
	local chat = { x0 = 0, y0 = inset, x1 = 0.4 * W, y1 = inset + 0.25 * H + 44 }
	info(("%s: scale %.2f, Run %s (centre y %.0f, screen centre %.0f), chat %s, counters bottom %.0f"):format(tag, s, fmt(rr), (rr.y0 + rr.y1) / 2, H / 2, fmt(chat), cr.y1))
	local ins = v.insets or { left = 0, right = 0, top = 0, bottom = 0 }
	check(rr.x0 >= ins.left - 0.5 and rr.x1 <= W - ins.right + 0.5 and rr.y0 >= 0 and rr.y1 <= H - ins.bottom + 0.5, tag .. ": Run is on screen", fmt(rr))
	check(rr.x1 - rr.x0 >= 44 - 0.5 and rr.y1 - rr.y0 >= 44 - 0.5, tag .. ": Run is a 44 px touch target", ("%.0fx%.0f"):format(rr.x1 - rr.x0, rr.y1 - rr.y0))
	if v.mouse then
		check(not overlap(rr, chat), tag .. ": Run is clear of the chat window (open)", fmt(rr) .. " vs " .. fmt(chat))
		check(rr.y0 >= chat.y1 + 4, tag .. ": Run sits below the chat's bottom (and its input bar)", ("%.0f vs %.0f"):format(rr.y0, chat.y1))
		local cy = (rr.y0 + rr.y1) / 2
		check(cy >= H * 0.4 and cy <= H * 0.62, tag .. ": Run is in the middle of the left side", ("centre %.0f of %d"):format(cy, H))
		check(rr.x0 <= 24 * s and rr.x0 >= 0, tag .. ": Run keeps the left edge", ("%.0f"):format(rr.x0))
		check(rr.y0 > cr.y1, tag .. ": Run is lower than the counter row", ("%.0f vs %.0f"):format(rr.y0, cr.y1))
	else
		-- touch and gamepad: the kit's place, directly under the counter row (Counters.height + 4 + 8 design px below its top)
		check(rr.y0 >= cr.y1 - 1 and rr.y0 <= cr.y1 + 16 * s, tag .. ": Run keeps its place right under the counters", ("%.0f vs counters bottom %.0f"):format(rr.y0, cr.y1))
		check(rr.x0 <= 24 * s + ins.left, tag .. ": Run keeps the top-left corner", ("%.0f"):format(rr.x0))
	end
	-- nothing else of the fight overlay or the HUD under it
	local others = { counters = cr }
	if parts.plate and parts.plate.Visible then
		others.fightPlate = rect(root, parts.plate)
		if parts.clock then
			-- the clock plate is a child of the plate (hidden without endsAt)
		end
	end
	local hp = Hud.huss.parts()
	if hp and hp.hit then
		local hr = rect(root, hp.hit)
		local b = Skin.Tokens.ui.bandThickPx * s
		others.hussBand = { x0 = hr.x0 - b, y0 = hr.y0 - b, x1 = hr.x1 + b, y1 = hr.y1 + b }
	end
	local pr = Prompts.instance()
	if pr and pr.AbsoluteSize.X > 0 then
		others.prompts = rect(root, pr)
	end
	local ev = Hud.eventSlot()
	if ev and ev.Visible then
		others.eventSlot = rect(root, ev)
	end
	local ko = Kit.keepOut(Vector2.new(W / s, H / s))
	if not v.mouse then
		others.jump = { x0 = ko.jump.x0 * s, y0 = ko.jump.y0 * s, x1 = ko.jump.x1 * s, y1 = ko.jump.y1 * s }
	end
	for name, r in pairs(others) do
		check(not overlap(rr, r), tag .. ": Run overlaps nothing: " .. name, fmt(rr) .. " vs " .. fmt(r))
	end
	-- the left slot stack: hidden in a fight (nothing of it shows), and the HUD's own left block (where it returns) is not under Run's place
	local shown = 0
	local colUnion = nil
	for _, colName in ipairs({ "Tiles", "TilesS", "TilesC" }) do
		local f = root:FindFirstChild(colName)
		if f then
			for _, h in ipairs(f:GetChildren()) do
				if h:IsA("GuiObject") and h.Visible and h.AbsoluteSize.X > 0 then
					shown += 1
					local r = rect(root, h)
					check(not overlap(rr, r), tag .. ": Run overlaps no slot that still shows (" .. h.Name .. ")", fmt(rr) .. " vs " .. fmt(r))
				end
			end
		end
	end
	info(("%s: %d left slots showing during the fight"):format(tag, shown))
	-- the fight ending hides Run; a second fight shows it in the same place
	local y0 = rr.y0
	Hud.fight.hide()
	check(not run.Visible, tag .. ": Run hides with the fight")
	Hud.fight.show({ creatureId = "z1_t1", band = "brutal", health = 150, maxHealth = 250, hearts = 3 })
	task.wait(0.2)
	check(run.Visible and math.abs(rect(root, run).y0 - y0) < 1, tag .. ": a second fight puts Run in the same place", ("%.0f vs %.0f"):format(rect(root, run).y0, y0))
	Hud.destroy()
	Kit.testInsets = nil
end

local ok, err = pcall(function()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then
			g:Destroy()
		end
	end
	for _, v in ipairs(VPS) do
		walkOnce(v)
	end
end)
Kit.testInsets = nil
pcall(function()
	Hud.destroy()
end)
if not ok then
	check(false, "script error", tostring(err))
end
table.insert(lines, ("%d passed, %d failed"):format(passed, failed))
local old = game:GetService("ServerStorage"):FindFirstChild("RunButtonDesktopResult")
if old then old:Destroy() end
local sv = Instance.new("StringValue")
sv.Name = "RunButtonDesktopResult"
sv.Value = table.concat(lines, " | ")
sv.Parent = game:GetService("ServerStorage")
print(("RunButtonDesktop: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "PASS RunButtonDesktop" or "FAIL RunButtonDesktop")
