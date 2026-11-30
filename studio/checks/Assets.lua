if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3 gate row G10 (written at M4 integration, scripter-integ2, 2026-11-28): every asset id in the brickbrawl skin loads and belongs to
-- the group. EDIT MODE, holding the `studio` lock, after a sync:  require(game.ServerStorage.DevSync:Clone()).run("checks/Assets.lua")
-- Walks every table of Skins/brickbrawl (Icons, Sounds incl. m4, Models, Tokens, Effects, Lighting, Dressing): a whole number >= 1e6 is an
-- asset id; 0 where an id belongs (an Icons key, a sound's id / ids, an `*Id` / `*id` key) is "not uploaded yet" and only LISTED.
-- For each id: MarketplaceService:GetProductInfo (creator = group 432262304, the place's owner) and ContentProvider:PreloadAsync on its
-- content string (status Success). Prints PASS/FAIL rows, a NOTUPLOADED line per skin table and a summary; changes nothing.
-- The "is it in team/assets.md" half is the repo scan `python tools/check_assets.py` (Studio cannot read the repo's team/ files).
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")
local RS = game:GetService("ReplicatedStorage")
local Skin = require(RS.Shared.Skin)
local GROUP = 432262304

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("Assets: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" [" .. tostring(detail) .. "]") or ""))
end

local skin = Skin.load("brickbrawl")
local ids, zeros = {}, {}
local order = {}
-- M6-G1 (CT-1's patch): skin rows with `store = true` hold Creator Store ids the game references (music, blocker 4), not group
-- uploads: listed and load-tested, never counted as "not owned".
local storeIds = {}
local function isIdKey(k) return type(k) == "string" and (k:match("[Ii]d$") ~= nil or k == "ids") end
local function walk(t, path, idContext, seen, store)
	if seen[t] then return end
	seen[t] = true
	local st = store or t.store == true
	for k, v in pairs(t) do
		local p = path .. "." .. tostring(k)
		if type(v) == "number" then
			local ctxId = idContext or isIdKey(k)
			if v >= 1e6 and v == math.floor(v) then
				if not ids[v] then ids[v] = p; table.insert(order, v) end
				if st then storeIds[v] = true end
			elseif v == 0 and ctxId then
				table.insert(zeros, p)
			end
		elseif type(v) == "table" then
			walk(v, p, idContext or k == "ids", seen, st)
		end
	end
end
for _, part in ipairs({ "Icons", "Sounds", "Models", "Tokens", "Effects", "Lighting", "Dressing" }) do
	local t = skin[part]
	if type(t) == "table" then walk(t, part, part == "Icons", {}) end
end
table.sort(order)
table.sort(zeros)

local TYPES = { [1] = "Image", [3] = "Audio", [4] = "Mesh", [10] = "Model", [13] = "Decal", [24] = "Animation", [40] = "MeshPart" }
local byType, notOwned, notLoaded, ownerOf, failOf = {}, {}, {}, {}, {}
for i, id in ipairs(order) do
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.Asset)
	local owned = ok and type(info) == "table" and info.Creator and info.Creator.CreatorType == "Group" and info.Creator.CreatorTargetId == GROUP
	local tname = ok and type(info) == "table" and (TYPES[info.AssetTypeId] or tostring(info.AssetTypeId)) or "?"
	byType[tname] = (byType[tname] or 0) + 1
	if not owned and not storeIds[id] then table.insert(notOwned, ("%s %d (%s)"):format(ids[id], id, ok and (info.Creator and (tostring(info.Creator.CreatorType) .. " " .. tostring(info.Creator.CreatorTargetId)) or "no creator") or tostring(info):sub(1, 60))) end
	-- preload through an instance of the asset's own kind (a bare content string fails for some kinds in edit mode), one retry
	local url = Skin.assetUrl(id) :: string
	local inst
	if tname == "Audio" then inst = Instance.new("Sound"); inst.SoundId = url
	elseif tname == "Mesh" or tname == "MeshPart" then inst = Instance.new("SpecialMesh"); inst.MeshId = url
	elseif tname == "Animation" then inst = Instance.new("Animation"); inst.AnimationId = url
	else inst = Instance.new("ImageLabel"); inst.Image = url end
	local status
	for _ = 1, 2 do
		status = nil
		pcall(function() ContentProvider:PreloadAsync({ inst }, function(_, st) status = st end) end)
		if status == Enum.AssetFetchStatus.Success then break end
		task.wait(0.3)
	end
	inst:Destroy()
	if status ~= Enum.AssetFetchStatus.Success then table.insert(notLoaded, ("%s %d %s (%s)"):format(ids[id], id, tname, tostring(status))) end
	if not owned and not storeIds[id] then ownerOf[tname] = (ownerOf[tname] or 0) + 1 end
	if status ~= Enum.AssetFetchStatus.Success then failOf[tname] = (failOf[tname] or 0) + 1 end
	if i % 20 == 0 then task.wait(0.2) end
end
local tsum = {}
for k, n in pairs(byType) do table.insert(tsum, k .. " " .. n) end
table.sort(tsum)
print(("Assets: %d non-zero ids in the skin (%s); %d places hold 0 (not uploaded yet)"):format(#order, table.concat(tsum, ", "), #zeros))
do
	local s = {}
	for id in pairs(storeIds) do table.insert(s, ids[id] .. " " .. id) end
	table.sort(s)
	print(("Assets: STORE %d referenced Creator Store ids (not group-owned by design): %s"):format(#s, table.concat(s, "; ")))
end
local function bytype(t) local o = {} for k, n in pairs(t) do table.insert(o, k .. " " .. n) end table.sort(o) return table.concat(o, ", ") end
print(("Assets: not owned by the group, by type: %s; not loaded, by type: %s"):format(bytype(ownerOf), bytype(failOf)))
check(#notOwned == 0, ("every non-zero id belongs to the group %d (GetProductInfo)"):format(GROUP), #notOwned > 0 and table.concat(notOwned, "; "):sub(1, 900) or nil)
check(#notLoaded == 0, "every non-zero id loads (ContentProvider:PreloadAsync status Success)", #notLoaded > 0 and table.concat(notLoaded, "; "):sub(1, 900) or nil)
-- the 0s, grouped by table (a list, not a failure)
local groups = {}
for _, z in ipairs(zeros) do
	local g = z:match("^(%w+)") or "?"
	local sub = z:match("^%w+%.m4%.") and "Sounds.m4" or g
	groups[sub] = groups[sub] or {}
	table.insert(groups[sub], z)
end
for g, list in pairs(groups) do
	local keys = {}
	for _, z in ipairs(list) do table.insert(keys, (z:gsub("^" .. g:gsub("%.", "%%.") .. "%.", ""))) end
	print(("Assets: NOTUPLOADED %s %d: %s"):format(g, #list, table.concat(keys, ", "):sub(1, 1500)))
end
print(("Assets: %d passed, %d failed"):format(passed, failed))
