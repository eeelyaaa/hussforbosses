if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-CASH: the cash pile model on the plots' cash pads (verification/m6-kit-e.md "Cash pile in the game"). EDIT MODE, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/CashPile.lua")
-- Drives Controllers/Base's pile logic on the built plots' real CashPad parts (both shapes) through its test seams (Base.testPad, testStack,
-- testPile, testFree; no Base.State, no player). Proves: both skins carry Models.cashPile (brickbrawl the three group-owned ids and the atlas,
-- stub zeros); S / M / B chosen at 1-2 / 3-4 / 5-6 stacks; the model's bottom on the pad top and inside the pad's footprint on both pad shapes,
-- its long side along the pad's; the MeshPart's flags; the $N label clear above the tallest pile; a new size and a collect pop (scale tween
-- from Config.Base.PILE); the green slabs while an id is 0 or the mesh fails; one MeshPart per pad however many updates; nothing left after a
-- collect and after the pad is released (the owner leaving clears the pad the same way). Removes everything it made.
local RS = game:GetService("ReplicatedStorage")
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
local CollectionService = game:GetService("CollectionService")
local Config = require(RS.Shared.Config)
local Skin = require(RS.Shared.Skin)
local Base = require(SP.Controllers.Base)
local BossVisuals = require(SP.Controllers.BossVisuals)
local PILE = Config.Base.PILE

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("CashPile: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail ~= nil and (" [" .. tostring(detail) .. "]") or ""))
end

local fx = BossVisuals.fx()
local function piles()
	local n, slabs = 0, 0
	for _, c in ipairs(fx:GetChildren()) do
		if c.Name == "CashPile" then n += 1 elseif string.sub(c.Name, 1, 4) == "Slab" then slabs += 1 end
	end
	return n, slabs
end
local base0, slab0 = piles()

local ok, err = pcall(function()
	-- the seams (before the change there are none: these rows are what fails first) -------------------------------------------------------
	check(type(Base.pileSize) == "function" and type(Base.testPad) == "function" and type(Base.testStack) == "function"
		and type(Base.testPile) == "function" and type(Base.testFree) == "function" and type(Base.pileStates) == "function",
		"Controllers/Base has the cash pile logic and its test seams")
	check(type(PILE) == "table" and PILE.S_MAX == 2 and PILE.M_MAX == 4 and PILE.POP_SCALE > 1 and PILE.POP_T > 0, "Config.Base.PILE: S up to 2, M up to 4, a pop scale and time")
	if type(Base.testPad) ~= "function" then
		return
	end

	-- the skin rows -----------------------------------------------------------------------------------------------------------------------
	local a, b = Skin.load("brickbrawl"), Skin.load("stub")
	local row, stub = a.Models.cashPile, b.Models.cashPile
	check(type(row) == "table" and row.S == 108300744517076 and row.M == 95367516286614 and row.B == 121316088414700 and row.textureId == 107484821578647,
		"brickbrawl Models.cashPile = the three CashPile meshes and the m6b atlas (team/assets.md kit_e)")
	check(type(stub) == "table" and stub.S == 0 and stub.M == 0 and stub.B == 0 and stub.textureId == 0, "stub Models.cashPile is zeros")
	local diff = Skin.shapeDiff(a.Models, b.Models, "brickbrawl.Models", "stub.Models")
	check(#diff == 0, "both skins' Models have the same keys", #diff > 0 and table.concat(diff, "; ") or nil)

	-- the pads: one of each shape on the built plots -------------------------------------------------------------------------------------
	local side, back
	for _, p in ipairs(CollectionService:GetTagged("HFB_CashPad")) do
		if p:IsA("BasePart") then
			if not side and p.Size.X < p.Size.Z then side = p end
			if not back and p.Size.X > p.Size.Z then back = p end
		end
	end
	check(side ~= nil and back ~= nil, "the built plots have a side pad (3 x 8) and a back-row pad (8 x 3)", side and back and (tostring(side.Size) .. " / " .. tostring(back.Size)) or nil)
	if not (side and back) then
		return
	end

	-- the sizes ---------------------------------------------------------------------------------------------------------------------------
	local want = { [0] = false, "S", "S", "M", "M", "B", "B" }
	local sizes = {}
	for n = 0, 6 do sizes[n] = Base.pileSize(n) or false end
	local sizeOk = true
	for n = 0, 6 do if sizes[n] ~= want[n] then sizeOk = false end end
	check(sizeOk, "Base.pileSize: 0 none, 1-2 S, 3-4 M, 5-6 B", sizeOk and nil or table.concat({ tostring(sizes[0]), tostring(sizes[1]), tostring(sizes[2]), tostring(sizes[3]), tostring(sizes[4]), tostring(sizes[5]), tostring(sizes[6]) }, ","))

	-- the meshes load (the group's ids), then the pads ----------------------------------------------------------------------------------------
	local dummy = Base.testPad(side)
	Base.testStack(dummy, 1) -- starts the three loads
	Base.testStack(dummy, 3)
	Base.testStack(dummy, 5)
	local t0 = os.clock()
	local function states() local s = Base.pileStates(); return s.S, s.M, s.B end
	while os.clock() - t0 < 30 do
		local s, m, bb = states()
		if s ~= "loading" and m ~= "loading" and bb ~= "loading" then break end
		task.wait(0.2)
	end
	local sS, sM, sB = states()
	check(sS == "ready" and sM == "ready" and sB == "ready", "CreateMeshPartAsync loads CashPile_S, _M and _B from the skin's ids", ("%s %s %s after %.1fs"):format(sS, sM, sB, os.clock() - t0))
	Base.testFree(dummy)
	if not (sS == "ready" and sM == "ready" and sB == "ready") then
		return
	end

	local function settle() task.wait(PILE.POP_T + 0.25) end
	local function bounds(m, pad)
		-- the model's bbox corners in the pad's frame: { minX, maxX, minY, maxY, minZ, maxZ }
		local out = { math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge }
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
			local w = m.CFrame:PointToWorldSpace(Vector3.new(m.Size.X / 2 * sx, m.Size.Y / 2 * sy, m.Size.Z / 2 * sz))
			local l = pad.CFrame:PointToObjectSpace(w)
			out[1], out[2] = math.min(out[1], l.X), math.max(out[2], l.X)
			out[3], out[4] = math.min(out[3], l.Y), math.max(out[4], l.Y)
			out[5], out[6] = math.min(out[5], l.Z), math.max(out[6], l.Z)
		end end end
		return out
	end

	for _, pad in ipairs({ side, back }) do
		local shape = pad == side and "side pad 3 x 8" or "back-row pad 8 x 3"
		local d = Base.testPad(pad)
		local heights = {}
		for count = 1, 6 do
			Base.testStack(d, count)
			settle()
			local m, size = d.model, d.modelSize
			check(m ~= nil and size == want[count], ("%s: %d stacks show %s"):format(shape, count, tostring(want[count])), tostring(size))
			if m then
				local bd = bounds(m, pad)
				local bottom, top = bd[3] - pad.Size.Y / 2, bd[4] - pad.Size.Y / 2 -- above the pad's top
				check(math.abs(bottom) <= 0.05, ("%s, %d stacks: the model's bottom is on the pad top (within 0.05)"):format(shape, count), ("%.3f"):format(bottom))
				check(bd[1] >= -pad.Size.X / 2 - 0.05 and bd[2] <= pad.Size.X / 2 + 0.05 and bd[5] >= -pad.Size.Z / 2 - 0.05 and bd[6] <= pad.Size.Z / 2 + 0.05,
					("%s, %d stacks: inside the pad's footprint"):format(shape, count), ("x %.2f..%.2f z %.2f..%.2f"):format(bd[1], bd[2], bd[5], bd[6]))
				local ex, ez = bd[2] - bd[1], bd[6] - bd[5]
				check((pad == side and ez > ex) or (pad == back and ex > ez), ("%s, %d stacks: lies along the pad's long side"):format(shape, count), ("%.2f x %.2f"):format(ex, ez))
				local lp = pad.CFrame:PointToObjectSpace(m.Position)
				check(math.abs(lp.X) < 0.6 and math.abs(lp.Z) < 0.6, ("%s, %d stacks: centred on the pad"):format(shape, count), ("%.2f, %.2f"):format(lp.X, lp.Z))
				heights[count] = top
			end
		end
		-- flags and look of the last model (B)
		local m = d.model
		check(m ~= nil and m.Anchored and not m.CanCollide and not m.CanQuery and not m.CanTouch and not m.CastShadow, ("%s: anchored, no collide, no query, no touch, no shadow"):format(shape))
		check(m ~= nil and m.Color == Color3.new(1, 1, 1) and m.TextureID ~= "" and string.find(m.TextureID, "107484821578647", 1, true) ~= nil and m.Material == Enum.Material.SmoothPlastic,
			("%s: white Color, the m6b atlas as TextureID, SmoothPlastic"):format(shape), m and m.TextureID or nil)
		check(m ~= nil and m.Parent == fx, ("%s: parented to the client fx folder"):format(shape))
		-- the label stays clear above the tallest pile (label centre StudsOffset.Y over the pad's centre, 1.2 studs tall)
		local labelBottom = d.gui.StudsOffset.Y - 0.6
		check(heights[6] ~= nil and labelBottom > pad.Size.Y / 2 + heights[6], ("%s: the $N label sits above the B pile"):format(shape), ("label bottom %.2f, pile top %.2f"):format(labelBottom, pad.Size.Y / 2 + (heights[6] or -1)))
		check(d.gui.Adornee == pad and d.label ~= nil, ("%s: the label is still on the pad (collect hit area is the pad itself)"):format(shape))

		-- one MeshPart per pad however many updates -------------------------------------------------------------------------------------
		for i = 1, 60 do
			Base.testStack(d, (i * 5) % 7)
			if i % 7 == 0 then task.wait() end
		end
		Base.testStack(d, 6)
		settle()
		local n1, s1 = piles()
		check(n1 == base0 + 1 and s1 == slab0, ("%s: exactly one CashPile in the fx folder for this pad"):format(shape), n1 - base0)
		-- the same count again changes nothing (same instance)
		local before = d.model
		Base.testStack(d, 6)
		Base.testStack(d, 5)
		check(d.model == before, ("%s: 5 and 6 are both B: the instance stays"):format(shape))

		-- the pops ------------------------------------------------------------------------------------------------------------------------
		Base.testStack(d, 1)
		local m1 = d.model
		local grown = m1 and m1.Size.Y
		settle()
		check(m1 ~= nil and grown ~= nil and grown > m1.Size.Y + 1e-3, ("%s: a new size starts at the pop scale and settles"):format(shape), m1 and ("%.3f -> %.3f"):format(grown, m1.Size.Y) or nil)
		check(m1 ~= nil and math.abs(grown / m1.Size.Y - PILE.POP_SCALE) < 0.02, ("%s: the pop is Config.Base.PILE.POP_SCALE"):format(shape), m1 and ("%.3f"):format(grown / m1.Size.Y) or nil)

		-- collect: it pops out, then nothing is left ------------------------------------------------------------------------------------
		Base.testStack(d, 0)
		local nPop = piles()
		check(d.model == nil and nPop == base0 + 1, ("%s: collected: the pad's model is released at once and pops out"):format(shape), nPop - base0)
		settle()
		local nGone, sGone = piles()
		check(nGone == base0 and sGone == slab0, ("%s: after the collect pop nothing of the pile is left"):format(shape), ("%d piles %d slabs"):format(nGone - base0, sGone - slab0))
		Base.testStack(d, 4)
		settle()
		Base.testFree(d) -- the owner leaving clears the pad the same way (Base.State empties the spot, cash 0)
		settle() -- (its pile pops out like a collect, then goes)
		local nF, sF = piles()
		check(nF == base0 and sF == slab0, ("%s: after the pad is released nothing is left"):format(shape), ("%d piles %d slabs"):format(nF - base0, sF - slab0))
	end

	-- the fallback: slabs while an id is 0, and while the mesh fails -------------------------------------------------------------------
	Base.testPile({ S = 0, M = 0, B = 0, textureId = 0 })
	local d = Base.testPad(side)
	for count = 1, 6 do
		Base.testStack(d, count)
		check(d.model == nil and #d.slabs == count and select(2, piles()) - slab0 == count, ("ids 0 (the stub): %d stacks are %d green slabs, no model"):format(count, count))
	end
	Base.testStack(d, 0)
	check(#d.slabs == 0 and select(2, piles()) == slab0, "ids 0: the slabs go at 0 stacks")
	Base.testFree(d)
	Base.testPile({ S = 1, M = 1, B = 1, textureId = 0 }) -- not meshes: every load fails
	d = Base.testPad(back)
	Base.testStack(d, 6)
	local t1 = os.clock()
	while os.clock() - t1 < 30 and Base.pileStates().B == "loading" do task.wait(0.2) end
	Base.testStack(d, 6)
	check(Base.pileStates().B == "failed" and d.model == nil and #d.slabs == 6, "a mesh that fails to load keeps the slabs", Base.pileStates().B .. " slabs " .. #d.slabs)
	Base.testFree(d)
	Base.testPile(nil)
	d = Base.testPad(side)
	Base.testStack(d, 2)
	local t2 = os.clock()
	while os.clock() - t2 < 30 and Base.pileStates().S ~= "ready" do task.wait(0.2) end
	Base.testStack(d, 2)
	settle()
	check(d.modelSize == "S" and d.model ~= nil and #d.slabs == 0, "the skin's own row again: the model replaces the slabs", tostring(d.modelSize))
	Base.testFree(d)
end)
if not ok then
	check(false, "the check ran to the end", tostring(err))
end
if Base.testPile then Base.testPile(nil) end
task.wait(PILE.POP_T + 0.25)
local nEnd, sEnd = piles()
check(nEnd == base0 and sEnd == slab0, "nothing of the check is left in the fx folder", ("%d piles %d slabs"):format(nEnd - base0, sEnd - slab0))
print(("CashPile: %d passed, %d failed"):format(passed, failed))
