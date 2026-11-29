if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- SetStreamingModes (M2-34): the streaming mode of every streamed Workspace model the client code reads whole. Re-runnable, idempotent; run it
-- after BuildSlice / BuildStrip / BuildHazards / SetupBosses (they create the models with the default mode).
--   require(game.ServerStorage.DevSync:Clone()).run("SetStreamingModes.lua")
-- TEAM CALL M2-34-1 (vault/roblox-docs/instance-streaming.md):
--   * Boss_* models (SetupBosses / BuildReviewLine set it): Persistent. The review line root is one Persistent Model.
--   * Plot models (Workspace.Plots.PlotN): Atomic. Base / Ring read BagPad, Crate, Bag, Spot_n and the bounding box of a plot as one thing.
--   * Hazard models (tag HFB_Hazard) and the non-Fixed boss pads (tag HFB_BossPad, Kind ~= fixed): Atomic, each is small and read as a unit.
--   * The Fixed pads stay Default: each holds a Persistent boss, and the client waits for the pad's parts (Pads, BossVisuals).
local CollectionService = game:GetService("CollectionService")
local fails, n = 0, 0
local function check(label, ok) print(("SetStreamingModes: %s %s"):format(ok and "PASS" or "FAIL", label)) if not ok then fails += 1 end end
local function atomic(m) if m:IsA("Model") then m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic n += 1 end end
local plots = workspace:FindFirstChild("Plots")
local np = 0
if plots then for _, m in ipairs(plots:GetChildren()) do if m:IsA("Model") then atomic(m) np += 1 end end end
local nh = 0
for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if m:IsA("Model") then atomic(m) nh += 1 end end
local npad = 0
for _, m in ipairs(CollectionService:GetTagged("HFB_BossPad")) do
	if m:IsA("Model") and m:GetAttribute("Kind") ~= "fixed" then atomic(m) npad += 1 end
end
check(("plots %d, hazards %d, rolling pads %d set Atomic"):format(np, nh, npad), np > 0 and nh > 0 and npad > 0)
-- M5-WF-2: the skyline (hills, spires, the Big Bag) is Persistent: it shows over the walls from afar and must never pop in
local sky = workspace:FindFirstChild("Skyline")
if sky and sky:IsA("Model") then sky.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
check("Skyline (when built) is Persistent", sky == nil or sky.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
local nreg = 0
local zs = workspace:FindFirstChild("Zones")
if zs then for _, z in ipairs(zs:GetChildren()) do local r = z:FindFirstChild("Region") if r and r:IsA("Model") then r.ModelStreamingMode = Enum.ModelStreamingMode.Atomic nreg += 1 end end end
check(("%d zone Regions Atomic"):format(nreg), nreg == 6)
local bad = 0
for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") and m.Name:match("^Boss_z%d_t%d$") and m.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent and not m:IsDescendantOf(workspace.ReviewLine) then bad += 1 end
end
check("every Boss_* model outside the review line is Persistent", bad == 0)
-- M5 PERF-1 (scripter-g3, 2026-11-29; m5-plan "Streaming radius": 1,024 now, 512 if loaded parts at the hub pass 6,000): measured at
-- 1,024 on the phone profile, the client held 7,980 parts at the hub centre and 8,780 in every zone (the whole world). The skyline and
-- the boss models stay Persistent; the zone Regions are Atomic (a zone arrives whole). Pop-in at the gates is an on-screen look.
workspace.StreamingTargetRadius = 512
check("StreamingTargetRadius 512 (PERF-1; loaded parts at the hub passed 6,000 at 1,024)", workspace.StreamingTargetRadius == 512)
print(("SetStreamingModes: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
