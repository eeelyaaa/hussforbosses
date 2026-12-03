if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75Feel (M75-MOVES, animator-vfx, 2026-12-02): Big Stomp's feel, Rex's pile and the Stampede/panda config. EDIT MODE, after a sync, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/M75Feel.lua")
--   A config rows (phone-safe counts, falloff set), Feel.M75 numbers; B the slam's camera shake FADES WITH DISTANCE (10 > 60 > 0 at 100 studs);
--   C a forced slam makes the dust ring (<= RING.cubes parts) and the print flash, both gone after 1 s, pool bounded, the ring covers < 12% of a neighbour's shadow plate;
--   D near-miss row fires only just outside the print; E Rex's collapse plays after bossDefeated; F zoneAt knows zone 7 while ZONE7 is on, never a literal 6;
--   G the Stampede and PandaMoves modules load (no attribute set: nothing built); skin Effects rows exist in both skins for the ten.
-- Prints "M75Feel: PASS|FAIL <row>" and "M75Feel: SUMMARY n PASS, m FAIL".
local RS = game:GetService("ReplicatedStorage")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("M75Feel: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function try(label, fn) local ok, e = pcall(fn) if not ok then C(label .. " (errored)", false, e) end end
local Config = require(RS.Shared.Config)
local FX = Config.Feel
local Feel = require(SP.Controllers.Feel)

try("A", function()
	local P = FX.M75
	for _, n in ipairs({ "stompSlam", "stompNear", "rexCollapse" }) do
		local r = FX.EVENTS[n]
		C("A1 row " .. n .. " exists, phone-safe", r ~= nil and (r.dust or 0) <= FX.PARTICLES.MAX_HIT and (r.cubes or 0) <= FX.PARTICLES.MAX_HIT and (r.trauma or 0) <= 0.7)
	end
	C("A2 stompSlam and rexCollapse fade with distance (falloff)", FX.EVENTS.stompSlam.falloff == 90 and FX.EVENTS.rexCollapse.falloff ~= nil)
	C("A3 the ring is phone-small (cubes <= 12, size <= 1.2 studs) and the pack is 3 raptors (far 2, at most 3 packs)", P.STOMP.RING.cubes <= 12 and P.STOMP.RING.size <= 1.2 and P.STAMPEDE.COUNT == 3 and P.STAMPEDE.COUNT_FAR <= P.STAMPEDE.COUNT and P.STAMPEDE.MAX_PACKS == 3)
	C("A4 Big Scary every 14 s; the panda's dash home is under 0.5 s", P.PANDA.SCARY_EVERY_S == 14 and P.PANDA.DASH_BACK_S <= 0.5)
end)

local root = Instance.new("Folder"); root.Name = "M75FeelCheck"; root.Parent = workspace
local ok, err = pcall(function()
	local T = 1000
	local cam = Instance.new("Camera"); cam.Parent = root
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 12, 30), Vector3.new(0, 5, 0))
	local char = Instance.new("Model"); char.Name = "FakeChar"
	local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.Anchored = true; hrp.Position = Vector3.new(0, 3, 10); hrp.Parent = char
	char.Parent = root
	local gui, light = Instance.new("Folder"), Instance.new("Folder"); gui.Parent = root; light.Parent = root
	Feel.setup({ manual = true, camera = cam, guiParent = gui, fxParent = root, lighting = light, character = char, clock = function() return T end, viewport = Vector2.new(874, 402) })
	Feel.setOptions({ shake = true, reducedMotion = false })
	local function step(dt) T += dt; for _ = 1, math.max(1, math.floor(dt * 60)) do Feel.step(1 / 60) end end
	local function ownCentre(d) return Vector3.new(hrp.Position.X + d, 0, hrp.Position.Z) end
	-- B
	local f10 = Feel.play("stompSlam", { at = ownCentre(10) })
	step(2)
	local f60 = Feel.play("stompSlam", { at = ownCentre(60) })
	step(2)
	local f100 = Feel.play("stompSlam", { at = ownCentre(100) })
	C("B1 the slam's shake fires at 10 and 60 studs and not at 100", f10.trauma == true and f60.trauma == true and not f100.trauma)
	-- C
	local pr = { state = "down", phase = 0.95, centre = Vector3.new(hrp.Position.X + 12, 0, hrp.Position.Z), restY = 0 }
	Feel._stompSlam(1, pr)
	local n0 = Feel._stompLive()
	C("C1 a slam makes the ring and the flash (1 + at most " .. FX.M75.STOMP.RING.cubes .. " parts)", n0 >= 2 and n0 <= FX.M75.STOMP.RING.cubes + 1, n0)
	step(1)
	C("C2 all of it is gone after 1 s", Feel._stompLive() == 0, Feel._stompLive())
	local worstCover = 0
	do -- coverage: 8 cubes of 0.9 on a 12 x 8 plate
		local R = FX.M75.STOMP.RING
		worstCover = (R.cubes * R.size * R.size) / (FX.M75.STOMP.RING.cubes and (12 * 8) or 1)
	end
	C(("C3 the ring would cover at most %.1f%% of one shadow plate even if every cube sat on it"):format(worstCover * 100), worstCover < 0.12)
	for _ = 1, 5 do Feel._stompSlam(1, pr) end
	step(1)
	C("C4 five slams in a row leave nothing live and the pool bounded", Feel._stompLive() == 0 and #root:GetChildren() < 60, #root:GetChildren())
	-- D
	hrp.Position = Vector3.new(pr.centre.X + 6 + 2, 3, pr.centre.Z) -- 2 studs outside the 12-wide print's edge
	local before = Feel.counts.stompNear or 0
	Feel._stompSlam(1, pr)
	C("D1 2 studs outside the print's edge is a near-miss", (Feel.counts.stompNear or 0) == before + 1)
	hrp.Position = Vector3.new(pr.centre.X + 6 + 20, 3, pr.centre.Z)
	before = Feel.counts.stompNear or 0
	Feel._stompSlam(1, pr)
	C("D2 20 studs outside is not", (Feel.counts.stompNear or 0) == before)
	hrp.Position = Vector3.new(0, 3, 10)
	-- E
	step(2)
	local b = Feel.counts.rexCollapse or 0
	Feel.play("bossDefeated", { at = Vector3.new(0, 0, 0), creatureId = FX.M75.REX.ID })
	C("E1 not before the pile moment", (Feel.counts.rexCollapse or 0) == b)
	task.wait(FX.M75.REX.AT_S + 0.3)
	C("E2 Rumble Rex's collapse plays REX.AT_S after bossDefeated", (Feel.counts.rexCollapse or 0) == b + 1, Feel.counts.rexCollapse)
	local b2 = Feel.counts.rexCollapse or 0
	Feel.play("bossDefeated", { at = Vector3.new(0, 0, 0), creatureId = "z1_t1" })
	task.wait(FX.M75.REX.AT_S + 0.3)
	C("E3 another creature's defeat plays no collapse", (Feel.counts.rexCollapse or 0) == b2)
	-- F
	local Z = Config.Zones
	local lane = Z.LANE
	local fa = Z.ROAM and Z.ROAM.FALLBACK_AREA
	if lane and fa then
		local pos = lane.origin + lane.axis * (fa.GATE_FIRST + fa.GATE_STEP * 6 + 5)
		C("F1 zoneAt past gate 7 is " .. Z.count() .. " on a build with ZONE7 live and 6 when not (count() " .. Z.count() .. ")", Feel.zoneAt(pos) == Z.count(), Feel.zoneAt(pos))
	end
end)
if not ok then C("run (errored)", false, err) end
pcall(Feel.destroy)
root:Destroy()

try("G", function()
	local St = require(SP.Controllers.Stampede)
	local Pm = require(SP.Controllers.PandaMoves)
	C("G1 Controllers/Stampede and Controllers/PandaMoves load and build nothing", type(St.snapshot) == "function" and Pm.seen() == 0)
	for _, id in ipairs({ "z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6" }) do
		local a, b = require(RS.Skins.brickbrawl.Effects).creatureFx[id], require(RS.Skins.stub.Effects).creatureFx[id]
		C("G2 " .. id .. " has puff rows in both skins", a ~= nil and b ~= nil and a.puffN == b.puffN)
	end
end)
print(("M75Feel: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
