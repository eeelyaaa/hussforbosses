--!nonstrict
-- Controllers/ZoneLighting: eases Lighting to the row of the zone the local player stands in (M3-21; requirements/m3-lighting.md,
-- verification/m3-20-lighting.md key contract). CLIENT ONLY, no remote, no ClockTime change.
--   Reads ONLY Skin.Lighting: enabled, tweenS, zones[1..6].{atmosphereColor, atmosphereDensity, tint, outdoorAmbient}, phone.*.
--   Zone = the lane position (Config.Zones.LANE + ROAM.FALLBACK_AREA gates, as Feel); 0 = hub = the BASE values, captured from
--   Lighting when the controller starts (what studio/SetupLighting.lua set), so "back in the hub" restores exactly that.
--   Writes four properties only: Atmosphere.Color/Density, ColorCorrection.TintColor, Lighting.OutdoorAmbient.
--   One ease at a time (a new zone mid-ease starts from where the last one is); the Heartbeat step is connected ONLY while easing,
--   so a player standing still costs nothing and writes nothing. Reduced motion (Feel.options or the Roblox setting) = snap.
--   Feel's brief desaturate is its OWN ColorCorrectionEffect ("HFB_FeelDesat"); this controller never touches it (it uses the
--   instance named "ColorCorrection", else the first ColorCorrectionEffect whose name does not start with HFB_). No fighting.
--   Phone fallback: on a touch-only device, DepthOfField off, Bloom intensity and SunRays per Skin.Lighting.phone, once at start.
--   Test hooks (client): ZoneLightForce (0..6 = pretend the player is in that zone; clear = real position), ZoneLightPhone (boolean).
--   Seam: ZoneLighting.setup{ lighting, effects, skin, manual, getPosition, touch } / .step(dt) / .setZone(z) / .state() / .destroy().
-- AUTO_START: started by Main's seam in name order.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skin = require(Shared:WaitForChild("Skin"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))

local ZoneLighting = { AUTO_START = true }

-- M4-05: ZoneLighting.onZone(fn(zone)) -> disconnect. The one zone detection (this poll, or the ZoneLightForce hook) tells Audio which
-- ambience bed to play; fn runs at once with the current zone (when known) and on every change. 0 = hub.
local zoneFns = {}
local zoneNow = nil
function ZoneLighting.onZone(fn)
	table.insert(zoneFns, fn)
	if zoneNow ~= nil then
		task.spawn(fn, zoneNow)
	end
	return function()
		local i = table.find(zoneFns, fn)
		if i then
			table.remove(zoneFns, i)
		end
	end
end
local function reportZone(z)
	if z == zoneNow then
		return
	end
	zoneNow = z
	for _, fn in ipairs(table.clone(zoneFns)) do
		task.spawn(fn, z)
	end
end

local POLL_S = 0.25
local S = nil -- the running state, nil = stopped

local function zoneOf(pos)
	local Z = Config.Zones
	local lane, fa = Z.LANE, Z.ROAM and Z.ROAM.FALLBACK_AREA
	if not (lane and fa) then
		return 0
	end
	local along = (pos - lane.origin):Dot(lane.axis)
	local zone = 0
	for n = 1, Z.count() do -- M7.5 (M75-ZONES): the live zones (client copy of ZONE7)
		if along >= fa.GATE_FIRST + fa.GATE_STEP * (n - 1) then
			zone = n
		end
	end
	return zone
end

local function findEffect(parent, class, name)
	local byName = parent:FindFirstChild(name)
	if byName and byName:IsA(class) then
		return byName
	end
	for _, c in ipairs(parent:GetChildren()) do
		if c:IsA(class) and c.Name:sub(1, 4) ~= "HFB_" then
			return c
		end
	end
	return nil
end

local function reduced()
	local ok, Feel = pcall(function()
		return require(script.Parent.Feel)
	end)
	if ok and type(Feel) == "table" and type(Feel.options) == "function" then
		local o = Feel.options()
		if o and o.reducedMotion == true then
			return true
		end
	end
	local okR, rm = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return okR and rm == true
end

local function current()
	return {
		color = S.atm and S.atm.Color,
		density = S.atm and S.atm.Density,
		tint = S.cc and S.cc.TintColor,
		ambient = S.lighting.OutdoorAmbient,
	}
end

local function write(v)
	S.writes += 1
	if S.atm then
		S.atm.Color, S.atm.Density = v.color, v.density
	end
	if S.cc then
		S.cc.TintColor = v.tint
	end
	S.lighting.OutdoorAmbient = v.ambient
end

