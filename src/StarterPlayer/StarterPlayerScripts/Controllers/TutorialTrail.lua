--!nonstrict
-- Controllers/TutorialTrail: the tutorial's way-markers on the ground (TUT-ZONE1, 2026-12-01; the Explore funnel: the biggest early quit was
-- T5 "goToBoss", 4 players, with T1 walkToBag and T8 carryHome next). A row of flat voxel dashes (an ink slab under a yellow one, the arrow's
-- yellow) laid along the REAL walkable route from the player to the world step's target, a window of MAX_AHEAD studs ahead of the player, with
-- a bright wave that marches toward the target. The route is the client's own PathfindingService path (it goes through the gate opening and the
-- plot driveways); when that fails it falls back to the straight line, bent through the zone 1 gate when the target is on the other side of it.
-- It is re-laid from where the player stands every RECALC_S while they or the target moved, so a player who wanders is led back. The dashes are fixed
-- on the route (counted back from the target), begin FIRST_STUDS ahead of the player's place on it, never within CLEAR_STUDS of them, flat on
-- solid ground (the character, the carried boss and effects are not ground), all one yellow (2026-12-02 fix: extra and white slabs round the player).
-- TEMPORARY: only the tutorial's world steps set it (Controllers/Tutorial); it is gone with the step. It is not a permanent floor arrow (the
-- manager's G1/G2 dislike of the lane chevrons does not apply: nothing of this stays in the world).
-- World-label rule: real parts in studs, never a BillboardGui (they shrink with distance like the world). Display only; nothing here decides.
--   Trail.set{ key, pos = () -> Vector3?, drop? (studs from pos down to the ground), stop? (studs short of the target) }
--   Trail.clear()      Trail.pulse()      Trail.snapshot()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)

local Trail = {}

local spec = nil -- the current aim: { key, pos, drop, stop }
local folder: Folder? = nil
local pool: { { ink: Part, tip: Part } } = {}
local conn = nil
local acc = math.huge
local pathPts: { Vector3 } = {} -- the route from the origin it was computed at (ground points)
local pathKind = "none" -- nav | line | none
local pathOrigin: Vector3? = nil
local pathDest: Vector3? = nil
local lastCompute = -math.huge
local computing = false
local computeId = 0
local shown = 0
local pulseUntil = 0
local lastDest: Vector3? = nil
local t0 = os.clock()
local KitM = nil

local function cfg()
	return Config.Tutorial.TRAIL
end

local function reducedMotion(): boolean
	if KitM == nil then
		local ok, k = pcall(function()
			return require(script.Parent.Parent.Ui.Kit)
		end)
		KitM = if ok then k else false
	end
	return KitM ~= false and type(KitM.reduced) == "function" and KitM.reduced() == true
end

local function rootPos(): Vector3?
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp and hrp:IsA("BasePart") and hrp.Position or nil
end

local function ensureFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	table.clear(pool) -- parts of a destroyed folder are gone with it
	local f = Instance.new("Folder")
	f.Name = "HFB_TutorialTrail"
	f.Parent = workspace
	folder = f
	return f
end

