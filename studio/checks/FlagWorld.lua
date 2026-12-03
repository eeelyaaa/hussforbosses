if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- FlagWorld (M7 W2, scripter D, 2026-12-02; m7-contract section 4 Systems/FlagWorld, TEAM CALL M7-CT-8, W0-FLAGS rule 5; evidence
-- team/verification/m7-accept7-rotation-flagworld.md). PLAY MODE, installed by checks/W2DInstall.lua:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.FlagWorld)({ phase = "a" })
-- Needs the builder's folders in the place (studio/BuildZone7Tease.lua, studio/BuildMeterTube.lua: ServerStorage.FlagWorld.ZONE7_TEASE
-- and .HUSS_METER). Flags are moved with the HFB_Flag_<NAME> hooks (Features.onChanged), all cleared at the end.
--   W1 edit-time shape: nothing of a flag's world is in Workspace except through this system; the builder's pieces are where they belong
--   W2 HUSS_METER on (Studio): the MeterTube model in Workspace.FlagWorld.HUSS_METER, tag HFB_MeterTube kept, none left in ServerStorage
--   W3 ZONE7 on (Studio default): the tease is NOT shown (UNLESS); ZONE7 off: Cracks + LooseBricks in Workspace, the Big Bag parts get
--      tag HFB_Sway + Hinge + Axis, the BagSway Configuration stays in ServerStorage; ZONE7 on again: all of it undone exactly
--   W4 HUSS_METER off: the tube back in ServerStorage, Workspace.FlagWorld gone when nothing is shown; on again: back
--   W5 a Hide directive (a probe part) leaves Workspace while shown and returns to its parent after; an unknown flag folder stays put
--   W6 every directive in the place resolves (no FlagWorld notes)
--   W7 (M7.5, M75-CT) a Shift directive with Parts "*" moves a probe model's parts (nested too) by Shift while ZONE7 is shown and puts
--      them back on the exact CFrame after; a Hide "*" directive holds every part of a probe model and returns them
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local CS = game:GetService("CollectionService")
local FW = require(SSS.Systems.FlagWorld)

local ctx = L.begin("FlagWorld", ARGS)
local src = SS:FindFirstChild("FlagWorld")
local function ws(flag) local r = workspace:FindFirstChild("FlagWorld"); return r and r:FindFirstChild(flag) end
local function ss(flag) return src and src:FindFirstChild(flag) end
local function nonCfg(f) local n = 0; if f then for _, c in ipairs(f:GetChildren()) do if not c:IsA("Configuration") then n += 1 end end end; return n end
local function flag(name, v) L.hook(ctx, "Flag_" .. name, v); task.wait(0.4) end

L.check(ctx, "W1 the builder's folders exist: ServerStorage.FlagWorld.ZONE7_TEASE (with BagSway) and .HUSS_METER", ss("ZONE7_TEASE") ~= nil and ss("HUSS_METER") ~= nil and ss("ZONE7_TEASE"):FindFirstChild("BagSway") ~= nil)

-- W2
local tube = ws("HUSS_METER") and ws("HUSS_METER"):FindFirstChild("MeterTube")
L.check(ctx, "W2 HUSS_METER on: MeterTube in Workspace.FlagWorld.HUSS_METER with tag HFB_MeterTube; no piece left in ServerStorage", tube ~= nil and CS:HasTag(tube, "HFB_MeterTube") and nonCfg(ss("HUSS_METER")) == 0)

-- W3
local bag = workspace:FindFirstChild("Skyline") and workspace.Skyline:FindFirstChild("BigBag")
local names = {}
local cfg = ss("ZONE7_TEASE") and ss("ZONE7_TEASE"):FindFirstChild("BagSway")
for n in string.gmatch(cfg and cfg:GetAttribute("Parts") or "", "[^,%s]+") do table.insert(names, n) end
local function swayState()
	local tagged, attrs = 0, 0
	for _, n in ipairs(names) do
		local p = bag and bag:FindFirstChild(n, true)
		if p and CS:HasTag(p, "HFB_Sway") then tagged += 1 end
		if p and p:GetAttribute("Hinge") ~= nil and p:GetAttribute("Axis") ~= nil then attrs += 1 end
	end
	return tagged, attrs