local function rowFor(z)
	if z < 1 then
		return S.base
	end
	-- M7.5: a zone with no skin row yet (zone 7 before the builder's Lighting row lands) keeps the last row there is (never nil)
	local r = S.skin.zones[z] or S.skin.zones[#S.skin.zones]
	return { color = r.atmosphereColor, density = r.atmosphereDensity, tint = r.tint, ambient = r.outdoorAmbient }
end

local function stopEase()
	if S.conn then
		S.conn:Disconnect()
		S.conn = nil
	end
	S.ease = nil
end

local function same(a, b)
	return a.density == b.density and a.color == b.color and a.tint == b.tint and a.ambient == b.ambient
end

function ZoneLighting.step(dt)
	local e = S and S.ease
	if not e then
		return
	end
	e.t += dt
	local a = math.clamp(e.t / e.dur, 0, 1)
	local k = a * a * (3 - 2 * a) -- smoothstep
	local f, t = e.from, e.to
	write({
		color = f.color:Lerp(t.color, k),
		density = f.density + (t.density - f.density) * k,
		tint = f.tint:Lerp(t.tint, k),
		ambient = f.ambient:Lerp(t.ambient, k),
	})
	if a >= 1 then
		write(t) -- land exactly on the row
		stopEase()
	end
end

-- Ease to zone z (0 = hub). Nothing is written when the target is already the one we are at or easing to.
function ZoneLighting.setZone(z)
	if not S or not S.enabled or z == S.zone then
		return
	end
	S.zone = z
	local to = rowFor(z)
	stopEase()
	local from = current()
	if same(from, to) then
		return
	end
	if reduced() or S.skin.tweenS <= 0 then
		write(to)
		return
	end
	S.ease = { from = from, to = to, t = 0, dur = S.skin.tweenS }
	if not S.manual then
		S.conn = RunService.Heartbeat:Connect(ZoneLighting.step)
	end
end

local function applyPhone(on)
	local P = S.skin.phone
	if on then
		S.phoneSaved = S.phoneSaved or {
			dof = S.dof and S.dof.Enabled, bloom = S.bloom and S.bloom.Intensity, rays = S.rays and S.rays.Enabled,
		}
		if S.dof then S.dof.Enabled = P.depthOfFieldEnabled end
		if S.bloom then S.bloom.Intensity = P.bloomIntensity end
		if S.rays then S.rays.Enabled = P.sunRaysEnabled end
	elseif S.phoneSaved then
		local sv = S.phoneSaved
		if S.dof then S.dof.Enabled = sv.dof end
		if S.bloom then S.bloom.Intensity = sv.bloom end
		if S.rays then S.rays.Enabled = sv.rays end
		S.phoneSaved = nil
	end
	S.phone = on
end

function ZoneLighting.destroy()
	if not S then
		return
	end
	stopEase()
	for _, c in ipairs(S.conns) do
		c:Disconnect()
	end
	S.dead = true
	S = nil
end

function ZoneLighting.setup(o)
	o = o or {}
	ZoneLighting.destroy()
	local skin = o.skin or Skin.get("Lighting")
	local lighting = o.lighting or game:GetService("Lighting")
	local fxParent = o.effects or lighting -- where the effect objects live (a check passes a folder; `lighting` then only carries OutdoorAmbient)
	if not skin or skin.enabled ~= true then
		return nil
	end
	S = {
		skin = skin, lighting = lighting, manual = o.manual == true, conns = {}, writes = 0, zone = 0, phone = false,
		atm = findEffect(fxParent, "Atmosphere", "Atmosphere"),
		cc = findEffect(fxParent, "ColorCorrectionEffect", "ColorCorrection"),
		dof = findEffect(fxParent, "DepthOfFieldEffect", "DepthOfField"),
		bloom = findEffect(fxParent, "BloomEffect", "Bloom"),
		rays = findEffect(fxParent, "SunRaysEffect", "SunRays"),
		enabled = true,
	}
	S.base = {
		color = S.atm and S.atm.Color or skin.zones[1].atmosphereColor,
		density = S.atm and S.atm.Density or skin.zones[1].atmosphereDensity,
		tint = S.cc and S.cc.TintColor or skin.zones[1].tint,
		ambient = lighting.OutdoorAmbient,
	}
	local touch = o.touch
	if touch == nil then
		touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end
	if touch then
		applyPhone(true)
	end
	return S
end

function ZoneLighting.state()
	if not S then
		return nil
	end
	return { zone = S.zone, easing = S.ease ~= nil, writes = S.writes, phone = S.phone, base = S.base }
end

function ZoneLighting.start(ctx)
	if S or not ZoneLighting.setup() then
		return
	end
	local mine = S
	local getPos = function()
		local lp = Players.LocalPlayer
		local ch = lp and lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		return root and root.Position
	end
	-- phone preview hook: an attribute change, not a poll
	local sig = workspace:GetAttributeChangedSignal("HFB_ZoneLightPhone")
	table.insert(S.conns, sig:Connect(function()
		local v = TestHooks.get("ZoneLightPhone")
		if S == mine and typeof(v) == "boolean" and v ~= S.phone then
			applyPhone(v)
		end
	end))
	task.spawn(function()
		while S == mine do
			local force = TestHooks.get("ZoneLightForce")
			local z
			if typeof(force) == "number" then
				z = math.clamp(math.floor(force), 0, Config.Zones.count())
			else
				local p = getPos()
				z = p and zoneOf(p)
			end
			if z then
				reportZone(z)
				ZoneLighting.setZone(z)
			end
			task.wait(POLL_S)
		end
	end)
end

return ZoneLighting
