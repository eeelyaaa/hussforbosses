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
-- W5-FIX-A (PERF-2, the G3 open row "hub 6,516 > 6,000 at radius 512"): the zone Regions are NONATOMIC. The docs (Instance
-- streaming, read 2026-11-29): an Atomic model streams in whole "when a descendant BasePart is eligible", so zone 3's Region
-- (gate at Z 636, 506 studs from the hub centre) arrived whole (~700 parts) inside the 512 radius, every wall 200 studs further
-- on included. Nonatomic, each Region part streams on its own distance: inside the hub nothing within 512 changes (zones 1-2 and
-- zone 3's gate are still there); what is past 512 down the lane stops loading. No client code reads a Region (repo scan). The
-- radius stays 512. Plots, hazards, pads stay Atomic, the skyline and bosses Persistent.
local nreg = 0
local zs = workspace:FindFirstChild("Zones")
if zs then for _, z in ipairs(zs:GetChildren()) do local r = z:FindFirstChild("Region") if r and r:IsA("Model") then r.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic nreg += 1 end end end
check(("%d zone Regions Nonatomic (W5-FIX-A)"):format(nreg), nreg == 6)
-- ... and the client lets go of what it walked past: Opportunistic streams regions beyond StreamingTargetRadius out without memory
-- pressure (docs; G3 saw 8,775 parts still loaded in zone 3 after walking there, Studio PC never streamed out under LowMemory)
local okSO = pcall(function() workspace.StreamOutBehavior = Enum.StreamOutBehavior.Opportunistic end)
check("StreamOutBehavior Opportunistic (W5-FIX-A)", okSO and workspace.StreamOutBehavior == Enum.StreamOutBehavior.Opportunistic)
local bad = 0
for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") and m.Name:match("^Boss_z%d_t%d$") and m.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent and not m:IsDescendantOf(workspace.ReviewLine) then bad += 1 end
end
check("every Boss_* model outside the review line is Persistent", bad == 0)
-- M5 PERF-1 (scripter-g3, 2026-11-29; m5-plan "Streaming radius": 1,024 now, 512 if loaded parts at the hub pass 6,000): measured at
-- 1,024 on the phone profile, the client held 7,980 parts at the hub centre and 8,780 in every zone (the whole world). The skyline and
-- the boss models stay Persistent; the zone Regions are Atomic (a zone arrives whole). Pop-in at the gates is an on-screen look.
-- M5 G5 (TEAM CALL M5-G5-2, W5-FIX-A's named lever): measured at 512 with Nonatomic Regions + Opportunistic, the hub centre held 6,119
-- and the hub gate 6,336 (budget 6,000); at every gate the next zone was already whole (no pop-in). Radius 448: zone 3 leaves the
-- hub centre's reach and only its first studs stay in the gate's; a zone (200 long) still loads whole before its gate is reached.
-- M6 PERF-F (TEAM CALL M6-PERFF-5): 448 -> 384. Measured after a real walk (review line excluded, it never ships): zone 1 mid 6,138 -> 5,920, zone 3 mid
-- 7,016 -> 5,919 (the far hub and plots stream out: hub 2,006 -> 1,592, plots 1,016 -> 508), hub gate 5,725 -> 5,454. The next zone is still whole at each
-- gate and from the hub gate (zone 2 765/765). 320 was measured too (zone 1 5,727, zone 3 3,562) but leaves zone 2's far half unloaded from the hub
-- gate, where it shows through the gate openings: not taken without a look.
workspace.StreamingTargetRadius = 384
if workspace.StreamingMinRadius > 384 then workspace.StreamingMinRadius = 64 end
check("StreamingTargetRadius 384 (M6 PERF-F: zone 1 mid 6,138 / zone 3 mid 7,016 > 6,000 at 448)", workspace.StreamingTargetRadius == 384)
print(("SetStreamingModes: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails))
