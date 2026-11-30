if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-SAVE-FIX real-play probe (A3, A2): a LocalScript the gate puts in StarterPlayer.StarterPlayerScripts before play (stand-in store,
-- HFB_AgentGuard armed) and removes after. At 12 s it reports, through Profile.TestReport "savefix", what the REAL client shows:
--   * per key: the server's price (Controllers/Shop.robuxPrice, from Shop.Prices) and the button's number (Ui/Shop.price);
--   * whether the profile is saving (Profile.Changed saving, as the HUD reads it).
-- Expected (live lookup in Studio, API access on): every key with a dashboard id has srv = ui = the dashboard price; a key whose read
-- failed has srv = nil and ui = the skin fallback. The gate compares the srv numbers with the server's Shop.cachedPrice.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SPS = Players.LocalPlayer:WaitForChild("PlayerScripts")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local saving = nil
pcall(function()
	Net.get("Profile", "Changed").OnClientEvent:Connect(function(p)
		if type(p) == "table" and p.saving ~= nil then saving = p.saving end
	end)
end)
task.wait(12)
local out = {}
local ok, err = pcall(function()
	local Ctl = require(SPS:WaitForChild("Controllers"):WaitForChild("Shop"))
	local Ui = require(SPS:WaitForChild("Ui"):WaitForChild("Shop"))
	for _, key in ipairs({ "pass_2x_cash", "pass_fast_carry", "pass_pet_vault", "product_cash_small", "product_spin_10" }) do
		table.insert(out, ("%s=%s/%s"):format(key:gsub("^%a+_", ""), tostring(Ctl.robuxPrice(key)), tostring(Ui.price(key))))
	end
end)
if not ok then table.insert(out, "error " .. tostring(err):sub(1, 200)) end
table.insert(out, "saving=" .. tostring(saving))
pcall(function()
	Net.get("Profile", "TestReport"):FireServer({ name = "savefix", json = table.concat(out, " "):sub(1, 1000) })
end)
