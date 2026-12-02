if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- AdminGiftLiveProbe (scripter-presave3, 2026-12-02): the CLIENT half of checks/AdminGiftLive.lua ("a non-creator gets nothing of ADMIN-GIFT").
-- Installed by AdminGiftLive's edit step as StarterPlayerScripts.HFB_AdminGiftProbe (guard line stripped: a client may run before the
-- attribute replicates); removed by its cleanup step. Play with HFB_AdminAs = "other" set in edit mode BEFORE Play (the Studio player is
-- the creator), so this client is a non-creator from its first frame. From the join it counts every GiftAccess / GiftState / Gifted it
-- receives; when the server sets Workspace.HFB_GiftProbeGo it reads PlayerGui and Ui/AdminGift, presses the panel's own entry points
-- (toggle and open, what T / R1 / the button call), fires Profile.Gift once per action, waits, and reports ONE line through
-- Profile.TestReport { name = "adminGiftLive", json }.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local got = { GiftAccess = 0, GiftState = 0, Gifted = 0, accessOn = 0 }
for _, name in ipairs({ "GiftAccess", "GiftState", "Gifted" }) do
	task.spawn(function()
		local ok, r = pcall(Net.get, "Profile", name)
		if ok and r then
			r.OnClientEvent:Connect(function(p)
				got[name] += 1
				if name == "GiftAccess" and type(p) == "table" and p.on == true then got.accessOn += 1 end
			end)
		end
	end)
end
while workspace:GetAttribute("HFB_GiftProbeGo") ~= true do
	task.wait(0.2)
end
local r = {}
local pg = lp:WaitForChild("PlayerGui")
local function giftUi()
	local names = {}
	for _, d in ipairs(pg:GetDescendants()) do
		if string.find(string.lower(d.Name), "gift", 1, true) then table.insert(names, d:GetFullName():sub(-80)) end
	end
	return names
end
r.uiBefore = giftUi()
local sps = lp:WaitForChild("PlayerScripts")
local mod = sps:FindFirstChild("AdminGift", true)
local AG = nil
if mod and mod:IsA("ModuleScript") then
	local ok, m = pcall(require, mod)
	AG = ok and m or nil
end
r.mod = AG ~= nil
if AG then
	r.access = AG.hasAccess()
	r.button = AG.button() ~= nil
	r.openBefore = AG.isOpen()
	-- the keybind (T / R1) and the button call toggle; open is the panel's only door
	pcall(AG.toggle)
	pcall(AG.open)
	task.wait(0.3)
	r.openAfter = AG.isOpen()
	r.buttonAfter = AG.button() ~= nil
end
r.uiAfterPress = giftUi()
-- every Profile.Gift action from this client, spaced under the Net rate
local okG, gift = pcall(Net.get, "Profile", "Gift")
local fired = 0
if okG and gift then
	local uid = lp.UserId
	local calls = {
		{ action = "list" },
		{ action = "give", userId = uid, petId = "pet_cash" },
		{ action = "remove", userId = uid, petId = "pet_cash" },
		{ action = "peek", userId = 3201111213 },
		{ action = "pend", userId = 3201111213, petId = "pet_zoom" },
		{ action = "unpend", userId = 3201111213, petId = "pet_zoom" },
		{ action = "give", userId = uid, petId = "pet_nope" },
		"junk",
	}
	for _, c in ipairs(calls) do
		gift:FireServer(c)
		fired += 1
		task.wait(0.35)
	end
end
r.fired = fired
task.wait(2.5)
r.got = got
r.uiEnd = giftUi()
if AG then r.accessEnd = AG.hasAccess() end
local json = HttpService:JSONEncode(r)
local okR, rep = pcall(Net.get, "Profile", "TestReport")
if okR and rep then
	rep:FireServer({ name = "adminGiftLive", json = string.sub(json, 1, 1000) })
end
