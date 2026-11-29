--!nonstrict
-- Controllers/Sway (M5-WF, builder-wf, 2026-11-29; requirements/m5-world-fill.md 2.8): banners, flags and the gantry's pennants sway a little.
-- Every part tagged HFB_Sway carries two attributes set by the build scripts: Hinge (Vector3, world position of the middle of the cloth's top
-- edge) and Axis (Vector3, unit, along that edge). The part turns about the hinge: angle = 5 degrees x sin(2 pi t / 2.4 + phase), phase =
-- (Hinge.X + Hinge.Z) mod 2.4, updated 15 times a second, only for parts within 120 studs of the camera. No physics, no constraint, no tween.
-- Off under Reduced motion (Feel.options().reducedMotion) and at FxQuality 0 (BossFx.level() == 0): the cloths then hang still at their built place.
-- Tag-driven and streaming-safe: parts arrive and leave with the tag signals; one Heartbeat connection in all.
--   Sway.start(ctx) (AUTO_START)   Sway.count() -> number of tracked parts   Sway.active() -> boolean (swaying now)
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Sway = { AUTO_START = true }

local TAG = "HFB_Sway"
local PERIOD = 2.4 -- seconds a swing takes
local MAX_DEG = 5
local HZ = 15
local RADIUS = 120

local tracked = {} -- part -> { base = CFrame, hinge = Vector3, axis = Vector3, phase = number, moved = boolean }
local acc = 0
local swaying = true
local feelMod, fxMod = nil, nil

local function add(p)
	if not p:IsA("BasePart") then
		return
	end
	local h, a = p:GetAttribute("Hinge"), p:GetAttribute("Axis")
	if typeof(h) ~= "Vector3" or typeof(a) ~= "Vector3" or a.Magnitude < 0.01 then
		return
	end
	tracked[p] = { base = p.CFrame, hinge = h, axis = a.Unit, phase = (h.X + h.Z) % PERIOD, moved = false }
end

local function remove(p)
	tracked[p] = nil
end

local function sibling(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function enabled(): boolean
	if feelMod == nil then
		feelMod = sibling("Feel") or false
	end
	if fxMod == nil then
		fxMod = sibling("BossFx") or false
	end
	if feelMod and type(feelMod.options) == "function" then
		local ok, o = pcall(feelMod.options)
		if ok and type(o) == "table" and o.reducedMotion then
			return false
		end
	end
	if fxMod and type(fxMod.level) == "function" then
		local ok, lv = pcall(fxMod.level)
		if ok and lv == 0 then
			return false
		end
	end
	return true
end

local function restore()
	for p, r in pairs(tracked) do
		if r.moved and p.Parent then
			p.CFrame = r.base
			r.moved = false
		end
	end
end

local function step(dt)
	acc += dt
	if acc < 1 / HZ then
		return
	end
	acc = 0
	local on = enabled()
	if not on then
		if swaying then
			restore()
			swaying = false
		end
		return
	end
	swaying = true
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for p, r in pairs(tracked) do
		if p.Parent == nil then
			tracked[p] = nil
		elseif (r.hinge - camPos).Magnitude <= RADIUS then
			local ang = math.rad(MAX_DEG) * math.sin(2 * math.pi * t / PERIOD + r.phase)
			p.CFrame = CFrame.new(r.hinge) * CFrame.fromAxisAngle(r.axis, ang) * CFrame.new(-r.hinge) * r.base
			r.moved = true
		elseif r.moved then
			p.CFrame = r.base
			r.moved = false
		end
	end
end

function Sway.count(): number
	local n = 0
	for _ in pairs(tracked) do
		n += 1
	end
	return n
end

function Sway.active(): boolean
	return swaying
end

local started = false
function Sway.start(_ctx)
	if started then
		return
	end
	started = true
	for _, p in ipairs(CollectionService:GetTagged(TAG)) do
		add(p)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	RunService.Heartbeat:Connect(step)
end

return Sway
