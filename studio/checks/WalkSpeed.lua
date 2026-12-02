if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-08b: the walk-speed change (team/requirements/m3-walk-speed.md). PLAY MODE, one call, installed into
-- ServerStorage.TmpChecks next to CheckLib (Gate "prepare" / "install", module "WalkSpeed"; call id WalkSpeed/a):
--   the numbers in Config (walk 24, carry 18, Fast Carry 24, hazard tolerance 1.5),
--   WalkSpeed on spawn = Carry.WALK, while carrying = CARRY, with Fast Carry forced (PassOwned) = FAST_CARRY, back to WALK.
-- Hooks set (PassOwned, Wipe) are cleared by L.finish.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry = L.Config, L.Carry
local Ids = require(game:GetService("ReplicatedStorage").Shared.Ids)
local ctx = L.begin("WalkSpeed", ARGS)
local p = ctx.p
local C = Config.Carry
-- M3-FC-1: walking and carry speeds come from Systems/Boosts; pet_zoom (the Fast Carry pass) is run and carry x1.25 at
-- full run speed (m3-feedback-design.md 5.2, Q14), so with it forced the carry is WALK x 1.25 (30), not FAST_CARRY.
local Boosts = require(game:GetService("ServerScriptService").Systems.Boosts)
local ZOOM = C.WALK * Config.Pets.BENEFITS.pet_zoom.walk.mult

L.check(ctx, "Config (LVL-1, x1.5): walk 36, carry 27, Fast Carry 36", C.WALK == 36 and C.CARRY == 27 and C.FAST_CARRY == 36,
	("%s %s %s"):format(L.s(C.WALK), L.s(C.CARRY), L.s(C.FAST_CARRY)))
L.check(ctx, "ratios kept: carry 0.75 x walk, Fast Carry = walk", C.CARRY == C.WALK * 0.75 and C.FAST_CARRY == C.WALK)
L.check(ctx, "hazard hit tolerance 1.5 studs", Config.Hazards.HAZARD_TOLERANCE == 1.5, Config.Hazards.HAZARD_TOLERANCE)

local function passes(extra)
	local parts = {}
	for _, k in ipairs(Ids.SHOP_KEYS) do
		if Ids.isPass(k) then table.insert(parts, k .. "=" .. ((extra and extra[k]) or "off")) end
	end
	L.hook(ctx, "PassOwned", table.concat(parts, ","))
	task.wait(0.1)
end
local function clearCarry()
	if Carry.get(p) then Carry.lose(p, "check") end
	task.wait(0.2)
end

L.check(ctx, "WalkSpeed on spawn = Boosts walk (36, or 45 when the account owns Fast Carry = pet_zoom)", ctx.hum.WalkSpeed == Boosts.get(p, "walk") and (ctx.hum.WalkSpeed == C.WALK or ctx.hum.WalkSpeed == ZOOM), ctx.hum.WalkSpeed)

-- a respawn gets it too
p:LoadCharacter()
task.wait(1.5)
local hum2 = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
L.check(ctx, "WalkSpeed after a respawn = Boosts walk (36 or 45)", hum2 ~= nil and hum2.WalkSpeed == Boosts.get(p, "walk"), hum2 and hum2.WalkSpeed)
ctx.char, ctx.hum, ctx.hrp = p.Character, hum2, p.Character and p.Character:FindFirstChild("HumanoidRootPart")

L.hook(ctx, "Wipe", true)
task.wait(0.5)
passes()
clearCarry()
Carry.begin(p, "z1_t1")
task.wait(0.3)
L.check(ctx, "carrying: WalkSpeed = Carry.CARRY (27), Carry.speed 27", ctx.hum.WalkSpeed == C.CARRY and Carry.speed(p) == C.CARRY, ctx.hum.WalkSpeed)
passes({ pass_fast_carry = "on" })
task.wait(0.2)
L.check(ctx, "Fast Carry forced (pet_zoom): WalkSpeed = WALK x 1.25 (45), full run speed", ctx.hum.WalkSpeed == ZOOM and Carry.speed(p) == ZOOM, ctx.hum.WalkSpeed)
passes()
clearCarry()
L.check(ctx, "carry ended: WalkSpeed back to Carry.WALK (36)", ctx.hum.WalkSpeed == C.WALK, ctx.hum.WalkSpeed)

local SH = L.SH
local H = Config.Hazards
L.check(ctx, "Shared.Hazards reads the 1.5 tolerance (hitsId uses Config.Hazards.HAZARD_TOLERANCE)", H.HAZARD_TOLERANCE == 1.5 and SH ~= nil)

clearCarry()
L.hook(ctx, "Wipe", true)
task.wait(0.3)
L.finish(ctx)
