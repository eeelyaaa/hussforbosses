if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- WallKit: the shared world-build helpers for BuildHub / BuildPlots (and the zones later): part maker, token palette with a LOUD
-- fallback, box clipping, the wall-run recipe of team/requirements/m3-world-look.md section 2, and the z-fighting scan.
-- Load it from a studio/ script like StudLook (a studio script cannot require another over the sync, so it fetches the module):
--   local WK = (function() local m = Instance.new("ModuleScript") m.Name = "WallKit"
--     m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/WallKit.lua", true)
--     return require(m) end)()
-- API
--   WK.palette(Tokens)            -> P { zone = { [1..6] = {floorA, floorB, wallA, wallB, wallTrim, capA, capB} }, fencePost, fenceRail,
--                                    missing = { "zone1.floorA", ... } }. A key the place's synced Tokens lack falls back to an old
--                                    token (no hex here) and is listed in P.missing: the caller prints WHICH, loudly.
--   WK.kit(StudLook, CollectionService) -> K { mk, folder, count }   K.mk(parent, name, x0, z0, x1, z1, y0, h, col, opts) as in BuildHub
--   WK.clip(box, solids, minDim)  -> list of boxes: box minus every solid; boxes are {x0,x1,y0,y1,z0,z1}
--   WK.shadowOff(name, y0, h)     -> true when a part of this name and vertical extent casts no shadow (M3-50: flat ground pieces whose top
--                                    is within 1.5 studs of the ground and under 4 thick, the fence's Rails, Posts and Corners (4 tall or less), and the wall dressing
--                                    that sits flush on a wall body or on its top: Band, Cell, Cap, Drip, Base course, Merlon). K.mk applies it; studio/ApplyShadows.lua applies it to a built place
--   WK.wallRun(K, o)              builds one wall run (body, band, base course, checker cells, cap, merlons, drips, pilasters)
--   WK.zfight(tol)                -> found, nboxes, skipped   sweep scan of every visible axis-aligned Block part in Workspace
local WK = {}

-- ---------------------------------------------------------------------------------------------------- palette
function WK.palette(Tokens)
	local C = Tokens.colors
	local P = { zone = {}, missing = {} }
	local function pick(zc, key, fallback, zname)
		local v = zc[key]
		if v == nil then
			table.insert(P.missing, zname .. "." .. key)
			return fallback
		end
		return v
	end
	for n = 1, 6 do
		local zc, zn = C["zone" .. n], "zone" .. n
		P.zone[n] = {
			floorA = pick(zc, "floorA", zc.ground, zn),
			floorB = pick(zc, "floorB", zc.ground2, zn),
			wallA = pick(zc, "wallA", zc.structure, zn),
			wallB = pick(zc, "wallB", zc.structure:Lerp(C.white, 0.18), zn),
			wallTrim = pick(zc, "wallTrim", zc.structure:Lerp(C.ink, 0.35), zn),
			capA = pick(zc, "capA", zc.ground, zn),
			capB = pick(zc, "capB", zc.ground2, zn),
		}
	end
	P.fencePost = C.fencePost
	if P.fencePost == nil then table.insert(P.missing, "colors.fencePost"); P.fencePost = C.dirt end
	P.fenceRail = C.fenceRail
	if P.fenceRail == nil then table.insert(P.missing, "colors.fenceRail"); P.fenceRail = C.padStone end
	return P
end

-- ---------------------------------------------------------------------------------------------------- shadows (M3-50)
local NO_SHADOW_NAMES = { "Band", "Cell", "Cap", "Drip", "Rail", "Base_", "Merlon" }
function WK.shadowOff(name, y0, h)
	if y0 + h <= 1.5 and h <= 4 then return true end
	if h <= 4 and (name:find("Post", 1, true) or name:find("Corner", 1, true)) then return true end -- fence posts and corner posts (4 tall)
	for _, tok in ipairs(NO_SHADOW_NAMES) do
		if name:find(tok, 1, true) then return true end
	end
	return false
end

