--!nonstrict
-- Ui/Stampede (M75-UI, gui-designer A, 2026-12-02; contract requirements/m7.5-contract.md section 3.2; words requirements/m7.5-economy.md 7.4).
-- The Stampede's two on-screen words, as a small plate in the top third of the screen, for the LOCAL player's own carry only:
--   * the start line, Names.ui.stampede.start ("STAMPEDE! Run it home!"), when the Player attribute `Stampede` turns true. Once per session (TEAM CALL
--     M75-UI-2): the three raptors and the speed lines teach it, the line is the first-time help and never nags on the tenth carry.
--   * "PACK LOST", Names.ui.stampede.packLost, when the Player attribute `StampedeLostAt` changes to a number (the server's time of the hit that
--     scattered the pack). Every time; it is the news that the speed is gone. (The animator's world label over the boss reads the same key.)
-- Written by Systems/Carry only (no remote); the client never starts or ends a Stampede, it draws. With ZONE7 off nothing is written and nothing is built.
-- Layout: centred, 26% down the HUD root (design px, scaled by the root), clear of the top strip, the counters, the tiles, the Huss button and the meter.
-- Information only: nothing in it takes a tap. Text is in a clean well (Kit.textWell), ink on the plate, one line, measured, never truncated.
-- API for checks: say(kind), snapshot(), reset(), onAttributes(), build/destroy via say; _reduced.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Config = require(Shared:WaitForChild("Config"))
local C, U, TY, N = Skin.Tokens.colors, Skin.Tokens.ui, Skin.Tokens.type, Skin.Names

local Stampede = { AUTO_START = true }
Stampede._reduced = nil

-- design px (874 x 402 frame): layout, not tuning
local L = { Y = 0.26, PAD_X = 14, PAD_Y = 6, HOLD_START_S = 2.2, HOLD_LOST_S = 1.6, OUT_T = 0.15, OUT_PX = 18, POP = 1.12 }

local cur = nil -- { plate, kind, gen }
local gen = 0
local seenStart = false
local stats = { start = 0, lost = 0, ignored = 0 }

local function reduced(): boolean
	if Stampede._reduced ~= nil then
		return Stampede._reduced == true
	end
	return Kit.reduced()
end

local function words()
	return N.ui.stampede
end

local function flagOn(): boolean
	return Config.Zones.zone7On()
end

local function destroyCur()
	if cur and cur.plate then
		cur.plate:Destroy()
	end
	cur = nil
end

function Stampede.destroy()
	gen += 1
	destroyCur()
end

-- kind = "start" | "lost". Returns true when a plate was shown. The plate replaces any plate still up.
function Stampede.say(kind: string): boolean
	local w = words()
	local text = if kind == "start" then w and w.start elseif kind == "lost" then w and w.packLost else nil
	local root = Hud.root()
	if type(text) ~= "string" or text == "" or not root or root.AbsoluteSize.X <= 0 then
		stats.ignored += 1
		return false
	end
	destroyCur()
	gen += 1
	local mine = gen
	local m = Kit.measure(text, TY.name, 1000)
	local tw, th = math.ceil(m.X), math.ceil(m.Y)
	local plate = Kit.Plate(root, {
		name = "StampedePlate",
		fill = if kind == "lost" then C.alarmOrange else C.cashGreen,
		size = UDim2.fromOffset(tw + 2 * L.PAD_X, th + 2 * L.PAD_Y),
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, L.Y, 0),
		outline = U.wellOutlinePx,
		textWell = true,
	})
	plate.ZIndex = 44
	plate:SetAttribute("Kind", kind)
	local lab = Kit.Text(plate, { name = "Text", text = text, size = TY.name, color = C.ink, plain = true, align = Enum.TextXAlignment.Center, sizeU = UDim2.fromScale(1, 1) })
	lab.ZIndex = 45
	for _, d in ipairs(plate:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.Active = false
		end
	end
	plate.Active = false
	cur = { plate = plate, kind = kind, gen = mine }
	if kind == "start" then
		stats.start += 1
	else
		stats.lost += 1
	end
	if not reduced() then
		Kit.popScale(plate, L.POP, 0.08, 0.12)
	end
	local hold = if kind == "start" then L.HOLD_START_S else L.HOLD_LOST_S
	task.delay(hold, function()
		if gen ~= mine or not plate.Parent then
			return
		end
		if reduced() then
			plate:Destroy()
		else
			local p = plate.Position
			Kit.tween(plate, { Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset - L.OUT_PX) }, L.OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(L.OUT_T + 0.02, function()
				if gen == mine then
					destroyCur()
				end
			end)
		end
	end)
	return true
end

function Stampede.snapshot()
	return { kind = if cur then cur.kind else nil, plate = if cur then cur.plate else nil, start = stats.start, lost = stats.lost, ignored = stats.ignored, seenStart = seenStart }
end

function Stampede.reset()
	Stampede.destroy()
	seenStart = false
	stats = { start = 0, lost = 0, ignored = 0 }
end

local lastLostAt = nil
-- reads the LOCAL player's attributes once (a check sets them, then calls this; the live game calls it from the attribute signals)
function Stampede.onAttributes()
	local lp = Players.LocalPlayer
	if not lp or not flagOn() then
		return
	end
	local lostAt = lp:GetAttribute("StampedeLostAt")
	if typeof(lostAt) == "number" and lostAt ~= lastLostAt then
		lastLostAt = lostAt
		Stampede.say("lost")
		return
	end
	if lp:GetAttribute("Stampede") == true and not seenStart then
		seenStart = true
		Stampede.say("start")
	end
end

function Stampede.start(_ctx)
	if not RunService:IsRunning() then
		return
	end
	local lp = Players.LocalPlayer
	if not lp then
		return
	end
	lastLostAt = lp:GetAttribute("StampedeLostAt") -- a value from before this client was ready is not news
	lp:GetAttributeChangedSignal("Stampede"):Connect(Stampede.onAttributes)
	lp:GetAttributeChangedSignal("StampedeLostAt"):Connect(Stampede.onAttributes)
end

return Stampede
