--!strict
-- Config.PetsLook: how pets are drawn (M3-F9-5; Controllers/Pets). Pure visuals: nothing here changes a result.
-- Look rules: requirements/m3-pets-look.md sections 3 (idles) and 4 (budget). Slots use Config.Pets.FOLLOW_BEHIND / FOLLOW_SIDE.
-- Units: studs, seconds, degrees.
local P = {}

-- Follow motion (client-side, smoothed; everything is a rate in 1/s: the share of the gap closed is 1 - exp(-rate * dt)).
P.POS_RATE = 9 -- sideways and back position
P.Y_RATE = 7 -- height (a jump lifts the pet about half as far)
P.YAW_RATE = 10 -- the owner's heading the pet faces and keeps its slots behind
P.LEAN_RATE = 8
P.TELEPORT = 35 -- a target further than this from the pet (a teleport, a respawn) snaps the pet there
P.THIRD_EXTRA_BEHIND = 2.5 -- (slot 3 at 1.0 + 2.5 = 3.5 back; look review F3) -- slot 3 stands this much further back than slots 1 and 2 ...
P.THIRD_SIDE = 5.5 -- ... and this far out on the right (never in the middle: that is the camera-to-avatar line)
P.FOLLOW_SCALE = 0.75 -- followers are drawn at this share of the template's size (plot pets stay full size)
P.MOVING_SPEED = 1.5 -- studs/s of the pet itself above which the owner counts as moving (hop, lean)

-- Hover pets: lifted this much (the model's origin is its base), with a slow Sine bob.
P.HOVER_LIFT = 1
P.BOB_AMP = 0.15
P.BOB_PERIOD = 1.4
-- Hop pets: a hop of HOP_H in HOP_T seconds per step while the owner moves; the current hop finishes when the owner stops.
P.HOP_T = 0.3

-- Limits (m3-pets-look.md section 4: 8 players x 3 followers = 24 pets worst case). Own pets always count first; then by distance
-- to the camera. Phones (touch, no keyboard) draw half as many followers and fewer plot pets: the far ones go first.
P.FOLLOW_DIST = 110 -- other players' followers beyond this (from the camera) are not drawn
P.PLOT_DIST = 150 -- plot pets (not shown, standing on the plot): like placed bosses, within 150 studs, no idle
P.TELL_DIST = 60 -- the idle tell (moving part) only within this of the camera; further pets stand at rest pose
P.BUDGET_FOLLOW = 24
P.BUDGET_FOLLOW_PHONE = 12
P.BUDGET_PLOT = 12
P.BUDGET_PLOT_PHONE = 4
P.PICK_EVERY = 0.25 -- seconds between the choice of which pets exist (spawn, remove, slot, plot spot)

-- Staying out of the way (the camera sits behind the avatar): a pet near the camera, or on the line from the camera to its own
-- owner, fades (LocalTransparencyModifier, this client only). Pets never collide or answer raycasts (CanQuery off).
P.CAM_NEAR = 7 -- fully faded at this distance from the camera, clear again at CAM_NEAR + CAM_NEAR_BAND
P.CAM_NEAR_BAND = 3
P.CAM_LINE = 2.4 -- own pets closer than this to the camera-to-avatar line fade to CAM_LINE_FADE
P.CAM_LINE_FADE = 0.75
P.FADE_RATE = 10

-- Plot pets stand in a row beside the bag (the plot's Bag model's bounding box): gap from its side, then between pets.
P.PLOT_SIDE_GAP = 3.5
P.PLOT_STEP = 3.8
P.PLOT_MAX = 4

-- Per pet (structure, so not in the skin). mode: hop or hover. hopH: hop height (studs). leanMove: lean into the direction of travel
-- while moving; leanAlways: lean all the time (the duck). leanDeg: forward lean. tell: the idle part (Controllers/Pets TELLS).
P.PETS = {
	pet_power = { mode = "hop", hopH = 0.5, tell = "flex" }, -- FistL / FistR take turns, a 15 deg pump every 2 s
	pet_cash = { mode = "hover", leanMove = true, leanDeg = 10, tell = "flap" }, -- WingL / WingR flap in two snapped poses every 0.25 s
	pet_zoom = { mode = "hover", leanMove = true, leanAlways = true, leanDeg = 10, tell = "rocket" }, -- Sig shakes 1 deg at 12 Hz, SigFlame flickers
	pet_brawler = { mode = "hop", hopH = 0.5, tell = "jab" }, -- a jab triplet every 3 to 5 s
	pet_guard = { mode = "hop", hopH = 0.3, tell = "heart" }, -- low, short hops; Sig (heart) beats twice every 1.2 s
	pet_focus = { mode = "hover", tell = "ring" }, -- seated: no lean; Sig (ring) turns once every 4 s
	pet_vault = { mode = "hop", hopH = 0.5, tell = "door" }, -- Sig (door) swings open every 5 to 7 s
} :: { [string]: { mode: string, hopH: number?, leanMove: boolean?, leanAlways: boolean?, leanDeg: number?, tell: string } }

-- Tells (degrees, studs, seconds).
P.FLEX_DEG = 15
P.FLEX_PERIOD = 2
P.FLAP_STEP = 0.25
P.FLAP_UP_DEG = 20
P.FLAP_DOWN_DEG = -8
P.ROCKET_SHAKE_DEG = 1
P.ROCKET_SHAKE_HZ = 12
P.FLAME_MIN = 0.8
P.FLAME_MAX = 1.1
P.FLAME_SPRINT = 1.3
P.FLAME_SPRINT_SPEED = 18 -- the owner's studs/s above which the flame is at FLAME_SPRINT
P.JAB_OUT = 0.28 -- 0.08 H of a 3.5-stud pet
P.JAB_STEP = 0.14
P.JAB_EVERY_MIN = 3
P.JAB_EVERY_MAX = 5
P.HEART_PERIOD = 1.2
P.HEART_BEAT_S = 0.2 -- one beat, 1.0 -> 1.15 -> 1.0
P.HEART_BEAT2_AT = 0.25
P.HEART_MAX = 1.15
P.RING_PERIOD = 4
P.DOOR_DEG = 70
P.DOOR_OPEN_S = 0.15
P.DOOR_HOLD_S = 0.6
P.DOOR_EVERY_MIN = 5
P.DOOR_EVERY_MAX = 7

return P
