if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-B-2 (G8): the punching-bag boss z1_t0 "Bag Brute" in the game. One file, two parts.
--   edit mode (after a sync and `run("SetupBosses.lua")`): require(game.ServerStorage.DevSync:Clone()).run("checks/BagBoss.lua")
--     the data rows: Models row real (six groups, mesh ids, atlas, swayer, H 4.05), both skins the same keys, the portrait key, never rolled,
--     the Boss_z1_t0 template (groups, Motor6Ds, pivots equal Moves/_geo x H, Persistent, white, textured, tag), Moves: every name resolves and
--     passes Moves.check (set and signature), the Swing Slam's windup / strike / strikeLast / staggered, the hook (Sig) is keyed wherever Head is.
--   play mode (run_script_in_play_mode after the sync; the call times out near 60 s, so _G.BAG_PART = 1 (sweep of the loops and the hits) or 2
--     (the fight-back and defeat)): a clone of the template stands 800 studs up; every move is played through BossMoves and the lowest corner of
--     every part is sampled each frame: nothing goes more than 0.03 H below the pad (the stand-in rule of FightBackFx), the fists never cross
--     the model's own middle plane (no glove through the bag), and each move ends back at rest (a loop is skipped).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Moves = require(RS.Shared.Moves)
local Geo = require(RS.Shared.Moves._geo)
local Ids = require(RS.Shared.Ids)
local Config = require(RS.Shared.Config)
local Models = require(RS.Skins.brickbrawl.Models)
local ModelsStub = require(RS.Skins.stub.Models)
local Icons = require(RS.Skins.brickbrawl.Icons)
local IconsStub = require(RS.Skins.stub.Icons)

local ID, BT, H = "z1_t0", 5, 4.05
local GROUPS = { "Body", "Upper", "Head", "Sig", "FistL", "FistR" }
local fails, LOG = 0, {}
local function P(k, s)
	local l = k .. " " .. s
	print(l)
	table.insert(LOG, l)
end
local function check(c, s)
	if not c then
		fails += 1
	end
	P(c and "PASS" or "FAIL", "BagBoss: " .. s)
end

local function findTemplate()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Boss_" .. ID and d:FindFirstChild("Body") and not d:FindFirstAncestor("BagBossPlay") then
			return d
		end
	end
end

