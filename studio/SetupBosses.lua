if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- SetupBosses (M1-12 frog, extended M2-25): builds every boss that has imported meshes into Boss_<id> on its zone's Fixed pad.
--   z1_t1 Chomp Frog (squat stomper: Body Head Sig FistL FistR), z2_t2 Snap Scorpion and z5_t5 Ember Drake (tailed striker: Body Head FistL FistR
--   TailA TailB), z3_t3 Bit Shark (rearing swayer: Body Upper Head FistL FistR), z4_t4 Frost Byte and z6_t6 Star Golem (biped bruiser: Body Head FistL
--   FistR, + Sig on the golem), z1_t0 Bag Brute (M5-B-2: the punching-bag boss, a swayer with a chain stub: Body Upper Head Sig FistL FistR). Each group list is checked against the keys of studio/data/<id>.groups.lua (a copy of assets-src/models/<id>.groups.json;
--   refresh with `python tools/sync_group_data.py`).
--   * Source: BossScratch.<id>_atlas (the main session's import). Only z1_t1 falls back to part-built stand-ins; an M2 boss with no import FAILs.
--   * Pivots come from the groups data at run time; none is written here. Model pivot = the middle of the feet = the Body pivot horizontally, the lowest
--     point of all groups vertically.
--   * Joints (M1-09): one flat Motor6D per non-root group under Body (Part0 Body, C0 = pivot in Body frame, C1 = pivot in the group frame, identity
--     rotation, Transform identity = rest). Flat is what Shared/Moves/_geo.lua and _lib `expand` expect: TailB rides TailA and Head/fists ride Upper by
--     computing, not by nesting Motor6Ds. Body anchored, the rest unanchored, massless, no collision; Body.PivotOffset = the feet.
--   * Textured MeshParts: Color white, SmoothPlastic, Reflectance 0 (M1-17); TextureID = Models.lua creatures.<id>.textureId (the shared owned atlas),
--     replacing the importer's own copy.
--   * M3-F1-2 (TEAM CALL M3-R1): after the six, builds ServerStorage.BossStandIns.Boss_<id> for the standIn rows (scaled clones, H = the tier's); none are left since M6-CR-S3 / M75-SETUP.
--   * M75-SETUP (W2): the eleven M7.5 creatures (Zone 7's ten z7_t1..t6, z7_t1b..t4b, and the red panda sp_scrap) are real rows and are built like batches A to C:
--     BossScratch.<id>_atlas (+ <id>_neon for z7_t3b, z7_t4b, z7_t5, z7_t6), pivots from studio/data/<id>.groups.lua. sp_scrap sits on Z1's Fixed pad like the giant and is HELD OUT of
--     Workspace by Systems/FlagWorld.applyTemplates while RED_PANDA is off (its Config.Specials row names the flag). Zone 7 has no pad (its world is ServerStorage.FlagWorld.ZONE7):
--     its ten templates are built into ServerStorage.FlagWorld.ZONE7.Z7Templates (a Folder tagged HFB_BossPad, so no client draws them), which FlagWorld parents into Workspace only
--     while ZONE7 is on; with the flag off no zone 7 template exists in Workspace, ReplicatedStorage or anything a client can reach. Feet on the floor (Y 0), each template alone.
-- Re-runnable: replaces the boss on each pad. Needs BuildSlice.lua and BuildStrip.lua first.
--   require(game.ServerStorage.DevSync:Clone()).run("SetupBosses.lua")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BOSSES = { -- id, zone, body type, tier height H, groups (Body is the root)
	{ id = "z1_t1", zone = 1, bt = 2, H = 4,    groups = { "Body", "Head", "Sig", "FistL", "FistR" } },
	{ id = "z2_t2", zone = 2, bt = 3, H = 5.3,  groups = { "Body", "Head", "FistL", "FistR", "TailA", "TailB" } },
	{ id = "z3_t3", zone = 3, bt = 5, H = 6.8,  groups = { "Body", "Upper", "Head", "FistL", "FistR" } },
	{ id = "z4_t4", zone = 4, bt = 1, H = 8.3,  groups = { "Body", "Head", "FistL", "FistR" } },
	{ id = "z5_t5", zone = 5, bt = 3, H = 10.9, groups = { "Body", "Head", "FistL", "FistR", "TailA", "TailB" } },
	{ id = "z6_t6", zone = 6, bt = 1, H = 14,   groups = { "Body", "Head", "FistL", "FistR", "Sig" } },
	-- M5-B-2 (G8): the punching-bag boss, zone 1's second anchor. Same Fixed pad (and BossAnchor) as the Chomp Frog: the pad is only the template's
	-- home (retired, never drawn), models are told apart by name and CreatureId. Sig rides Head, Head and the fists ride Upper (Moves/_geo z1_t0).
	{ id = "z1_t0", zone = 1, bt = 5, H = 4.05, groups = { "Body", "Upper", "Head", "Sig", "FistL", "FistR" } },
}
local fails = 0
local LOG = {} -- also left in ServerStorage attribute SetupBossesLog (the console buffer truncates a run this long); read it, then clear it
local function say(l) print(l); table.insert(LOG, l) end
local function check(label, ok, extra)
	say(("SetupBosses: %s %s%s"):format(ok and "PASS" or "FAIL", label, extra and (" (" .. extra .. ")") or ""))
	if not ok then fails += 1 end
end

local Z7_HOME = "Z7Templates" -- M75-SETUP: ServerStorage.FlagWorld.ZONE7.<Z7_HOME>, the ten zone 7 templates (no zone 7 pad exists)
local skinTex, skinGroups, skinRows, skinAurora, skinEye = {}, {}, {}, {}, {}
do
	local mod = ReplicatedStorage:FindFirstChild("Skins") and ReplicatedStorage.Skins:FindFirstChild("brickbrawl") and ReplicatedStorage.Skins.brickbrawl:FindFirstChild("Models")
	local ok, M = pcall(function() return require(mod) end)
	if ok and type(M) == "table" then
		for id, c in pairs(M.creatures) do skinTex[id] = c.textureId; skinGroups[id] = c.groups; skinRows[id] = c end
		-- M6-CR-S2: the aurora band colours (Aurora Owl's untextured wing tips start in them)
		local okE, E = pcall(function() return require(ReplicatedStorage.Skins.brickbrawl.Effects) end)
		if okE and type(E) == "table" and E.creatureFx then
			for id, row in pairs(E.creatureFx) do if row.aurora then skinAurora[id] = row.aurora end end
			-- M7 W3: the giant's eye colour (its Body_Neon is untextured, in this colour)
			for id, row in pairs(E.creatureFx) do if row.eye then skinEye[id] = row.eye end end
			-- M6-CR-S3: Cinder Newt's fuse pieces (untextured like the owl's bands) start dim: every numbered piece takes the row's `fuse` dim colour
			for id, row in pairs(E.creatureFx) do
				if row.fuse and not row.aurora then
					local dim = row.fuse[#row.fuse]
					skinAurora[id] = setmetatable({}, { __index = function() return dim end })
				end
			end
		end
	else
		say("SetupBosses: INFO Skins/brickbrawl/Models not loadable (sync src/ first); using the importer's textures")
	end
end

-- M6-CR-S1: every OTHER real row of the skin (standIn == false: batch A, the day-7 special, and later batches once their rows are real) is built the same way:
-- zone from the id (the special sits on zone 1's pad), body type and height from the row, groups = the row's keys (Body first), `neon` = the row's neon
-- pieces (a separate `<Group>_Neon` MeshPart from BossScratch.<id>_neon, welded to its group). Data: studio/data/<id>.groups.lua (tools/sync_group_data.py).
do
	local known = {}
	for _, B in ipairs(BOSSES) do known[B.id] = true end
	local extra = {}
	for id, row in pairs(skinRows) do
		if row.standIn == false and not known[id] then table.insert(extra, id) end
	end
	table.sort(extra)
	for _, id in ipairs(extra) do
		local row = skinRows[id]
		local groups = {}
		for g in pairs(row.groups) do if g ~= "Body" then table.insert(groups, g) end end
		table.sort(groups)
		table.insert(groups, 1, "Body")
		table.insert(BOSSES, { id = id, zone = tonumber(id:match("^z(%d+)_")) or 1, bt = row.bodyType, H = row.heightStuds, groups = groups, neon = row.neon })
	end
end

local scratch = ServerStorage:FindFirstChild("BossScratch")
if not scratch then scratch = Instance.new("Folder"); scratch.Name = "BossScratch"; scratch.Parent = ServerStorage end

-- M75-SETUP: zone 7's template home and each id's spot on it (a 5 x 2 grid in the room, 14 studs apart, on the floor top). Returns holder, anchor position, or nil + why.
local Z7_IDS = { "z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6" }
local function z7Home(id)
	local ZC = require(ReplicatedStorage.Shared.Config.Zones)
	if workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7") then
		return nil, "Workspace.FlagWorld.ZONE7 exists (ZONE7 is shown): turn the flag hook off first; zone 7 templates are built in ServerStorage"
	end
	local root = ServerStorage:FindFirstChild("FlagWorld")
	if not root then root = Instance.new("Folder"); root.Name = "FlagWorld"; root.Parent = ServerStorage end
	local fw = root:FindFirstChild("ZONE7")
	if not fw then fw = Instance.new("Folder"); fw.Name = "ZONE7"; fw.Parent = root end
	local home = fw:FindFirstChild(Z7_HOME)
	if not home then
		home = Instance.new("Folder"); home.Name = Z7_HOME; home.Parent = fw
		home:SetAttribute("PadId", "z7_templates"); home:SetAttribute("ZoneId", 7); home:SetAttribute("Kind", "templates")
		CollectionService:AddTag(home, "HFB_BossPad") -- a "pad": BossVisuals.padHide never draws what is inside, BossFx.onPad gives it no aura
	end
	local at = table.find(Z7_IDS, id)
	if not at then return nil, id .. " is not a zone 7 id" end
	local col, row = (at - 1) % 5, (at - 1) // 5
	local LANE_X = ZC.LANE.origin.X -- the lane centre (206)
	return home, Vector3.new(LANE_X + (col - 2) * 14, ZC.M5.FALLBACK_AREA.GROUND_Y, ZC.gateZ(7) + 90 + row * 24)
end

local function setup(B)
	local ID, MODEL_NAME, GROUPS = B.id, "Boss_" .. B.id, B.groups
	local tag = ID .. " "
	local data = HttpService:JSONDecode(HttpService:GetAsync("http://127.0.0.1:34874/studio/data/" .. ID .. ".groups.lua", true):match("%-%-%[==%[(.*)%]==%]"))
	local pivots = {}
	for _, g in ipairs(GROUPS) do
		local d = data.groups[g]
		pivots[g] = d and Vector3.new(table.unpack(d.pivot_studs_roblox_offset_from_model_pivot)) or nil
	end
	do
		local n, same = 0, true
		for k in pairs(data.groups) do n += 1; if not pivots[k] then same = false end end
		check(tag .. "groups.json groups are exactly " .. table.concat(GROUPS, ", "), same and n == #GROUPS)
	end

	local Fixed, anchor
	if B.zone == 7 then
		local home, pos = z7Home(ID)
		check(tag .. "zone 7 template home ServerStorage.FlagWorld.ZONE7." .. Z7_HOME .. " ready", home ~= nil, home == nil and tostring(pos) or nil)
		if not home then return end
		Fixed, anchor = home, { Position = pos }
	else
		local padsF = workspace.Zones:FindFirstChild("Z" .. B.zone) and workspace.Zones["Z" .. B.zone].Pads
		Fixed = padsF and padsF:FindFirstChild("Fixed")
		anchor = Fixed and Fixed:FindFirstChild("BossAnchor")
		check(tag .. "Z" .. B.zone .. " Fixed.BossAnchor exists (BuildSlice/BuildStrip first)", anchor ~= nil)
		if not anchor then return end
	end

	local function hasAll(c)
		for _, g in ipairs(GROUPS) do
			local p = c:FindFirstChild(g)
			if not (p and p:IsA("BasePart")) then return false end
		end
		return true
	end
	local src, standIn
	-- M75-SETUP: the exact import name first (z7_t1 is a prefix of z7_t1b_atlas; hasAll tells them apart too, but an exact match needs no luck)
	local exact = scratch:FindFirstChild(ID .. "_atlas")
	if exact and (exact:IsA("Model") or exact:IsA("Folder")) and hasAll(exact) then src = exact end
	for _, d in ipairs(src and {} or scratch:GetChildren()) do
		if (d:IsA("Model") or d:IsA("Folder")) and hasAll(d) and d:GetAttribute("StandIn") ~= true and (d.Name:sub(1, #ID) == ID) and not d.Name:find("_olduser", 1, true) then src = d break end
	end
	if not src and ID == "z1_t1" then
		for _, d in ipairs(scratch:GetChildren()) do
			if (d:IsA("Model") or d:IsA("Folder")) and hasAll(d) and d:GetAttribute("StandIn") ~= true and d.Name ~= "gloves_atlas" and not d.Name:match("^z[2-6]_") and not d.Name:match("^z1_t0") then src = d break end
		end
	end
	if not src and ID == "z1_t1" then
		local old = scratch:FindFirstChild(ID .. "_standin")
		if old then old:Destroy() end
		local m = Instance.new("Model"); m.Name = ID .. "_standin"; m:SetAttribute("StandIn", true)
		local function box(name, size, centre, col)
			local p = Instance.new("Part"); p.Name = name; p.Size = size; p.CFrame = CFrame.new(centre)
			p.Color = col; p.Material = Enum.Material.SmoothPlastic; p.Anchored = true; p.Parent = m
			return p
		end
		local green, dark = Color3.fromRGB(95, 160, 60), Color3.fromRGB(70, 125, 45)
		local body = box("Body", Vector3.new(6, 2.4, 3.2), Vector3.new(10, 6.2, 10), green)
		body.PivotOffset = CFrame.new(0, -1.2, 0)
		local f = Vector3.new(10, 5, 10)
		box("Head", Vector3.new(6, 1.6, 2.6), f + Vector3.new(0, 2.4, 0), green)
		box("Sig", Vector3.new(5, 0.8, 2.2), f + Vector3.new(0, 1.8, -0.6), Color3.fromRGB(225, 110, 150))
		box("FistL", Vector3.new(1.4, 1.4, 1.4), f + Vector3.new(-2.2, 1.7, -0.4), dark)
		box("FistR", Vector3.new(1.4, 1.4, 1.4), f + Vector3.new(2.2, 1.7, -0.4), dark)
		m.Parent = scratch
		src, standIn = m, true
	end
	if not src then say("SetupBosses: INFO " .. ID .. " has no imported meshes in BossScratch; skipped"); fails += 1; check(tag .. "imported meshes present", false); return end
	say("SetupBosses: INFO " .. tag .. "source " .. src:GetFullName() .. (standIn and " (STAND-IN parts)" or " (imported meshes)"))
	check(tag .. "source has the groups as BaseParts", hasAll(src))

	local old = Fixed:FindFirstChild(MODEL_NAME)
	if old then old:Destroy() end
	local oldB = Fixed:FindFirstChild("Boss")
	if oldB then oldB:Destroy() end

	local srcBody = src.Body
	local lowY = math.huge
	for _, g in ipairs(GROUPS) do
		local p = src[g]
		local cf, sz = p.CFrame, p.Size
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz2 = -1, 1, 2 do
			lowY = math.min(lowY, cf:PointToWorldSpace(Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)).Y)
		end end end
	end
	local bp = srcBody:GetPivot().Position
	local feet = Vector3.new(bp.X, lowY, bp.Z)
	say(("SetupBosses: INFO %sfeet at (%.3f, %.3f, %.3f); Body pivot y %.3f"):format(tag, feet.X, feet.Y, feet.Z, bp.Y))
	local F = CFrame.new(feet) * srcBody.CFrame.Rotation

	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	local parts = {}
	for _, g in ipairs(GROUPS) do
		local p = src[g]:Clone()
		p.CFrame = F:ToObjectSpace(src[g].CFrame)
		p.PivotOffset = CFrame.identity
		p.Anchored = false; p.CanCollide = false; p.CanTouch = false; p.Massless = true
		if p:IsA("MeshPart") and (p.TextureID ~= "" or skinTex[ID]) then -- M75-SETUP: also when the importer left no texture: the row's atlas is set, Color white
			if skinTex[ID] then p.TextureID = "rbxassetid://" .. tostring(skinTex[ID]) end
			p.Color = Color3.new(1, 1, 1)
			p.Material = Enum.Material.SmoothPlastic
			p.Reflectance = 0
		end
		p.Parent = model
		parts[g] = p
	end
	local body = parts.Body
	body.Anchored = true
	body.PivotOffset = CFrame.new(body.CFrame:PointToObjectSpace(Vector3.zero))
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
	check(tag .. "joints have identity rotation in C0 and C1 (M1-09)", rotOk)

	-- M7 W3 (the giant has no Head mesh: its face is on the Body): the client's template capture (Controllers/BossVisuals `complete`) and BossMoves' streaming
	-- wait both need a part named Head under a joint, so an EMPTY Head is added: a 0.2 stud invisible part on the face step, jointed like any group. No move keys it.
	local nExtra = 0
	if ID == "sp_giant" and not parts.Head then
		local pw = Vector3.new(0, 12, -6.8) -- the face step's centre (Roblox offsets from the feet; Controllers/Giant's stand-in rig has the same Head)
		local h = Instance.new("Part")
		h.Name = "Head"; h.Size = Vector3.new(0.2, 0.2, 0.2); h.Transparency = 1
		h.CFrame = CFrame.new(pw); h.PivotOffset = CFrame.identity
		h.Anchored = false; h.CanCollide = false; h.CanTouch = false; h.CanQuery = false; h.Massless = true; h.CastShadow = false
		h.Parent = model
		local m = Instance.new("Motor6D")
		m.Name = "Head"; m.Part0 = body; m.Part1 = h
		m.C0 = body.CFrame:ToObjectSpace(CFrame.new(pw)); m.C1 = CFrame.identity
		m.Parent = body
		nExtra = 1
		check(tag .. "empty Head joint added (rest pose)", (body.CFrame * m.C0 * m.C1:Inverse()):FuzzyEq(h.CFrame, 1e-4))
	end

	-- M6-CR-S1: the Neon pieces. Each `<Group>_Neon` of BossScratch.<id>_neon becomes a child of the model welded to its group (WeldConstraint, no collision,
	-- massless, Material Neon, white with the row's atlas), so it turns with the group. It is not a group (no joint, BossMoves never touches it).
	local nNeon = 0
	if B.neon then
		local nsrc
		for _, d in ipairs(scratch:GetChildren()) do
			if (d:IsA("Model") or d:IsA("Folder")) and d.Name:sub(1, #ID + 5) == ID .. "_neon" and not d.Name:find("_olduser", 1, true) then nsrc = d break end
		end
		check(tag .. "BossScratch." .. ID .. "_neon exists", nsrc ~= nil)
		for key, meshId in pairs(B.neon) do
			-- M6-CR-S2: a neon key is a group (its piece is `<Group>_Neon`) or a piece name `<Group>_Neon<n>` (Aurora Owl's wing-tip bands, welded to WingL / WingR)
			local pieceName = key:find("_Neon", 1, true) and key or (key .. "_Neon")
			local g = pieceName:match("^(%w-)_Neon")
			local np = nsrc and nsrc:FindFirstChild(pieceName, true)
			if not (np and np:IsA("BasePart") and parts[g]) then
				check(tag .. pieceName .. " piece found and its group exists", false)
			else
				local c = np:Clone()
				for _, ch in ipairs(c:GetChildren()) do ch:Destroy() end
				c.Name = pieceName
				-- M6-G1: each FBX import lands at its own stacked height (same X/Z, the file origin = the model's pivot), so the neon piece is
				-- placed by its offset from ITS import's pivot, carried onto the atlas import's pivot (F:ToObjectSpace(np.CFrame) put it 20-40
				-- studs off its group: Boss_z2_t6's Sig_Neon 37 studs under the floor)
				local srcPivot = if src:IsA("Model") then src:GetPivot() else srcBody.CFrame
				local nPivot = if nsrc:IsA("Model") then nsrc:GetPivot() else CFrame.identity
				local world = srcPivot * nPivot:ToObjectSpace(np.CFrame)
				c.CFrame = F:ToObjectSpace(world)
				local gcf = src[g].CFrame
				local rel = gcf:PointToObjectSpace(world.Position)
				-- M6-CR-S2: the boxes TOUCH (within 0.6): a piece bigger than its group's own mesh (Glacier Mammoth's Neon tusks hang 1.5 studs out of the
				-- matte root rings of Sig) is still on it; a misplaced import is 20-40 studs off (F2)
				local half = src[g].Size / 2 + np.Size / 2 + Vector3.new(0.6, 0.6, 0.6)
				check(tag .. pieceName .. " sits on its group (its box touches " .. g .. "'s box, + 0.6)", math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z,
					("%.2f, %.2f, %.2f"):format(rel.X, rel.Y, rel.Z))
				c.PivotOffset = CFrame.identity
				c.Anchored = false; c.CanCollide = false; c.CanTouch = false; c.CanQuery = false; c.Massless = true; c.CastShadow = false
				-- M6-CR-S3: a numbered piece is untextured only on a row with band colours (the owl's aurora, the newt's fuse)
				local band = skinAurora[ID] and tonumber(pieceName:match("_Neon(%d)$")) or nil
				if c:IsA("MeshPart") then
					if skinEye[ID] and pieceName == "Body_Neon" then
						-- M7 W3: the giant's eyes are UNTEXTURED in the skin's eye colour (Effects.creatureFx.<id>.eye): Controllers/Giant takes them dark and lights them
						c.TextureID = ""
						c.Color = skinEye[ID]
					elseif band then
						-- M6-CR-S2: an aurora band is UNTEXTURED (BossFx steps its Color); it starts in its band's colour (the skin's Effects.creatureFx.<id>.aurora)
						c.TextureID = ""
						c.Color = (skinAurora[ID] and skinAurora[ID][band]) or Color3.new(1, 1, 1)
					else
						if skinTex[ID] then c.TextureID = "rbxassetid://" .. tostring(skinTex[ID]) end
						c.Color = Color3.new(1, 1, 1)
					end
					c.Material = Enum.Material.Neon
					c.Reflectance = 0
				end
				local w = Instance.new("WeldConstraint"); w.Name = "Weld"; w.Part0 = parts[g]; w.Part1 = c; w.Parent = c
				c.Parent = model
				nNeon += 1
				check(tag .. pieceName .. ": Neon material, welded to " .. g .. ", mesh is the row's neon id" .. (band and ", untextured, its band's colour" or ""),
					c.Material == Enum.Material.Neon and w.Part0 == parts[g] and c.MeshId:find(tostring(meshId), 1, true) ~= nil
					and (not band or (c.TextureID == "" and skinAurora[ID] ~= nil and c.Color == skinAurora[ID][band]))
					and (not (skinEye[ID] and pieceName == "Body_Neon") or (c.TextureID == "" and c.Color == skinEye[ID])))
			end
		end
		check(tag .. "all " .. (function() local n = 0 for _ in pairs(B.neon) do n += 1 end return n end)() .. " neon piece(s) welded", nNeon > 0)
	end

	model:SetAttribute("CreatureId", ID)
	model:SetAttribute("BodyType", B.bt)
	model:SetAttribute("H", B.H)
	CollectionService:AddTag(model, "HFB_Boss")
	-- M2-34: with StreamingEnabled the boss must arrive whole (BossMoves needs every group; BossVisuals clones these as the templates for every
	-- boss in the game, so they must be on the client wherever the player stands). Six small models: Persistent (TEAM CALL M2-34-1).
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = Fixed
	model:PivotTo(CFrame.new(anchor.Position))

	local names, ok = {}, true
	for _, c in ipairs(model:GetChildren()) do if c:IsA("BasePart") then names[c.Name] = true end end
	for _, g in ipairs(GROUPS) do if not names[g] then ok = false end end
	check(tag .. "model " .. MODEL_NAME .. " has exactly the groups " .. table.concat(GROUPS, ", "), ok and #model:GetChildren() == #GROUPS + nNeon + nExtra)
	local unanch = true
	for g, p in pairs(parts) do if g ~= "Body" and (p.Anchored or not p.Massless or p.CanCollide) then unanch = false end end
	check(tag .. "PrimaryPart = Body, anchored; the others unanchored, massless, no collision", model.PrimaryPart == body and body.Anchored and not body.CanCollide and unanch)
	local joints = 0
	for _, g in ipairs(GROUPS) do if g ~= "Body" and body:FindFirstChild(g) and body[g]:IsA("Motor6D") then joints += 1 end end
	check(tag .. (#GROUPS - 1) .. " Motor6Ds under Body named after their group", joints == #GROUPS - 1 and #body:GetChildren() == #GROUPS - 1 + nExtra)
	check(tag .. "model pivot is at BossAnchor", (model:GetPivot().Position - anchor.Position).Magnitude < 1e-3)
	check(tag .. "attributes CreatureId/BodyType/H and tag HFB_Boss", model:GetAttribute("CreatureId") == ID and model:GetAttribute("BodyType") == B.bt and model:GetAttribute("H") == B.H and CollectionService:HasTag(model, "HFB_Boss"))
	check(tag .. "ModelStreamingMode is Persistent (M2-34)", model.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
	local _, bsz = model:GetBoundingBox()
	local lowest = math.huge
	for _, p in pairs(parts) do
		local cf, sz = p.CFrame, p.Size
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz2 = -1, 1, 2 do
			lowest = math.min(lowest, cf:PointToWorldSpace(Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)).Y)
		end end end
	end
	if B.zone == 7 or ID == "sp_scrap" then -- M75-SETUP: the eleven: the built height stands within 15% of the row's H (the moves are fractions of H)
		check(tag .. "built height within 15% of H", math.abs(bsz.Y - B.H) <= 0.15 * B.H, ("%.2f vs H %s"):format(bsz.Y, tostring(B.H)))
	end
	say(("SetupBosses: INFO %sbounding box %.2f x %.2f x %.2f studs (H %s); lowest corner %.3f studs from the pad top; anchor y %.2f"):format(tag, bsz.X, bsz.Y, bsz.Z, tostring(B.H), lowest - anchor.Position.Y, anchor.Position.Y))
	check(tag .. "the feet stand on the pad (lowest corner within 0.05 studs of the BossAnchor)", math.abs(lowest - anchor.Position.Y) < 0.05)
	local tris = 0
	for _, g in ipairs(GROUPS) do
		local p = parts[g]
		if p:IsA("MeshPart") then say(("SetupBosses: MESHID %s%s %s"):format(tag, g, p.MeshId)) end
	end
	-- M5-B-2 (widened by M6-CR-S1 to every row but z1_t1, which was not re-imported): the boss is wired to its own import (the Skins Models row = the scratch
	-- meshes), white, textured, not a stand-in
	if ID ~= "z1_t1" then
		local wired, white, tex = true, true, true
		for _, g in ipairs(GROUPS) do
			local p = parts[g]
			local want = skinGroups[ID] and skinGroups[ID][g]
			if not (p:IsA("MeshPart") and want and p.MeshId:find(tostring(want), 1, true)) then wired = false end
			if p:IsA("MeshPart") and (p.Color ~= Color3.new(1, 1, 1) or p.Reflectance ~= 0) then white = false end
			if p:IsA("MeshPart") and skinTex[ID] and not p.TextureID:find(tostring(skinTex[ID]), 1, true) then tex = false end
		end
		check(tag .. "every group's MeshId is the Skins Models row's (the import is the wired one)", wired)
		check(tag .. "MeshParts are Color white (the importer grey is gone), Reflectance 0", white)
		check(tag .. "TextureID is the Models row's atlas", tex)
		check(tag .. "H attribute = Models heightStuds", model:GetAttribute("H") == (skinRows[ID] and skinRows[ID].heightStuds) and model:GetAttribute("BodyType") == (skinRows[ID] and skinRows[ID].bodyType))
	end
end

for _, B in ipairs(BOSSES) do
	local ok, err = pcall(setup, B)
	if not ok then check(B.id .. " setup ran without error", false, tostring(err)) end
end
-- M3-F1-2 (TEAM CALL M3-R1): the 30 stand-ins. Each standIn row of Skins/brickbrawl/Models.lua becomes a template ServerStorage.BossStandIns.Boss_<id>:
-- a clone of its zone's modelled boss (Boss_<baseId>, built above), ScaleTo(row.scale) about the feet, attributes CreatureId = the id, BodyType, H = the tier's
-- height (BossMoves reads H), StandIn = true, BaseId. Not tagged HFB_Boss (the tag is the pad's); the spawn path / client clone these. Re-runnable.
do
	local mod = ReplicatedStorage:FindFirstChild("Skins") and ReplicatedStorage.Skins:FindFirstChild("brickbrawl") and ReplicatedStorage.Skins.brickbrawl:FindFirstChild("Models")
	local okM, M = pcall(function() return require(mod) end)
	local old = ServerStorage:FindFirstChild("BossStandIns")
	if old then old:Destroy() end
	if not (okM and type(M) == "table") then
		check("stand-ins: Skins/brickbrawl/Models loadable (sync src/ first)", false)
	else
		local folder = Instance.new("Folder"); folder.Name = "BossStandIns"
		local built, ids = 0, {}
		for id, row in pairs(M.creatures) do if row.standIn == true then table.insert(ids, id) end end
		table.sort(ids)
		for _, id in ipairs(ids) do
			local row = M.creatures[id]
			local zoneOf = tonumber(row.baseId:match("^z(%d+)_"))
			local fixed = zoneOf and workspace.Zones:FindFirstChild("Z" .. zoneOf) and workspace.Zones["Z" .. zoneOf].Pads:FindFirstChild("Fixed")
			local base = fixed and fixed:FindFirstChild("Boss_" .. row.baseId)
			if not base then
				check("stand-in " .. id .. ": base Boss_" .. row.baseId .. " is on its Fixed pad", false)
			else
				local m = base:Clone()
				m.Name = "Boss_" .. id
				CollectionService:RemoveTag(m, "HFB_Boss")
				m:ScaleTo(row.scale)
				m:SetAttribute("CreatureId", id)
				m:SetAttribute("BaseId", row.baseId)
				m:SetAttribute("StandIn", true)
				m:SetAttribute("H", row.heightStuds)
				m.Parent = folder
				built += 1
				local _, bsz = m:GetBoundingBox()
				local baseSz = select(2, base:GetBoundingBox())
				check("stand-in " .. id .. ": scaled " .. ("%.3f"):format(row.scale) .. " of " .. row.baseId .. ", bounding height " .. ("%.2f"):format(bsz.Y) .. " = base " .. ("%.2f"):format(baseSz.Y) .. " x scale",
					math.abs(bsz.Y - baseSz.Y * row.scale) <= 0.02 * baseSz.Y * row.scale)
			end
		end
		folder.Parent = ServerStorage
		-- M6-CT-1: + one template per day-7 special still drawn as a stand-in (none since M6-CR-S1: sp_champ is a real row)
		local nSpecial = 0
		for _, sid in ipairs(ids) do if not sid:match("^z%d+_t%d+$") then nSpecial += 1 end end
		-- M6-CR-S1: batch A is real now, so the zone stand-ins are 36 minus the real zone rows (z<a>_t1..6): 20 with batch A, fewer as batches B and C land
		local realZone = 0
		for id, row in pairs(M.creatures) do if id:match("^z[1-6]_t[1-6]$") and row.standIn == false then realZone += 1 end end -- M75-SETUP: zones 1..6 only (zone 7's real rows are not stand-in material)
		check("stand-ins: " .. (36 - realZone) .. " zone templates (36 minus " .. realZone .. " real) + " .. nSpecial .. " special built in ServerStorage.BossStandIns", built == #ids and #ids - nSpecial == 36 - realZone and #ids - nSpecial == 0, built .. " built, " .. #ids .. " rows")
	end
end
say(("SetupBosses: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
ServerStorage:SetAttribute("SetupBossesLog", table.concat(LOG, string.char(10)))

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
