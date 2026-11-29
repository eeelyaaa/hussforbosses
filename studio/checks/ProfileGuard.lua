if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G0 (scripter-g0, 2026-11-28): the manager's Studio profile is never wiped or reset (STANDING RULE). Every gate
-- that runs play-mode checks does: back up -> run (on the stand-in store, checks/StandIn.lua) -> restore -> verify.
-- EDIT MODE, holding the `studio` lock. The mode is the Studio-script switch Workspace.HFB_ProfileGuard (cleared here):
--   workspace:SetAttribute("HFB_ProfileGuard", "backup");  require(game.ServerStorage.DevSync:Clone()).run("checks/ProfileGuard.lua")
--   backup   reads HFB_Studio_Players/player_<you> and writes an exact copy to HFB_Studio_ProfileBackups/<key>_<tag>
--            (tag = Workspace.HFB_ProfileGuardTag, default "latest"); prints the summary (power, cash, rebirths, bosses)
--   verify   the live record equals the backup (deep equal, every key); PASS / FAIL with the first difference
--   restore  writes the backup back to the live key (one UpdateAsync), then verifies
--   show     prints the live record's summary only
-- The user id is Studio's signed-in user (StudioService), else the only key in the store. Never writes anything but
-- the backup key and (restore) the live key with the backup's exact content.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local mode = workspace:GetAttribute("HFB_ProfileGuard") or "show"
local tag = workspace:GetAttribute("HFB_ProfileGuardTag") or "latest"
workspace:SetAttribute("HFB_ProfileGuard", nil)
workspace:SetAttribute("HFB_ProfileGuardTag", nil)

local LIVE = ("HFB_%s_%s"):format(Config.Env, "Players") -- the real store, never Config.Data.STORE_BASE (a check may have moved it)
local live = DataStoreService:GetDataStore(LIVE)
local backups = DataStoreService:GetDataStore(("HFB_%s_ProfileBackups"):format(Config.Env))

local uid = nil
pcall(function() uid = game:GetService("StudioService"):GetUserId() end)
if not uid or uid <= 0 then
	local pages = live:ListKeysAsync()
	local keys = {}
	for _, k in ipairs(pages:GetCurrentPage()) do table.insert(keys, k.KeyName) end
	assert(#keys == 1, "ProfileGuard: no Studio user id and " .. #keys .. " keys in " .. LIVE)
	uid = tonumber(keys[1]:match("(%d+)$"))
end
local KEY = Config.Data.KEY_PREFIX .. tostring(uid)
local BKEY = KEY .. "_" .. tag

local function read(ds, key)
	local opts = Instance.new("DataStoreGetOptions")
	opts.UseCache = false
	return ds:GetAsync(key, opts)
end
local function summary(r)
	if type(r) ~= "table" then return "nil" end
	local cash = r.cash
	if type(cash) == "table" then cash = HttpService:JSONEncode(cash) end
	return ("v%s power=%s cash=%s boughtCash=%s rebirths=%s bosses=%d crate=%d zonesBeaten=%s pets=%s lock=%s leftAt=%s bytes=%d"):format(
		tostring(r.version), tostring(r.power), tostring(cash), tostring(r.boughtCash), tostring(r.rebirths),
		type(r.bosses) == "table" and #r.bosses or -1, type(r.crate) == "table" and #r.crate or -1,
		HttpService:JSONEncode(r.zonesBeaten or {}), HttpService:JSONEncode(r.petsShown or {}),
		r.lock and HttpService:JSONEncode(r.lock) or "none", tostring(r.leftAt), #HttpService:JSONEncode(r))
end
local function diff(a, b, path)
	if type(a) ~= type(b) then return path .. " type " .. type(a) .. " vs " .. type(b) end
	if type(a) ~= "table" then
		if a ~= b then return path .. " " .. tostring(a) .. " vs " .. tostring(b) end
		return nil
	end
	for k, v in pairs(a) do
		local d = diff(v, b[k], path .. "." .. tostring(k))
		if d then return d end
	end
	for k in pairs(b) do
		if a[k] == nil then return path .. "." .. tostring(k) .. " only in the second" end
	end
	return nil
end

if mode == "show" then
	print("ProfileGuard: live " .. LIVE .. "/" .. KEY .. " " .. summary(read(live, KEY)))
elseif mode == "backup" then
	local r = read(live, KEY)
	assert(type(r) == "table", "ProfileGuard: no live record to back up at " .. KEY)
	backups:SetAsync(BKEY, r)
	local b = read(backups, BKEY)
	local d = diff(r, b, "rec")
	print(("ProfileGuard: %s backup %s -> ProfileBackups/%s %s"):format(d == nil and "PASS" or "FAIL", KEY, BKEY, d or ""))
	print("ProfileGuard: live " .. summary(r))
	print("ProfileGuard: JSON " .. HttpService:JSONEncode(r))
elseif mode == "verify" or mode == "restore" then
	local b = read(backups, BKEY)
	assert(type(b) == "table", "ProfileGuard: no backup at " .. BKEY)
	if mode == "restore" then
		live:UpdateAsync(KEY, function()
			return b
		end)
		print("ProfileGuard: restored " .. KEY .. " from ProfileBackups/" .. BKEY)
	end
	local r = read(live, KEY)
	local d = diff(b, r, "rec")
	print(("ProfileGuard: %s live equals the backup%s"):format(d == nil and "PASS" or "FAIL", d and (" (first difference " .. d .. ")") or ""))
	print("ProfileGuard: backup " .. summary(b))
	print("ProfileGuard: live   " .. summary(r))
else
	print("ProfileGuard: FAIL unknown mode " .. tostring(mode))
end
