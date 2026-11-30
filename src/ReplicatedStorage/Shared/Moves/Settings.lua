--!nonstrict
-- Moves/Settings: the numbers behind boss walking, turning, pad idles and what animates when (M3-F2-1 + M3-F3-1;
-- team/requirements/m3-boss-motion-and-auras.md sections 2 and 3). Numbers only: no colours, no ids, no names.
-- Quality levels follow the aura budget's: 1 phone, 2 mid, 3 high (desktop). Indexed tables below are [level].
local S = {}

-- Walk cycle: one cycle is two steps and covers STRIDE_H x H studs; T = clamp(STRIDE_H x H / speed, T_MIN, T_MAX).
-- M6-MO-1: [4] the charger (a quadruped's cycle: its leg angles come from STANCE = this / 2, Moves/charger.lua), [6] the flyer (a hover: no feet)
S.STRIDE_H = { [1] = 0.55, [2] = 0.45, [3] = 0.60, [4] = 0.80, [5] = 0.80, [6] = 0.60, [7] = 0.60 } -- by body type: biped, squat, tailed, charger, swayer, flyer, floater (M6-CR-S2: a glide, as the flyer)
S.T_MIN, S.T_MAX = 0.6, 2.0
S.STRIDE_TOLERANCE = 0.3 -- |speed x T - STRIDE_H x H| <= this x STRIDE_H x H, unless T was clamped
S.CROSSFADE = 0.2 -- seconds a base loop takes over from the one it replaces (no pop on start or stop)

-- Turning to face (visual only; the position is the clock's): yaw chases the heading by clamp(delta x TURN_FOLLOW, +-rate x dt).
S.TURN_RATE = { small = 270, big = 200 } -- degrees per second; `big` above TURN_BIG_H studs of height
S.TURN_BIG_H = 7
S.TURN_FOLLOW = 10
S.TURN_STEP_MIN = 25 -- stopped with more than this left to turn: the walk plays in place, stepping round
S.TURN_STEP_DONE = 10 -- at less than this it eases to idle
S.TURN_STEP_RATE = 0.6 -- loop speed multiplier while stepping round in place
S.TURN_ROLL = 6 -- degrees of Body roll at 90 degrees of turn left

-- What animates (nearest first). Beyond the range, or past the cap, a boss slides in its rest pose with no animation.
S.WALK_RANGE = { 100, 120, 150 } -- studs from the camera
S.WALK_MAX = { 12, 24, 40 } -- walkers animating at once
S.IDLE_RANGE = 150 -- idle and halfIdle loops: beyond this nothing (M3-40a)
S.NEAR_STUDS = 60 -- within this a walker updates at NEAR_HZ, beyond at FAR_HZ
S.NEAR_HZ, S.FAR_HZ = 30, 15
S.IDLE_HZ = 15 -- idle, halfIdle and the pad extras: stepped motion reads fine at about 15 updates a second
S.POLICY_S = 0.2 -- how often the cull, caps and pad schedule are decided

-- Bosses on base pads (placed bosses: BossMoves.loop(model, "halfIdle")).
S.PAD_RANGE = { 60, 80, 100 } -- studs from the camera to play an extra loop
S.PAD_MAX = { 4, 8, 12 } -- extra loops playing at once
S.PAD_GAP = { 2.5, 6 } -- half idle between two extras, seconds (random in the range)
S.PAD_FOV_FACTOR = 0.6 -- on screen: dot(camera look, direction to the boss) > cos(this x field of view)
S.PAD_LOOPS = { "pad1", "pad2", "pad3", "pad4" }

-- Reactions on base pads.
S.NOTICE_RADIUS = 14 -- the local player within this many studs of a placed boss
S.NOTICE_COOLDOWN = 20 -- per boss, seconds
S.NOTICE_NEAREST = 3
S.NOTICE_YAW = 70 -- the head turns up to this many degrees (the move's Head r.y is this; BossMoves scales it)
S.CHEER_MAX = 6
S.CHEER_STAGGER = 0.08

S.ENRAGE_SPEED = 1.25 -- base loop speed multiplier for the rest of an enraged fight

function S.level()
	local UIS = game:GetService("UserInputService")
	return (UIS.TouchEnabled and not UIS.KeyboardEnabled) and 1 or 3
end

-- T for a boss of body type `bodyType`, height H, walking `speed` studs a second; and whether the clamp changed it.
function S.cycleLength(bodyType: number, H: number, speed: number)
	local stride = (S.STRIDE_H[bodyType] or 0.55) * H
	local raw = stride / math.max(speed, 1e-3)
	local T = math.clamp(raw, S.T_MIN, S.T_MAX)
	return T, T ~= raw, stride
end

return S
