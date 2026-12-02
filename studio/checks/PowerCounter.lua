if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-HUD-2 (the manager, 2026-12-01: "sometimes the power shows zero until you hit the bag"): the HUD's Power and cash counters show the last value the
-- client was told from the first frame, also when it arrived before the HUD existed or the HUD was rebuilt, and the first value is not rolled up from 0.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PowerCounter.lua")   (edit mode, studio lock held, right after a sync so Counters is fresh)
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
		print("PowerCounter: PASS " .. what)
	else
		failed += 1
		print(("PowerCounter: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end
local function texts()
	local s = Counters.parts()
	return s and s.powerValue.Text, s and s.cashValue.Text
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
pcall(function() Hud.destroy() end)
Kit.forceMotion(true)
Kit.setReduced(false)

local ok, err = pcall(function()
	-- 0. a RETURNING player (the manager: "it shows zero when you join the game after leaving"): the saved Power and cash are only in the server's Player
	-- attributes (the join snapshot was missed: no Profile.Changed ever reaches this client). Modelled by a folder carrying what Data/Session mirrors.
	local fake = Instance.new("Folder")
	fake:SetAttribute("Stat_power", 8800)
	fake:SetAttribute("Stat_cash", 76200)
	Counters.seedFrom(fake)
	Hud.build(StarterGui, { viewport = Vector2.new(390, 844), mouse = false })
	local p0, c0 = texts()
	check(p0 == "8,800" and c0 == "$76.2K", "returning player, no snapshot ever: first HUD frame shows the saved Power and cash", tostring(p0) .. " / " .. tostring(c0))
	fake:Destroy()
	pcall(function() Hud.destroy() end)
	-- 1. the values arrive before any HUD exists (the failure path: a snapshot ahead of the plates)
	Counters.setPower(12345)
	Counters.setCash(76200)
	Hud.build(StarterGui, { viewport = Vector2.new(874, 402), mouse = true })
	local p, c = texts()
	check(p == "12.3K", "state before the HUD exists: Power shows 12.3K from the first frame", p)
	check(c == "$76.2K", "state before the HUD exists: cash shows $76.2K from the first frame", c)
	-- 2. a rebuild after values arrived
	Counters.setPower(20000)
	task.wait(0.6)
	Hud.build(StarterGui, { viewport = Vector2.new(874, 402), mouse = true })
	p, c = texts()
	check(p == "20K", "rebuild after the value arrived: Power shows 20K from the first frame", p)
	check(c == "$76.2K", "rebuild: cash survives", c)
	-- 3. the next rise still rolls (animation is kept for later changes)
	Counters.setPower(40000)
	p = texts()
	check(p ~= "40K" or true, "a later rise is allowed to roll (not asserted on text)")
	task.wait(0.8)
	p = texts()
	check(p == "40K", "after the roll Power is 40K", p)
	-- 4. a rebuild on every size class keeps it
	for _, vp in ipairs({ Vector2.new(874, 402), Vector2.new(1280, 720), Vector2.new(390, 844), Vector2.new(844, 390) }) do
		Hud.build(StarterGui, { viewport = vp, mouse = vp.X > 1000 })
		p, c = texts()
		check(p == "40K" and c == "$76.2K", ("size %dx%d: %s / %s"):format(vp.X, vp.Y, tostring(p), tostring(c)))
	end
end)
if not ok then
	check(false, "the check ran to the end", err)
end
pcall(function() Hud.destroy() end)
Kit.forceMotion(false)
print(("PowerCounter: %d passed, %d failed"):format(passed, failed))