-- ---------------------------------------------------------------------------------------------------- parts
function WK.kit(StudLook, CollectionService)
	local K = { count = 0 }
	function K.mk(parent, name, x0, z0, x1, z1, y0, h, col, o)
		o = o or {}
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = Vector3.new(x1 - x0, h, z1 - z0)
		p.Position = Vector3.new((x0 + x1) / 2, y0 + h / 2, (z0 + z1) / 2)
		p.Color = col
		if o.invisible then
			StudLook.apply(p, { smooth = true })
			p.Transparency = 1
			p.CanQuery = false -- raycasts skip it; the tag HFB_Blocker is the belt-and-braces exclusion (m2-carryover World rows)
			p.CanTouch = false
			if o.blocker then CollectionService:AddTag(p, "HFB_Blocker") end
		else
			StudLook.apply(p, o.stud) -- Plastic + legacy studs on the top (and the sides when >= 1 tall), no variant
		end
		if o.nocollide then p.CanCollide = false end
		if o.noshadow or WK.shadowOff(name, y0, h) then p.CastShadow = false end
		if o.tag then CollectionService:AddTag(p, o.tag) end
		for k, v in pairs(o.attrs or {}) do p:SetAttribute(k, v) end
		p.Parent = parent
		K.count += 1
		return p
	end
	function K.folder(parent, name, class)
		local f = Instance.new(class or "Folder")
		f.Name = name
		f.Parent = parent
		return f
	end
	return K
end

-- ---------------------------------------------------------------------------------------------------- clipping
local function subtract(b, s)
	if b.x1 <= s.x0 or s.x1 <= b.x0 or b.y1 <= s.y0 or s.y1 <= b.y0 or b.z1 <= s.z0 or s.z1 <= b.z0 then
		return { b }
	end
	local out = {}
	local c = { x0 = b.x0, x1 = b.x1, y0 = b.y0, y1 = b.y1, z0 = b.z0, z1 = b.z1 }
	local function cut(lo, hi, slo, shi)
		if c[lo] < s[slo] then
			local piece = { x0 = c.x0, x1 = c.x1, y0 = c.y0, y1 = c.y1, z0 = c.z0, z1 = c.z1 }
			piece[hi] = s[slo]
			table.insert(out, piece)
			c[lo] = s[slo]
		end
		if c[hi] > s[shi] then
			local piece = { x0 = c.x0, x1 = c.x1, y0 = c.y0, y1 = c.y1, z0 = c.z0, z1 = c.z1 }
			piece[lo] = s[shi]
			table.insert(out, piece)
			c[hi] = s[shi]
		end
	end
	cut("x0", "x1", "x0", "x1")
	cut("y0", "y1", "y0", "y1")
	cut("z0", "z1", "z0", "z1")
	return out -- what is left of c lies inside s and is dropped
end

function WK.clip(box, solids, minDim)
	local list = { box }
	for _, s in ipairs(solids) do
		local nl = {}
		for _, b in ipairs(list) do
			for _, f in ipairs(subtract(b, s)) do table.insert(nl, f) end
		end
		list = nl
	end
	local out = {}
	for _, b in ipairs(list) do
		if b.x1 - b.x0 >= minDim and b.y1 - b.y0 >= minDim and b.z1 - b.z0 >= minDim then table.insert(out, b) end
	end
	return out
end

local function overlaps(b, s)
	return not (b.x1 <= s.x0 or s.x1 <= b.x0 or b.y1 <= s.y0 or s.y1 <= b.y0 or b.z1 <= s.z0 or s.z1 <= b.z0)
end
WK.overlaps = overlaps