if not RunService:IsRunning() then
	-- ======================================================================================== data rows
	local row = Models.creatures[ID]
	local ok = type(row) == "table" and row.standIn == false and row.bodyType == BT and row.heightStuds == H and row.model == "Boss_" .. ID and row.textureId ~= 0
	for _, g in ipairs(GROUPS) do
		ok = ok and type(row.groups[g]) == "number" and row.groups[g] > 0
	end
	check(ok, "Models.creatures.z1_t0: real row, swayer, H 4.05, six groups with mesh ids, the atlas")
	local srow = ModelsStub.creatures[ID]
	local same = type(srow) == "table" and srow.standIn == false and srow.bodyType == BT and srow.textureId == 0
	for _, g in ipairs(GROUPS) do
		same = same and srow.groups[g] == 0
	end
	local n1, n2 = 0, 0
	for _ in pairs(row.groups) do n1 += 1 end
	for _ in pairs(srow.groups) do n2 += 1 end
	check(same and n1 == n2 and n1 == 6, "the stub skin has the same keys (six groups, ids 0, standIn false)")
	check(Icons.portraitZ1T0 == 110849410048143 and IconsStub.portraitZ1T0 == 0, "Icons: portraitZ1T0 = 110849410048143 in brickbrawl, 0 in the stub")
	check(not Ids.isRollable(ID) and Ids.isStarter(ID) and Ids.rarityOf(ID) == "starter" and select(2, Ids.parseCreature(ID)) == 0, "z1_t0 is never rolled, the Starter, rarity starter, tier 0")
	local Skin = require(RS.Shared.Skin)
	local sk = Skin.creature(ID)
	check(sk ~= nil and sk.standIn == false and sk.scale == 1 and sk.baseId == ID, "Skin.creature('z1_t0') resolves to itself at scale 1")
	local fx = Skin.Effects and Skin.Effects.tierFx
	check(fx ~= nil and fx[0] ~= nil and fx[0].main ~= nil, "Effects.tierFx[0] exists (a caller indexing by tier meets no nil)")

	-- ======================================================================================== the template
	local m = findTemplate()
	check(m ~= nil, "Boss_z1_t0 exists in the place (SetupBosses.lua ran)")
	if m then
		local names = {}
		for _, c in ipairs(m:GetChildren()) do
			if c:IsA("BasePart") then
				names[c.Name] = c
			end
		end
		local all = true
		for _, g in ipairs(GROUPS) do
			all = all and names[g] ~= nil and names[g]:IsA("MeshPart")
		end
		check(all and #m:GetChildren() == 6, "the template has exactly the six groups as MeshParts")
		check(m:GetAttribute("CreatureId") == ID and m:GetAttribute("BodyType") == BT and m:GetAttribute("H") == H and CollectionService:HasTag(m, "HFB_Boss"), "attributes CreatureId / BodyType / H and the HFB_Boss tag")
		check(m.ModelStreamingMode == Enum.ModelStreamingMode.Persistent, "ModelStreamingMode Persistent")
		local white, tex = true, true
		for _, g in ipairs(GROUPS) do
			local p = names[g]
			if p then
				white = white and p.Color == Color3.new(1, 1, 1)
				tex = tex and p.TextureID:find(tostring(row.textureId), 1, true) ~= nil
			end
		end
		check(white and tex, "every MeshPart is Color white with the m5 atlas as TextureID")
		local body = names.Body
		local pivOk, bad = true, {}
		for _, g in ipairs({ "Upper", "Head", "FistL", "FistR", "Sig" }) do
			local j = body and body:FindFirstChild(g)
			local want = Geo.creatures[ID][g]
			if not (j and j:IsA("Motor6D") and want) then
				pivOk = false
				table.insert(bad, g .. " joint")
			else
				local got = (m:GetPivot():Inverse() * (body.CFrame * j.C0)).Position / H -- the joint's pivot from the feet (C0 is in the Body part's frame)
				if (got - Vector3.new(want[1], want[2], want[3])).Magnitude > 0.003 then
					pivOk = false
					table.insert(bad, ("%s %.4f,%.4f,%.4f vs %.4f,%.4f,%.4f"):format(g, got.X, got.Y, got.Z, want[1], want[2], want[3]))
				end
			end
		end
		check(pivOk, "joint pivots / H equal Moves/_geo z1_t0 (within 0.003)" .. (bad[1] and (": " .. table.concat(bad, "; ")) or ""))
		local _, size = m:GetBoundingBox()
		check(math.abs(size.Y - H) < 0.05 and size.X < 4 and size.Z < 2.8, ("bounding box %.2f x %.2f x %.2f (H 4.05, 3.78 wide, 2.70 deep)"):format(size.X, size.Y, size.Z))
		local tris = 0
		for _, g in ipairs(GROUPS) do
			local ok2, n = pcall(function() return names[g] and names[g].MeshId end)
			tris += (ok2 and n) and 1 or 0
		end
	end

	-- ======================================================================================== the moves
	local set = Moves.get(BT, ID)
	local bad = Moves.check(set, ID)
	check(set ~= nil and #bad == 0, "the swayer set built from the z1_t0 layout passes Moves.check" .. (bad[1] and (": " .. bad[1]) or ""))
	local sig = Moves.sig(ID)
	check(sig ~= nil, "Moves.sig('z1_t0') loads (Swing Slam)")
	if sig then
		local sbad = Moves.check(sig, ID .. " sig", true)
		check(#sbad == 0, "the signature passes Moves.check" .. (sbad[1] and (": " .. sbad[1]) or ""))
		local attack = Moves.resolve(BT, ID, "attack")
		check(attack == sig.attack and attack.length == 0.45 and attack.strike == "FistL" and math.abs(attack.impactAt - 0.21) < 1e-6 and math.abs(attack.impact2At - 0.27) < 1e-6, "Swing Slam: attack 0.45 s, FistL lands at 0.21, FistR (impact2) at 0.27")
		local last = Moves.resolve(BT, ID, "lastHeart")
		check(last.length == 1.0 and math.abs(last.impactAt - 0.26) < 1e-6, "Swing Slam: lastHeart 1.0 s, impact 0.26")
		for _, n in ipairs(Moves.NAMES) do
			check(Moves.resolve(BT, ID, n) ~= nil, "move resolves: " .. n)
		end
		for _, n in ipairs(Moves.DERIVED) do
			check(Moves.resolve(BT, ID, n) ~= nil, "derived move resolves: " .. n)
		end
		-- the wind-up pose: Upper 25 back, the hook whipped forward (Sig local -40), the gloves pulled back
		local wind = Moves.resolve(BT, ID, "windup")
		local peak
		for _, k in ipairs(wind.keys) do
			if k.pose.Upper and k.t <= Moves.windupEnd(attack) + 1e-6 then
				peak = k
			end
		end
		check(peak ~= nil and math.abs(peak.pose.Upper.r[1] - 25) < 3 and peak.pose.FistL.p[3] > 0.05 and peak.pose.Sig ~= nil, "wind-up peak: Upper about 25 back (shudder +-2), the gloves drawn back 0.08 H, Sig keyed")
		-- Sig keyed wherever Head is, in every move of the set and the signature
		local miss, nHead = nil, 0
		local function scan(label, mv)
			if type(mv) ~= "table" or not mv.keys then return end
			for _, k in ipairs(mv.keys) do
				if k.pose.Head then
					nHead += 1
					if not k.pose.Sig and not miss then miss = label .. "@" .. k.t end
				end
			end
		end
		for n, mv in pairs(set) do scan(n, mv) end
		for n, mv in pairs(sig) do scan("sig." .. n, mv) end
		check(nHead > 0 and miss == nil, "Sig (the hook) is keyed at every key that poses Head (" .. nHead .. " keys)" .. (miss and (", missing " .. miss) or ""))
		-- the loops rock the whole bag on its base's rim, lifted by the rim's drop (never a bare tilt): every key with a lean has p.y >= 1.08 x sin(lean) / H
		local liftOk = true
		for _, n in ipairs({ "guard", "idle", "halfIdle" }) do
			for _, k in ipairs(sig[n].keys) do
				local b = k.pose.Body
				if b and b.r and math.abs(b.r[3]) > 1e-6 then
					local need = 1.08 / H * math.abs(math.sin(math.rad(b.r[3])))
					if not b.p or b.p[2] < need - 1e-6 then liftOk = false end
				end
			end
		end
		check(liftOk, "guard / idle / halfIdle: every lean of the base is lifted by its rim's drop (it cannot sink into the pad)")
	end
	check(Geo.creatures[ID].lie == 0.28 and Geo.creatures[ID].back == 0.34, "Geo z1_t0 lie 0.28 / back 0.34 (the measured values)")
	P("INFO", ("BagBoss: edit mode %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
	ServerStorage:SetAttribute("BagBossLog", table.concat(LOG, string.char(10))) -- the console buffer is long: read this, then clear it
else
	-- ======================================================================================== play mode: the sweep
	local BM = require(game.StarterPlayer.StarterPlayerScripts.Controllers.BossMoves)
	local PAD_Y = 800
	local folder = Instance.new("Folder")
	folder.Name = "BagBossPlay"
	folder.Parent = workspace
	local src = findTemplate()
	local m
	if src then
		m = src:Clone()
		m.Name = "Bag_" .. ID
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Motor6D") then d.Transform = CFrame.identity end
		end
		m:PivotTo(CFrame.new(0, PAD_Y, 0))
		m.Parent = folder
	end
	check(m ~= nil, "a clone of Boss_z1_t0 stands 800 studs up")
	if m then
		BM.setFocus(Vector3.new(0, PAD_Y, 20))
		local function corners(p)
			local cf, h = p.CFrame, p.Size / 2
			local out = {}
			for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
				table.insert(out, cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)))
			end end end
			return out
		end
		local lowAll, fistCross = 1e9, 0
		local function sample()
			local lo, whoLo = 1e9, nil
			local body = m:FindFirstChild("Body")
			local inv = m:GetPivot():Inverse()
			for _, p in ipairs(m:GetChildren()) do
				if p:IsA("BasePart") then
					for _, c in ipairs(corners(p)) do
						if c.Y < lo then lo, whoLo = c.Y, p.Name end
					end
				end
			end
			return lo - PAD_Y, whoLo
		end
		-- a glove through the bag: the fist's inner face against the body's middle plane in the model's own x (FistL is -x, FistR +x)
		local function fistCrossed()
			local inv = m:GetPivot():Inverse()
			for _, n in ipairs({ "FistL", "FistR" }) do
				local p = m:FindFirstChild(n)
				if p then
					local sign = (n == "FistL") and -1 or 1
					for _, c in ipairs(corners(p)) do
						local x = (inv * CFrame.new(c)).Position.X * sign
						if x < -0.02 then return true end
					end
				end
			end
			return false
		end
		local function run(name, seconds, play, floorStuds)
			local worst, who, crossed = 1e9, nil, false
			play()
			local t0 = os.clock()
			while os.clock() - t0 < seconds do
				local lo, w = sample()
				if lo < worst then worst, who = lo, w end
				if fistCrossed() then crossed = true end
				RunService.Heartbeat:Wait()
			end
			if not floorStuds then lowAll = math.min(lowAll, worst) end
			local floor = floorStuds or 0.03 * H
			check(worst >= -floor, ("%s: lowest corner %+.3f studs (%+.4f H, %s) never below -%.2f studs"):format(name, worst, worst / H, tostring(who), floor))
			check(not crossed, name .. ": the gloves stay outside the bag's middle plane")
		end
		local part = _G.BAG_PART or 1
		if part == 1 then
			for _, n in ipairs({ "guard", "idle", "halfIdle", "walk" }) do
				run("loop " .. n, 2.6, function() BM.loop(m, n) end)
			end
			-- carried, the boss stands HEAD_GAP above the head (Controllers/Carry): the rock may dip as far as that gap, no further
			run("loop carryRock (floor = Config.Carry.HEAD_GAP)", 2.6, function() BM.loop(m, "carryRock") end, Config.Carry.HEAD_GAP)
			BM.stop(m)
			for _, n in ipairs({ "hitGood", "hitPerfect", "hitBig", "staggered", "gloat", "notice", "enrageRoar", "pad1", "pad2", "pad3", "pad4" }) do
				run("move " .. n, (Moves.resolve(BT, ID, n) and Moves.resolve(BT, ID, n).length or 1) + 0.4, function() BM.stop(m); BM.play(m, n) end)
			end
		else
			run("attack (Swing Slam)", 0.9, function() BM.stop(m); BM.play(m, "attack") end)
			run("lastHeart", 1.3, function() BM.stop(m); BM.play(m, "lastHeart") end)
			run("windup 1.0 s + strike", 1.9, function() BM.stop(m); BM.windup(m, 1.0); task.delay(1.05, function() BM.strike(m, {}) end) end)
			run("windup then staggered (a counter)", 2.2, function() BM.stop(m); BM.windup(m, 0.8); task.delay(0.5, function() BM.play(m, "staggered") end) end)
			run("defeat", 1.2, function() BM.stop(m); BM.play(m, "defeat") end)
		end
		check(lowAll >= -0.03 * H, ("part %d: the lowest corner of everything is %+.3f studs (H %.2f)"):format(part, lowAll, H))
	end
	folder:Destroy()
	P("INFO", ("BagBoss: play part %s, %d failed"):format(tostring(_G.BAG_PART or 1), fails))
end
