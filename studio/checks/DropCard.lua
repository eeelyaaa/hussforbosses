if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- DropCard (REL-CARRY-10, scripter-dropstay, 2026-11-30; team/verification/release-carry-fixes.md "DROP stays on the ground"). EDIT MODE,
-- studio lock held, after a sync:   require(game.ServerStorage.DevSync:Clone()).run("checks/DropCard.lua")
-- The DROP card (Ui/DropConfirm) says what DROP now does, from the skin's Names and Config.Carry.GRAB_S, at 874x402 and 1920x1080:
--   K1 a plain fight boss: dropText with the seconds ("goes on the ground", "{seconds}" filled), one TAP confirms (no hold fill), button DROP
--   K2 a Titan fight boss: dropText + dropTitanLine (seconds filled), HOLD TO DROP with the hold fill (REL-CARRY-10b)
--   K3 a bought crate boss (spin): dropCrateText + dropBoughtLine + the BOUGHT tag, a tap; K4 a spot boss: dropSpotText, a tap
--   K5 no origin (the older callers): a bought boss reads as a crate boss, anything else as a fight boss
--   K6 every case: no string cut, the text a bare box, nothing left unfilled ("{" absent)
-- Fake payloads only: no remote is fired (the confirm is not pressed here; Playthrough `drop` and RelCarry/d send the real remote).
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPS = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = SPS:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local DropConfirm = require(Ui.DropConfirm)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Config = require(Shared.Config)
local N = Skin.Names
local cn = N.ui.confirm

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("DropCard: FAIL " .. what .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end
local function frames(n)
	for _ = 1, n or 2 do
		task.wait()
	end
end
local function allText(root)
	local t = {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			table.insert(t, d.Text)
		end
	end
	return table.concat(t, " | ")
end
local function has(hay, needle)
	return string.find(hay, needle, 1, true) ~= nil
end
local function fillS(s, boss, n)
	s = string.gsub(s, "{boss}", boss)
	s = string.gsub(s, "{n}", tostring(n))
	s = string.gsub(s, "{seconds}", tostring(Config.Carry.GRAB_S))
	return s
end

local CASES = {
	{ id = "K1 plain fight boss", info = { creatureId = "z1_t4", level = 3, bought = false, origin = "fight" }, body = cn.dropText, extra = nil, hold = false, tag = false },
	{ id = "K2 Titan fight boss", info = { creatureId = "z2_t3", level = 1, bought = false, titan = true, origin = "fight" }, body = cn.dropText, extra = cn.dropTitanLine, hold = true, tag = false },
	{ id = "K3 bought crate boss", info = { creatureId = "z1_t4", level = 2, bought = "spin", origin = "crate" }, body = cn.dropCrateText, extra = cn.dropBoughtLine, hold = false, tag = true },
	{ id = "K4 spot boss", info = { creatureId = "z1_t2", level = 5, bought = false, origin = "spot" }, body = cn.dropSpotText, extra = nil, hold = false, tag = false },
	{ id = "K5 no origin, bought (pack)", info = { creatureId = "z1_t4", level = 3, bought = "pack" }, body = cn.dropCrateText, extra = cn.dropBoughtLine, hold = false, tag = true },
	{ id = "K5 no origin, not bought", info = { creatureId = "z1_t4", level = 3, bought = false }, body = cn.dropText, extra = nil, hold = false, tag = false },
}

local ok, err = pcall(function()
	check(type(cn.dropText) == "string" and has(cn.dropText, "{seconds}"), "K0 the skin's dropText names the seconds ({seconds})", cn.dropText)
	check(type(cn.dropCrateText) == "string" and type(cn.dropSpotText) == "string" and type(cn.confirmDrop) == "string", "K0 the skin has dropCrateText, dropSpotText, confirmDrop")
	for _, v in ipairs({ { name = "874x402", vp = Vector2.new(874, 402), mouse = false }, { name = "1920x1080", vp = Vector2.new(1920, 1080), mouse = true } }) do
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		frames(2)
		for _, c in ipairs(CASES) do
			local tag = v.name .. " " .. c.id
			DropConfirm.open(c.info)
			frames(3)
			local df = Hud.layer() and Hud.layer():FindFirstChild("Modal_DropConfirm")
			check(df ~= nil, tag .. ": the card opens")
			if df then
				local boss = N.creatures[c.info.creatureId] or c.info.creatureId
				local want = fillS(c.body, boss, c.info.level)
				local text = allText(df)
				check(has(text, want), tag .. ": says what DROP does (" .. want:gsub("\n", " ") .. ")", text)
				if c.extra then
					check(has(text, fillS(c.extra, boss, c.info.level):gsub("^\n\n", "")), tag .. ": has its extra line", text)
				else
					check(not has(text, (cn.dropTitanLine:gsub("^\n\n", ""):sub(1, 20))) and not has(text, (cn.dropBoughtLine:gsub("^\n\n", ""):sub(1, 20))), tag .. ": no Titan or bought line", text)
				end
				check(not has(text, "{"), tag .. ": nothing left unfilled", text)
				check(has(text, tostring(Config.Carry.GRAB_S)) == (c.body == cn.dropText), tag .. ": the seconds (Config.Carry.GRAB_S = " .. tostring(Config.Carry.GRAB_S) .. ") only on a fight boss", text)
				check(DropConfirm.hold == c.hold, tag .. ": confirm by " .. (c.hold and "HOLD" or "one TAP") .. " (REL-CARRY-10b)", tostring(DropConfirm.hold))
				local go = df:FindFirstChild("Confirm", true)
				local fill = go and go:FindFirstChild("HoldFill", true)
				check(go ~= nil and ((fill ~= nil) == c.hold) and has(allText(go), if c.hold then cn.holdDrop else cn.confirmDrop), tag .. ": the button reads " .. (if c.hold then cn.holdDrop else cn.confirmDrop) .. (c.hold and " and fills" or " with no hold fill"), go and allText(go))
				check((df:FindFirstChild("BoughtTag", true) ~= nil) == c.tag, tag .. ": BOUGHT tag " .. (c.tag and "shown" or "absent"))
				local ta = Kit.textAudit(df)
				check(#ta.cut == 0, tag .. ": no string cut (" .. tostring(ta.checked) .. ")", ta.cut[1] and ta.cut[1].name)
				local tb = df:FindFirstChild("DropText", true)
				check(tb ~= nil and tb:GetAttribute("TextBare") == true, tag .. ": the text is a bare box")
			end
			DropConfirm.close()
			frames(1)
		end
		Hud.destroy()
	end
end)
if not ok then
	check(false, "DropCard ran without a script error", err)
	pcall(function() DropConfirm.close(); Hud.destroy() end)
end
print(("DropCard: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "DropCard: PASS" or "DropCard: FAIL")
