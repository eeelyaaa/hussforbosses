if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL75-CAM-1 client probe (scripter-fightcam, 2026-12-03). Installed as StarterPlayerScripts.HFB_FightCamWallProbe by checks/FightCamWall.lua for the
-- check only, removed by checks/FightCamWallEnd.lua. NOT RUN YET (the Studio MCP was off limits when it was written).
-- For each scenario it places a real boss model (BossVisuals.make) 10 studs from a player spot and asks Fight.pickSide / Fight.frameBoss (the
-- calls a fight start makes) for the camera, then judges the camera with its OWN raycasts: no collidable wall between the look-at point (and the
-- head) and the camera, the camera >= WALL_CLEAR from every wall (or >= WALL_HARD_CLEAR when the camera had to be pulled in), and never closer
-- to the look-at point than PULL_FLOOR. Scenarios: 2 studs from a wall face (lane right, lane left, zone 7 room, plot fence, gate tower: found by
-- name in what has streamed in around each zone / plot), a corner, and open ground (must keep the usual side and not move the camera at all).
-- Rows print as "FCW|..." and the last row is "FCW|SUMMARY pass N fail M".
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Controllers = script.Parent:WaitForChild("Controllers")
local Fight = require(Controllers:WaitForChild("Fight"))
local BossVisuals = require(Controllers:WaitForChild("BossVisuals"))
local Config = require(ReplicatedStorage.Shared:WaitForChild("Config"))
local C = Config.FightCamera.CAMERA
local cam = workspace.CurrentCamera

local pass, fail = 0, 0
local HttpService = game:GetService("HttpService")
local Net = require(ReplicatedStorage.Shared:WaitForChild("Net"))
local rn = 0
local function row(s: string, quiet: boolean?)
	print("FCW|" .. s)
	if quiet then return end
	rn += 1
	pcall(function() Net.get("Profile", "TestReport"):FireServer({ name = "fcw_" .. rn, json = HttpService:JSONEncode({ line = s:sub(1, 600) }) }) end)
	task.wait(0.25)
end
local function check(ok: boolean, what: string)
	if ok then pass += 1 else fail += 1 end
	row((ok and "PASS " or "FAIL ") .. what, ok)
end

local function isWall(p: BasePart): boolean
	if not p.CanCollide or p.Transparency >= C.IGNORE_ALPHA then return false end
	local m = p:FindFirstAncestorWhichIsA("Model")
	return not (m and m:FindFirstChildOfClass("Humanoid"))
end
local function skipList(boss: Model?): { Instance }
	local t: { Instance } = {}
	for _, pl in Players:GetPlayers() do if pl.Character then table.insert(t, pl.Character) end end
	if boss then table.insert(t, boss) end
	for _, n in { "HFB_ClientFx", "FxClient", "HFB_ClientPets" } do local f = workspace:FindFirstChild(n) if f then table.insert(t, f) end end
	return t