end
local t0, a0 = swayState()
L.check(ctx, "W3a ZONE7 on (Studio default): the tease is not shown (no Workspace.FlagWorld.ZONE7_TEASE), the Big Bag untouched", ws("ZONE7_TEASE") == nil and t0 == 0 and a0 == 0 and FW.shown("ZONE7_TEASE") == false, ("tagged %d attrs %d"):format(t0, a0))
flag("ZONE7", "off")
local t1, a1 = swayState()
local w = ws("ZONE7_TEASE")
L.check(ctx, "W3b ZONE7 off: Cracks + LooseBricks in Workspace.FlagWorld.ZONE7_TEASE; nothing but BagSway left in ServerStorage",
	w ~= nil and w:FindFirstChild("Cracks") ~= nil and w:FindFirstChild("LooseBricks") ~= nil and nonCfg(ss("ZONE7_TEASE")) == 0 and ss("ZONE7_TEASE"):FindFirstChild("BagSway") ~= nil)
local p1 = bag and bag:FindFirstChild(names[1] or "", true)
L.check(ctx, ("W3c the %d Big Bag parts get HFB_Sway + Hinge (206,104,1476) + Axis (0,0,1)"):format(#names), #names == 8 and t1 == #names and a1 == #names and p1 ~= nil
	and p1:GetAttribute("Hinge") == Vector3.new(206, 104, 1476) and p1:GetAttribute("Axis") == Vector3.new(0, 0, 1), ("tagged %d attrs %d"):format(t1, a1))
flag("ZONE7", "on")
local t2, a2 = swayState()
L.check(ctx, "W3d ZONE7 on again: the overlay back in ServerStorage, tag and both attributes removed (the released Big Bag)", ws("ZONE7_TEASE") == nil and nonCfg(ss("ZONE7_TEASE")) == 2 and t2 == 0 and a2 == 0, ("tagged %d attrs %d"):format(t2, a2))
flag("ZONE7_TEASE", "off")
flag("ZONE7", "off")
L.check(ctx, "W3e ZONE7_TEASE off and ZONE7 off: still not shown (its own flag off)", ws("ZONE7_TEASE") == nil and select(1, swayState()) == 0)
workspace:SetAttribute("HFB_Flag_ZONE7", nil)
workspace:SetAttribute("HFB_Flag_ZONE7_TEASE", nil)
task.wait(0.4)

-- W4
flag("HUSS_METER", "off")
-- M75-MERGE rebase: since M7.5 ZONE7's world is shown in Studio by default (and ZONE7_TEASE Live), so Workspace.FlagWorld itself stays for
-- them; the row asks that nothing of HUSS_METER is left and that the root holds only flags still shown
local fwRoot = workspace:FindFirstChild("FlagWorld")
local othersOnly = true
if fwRoot then for _, c in ipairs(fwRoot:GetChildren()) do if c.Name == "HUSS_METER" or not FW.shown(c.Name) then othersOnly = false end end end
L.check(ctx, "W4a HUSS_METER off: the tube back in ServerStorage; Workspace.FlagWorld holds only flags still shown (none of HUSS_METER)", ws("HUSS_METER") == nil and nonCfg(ss("HUSS_METER")) == 1 and othersOnly)
flag("HUSS_METER", "on")
tube = ws("HUSS_METER") and ws("HUSS_METER"):FindFirstChild("MeterTube")
L.check(ctx, "W4b on again: the SAME tube instance back in Workspace with its tag", tube ~= nil and CS:HasTag(tube, "HFB_MeterTube"))
workspace:SetAttribute("HFB_Flag_HUSS_METER", nil)
task.wait(0.3)

-- W5 a Hide directive on a probe, and an unknown folder
local probe = Instance.new("Model"); probe.Name = "_FWProbe"; probe.Parent = workspace
local part = Instance.new("Part"); part.Name = "P"; part.Anchored = true; part.Parent = probe
local hold = Instance.new("Configuration"); hold.Name = "_FWHide"
hold:SetAttribute("Root", "_FWProbe"); hold:SetAttribute("Parts", "P"); hold:SetAttribute("Hide", true)
hold.Parent = ss("ZONE7_TEASE")
local unknown = Instance.new("Folder"); unknown.Name = "NOT_A_FLAG"; unknown.Parent = src
local up = Instance.new("Part"); up.Anchored = true; up.Parent = unknown
FW.refresh()
flag("ZONE7", "off")
local hidden = part.Parent ~= probe and not part:IsDescendantOf(workspace)
flag("ZONE7", "on")
L.check(ctx, "W5a a Hide directive: the part leaves Workspace while shown and returns to its old parent after", hidden and part.Parent == probe, part.Parent and part.Parent:GetFullName())
L.check(ctx, "W5b an unknown flag folder (NOT_A_FLAG) stays in ServerStorage", up.Parent == unknown and unknown.Parent == src)
hold:Destroy(); probe:Destroy(); unknown:Destroy()
workspace:SetAttribute("HFB_Flag_ZONE7", nil)
task.wait(0.3)

-- W7 (M7.5, M75-CT): a Shift directive with Parts "*" on a probe model under ZONE7 (the Big Bag's kind) and a Hide "*" (the M6 end
-- wall's kind): shown = moved by Shift / held; not shown = the exact built CFrame / the old parent
do
	local made = ss("ZONE7") == nil
	local z7 = ss("ZONE7") or Instance.new("Folder")
	if made then z7.Name = "ZONE7"; z7.Parent = src end
	local pm = Instance.new("Model"); pm.Name = "_FWShiftProbe"; pm.Parent = workspace
	local a = Instance.new("Part"); a.Name = "A"; a.Anchored = true; a.CFrame = CFrame.new(1000, 500, 1000) * CFrame.Angles(0, 0.3, 0); a.Parent = pm
	local inner = Instance.new("Folder"); inner.Name = "Inner"; inner.Parent = pm
	local b = Instance.new("Part"); b.Name = "B"; b.Anchored = true; b.CFrame = CFrame.new(1004, 500, 1000); b.Parent = inner
	local hm = Instance.new("Model"); hm.Name = "_FWHideProbe"; hm.Parent = workspace
	local h = Instance.new("Part"); h.Name = "H"; h.Anchored = true; h.Parent = hm
	local cfA, cfB = a.CFrame, b.CFrame
	local sh = Instance.new("Configuration"); sh.Name = "_FWShift"
	sh:SetAttribute("Root", "_FWShiftProbe"); sh:SetAttribute("Parts", "*"); sh:SetAttribute("Shift", Vector3.new(0, 0, 200))
	local hd = Instance.new("Configuration"); hd.Name = "_FWHideAll"
	hd:SetAttribute("Root", "_FWHideProbe"); hd:SetAttribute("Parts", "*"); hd:SetAttribute("Hide", true)
	flag("ZONE7", "off")
	sh.Parent = z7; hd.Parent = z7
	flag("ZONE7", "on")
	local moved = a.CFrame == cfA + Vector3.new(0, 0, 200) and b.CFrame == cfB + Vector3.new(0, 0, 200)
	local held = not h:IsDescendantOf(workspace)
	flag("ZONE7", "off")
	local back = a.CFrame == cfA and b.CFrame == cfB and h.Parent == hm
	L.check(ctx, "W7a Shift + Parts '*': both probe parts (one nested) move +200 Z while ZONE7 is shown", moved, tostring(a.Position))
	L.check(ctx, "W7b Hide + Parts '*': the part leaves Workspace while shown", held)
	L.check(ctx, "W7c ZONE7 off: the exact built CFrames and the old parent are back", back, tostring(a.Position))
	sh:Destroy(); hd:Destroy(); pm:Destroy(); hm:Destroy()
	if made then z7:Destroy() end
	workspace:SetAttribute("HFB_Flag_ZONE7", nil)
	task.wait(0.3)
end

-- W6 (the notes of the run, minus the unknown folder made above)
local notes = {}
for k in pairs(FW._notes) do if not k:find("NOT_A_FLAG", 1, true) then table.insert(notes, k) end end
L.check(ctx, "W6 every directive in the place resolved (no FlagWorld notes)", #notes == 0, table.concat(notes, ","))
L.finish(ctx)
