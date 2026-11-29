--!strict
-- Ui/Tutorial: the tutorial overlay (G15): the darkened screen with a soft-edged hole, the bouncing arrow at the hole,
-- the one-line strip at top centre, Skip and its confirm. STUB by M5-C-1 (m5-contract.md section 7, the spotlight API);
-- filled by M5-T-2 (W2) from the kit (Ui/Kit, frozen in W2) and Config.Tutorial. The overlay NEVER blocks input: every
-- frame it draws has Active = false and no button under the hole.
--
-- The spotlight API (Controllers/Tutorial calls it; screens register their targets):
--   Tutorial.setTarget(name, getter)   getter() -> GuiObject | BasePart | Model | Vector3 | nil. Registered names
--                                      (Config.Tutorial.STEPS[i].target; 'a+b' = one hole around both, 'a>b' = a then b):
--                                      hussButton, holdBar (Ui/HussButton, Ui/HussBar: F-3); tile.<slot> (Ui/Hud: U-1 /
--                                      RU-1); upgrades.strength (Ui/Upgrades: UF-2); bossPanel.upgrade (Ui/BossPanel:
--                                      UF-2); rewardCard (this module); bagPad, cashPad, emptySpot, placedBoss, bagBoss,
--                                      fightBoss, powerGoal (Controllers/Tutorial resolves these from the world and
--                                      Tutorial.State.target).
--   Tutorial.target(name) -> any?      the getter's answer now
--   Tutorial.show(spec)                spec = { kind = 'screen'|'world', target = name | GuiObject | BasePart | Vector3,
--                                      dim = 0..1 (screen; default Config.Tutorial.DIM), vignette = 0..1 (world),
--                                      line = string (already filled from Names.ui.tutorial), lineColor = 'normal'|'red',
--                                      skip = boolean, arrow = boolean (default true on screen steps), chip = { have, need }? }
--   Tutorial.hide()                    removes everything (fades)
--   Tutorial.pulse()                   the 45 s no-progress pulse (line and beacon)
--   Tutorial.onSkip(fn())              the confirm's SKIP press (Controllers/Tutorial sends Tutorial.Skip)
--   Tutorial.onClaim(fn())             the T14 card's CLAIM press (Controllers/Tutorial sends Tutorial.Advance)
--   Tutorial.start(ctx)
local Tutorial = {}
Tutorial.AUTO_START = false
Tutorial.STUB = true

local targets: { [string]: () -> any } = {}
local skipFns: { () -> () } = {}
local claimFns: { () -> () } = {}

function Tutorial.setTarget(name: string, getter: () -> any)
	assert(typeof(name) == "string" and type(getter) == "function", "Ui/Tutorial.setTarget(name, getter)")
	targets[name] = getter
end
function Tutorial.target(name: string): any?
	local g = targets[name]
	if not g then
		return nil
	end
	local ok, v = pcall(g)
	return if ok then v else nil
end
function Tutorial.show(_spec: any) end
function Tutorial.hide() end
function Tutorial.pulse() end
function Tutorial.onSkip(fn: () -> ())
	table.insert(skipFns, fn)
end
function Tutorial.onClaim(fn: () -> ())
	table.insert(claimFns, fn)
end
function Tutorial.start(_ctx: any) end

return Tutorial
