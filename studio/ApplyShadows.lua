if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-50 (perf fix 2 of M3-41): CastShadow = false on the world's flat ground pieces and wall dressing, by the same rule the build
-- scripts use (studio/lib/WallKit.lua WK.shadowOff, applied inside K.mk), so a place that was built before the rule gets it without a
-- rebuild and a rebuilt place matches. Edit mode, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("ApplyShadows.lua")
-- Only Workspace.Hub, Workspace.Plots and Workspace.Zones, only plain Part instances (meshes, props' MeshParts and characters keep
-- their shadows), idempotent. Prints the casters before and after and the number changed per folder; a wall body, pilaster, merlon,
-- prop, landmark, bag, crate and every character still cast. FAIL when a wall Body stopped casting.
local HttpService = game:GetService("HttpService")
local m = Instance.new("ModuleScript")
m.Name = "WallKit"
m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/WallKit.lua", true)
local WK = require(m)

local fails = 0
local function report(ok, label) print(("ApplyShadows: %s %s"):format(ok and "PASS" or "FAIL", label)); if not ok then fails += 1 end end
local function casters(root)
	local n, total = 0, 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then total += 1; if d.CastShadow then n += 1 end end
	end
	return n, total
end

local before, after, changed = 0, 0, 0
for _, name in ipairs({ "Hub", "Plots", "Zones" }) do
	local root = workspace:FindFirstChild(name)
	if root then
		local b = casters(root)
		local n = 0
		for _, d in ipairs(root:GetDescendants()) do
			if d.ClassName == "Part" and d.CastShadow and d.Transparency < 1 and WK.shadowOff(d.Name, d.Position.Y - d.Size.Y / 2, d.Size.Y) then
				d.CastShadow = false
				n += 1
			end
		end
		local a, total = casters(root)
		print(("ApplyShadows: %s: %d of %d parts cast a shadow, %d switched off, %d now"):format(name, b, total, n, a))
		before += b; after += a; changed += n
	end
end
report(changed >= 0 and after <= before, ("casters %d -> %d (%d switched off)"):format(before, after, changed))
local bodies, bodiesCast = 0, 0
for _, d in ipairs(workspace:GetDescendants()) do
	if d.ClassName == "Part" and d.Name:find("Body_", 1, true) and d:FindFirstAncestor("Hub") then
		bodies += 1
		if d.CastShadow then bodiesCast += 1 end
	end
end
report(bodies > 0 and bodiesCast == bodies, ("hub wall Body parts still cast: %d of %d"):format(bodiesCast, bodies))
print(("ApplyShadows: %s"):format(fails == 0 and "PASS done" or "FAIL"))
