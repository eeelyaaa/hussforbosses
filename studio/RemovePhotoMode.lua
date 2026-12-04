if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Takes the Studio-only photo helper out of the place (run before publishing; BuildPhotoMode.lua puts it back). Also clears the Photo hooks it leaves.
local n = 0
for _, p in ipairs({ { game.StarterPlayer.StarterPlayerScripts, "HFB_PhotoMode" }, { game.StarterPlayer.StarterPlayerScripts, "HFB_CamRig" }, { game.StarterPlayer.StarterPlayerScripts, "HFB_Shots" }, { game.StarterPlayer.StarterPlayerScripts, "HFB_PhotoModeClient" },
	{ game.StarterPlayer.StarterPlayerScripts, "HFB_PhotoProbe" }, { game.ServerScriptService, "HFB_PhotoModeServer" } }) do
	local x = p[1]:FindFirstChild(p[2]) if x then x:Destroy() n += 1 end
end
for _, a in ipairs({ "HFB_Photo", "HFB_PhotoVariant", "HFB_PhotoShot", "HFB_PhotoTimeScale", "HFB_PhotoRot90", "HFB_PhotoFrame", "HFB_PhotoFps", "HFB_PhotoBossId" }) do workspace:SetAttribute(a, nil) end
local left = 0
for _, p in ipairs({ game.StarterPlayer.StarterPlayerScripts, game.ServerScriptService }) do
	for _, d in ipairs(p:GetDescendants()) do if d.Name:find("^HFB_Photo") or d.Name == "HFB_CamRig" or d.Name == "HFB_Shots" then left += 1 end end
end
print(("RemovePhotoMode: %s %d photo scripts removed, %d left"):format(left == 0 and "PASS" or "FAIL", n, left))
