if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RelModelEdit (REL-MODEL-1, scripter-rejoin, 2026-12-01; team/verification/rejoin-model-bug.md). The manager: "her cinder newt became
-- a dragon, and other things were different models and colors from what she had actually fought and caught". EDIT MODE, studio lock
-- held, RIGHT AFTER A SYNC (the race rows need a fresh Controllers.BossVisuals: the sync swaps every module, so the first require is fresh):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/RelModelEdit.lua")
-- Rows:
--   W  every creature id (Ids.ALL_CREATURES): the world's Boss_<id> template exists, is tagged, carries its own CreatureId and BodyType,
--      and its Body mesh is the skin row's
--   R  the join race: with Ember Drake (z5_t5) and Flurry Fox (z4_t3) taken and Cinder Newt (z5_t1) / Frost Byte (z4_t4) NOT yet
--      arrived, BossVisuals.make draws NOTHING (old code: the nearest tier, the Drake / the Fox, the live bug), and the waiter
--      (V.onTemplate, Base's placed bosses) runs when the own model arrives, then make draws the own model
--   M4 every creature id: Kit.Portrait by Ids.portraitKey (every "box" picture: boss panel, cards, rewards, reveals) is its own model
--   M  every creature id: make (placed, carried, dropped, other players' carry, roamers: all go through makeModel) and portraitModel
--      draw the id's OWN Body mesh and BodyType, and Moves.warm(BodyType, id) builds (the live "Moves.tailed:131 index nil with 'A'"
--      for z4_t4 was a biped warmed as tailed: the Fox's BodyType on a Frost Byte clone)
--   M5 MOVES-TAILED-1: Moves corrects a caller's wrong body type to the creature's own (Moves.trueType), warms never throw; M5d
--      reproduces the live tailed:131 on the builder directly
-- Install / remove the client probe for the play check (checks/RelModel.lua, phase "a"):
--   Workspace.RelModelProbe = "install" (or "remove"), then run this script; the rows are skipped in that mode.
-- Before the fix (BossVisuals as of 2e7f340) rows R1, R2, R3 fail (R3 errors: no V.onTemplate). M passes on both (all templates present).
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts

local probeMode = workspace:GetAttribute("RelModelProbe")
if probeMode ~= nil then
	workspace:SetAttribute("RelModelProbe", nil)
	local e = RS:FindFirstChild("RelModelProbe") if e then e:Destroy() end
	local a = SPS:FindFirstChild("HFB_RelModelProbe") if a then a:Destroy() end
	if probeMode == "install" then
		local ev = Instance.new("RemoteEvent") ev.Name = "RelModelProbe" ev.Parent = RS
		local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/RelModel.client.lua", true)
		local ls = Instance.new("LocalScript") ls.Name = "HFB_RelModelProbe" ls.Source = text:sub(text:find("\n", 1, true) + 1) ls.Parent = SPS
		print("RelModelEdit: PASS probe installed (ReplicatedStorage.RelModelProbe, StarterPlayerScripts.HFB_RelModelProbe)")
	else
		print("RelModelEdit: PASS probe removed")
	end
else
	local Ids = require(RS.Shared.Ids)
	local Skin = require(RS.Shared.Skin)
	local Moves = require(RS.Shared.Moves)
	local V = require(SPS.Controllers.BossVisuals)
	local Kit = require(SPS.Ui.Kit)
	local pass, fail = 0, 0
	local function check(label, ok, detail)
		if ok then pass += 1 else fail += 1 end
		print(("RelModelEdit: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
	end
	local function world(id)
		for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
			if m:IsA("Model") and m:GetAttribute("CreatureId") == id and not m:IsDescendantOf(V.fx()) then return m end
		end
		return nil
	end
	local function bodyMesh(m)
		local b = m and m:FindFirstChild("Body", true)
		return b and b:IsA("MeshPart") and b.MeshId or nil
	end
	local function meshIs(m, id)
		local row = Skin.creature(id)
		local want = row and row.groups and row.groups.Body
		local got = bodyMesh(m)
		return want ~= nil and got ~= nil and got:match("%d+$") == tostring(want), ("%s want %s"):format(tostring(got), tostring(want))
	end
	local made = {}
	local function keep(m) if m then table.insert(made, m) end return m end

	-- R: the join race (first, on the fresh module: nothing captured yet)
	local hidden = {}
	local okR, errR = pcall(function()
		keep(V.make("z5_t5", 12)) -- Ember Drake arrived
		keep(V.make("z4_t3", 12)) -- Flurry Fox arrived
		for _, id in ipairs({ "z5_t1", "z4_t4" }) do
			if V._forgetTemplate then V._forgetTemplate(id) end -- (the fixed module; the old one has none: run it fresh, right after a sync)
			local w = world(id)
			if w then CollectionService:RemoveTag(w, "HFB_Boss"); hidden[id] = w end -- "not arrived yet" (restored below)
		end
		local n1 = V.make("z5_t1", 12)
		check("R1 Cinder Newt (z5_t1) not arrived, Ember Drake there: make draws nothing (never the Drake)", n1 == nil, n1 and bodyMesh(n1))
		keep(n1)
		local n2 = V.make("z4_t4", 12)
		check("R2 Frost Byte (z4_t4) not arrived, Flurry Fox there: make draws nothing (never the Fox)", n2 == nil, n2 and (bodyMesh(n2) .. " BodyType " .. tostring(n2:GetAttribute("BodyType"))))
		keep(n2)
		local fired = 0
		V.onTemplate("z5_t1", function() fired += 1 end)
		task.wait(0.1)
		local early = fired
		for id, w in pairs(hidden) do CollectionService:AddTag(w, "HFB_Boss"); hidden[id] = nil end
		local n3 = keep(V.make("z5_t1", 12))
		task.wait(0.1)
		local ok3, d3 = meshIs(n3, "z5_t1")
		check("R3 the waiter runs once when the Newt's own model arrives (not before), and make then draws the Newt", early == 0 and fired == 1 and ok3, ("fired %d->%d %s"):format(early, fired, d3))
	end)
	for _, w in pairs(hidden) do CollectionService:AddTag(w, "HFB_Boss") end
	if not okR then check("R the race rows ran", false, errR) end

	-- W + M: every creature id
	local bad = {}
	for _, id in ipairs(Ids.ALL_CREATURES) do
		local row = Skin.creature(id)
		local w = row and world(row.baseId)
		if not row then
			table.insert(bad, id .. ": no skin row")
		elseif not w then
			table.insert(bad, id .. ": no tagged world model " .. row.baseId)
		else
			local okW, dW = meshIs(w, row.baseId)
			if w.Name ~= "Boss_" .. row.baseId or w:GetAttribute("BodyType") ~= row.bodyType or not okW then
				table.insert(bad, ("%s: world %s BodyType %s %s"):format(id, w.Name, tostring(w:GetAttribute("BodyType")), dW))
			end
		end
	end
	check(("W every creature id (%d) has its own world template: name, tag, CreatureId, BodyType, Body mesh"):format(#Ids.ALL_CREATURES), #bad == 0, table.concat(bad, "; "))
	local badM, badP, badW, badK = {}, {}, {}, {}
	for _, id in ipairs(Ids.ALL_CREATURES) do
		local row = Skin.creature(id)
		local m = keep(V.make(id, 12))
		local okM, dM = meshIs(m, row and row.baseId or id)
		if not (m and okM and m:GetAttribute("CreatureId") == id and m:GetAttribute("BodyType") == (row and row.bodyType)) then
			table.insert(badM, ("%s %s BodyType %s"):format(id, dM, tostring(m and m:GetAttribute("BodyType"))))
		end
		local pm = keep(V.portraitModel(id))
		local okP, dP = meshIs(pm, row and row.baseId or id)
		if not okP then table.insert(badP, id .. " " .. dP) end
		-- the "box" pictures (boss panel, cards, rewards, reveals): Kit.Portrait by the portrait KEY, read back to the id
		local vf = Kit.Portrait(nil, Ids.portraitKey(id), { size = 64 })
		local vm = vf and vf:IsA("ViewportFrame") and vf:FindFirstChildWhichIsA("Model")
		local okK, dK = meshIs(vm, row and row.baseId or id)
		if not (okK and vf:GetAttribute("CreatureId") == id) then table.insert(badK, ("%s key %s %s"):format(id, tostring(Ids.portraitKey(id)), dK)) end
		if vf then vf:Destroy() end
		if m then
			local okWarm, e = pcall(Moves.warm, m:GetAttribute("BodyType"), id)
			if not okWarm then table.insert(badW, id .. " " .. tostring(e)) end
		end
	end
	check("M1 make: every id draws its own Body mesh, CreatureId and BodyType (placed, carried, dropped, others' carry, roamers)", #badM == 0, table.concat(badM, "; "))
	check("M2 portraitModel: every id's picture is its own Body mesh", #badP == 0, table.concat(badP, "; "))
	check("M4 Kit.Portrait by portrait key (boss panel, cards, rewards, reveals): every id's picture is its own model", #badK == 0, table.concat(badK, "; "):sub(1, 600))
	check("M3 Moves.warm(the drawn model's BodyType, id) builds for every id (live: tailed:131 on z4_t4)", #badW == 0, table.concat(badW, "; "):sub(1, 600))

	-- M5 MOVES-TAILED-1 (scripter-netrate2, 2026-12-02; team/verification/net-rate-2.md): (a) every world template's BodyType equals its
	-- skin row's; (b) a wrong body type asked never errors, warns once, and builds the row's set; (c) mismatches are counted;
	-- (d) the cause, on the builder itself: the tailed builder fed Frost Byte's biped row errors with the live text (old Moves.get did this)
	local badA, badB = {}, {}
	for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
		local id = m:GetAttribute("CreatureId")
		local row = type(id) == "string" and Skin.creature(id)
		if row and not row.standIn and m:GetAttribute("BodyType") ~= row.bodyType then
			table.insert(badA, id .. "=" .. tostring(m:GetAttribute("BodyType")) .. "/" .. tostring(row.bodyType))
		end
	end
	local before = Moves.mismatches or 0
	for _, id in ipairs({ "z4_t1", "z4_t2", "z4_t4", "z2_t4", "z5_t2", "z5_t6", "z6_t4" }) do
		for _, wrong in ipairs({ 1, 2, 3, 5 }) do
			local okB, eB = pcall(function()
				local set = Moves.get(wrong, id)
				assert(set and set.guard, "no guard")
				assert(Moves.resolve(wrong, id, "attack"), "no attack")
				Moves.warm(wrong, id)
				assert(Moves.isWarm(wrong, id), "not warm")
			end)
			if not okB then table.insert(badB, id .. "@" .. wrong .. ": " .. tostring(eB)) end
		end
	end
	check("M5a world BodyType = skin row for every modelled creature", #badA == 0, table.concat(badA, "; "))
	check("M5b a wrong body type builds the row's set, resolves, warms: no error", #badB == 0, table.concat(badB, "; "):sub(1, 600))
	check("M5c mismatches counted (one warning per id and asked type)", type(Moves.trueType) == "function" and (Moves.mismatches or 0) > before, (Moves.mismatches or 0) - before)
	local Geo = require(RS.Shared.Moves._geo)
	local okD, eD = pcall(require(RS.Shared.Moves.tailed).build, Geo.of("z4_t4", 3))
	check("M5d cause: tailed.build on z4_t4's own (biped) row errors 'index nil with 'A'' (what old Moves.get(3, 'z4_t4') did)", not okD and tostring(eD):find("index nil with 'A'", 1, true) ~= nil, tostring(eD):sub(1, 200))

	for _, m in ipairs(made) do m:Destroy() end
	print(("RelModelEdit: TOTAL pass=%d fail=%d"):format(pass, fail))
end
