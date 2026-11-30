if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SetupPets (M3-F9-5): builds the clean pet templates the client clones from, ReplicatedStorage.PetTemplates.<Skins.<skin>.Models.pets[id].model>,
-- from the imported meshes in ServerStorage.PetScratch (M3-F9-3, team/verification/m3-f9-pet-import.md). Nothing is placed in the world: the
-- client (Controllers/Pets) clones a template per shown or standing pet.
--   * Source: PetScratch child whose name starts with the pet id (a Model or Folder; the groups are found by name below it).
--     Groups = the keys of Models.pets[id].groups (brickbrawl), also checked against the keys of studio/data/<id>.groups.lua.
--   * Pivots come from the groups data at run time (offset from the model pivot = the middle of the feet / the base). Model pivot = the
--     feet: Body.PivotOffset. SigFlame shares Sig's pivot (the data file lists the flame's pivot like Sig's).
--   * Joints (as the bosses, M1-09): one flat Motor6D per non-root group under Body (Part0 Body, C0 = pivot in Body frame, C1 = pivot in the
--     group frame, identity rotation, Transform identity = rest). Body anchored, the rest unanchored, massless, no collision, no query.
--   * Textured MeshParts: Color white, SmoothPlastic, Reflectance 0 (the boss Color fix); TextureID = Models.pets[id].textureId (each pet's own
--     atlas copy from the importer's upload). Neon (Material Neon, Color stays white: the atlas carries the colour) on pet_zoom.SigFlame and
--     pet_focus.Sig only; faces never.
--   * ReplicatedStorage replicates whole at join, so no streaming mode is needed (it applies to Workspace models); each template is tiny.
-- Re-runnable: replaces PetTemplates. Needs src/ synced first (Models.pets).
--   require(game.ServerStorage.DevSync:Clone()).run("SetupPets.lua")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NEON = { pet_zoom = { SigFlame = true }, pet_focus = { Sig = true } } -- structure, not skin: which group glows

local fails = 0
local LOG = {}
local function say(l) print(l); table.insert(LOG, l) end
local function check(label, ok, extra)
	say(("SetupPets: %s %s%s"):format(ok and "PASS" or "FAIL", label, extra and (" (" .. extra .. ")") or ""))
	if not ok then fails += 1 end
end

local skinMod = ReplicatedStorage:FindFirstChild("Skins") and ReplicatedStorage.Skins:FindFirstChild("brickbrawl") and ReplicatedStorage.Skins.brickbrawl:FindFirstChild("Models")
local okM, M = pcall(function() return require(skinMod) end)
if not (okM and type(M) == "table" and type(M.pets) == "table") then
	check("Skins/brickbrawl/Models.pets loadable (sync src/ first)", false, tostring(M))
	error("SetupPets: stopped (sync src/ first)", 0)
end

local scratch = ServerStorage:FindFirstChild("PetScratch")
if not scratch then
	check("ServerStorage.PetScratch exists (M3-F9-3 import)", false)
	error("SetupPets: stopped (no PetScratch)", 0)
end

local old = ReplicatedStorage:FindFirstChild("PetTemplates")
if old then old:Destroy() end
local out = Instance.new("Folder"); out.Name = "PetTemplates"

local ids = {}
for id in pairs(M.pets) do table.insert(ids, id) end
table.sort(ids)

local function findGroup(src, g)
	local p = src:FindFirstChild(g, true)
	if p and p:IsA("BasePart") then return p end
	return nil
end

local function setup(ID)
	local row = M.pets[ID]
	local tag = ID .. " "
	local GROUPS = {}
	for g in pairs(row.groups) do table.insert(GROUPS, g) end
	table.sort(GROUPS, function(a, b) if a == "Body" then return true elseif b == "Body" then return false end return a < b end)

	local data = HttpService:JSONDecode(HttpService:GetAsync("http://127.0.0.1:34874/studio/data/" .. ID .. ".groups.lua", true):match("%-%-%[==%[(.*)%]==%]"))
	local pivots, same, n = {}, true, 0
	for _, g in ipairs(GROUPS) do
		local d = data.groups[g]
		pivots[g] = d and Vector3.new(table.unpack(d.pivot_studs_roblox_offset_from_model_pivot)) or nil
		if not pivots[g] then same = false end
	end
	for _ in pairs(data.groups) do n += 1 end
	check(tag .. "groups.lua groups are exactly " .. table.concat(GROUPS, ", "), same and n == #GROUPS)

	local src
	for _, d in ipairs(scratch:GetChildren()) do
		if d.Name:sub(1, #ID) == ID and (d:IsA("Model") or d:IsA("Folder")) and not d.Name:find("_olduser", 1, true) then -- M6: the user-owned copies sit beside the group-owned imports as <name>_olduser
			local all = true
			for _, g in ipairs(GROUPS) do if not findGroup(d, g) then all = false end end
			if all then src = d break end
		end
	end
	if not src then check(tag .. "imported meshes in PetScratch with groups " .. table.concat(GROUPS, ", "), false); return end
	say("SetupPets: INFO " .. tag .. "source " .. src:GetFullName())

	local srcBody = findGroup(src, "Body")
	local lowY = math.huge
	for _, g in ipairs(GROUPS) do
		local p = findGroup(src, g)
		local cf, sz = p.CFrame, p.Size
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz2 = -1, 1, 2 do
			lowY = math.min(lowY, cf:PointToWorldSpace(Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)).Y)
		end end end
	end
	local bp = srcBody:GetPivot().Position
	local feet = Vector3.new(bp.X, lowY, bp.Z)
	local F = CFrame.new(feet) * srcBody.CFrame.Rotation

	local model = Instance.new("Model")
	model.Name = row.model
	local parts = {}
	for _, g in ipairs(GROUPS) do
		local p = findGroup(src, g):Clone()
		for _, c in ipairs(p:GetChildren()) do c:Destroy() end
		p.CFrame = F:ToObjectSpace(findGroup(src, g).CFrame)
		p.PivotOffset = CFrame.identity
		p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.Massless = true; p.CastShadow = false
		if p:IsA("MeshPart") then
			p.TextureID = "rbxassetid://" .. tostring(row.textureId)
			p.Color = Color3.new(1, 1, 1)
			p.Material = (NEON[ID] and NEON[ID][g]) and Enum.Material.Neon or Enum.Material.SmoothPlastic
			p.Reflectance = 0
		end
		p.Parent = model
		parts[g] = p
	end
	local body = parts.Body
	body.Anchored = true
	body.PivotOffset = CFrame.new(body.CFrame:PointToObjectSpace(Vector3.zero)) -- the feet (model-space origin)
	model.PrimaryPart = body

	local rotOk = true
	for _, g in ipairs(GROUPS) do
		if g ~= "Body" then
			local pw = pivots[g]
			local m = Instance.new("Motor6D")
			m.Name = g; m.Part0 = body; m.Part1 = parts[g]
			m.C0 = body.CFrame:ToObjectSpace(CFrame.new(pw))
			m.C1 = parts[g].CFrame:ToObjectSpace(CFrame.new(pw))
			m.Parent = body
			if not (m.C0.Rotation:FuzzyEq(CFrame.identity, 1e-4) and m.C1.Rotation:FuzzyEq(CFrame.identity, 1e-4)) then rotOk = false end
			check(tag .. "rest pose of " .. g, (body.CFrame * m.C0 * m.C1:Inverse()):FuzzyEq(parts[g].CFrame, 1e-4))
		end
	end
	check(tag .. "joints have identity rotation in C0 and C1", rotOk)

	model:SetAttribute("PetId", ID)
	model.Parent = out

	-- checks on the result
	local joints = 0
	for _, g in ipairs(GROUPS) do if g ~= "Body" and body:FindFirstChild(g) and body[g]:IsA("Motor6D") then joints += 1 end end
	check(tag .. (#GROUPS - 1) .. " Motor6Ds under Body named after their group", joints == #GROUPS - 1 and #body:GetChildren() == #GROUPS - 1)
	local unanch = true
	for g, p in pairs(parts) do if g ~= "Body" and (p.Anchored or not p.Massless or p.CanCollide or p.CanQuery) then unanch = false end end
	check(tag .. "PrimaryPart = Body, anchored; the others unanchored, massless, no collision, no query", model.PrimaryPart == body and body.Anchored and not body.CanCollide and unanch)
	local lowest, highest = math.huge, -math.huge
	for _, p in pairs(parts) do
		local cf, sz = p.CFrame, p.Size
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz2 = -1, 1, 2 do
			local y = cf:PointToWorldSpace(Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)).Y
			lowest = math.min(lowest, y); highest = math.max(highest, y)
		end end end
	end
	check(tag .. "model origin is the feet (lowest corner within 0.05 studs of y 0)", math.abs(lowest) < 0.05, ("lowest %.3f, height %.2f"):format(lowest, highest - lowest))
	local _, bsz = model:GetBoundingBox()
	say(("SetupPets: INFO %sbounding box %.2f x %.2f x %.2f studs"):format(tag, bsz.X, bsz.Y, bsz.Z))
	local want = data.size_studs_roblox_xyz
	if want then
		local off = math.max(math.abs(bsz.X - want[1]), math.abs(bsz.Y - want[2]), math.abs(bsz.Z - want[3]))
		check(tag .. "size within 0.5 studs of the look file", off <= 0.5, ("max diff %.2f"):format(off))
	end
	local neonOk = true
	for g, p in pairs(parts) do
		local should = NEON[ID] and NEON[ID][g] or false
		if (p.Material == Enum.Material.Neon) ~= should then neonOk = false end
		if p:IsA("MeshPart") and (p.Color ~= Color3.new(1, 1, 1) or p.TextureID == "" or p.MeshId == "") then neonOk = false end
	end
	check(tag .. "Neon only on the named group; every MeshPart white with a texture and a mesh", neonOk)
	for _, g in ipairs(GROUPS) do
		local p = parts[g]
		if p:IsA("MeshPart") then
			say(("SetupPets: MESHID %s%s %s"):format(tag, g, p.MeshId))
			check(tag .. g .. " mesh is the skin row's id", p.MeshId:find(tostring(row.groups[g]), 1, true) ~= nil)
		end
	end
end

for _, ID in ipairs(ids) do
	local ok, err = pcall(setup, ID)
	if not ok then check(ID .. " setup ran without error", false, tostring(err)) end
end
out.Parent = ReplicatedStorage
local count = #out:GetChildren()
check("PetTemplates holds one template per skin row (" .. #ids .. ")", count == #ids, count .. " built")
say("SetupPets: " .. (fails == 0 and "PASS" or "FAIL") .. " (" .. fails .. " failures)")
ServerStorage:SetAttribute("SetupPetsLog", table.concat(LOG, "\n"):sub(1, 15000))
