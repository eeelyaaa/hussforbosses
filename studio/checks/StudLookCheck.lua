if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-11 the stud-look count (team/requirements/m3-stud-look.md). Edit mode, studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/StudLookCheck.lua")
-- Every built Part in Hub / Plots / Zones / Sight / StudProof.Set_LEGACY is Plastic with Studs on its top and no variant (Block
-- parts) or carries the `Stud` variant (cylinders, MeshParts, unions); bosses and the review line's dummies are skipped (smooth list).
local StudLook = (function() local m = Instance.new("ModuleScript") m.Name = "StudLook"
	m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/StudLook.lua", true)
	return require(m) end)()
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	print(("%s StudLookCheck %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local function skipBoss(d)
	local m = d:FindFirstAncestorWhichIsA("Model")
	while m do
		if m:GetAttribute("CreatureId") ~= nil or m.Name:match("^Boss_") then return true end
		m = m:FindFirstAncestorWhichIsA("Model")
	end
	return false
end
local tot = { parts = 0, studded = 0, variantMesh = 0, bad = 0, fractional = 0 }
for _, n in ipairs({ "Hub", "Plots", "Zones", "Sight" }) do
	local r = workspace:FindFirstChild(n)
	if r then
		-- the smooth list as the builders make it (M3-12 hub Sign; BuildPlots NameBoard and BagSign; BuildZones' Neon LavaCore): M4-INT-1
		local a = StudLook.audit(r, { skip = skipBoss, smoothNames = { Sign = true, NameBoard = true, BagSign = true, LavaCore = true } })
		check(("%s: %d visible parts, %d studded Plastic, %d Stud-variant (cylinder/mesh), %d fractional-size, %d bad"):format(n, a.parts, a.studded, a.variantMesh, #a.fractional, #a.bad), #a.bad == 0)
		for i = 1, math.min(#a.bad, 5) do print("  bad:", a.bad[i]:GetFullName(), a.bad[i].Material.Name, a.bad[i].MaterialVariant, a.bad[i].TopSurface.Name) end
		tot.parts += a.parts tot.studded += a.studded tot.variantMesh += a.variantMesh tot.bad += #a.bad tot.fractional += #a.fractional
	else
		print("INFO StudLookCheck " .. n .. " not in the place")
	end
end
print(("INFO StudLookCheck totals: %d visible parts, %d studded Plastic Blocks/Wedges, %d Stud-variant, %d fractional top size"):format(tot.parts, tot.studded, tot.variantMesh, tot.fractional))
local mv = game:GetService("MaterialService"):FindFirstChild("Stud")
check("MaterialService.Stud still exists (for MeshParts / cylinders)", mv ~= nil)
local big = 0
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Part") and d.Transparency < 1 and math.max(d.Size.X, d.Size.Z) >= 200 then big += 1 print("INFO big slab", d:GetFullName(), d.Size) end
end
print(("%s StudLookCheck summary: %d fail(s)"):format(fails == 0 and "PASS" or "FAIL", fails))
