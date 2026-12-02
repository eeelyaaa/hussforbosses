if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Rush chip in a fight (gui-rushchip, 2026-12-02). BUG: the event timer chip (Rare Rush / Titan) sat on the fight clock plate and hid its number.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/RushChipFight.lua")     (edit mode, studio lock held, after a sync)
-- At 874x402, 640x300, 1024x768, 1280x720 (mouse), 1920x1080 (mouse), for a Rare Rush and a Titan:
--   R1 out of a fight the chip is where it was (top slot, y 0, under nothing)
--   R2 in a fight with the clock up (calm, warn, urgent, the TIME! stamp): the chip's rect does not overlap the clock plate, the fight plate, the hearts, the
--      Huss bar, the Huss button and ring, the LET GO tag, the RUN button, the counters, the left tile stack
--   R3 it is on the clock's row (right of it) where there is room, else on the row under it; always inside the screen
--   R4 the fight ends: the chip goes back to the slot's top
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local HussBar = require(Ui.HussBar)
local HussButton = require(Ui.HussButton)
local FightOverlay = require(Ui.FightOverlay)
local EventBanner = require(Ui.EventBanner)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local N = Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}
local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 print(("RushChipFight: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or "")) end
end
local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b) return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5 end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

local function clean()
	pcall(function() Hud.destroy() end)
	for _, g in ipairs(StarterGui:GetChildren()) do if g.Name == "HussHud" then g:Destroy() end end
end

local T0 = 5000000
local T = T0
local okEC, EventChipM = pcall(require, Ui.EventChip)
local calWas = okEC and EventChipM._calendarOn
local ok, err = pcall(function()
	if okEC then EventChipM._calendarOn = false end -- the small timer banner is the CALENDAR-off path (EventChip owns the slot otherwise)
	for _, v in ipairs(VPS) do
		for _, kind in ipairs({ "rush", "titan" }) do
			local tag = v.name .. " " .. kind
			clean()
			Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
			local root = Hud.root()
			for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do Hud.tile(n, N.ui.tiles[n], i, function() end) end
			Hud.huss.setMode("fight")
			HussButton.setZone(Config.Punch.zone(25, 0, 1))
			HussBar.setClock(function() return T end)
			FightOverlay._reduced = false
			FightOverlay._now = function() return T end
			T = T0
			EventBanner.build({ manual = true })
			EventBanner._reduced = true
			EventBanner._now = function() return T end
			local st = kind == "rush" and { rush = { zone = 2, endsAt = T + 60 } } or { titan = { zone = 3, creatureId = "z3_t5", roamerId = "z3_titan", endsAt = T + 60 } }
			EventBanner.onState(st)
			EventBanner.tick(0)
			task.wait(0.2)
			local function chipR()
				local snap = EventBanner.snapshot()
				return snap.banner and snap.banner.visible and snap.banner.face and rect(root, snap.banner.face) or nil
			end
			-- R1 out of a fight
			local out = chipR()
			check(out ~= nil, tag .. ": R1 the chip shows out of a fight")
			local outY = out and out.y0
			-- fight with a clock
			Hud.fight.show({ creatureId = "z1_t1", band = "fair", health = 250, maxHealth = 250, hearts = 3, endsAt = T0 + 30, timeLimitS = 30, clockHint = true })
			task.wait(0.2)
			local parts = FightOverlay.parts()
			local hb, bar = HussButton.parts(), HussBar.parts()
			local info = { fightId = 1, seq = 1, windupAt = T, strikeAt = T + 2, mode = "counter" }
			FightOverlay.onWindup(info)
			HussButton.update()
			for _, phase in ipairs({ { "calm", 0 }, { "warn", 21 }, { "urgent", 26 }, { "time", 31 } }) do
				T = T0 + phase[2]
				FightOverlay.clockUpdate()
				EventBanner.tick(0)
				task.wait(0.15)
				local ptag = tag .. " [" .. phase[1] .. "]"
				local c = chipR()
				if not c then
					check(false, ptag .. ": R2 the chip shows in a fight")
				else
					local keep = {
						{ "the fight plate", parts.plate }, { "the Huss bar", bar and bar.root }, { "the Huss button", hb.face }, { "its ring", hb.ring },
						{ "the LET GO tag", hb.letGo }, { "RUN", parts.run and parts.run.root },
					}
					if phase[1] ~= "time" then table.insert(keep, 1, { "the fight clock", parts.clock.plate }) else table.insert(keep, 1, { "the TIME! stamp", parts.timeUp.plate }) end
					for _, k in ipairs(keep) do
						local o = k[2]
						if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then
							check(not overlap(c, rect(root, o)), ptag .. ": R2 the chip is clear of " .. k[1], fmt(c) .. " vs " .. fmt(rect(root, o)))
						end
					end
					-- hearts and the counters, the left tile stack
					local hearts = parts.plate:FindFirstChild("Hearts", true)
					if hearts and hearts.Visible then check(not overlap(c, rect(root, hearts)), ptag .. ": R2 clear of the hearts") end
					for _, nm in ipairs({ "Tiles", "Counters" }) do
						local o = root:FindFirstChild(nm, true)
						if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then check(not overlap(c, rect(root, o)), ptag .. ": R2 clear of " .. nm, fmt(c) .. " vs " .. fmt(rect(root, o))) end
					end
					local rootW, rootH = root.AbsoluteSize.X / Kit.scale(), root.AbsoluteSize.Y / Kit.scale()
					check(c.x0 >= 0 and c.x1 <= rootW and c.y0 >= 0 and c.y1 <= rootH, ptag .. ": R3 inside the screen", fmt(c))
					if phase[1] == "calm" then
						local ck = rect(root, parts.clock.plate)
						local sameRow = math.abs(c.y0 - ck.y0) < 1 and c.x0 >= ck.x1
						print(("RushChipFight: INFO %s chip %s clock %s %s"):format(ptag, fmt(c), fmt(ck), sameRow and "same row, right of the clock" or "row under the clock"))
					end
				end
			end
			-- R4 the fight ends
			T = T0
			Hud.fight.hide()
			HussButton.windupEnd()
			Hud.huss.setMode("bag")
			EventBanner.tick(0)
			task.wait(0.3)
			local back = chipR()
			check(back ~= nil and outY ~= nil and math.abs(back.y0 - outY) < 1, tag .. ": R4 after the fight the chip is back where it was", back and (fmt(back) .. " was y " .. tostring(outY)))
			EventBanner.destroy()
			EventBanner._now = nil
			EventBanner._reduced = nil
		end
	end
end)
if not ok then failed += 1 print("RushChipFight: ERROR " .. tostring(err)) end
if okEC then EventChipM._calendarOn = calWas end
FightOverlay._now, FightOverlay._reduced, FightOverlay._motion = nil, nil, nil
pcall(function() HussBar.setClock(nil) end)
pcall(function() EventBanner.destroy() end)
EventBanner._now = nil
clean()
print(("RushChipFight: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "RushChipFight: PASS" or "RushChipFight: FAIL")
