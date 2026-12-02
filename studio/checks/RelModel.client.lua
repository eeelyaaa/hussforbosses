if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RelModel client probe (REL-MODEL-1): every boss model this client draws in HFB_ClientFx (roamers, the fought boss, the carried head copy,
-- dropped bosses, placed bosses) must be its CreatureId's own model: Body mesh = the skin row's (its base's for a stand-in), BodyType = the
-- row's. Reports to the server (ReplicatedStorage.RelModelProbe) when Workspace.RelModelScan is set: "<tag>" -> one line per scan.
local RS = game:GetService("ReplicatedStorage")
local Skin = require(RS:WaitForChild("Shared"):WaitForChild("Skin"))
local ev = RS:WaitForChild("RelModelProbe")
local function scan(tag)
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	local n, bad, kinds = 0, {}, { roam = 0, carry = 0, placed = 0, other = 0 }
	for _, m in ipairs(fx and fx:GetChildren() or {}) do
		local id = m:IsA("Model") and m:GetAttribute("CreatureId")
		if type(id) == "string" then
			n += 1
			local kind = if m:GetAttribute("RoamerId") then "roam" elseif m:GetAttribute("CarryUid") or m:GetAttribute("OtherCarryUid") then "carry" else "placed"
			kinds[kind] = (kinds[kind] or 0) + 1
			local row = Skin.creature(id)
			local base = row and Skin.creature(row.baseId)
			local want = base and base.groups and base.groups.Body
			local b = m:FindFirstChild("Body", true)
			local got = b and b:IsA("MeshPart") and b.MeshId:match("%d+$")
			if not (want and got == tostring(want) and m:GetAttribute("BodyType") == (row and row.bodyType)) then
				table.insert(bad, ("%s(%s) body %s want %s bt %s"):format(id, kind, tostring(got), tostring(want), tostring(m:GetAttribute("BodyType"))))
			end
		end
	end
	ev:FireServer(("RELMODEL CLI %s %s client models: %d (roam %d, carry %d, placed %d), each its own model and BodyType%s"):format(
		#bad == 0 and "PASS" or "FAIL", tag, n, kinds.roam, kinds.carry, kinds.placed, #bad > 0 and (" | " .. table.concat(bad, "; "):sub(1, 700)) or ""))
end
local last = nil
while true do
	local t = workspace:GetAttribute("RelModelScan")
	if type(t) == "string" and t ~= last then
		last = t
		pcall(scan, t)
	end
	task.wait(0.1)
end