local function newMarker()
	local C = Skin.Tokens.colors
	local function slab(name: string, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		return p
	end
	return { ink = slab("Ink", C.ink), tip = slab("Tip", C.arrowYellow) }
end

local function rayParams(): RaycastParams
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local list = {}
	if folder then
		table.insert(list, folder)
	end
	-- every character (mine, the carried boss on my head is a copy in HFB_ClientFx, other players' carries) is never ground
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then
			table.insert(list, pl.Character)
		end
	end
	for _, name in ipairs({ "HFB_FirstArrow", "HFB_ClientFx" }) do -- stream-ok: client-made folders (arrow, boss copies, effects), re-read on every ray
		local a = workspace:FindFirstChild(name)
		if a then
			table.insert(list, a)
		end
	end
	rp.FilterDescendantsInstances = list
	return rp
end

-- the ground height under (x, z) near a known height. Only a solid, flat-topped, opaque hit close to that height counts (a curb edge, a wall
-- top, a pad rim, a boss or an invisible blocker is not ground); otherwise the route's own height is used, so a dash is flat and never lifted.
local function groundY(rp: RaycastParams, x: number, z: number, near: number): number
	local hit = workspace:Raycast(Vector3.new(x, near + 4, z), Vector3.new(0, -10, 0), rp)
	if
		hit
		and hit.Instance
		and hit.Instance.CanCollide
		and hit.Instance.Transparency < 0.99
		and hit.Normal.Y >= 0.97
		and math.abs(hit.Position.Y - near) <= 1.2
	then
		return hit.Position.Y
	end
	return near
end

-- the zone 1 gate on the lane (structure: Config.Zones.LANE and gateZ), flat on the ground
local function gatePoint(y: number): Vector3
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local p = Vector3.new(lane.origin.X, 0, lane.origin.Z) + axis * Config.Zones.gateZ(1)
	return Vector3.new(p.X, y, p.Z)
end

-- the straight way, bent through the gate when the lane's first gate lies between the two points
local function linePoints(a: Vector3, b: Vector3): { Vector3 }
	local lane = Config.Zones.LANE
	local g = gatePoint(a.Y)
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local sa, sb, sg = a:Dot(axis), b:Dot(axis), g:Dot(axis)
	local pts = { a }
	if (sa < sg - 2 and sb > sg + 2) or (sb < sg - 2 and sa > sg + 2) then
		local before = g - axis * 10
		local after = g + axis * 10
		if sa < sg then
			table.insert(pts, Vector3.new(before.X, a.Y, before.Z))
			table.insert(pts, Vector3.new(after.X, b.Y, after.Z))
		else
			table.insert(pts, Vector3.new(after.X, a.Y, after.Z))
			table.insert(pts, Vector3.new(before.X, b.Y, before.Z))
		end
	end
	table.insert(pts, b)
	return pts
end

local function requestPath(origin: Vector3, dest: Vector3)
	if computing then
		return
	end
	computing = true
	lastCompute = os.clock()
	computeId += 1
	local id = computeId
	local keyAtStart = spec and spec.key
	task.spawn(function()
		local C = cfg()
		local pts: { Vector3 }? = nil
		local function try(d: Vector3): boolean
			local path = PathfindingService:CreatePath({
				AgentRadius = C.AGENT_RADIUS,
				AgentHeight = C.AGENT_HEIGHT,
				AgentCanJump = true,
				WaypointSpacing = C.WAYPOINT_SPACING,
			})
			local ok = pcall(function()
				path:ComputeAsync(origin, d)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				local list = {}
				for _, w in ipairs(path:GetWaypoints()) do
					table.insert(list, w.Position)
				end
				if #list >= 2 then
					pts = list
					return true
				end
			end
			return false
		end
		local ok1 = try(dest)
		if not ok1 then
			-- a target inside a model or a wall: aim a little short of it, on the player's side
			local back = origin - dest
			back = Vector3.new(back.X, 0, back.Z)
			if back.Magnitude > C.NAV_RETRY_BACK + 1 then
				try(dest + back.Unit * C.NAV_RETRY_BACK)
			end
		end
		computing = false
		if id ~= computeId or not spec or spec.key ~= keyAtStart then
			return
		end
		if pts then
			pathPts, pathKind = pts, "nav"
			-- the last leg to the real target (the retry stopped short of it)
			local last = pts[#pts]
			if (last - dest).Magnitude > 1 then
				table.insert(pathPts, dest)
			end
		else
			pathPts, pathKind = linePoints(origin, dest), "line"
		end
		pathOrigin, pathDest = origin, dest
	end)
end

local function hideAll()
	for _, m in ipairs(pool) do
		m.ink.Parent = nil
		m.tip.Parent = nil
	end
	shown = 0
end

local function frame(dt: number)
	if not spec then
		return
	end
	local C = cfg()
	acc += dt
	if acc < C.UPDATE_S then
		return
	end
	acc = 0
	local me = rootPos()
	local ok, raw = pcall(spec.pos)
	local target = if ok and typeof(raw) == "Vector3" then raw else nil
	if not me or not target then
		hideAll()
		return
	end
	local dest = Vector3.new(target.X, target.Y - (spec.drop or 0), target.Z)
	lastDest = dest
	local rp = rayParams()
	-- the player's own ground (the root floats HipHeight above it)
	local mine = Vector3.new(me.X, groundY(rp, me.X, me.Z, me.Y - 3), me.Z)
	-- (re)lay the route: first time, or the player or the target moved a lot since, at most every RECALC_S
	local now = os.clock()
	local need = pathOrigin == nil
	if not need and now - lastCompute >= C.RECALC_S then
		need = (mine - pathOrigin :: Vector3).Magnitude > C.RECALC_MOVE_STUDS or (dest - pathDest :: Vector3).Magnitude > C.RECALC_TARGET_STUDS
	end
	if need and not computing then
		requestPath(mine, dest)
	end
	local pts = pathPts
	if pathOrigin == nil or #pts < 2 then
		-- nothing computed yet: the straight line, so the first frame is never empty
		pts = linePoints(mine, dest)
	end
	-- cumulative lengths of the WHOLE route (dashes are fixed on it by their distance from the target, so they do not slide as the player walks)
	local cum = { 0 }
	for i = 2, #pts do
		cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	local total = cum[#pts]
	-- the player's place ON the route: the nearest point of it (flat); a later segment wins a tie, so a route that doubles back is not read backwards
	local s0, bestD = 0, math.huge
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local len2 = ab:Dot(ab)
		local t = if len2 > 1e-6 then math.clamp(Vector3.new(mine.X - a.X, 0, mine.Z - a.Z):Dot(ab) / len2, 0, 1) else 0
		local d = Vector3.new(a.X + ab.X * t - mine.X, 0, a.Z + ab.Z * t - mine.Z).Magnitude
		if d <= bestD + 0.25 then
			bestD = math.min(bestD, d)
			s0 = cum[i] + (cum[i + 1] - cum[i]) * t
		end
	end
	local stop = spec.stop or C.STOP_STUDS
	local sEnd = total - stop -- the last dash
	local sFirst = s0 + C.FIRST_STUDS -- never nearer than this along the route (so none under or beside the player)
	local sLast = math.min(sEnd, s0 + C.MAX_AHEAD)
	if sLast < sFirst then
		hideAll()
		return
	end
	-- dash distances: sEnd, sEnd - SPACING, ... (anchored to the target), those inside [sFirst, sLast], laid from the nearest to the farthest
	local ds = {}
	local first = sEnd - math.floor((sEnd - sFirst) / C.SPACING) * C.SPACING
	local d = first
	while d <= sLast + 1e-3 and #ds < C.MAX_MARKERS do
		table.insert(ds, d)
		d += C.SPACING
	end
	local f = ensureFolder()
	local lit = now < pulseUntil
	local still = reducedMotion()
	local speed = if lit then C.WAVE_SPEED * 2 else C.WAVE_SPEED
	local count = 0
	local seg = 1
	for _, dd in ipairs(ds) do
		while seg < #pts - 1 and cum[seg + 1] < dd do
			seg += 1
		end
		local a, b = pts[seg], pts[seg + 1]
		local len = cum[seg + 1] - cum[seg]
		local u = if len > 1e-3 then (dd - cum[seg]) / len else 0
		local pos = a:Lerp(b, math.clamp(u, 0, 1))
		-- a dash never lies at the player's own spot (a route that bends back past them): skipped, not moved
		if Vector3.new(pos.X - me.X, 0, pos.Z - me.Z).Magnitude >= C.CLEAR_STUDS then
			local dir = b - a
			local flatDir = Vector3.new(dir.X, 0, dir.Z)
			flatDir = if flatDir.Magnitude > 1e-3 then flatDir.Unit else Vector3.new(0, 0, 1)
			count += 1
			local m = pool[count]
			if not m then
				m = newMarker()
				pool[count] = m
			end
			local y = groundY(rp, pos.X, pos.Z, pos.Y)
			-- the wave: dashes near the wave's front grow a little; it moves toward the target. One colour: the yellow, always, flat.
			local wave = false
			if not still then
				local phase = (dd - (now - t0) * speed) % C.WAVE_PERIOD
				wave = phase < C.WAVE_LEN
			end
			local grow = if wave or lit then C.WAVE_GROW else 1
			local cf = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X, y, pos.Z) + flatDir)
			m.ink.Size = Vector3.new(C.INK[1] * grow, C.INK[2], C.INK[3] * grow)
			m.ink.CFrame = cf * CFrame.new(0, C.INK_Y, 0)
			m.tip.Size = Vector3.new(C.TIP[1] * grow, C.TIP[2], C.TIP[3] * grow)
			m.tip.CFrame = cf * CFrame.new(0, C.TIP_Y, 0)
			m.tip.Color = Skin.Tokens.colors.arrowYellow
			m.ink.Parent, m.tip.Parent = f, f
		end
	end
	for i = count + 1, #pool do
		pool[i].ink.Parent = nil
		pool[i].tip.Parent = nil
	end
	shown = count
end

function Trail.set(s)
	assert(type(s) == "table" and type(s.pos) == "function" and type(s.key) == "string", "Trail.set{ key, pos }")
	if spec and spec.key == s.key then
		spec = s -- same target: keep the route
		return
	end
	spec = s
	pathPts, pathKind, pathOrigin, pathDest = {}, "none", nil, nil
	computeId += 1
	computing = false
	acc = math.huge
	if not conn then
		conn = RunService.Heartbeat:Connect(frame)
	end
end

function Trail.clear()
	if not spec and not conn then
		return
	end
	spec = nil
	pathPts, pathKind, pathOrigin, pathDest = {}, "none", nil, nil
	computeId += 1
	computing = false
	hideAll()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
		table.clear(pool)
	end
end

-- the no-progress flash: every dash goes white and the wave runs twice as fast for a moment
function Trail.pulse()
	pulseUntil = os.clock() + cfg().PULSE_S
end

function Trail.snapshot()
	return {
		key = spec and spec.key,
		shown = shown,
		kind = pathKind,
		points = #pathPts,
		computing = computing,
		dest = lastDest,
		origin = pathOrigin,
		route = table.clone(pathPts),
		folder = folder ~= nil and folder.Parent ~= nil,
	}
end

return Trail
