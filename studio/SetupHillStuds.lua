if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RETIRED (M6-HP-1, builder-m6hills, 2026-11-30): the hills and mounds are no longer meshes; FillKit F.stepHill / F.stepMound build them from studded Block Parts
-- (the walls' own legacy stud), so the Hill_Step / Hill_Step_W / Mound_Step templates and their stud textures are unused. Kept for the record; it refuses to run.
error("RETIRED: SetupHillStuds.lua (M6-HP-1: the hills are studded Block Parts now; see team/verification/m6-hills-parts.md)", 0)
-- M6-KE (verification/m6-kit-e.md): gives the kit_e hill templates their stud texture, ONCE, after the kit_e import and BEFORE the
-- builds run. Each template MeshPart in ServerStorage.KitScratch (Hill_Step, Hill_Step_W, Mound_Step) gets one child
-- SurfaceAppearance "Studs" with the world stud maps from Tokens.stud (the same three group-owned images the `Stud` MaterialVariant
-- uses; nothing new uploaded): ColorMap = the baked colour map, NormalMap = the flipped normal map, RoughnessMap, AlphaMode TintMask.
-- F.mesh clones the template, so every built hill carries it; F.mesh then has to copy the hill's colour into SurfaceAppearance.Color
-- (the one-line FillKit change in m6-kit-e.md), because a SurfaceAppearance does not show MeshPart.Color.
-- The mesh UVs (kit_m6e.py) put one 4 x 4-stud tile per 4 x pitch nominal studs, so the tiling is in the mesh, not here.
-- Idempotent (replaces "Studs"). Needs the DevSync sync first (reads Skins.brickbrawl.Tokens).
--   require(game.ServerStorage.DevSync:Clone()).run("SetupHillStuds.lua")
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local tokMod = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl") and RS.Skins.brickbrawl:FindFirstChild("Tokens")
if not tokMod then error("SetupHillStuds: ReplicatedStorage.Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0) end
local S = require(tokMod).stud
local function url(id) return "rbxassetid://" .. tostring(id) end

local PIECES = { "Hill_Step", "Hill_Step_W", "Mound_Step" }
local failed = 0
local scratch = ServerStorage:FindFirstChild("KitScratch")
for _, piece in ipairs(PIECES) do
	local t = scratch and scratch:FindFirstChild(piece)
	if t and t:IsA("Model") then t = t:FindFirstChild(piece, true) end
	if not (t and t:IsA("MeshPart")) then
		print("FAIL " .. piece .. ": no MeshPart template in ServerStorage.KitScratch")
		failed += 1
	else
		local old = t:FindFirstChild("Studs")
		if old then old:Destroy() end
		local sa = Instance.new("SurfaceAppearance")
		sa.Name = "Studs"
		sa.ColorMap = url(S.worldColorBakedMapId)
		sa.NormalMap = url(S.normalFlip and S.worldNormalMapFlippedId or S.worldNormalMapId)
		sa.RoughnessMap = url(S.worldRoughMapId)
		sa.AlphaMode = Enum.AlphaMode.TintMask
		sa.Color = t.Color
		sa.Parent = t
		print(("PASS %s: SurfaceAppearance Studs (ColorMap %s) on %s"):format(piece, sa.ColorMap, t:GetFullName()))
	end
end
print(("SetupHillStuds: %d failed"):format(failed))
