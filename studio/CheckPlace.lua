if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M0 exit check: the open place is owned by the Huss for Bosses group and is the right place.
--   require(game.ServerStorage.DevSync:Clone()).run("CheckPlace.lua")
local GROUP_ID = 432262304
local PLACE_ID = 139279056607944
local GAME_ID = 10779089797

local results = {
	{ "CreatorType is Group", game.CreatorType == Enum.CreatorType.Group, tostring(game.CreatorType) },
	{ "CreatorId is the group", game.CreatorId == GROUP_ID, tostring(game.CreatorId) },
	{ "PlaceId", game.PlaceId == PLACE_ID, tostring(game.PlaceId) },
	{ "GameId", game.GameId == GAME_ID, tostring(game.GameId) },
}
-- SND-404 (scripter-netrate2, 2026-12-02; team/verification/net-rate-2.md): every Sound in the game is made at runtime on the client, so
-- no Sound or AudioPlayer may be saved in the place (a leftover with a dead id made live servers log "Failed to load sound" once a start).
local SOUND_ALLOWED = {} -- full names allowed to keep a saved Sound (none today)
local savedSounds = {}
for _, root in ipairs({ workspace, game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst"), game:GetService("ServerStorage"),
	game:GetService("ServerScriptService"), game:GetService("StarterPlayer"), game:GetService("StarterGui"), game:GetService("StarterPack"),
	game:GetService("SoundService"), game:GetService("Lighting"), game:GetService("Teams") }) do
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("Sound") or d:IsA("AudioPlayer")) and not table.find(SOUND_ALLOWED, d:GetFullName()) then
			table.insert(savedSounds, d:GetFullName() .. "=" .. tostring(if d:IsA("Sound") then d.SoundId else d.AssetId))
		end
	end
end
table.insert(results, { "no Sound / AudioPlayer saved in the place (SND-404)", #savedSounds == 0, if #savedSounds == 0 then "none" else table.concat(savedSounds, "; "):sub(1, 600) })
local failed = 0
for _, r in ipairs(results) do
	print(("CheckPlace: %s %s (%s)"):format(r[2] and "PASS" or "FAIL", r[1], r[3]))
	if not r[2] then
		failed += 1
	end
end
print(("CheckPlace: %s, %d failed"):format(failed == 0 and "PASS" or "FAIL", failed))