-- ---------------------------------------------------------------------------------------------------- the wall run
-- o = {
--   parent, axis = "x" | "z" (the direction the wall runs along), f = the inner face's coordinate on the other axis,
--   sgn = +1 | -1 (which way the open space lies from the inner face), r = checker rows (3 hub, 2 zones),
--   a0, a1 = the body's run, decA0, decA1 = where cells / drips / pilasters / base course may stand, capA0, capA1 = the cap's run,
--   pal = one zone's palette, solids = { boxes } that hide wall pieces, double = true when the outer face is decorated too
--   (the hub's front wall; the wall is 2 thick so the outer face is at f - 2 * sgn), prefix = part-name prefix
-- }
-- Returns { parts = n, skippedPilasters = n }.
function WK.wallRun(K, o)
	local r, pal, solids = o.r, o.pal, o.solids or {}
	local top = 2 + 8 * r -- the checker's top (26 hub, 18 zone)
	local capBottom = 10 + 8 * r
	local n, made = 0, 0
	local function piece(name, a0, a1, d0, d1, y0, y1, col, face, keepShort, extra)
		local fF, sg = o.f, o.sgn
		if face == "out" then fF, sg = o.f - o.sgn * 2, -o.sgn end
		local p0, p1 = fF + sg * d0, fF + sg * d1
		if p0 > p1 then p0, p1 = p1, p0 end
		local box
		if o.axis == "x" then
			box = { x0 = a0, x1 = a1, z0 = p0, z1 = p1, y0 = y0, y1 = y1 }
		else
			box = { x0 = p0, x1 = p1, z0 = a0, z1 = a1, y0 = y0, y1 = y1 }
		end
		local sl = solids
		if extra then
			sl = table.move(solids, 1, #solids, 1, {})
			table.move(extra, 1, #extra, #sl + 1, sl)
		end
		for _, b in ipairs(WK.clip(box, sl, 0.99)) do
			local along = (o.axis == "x") and (b.x1 - b.x0) or (b.z1 - b.z0)
			if keepShort or along >= 2 then
				n += 1
				K.mk(o.parent, ("%s%s_%d"):format(o.prefix or "", name, n), b.x0, b.z0, b.x1, b.z1, b.y0, b.y1 - b.y0, col)
				made += 1
			end
		end
	end
	local faces = o.double and { "in", "out" } or { "in" }

	-- body and shade band: one part per run (the wall is 2 thick; both faces flat)
	piece("Body", o.a0, o.a1, -2, 0, -1, top, pal.wallA, "in", true)
	piece("Band", o.a0, o.a1, -2, 0, top, top + 8, pal.wallTrim, "in", true)
	-- cap: 3-stud grass overhang into the space (and past the outer face when double); merlons stepped back 1 on top
	local capD0 = o.double and -5 or -2
	local merD0 = o.double and -4 or -2
	piece("Cap", o.capA0, o.capA1, capD0, 3, capBottom, capBottom + 3, pal.capA, "in", true)
	local kmin, kmax = math.floor((o.capA0 - 4) / 8), math.floor((o.capA1 - 4) / 8)
	for k = kmin, kmax do
		local a0, a1 = math.max(8 * k + 4, o.capA0), math.min(8 * k + 8, o.capA1)
		if a1 - a0 >= 2 then piece("Merlon", a0, a1, merD0, 2, capBottom + 3, capBottom + 6, pal.capB, "in") end
	end

	-- pilasters every 48 (p = 22 mod 48): skipped where a terrace / stack / tower stands; base course runs between them
	local pil = {}
	do
		local pmin = math.ceil((o.decA0 - 22) / 48)
		local pmax = math.floor((o.decA1 - 4 - 22) / 48)
		for m = pmin, pmax do
			local p = 22 + 48 * m
			local ok = p >= o.decA0 and p + 4 <= o.decA1
			if ok then
				for _, fc in ipairs(faces) do
					local fF, sg = o.f, o.sgn
					if fc == "out" then fF, sg = o.f - o.sgn * 2, -o.sgn end
					local q0, q1 = fF, fF + sg * 3
					if q0 > q1 then q0, q1 = q1, q0 end
					local b = (o.axis == "x") and { x0 = p, x1 = p + 4, z0 = q0, z1 = q1, y0 = 0, y1 = 9 + 8 * r }
						or { x0 = q0, x1 = q1, z0 = p, z1 = p + 4, y0 = 0, y1 = 9 + 8 * r }
					for _, s in ipairs(solids) do
						if overlaps(b, s) then ok = false end
					end
				end
			end
			if ok then table.insert(pil, p) end
		end
	end
	local function pilBoxes(fc)
		local out = {}
		local fF, sg = o.f, o.sgn
		if fc == "out" then fF, sg = o.f - o.sgn * 2, -o.sgn end
		local q0, q1 = fF, fF + sg * 3
		if q0 > q1 then q0, q1 = q1, q0 end
		for _, p in ipairs(pil) do
			table.insert(out, (o.axis == "x") and { x0 = p, x1 = p + 4, z0 = q0, z1 = q1, y0 = 0, y1 = 9 + 8 * r }
				or { x0 = q0, x1 = q1, z0 = p, z1 = p + 4, y0 = 0, y1 = 9 + 8 * r })
		end
		return out
	end
	local baseSolids = solids
	for _, fc in ipairs(faces) do
		local pb = pilBoxes(fc)
		for _, p in ipairs(pil) do piece("Pilaster", p, p + 4, 0, 3, 0, 9 + 8 * r, pal.wallTrim, fc) end
		-- base course 0..2 high, 2 deep, in segments between pilasters (ends touch their sides)
		local at = o.decA0
		for _, p in ipairs(pil) do
			if p > at then piece("Base", at, p, 0, 2, 0, 2, pal.wallTrim, fc) end
			at = p + 4
		end
		if o.decA1 > at then piece("Base", at, o.decA1, 0, 2, 0, 2, pal.wallTrim, fc) end

		-- checker cells: 8 x 8, absolute grid, only (i + j) odd, 1 stud proud of the body
		local i0, i1 = math.floor(o.decA0 / 8), math.ceil(o.decA1 / 8) - 1
		for j = 0, r - 1 do
			for i = i0, i1 do
				if (i + j) % 2 == 1 then
					local a0, a1 = math.max(8 * i, o.decA0), math.min(8 * i + 8, o.decA1)
					if a1 - a0 >= 2 then piece("Cell", a0, a1, 0, 1, 2 + 8 * j, 10 + 8 * j, pal.wallB, fc, false, pb) end
				end
			end
		end
		-- drips: heights cycle 3, 6, 3, 0 along k, hanging from the cap's underside, 4 wide at [8k+2, 8k+6]
		local HT = { 3, 6, 3, 0 }
		for k = math.floor((o.decA0 - 2) / 8), math.floor((o.decA1 - 6) / 8) do
			local h = HT[k % 4 + 1]
			local a0, a1 = 8 * k + 2, 8 * k + 6
			if h > 0 and a0 >= o.decA0 and a1 <= o.decA1 then
				piece("Drip", a0, a1, 0, 2, capBottom - h, capBottom, (k % 2 == 0) and pal.capB or pal.capA, fc)
			end
		end
	end
	return { parts = made, pilasters = #pil }
end

-- ---------------------------------------------------------------------------------------------------- z-fighting scan
-- Every visible, axis-aligned Block part in Workspace (bosses are imported meshes, never scanned). Two parts are a pair when a
-- face of one lies within tol of a face of the other with the SAME facing and the two faces overlap in area. Sorted sweep on X.
function WK.zfight(tol)
	local boxes, skipped = {}, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Part") and d.Shape == Enum.PartType.Block and d.Transparency < 1 then
			local m = d:FindFirstAncestorWhichIsA("Model")
			local inBoss = m ~= nil and m:GetAttribute("CreatureId") ~= nil
			if not inBoss then
				local cf = d.CFrame
				local ax, ok = {}, true
				for i, v in ipairs({ cf.RightVector, cf.UpVector, cf.LookVector }) do
					local k
					for a, c in ipairs({ v.X, v.Y, v.Z }) do
						if math.abs(math.abs(c) - 1) < 1e-3 then k = a end
					end
					if not k then ok = false; break end
					ax[i] = k
				end
				if ok then
					local sz = {}
					sz[ax[1]] = d.Size.X; sz[ax[2]] = d.Size.Y; sz[ax[3]] = d.Size.Z
					local p = cf.Position
					local pos = { p.X, p.Y, p.Z }
					local lo, hi = {}, {}
					for a = 1, 3 do lo[a] = pos[a] - sz[a] / 2; hi[a] = pos[a] + sz[a] / 2 end
					table.insert(boxes, { part = d, lo = lo, hi = hi })
				else
					skipped += 1
				end
			end
		end
	end
	table.sort(boxes, function(a, b) return a.lo[1] < b.lo[1] end)
	local found = {}
	for i = 1, #boxes do
		local A = boxes[i]
		for j = i + 1, #boxes do
			local B = boxes[j]
			if B.lo[1] > A.hi[1] + tol then break end
			local nr = true
			for a = 2, 3 do
				if A.lo[a] > B.hi[a] + tol or B.lo[a] > A.hi[a] + tol then nr = false; break end
			end
			if nr then
				for a = 1, 3 do
					local o1, o2 = a % 3 + 1, (a + 1) % 3 + 1
					local ov1 = math.min(A.hi[o1], B.hi[o1]) - math.max(A.lo[o1], B.lo[o1])
					local ov2 = math.min(A.hi[o2], B.hi[o2]) - math.max(A.lo[o2], B.lo[o2])
					if ov1 > 0.01 and ov2 > 0.01 then
						local dMin, dMax = math.abs(A.lo[a] - B.lo[a]), math.abs(A.hi[a] - B.hi[a])
						if dMin < tol then table.insert(found, { A.part, B.part, ("-%s face, gap %.3f"):format(({ "X", "Y", "Z" })[a], dMin) }) end
						if dMax < tol then table.insert(found, { A.part, B.part, ("+%s face, gap %.3f"):format(({ "X", "Y", "Z" })[a], dMax) }) end
					end
				end
			end
		end
	end
	return found, #boxes, skipped
end

return WK
