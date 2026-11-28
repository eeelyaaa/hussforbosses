if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- StudLook: the ONE place the world's stud look is applied (M3-11, TEAM CALL M3-11; recipe: verification/m3-10-stud-diagnosis.md).
-- The manager's look is Roblox's built-in legacy stud surface: Material Plastic, no MaterialVariant, SurfaceType.Studs on the
-- faces. Every studio/ build script gets it from here and never sets Material / MaterialVariant / *Surface itself.
-- Load it from a studio/ script (a studio script cannot require another over the sync, so it fetches the module itself):
--   local StudLook = (function() local m = Instance.new("ModuleScript") m.Name = "StudLook"
--     m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/StudLook.lua", true)
--     return require(m) end)()
-- API (all take plain instances; none uses the plugin or any upload):
--   StudLook.apply(part, opts?)        sets the look on one BasePart by what it is:
--       Part (Block) / WedgePart / CornerWedgePart  -> Plastic, MaterialVariant "", TopSurface Studs, BottomSurface Smooth,
--                                        the four side faces Studs when the part is >= 1 stud tall (a stud fits), else Smooth.
--       opts.faces = {"Top","Front",...} | "all" | "top"   override which faces carry studs (Bottom stays Smooth unless named)
--       Part with Shape Cylinder / Ball, MeshPart, UnionOperation  -> legacy studs cannot draw there, so SmoothPlastic + the
--                                        `Stud` MaterialVariant (Tokens.stud.variantName), surfaces Smooth
--       opts.smooth = true                 the style guide's smooth list: SmoothPlastic, no variant, every face Smooth
--       opts.neon = true                   Neon material, no variant, every face Smooth (lava, glowing rims)
--       returns the part
--   StudLook.tree(root, opts?)         apply to every BasePart under root (and root); opts.skip(part) -> true to leave one alone
--   StudLook.audit(root, opts?)        counts, no changes. opts.skip(part) as above, opts.smoothNames = {Name=true}. Returns
--       { parts, studded, variantMesh, smooth, bad = {parts that break the recipe}, fractional = {Block parts with a top side not
--         a whole number of studs}, invisible }.   A Block Part with Transparency 1 is ignored (blockers).
--   StudLook.variantName               "Stud"
-- A part's Color tints the studs; the stud grid is 1 stud, so build sizes in whole studs (audit lists the exceptions).
local StudLook = {}

local variantName = "Stud"
do
	local RS = game:GetService("ReplicatedStorage")
	local skins = RS:FindFirstChild("Skins")
	local tokMod = skins and skins:FindFirstChild("brickbrawl") and skins.brickbrawl:FindFirstChild("Tokens")
	if tokMod then
		local ok, T = pcall(require, tokMod)
		if ok and T.stud and T.stud.variantName then variantName = T.stud.variantName end
	end
end
StudLook.variantName = variantName

local SURF = Enum.SurfaceType
local FACES = { "Top", "Bottom", "Front", "Back", "Left", "Right" }
local SIDES = { "Front", "Back", "Left", "Right" }

local function setSurfaces(p, studFaces)
	for _, f in ipairs(FACES) do p[f .. "Surface"] = SURF.Smooth end
	for f in pairs(studFaces) do p[f .. "Surface"] = SURF.Studs end
end

local function isLegacyStudPart(p)
	if p:IsA("WedgePart") or p:IsA("CornerWedgePart") then return true end
	return p.ClassName == "Part" and p.Shape == Enum.PartType.Block
end

function StudLook.apply(p, opts)
	opts = opts or {}
	if opts.neon then
		p.Material = Enum.Material.Neon; p.MaterialVariant = ""; setSurfaces(p, {})
	elseif opts.smooth then
		p.Material = Enum.Material.SmoothPlastic; p.MaterialVariant = ""; setSurfaces(p, {})
	elseif isLegacyStudPart(p) then
		p.Material = Enum.Material.Plastic; p.MaterialVariant = ""
		local studs = { Top = true }
		if opts.faces == "all" then
			for _, f in ipairs(FACES) do studs[f] = true end
		elseif opts.faces == "top" then
			-- top only
		elseif type(opts.faces) == "table" then
			studs = {}
			for _, f in ipairs(opts.faces) do studs[f] = true end
		elseif p.Size.Y >= 1 then
			for _, f in ipairs(SIDES) do studs[f] = true end
		end
		setSurfaces(p, studs)
	else
		p.Material = Enum.Material.SmoothPlastic; p.MaterialVariant = variantName; setSurfaces(p, {})
	end
	return p
end

function StudLook.tree(root, opts)
	opts = opts or {}
	local n = 0
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in ipairs(list) do
		if d:IsA("BasePart") and d.Name ~= "Terrain" and not (opts.skip and opts.skip(d)) then StudLook.apply(d, opts); n += 1 end
	end
	return n
end

local function whole(x) return math.abs(x - math.floor(x + 0.5)) < 1e-3 end

function StudLook.audit(root, opts)
	opts = opts or {}
	local r = { parts = 0, studded = 0, variantMesh = 0, smooth = 0, invisible = 0, bad = {}, fractional = {} }
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in ipairs(list) do
		if d:IsA("BasePart") and d.Name ~= "Terrain" and not (opts.skip and opts.skip(d)) then
			if d.Transparency >= 1 then
				r.invisible += 1
			else
				r.parts += 1
				local smoothOk = d.MaterialVariant == "" and d.Material == Enum.Material.SmoothPlastic or d.Material == Enum.Material.Neon
				if opts.smoothNames and opts.smoothNames[d.Name] then
					r.smooth += 1
					if not (smoothOk and d.TopSurface == SURF.Smooth) then table.insert(r.bad, d) end
				elseif isLegacyStudPart(d) then
					if d.Material == Enum.Material.Plastic and d.MaterialVariant == "" and d.TopSurface == SURF.Studs and d.BottomSurface == SURF.Smooth then
						r.studded += 1
						local s = d.Size
						local top = d:IsA("Part") and d.Size
						if top and not (whole(s.X) and whole(s.Z)) then table.insert(r.fractional, d) end
					else
						table.insert(r.bad, d)
					end
				else
					if d.MaterialVariant == variantName then r.variantMesh += 1 else table.insert(r.bad, d) end
				end
			end
		end
	end
	return r
end

return StudLook
