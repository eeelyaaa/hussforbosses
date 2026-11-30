if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RETIRED (M6-HP-1, builder-m6hills, 2026-11-30): the hills and mounds are no longer meshes; FillKit F.stepHill / F.stepMound build them from studded Block Parts
-- (the walls' own legacy stud), so the Hill_Step / Hill_Step_W / Mound_Step templates and their stud textures are unused. Kept for the record; it refuses to run.
error("RETIRED: ProbeHillStuds.lua (M6-HP-1: the hills are studded Block Parts now; see team/verification/m6-hills-parts.md)", 0)
-- M6-KE probe (verification/m6-kit-e.md): which way of putting the stud texture on the kit_e hills draws evenly sized, tinted studs.
-- Run it once to BUILD Workspace.HFB_ProbeHillStuds (a platform at Y 400 over the origin, out of everyone's way), look at it with the
-- camera, then run it again to DELETE it (the folder's presence is the toggle; no attribute is touched). Never save the place with it.
-- Needs the kit_e templates in ServerStorage.KitScratch (Hill_Step, Hill_Step_W, Mound_Step) and the DevSync sync (Tokens).
-- Same zone mountain box 40 x 65 x 30 four times, left to right, in the grass colour of Zones.Z1 Hill1L, a legacy-stud wall beside:
--   A  SurfaceAppearance "Studs" (TintMask, SurfaceAppearance.Color = the hill colour)           <- the recommended route (UVs)
--   B  no SurfaceAppearance, MaterialVariant "Stud" (SmoothPlastic + variant, MeshPart.Color)     <- the variant on the mesh UVs
--   C  no SurfaceAppearance, five Texture children (Top, Front, Back, Left, Right), baked colour map, StudsPerTileU/V 8 (= 2-stud
--      studs in world space whatever the box), Color3 = the hill colour                           <- projection, ignores the UVs
--   D  A's route on Hill_Step_W at the band 2 box 90 x 50 x 60, and on Mound_Step 12 x 3.5 x 6 on a wall cap (1:1)
-- Look for: A/B/C studs evenly sized and square on the ledges AND the risers; tinted green (not white/grey); C: no smears on the
-- faces at 90 degrees to a Texture's face. Pick the best, write it in m6-kit-e.md.
--   require(game.ServerStorage.DevSync:Clone()).run("ProbeHillStuds.lua")
local old = workspace:FindFirstChild("HFB_ProbeHillStuds")
if old then
	old:Destroy()
	print("PASS probe removed")
else
	local ServerStorage = game:GetService("ServerStorage")
	local RS = game:GetService("ReplicatedStorage")
	local S = require(RS.Skins.brickbrawl.Tokens).stud
	local StudLook = (function() local m = Instance.new("ModuleScript") m.Name = "StudLook"
		m.Source = game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/lib/StudLook.lua", true)
		return require(m) end)()
	local function url(id) return "rbxassetid://" .. tostring(id) end
	local function tpl(piece)
		local t = ServerStorage.KitScratch:FindFirstChild(piece)
		if t and t:IsA("Model") then t = t:FindFirstChild(piece, true) end
		assert(t and t:IsA("MeshPart"), "no template " .. piece)
		return t
	end
	local ref = workspace:FindFirstChild("Hill1L", true)
	local grass = ref and ref.Color or workspace.Terrain:GetMaterialColor(Enum.Material.Grass)
	local wallRef = workspace:FindFirstChild("Zones") and workspace.Zones:FindFirstChildWhichIsA("BasePart", true)
	local F = Instance.new("Folder"); F.Name = "HFB_ProbeHillStuds"; F.Parent = workspace
	local Y = 400
	local plat = Instance.new("Part"); plat.Name = "Platform"; plat.Anchored = true; plat.Size = Vector3.new(400, 2, 160)
	plat.CFrame = CFrame.new(0, Y - 1, 0); plat.Color = grass; StudLook.apply(plat, { faces = "top" }); plat.Parent = F
	local wall = Instance.new("Part"); wall.Name = "LegacyWall"; wall.Anchored = true; wall.Size = Vector3.new(24, 14, 4)
	wall.CFrame = CFrame.new(-150, Y + 7, -40); wall.Color = wallRef and wallRef.Color or grass; StudLook.apply(wall); wall.Parent = F
	local function hill(piece, name, x, z, size, route)
		local p = tpl(piece):Clone()
		p.Name = name; p.Anchored = true; p.CanCollide = false; p.Size = size
		p.CFrame = CFrame.new(x, Y - 0.3 + size.Y / 2, z); p.Color = grass
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if route == "SA" then
			if not sa then
				sa = Instance.new("SurfaceAppearance"); sa.Name = "Studs"
				sa.ColorMap = url(S.worldColorBakedMapId); sa.NormalMap = url(S.worldNormalMapFlippedId); sa.RoughnessMap = url(S.worldRoughMapId)
				sa.AlphaMode = Enum.AlphaMode.TintMask; sa.Parent = p
			end
			sa.Color = grass
			p.Material = Enum.Material.SmoothPlastic; p.MaterialVariant = ""
		else
			if sa then sa:Destroy() end
			if route == "VAR" then
				p.Material = Enum.Material.SmoothPlastic; p.MaterialVariant = S.variantName
			else
				p.Material = Enum.Material.SmoothPlastic; p.MaterialVariant = ""
				for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
					local tx = Instance.new("Texture"); tx.Texture = url(S.worldColorBakedMapId); tx.Face = face
					tx.StudsPerTileU = 8; tx.StudsPerTileV = 8; tx.Color3 = grass; tx.Parent = p
				end
			end
		end
		p.Parent = F
		return p
	end
	local Z = Vector3.new(40, 65, 30)
	hill("Hill_Step", "A_SurfaceAppearance", -100, 20, Z, "SA")
	hill("Hill_Step", "B_MaterialVariant", -40, 20, Z, "VAR")
	hill("Hill_Step", "C_Textures", 20, 20, Z, "TEX")
	hill("Hill_Step_W", "D_W_SurfaceAppearance", 120, 20, Vector3.new(90, 50, 60), "SA")
	local cap = Instance.new("Part"); cap.Name = "WallCap"; cap.Anchored = true; cap.Size = Vector3.new(30, 14, 6)
	cap.CFrame = CFrame.new(-150, Y + 7, 30); cap.Color = wall.Color; StudLook.apply(cap); cap.Parent = F
	local m = hill("Mound_Step", "D_Mound_SurfaceAppearance", -150, 30, Vector3.new(12, 3.5, 6), "SA")
	m.CFrame = CFrame.new(-150, Y + 14 - 0.3 + 3.5 / 2, 30)
	print("PASS probe built at Y 400 over the origin: A SA, B variant, C textures, D band 2 + mound. Run again to remove.")
end
