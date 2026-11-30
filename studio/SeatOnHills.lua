if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SeatOnHills (the manager, 2026-11-30: "trees and stuff on the 'hills' look like they're floating ... lower them").
-- The builds stand a hill's tree / cactus / palm / pine / crystal on the hill's NOMINAL top (its bounding box), but Hill_Mound is a rounded
-- mesh whose surface under the prop is several studs lower, so the prop hung in the air. This pass measures the real surface and lowers each
-- prop until its whole base is SINK studs inside the hill. It only ever lowers, and a second run moves nothing.
-- Run after BuildSky.lua and after any BuildZone<n>.lua:   require(game.ServerStorage.DevSync:Clone()).run("SeatOnHills.lua")
-- How the surface is read: a throwaway clone of the hill with CollisionFidelity = PreciseConvexDecomposition (plugin-only property) is ray cast
-- from above at the prop base's centre and four points round it; the lowest hit is the surface the base must reach.
local SINK = 0.6 -- studs of the base inside the hill
local fails, moved, seen = 0, 0, 0
local function check(l, ok, x) print(("SeatOnHills: %s %s%s"):format(ok and "PASS" or "FAIL", l, x and (" (" .. x .. ")") or "")) if not ok then fails += 1 end end
local function isHillName(n) return n:match("^Hill%d+[LR]?$") ~= nil or n:match("^Mid%d+$") ~= nil end

local hills = {}
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("MeshPart") and isHillName(d.Name) then table.insert(hills, d) end
end
local scratch = Instance.new("Folder") scratch.Name = "HFB_SeatScratch" scratch.Parent = workspace
local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include

local function prefixOf(name) return name:match("^(.*)_[^_]+$") or name end
local report = {}
for _, h in ipairs(hills) do
	local top = h.Position.Y + h.Size.Y / 2
	-- the props on this hill: parts of the same parent whose centre is over the hill's middle and whose base is near its nominal top
	local groups = {}
	for _, p in ipairs(h.Parent:GetChildren()) do
		if p:IsA("BasePart") and p ~= h and not isHillName(p.Name) then
			local l = h.CFrame:PointToObjectSpace(p.Position)
			local bot = p.Position.Y - p.Size.Y / 2
			if math.abs(l.X) < h.Size.X * 0.4 and math.abs(l.Z) < h.Size.Z * 0.4 and bot > top - 20 and bot < top + 8 then
				groups[prefixOf(p.Name)] = true
			end
		end
	end
	if next(groups) then
		local c = h:Clone()
		c.Anchored = true c.CanQuery = true c.CanCollide = false
		c.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
		c.Parent = scratch
		task.wait(1.0) -- the precise collision of a freshly imported mesh is not ready after 0.3 s (4 of 5 rays hit on kit_e, 2026-11-30)
		rp.FilterDescendantsInstances = { c }
		for pre in pairs(groups) do
			local parts, base = {}, nil
			for _, p in ipairs(h.Parent:GetChildren()) do
				if p:IsA("BasePart") and p ~= h and not isHillName(p.Name) and prefixOf(p.Name) == pre then
					table.insert(parts, p)
					if not base or (p.Position.Y - p.Size.Y / 2) < (base.Position.Y - base.Size.Y / 2) then base = p end
				end
			end
			seen += 1
			local bot = base.Position.Y - base.Size.Y / 2
			local rx, rz = math.min(base.Size.X, 8) * 0.4, math.min(base.Size.Z, 8) * 0.4
			local low, hits = math.huge, 0
			for _, o in ipairs({ Vector3.new(0, 0, 0), Vector3.new(rx, 0, rz), Vector3.new(-rx, 0, rz), Vector3.new(rx, 0, -rz), Vector3.new(-rx, 0, -rz) }) do
				local from = Vector3.new(base.Position.X, top + 30, base.Position.Z) + o
				local r = workspace:Raycast(from, Vector3.new(0, -(h.Size.Y + 60), 0), rp)
				if not r then task.wait(0.5) r = workspace:Raycast(from, Vector3.new(0, -(h.Size.Y + 60), 0), rp) end
				if r then hits += 1 low = math.min(low, r.Position.Y) end
			end
			if hits < 3 then -- kit_e hills have hidden faces removed, so the precise collision has a gap under one corner sample; three of five is enough to read the top
				check(("%s.%s: the surface was read under the whole base"):format(h.Parent.Name, pre), false, hits .. " of 5 rays hit, 3 needed")
			else
				local dy = (low - SINK) - bot
				if dy < -0.05 then
					for _, p in ipairs(parts) do p.CFrame = p.CFrame + Vector3.new(0, dy, 0) end
					moved += 1
				end
				table.insert(report, ("%s.%s %s: base was %.2f over the surface, lowered %.2f"):format(h.Parent.Parent and h.Parent.Parent.Parent and h.Parent.Parent.Parent.Name or "?", h.Parent.Name, pre, bot - low, math.min(dy, 0)))
				local nb = base.Position.Y - base.Size.Y / 2
				if nb > low - SINK + 0.06 then check(pre .. " base inside the hill", false, ("%.2f over"):format(nb - low)) end
			end
		end
		c:Destroy()
	end
end
scratch:Destroy()
for _, l in ipairs(report) do print("SeatOnHills: " .. l) end
check(("every prop on a hill has its whole base inside the hill (%d hills, %d props, %d lowered this run)"):format(#hills, seen, moved), fails == 0 and seen > 0)
print(("SeatOnHills: %d failed"):format(fails))
