if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Takes the Studio-only boss lab (the review line, M2-32, extended at M75-LAB) out of the place. RUN BEFORE ANY SAVE TO ROBLOX that a publish could come from;
-- BuildReviewLine.lua puts it back. Everything it builds is under ONE Model, Workspace.ReviewLine (floor, bosses, stands, signs, plates, dummies, the hub's BOSS LAB pad,
-- the lab's hub and jump pads and their spawn markers), plus three scripts (HFB_ReviewLine, HFB_ReviewLineDriver in StarterPlayerScripts; HFB_ReviewLineGuard in
-- ServerScriptService). Also clears the test switch Workspace.HFB_StartAtReviewLine. Check: checks/ReviewLine.lua (the removed half).
local SPS = game.StarterPlayer.StarterPlayerScripts
local o = workspace:FindFirstChild("ReviewLine") if o then o:Destroy() end
for _, p in ipairs({ { SPS, "HFB_ReviewLine" }, { SPS, "HFB_ReviewLineDriver" }, { game.ServerScriptService, "HFB_ReviewLineGuard" } }) do
	local x = p[1]:FindFirstChild(p[2]) if x then x:Destroy() end
end
if workspace:GetAttribute("HFB_StartAtReviewLine") ~= nil then workspace:SetAttribute("HFB_StartAtReviewLine", nil) end
print("RemoveReviewLine: PASS review line (the boss lab, its pads and scripts) removed")
