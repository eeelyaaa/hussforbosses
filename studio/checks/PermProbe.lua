if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- BUG-PERM-1 probe (scripter-permrate, 2026-12-01). EDIT MODE, read-only (makes throwaway instances, destroys them):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/PermProbe.lua")
-- For the three ids in the live error report and one neighbour each (a take or size that loads live): ContentProvider:PreloadAsync
-- status per id, MarketplaceService:GetProductInfo (type, creator, dates), the clip through KeyframeSequenceProvider, the meshes through
-- AssetService:CreateEditableMeshAsync? no: InsertService:CreateMeshPartAsync (the call the Base controller makes). It runs as the Studio
-- user (a group member with edit rights), so a per-experience permission problem for ordinary players can NOT show here: a Success
-- here only says the asset exists, is not moderated, and loads for the owner. Prints PROBE lines.
local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local InsertService = game:GetService("InsertService")
local RS = game:GetService("ReplicatedStorage")
local Skin = require(RS.Shared.Skin)

local S, M = Skin.Sounds, Skin.Models
local rows = {
	{ kind = "Sound", id = S.thud.bag1[1], note = "thud take 1 (LIVE: 95 x permission)" },
	{ kind = "Sound", id = S.thud.bag1[2], note = "thud take 2 (neighbour)" },
	{ kind = "Sound", id = S.thud.bag1[3], note = "thud take 3 (neighbour)" },
	{ kind = "Mesh", id = M.cashPile.S, note = "CashPile_S (LIVE: 5 x could not fetch)" },
	{ kind = "Mesh", id = M.cashPile.M, note = "CashPile_M (live: warned once)" },
	{ kind = "Mesh", id = M.cashPile.B, note = "CashPile_B (live: warned once)" },
	{ kind = "Animation", id = M.clips.jab3, note = "jab3 R15 (LIVE: 4 x failed to load)" },
	{ kind = "Animation", id = M.clips.bigThird, note = "bigThird R15 (neighbour)" },
	{ kind = "Animation", id = M.clipsR6.jab3, note = "jab3 R6 (neighbour)" },
}

local made = {}
for _, r in ipairs(rows) do
	local url = Skin.assetUrl(r.id) :: string
	local inst
	if r.kind == "Sound" then
		inst = Instance.new("Sound"); inst.SoundId = url
	elseif r.kind == "Animation" then
		inst = Instance.new("Animation"); inst.AnimationId = url
	else
		inst = Instance.new("SpecialMesh"); inst.MeshId = url
	end
	table.insert(made, inst)
	local status = "?"
	local t0 = os.clock()
	local okP, errP = pcall(function()
		ContentProvider:PreloadAsync({ inst }, function(_cid, st) status = st.Name end)
	end)
	local preload = okP and status or ("error " .. tostring(errP))
	local info = "?"
	local okI, pi = pcall(function() return MarketplaceService:GetProductInfo(r.id, Enum.InfoType.Asset) end)
	if okI and type(pi) == "table" then
		local c = pi.Creator or {}
		info = ("type=%s creator=%s:%s created=%s updated=%s public=%s"):format(tostring(pi.AssetTypeId), tostring(c.CreatorType), tostring(c.CreatorTargetId),
			tostring(pi.Created), tostring(pi.Updated), tostring(pi.IsPublicDomain))
	else
		info = "GetProductInfo failed: " .. tostring(pi)
	end
	local extra = ""
	if r.kind == "Animation" then
		local okK, ks = pcall(function() return KeyframeSequenceProvider:GetKeyframeSequenceAsync(url) end)
		if okK and ks then
			local markers, last = 0, 0
			for _, kf in ipairs(ks:GetKeyframes()) do
				last = math.max(last, kf.Time)
				for _, mk in ipairs(kf:GetMarkers()) do if mk.Name == "Hit" then markers += 1 end end
			end
			extra = (" keyframes=%d length=%.3f HitMarkers=%d"):format(#ks:GetKeyframes(), last, markers)
			ks:Destroy()
		else
			extra = " KeyframeSequence: " .. tostring(ks)
		end
	elseif r.kind == "Sound" then
		extra = (" TimeLength=%.3f IsLoaded=%s"):format(inst.TimeLength, tostring(inst.IsLoaded))
	else
		local okM, part = pcall(function() return InsertService:CreateMeshPartAsync(url, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic) end)
		extra = if okM and typeof(part) == "Instance" then (" CreateMeshPartAsync ok size=%s"):format(tostring(part.Size)) else " CreateMeshPartAsync failed: " .. tostring(part)
		if okM and typeof(part) == "Instance" then part:Destroy() end
	end
	print(("PROBE %s %d | %s | preload=%s (%.2f s) | %s |%s"):format(r.kind, r.id, r.note, preload, os.clock() - t0, info, extra))
end
for _, i in ipairs(made) do i:Destroy() end
print("PROBE done")
