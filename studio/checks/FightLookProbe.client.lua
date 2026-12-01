if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Client probe for the fight camera tweak (scripter-fightcam, 2026-11-30). Installed as StarterPlayerScripts.HFB_FightLookProbe for the check only, removed
-- after. With a fight running (checks/FightLook.lua) it prints "FLP|" rows: the real camera (distance, angle round the player-boss line, wall ray), the
-- same for the OLD numbers (DIST_MULT 1, AZ_DEG 0, set on the Config table for a moment and restored), the boss box and the avatar box projected at the real
-- viewport and at 874x402 through Fight.frameBoss, and the live hooks (HFB_FightCamDist / HFB_FightCamAz set on the client, read back, cleared).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Fight = require(script.Parent:WaitForChild("Controllers"):WaitForChild("Fight"))
local Config = require(RS.Shared:WaitForChild("Config"))
local cam = workspace.CurrentCamera
local C = Config.Fight.CAMERA
local HttpService = game:GetService("HttpService")
local Net = require(RS.Shared:WaitForChild("Net"))
local rn = 0
local function row(s: string)
	rn += 1
	print("FLP|" .. s)
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "flp_" .. rn, json = HttpService:JSONEncode({ line = s:sub(1, 600) }) }) end)
	task.wait(0.25)
end

