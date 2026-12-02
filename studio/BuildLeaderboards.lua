if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LB-W (builder-leaderboards, 2026-12-01; the manager: "now lets add 3 different leaderboards ... time played, most power, and most cash
-- earned. this week."; then, on seeing the first build: "put the leaderboards in place of these 'shops'. and make them smaller. not super tall."):
-- the three weekly leaderboard boards, stall-sized, standing where the yard's market stalls stood.
-- Builds Workspace.Leaderboards (a Model, StreamingMode Atomic) and nothing else; it removes its own previous build first, so it can run on an
-- empty place or again. BuildHub / BuildPlots never destroy this folder (BuildHub destroys workspace.Hub and workspace.Baseplate only).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildLeaderboards.lua")
-- The spots (LB-W-7): the hub's stalls were 12 x 8 at X 104, 164, 296 and 236 (Z 218..226, backs to the front wall, counters facing -Z, the
-- yard). BuildHub no longer builds stalls 1 (X 104), 2 (X 164) and 4 (X 236); the boards take those spots, left to right: TIME PLAYED at X 104,
-- MOST POWER at X 164, MOST CASH EARNED at X 236, BOSSES CAPTURED at X 296 (LB-W-10). This script also removes the old stall instances from a place that
-- still has them (Hub.Fill.Stalls children S1_*, S2_*, S4_*).
-- One board (x = the stall's min X): rails X x+1..x+2 and x+10..x+11 (Z 219..222, Y 0..12: kerb white to Y 10, the board's colour Y 10..12),
-- an ink sill X x+2..x+10 (Z 219..222, Y 0..1), the face X x+2..x+10, Z 220..221, Y 1..12 (8 x 11, panel grey), looking -Z toward the yard.
-- The SurfaceGui is the client's (Controllers/Leaderboards). Total height 12. Colours are tokens only.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local skins = RS:FindFirstChild("Skins")
local brick = skins and skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens")) then
	error("BuildLeaderboards: ReplicatedStorage.Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0)
end
local Tokens = require(brick.Tokens)
local C = Tokens.colors
local function loadLib(name)
	local m = Instance.new("ModuleScript")
	m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook = loadLib("StudLook")
local WK = loadLib("WallKit")
local K = WK.kit(StudLook, CollectionService)

local fails = 0
local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local function check(label, ok, detail)
	log(("BuildLeaderboards: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end

local STALL_X = { time = 104, power = 164, cash = 236, bosses = 296 } -- the replaced stalls' min X (Z 218..226); left to right: time, power | track | cash, bosses

local function main()
	local old = workspace:FindFirstChild("Leaderboards")
	if old then old:Destroy() end

	-- ---- the replaced stalls leave the place (BuildHub no longer builds them) ----
	local removed = 0
	local stalls = workspace:FindFirstChild("Hub") and workspace.Hub:FindFirstChild("Fill") and workspace.Hub.Fill:FindFirstChild("Stalls")
	if stalls then
		for _, c in ipairs(stalls:GetChildren()) do
			if c.Name:match("^S[1-4]_") then c:Destroy(); removed += 1 end
		end
	end
	log(("BuildLeaderboards: removed %d old stall instances (S1_ to S4_)"):format(removed))
	local left = {}
	if stalls then for _, c in ipairs(stalls:GetChildren()) do left[c.Name:match("^(S%d)_") or "?"] = true end end
	check("no stall is left in Hub.Fill.Stalls", next(left) == nil)

	-- ---- are the three spots free? (before anything is placed): no part above the floor inside each footprint ----
	for key, x in pairs(STALL_X) do
		local hits = workspace:GetPartBoundsInBox(CFrame.new(x + 6, 10, 220.5), Vector3.new(9.8, 20, 2.8), OverlapParams.new())
		local blockers = {}
		for _, p in ipairs(hits) do
			if p.Position.Y + p.Size.Y / 2 > 0.5 then table.insert(blockers, p:GetFullName()) end -- floor, track and paths are 0.2 or lower
		end
		check(("the %s spot X %d..%d, Z 219..222 holds no existing part above the floor"):format(key, x + 1, x + 11), #blockers == 0, table.concat(blockers, ", "))
	end

	local M = Instance.new("Model")
	M.Name = "Leaderboards"
	M.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	M:SetAttribute("Spots", "stall spots X 104 (time), 164 (power), 236 (cash), Z 218..226; stall 3 (X 296) kept")
	M.Parent = workspace
	local mk = K.mk
	local function solid(p) p:SetAttribute("Solid", true) end

	local boards = {
		{ key = "time", col = C.plateBlue },
		{ key = "power", col = C.hussRed },
		{ key = "cash", col = C.cashGreen },
		{ key = "bosses", col = C.tier[4] },
	}
	for _, b in ipairs(boards) do
		local x = STALL_X[b.key]
		local k = b.key
		for side, rx in ipairs({ x + 1, x + 10 }) do
			solid(mk(M, ("Rail%d_%s"):format(side, k), rx, 219, rx + 1, 222, 0, 10, C.kerbWhite))
			solid(mk(M, ("RailTop%d_%s"):format(side, k), rx, 219, rx + 1, 222, 10, 2, b.col))
		end
		solid(mk(M, "Sill_" .. k, x + 2, 219, x + 10, 222, 0, 1, C.ink))
		local face = mk(M, "Face_" .. k, x + 2, 220, x + 10, 221, 1, 11, C.panelGrey, { stud = { smooth = true }, nocollide = true, noshadow = true })
		CollectionService:AddTag(face, "HFB_Leaderboard")
		face:SetAttribute("Board", k)
		face:SetAttribute("Face", "Front") -- the -Z side, toward the yard, like the stalls' counters
		face:SetAttribute("StudsW", 8)
		face:SetAttribute("StudsH", 11)
	end
	local n, nsolid = 0, 0
	for _, d in ipairs(M:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanTouch = false
			d.CanCollide = d:GetAttribute("Solid") == true
			n += 1
			if d.CanCollide then nsolid += 1 end
		end
	end
	check(("4 face parts tagged HFB_Leaderboard (Board time / power / cash / bosses), Face = Front, %d parts all anchored, %d solid (rails, rail tops, sills), faces not solid"):format(n, nsolid),
		#CollectionService:GetTagged("HFB_Leaderboard") == 4 and M.Face_time:GetAttribute("Board") == "time" and M.Face_power:GetAttribute("Board") == "power"
		and M.Face_cash:GetAttribute("Board") == "cash" and M.Face_bosses:GetAttribute("Board") == "bosses" and n == 24 and nsolid == 20 and not M.Face_time.CanCollide)
	check("faces are 8 x 11 x 1, the model is 12 tall", M.Face_cash.Size == Vector3.new(8, 11, 1) and math.abs(M:GetExtentsSize().Y - 12) < 1e-3, tostring(M:GetExtentsSize()))
	local sa = StudLook.audit(M, { smoothNames = { Face_time = true, Face_power = true, Face_cash = true, Face_bosses = true } })
	check("stud audit: no part breaks the recipe, no fractional sizes", #sa.bad == 0 and #sa.fractional == 0, ("bad %d, fractional %d"):format(#sa.bad, #sa.fractional))

	-- ---- z-fighting: whole Workspace, same plane + same facing + overlapping area (the standing rule) ----
	local zf, nboxes, nskip = WK.zfight(0.1)
	local mine = 0
	for _, pr in ipairs(zf) do
		if pr[1]:IsDescendantOf(M) or pr[2]:IsDescendantOf(M) then
			mine += 1
			log(("BuildLeaderboards: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3]))
		end
	end
	check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs involving the boards (%d elsewhere in the place)"):format(nboxes, nskip, mine, #zf - mine), mine == 0)

	-- ---- clearance: nothing of the way is under the boards ----
	local bad = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsDescendantOf(M) and (CollectionService:HasTag(d, "HFB_PlotEntrance") or CollectionService:HasTag(d, "HFB_NameBoard") or d.Name == "Track") then
			for _, x in pairs(STALL_X) do
				local p, s = d.Position, d.Size
				if math.min(p.X + s.X / 2, x + 11) - math.max(p.X - s.X / 2, x + 1) > 0.01 and math.min(p.Z + s.Z / 2, 222) - math.max(p.Z - s.Z / 2, 219) > 0.01 then
					table.insert(bad, d:GetFullName())
				end
			end
		end
	end
	check("no plot entrance, name board or track piece overlaps a board (the track is X 188..224; the boards are at X 105..115, 165..175, 237..247, 297..307)", #bad == 0, table.concat(bad, ", "))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	print("BuildLeaderboards: ERROR " .. tostring(err))
	error("BuildLeaderboards failed: " .. tostring(err), 0)
end
log(("BuildLeaderboards: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
workspace:SetAttribute("HFB_BuildLeaderboardsLog", table.concat(lines, "\n"))