end
-- first collidable wall on a -> b (plain ray, independent of Fight's own cast), or nil
local function wallOnSegment(a: Vector3, b: Vector3, boss: Model?): BasePart?
	local skip = skipList(boss)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	for _ = 1, 30 do
		p.FilterDescendantsInstances = skip
		local h = workspace:Raycast(a, b - a, p)
		if not h then return nil end
		if isWall(h.Instance) then return h.Instance end
		table.insert(skip, h.Instance)
	end
	return nil
end
local function wallWithin(pos: Vector3, r: number, boss: Model?): BasePart?
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = skipList(boss)
	for _, part in workspace:GetPartBoundsInRadius(pos, r, op) do
		if isWall(part) then return part end
	end
	return nil
end
local function groundAt(x: number, y: number, z: number, boss: Model?): number?
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = skipList(boss)
	local h = workspace:Raycast(Vector3.new(x, y + 40, z), Vector3.new(0, -120, 0), p)
	return h and h.Position.Y
end

local fake = { ViewportSize = Vector2.new(874, 402), FieldOfView = cam.FieldOfView }
local function fake2(vp: Vector2): any return { ViewportSize = vp, FieldOfView = cam.FieldOfView } end
local BOSS_ID = "z1_t1"
local DIST = 6.4 -- the fight spot's distance from a tier 1 boss (W1Probe, M1-26b)

-- one scenario: the player stands at `spot` (a ground point), the boss DIST studs away along `dir` (flat unit)
local function scenario(tag: string, spot: Vector3, dir: Vector3, expectOpen: boolean?)
	local boss = BossVisuals.make(BOSS_ID)
	if not boss then check(false, tag .. ": BossVisuals.make returned nil") return end
	local bp = spot + dir * DIST
	boss:PivotTo(CFrame.new(bp.X, bp.Y + boss:GetExtentsSize().Y / 2, bp.Z))
	task.wait()
	local pos = spot + Vector3.new(0, 3, 0)
	local mirror = Fight.pickSide(boss, pos, fake :: any)
	local pick = Fight.lastPick
	local again = Fight.pickSide(boss, pos, fake :: any) -- decided once: the same inputs give the same side
	local raw = Fight.frameBoss(boss, pos, fake :: any, { mirror = mirror, walls = false })
	local cf = Fight.frameBoss(boss, pos, fake :: any, { mirror = mirror, walls = true })
	local c = boss:GetBoundingBox().Position
	local lookAt = cf.Position + cf.LookVector * math.max((c - cf.Position):Dot(cf.LookVector), 1)
	local head = pos + Vector3.new(0, C.HEAD_UP, 0)
	local moved = (cf.Position - raw.Position).Magnitude
	local w1, w2 = wallOnSegment(lookAt, cf.Position, boss), wallOnSegment(head, cf.Position, boss)
	local pulled = moved > 0.01
	local near = wallWithin(cf.Position, if pulled then C.WALL_HARD_CLEAR else C.WALL_CLEAR, boss)
	row(("%s: spot (%.0f,%.0f,%.0f) normalClear %s mirrorClear %s -> mirror %s, pulled %.1f studs, cam-to-lookAt %.1f"):format(
		tag, spot.X, spot.Y, spot.Z, tostring(pick and pick.normalClear), tostring(pick and pick.mirrorClear), tostring(mirror), moved, (cf.Position - lookAt).Magnitude))
	check(w1 == nil, tag .. ": no wall between the look-at point and the camera" .. (w1 and (" (" .. w1:GetFullName() .. ")") or ""))
	check(w2 == nil or pulled and (cf.Position - lookAt).Magnitude <= C.PULL_FLOOR + 0.01, tag .. ": no wall between the player's head and the camera" .. (w2 and (" (" .. w2:GetFullName() .. ")") or ""))
	check(near == nil, tag .. ": camera at least " .. (if pulled then C.WALL_HARD_CLEAR else C.WALL_CLEAR) .. " studs from every wall" .. (near and (" (" .. near:GetFullName() .. ")") or ""))
	check((cf.Position - lookAt).Magnitude >= math.min(C.PULL_FLOOR, (raw.Position - lookAt).Magnitude) - 0.01, tag .. ": not closer than PULL_FLOOR")
	check(again == mirror, tag .. ": the side is stable for the same fight start")
	if expectOpen then
		check(mirror == false and moved < 0.01, tag .. ": open ground keeps the usual side and does not move the camera")
	end
	boss:Destroy()
	return mirror, pulled
end

-- mirrored framing vs the Huss button and the fight overlay band (design px under Kit's UIScale: min(w/874, h/402), x0.75 on mouse)
local function rectOf(cf: CFrame, vp: Vector2, centre: CFrame, size: Vector3): (number, number, number, number)
	local tanV, tanH = Fight.viewTans(fake2(vp))
	local minU, minV, maxU, maxV = math.huge, math.huge, -math.huge, -math.huge
	for _, sx in { -0.5, 0.5 } do for _, sy in { -0.5, 0.5 } do for _, sz in { -0.5, 0.5 } do
		local l = cf:PointToObjectSpace((centre * CFrame.new(size.X * sx, size.Y * sy, size.Z * sz)).Position)
		local d = math.max(-l.Z, 0.1)
		local u, v = 0.5 + l.X / (d * tanH) / 2, 0.5 - l.Y / (d * tanV) / 2
		minU, maxU, minV, maxV = math.min(minU, u), math.max(maxU, u), math.min(minV, v), math.max(maxV, v)
	end end end
	return minU, minV, maxU, maxV
end
local function share(a0, b0, a1, b1, c0, d0, c1, d1): number -- share of rect A covered by rect C
	local w, h = math.min(a1, c1) - math.max(a0, c0), math.min(b1, d1) - math.max(b0, d0)
	return if w > 0 and h > 0 then w * h / math.max((a1 - a0) * (b1 - b0), 1e-6) else 0
end
local function hudMeasure(tag: string, spot: Vector3, dir: Vector3)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local hb0 = pg and pg:FindFirstChild("HussButton", true) :: GuiObject?
	local hb = hb0 and (hb0:FindFirstChild("Hit", true) :: GuiObject?) or hb0 -- the button face (Hit), not the ring's start size
	local ui = hb and hb:FindFirstAncestorWhichIsA("ScreenGui") and hb:FindFirstAncestorWhichIsA("ScreenGui"):FindFirstChildWhichIsA("UIScale", true)
	if not (hb and ui) then row(tag .. ": HUD measure skipped (no HussButton / UIScale found)") return end
	local sc = (ui :: UIScale).Scale
	local D = math.max(hb.AbsoluteSize.X, hb.AbsoluteSize.Y) / sc
	local real = cam.ViewportSize
	local offR = (real.X - (hb.AbsolutePosition.X + hb.AbsoluteSize.X)) / sc -- design px from the right edge to the button's right edge
	local offB = (real.Y - (hb.AbsolutePosition.Y + hb.AbsoluteSize.Y)) / sc
	row(("%s HUD: button design size %.0f, %.0f px from right, %.0f from bottom (UIScale %.2f at %dx%d)"):format(tag, D, offR, offB, sc, real.X, real.Y))
	local boss = BossVisuals.make(BOSS_ID)
	local bp = spot + dir * DIST
	boss:PivotTo(CFrame.new(bp.X, bp.Y + boss:GetExtentsSize().Y / 2, bp.Z))
	task.wait()
	local pos = spot + Vector3.new(0, 3, 0)
	local bbCf, bbSize = boss:GetBoundingBox()
	for _, vp in { Vector2.new(874, 402), Vector2.new(640, 300) } do
		local s = math.min(vp.X / 874, vp.Y / 402)
		local bu0, bv0 = 1 - (offR + D) * s / vp.X, 1 - (offB + D) * s / vp.Y
		local bu1, bv1 = 1 - offR * s / vp.X, 1 - offB * s / vp.Y
		for _, m in { false, true } do
			local cf = Fight.frameBoss(boss, pos, fake2(vp), { mirror = m, walls = false })
			local a0, a1, a2, a3 = rectOf(cf, vp, CFrame.new(pos.X, pos.Y - 0.25, pos.Z), Vector3.new(2.4, 5.5, 2.4))
			local b0, b1, b2, b3 = rectOf(cf, vp, bbCf, bbSize)
			local av, bo = share(a0, a1, a2, a3, bu0, bv0, bu1, bv1), share(b0, b1, b2, b3, bu0, bv0, bu1, bv1)
			local top = math.min(a1, b1)
			row(("%s %dx%d %s: button u %.2f..%.2f v %.2f..%.2f | avatar u %.2f..%.2f v %.2f..%.2f covered %.0f%% | boss u %.2f..%.2f v %.2f..%.2f covered %.0f%% | top v %.2f"):format(
				tag, vp.X, vp.Y, m and "MIRROR" or "usual", bu0, bu1, bv0, bv1, a0, a2, a1, a3, av * 100, b0, b2, b1, b3, bo * 100, top))
			check(av <= 0.02 and bo <= 0.02 and top >= 0.31 - 0.02, ("%s %dx%d %s: avatar and boss clear of the Huss button and the overlay band"):format(tag, vp.X, vp.Y, m and "MIRROR" or "usual"))
		end
	end
	boss:Destroy()
end

-- find a wall face next to a point: the nearest wall in the 4 horizontal directions within 60 studs; returns spot 2 studs off the face
local DIRS = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
local function nearFace(origin: Vector3, only: BasePart?): (Vector3?, Vector3?, BasePart?)
	local best, bd, bn, bpart = nil, 1e9, nil, nil
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = skipList(nil)
	for _, d in DIRS do
		local o = origin + Vector3.new(0, 4, 0)
		local skip = skipList(nil)
		for _ = 1, 10 do
			p.FilterDescendantsInstances = skip
			local h = workspace:Raycast(o, d * 60, p)
			if not h then break end
			if isWall(h.Instance) and math.abs(h.Normal.Y) < 0.2 and (not only or h.Instance == only) then
				if h.Distance < bd then best, bd, bn, bpart = h.Position, h.Distance, h.Normal, h.Instance end
				break
			end
			table.insert(skip, h.Instance)
		end
	end
	if not best then return nil end
	return best + bn * 2 - Vector3.new(0, 4, 0), bn, bpart
end

local function standOn(spot: Vector3): Vector3?
	local g = groundAt(spot.X, spot.Y, spot.Z, nil)
	return g and Vector3.new(spot.X, g, spot.Z)
end

local function runWallSpot(tag: string, spot: Vector3, normal: Vector3)
	local ground = standOn(spot)
	if not ground then check(false, tag .. ": no ground at the spot") return end
	local tangent = normal:Cross(Vector3.yAxis).Unit
	for i, d in { tangent, -tangent, normal } do -- boss along the wall (both ways), and boss out in the room with the wall BEHIND the player (the reported case)
		scenario(("%s dir%d"):format(tag, i), ground, d)
	end
end

local function visit(pos: Vector3)
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
		root.CFrame = CFrame.new(pos + Vector3.new(0, 6, 0))
	end
	pcall(function() lp:RequestStreamAroundAsync(pos, 8) end)
	task.wait(1.5)
end

local function run()
	repeat task.wait(0.5) until lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	task.wait(3)
	local root = lp.Character.HumanoidRootPart :: BasePart
	local home = root.Position
	row(("probe start at (%.0f,%.0f,%.0f), WALLS %s"):format(home.X, home.Y, home.Z, tostring(C.WALLS)))
	check(C.WALLS == true, "Config.FightCamera.CAMERA.WALLS is on")

	-- open ground: scan a grid round the start for a spot with no wall within 40 studs in 8 directions
	local openSpot: Vector3? = nil
	for r = 0, 400, 40 do
		for k = 0, 7 do
			local a = k * math.pi / 4
			local s = home + Vector3.new(math.cos(a), 0, math.sin(a)) * r
			local g = groundAt(s.X, s.Y, s.Z, nil)
			if g then
				local clear = true
				for j = 0, 7 do
					local b = j * math.pi / 4
					if wallOnSegment(Vector3.new(s.X, g + 4, s.Z), Vector3.new(s.X, g + 4, s.Z) + Vector3.new(math.cos(b), 0, math.sin(b)) * 40, nil) then clear = false break end
				end
				if clear then openSpot = Vector3.new(s.X, g, s.Z) break end
			end
		end
		if openSpot then break end
	end
	if openSpot then
		for i, d in { Vector3.zAxis, Vector3.xAxis } do scenario("open" .. i, openSpot, d, true) end
		hudMeasure("hud-open", openSpot, Vector3.zAxis)
		hudMeasure("hud-open-x", openSpot, Vector3.xAxis)
	else
		row("open ground: none found within 400 studs of the start (not asserted)")
	end

	-- wall categories, found by name among what has streamed in; each visited place is streamed first
	local places: { Vector3 } = { home }
	local zones = workspace:FindFirstChild("Zones")
	if zones then
		for _, z in zones:GetChildren() do
			local ok, cf = pcall(function() return (z :: Model):GetPivot() end)
			if ok then table.insert(places, cf.Position) end
		end
	end
	local plots = workspace:FindFirstChild("Plots")
	if plots then
		for i, pl in plots:GetChildren() do
			if i <= 2 then local ok, cf = pcall(function() return (pl :: Model):GetPivot() end) if ok then table.insert(places, cf.Position) end end
		end
	end
	local CATS = { lane = "wall", fence = "fence", tower = "tower", gate = "gate", room = "room" }
	local done: { [string]: number } = {}
	for _, at in places do
		visit(at)
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") and isWall(d) and d.Size.Y >= 1.5 then
				local nm = d:GetFullName():lower()
				for cat, pat in CATS do
					if (done[cat] or 0) < 3 and nm:find(pat, 1, true) and (d.Position - at).Magnitude < 400 then
						local c = d.CFrame
						-- a face of this part: the horizontal side nearest the player's start, then 2 studs off it
						local spot, n = nearFace(Vector3.new(d.Position.X, d.Position.Y - d.Size.Y / 2, d.Position.Z) + Vector3.new(0, 1, 0) + (c.RightVector * (d.Size.X / 2 + 4)), d)
						if spot and n then
							done[cat] = (done[cat] or 0) + 1
							runWallSpot(("%s%d(%s)"):format(cat, done[cat], d.Name), spot, n)
						end
					end
				end
			end
		end
	end
	for cat in CATS do if not done[cat] then row("category " .. cat .. ": no wall found by name (not asserted; the orchestrator names one)") end end

	-- the right and the left lane wall, and a corner, from the start of the lane: nearest faces by raycast
	visit(home)
	local g = groundAt(home.X, home.Y, home.Z, nil)
	if g then
		local base = Vector3.new(home.X, g, home.Z)
		local s1, n1 = nearFace(base, nil)
		if s1 and n1 then
			runWallSpot("nearest-wall", s1, n1)
			-- the opposite wall: from 2 studs off the first face, the wall across
			local s2, n2 = nearFace(s1 + n1 * 12, nil)
			if s2 and n2 then runWallSpot("opposite-wall", s2, n2) end
			-- corner: slide along the first wall until a second wall is within 2 studs of the spot
			local t = n1:Cross(Vector3.yAxis).Unit
			local found = false
			for _, sgn in { 1, -1 } do
				for step = 2, 120, 2 do
					local p = s1 + t * sgn * step
					local pg = standOn(p)
					if pg and wallOnSegment(pg + Vector3.new(0, 4, 0), pg + Vector3.new(0, 4, 0) + t * sgn * 2.5, nil) then
						check(true, "corner located " .. step .. " studs along the wall")
						found = true
						runWallSpot("corner", pg, n1)
						break
					end
				end
				if found then break end
			end
			if not found then row("corner: none within 120 studs of the nearest wall (not asserted)") end
		else
			row("nearest-wall: no wall within 60 studs of the start (not asserted)")
		end
	end
	local rootNow = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rootNow then rootNow.Anchored = false end
	row(("SUMMARY pass %d fail %d"):format(pass, fail))
end
task.spawn(function()
	local ok, err = pcall(run)
	if not ok then row("ERROR " .. tostring(err)) row(("SUMMARY pass %d fail %d (stopped by the error)"):format(pass, fail + 1)) end
end)
