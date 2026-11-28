if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-21 zone lighting check (scripter). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ZoneLighting.lua")
-- Drives Controllers/ZoneLighting headless (manual stepping, a throwaway folder standing in for Lighting, so the place's lighting is
-- never touched): each zone row is reached within tweenS, the hub restores the base, reduced motion snaps, an interrupted ease
-- continues from where it is, nothing is written at rest or on a repeated zone, the phone fallback applies once and restores,
-- Feel's own ColorCorrection is never written, the stub skin does nothing. Then read-only: the real Lighting has the objects
-- the controller needs, and the ZoneLight* hooks are listed.
local RS = game:GetService("ReplicatedStorage")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local Skin = require(RS.Shared.Skin)
local TestHooks = require(RS.Shared.TestHooks)
local ZL = require(SP.Controllers.ZoneLighting)

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("ZoneLighting: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
end
local function near(a, b) return math.abs(a - b) < 1e-4 end -- float32 properties: never compare with ==
local function nearC(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 1e-3 end

local skin = Skin.load("brickbrawl").Lighting -- the skin module's Lighting section (the check read the module root before)
local T = skin.tweenS
check(skin.enabled == true and type(T) == "number" and T > 0 and T <= 2, "skin enabled, tweenS within 2 s", T)

local root = Instance.new("Folder") root.Name = "ZoneLightingCheck" root.Parent = workspace
local function fixture()
	local f = Instance.new("Folder") f.Name = "FakeLighting" f.Parent = root
	local function mk(class, name, props)
		local i = Instance.new(class) i.Name = name for k, v in pairs(props or {}) do i[k] = v end i.Parent = f return i
	end
	local fx = {
		folder = f,
		atm = mk("Atmosphere", "Atmosphere", { Color = skin.atmosphere.color, Density = skin.atmosphere.density }),
		cc = mk("ColorCorrectionEffect", "ColorCorrection", { TintColor = skin.colorCorrection.tintColor }),
		feel = mk("ColorCorrectionEffect", "HFB_FeelDesat", { Enabled = false, Saturation = -0.3 }),
		dof = mk("DepthOfFieldEffect", "DepthOfField", { Enabled = true }),
		bloom = mk("BloomEffect", "Bloom", { Intensity = skin.bloom.intensity }),
		rays = mk("SunRaysEffect", "SunRays", { Enabled = false }),
	}
	return fx
end
local function row(z)
	local r = skin.zones[z]
	return r.atmosphereColor, r.atmosphereDensity, r.tint, r.outdoorAmbient
end
local function atRow(fx, lighting, z)
	local c, d, t, a = row(z)
	return nearC(fx.atm.Color, c) and near(fx.atm.Density, d) and nearC(fx.cc.TintColor, t) and nearC(lighting.OutdoorAmbient, a)
end
local function run(secs, dt)
	for _ = 1, math.ceil(secs / dt) do ZL.step(dt) end
end

local ok, err = pcall(function()
	-- the "lighting" object needs OutdoorAmbient: use the real Lighting service for that one property, restored after
	local Lighting = game:GetService("Lighting")
	local keepAmb = Lighting.OutdoorAmbient
	local fx = fixture()
	-- OutdoorAmbient lives on the Lighting service: the controller writes `lighting.OutdoorAmbient`, so hand it a proxy table
	local proxy = setmetatable({ OutdoorAmbient = keepAmb }, { __index = function(_, k) return fx.folder[k] end })
	fx.cc.TintColor = skin.zones[1].tint
	fx.atm.Color, fx.atm.Density = skin.zones[1].atmosphereColor, skin.zones[1].atmosphereDensity
	proxy.OutdoorAmbient = skin.zones[1].outdoorAmbient
	local st = ZL.setup({ lighting = proxy, effects = fx.folder, manual = true, touch = false })
	check(st ~= nil and ZL.state().zone == 0, "setup runs and starts in the hub (zone 0)")
	local base = ZL.state().base
	check(nearC(base.color, skin.zones[1].atmosphereColor) and nearC(base.ambient, skin.zones[1].outdoorAmbient), "base captured from the lighting objects")
	local w0 = ZL.state().writes
	run(5, 1 / 30)
	check(ZL.state().writes == w0, "no property writes at rest (150 steps, 0 writes)", ZL.state().writes - w0)

	for z = 2, 6 do
		ZL.setZone(z)
		check(ZL.state().easing, ("zone %d: ease started"):format(z))
		run(T * 0.5, 1 / 30)
		local mid = not atRow(fx, proxy, z) and not atRow(fx, proxy, z - 1)
		check(mid, ("zone %d: halfway through, between the two rows"):format(z))
		run(T * 0.5 + 1 / 30, 1 / 30)
		check(atRow(fx, proxy, z) and not ZL.state().easing, ("zone %d: row reached within tweenS (%.2f s)"):format(z, T))
	end
	local w1 = ZL.state().writes
	ZL.setZone(6)
	run(1, 1 / 30)
	check(ZL.state().writes == w1, "same zone again: nothing written")

	ZL.setZone(0)
	run(T + 0.05, 1 / 30)
	check(nearC(fx.atm.Color, base.color) and near(fx.atm.Density, base.density) and nearC(fx.cc.TintColor, base.tint) and nearC(proxy.OutdoorAmbient, base.ambient), "hub restores the base values exactly")
	check(near(fx.feel.Saturation, -0.3) and fx.feel.Enabled == false, "Feel's HFB_FeelDesat was never touched")

	-- interrupted ease continues from where it is (no jump)
	ZL.setZone(4)
	run(T * 0.5, 1 / 30)
	local before = fx.atm.Density
	ZL.setZone(5)
	ZL.step(1 / 600)
	check(math.abs(fx.atm.Density - before) < 0.01, "a new zone mid-ease starts from the current value (no jump)", fx.atm.Density - before)
	run(T + 0.1, 1 / 30)
	check(atRow(fx, proxy, 5), "the interrupted ease still lands on the new row")

	-- reduced motion: Feel.setOptions reducedMotion = snap
	local Feel = require(SP.Controllers.Feel)
	local was = Feel.options().reducedMotion
	Feel.setOptions({ reducedMotion = true })
	ZL.setZone(2)
	check(atRow(fx, proxy, 2) and not ZL.state().easing, "reduced motion: snaps to the row, no ease")
	Feel.setOptions({ reducedMotion = was })

	-- phone fallback
	ZL.destroy()
	local fp = fixture()
	local proxyP = setmetatable({ OutdoorAmbient = keepAmb }, { __index = function(_, k) return fp.folder[k] end })
	ZL.setup({ lighting = proxyP, effects = fp.folder, manual = true, touch = true })
	check(ZL.state().phone and fp.dof.Enabled == skin.phone.depthOfFieldEnabled and near(fp.bloom.Intensity, skin.phone.bloomIntensity) and fp.rays.Enabled == skin.phone.sunRaysEnabled, "touch-only device: phone fallback applied (DoF off, Bloom, SunRays)")
	check(near(fp.atm.Density, skin.atmosphere.density) and nearC(fp.cc.TintColor, skin.colorCorrection.tintColor), "phone fallback keeps the colour (atmosphere and tint untouched)")
	ZL.destroy()
	local fd = fixture()
	local proxyD = setmetatable({ OutdoorAmbient = keepAmb }, { __index = function(_, k) return fd.folder[k] end })
	ZL.setup({ lighting = proxyD, effects = fd.folder, manual = true, touch = false })
	check(not ZL.state().phone and fd.dof.Enabled == true and near(fd.bloom.Intensity, skin.bloom.intensity), "desktop: phone fallback not applied")

	-- stub skin does nothing
	ZL.destroy()
	check(ZL.setup({ lighting = proxyD, effects = fd.folder, skin = Skin.load("stub").Lighting, manual = true }) == nil and ZL.state() == nil, "stub skin (enabled = false): controller stays off")
	ZL.destroy()
	Lighting.OutdoorAmbient = keepAmb
end)
if not ok then check(false, "the check ran to the end", tostring(err)) end
pcall(ZL.destroy)
root:Destroy()

-- read-only on the real place
local L = game:GetService("Lighting")
check(L:FindFirstChildOfClass("Atmosphere") and L:FindFirstChild("ColorCorrection") and L:FindFirstChild("Bloom") and L:FindFirstChild("DepthOfField") and L:FindFirstChild("SunRays"), "the place's Lighting has Atmosphere, ColorCorrection, Bloom, DepthOfField, SunRays (SetupLighting ran)")
check(TestHooks.HOOKS.ZoneLightForce ~= nil and TestHooks.HOOKS.ZoneLightPhone ~= nil, "test hooks ZoneLightForce and ZoneLightPhone are listed")
local left = 0
for _, d in ipairs(workspace:GetChildren()) do if d.Name == "ZoneLightingCheck" then left += 1 end end
check(left == 0, "nothing of the check is left", left)
print(("ZoneLighting: %d passed, %d failed"):format(passed, failed))
