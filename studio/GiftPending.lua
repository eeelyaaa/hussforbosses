if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- GiftPending (ADMIN-GIFT, TEAM CALL ADMIN-GIFT-2; scripter-gift, 2026-12-02): a PENDING pet gift for a UserId, written from Studio, for a
-- player who is not in any server you are in. The game gives it when that player's profile next loads on a server running the
-- ADMIN-GIFT build (Systems/AdminGift.applyPending: saved, toast "<creator> gave you <pet>!", then the entry is cleared).
-- This is the ONLY Studio path that touches the LIVE pending store ("HFB_Live_PendingGifts"); it never touches a player's save.
-- EDIT MODE, holding the studio lock, after a DevSync of src/. Arguments are Workspace attributes (Studio-script switches, team/test-hooks.md);
-- the script reads and CLEARS them first, and refuses unless every one is given:
--   HFB_GiftUser  = the UserId (a whole number >= 1)
--   HFB_GiftPets  = pet ids, comma separated, from Config.Pets.ORDER (e.g. "pet_zoom,pet_focus"); ignored by mode "read"
--   HFB_GiftStore = "Live" (the published game) or "Studio" (Studio test servers). No default.
--   HFB_GiftMode  = "write" (add the pets), "cancel" (take them out of the entry) or "read" (print the entry only)
-- Example (the manager's request, 2026-12-02: Rocket Duck and Zen Panda for UserId 3201111213):
--   workspace:SetAttribute("HFB_GiftUser", 3201111213); workspace:SetAttribute("HFB_GiftPets", "pet_zoom,pet_focus")
--   workspace:SetAttribute("HFB_GiftStore", "Live"); workspace:SetAttribute("HFB_GiftMode", "write")
--   require(game.ServerStorage.DevSync:Clone()).run("GiftPending.lua")
-- Prints the user's name (Players:GetNameFromUserIdAsync) to confirm the id, writes with UpdateAsync, then reads the entry back.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local NAMES = { "HFB_GiftUser", "HFB_GiftPets", "HFB_GiftStore", "HFB_GiftMode" }
local args = {}
for _, n in ipairs(NAMES) do
	args[n] = workspace:GetAttribute(n)
	workspace:SetAttribute(n, nil)
end

local Config = require(RS.Shared.Config) :: any
local AdminGift = require(SSS.Systems.AdminGift) :: any

local function refuse(why)
	print("GiftPending REFUSED: " .. why .. " (nothing written; see the header for the arguments)")
	error("GiftPending: refused", 0)
end

local mode = args.HFB_GiftMode
if mode ~= "write" and mode ~= "cancel" and mode ~= "read" then
	refuse("HFB_GiftMode must be write, cancel or read; got " .. tostring(mode))
end
local env = args.HFB_GiftStore
if env ~= "Live" and env ~= "Studio" then
	refuse("HFB_GiftStore must be Live or Studio; got " .. tostring(env))
end
local userId = args.HFB_GiftUser
if typeof(userId) ~= "number" or userId ~= userId or userId < 1 or userId % 1 ~= 0 or userId > 1e15 then
	refuse("HFB_GiftUser must be a whole number >= 1; got " .. tostring(userId))
end
local pets = {}
if mode ~= "read" then
	if typeof(args.HFB_GiftPets) ~= "string" or args.HFB_GiftPets == "" then
		refuse("HFB_GiftPets must list pet ids (Config.Pets.ORDER: " .. table.concat(Config.Pets.ORDER, ",") .. ")")
	end
	for id in string.gmatch(args.HFB_GiftPets, "[^,%s]+") do
		if not table.find(Config.Pets.ORDER, id) then
			refuse("not a pet id: " .. id .. " (Config.Pets.ORDER: " .. table.concat(Config.Pets.ORDER, ",") .. ")")
		end
		if not table.find(pets, id) then
			table.insert(pets, id)
		end
	end
	if #pets == 0 then
		refuse("no pet ids in HFB_GiftPets")
	end
end

local okN, name = pcall(function()
	return Players:GetNameFromUserIdAsync(userId)
end)
print(("GiftPending: UserId %d is %s"):format(userId, if okN then "@" .. tostring(name) else "UNKNOWN (" .. tostring(name) .. ")"))
if not okN and mode ~= "read" then
	refuse("Roblox does not know UserId " .. tostring(userId))
end
-- the toast's "<from> gave you <pet>!": the creator's DISPLAY name (the account's user name differs), as the in-game gift sends
local okF, from = pcall(function()
	local info = game:GetService("UserService"):GetUserInfosByUserIdsAsync({ Config.Admin.CREATORS[1] })
	return info[1] and info[1].DisplayName
end)
if not (okF and typeof(from) == "string" and from ~= "") then
	local okU, un = pcall(function() return Players:GetNameFromUserIdAsync(Config.Admin.CREATORS[1]) end)
	from = if okU and typeof(un) == "string" then un else ""
end

local store = AdminGift.pendingStore(env)
print(("GiftPending: store %s, key %s, mode %s"):format(store.name, AdminGift.pendingKey(userId), mode))
if mode ~= "read" then
	local okW, res = AdminGift.writePending(store, userId, pets, from, mode == "cancel")
	if not okW then
		print("GiftPending FAIL: the write failed: " .. tostring(res))
		error("GiftPending: write failed", 0)
	end
	print(("GiftPending: %s %s (from %q)"):format(if mode == "cancel" then "took out" else "wrote", table.concat(pets, ","), from))
end
local okR, raw = store.get(userId)
if not okR then
	print("GiftPending FAIL: the read back failed: " .. tostring(raw))
	error("GiftPending: read failed", 0)
end
local e = AdminGift.cleanEntry(raw)
local list = {}
for _, id in ipairs(Config.Pets.ORDER) do
	if e.pets[id] then
		table.insert(list, ("%s (%s, from %q, at %d)"):format(id, tostring((require(RS.Shared.Skin) :: any).Names.pets[id]), e.pets[id].from, e.pets[id].at))
	end
end
print(("GiftPending: read back for %d: %s"):format(userId, if #list > 0 then table.concat(list, "; ") else "nothing waiting"))
if mode == "write" then
	local all = true
	for _, id in ipairs(pets) do
		all = all and e.pets[id] ~= nil
	end
	print(if all then "GiftPending PASS: every pet asked for is waiting" else "GiftPending FAIL: a pet asked for is not in the entry")
end
