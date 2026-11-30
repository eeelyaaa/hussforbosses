if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SeatOnHills (the manager, 2026-11-30: "trees and stuff on the 'hills' look like they're floating ... lower them").
-- M6-HP-1 (builder-m6hills, 2026-11-30): the hills are stepped Block Parts now (FillKit F.stepHill: a Folder with HFB_StepHill, its top tier HFB_HillTop,
-- flat, centred on the box, at the box top). So no ray cast on meshes: a prop stands right when its lowest part's base is SINK_MIN..SINK_MAX studs inside
-- the top tier and its centre is over that tier. This pass moves each prop group (parts of the hill folder's parent, named <prefix>_<part>, standing over
-- the top tier) up or down by whole amounts so its base is SINK studs inside, only when it is outside the window; a second run moves nothing.
-- Run after BuildSky.lua and after any BuildZone<n>.lua:   require(game.ServerStorage.DevSync:Clone()).run("SeatOnHills.lua")
local SINK, SINK_MIN, SINK_MAX = 0.5, 0.3, 0.7 -- studs of the base inside the top tier
local fails, moved, seen, hillsN = 0, 0, 0, 0
local function check(l, ok, x) print(("SeatOnHills: %s %s%s"):format(ok and "PASS" or "FAIL", l, x and (" (" .. x .. ")") or "")) if not ok then fails += 1 end end
local function prefixOf(name) return name:match("^(.*)_[^_]+$") or name end

local report = {}
for _, h in ipairs(workspace:GetDescendants()) do
	if h:IsA("Folder") and h:GetAttribute("HFB_StepHill") ~= nil and h.Parent then
		local topP
		for _, c in ipairs(h:GetChildren()) do if c:IsA("BasePart") and c:GetAttribute("HFB_HillTop") then topP = c end end
		if topP then
			hillsN += 1
			local top = topP.Position.Y + topP.Size.Y / 2
			local x0, x1 = topP.Position.X - topP.Size.X / 2, topP.Position.X + topP.Size.X / 2
			local z0, z1 = topP.Position.Z - topP.Size.Z / 2, topP.Position.Z + topP.Size.Z / 2
			-- the props on this hill: parts beside the hill folder whose centre is over the top tier and whose base is near its top
			local groups = {}
			for _, p in ipairs(h.Parent:GetChildren()) do
				if p:IsA("BasePart") then
					local bot = p.Position.Y - p.Size.Y / 2
					if p.Position.X > x0 and p.Position.X < x1 and p.Position.Z > z0 and p.Position.Z < z1 and bot > top - 20 and bot < top + 8 then
						groups[prefixOf(p.Name)] = true
					end
				end
			end
			for pre in pairs(groups) do
				local parts, base = {}, nil
				for _, p in ipairs(h.Parent:GetChildren()) do
					if p:IsA("BasePart") and prefixOf(p.Name) == pre then
						table.insert(parts, p)
						if not base or (p.Position.Y - p.Size.Y / 2) < (base.Position.Y - base.Size.Y / 2) then base = p end
					end
				end
				seen += 1
				local bot = base.Position.Y - base.Size.Y / 2
				local depth = top - bot
				if depth < SINK_MIN - 1e-3 or depth > SINK_MAX + 1e-3 then
					local dy = (top - SINK) - bot
					for _, p in ipairs(parts) do p.CFrame = p.CFrame + Vector3.new(0, dy, 0) end
					moved += 1
					table.insert(report, ("%s/%s %s: base was %.2f inside the top tier, moved %+.2f"):format(h.Parent.Name, h.Name, pre, depth, dy))
				end
				local nb = base.Position.Y - base.Size.Y / 2
				local over = base.Position.X > x0 and base.Position.X < x1 and base.Position.Z > z0 and base.Position.Z < z1
				if not (top - nb >= SINK_MIN - 1e-3 and top - nb <= SINK_MAX + 1e-3 and over) then
					check(("%s.%s %s: base %.2f inside the flat top (%.1f..%.1f), centre over it"):format(h.Parent.Name, h.Name, pre, top - nb, SINK_MIN, SINK_MAX), false)
				end
			end
		end
	end
end
for _, l in ipairs(report) do print("SeatOnHills: " .. l) end
check(("every prop on a stepped hill has its base %.1f..%.1f studs inside the flat top tier, centred over it (%d hills, %d props, %d moved this run)"):format(SINK_MIN, SINK_MAX, hillsN, seen, moved), fails == 0 and seen > 0)
print(("SeatOnHills: %d failed"):format(fails))
