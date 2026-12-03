if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-UI (gui-designer A, 2026-12-02): everything a player reads or taps for Zone 7, the red panda and bag 7
-- (Ui/ZoneCard, Ui/ZoneGoal, Ui/Rebirth, Ui/BossPanel, Ui/BagPanel, Ui/Rewards' NEXT WEEK card, Ui/Stampede; Skins/*/Names;
--  requirements/m7.5-contract.md 1.1, 3.2, 5; m7.5-economy.md 7; docs/controls.md "Zone 7, the red panda and bag 7").
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM75.lua")     (edit mode, studio lock held, after a sync)
-- Edit mode reads Config.Zones.count() through the Studio hook HFB_Flag_ZONE7 ("on" / "off"), so the hook is the switch here (put back at the end);
-- the published flags copy is set too, for the readers that use Features.client. At 874x402, 640x300, 1024x768, 1280x720 (mouse) and 1920x1080:
--   N  (once) both skins: zone 7, Big Stomp, Fossil Bag, the ten creatures and Rascal Ringtail, the pair key, the Stampede words (exactly spec 3.8), the
--      Rebirth lines, the panda's panel lines; the stub's values are their own keys
--   ON  Z1 zone 7 first entry: strip "Dino Studs" + "Big Stomp" + "NEW ZONE!" + the Power line (25M), the odds panel with SIX tier rows (a two-creature tier is
--         ONE row at the tier's share: its Pair attribute names both, never two rows, never half the share), the visitors line 31%
--       Z1b every piece clear of the HUD (counters, tile columns, Huss button, hold bar, jump and thumb keep-outs), inside the screen, no text under 14 px,
--         nothing takes a tap (gamepad selection never lands on it); a repeat entry is the strip alone
--       G  the goal chip (M75-FR-1): run 1 at zone 6's Power reads REBIRTH at 2M; run 2 at 22M reads "ZONE 7 ..."; "ZONE 7 READY!" with the arrow at gate 7; every word whole (no "...")
--       R  Rebirth (friction F2): no zone line before zone 6 is beaten; YOU KEEP ends with "Beat Zone 7 once: specials go to level 20" (zone 6 beaten) /
--          "Zone 7 beaten: your specials can reach level 20"; the card fits the screen, no text under 14 px
--       D  the DROP card (friction F3): Stampede + Titan fight boss adds the pack line after the Titan line and fits; crate boss / no Stampede: none
--       B  Boss panel: zone 7 boss (second creature included) reads ZONE 7  DINO STUDS; Rascal Ringtail's two lines (one-line slot + the runner line with
--         45 from Config), the runner line inside the panel and clear of the buttons; every button reachable by the pad chain (Selectable)
--       W  NEXT WEEK with RED_PANDA data: unowned "???", owned "Rascal Ringtail"
--       K  Bag panel at Strength 33 with BAG7 on: "FOSSIL BAG  TIER 7 / 7", the top bag line
--       S  the Stampede plates: "STAMPEDE! Run it home!" and "PACK LOST", one at a time, inside the screen, clear of the HUD, no tap, replaced not stacked
--   OFF O1 ZONE7 off: zone 7 is refused by the card (nothing built), zone 6's card is six rows and "Space Baseplate"; O2 the goal passes from zone 6 to the
--         rebirth; O3 the Rebirth card has no zone line; O4 a zone 6 boss panel has no runner line; O5 the Bag panel counts six ("TIER 6 / 6" at Strength 33,
--         BAG7 off); O6 the rotation says COMING SOON with no next special; O7 Stampede.onAttributes builds nothing
-- Leaves nothing behind (HUD destroyed, hook and flags restored).
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Scripts = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = Scripts:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local ZoneCard = require(Ui.ZoneCard)
local ZoneGoal = require(Ui.ZoneGoal)
local Rebirth = require(Ui.Rebirth)
local BossPanel = require(Ui.BossPanel)
local BagPanel = require(Ui.BagPanel)
local Rewards = require(Ui.Rewards)
local Stampede = require(Ui.Stampede)
local DropConfirm = require(Ui.DropConfirm) -- M7.5 friction F3 rows (D)
local Arrow = require(Scripts.Controllers.Arrow)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local Ids = require(ReplicatedStorage.Shared.Ids)
local N, TY = Skin.Names, Skin.Tokens.type
local Features = Config.Features

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("ScreensM75: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end
local function hasText(tree, str)
	if not tree then return false end
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then return true end
	end
	return false
end
local function cut(tree)
	if not tree then return nil end
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible and string.find(d.Text, "...", 1, true) then return d.Name .. ": " .. d.Text end
	end
	return nil
end
local function takesTap(f)
	local out = {}
	if not f then return out end
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("GuiButton") or (d:IsA("GuiObject") and (d.Active or d.Selectable)) then table.insert(out, d.Name) end
	end
	if f:IsA("GuiButton") or f.Active then table.insert(out, f.Name) end
	return out
end
local function smallText(tree, tag, what)
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": " .. what .. ": no text under 14 px (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
end

-- the published copy of the flags + the Studio hook (Config.Zones.count() in edit mode reads the hook)
local createdFlags = ReplicatedStorage:FindFirstChild(Features.FOLDER) == nil
pcall(function() Features.publish() end)
local flagsCopy = ReplicatedStorage:FindFirstChild(Features.FOLDER)
local savedFlags = {}
local hookWas = { ZONE7 = workspace:GetAttribute("HFB_Flag_ZONE7"), BAG7 = workspace:GetAttribute("HFB_Flag_BAG7"), RED_PANDA = workspace:GetAttribute("HFB_Flag_RED_PANDA") }
local function setFlag(name, on)
	if flagsCopy then
		if savedFlags[name] == nil then savedFlags[name] = flagsCopy:GetAttribute(name) or false end
		flagsCopy:SetAttribute(name, on)
	end
	if hookWas[name] ~= nil or name == "ZONE7" or name == "BAG7" or name == "RED_PANDA" then
		workspace:SetAttribute("HFB_Flag_" .. name, if on then "on" else "off")
	end
end

local function pct(n) return tostring(math.floor(n + 0.5)) end
local function payload(zone, first)
	local e = { zone = zone, first = first, power = Config.Zones.POWER[("z%d_t1"):format(zone)] or 100 }
	if first then
		e.odds = table.clone(Config.Zones.oddsRow(zone))
		e.homeShare = Config.Zones.mixRow(zone)[zone]
	end
	return e
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end

local T = 100
ZoneCard._clock = function() return T end
ZoneCard._reduced = true
ZoneGoal._reduced = true
Stampede._reduced = true
local Hz, Hs = Config.Zones, Skin
local ok, err = pcall(function()
	-- ------------------------------------------------------------------ N (once): the words, both skins
	do
		local tag = "names"
		check(N.zones[7] == "Dino Studs" and N.hazards[7] == "Big Stomp" and N.bags[7] == "Fossil Bag", tag .. ": N zone 7, hazard 7 and bag 7", tostring(N.zones[7]) .. "/" .. tostring(N.hazards[7]) .. "/" .. tostring(N.bags[7]))
		local want = { z7_t1 = "Nip Raptor", z7_t1b = "Munch Fern", z7_t2 = "Bonk Dome", z7_t2b = "Swoop Ptero", z7_t3 = "Club Tail", z7_t3b = "Sail Back", z7_t4 = "Triple Horn", z7_t4b = "Spike Stego", z7_t5 = "Tower Neck", z7_t6 = "Rumble Rex", sp_scrap = "Rascal Ringtail" }
		for id, nm in pairs(want) do check(N.creatures[id] == nm, tag .. ": N " .. id .. " = " .. nm, N.creatures[id]) end
		check(N.ui.zoneCard.pair == "{a} or {b}", tag .. ": N zoneCard.pair", N.ui.zoneCard.pair)
		check(N.ui.stampede and N.ui.stampede.packLost == "PACK LOST" and N.ui.stampede.start == "STAMPEDE! Run it home!", tag .. ": N the Stampede words (spec 3.8, economy 7.4)")
		check(N.ui.rebirth.zoneBeaten == "Zone {zone} beaten: your specials can reach level {n}" and N.ui.rebirth.zoneNotBeaten == "Beat Zone {zone} once: specials go to level {n}", tag .. ": N the Rebirth lines (spec 3.6; zoneNotBeaten = friction F2)", N.ui.rebirth.zoneNotBeaten)
		check(N.ui.confirm.dropPackLine == "\n\nYour raptor pack runs off. It won't come back for this carry.", tag .. ": N the DROP card's pack line (friction F3)", N.ui.confirm.dropPackLine)
		check(N.events and N.events.underdog == "UNDERDOG! {player} beat {creature}, {x}x stronger!", tag .. ": N the underdog notice (friction F5)", N.events and N.events.underdog)
		local sp = N.m6.special.sp_scrap
		check(sp and sp.growsShort == "Earns like a Zone {zone} Rare" and sp.runner and string.find(sp.runner, "{s}", 1, true) and sp.grows, tag .. ": N the panda's panel lines")
		-- the stub skin: the same keys, each value its own key (CheckSkin runs the full compare; this is the M7.5 slice)
		local ok2, Stub = pcall(function() return require(ReplicatedStorage.Skins.stub.Names) end)
		check(ok2 and type(Stub) == "table", tag .. ": N the stub skin loads")
		if ok2 then
			check(Stub.bags[7] ~= nil and Stub.zones[7] ~= nil and Stub.hazards[7] ~= nil, tag .. ": N stub zone 7, hazard 7, bag 7")
			check(Stub.creatures.sp_scrap == "sp_scrap" and Stub.creatures.z7_t4b == "z7_t4b", tag .. ": N stub creatures are their own ids")
			check(Stub.ui.zoneCard.pair == "pair" and Stub.ui.stampede.start == "start" and Stub.ui.stampede.packLost == "packLost", tag .. ": N stub pair and Stampede keys")
			check(Stub.ui.rebirth.zoneBeaten == "zoneBeaten" and Stub.ui.rebirth.zoneNotBeaten == "zoneNotBeaten", tag .. ": N stub Rebirth lines")
			check(Stub.m6.special.sp_scrap.growsShort == "growsShort" and Stub.m6.special.sp_scrap.runner == "runner", tag .. ": N stub panda lines")
		end
	end

	for _, v in ipairs(VPS) do
		local tag = v.name
		local touch = not v.mouse
		-- ------------------------------------------------------------------ the HUD, ZONE7 ON
		setFlag("ZONE7", true); setFlag("RED_PANDA", true); setFlag("BAG7", true)
		for _, f in ipairs({ "ZONE_GOALS", "DAY7_ROTATION" }) do setFlag(f, true) end
		ZoneCard.reset()
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		local root = Hud.root()
		for i, n in ipairs({ "shop", "settings", "bag" }) do Hud.tile(n, N.ui.tiles[n], i, function() end) end
		Hud.tile("pets", N.ui.tiles.pets, 1.6, function() end)
		Hud.tile("upgrades", N.ui.tiles.upgrades, 1.3, function() end)
		Hud.huss.setMode("bag")
		task.wait()
		local s = Kit.scale()
		local rootW, rootH = root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s
		check(Hz.count() == 7 and Hz.zone7On(), tag .. ": ON the switch reads seven zones", Hz.count())

		local function others()
			local list = {}
			local function add(nm, o) if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then table.insert(list, { nm, rect(root, o) }) end end
			add("counters", require(Ui.Counters).instance())
			for _, nm in ipairs({ "Tiles", "TilesR", "TilesS", "TilesC", "SaveChip" }) do add(nm, root:FindFirstChild(nm)) end
			add("Huss button", require(Ui.HussButton).instance())
			add("hold bar", (require(Ui.HussBar).parts() or {}).root)
			local ko = Kit.keepOut(Vector2.new(rootW, rootH))
			if touch then
				table.insert(list, { "jump keep-out", ko.jump })
				table.insert(list, { "thumb keep-out", ko.thumb })
			end
			return list
		end
		local function clearOfHud(what, f)
			local r = rect(root, f)
			check(r.x0 >= -0.5 and r.x1 <= rootW + 0.5 and r.y0 >= -0.5 and r.y1 <= rootH + 0.5, tag .. ": " .. what .. " inside the screen", fmt(r))
			for _, o in ipairs(others()) do
				check(not overlap(r, o[2]), tag .. (": %s clear of the %s"):format(what, o[1]), fmt(r) .. " vs " .. fmt(o[2]))
			end
		end

		-- Z1 zone 7, first entry ------------------------------------------------------------------------------------------------------------
		ZoneCard.dismiss(true)
		T += 30
		local p7 = payload(7, true)
		check(ZoneCard.show(p7), tag .. ": Z1 zone 7's first entry shows")
		local snap = ZoneCard.snapshot()
		local strip, odds = snap.frame, snap.odds
		check(strip ~= nil and hasText(strip, "Dino Studs") and hasText(strip, "Big Stomp") and hasText(strip, "NEW ZONE!") and hasText(strip, Kit.commas and "25" or "25"), tag .. ": Z1 the strip: Dino Studs, Big Stomp, NEW ZONE!, the 25M Power line")
		check(strip ~= nil and strip:FindFirstChild("YouTag", true) ~= nil, tag .. ": Z1 the You tag")
		check(odds ~= nil, tag .. ": Z1 the odds panel shows", snap.oddsSkipped and "skipped: no room" or nil)
		if odds then
			local rows, pairs2, solo = 0, {}, 0
			for _, d in ipairs(odds:GetChildren()) do
				if d.Name:match("^Odds%d") then
					rows += 1
					local pr = d:GetAttribute("Pair")
					if pr then pairs2[tonumber(d.Name:match("%d+"))] = pr else solo += 1 end
				end
			end
			check(rows == 6, tag .. ": Z1 six tier rows, never ten creature rows", rows)
			check(pairs2[1] == "Nip Raptor or Munch Fern" and pairs2[2] == "Bonk Dome or Swoop Ptero" and pairs2[3] == "Club Tail or Sail Back" and pairs2[4] == "Triple Horn or Spike Stego", tag .. ": Z1 tiers 1 to 4 are ONE row naming both creatures", tostring(pairs2[1]))
			check(pairs2[5] == nil and pairs2[6] == nil and solo == 2, tag .. ": Z1 tiers 5 and 6 are one creature each", solo)
			local first = odds:FindFirstChild("Odds1")
			local firstText = first and first:FindFirstChildWhichIsA("TextLabel", true)
			local share = Hz.oddsRow(7)[1]
			check(firstText ~= nil and string.find(firstText.Text, pct(share) .. "%", 1, true) ~= nil, tag .. ": Z1 the pair's row carries the TIER's share (" .. pct(share) .. "%), not half", firstText and firstText.Text)
			check(hasText(odds, pct(100 - Hz.mixRow(7)[7]) .. "%"), tag .. ": Z1 the visitors line (31%)")
			check(cut(odds) == nil, tag .. ": Z1 the odds words are whole", cut(odds))
			smallText(odds, tag, "Z1 the odds panel")
			clearOfHud("Z1 the odds panel", odds)
		end
		check(cut(strip) == nil, tag .. ": Z1 the strip's words are whole", cut(strip))
		smallText(strip, tag, "Z1 the strip")
		clearOfHud("Z1 the strip", strip)
		check(#takesTap(strip) + #takesTap(odds) == 0, tag .. ": Z1b nothing in the strip or panel takes a tap or a pad selection", table.concat(takesTap(strip), ",") .. table.concat(takesTap(odds), ","))
		if strip and odds then check(not overlap(rect(root, strip), rect(root, odds)), tag .. ": Z1b the strip and the panel do not touch") end
		ZoneCard.dismiss(true)
		T += 30
		check(ZoneCard.show(payload(7, false)), tag .. ": Z1c a repeat entry shows")
		snap = ZoneCard.snapshot()
		check(snap.kind == "repeat" and snap.odds == nil and snap.frame ~= nil and not hasText(snap.frame, "Big Stomp"), tag .. ": Z1c repeat: the strip alone, no panel, no hazard tag")
		ZoneCard.dismiss(true)
		T += 30
		ZoneCard._fromHook("7:first")
		check(ZoneCard.snapshot().frame ~= nil and ZoneCard.snapshot().odds ~= nil, tag .. ": Z1d HFB_ZoneCardShow 7 shows both pieces from Config")
		ZoneCard.dismiss(true)
		-- zone 6 with ZONE7 on keeps its own panel
		T += 30
		ZoneCard.show(payload(6, true))
		check(ZoneCard.snapshot().frame ~= nil and hasText(ZoneCard.snapshot().frame, "Space Baseplate"), tag .. ": Z1e zone 6 still reads Space Baseplate")
		ZoneCard.dismiss(true)

		-- G the goal chip -------------------------------------------------------------------------------------------------------------------
		ZoneGoal._on, ZoneGoal._tutorial, ZoneGoal._fight = true, false, false
		local needLast = Config.Zones.POWER[Ids.creature(6, 1)]
		local need7 = Config.Zones.POWER[Ids.creature(7, 1)]
		ZoneGoal._power, ZoneGoal._rebirths, ZoneGoal._now = needLast, 0, function() return T end
		ZoneGoal.build({ manual = true })
		ZoneGoal.tick(0)
		task.wait()
		-- M7.5 friction F1 (TEAM CALL M75-FR-1): run 1 at zone 6's Power has its rebirth ready and zone 7 is 12.5x it: the chip reads REBIRTH
		local g1 = ZoneGoal.view()
		check(g1 ~= nil and g1.goal.kind == "rebirth" and g1.goal.need == Config.Rebirth.REQUIRED[1] and g1.icon == "rebirth", tag .. ": G (M75-FR-1) run 1 at zone 6's Power: REBIRTH at 2M, not zone 7", g1 and g1.text)
		-- run 2 (rebirths 1) at 22M: zone 7 at 25M (25M <= 1.5 x 20M)
		ZoneGoal._power, ZoneGoal._rebirths = 22e6, 1
		ZoneGoal.tick(0)
		task.wait()
		local g = ZoneGoal.view()
		check(g ~= nil and g.goal.kind == "zone" and g.goal.zone == 7 and g.goal.need == need7 and g.icon == "zone7", tag .. ": G run 2 at 22M the goal is zone 7 at 25M", g and g.text)
		check(g ~= nil and g.text == ("ZONE 7 at %s"):format(Kit.commas(need7)) and g.compact == "ZONE 7: 25M", tag .. ": G the chip words", g and (g.text .. " | " .. g.compact))
		ZoneGoal._power = need7
		ZoneGoal.tick(0)
		check(ZoneGoal.view().goal.kind == "rebirth", tag .. ": G at 25M the goal moves on to the rebirth")
		ZoneGoal.onNotice({ kind = "zoneReady", n = 7 })
		ZoneGoal.tick(0)
		task.wait()
		local zs = ZoneGoal.snapshot()
		check(zs.ready ~= nil and zs.ready.n == 7 and zs.visible, tag .. ": G READY for zone 7 shows", zs.ready and zs.ready.n)
		check(zs.label and string.find(zs.label.Text, "ZONE 7 READY!", 1, true) ~= nil and string.find(zs.label.Text, "...", 1, true) == nil, tag .. ": G the chip reads ZONE 7 READY!, whole", zs.label and zs.label.Text)
		check(select(1, Arrow.aimed()) == "zoneReady", tag .. ": G the guide arrow aims at gate 7", tostring(select(1, Arrow.aimed())))
		if zs.root then clearOfHud("G the zone chip", zs.root) end
		pcall(function() Arrow.clear("zoneReady") end)
		ZoneGoal.destroy()

		-- R the Rebirth card ----------------------------------------------------------------------------------------------------------------
		Rebirth.build()
		-- M7.5 friction F2: rebased. Nothing beaten (or zones 1 to 5): no zone line; zone 6 beaten: "Beat Zone 7 once: specials go to level 20";
		-- zone 7 beaten: the kept line. Was "Zone 7 not beaten yet" for the empty list.
		for _, beaten in ipairs({ {}, { 1, 2, 3, 4, 5 } }) do
			Rebirth._zonesBeaten = beaten
			check(Rebirth.zoneLine() == nil, tag .. ": R (F2) zones beaten {" .. table.concat(beaten, ",") .. "}: no zone line", Rebirth.zoneLine())
			Rebirth.open()
			task.wait(0.15)
			local m = Hud.layer():FindFirstChild("Modal_Rebirth")
			check(m ~= nil and not hasText(m, "Zone 7") and not hasText(m, "not beaten"), tag .. ": R (F2) no 'Zone 7' line on the card before zone 6 is beaten")
			Rebirth.close()
			task.wait()
		end
		for _, beaten in ipairs({ { 1, 2, 3, 4, 5, 6 }, { 7 } }) do
			Rebirth._zonesBeaten = beaten
			Rebirth.open()
			task.wait(0.15)
			local m = Hud.layer():FindFirstChild("Modal_Rebirth")
			local want2 = if not table.find(beaten, 7) then "Beat Zone 7 once: specials go to level 20" else "Zone 7 beaten: your specials can reach level 20"
			check(m ~= nil and hasText(m, want2), tag .. ": R YOU KEEP ends with '" .. want2 .. "'", Rebirth.zoneLine())
			if m then
				local pr = nil
				for _, pnl in ipairs(Hud.openPanels()) do if pnl.name == "Rebirth" then pr = pnl.panel end end
				check(pr ~= nil, tag .. ": R the card is a panel in the open list")
				if pr then
					local r = rect(root, pr)
					check(r.x0 >= -0.5 and r.x1 <= rootW + 0.5 and r.y0 >= -0.5 and r.y1 <= rootH + 0.5, tag .. ": R the card fits the screen (" .. #beaten .. ")", fmt(r))
					smallText(pr, tag, "R the Rebirth card (" .. #beaten .. ")")
					check(cut(pr) == nil, tag .. ": R no cut words on the Rebirth card", cut(pr))
				end
			end
			Rebirth.close()
			task.wait()
		end
		Rebirth._zonesBeaten = nil

		-- D the DROP card in a Stampede (friction F3): the pack line after the Titan line, only for a fight boss while Stampede is true; the
		-- Titan + pack card (two extra lines) fits the screen, no cut words, no text under 14 px
		do
			local PACK = N.ui.confirm.dropPackLine
			DropConfirm._stampede = true
			DropConfirm.open({ creatureId = "z7_t1", level = 3, titan = true, origin = "fight" })
			task.wait(0.15)
			local txt = DropConfirm.text or ""
			local ti = string.find(txt, N.ui.confirm.dropTitanLine:sub(3, 20), 1, true)
			local pi = string.find(txt, PACK, 1, true)
			check(pi ~= nil and ti ~= nil and pi > ti, tag .. ": D (F3) Stampede + Titan fight boss: the pack line follows the Titan line", txt)
			local pr = nil
			for _, pnl in ipairs(Hud.openPanels()) do if pnl.name == "DropConfirm" then pr = pnl.panel end end
			check(pr ~= nil and hasText(pr, "raptor pack runs off"), tag .. ": D (F3) the card shows the pack line")
			if pr then
				local r = rect(root, pr)
				check(r.x0 >= -0.5 and r.x1 <= rootW + 0.5 and r.y0 >= -0.5 and r.y1 <= rootH + 0.5, tag .. ": D (F3) the Titan + pack card fits the screen", fmt(r))
				smallText(pr, tag, "D the Titan + pack DROP card")
				check(cut(pr) == nil, tag .. ": D (F3) no cut words on the DROP card", cut(pr))
				local tb = pr:FindFirstChild("DropText", true)
				local lbl = tb and (if tb:IsA("TextLabel") then tb else tb:FindFirstChildWhichIsA("TextLabel", true))
				check(lbl ~= nil and lbl.TextFits ~= false, tag .. ": D (F3) the DROP card's text fits its box (TextFits)", lbl and tostring(lbl.TextFits))
			end
			DropConfirm.close(); task.wait()
			DropConfirm.open({ creatureId = "z7_t1", level = 3, titan = false, origin = "crate" })
			check(not string.find(DropConfirm.text or "", PACK, 1, true), tag .. ": D (F3) a crate boss in a Stampede: no pack line", DropConfirm.text)
			DropConfirm.close(); task.wait()
			DropConfirm._stampede = false
			DropConfirm.open({ creatureId = "z7_t1", level = 3, titan = false, origin = "fight" })
			check(not string.find(DropConfirm.text or "", PACK, 1, true), tag .. ": D (F3) no Stampede: no pack line (today's card)", DropConfirm.text)
			DropConfirm.close(); task.wait()
			DropConfirm._stampede = nil
		end

		-- B the Boss panel ------------------------------------------------------------------------------------------------------------------
		BossPanel.build()
		local function boss(id, extra)
			local i = { uid = "u1", creatureId = id, level = 3, income = 5000, spot = 1 }
			for k, val in pairs(extra or {}) do i[k] = val end
			BossPanel.open(i)
			task.wait(0.15)
			return Hud.layer():FindFirstChild("Modal_Boss")
		end
		for _, id in ipairs({ "z7_t1", "z7_t1b", "z7_t4b", "z7_t6" }) do
			local m = boss(id)
			local want3 = string.upper(("ZONE 7  %s"):format(N.zones[7]))
			check(m ~= nil and hasText(m, N.creatures[id]:upper()) and hasText(m, want3), tag .. ": B " .. id .. " panel: its name and '" .. want3 .. "'")
			if m then smallText(m, tag, "B " .. id .. " panel"); check(cut(m) == nil, tag .. ": B " .. id .. " no cut words", cut(m)) end
			check(m ~= nil and BossPanel._sellButton ~= nil, tag .. ": B " .. id .. " the buttons are in the pad chain (SELL exists)")
			BossPanel.close()
			task.wait()
		end
		do
			local m = boss("sp_scrap", { levelCap = 18 })
			check(m ~= nil and hasText(m, "RASCAL RINGTAIL"), tag .. ": B the panda's panel names Rascal Ringtail")
			check(m ~= nil and hasText(m, "EARNS LIKE A ZONE 1 RARE"), tag .. ": B the panda's one-line slot says Rare (best zone 1 here)")
			local rl = BossPanel._runnerLine
			check(rl ~= nil and string.find(rl.Text, tostring(Config.Specials.ROWS.sp_scrap.collectEveryS), 1, true) ~= nil and string.find(rl.Text, "{", 1, true) == nil, tag .. ": B the runner line says 45 (from Config) and no slot is left", rl and rl.Text)
			if m and rl and rl.Parent then
				local pr = nil
				for _, pnl in ipairs(Hud.openPanels()) do if pnl.name == "Boss" then pr = pnl.panel end end
				local rr = rect(root, rl)
				check(pr ~= nil and rr.x0 >= rect(root, pr).x0 - 0.5 and rr.x1 <= rect(root, pr).x1 + 0.5 and rr.y1 <= rect(root, pr).y1 + 0.5, tag .. ": B the runner line is inside the panel", fmt(rr) .. (pr and (" vs " .. fmt(rect(root, pr))) or ""))
				local up, pk = m:FindFirstChild("Upgrade", true), m:FindFirstChild("PickUp", true)
				for _, b in ipairs({ up, pk, BossPanel._sellButton and BossPanel._sellButton.root }) do
					if b and b:IsA("GuiObject") then check(not overlap(rr, rect(root, b)), tag .. ": B the runner line is clear of " .. b.Name, fmt(rr) .. " vs " .. fmt(rect(root, b))) end
				end
				check(not rl.Active, tag .. ": B the runner line takes no tap")
				smallText(pr or m, tag, "B the panda's panel")
				check(cut(m) == nil, tag .. ": B the panda's panel has no cut words", cut(m))
			end
			BossPanel.close()
			task.wait()
		end

		-- W NEXT WEEK -----------------------------------------------------------------------------------------------------------------------
		Rewards.reset()
		Rewards._fire = function() end
		Rewards._now = function() return 1000000 end
		local cards = {}
		for i, row in ipairs(Config.Rewards.DAILY) do
			local c = { kind = row.kind }
			if row.kind == "boost" then c.boost, c.seconds = row.boost, row.seconds else c.cash = 1000 * i end
			if row.kind == "special" then c.creatureId = Ids.SPECIAL end
			cards[i] = c
		end
		local function feed(extra)
			Rewards.onQuote({ quoteKey = "k75", expiresAt = 1000300, day = 20000, index = 7, claimable = true, cards = cards, nextDayAt = 1000000 + 5 * 3600 })
			local st = { daily = { index = 7, claimable = true, lastDay = 19999, weeks = 0, nextDayAt = 1000000 + 5 * 3600 }, group = { rewarded = true, claimable = false, cash = 1500, seconds = 1800 }, invite = { total = 0, today = 0, cap = 5, cash = 1200 } }
			for k, val in pairs(extra or {}) do st[k] = val end
			Rewards.onState(st)
		end
		Rewards.start({ Hud = Hud })
		task.wait()
		local function nextCard() local b = Hud.layer():FindFirstChild("Modal_Rewards") return b and b:FindFirstChild("NextWeek", true) end
		local function reopen() Rewards.close(); task.wait(); Rewards.open(); task.wait(0.2) end
		feed({ nextSpecial = "sp_scrap", nextOwned = false }); reopen()
		local nc = nextCard()
		check(nc ~= nil and hasText(nc, "NEXT WEEK") and hasText(nc, "???") and nc:FindFirstChild("Silhouette", true) ~= nil, tag .. ": W RED_PANDA on, not owned: 'NEXT WEEK ???' with the black silhouette")
		feed({ nextSpecial = "sp_scrap", nextOwned = true }); reopen()
		nc = nextCard()
		check(nc ~= nil and hasText(nc, "Rascal Ringtail") and nc:FindFirstChild("Silhouette", true) == nil and cut(nc) == nil, tag .. ": W owned: Rascal Ringtail's name and picture slot, whole words")
		if nc then
			local nr, br = rect(root, nc), nil
			local mdl = Hud.layer():FindFirstChild("Modal_Rewards")
			for _, pnl in ipairs(Hud.openPanels()) do if pnl.name == "Rewards" then br = pnl.panel end end
			check(br ~= nil and nr.x0 >= rect(root, br).x0 - 0.5 and nr.x1 <= rect(root, br).x1 + 0.5, tag .. ": W the card is inside the Rewards panel", fmt(nr))
			local _ = mdl
		end
		feed({ nextSpecial = nil, nextOwned = false }); reopen()
		nc = nextCard()
		check(nc ~= nil and hasText(nc, "COMING SOON"), tag .. ": W RED_PANDA off at the server (no next special): COMING SOON")
		Rewards.close()
		Rewards._fire, Rewards._now = nil, nil

		-- K the Bag panel -------------------------------------------------------------------------------------------------------------------
		BagPanel.build()
		BagPanel.onState({ tier = 7, strengthLevel = 33, speedLevel = 3, autoOn = false, perfectOn = false, autoOwned = false, perfectOwned = false })
		BagPanel.open()
		task.wait(0.15)
		do
			local m = Hud.layer():FindFirstChild("Modal_Bag")
			check(m ~= nil and hasText(m, "FOSSIL BAG") and hasText(m, "TIER 7 / 7"), tag .. ": K Strength 33, BAG7 on: FOSSIL BAG  TIER 7 / 7")
			check(m ~= nil and hasText(m, N.ui.bag.topTier), tag .. ": K the top bag line")
			if m then smallText(m, tag, "K the Bag panel"); check(cut(m) == nil, tag .. ": K no cut words", cut(m)) end
		end
		BagPanel.close()
		task.wait()

		-- S the Stampede plates -------------------------------------------------------------------------------------------------------------
		do
			check(Stampede.say("start"), tag .. ": S the start plate shows")
			local sn = Stampede.snapshot()
			check(sn.kind == "start" and sn.plate ~= nil and hasText(sn.plate, "STAMPEDE! Run it home!"), tag .. ": S start reads 'STAMPEDE! Run it home!'")
			if sn.plate then
				clearOfHud("S the start plate", sn.plate)
				smallText(sn.plate, tag, "S the start plate")
				check(#takesTap(sn.plate) == 0, tag .. ": S the plate takes no tap or selection")
				check(cut(sn.plate) == nil, tag .. ": S the start words are whole", cut(sn.plate))
			end
			check(Stampede.say("lost"), tag .. ": S the lost plate shows")
			sn = Stampede.snapshot()
			check(sn.kind == "lost" and sn.plate ~= nil and hasText(sn.plate, "PACK LOST"), tag .. ": S lost reads exactly 'PACK LOST'")
			local plates = 0
			for _, d in ipairs(root:GetDescendants()) do if d.Name == "StampedePlate" then plates += 1 end end
			check(plates == 1, tag .. ": S one plate at a time (the new one replaced the old)", plates)
			if sn.plate then clearOfHud("S the lost plate", sn.plate) end
			Stampede.destroy()
			check(Stampede.snapshot().plate == nil, tag .. ": S nothing is left")
		end
		Hud.destroy()
		task.wait()

		-- ------------------------------------------------------------------ the HUD, ZONE7 OFF (today's screens)
		setFlag("ZONE7", false); setFlag("RED_PANDA", false); setFlag("BAG7", false)
		ZoneCard.reset()
		Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
		root = Hud.root()
		for i, n in ipairs({ "shop", "settings", "bag" }) do Hud.tile(n, N.ui.tiles[n], i, function() end) end
		Hud.huss.setMode("bag")
		task.wait()
		check(Hz.count() == 6 and not Hz.zone7On(), tag .. ": OFF the switch reads six zones", Hz.count())
		T += 30
		local before = ZoneCard.snapshot()
		check(ZoneCard.show({ zone = 7, first = true, power = 25e6 }) == false and ZoneCard.snapshot().frame == nil, tag .. ": O1 a zone 7 entry is refused: nothing is built")
		ZoneCard._fromHook("7:first")
		check(ZoneCard.snapshot().frame == nil, tag .. ": O1 the hook cannot show zone 7 either")
		check(ZoneCard.show(payload(6, true)), tag .. ": O1 zone 6's first entry shows")
		snap = ZoneCard.snapshot()
		check(hasText(snap.frame, "Space Baseplate") and not hasText(snap.frame, "Dino Studs"), tag .. ": O1 the strip reads Space Baseplate")
		local rowsOff = 0
		for _, d in ipairs(snap.odds and snap.odds:GetChildren() or {}) do
			if d.Name:match("^Odds%d") then rowsOff += 1; check(d:GetAttribute("Pair") == nil, tag .. ": O1 no pair rows in a six-zone panel") end
		end
		check(rowsOff == 6, tag .. ": O1 six odds rows", rowsOff)
		ZoneCard.dismiss(true)
		ZoneGoal._on, ZoneGoal._tutorial, ZoneGoal._fight = true, false, false
		ZoneGoal._power, ZoneGoal._rebirths, ZoneGoal._now = Config.Zones.POWER[Ids.creature(6, 1)], 0, function() return T end
		check(ZoneGoal.goal(ZoneGoal._power, 0).kind == "rebirth", tag .. ": O2 past zone 6's Power the goal is the rebirth (no zone 7 chip)")
		ZoneGoal.onNotice({ kind = "zoneReady", n = 7 })
		check(ZoneGoal.snapshot().ready == nil and ZoneGoal.snapshot().pending == nil, tag .. ": O2 a zone 7 READY notice is ignored")
		Rebirth.build()
		Rebirth._zonesBeaten = { 7 }
		check(Rebirth.zoneLine() == nil, tag .. ": O3 the Rebirth card has no zone line")
		Rebirth._zonesBeaten = { 1, 2, 3, 4, 5, 6 }
		check(Rebirth.zoneLine() == nil, tag .. ": O3 (F2) zone 6 beaten, ZONE7 off: still no zone line (no 'Beat Zone 7')")
		Rebirth._zonesBeaten = { 7 }
		Rebirth.open(); task.wait(0.15)
		check(not hasText(Hud.layer():FindFirstChild("Modal_Rebirth"), "Zone 7"), tag .. ": O3 no 'Zone 7' on the card")
		Rebirth.close(); task.wait()
		Rebirth._zonesBeaten = nil
		BossPanel.build()
		do
			BossPanel.open({ uid = "u2", creatureId = "z6_t1", level = 2, income = 100, spot = 1 })
			task.wait(0.15)
			check(BossPanel._runnerLine == nil and hasText(Hud.layer():FindFirstChild("Modal_Boss"), "ZONE 6  SPACE BASEPLATE"), tag .. ": O4 a zone 6 boss panel: no runner line, zone 6 words")
			BossPanel.close(); task.wait()
		end
		BagPanel.build()
		BagPanel.onState({ tier = 6, strengthLevel = 33, speedLevel = 3 })
		BagPanel.open(); task.wait(0.15)
		check(hasText(Hud.layer():FindFirstChild("Modal_Bag"), "TIER 6 / 6") and not hasText(Hud.layer():FindFirstChild("Modal_Bag"), "FOSSIL"), tag .. ": O5 BAG7 off: TIER 6 / 6, no Fossil Bag")
		BagPanel.close(); task.wait()
		Stampede.reset()
		Stampede.onAttributes()
		check(Stampede.snapshot().plate == nil, tag .. ": O7 ZONE7 off: Stampede.onAttributes builds nothing")
		local _ = before
		Hud.destroy()
		task.wait()
	end
end)
if not ok then
	failed += 1
	print("ScreensM75: ERROR " .. tostring(err))
end
Stampede.reset()
Stampede._reduced = nil
ZoneCard._clock, ZoneCard._reduced = nil, nil
ZoneGoal._on, ZoneGoal._power, ZoneGoal._rebirths, ZoneGoal._now, ZoneGoal._tutorial, ZoneGoal._fight, ZoneGoal._reduced = nil, nil, nil, nil, nil, nil, nil
Rewards._fire, Rewards._now = nil, nil
Rebirth._zonesBeaten = nil
DropConfirm._stampede = nil
pcall(function() DropConfirm.close() end)
pcall(function() ZoneGoal.destroy() end)
pcall(function() Arrow.clear("zoneReady") end)
pcall(function() ZoneCard.reset() end)
pcall(function() Hud.destroy() end)
-- M75-FRICTION-FIX: a fixed list (pairs() skipped the hooks that were nil before the run, so they were left "off")
for _, name in ipairs({ "ZONE7", "BAG7", "RED_PANDA" }) do workspace:SetAttribute("HFB_Flag_" .. name, hookWas[name]) end
if flagsCopy then
	for name, val in pairs(savedFlags) do flagsCopy:SetAttribute(name, val) end
end
if createdFlags then
	local f = ReplicatedStorage:FindFirstChild(Features.FOLDER)
	if f then f:Destroy() end
end
for _, gui in ipairs(StarterGui:GetChildren()) do
	if gui.Name == "HussHud" then gui:Destroy() end
end
local _ = { Hs, TY, pct }
print(("ScreensM75: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensM75: PASS" or "ScreensM75: FAIL")