local t0 = os.clock()
while not (Fight.active() and (Fight.active() :: any).boss) and os.clock() - t0 < 120 do task.wait(0.5) end
local f: any = Fight.active()
if not (f and f.boss) then row("no fight in 120 s") return end
task.wait(4) -- the first framing and the settle
local boss: Model = f.boss
local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart
local bbCf, bbSize = boss:GetBoundingBox()
local center = bbCf.Position
local avatarCf = CFrame.new(root.Position.X, root.Position.Y - 0.25, root.Position.Z)
local avatarSize = Vector3.new(2.4, 5.5, 2.4)
row(("boss %s H=%s box %.1f x %.1f x %.1f, avatar %.1f studs from the box centre; DIST_MULT %s AZ_DEG %s SIDE_DEG %s"):format(
	boss.Name, tostring(boss:GetAttribute("H")), bbSize.X, bbSize.Y, bbSize.Z, (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude, tostring(C.DIST_MULT), tostring(C.AZ_DEG), tostring(C.SIDE_DEG)))

local function corners(cf: CFrame, size: Vector3): { Vector3 }
	local t = {}
	for _, sx in { -0.5, 0.5 } do for _, sy in { -0.5, 0.5 } do for _, sz in { -0.5, 0.5 } do
		table.insert(t, (cf * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
	end end end
	return t
end
-- u,v range of a box seen from a CFrame at a viewport (pure maths with the camera's tan scale, like frameBoss)
local function range(cf: CFrame, vp: Vector2, boxCf: CFrame, size: Vector3): (number, number, number, number, number)
	local tanV, tanH = Fight.viewTans({ ViewportSize = vp, FieldOfView = cam.FieldOfView })
	local a, b, c, d, minDepth = math.huge, -math.huge, math.huge, -math.huge, math.huge
	for _, p in corners(boxCf, size) do
		local l = cf:PointToObjectSpace(p)
		local depth = -l.Z
		minDepth = math.min(minDepth, depth)
		local u = 0.5 + l.X / (math.max(depth, 0.01) * tanH) / 2
		local v = 0.5 - l.Y / (math.max(depth, 0.01) * tanV) / 2
		a, b, c, d = math.min(a, u), math.max(b, u), math.min(c, v), math.max(d, v)
	end
	return a, b, c, d, minDepth
end
local function geom(cf: CFrame): (number, number, number)
	local off = cf.Position - center
	local toPlayer = root.Position - center
	local function flat(v: Vector3) return Vector3.new(v.X, 0, v.Z).Unit end
	local ang = math.deg(math.acos(math.clamp(flat(off):Dot(flat(toPlayer)), -1, 1)))
	return off.Magnitude, ang, math.deg(math.asin(off.Y / off.Magnitude))
end
local rp = RaycastParams.new()
rp.FilterDescendantsInstances = { boss, lp.Character :: Instance }
local function wall(cf: CFrame): string
	local r = workspace:Raycast(center + Vector3.new(0, 1, 0), cf.Position - (center + Vector3.new(0, 1, 0)), rp)
	return if r then ("WALL %s at %.1f of %.1f studs"):format(r.Instance:GetFullName():sub(-40), (r.Position - center).Magnitude, (cf.Position - center).Magnitude) else "clear"
end
local function framing(tag: string, cf: CFrame, vp: Vector2)
	local bu0, bu1, bv0, bv1, bd = range(cf, vp, bbCf, bbSize)
	local au0, au1, av0, av1, ad = range(cf, vp, avatarCf, avatarSize)
	local margin = math.min(bu0, 1 - bu1, bv0, 1 - bv1, au0, 1 - au1, av0, 1 - av1)
	row(("%s %dx%d boss u %.2f..%.2f v %.2f..%.2f | avatar u %.2f..%.2f v %.2f..%.2f | min margin %.3f | depth %.1f/%.1f"):format(tag, vp.X, vp.Y, bu0, bu1, bv0, bv1, au0, au1, av0, av1, margin, bd, ad))
end

local vpReal = cam.ViewportSize
local live = cam.CFrame
local d, az, el = geom(live)
row(("REAL camera now: dist %.1f, %.1f deg round from behind-the-player line, elev %.1f, fov %.0f, ray %s"):format(d, az, el, cam.FieldOfView, wall(live)))
framing("REAL ", live, vpReal)
local phone = Vector2.new(874, 402)
local oldM, oldA = C.DIST_MULT, C.AZ_DEG
for _, which in { "NEW", "OLD" } do
	if which == "OLD" then C.DIST_MULT, C.AZ_DEG = 1, 0 end
	local fake = { ViewportSize = phone, FieldOfView = cam.FieldOfView }
	local cf = Fight.frameBoss(boss, root.Position, fake :: any)
	local dd, aa, ee = geom(cf)
	row(("%s frameBoss @874x402: dist %.1f, %.1f deg round, elev %.1f, ray %s"):format(which, dd, aa, ee, wall(cf)))
	framing(which, cf, phone)
	-- eight spots round the boss at the fight spot's radius (what the avatar sees when the fight spot lands on other sides)
	local worst, wsel = math.huge, 0
	local clipped = 0
	for k = 0, 7 do
		local a = k * math.pi / 4
		local pp = center + Vector3.new(math.cos(a), 0, math.sin(a)) * (Vector3.new(root.Position.X - center.X, 0, root.Position.Z - center.Z)).Magnitude
		local c2 = Fight.frameBoss(boss, Vector3.new(pp.X, root.Position.Y, pp.Z), fake :: any)
		local bu0, bu1, bv0, bv1 = range(c2, phone, bbCf, bbSize)
		local au0, au1, av0, av1 = range(c2, phone, CFrame.new(pp.X, root.Position.Y - 0.25, pp.Z), avatarSize)
		local m = math.min(bu0, 1 - bu1, bv0, 1 - bv1, au0, 1 - au1, av0, 1 - av1)
		if m < worst then worst, wsel = m, k end
		if wall(c2) ~= "clear" then clipped += 1 end
	end
	row(("%s 8 sides @874x402: worst min margin %.3f (side %d), cameras behind a wall: %d of 8"):format(which, worst, wsel, clipped))
end
C.DIST_MULT, C.AZ_DEG = oldM, oldA

-- live hooks
local function measure(tag: string)
	task.wait(1.6)
	local dd, aa, ee = geom(cam.CFrame)
	row(("HOOK %s: dist %.1f, %.1f deg round, elev %.1f"):format(tag, dd, aa, ee))
end
measure("none (defaults)")
workspace:SetAttribute("HFB_FightCamDist", 1.5) measure("FightCamDist 1.5")
workspace:SetAttribute("HFB_FightCamDist", nil)
workspace:SetAttribute("HFB_FightCamAz", 40) measure("FightCamAz 40")
workspace:SetAttribute("HFB_FightCamAz", nil) measure("cleared")
row("done")
