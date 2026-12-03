--!strict
-- Config.Feel: every number of the client Feel layer (M3, the manager's F11; team/requirements/m3-feel.md).
-- Read by Controllers/Feel only. Colours are the skin's (Skin.Effects.feel); nothing here is shown to a player.
-- Units: studs, degrees, seconds, 0..1 shares. Tests override at runtime, never by editing this file.
--
-- Scale: shake stays special. Only five things move the camera hard: a three (perfect release), being hit, the last
-- heart, a boss defeated, a boss placed (a light thud). Everything else answers with UI motion, particles and haptics.
local Feel = {}

-- ------------------------------------------------------------------------------------------------ camera shake
-- Trauma model: events ADD trauma (0..1, capped at MAX_TRAUMA); shake = trauma ^ EXPONENT; trauma falls DECAY per second.
-- Offsets are smooth noise at FREQ_HZ, applied on top of whatever the camera owner wrote this frame (RenderStep
-- priority Camera + 1); when trauma is 0 the camera is exactly the owner's.
Feel.SHAKE = {
	MAX_TRAUMA = 1,
	EXPONENT = 2,
	DECAY = 1.8, -- trauma per second (a full 1.0 is gone in 0.55 s)
	MAX_POS = 0.55, -- studs at trauma 1 (x and y, camera space)
	MAX_ROLL = 1.4, -- degrees at trauma 1
	MAX_PITCH_YAW = 0.9, -- degrees at trauma 1
	FREQ_HZ = 16,
	REDUCED_MULT = 0, -- Reduced motion: shake x this (0 = none)
	DIR_DECAY = 9, -- directional kick: exp(-DIR_DECAY t), studs
	DIR_FREQ_HZ = 11, -- the kick wobbles once or twice as it settles
	MAX_DIR = 0.6, -- studs, cap of a directional kick
	REST_EPS = 1e-4, -- below this the shake counts as at rest
}

-- ------------------------------------------------------------------------------------------------ camera punch
-- A one-shot bump: offset = peak * sin(pi * t / dur) for t < dur, exactly 0 after. pos along the camera's look (+ = in),
-- up (+ = up); pitch/roll in degrees. Several punches add; the sum is capped at MAX_POS / MAX_ANGLE.
Feel.PUNCH = {
	MAX_POS = 0.8,
	MAX_ANGLE = 3,
	SLOTS = 6, -- pooled punch slots (the oldest is reused)
}

-- ------------------------------------------------------------------------------------------------ hit stop
-- Client time feel only: the LOCAL character's playing AnimationTracks are held at SPEED for the length, then given back
-- their own speed; the Feel layer's own motion (pops, shake phase) holds too. Never a clock, never gameplay timing,
-- never the hold bar, never another player's character, never a boss (BossMoves owns its tweens).
Feel.HITSTOP = {
	MAX_S = 0.16, -- a request is capped here
	MIN_GAP_S = 0.25, -- a second request inside this is dropped (no stutter on a combo)
	REDUCED = false, -- Reduced motion cuts hit stop
}

-- ------------------------------------------------------------------------------------------------ screen overlays
-- Full-screen UI effects (EXEMPT from the stud-tile rule: they are not panels, they are the screen's edge; style guide
-- 6 "Scaling" covers panels and plates). Drawn in their own ScreenGui UNDER the HUD (DisplayOrder below Hud's), so the
-- Huss button, the hold bar and its perfect zone always draw on top. Edges only: the middle 100 - 2 x EDGE_SHARE of the
-- screen is never tinted. Hard steps, no soft glow (style guide 7): STEPS bands from the edge inwards.
Feel.OVERLAY = {
	DISPLAY_ORDER = 0, -- the HUD is 1
	EDGE_SHARE = 0.18, -- each edge band reaches this share of the screen's short side in
	STEPS = 3, -- hard bands inside an edge (the outer one strongest)
	MIN_GAP_S = 0.34, -- photosensitivity: at most one overlay pulse start per 0.34 s (under 3 a second)
	REDUCED_ALPHA_MULT = 0.35, -- Reduced motion: pulses are this strong and never pulse (one soft step)
	DESAT_S = 0.28, -- desaturate on a hit: in and back out over this
	DESAT = -0.55, -- ColorCorrection Saturation at the peak
}

-- ------------------------------------------------------------------------------------------------ number pops
Feel.POPS = {
	POOL = 10, -- damage numbers (BillboardGuis, sized in studs: they shrink with distance like the world)
	SIZE_H = 0.22, -- a number's height = boss H x this, studs (min MIN_STUDS)
	MIN_STUDS = 1.6,
	RISE_H = 0.25, -- rises boss H x this over LIFE_S
	LIFE_S = 0.55,
	POP_SCALE = 1.35, -- first frame scale, settling to 1 in 0.08 s (style: snap and pop)
	CRIT_SCALE = 1.4, -- the big huss (beat 3 of a three): number size x this
	SPREAD = 0.6, -- random sideways offset, studs x boss H x this / 4
	SHARDS = 4, -- a broken heart throws this many square shards
	SHARD_POOL = 16,
	SHARD_PX = 6,
	SHARD_FLY_PX = 34,
	SHARD_S = 0.35,
	CARD_S = 1.3, -- the boss-defeated card: in 0.12 s (Back Out to 1.12, then 1), held, out 0.15 s
	CARD_IN_S = 0.12,
	CARD_OUT_S = 0.15,
	CARD_Y = 0.22, -- card centre, share of the screen height from the top: below the counter row, above the hold bar and the button (phone 874 x 402: y 49..127 at the 1.12 peak; the bar starts at 136). The fight plate is hidden by then (the win ends the fight)
}

-- ------------------------------------------------------------------------------------------------ particles
-- One pooled emitter each, moved to the spot and Emit(n). Counts are phone-safe: never over 24 for a hit, 60 for a
-- celebration (style guide 7).
Feel.PARTICLES = {
	DUST = { size = 0.35, speed = { 4, 7 }, life = { 0.3, 0.45 }, spread = 50 },
	CONFETTI = { size = 0.3, speed = { 10, 16 }, life = { 0.6, 0.9 }, spread = 70 },
	CUBES = { size = 0.4, speed = { 6, 10 }, life = { 0.35, 0.5 }, spread = 60 },
	MAX_HIT = 24,
	MAX_CELEBRATION = 60,
}

-- ------------------------------------------------------------------------------------------------ haptics
-- Gamepad: HapticService motors (Large) where IsMotorSupported. Touch: a HapticEffect (pcall'd; absent = nothing).
-- strength 0..1, length seconds; kind is the HapticEffectType tried for touch.
Feel.HAPTIC = {
	ENABLED = true,
	MIN_GAP_S = 0.05,
}

-- ------------------------------------------------------------------------------------------------ bag recoil, gloves
Feel.BAG = {
	FIND_RADIUS = 30, -- the bag within this of the avatar is the one hit
	TILT_DEG = { 3, 5, 9 }, -- by beat: 1, 2, 3 (beat 3 of a three is the big one)
	SQUASH = { 0.96, 0.94, 0.9 }, -- height x this, width x (2 - this) (style guide 5: never under 0.85)
	RECOIL_S = 0.14, -- out in 30 percent, back in the rest
	DUST = { 2, 3, 4 },
}
Feel.GLOVE = {
	POP = { one = 1.08, two = 1.12, three = 1.2 }, -- style guide: a fist may pop to 1.2 on its impact frame
	POP_S = 0.09,
}

-- ------------------------------------------------------------------------------------------------ the events
-- Each row: what the Feel layer does for one event. Missing keys = nothing of that kind.
--   trauma       added to the shake
--   dir          a directional kick, studs (away from `from`; or straight back)
--   punch        { pos, up, pitch, roll, dur }
--   hitStop      seconds
--   slowmo       { speed, dur }: local tracks at this speed (after the hit stop)
--   edge         { color = Effects.feel key, alpha (0..1 opacity of the outer band), dur }
--   pulse        heartbeat edge: { color, alpha, period }
--   desat        true: the hit desaturate
--   haptic       { strength, dur, kind }
--   dust/coins/confetti/cubes   particle counts
--   bar          true: the hold bar's outline flashes (never covers the bar)
--   glove        'one'|'two'|'three'
--   alias        (M5-F-4) the name listeners (Audio, Feel.onEvent) hear instead of the row's own: the new rows hit and windupStart keep the
--                names the sounds already hang on (playerHit, bossWindup)
Feel.EVENTS = {
	-- the release huss (Hold 'released')
	hussThree = { trauma = 0.42, punch = { pos = 0.28, up = 0, pitch = -0.7, roll = 0, dur = 0.12 }, bar = true, glove = "three", haptic = { strength = 0.55, dur = 0.07, kind = "GameplayCollision" } },
	hussNear = { punch = { pos = 0.1, up = 0, pitch = -0.25, roll = 0, dur = 0.09 }, glove = "two", haptic = { strength = 0.3, dur = 0.04, kind = "UIClick" } },
	hussTap = { glove = "one", haptic = { strength = 0.15, dur = 0.03, kind = "UIClick" } },
	hussOver = { haptic = { strength = 0.1, dur = 0.03, kind = "UIClick" } },
	-- each landed beat on the own bag (BurstClock.onBeat, context bag)
	bagHit = { haptic = { strength = 0.12, dur = 0.025, kind = "UIClick" } }, -- bag recoil + dust from Feel.BAG
	bagHitBig = { trauma = 0.12, haptic = { strength = 0.35, dur = 0.05, kind = "GameplayCollision" } }, -- beat 3 of a three
	-- the player hits the boss (Fight.Beat): damage number always; the rest by size
	bossHit = { haptic = { strength = 0.2, dur = 0.03, kind = "UIClick" } },
	bossHitPerfect = { hitStop = 0.06, punch = { pos = 0.18, up = 0, pitch = -0.4, roll = 0, dur = 0.1 }, haptic = { strength = 0.5, dur = 0.06, kind = "GameplayCollision" } }, -- beat 3 of a three
	-- the boss winds up an attack (BossMoves onMove windup on the fight boss)
	bossWindup = { edge = { color = "warn", alpha = 0.32, dur = 0.3 }, punch = { pos = -0.12, up = 0, pitch = 0, roll = 0.9, dur = 0.3 } },
	-- M5-F-4 (P3, fights that fight back; Controllers/FightEvents): the boss's wind-up starts (a soft tick under the warning edge; listeners
	-- hear it as bossWindup), the player's release counters it (a big satisfying hit: 60 ms hit stop, a light shake, a punch in, a firm
	-- buzz; the shake is off with Reduced motion or the Screen shake setting, the hit stop with Reduced motion), the strike lands (the
	-- getting-hit set plus a flinch: the camera drops and tips; listeners hear it as playerHit).
	windupStart = { alias = "bossWindup", edge = { color = "warn", alpha = 0.32, dur = 0.3 }, punch = { pos = -0.12, up = 0, pitch = 0, roll = 0.9, dur = 0.3 }, haptic = { strength = 0.12, dur = 0.03, kind = "UIClick" } },
	counter = { trauma = 0.3, hitStop = 0.06, punch = { pos = 0.3, up = 0, pitch = -0.7, roll = 0, dur = 0.12 }, haptic = { strength = 0.7, dur = 0.08, kind = "GameplayCollision" } },
	hit = { alias = "playerHit", trauma = 0.62, dir = 0.42, punch = { pos = -0.22, up = -0.1, pitch = 0.8, roll = 0, dur = 0.16 }, edge = { color = "hit", alpha = 0.55, dur = 0.32 }, desat = true, haptic = { strength = 0.9, dur = 0.16, kind = "GameplayExplosion" } },
	-- M5 fun layer (m5-fun-ui.md "Haptics"): claims are felt on a phone. Called by the screens (Ui/Rewards, Rebirth, the rarity reveal).
	rewardClaimed = { haptic = { strength = 0.5, dur = 0.08, kind = "UINotification" } },
	rebirthDone = { haptic = { strength = 0.5, dur = 0.08, kind = "UINotification" } },
	rarityReveal = { haptic = { strength = 0.5, dur = 0.08, kind = "UINotification" } },
	-- the player is hit (Fight.Heart, at the attack's impact frame)
	playerHit = { trauma = 0.62, dir = 0.42, edge = { color = "hit", alpha = 0.55, dur = 0.32 }, desat = true, haptic = { strength = 0.9, dur = 0.16, kind = "GameplayExplosion" } },
	lastHeart = { trauma = 0.8, dir = 0.55, edge = { color = "hit", alpha = 0.7, dur = 0.4 }, desat = true, pulse = { color = "hit", alpha = 0.28, period = 0.85 }, haptic = { strength = 1, dur = 0.25, kind = "GameplayExplosion" } },
	-- a hazard knocks the carried boss off (Carry.State carrying -> dropped)
	hazardHit = { trauma = 0.5, dir = 0.35, edge = { color = "hit", alpha = 0.45, dur = 0.3 }, haptic = { strength = 0.7, dur = 0.12, kind = "GameplayExplosion" } },
	-- the boss is beaten (Fight.State win)
	bossDefeated = { trauma = 0.7, hitStop = 0.12, slowmo = { speed = 0.35, dur = 0.3 }, punch = { pos = -0.6, up = 0.25, pitch = 0, roll = 0, dur = 0.55 }, confetti = 48, card = true, haptic = { strength = 0.8, dur = 0.22, kind = "GameplayExplosion" } },
	-- carry and base
	carryPickup = { punch = { pos = 0, up = -0.12, pitch = 0, roll = 0, dur = 0.12 }, dust = 4, haptic = { strength = 0.35, dur = 0.05, kind = "GameplayCollision" } },
	bossPlaced = { trauma = 0.28, dust = 6, coins = 14, haptic = { strength = 0.5, dur = 0.08, kind = "GameplayCollision" } },
	incomeCollect = { coins = 8, haptic = { strength = 0.2, dur = 0.03, kind = "UIClick" } },
	-- menus
	upgradeBought = { confetti = 24, haptic = { strength = 0.3, dur = 0.04, kind = "UINotification" } },
	petEquipped = { confetti = 16, haptic = { strength = 0.25, dur = 0.04, kind = "UINotification" } },
	zoneEntered = { edge = { color = "white", alpha = 0.18, dur = 0.45 }, punch = { pos = -0.2, up = 0.05, pitch = 0, roll = 0, dur = 0.45 } },
	refusal = { shakeButton = true, haptic = { strength = 0.25, dur = 0.06, kind = "UIClick" } },
	-- M4-05 (m4-f10-banner.md "Needs from others"): Ui/EventBanner plays this as each server announcement's stage starts (info = { key, kind }:
	-- the announcement key and 'titan' | 'rush'). Light on purpose: a small notification buzz; the banner's own drop-in is the visual and
	-- Controllers/Audio plays the stinger straight from Events.Announce (so a stinger is heard even while a fight hides the big plate).
	eventAnnounce = { haptic = { strength = 0.25, dur = 0.05, kind = "UINotification" } },
	-- M4-F10-3 (applied at M4 integration): a Titan lands within 80 studs (BossFx.arrive plays it; the row animator-titan specified)
	titanArrive = { trauma = 0.5, punch = { pos = -0.3, up = 0.1, pitch = 0, roll = 0, dur = 0.4 }, haptic = { strength = 0.6, dur = 0.15, kind = "GameplayExplosion" } },
	-- M6-FE-1 (m6-design.md s2.2): another player's fight boss lands a blow within HIT_WEIGHT.WATCH_STUDS. The values here are the
	-- weight-1 floor; Controllers/Feel replaces trauma (the weight row's x WATCH_TRAUMA_MULT), dust and cubes by the weight. No hit
	-- stop, edge, haptic or knock-back. Listeners hear it as bossImpact with the weight fields (Audio plays the layers at 3D distance).
	bossImpact = { trauma = 0.14, watch = true },
	-- M6-FE-1 (audit A6, m6-design.md s4): a boss is sold (Base.Result action sell, ok): the cash pop (incomeCollect's coins x 2) and
	-- a short thud, the sound is Audio's (`sell` / `cash_collect` on bossSold). info = { cash }.
	bossSold = { trauma = 0.1, coins = 16, dust = 6, punch = { pos = 0.1, up = 0, pitch = -0.25, roll = 0, dur = 0.1 }, haptic = { strength = 0.4, dur = 0.06, kind = "GameplayCollision" } },
	-- M7 W1 (animator-vfx, m7-spec 1.7; Controllers/Giant plays them, flag GIANT): the giant's moments. `falloff` (giant rows only): the camera, haptic and
	-- punch fade with the avatar's distance from info.at (x (1 - d / falloff)) and are skipped beyond it; particles still burst at info.at. The names are the
	-- sound moments of spec 1.7 (Audio hears them through Feel.onEvent; giantStep carries weight 4).
	giantRumble = { trauma = 0.14, haptic = { strength = 0.3, dur = 0.35, kind = "GameplayExplosion" } }, -- the 60 s warning, in zone 1 and the hub (played 3 times over 1.2 s)
	giantArrive = { trauma = 0.6, punch = { pos = -0.3, up = 0.15, pitch = 0, roll = 0, dur = 0.45 }, dust = 14, cubes = 10, haptic = { strength = 0.8, dur = 0.25, kind = "GameplayExplosion" }, falloff = 160 },
	giantStep = { trauma = 0.12, dust = 3, haptic = { strength = 0.15, dur = 0.04, kind = "GameplayCollision" }, falloff = 80 }, -- each footfall, heard to 80 studs (spec)
	giantSlam = { trauma = 0.15, dust = 8, cubes = 8, falloff = 60 }, -- the two-fist slam lands (the fighter's own blow is `hit`, weight 4, on top)
	giantDown = { trauma = 0.45, dust = 16, cubes = 24, haptic = { strength = 0.9, dur = 0.3, kind = "GameplayExplosion" }, falloff = 120 }, -- the topple hits the ground
	giantKeep = { confetti = 30, haptic = { strength = 0.6, dur = 0.12, kind = "UINotification" } }, -- first win: the crate leaves for the plot
	giantLeave = { trauma = 0.25, dust = 10, falloff = 120 }, -- the leap away at the hour's end
	-- M7 W2 (animator-vfx, m7-w2-feel.md; Controllers/Feel plays them, each behind its feature's flag). The names are the sound moments Audio can hang on
	-- (it hears `alias` when a row has one). Shake stays special (the scale note at the top): none of these is a hit, so the camera gets a punch, not a
	-- shake, except UNDERDOG (a small one) and the pile's hop.
	-- HUSS_METER: the bar nears full (Count / Target crosses NEAR_FRAC): a tick, a warm edge. Skipped in a fight.
	meterNear = { edge = { color = "warn", alpha = 0.16, dur = 0.35 }, haptic = { strength = 0.2, dur = 0.04, kind = "UINotification" } },
	-- the bar fills (FilledAt moves): the player-side burst (the callout and the hub tube's flash are the gui's and the builder's)
	meterFull = { punch = { pos = -0.2, up = 0.08, pitch = 0, roll = 0, dur = 0.4 }, edge = { color = "perfect", alpha = 0.3, dur = 0.5 }, confetti = 40, haptic = { strength = 0.6, dur = 0.1, kind = "UINotification" } },
	-- the same, in a fight: a buzz only (the fight camera and the boss are the picture)
	meterFullQuiet = { alias = "meterFull", haptic = { strength = 0.5, dur = 0.1, kind = "UINotification" } },
	-- the 2x Power starts (METER.BOOST_DELAY_S after the fill): a ring of cubes bursts from the feet, a coloured edge, a buzz
	meterBoost = { edge = { color = "coin", alpha = 0.22, dur = 0.4 }, cubes = 14, dust = 6, punch = { pos = 0, up = 0.1, pitch = 0, roll = 0, dur = 0.25 }, haptic = { strength = 0.4, dur = 0.06, kind = "GameplayCollision" } },
	-- UNDERDOG (the winner's Fight.State carries `underdog`; played UNDERDOG.DELAY_S after bossDefeated so the card has landed): a pull-in, a small shake,
	-- a gold edge, confetti, a strong buzz
	underdog = { trauma = 0.18, punch = { pos = -0.3, up = 0.1, pitch = 0, roll = 0, dur = 0.4 }, edge = { color = "perfect", alpha = 0.4, dur = 0.5 }, confetti = 40, haptic = { strength = 0.8, dur = 0.2, kind = "GameplayExplosion" } },
	-- ZONE_GOALS: the avatar's READY burst (ZoneGoal.onReady): confetti above, cubes at the feet, a green edge, a pop
	zoneReady = { edge = { color = "coin", alpha = 0.26, dur = 0.45 }, punch = { pos = -0.2, up = 0.1, pitch = 0, roll = 0, dur = 0.4 }, confetti = 28, cubes = 12, haptic = { strength = 0.5, dur = 0.08, kind = "UINotification" } },
	-- CARRY_STACK: a boss lands on the pile (M7-CS-4: thud + wobble). The wobble is Controllers/Feel's (a stock move up the pile); the thud is here.
	stackHop = { trauma = 0.1, punch = { pos = 0, up = -0.14, pitch = 0, roll = 0, dur = 0.14 }, dust = 6, cubes = 4, haptic = { strength = 0.45, dur = 0.07, kind = "GameplayCollision" } },
	stackHopTall = { alias = "stackHop", trauma = 0.16, punch = { pos = 0, up = -0.2, pitch = 0, roll = 0, dur = 0.16 }, dust = 8, cubes = 6, haptic = { strength = 0.6, dur = 0.09, kind = "GameplayCollision" } },
	-- the pile is knocked off by a hazard (on top of hazardHit's shake): one thud per boss as each lands, staggered by STACK.TOPPLE_STAGGER_S
	stackTopple = { dust = 8, cubes = 8, haptic = { strength = 0.4, dur = 0.06, kind = "GameplayCollision" } },
	-- M7.5 W2 (animator-vfx, M75-MOVES; Controllers/Feel plays them, each only while the thing exists: no Big Stomp model in Workspace = the watcher sees nothing).
	-- Big Stomp's slam (a print's foot lands: Shared/Hazards.stompState "warn" -> "down"): the camera shake and the haptic FADE WITH DISTANCE from the print (`falloff` studs:
	-- full at the print, none at 90), a short pull-down, dust and debris at the print. The dust ring and the print flash are Controllers/Feel's (Config.Feel.M75.STOMP).
	stompSlam = { trauma = 0.5, falloff = 90, punch = { pos = 0, up = -0.16, pitch = 0, roll = 0, dur = 0.18 }, dust = 10, cubes = 8, haptic = { strength = 0.7, dur = 0.1, kind = "GameplayExplosion" } },
	-- the near-miss: the avatar is within STOMP.NEAR_STUDS of a print's edge, outside it, as the foot lands: a warm edge and a tap (the hit's own red edge is hazardHit's)
	stompNear = { edge = { color = "warn", alpha = 0.22, dur = 0.3 }, haptic = { strength = 0.45, dur = 0.06, kind = "GameplayCollision" } },
	-- Rumble Rex's fall-apart (the pile moment, REX.AT_S after bossDefeated): a heavy thud of dust and bricks at the boss, fading with distance
	rexCollapse = { trauma = 0.3, falloff = 70, punch = { pos = 0, up = -0.12, pitch = 0, roll = 0, dur = 0.2 }, dust = 14, cubes = 20, haptic = { strength = 0.5, dur = 0.08, kind = "GameplayCollision" } },
}

-- M7 W1 (animator-vfx; m7-spec 1.6 / 1.7, requirements/m7-giant-look.md): the giant's numbers for Controllers/Giant and the Feel layer. Structure only (studs,
-- seconds, counts); colours come from the world (the eyes' own colour, the crate's) or Skin.Effects.feel. The creature and roamer ids are Config.Giant's;
-- the fallbacks here are only for a place where Config.Giant has not landed.
Feel.GIANT = {
	HIT_WEIGHT = 4, -- the giant's blows land at weight 4 (spec 1.7, M6's table); Shared/Weights would give 2 (a special is 9 studs). HFB_HitWeight still wins
	POLL_S = 0.2, -- how often Controllers/Giant looks for the drawn giant (the roamer is drawn by BossVisuals)
	ARRIVE_WINDOW_S = 3, -- the giant drawn within this of its Boss Hour's start (or of a giantHere banner) plays the arrival; a later joiner sees it standing
	ANNOUNCE_WINDOW_S = 4,
	RUMBLE = { times = 3, every = 1 / 2.5 }, -- giantSoon in zone 1 or the hub (zones 0 and 1): the rumble row this many times
	RUMBLE_ZONES = { [0] = true, [1] = true },
	STEP_STUDS = 80, -- footfalls are felt within this of the avatar (and heard: spec 1.7)
	-- the eyes: dark until the landing, then they flicker on (off / on pairs in seconds), and stay lit
	EYES = { AFTER_LAND_S = 0.25, FLICKER = { 0.07, 0.1, 0.06, 0.14 }, DARK_KEY = "ink" },
	-- the landing shockwave: a ring of cubes on the ground that runs out from the feet and sinks (stepped, no soft glow; style guide 7)
	RING = { cubes = { [1] = 10, [2] = 14, [3] = 18 }, from = 3, toH = 1.6, s = 0.7, size = 1.4, sink = 1.2 },
	SLAM_RING = { cubes = { [1] = 8, [2] = 10, [3] = 12 }, from = 1.5, toH = 0.7, s = 0.4, size = 1.0, sink = 0.8 },
	HOP_STUDS = 50, HOP_MAX = 6, HOP_STAGGER = 0.06, -- other roamers this close hop (notice) at the landing, nearest first
	-- the dizzy stars after the topple (the winner's view): small cubes circling over the face
	DIZZY = { stars = 5, radiusH = 0.14, heightH = 0.85, spinS = 0.9, size = 1.0, bob = 0.3 },
	-- first win: a copy shrinks into a crate that arcs to the winner's plot crate (or straight up and away when it has no plot)
	KEEP = { delay = 1.3, shrinkS = 0.55, flyS = 1.1, arcH = 0.8, crate = 3, startScale = 1, endScale = 0.12 },
	LEAVE_FADE = { from = 1.9, s = 0.6 }, -- seconds into `leave`, fade length
}

-- M7 W2 (animator-vfx): the numbers for the meter, UNDERDOG, zone READY and carry stack rows (Controllers/Feel reads them; structure only).
Feel.M7 = {
	METER = { POLL_S = 0.5, NEAR_FRAC = 0.9, BOOST_DELAY_S = 0.55 }, -- NEAR_FRAC: Config.Meter.NEAR_FRAC wins when it exists
	UNDERDOG = { DELAY_S = 0.5 },
	STACK = {
		POLL_S = 0.05, LAND_MIN_S = 0.35, LAND_MAX_S = 1.2, -- the thud lands when the hop ends (Carry.snapshot().hop), never before MIN, never after MAX (the hop is 0.8 s)
		WOBBLE_MOVE = "hitBig", WOBBLE_STAGGER_S = 0.07, -- a stock move on each boss of the pile, bottom to top: a wave up the pile
		FIND_STUDS = 16, -- the own pile's models are those of workspace.HFB_ClientFx this close to the avatar
		TOPPLE_STAGGER_S = 0.12,
	},
}

-- M7.5 W2 (animator-vfx, M75-MOVES): the numbers for Big Stomp's feel, the Stampede pack and the red panda's moves. Structure only (studs, seconds, counts); colours come from
-- Skin.Effects (feel.dust, feel.white, feel.warn). Cheap by design: a pooled handful of parts, nothing per frame while nothing is live.
Feel.M75 = {
	STOMP = {
		POLL_S = 0.033, -- the watcher reads Controllers/Hazards.stompSnapshot() this often (nothing when no Big Stomp model is drawn)
		STALE_S = 0.25, -- a snapshot older than this (the hazard is culled by distance) is ignored
		LATE_S = 0.15, -- a "down" first seen more than this after the slam is not played (a join mid-stomp)
		SKIP_STUDS = 160, -- a slam this far from the avatar plays nothing (the shake would be zero anyway: falloff 90)
		NEAR_STUDS = 4, -- within this of a print's edge (outside it) as the foot lands = a near-miss
		-- the dust ring: small cubes on the lane running out from the print's edge, sinking and shrinking; never taller than 1.2 studs, so the shadows (flat plates on the lane)
		-- of the other prints stay readable (checked: M75Feel: the ring covers under 12% of any other print's shadow)
		RING = { cubes = 8, size = 0.9, run = 5, s = 0.45, sink = 0.5, pool = 24 },
		-- the print flash: a flat plate over the print, white, fading; 0.15 stud above the print's top (never coplanar)
		FLASH = { s = 0.18, alpha = 0.3, lift = 0.15 },
	},
	STAMPEDE = {
		COUNT = 3, -- raptors in the pack (phone budget: 3 x 3,648 triangles = 11 k for the OWN pack; the others draw a pack of COUNT_FAR)
		COUNT_FAR = 2, -- another player's pack: fewer (the nearest MAX_PACKS only)
		MAX_PACKS = 3, -- the own pack and the 2 nearest others
		CULL_STUDS = 120, -- a pack whose carrier is farther than this is not drawn
		HEIGHT = 3.0, -- a pack raptor's height in studs (a Nip Raptor is 4.2: they are the carrier's little brothers)
		-- slots behind the carrier in its own frame (x right, z back), studs: a V with the third raptor in the middle
		SLOTS = { { -3.2, 4.5 }, { 3.2, 5.5 }, { 0, 8.5 } },
		FOLLOW_K = 10, -- the slot is eased towards at this rate (1/s): the pack lags a turn instead of snapping
		MIN_SPEED = 12, -- below this the pack stands (the carrier stopped: it can only be a hit's aftermath); the run is the walk move at the carrier's speed
		LINES = { count = 10, alpha = 0.5, s = 0.45, w = 0.0045, h = 0.2 }, -- the own screen's speed lines: thin bars sweeping outward from the centre edges
		SCATTER = { s = 0.9, dist = 22, hop = 2.4, spin = 360 }, -- the pack flung out (distance studs, hop height studs, yaw spin), then gone
		LABEL = { w = 12, h = 4, lift = 7, s = 2.2, rise = 3 }, -- "PACK LOST" over the boss: studs, lift above the carrier's root, seconds shown, studs risen in that time
		YELP = 0.3, -- seconds after the scatter starts that the yelp is due (the sound is Audio's: it reads StampedeLostAt itself)
	},
	PANDA = {
		SCARY_EVERY_S = 14, -- Big Scary on every placed panda in view (client-only), each on its own phase
		SCARY_RANGE = 90, -- only pandas this close to the camera play it
		DASH_BACK_S = 0.4, -- the dash home after the slap
		BACK_AFTER_SLAP_S = 0.25, -- after the slap (0.4 s) the panda waits this long, then dashes home
		BOX_RANGE = 150, -- the shadow-box: the owner's own panda, when a win happens within this of the avatar
		BOX_GAP_S = 6, -- never two shadow-boxes inside this
		STOP_SHORT = 3, -- studs short of the pad's centre the dash stops (the panda's paws, not its middle, hit the pad)
	},
	REX = { ID = "z7_t6", AT_S = 0.42 }, -- the pile lands this long after the defeat starts (the defeat move's own 0.42 s key)
}

-- Refusals the Feel layer answers with a shake of the button last pressed (the Upgrades screen shakes its own rows).
Feel.REFUSAL_REMOTES = { { "Base", "Result" }, { "Boss", "Result" }, { "Pets", "Result" }, { "Rebirth", "Result" }, { "Shop", "SpinResult" } }
Feel.REFUSAL_BUTTON_S = 1.5 -- a refusal within this of a press shakes that button
Feel.BUTTON_SHAKE = { px = 6, times = 2 } -- style guide: a disabled tap shakes 6 px twice

Feel.ZONE_POLL_S = 0.5 -- the avatar's zone is read this often (zone entered)
Feel.HEART_IMPACT_WAIT_S = 0.6 -- Fight.Heart waits this long for the attack's impact frame, else plays at FALLBACK
Feel.HEART_IMPACT_FALLBACK_S = 0.21
Feel.HEART_AFTER_IMPACT_S = 0.5 -- M5-F-4: a Fight.Heart this soon after the boss's blow lands at once (the strike is drawn when the hit event comes)

-- ================================================================================================================
-- M6-CT-1 (requirements/m6-contract.md section 3; numbers m6-design.md s2 and s3 VERBATIM, GD-1). Owner from W1: M6-FE-1 (feel)
-- and M6-AU-1 (sound) READ these; nothing reads them until FE-1 / AU-1 land, so the place plays as before. The arithmetic
-- (weight, chain amp, sound layers) is Shared/Weights, so feel and sound can never disagree on a weight (TEAM CALL M6-PL-7).
-- ================================================================================================================

-- 2. Hit weight (N15): how hard a boss hit lands on the player. weight = clamp(1 + sizeStep + rareStep + titanStep, 1, 4),
-- sizeRatio = H / AVATAR_H (the FIXED avatar height, never the real character's). One row per weight; FE-1 reads the feel
-- columns, AU-1 reads layers / db / duck. These rows replace the values of the `hit` / `playerHit` rows when FE-1 lands.
Feel.HIT_WEIGHT = {
	AVATAR_H = 5,
	SIZE_STEPS = { 1.2, 2.0 }, -- sizeRatio at or over each adds 1
	RARE_STEP = { mythic = 1 } :: { [string]: number },
	TITAN_STEP = 1,
	-- H of a boss in a fight by tier (m6-design.md s2.1 table: 4, 5, 6.5, 8, 11, 14), the Starter's, the special's (= Rewards.DAY7.HEIGHT).
	-- A Titan is x Config.Events.TITAN.SCALE (1.3). Structure numbers, not the skin's model heights (those differ by < 7% and give the same weights).
	TIER_H = { 4, 5, 6.5, 8, 11, 14 },
	STARTER_H = 4,
	SPECIAL_H = 9,
	WATCH_STUDS = 40, WATCH_TRAUMA_MULT = 0.25,
	HEART_SOUND_DB = -12, -- the old heart sound (heart_break) under the weight layers
	LAST_HEART_MIN = { trauma = 0.8, edgeAlpha = 0.7 },
	SLIDE_S = 0.15, SLIDE_MAX_EXTRA = 1.5, -- root never past the start gap + this
	SLIDE_LOCKED_DIR = 0.1, -- root locked by the fight: extra camera dir per weight above 1 instead of the slide (under SHAKE.MAX_DIR)
	ROWS = {
		[1] = { trauma = 0.55, hitStop = 0, dir = 0.35, punch = { pos = -0.20, up = -0.08, pitch = 0.7, roll = 0, dur = 0.14 }, edge = { color = "hit", alpha = 0.50, dur = 0.30 }, desat = -0.55, slide = 0, dip = 0, dust = 0, cubes = 0, haptic = { strength = 0.8, dur = 0.14, kind = "GameplayExplosion" }, layers = 1, db = -6, duck = nil },
		[2] = { trauma = 0.68, hitStop = 0.04, dir = 0.42, punch = { pos = -0.26, up = -0.10, pitch = 1.0, roll = 0.3, dur = 0.16 }, edge = { color = "hit", alpha = 0.56, dur = 0.32 }, desat = -0.55, slide = 0.5, dip = 0, dust = 4, cubes = 0, haptic = { strength = 0.9, dur = 0.16, kind = "GameplayExplosion" }, layers = 2, db = -4, duck = nil },
		[3] = { trauma = 0.82, hitStop = 0.07, dir = 0.50, punch = { pos = -0.34, up = -0.14, pitch = 1.5, roll = 0.6, dur = 0.20 }, edge = { color = "hit", alpha = 0.62, dur = 0.36 }, desat = -0.55, slide = 1.0, dip = 0.3, dust = 8, cubes = 4, haptic = { strength = 1.0, dur = 0.20, kind = "GameplayExplosion" }, layers = 3, db = -2, duck = { db = -3, s = 0.35 } },
		[4] = { trauma = 0.95, hitStop = 0.10, dir = 0.58, punch = { pos = -0.45, up = -0.20, pitch = 2.2, roll = 1.0, dur = 0.24 }, edge = { color = "hit", alpha = 0.68, dur = 0.40 }, desat = -0.70, slide = 1.5, dip = 0.5, dust = 12, cubes = 10, haptic = { strength = 1.0, dur = 0.25, kind = "GameplayExplosion" }, layers = 4, db = 0, duck = { db = -5, s = 0.5 } },
	} :: { [number]: any },
}

-- M6-FE-1: the `hit` / `playerHit` rows take the weight table's values (this is the weight-1 row; Controllers/Feel swaps in the row of
-- the fight boss's weight at play time, so the base rows and the table never disagree).
do
	local r1 = Feel.HIT_WEIGHT.ROWS[1]
	for _, name in ipairs({ "hit", "playerHit" }) do
		local row = Feel.EVENTS[name]
		row.trauma, row.dir, row.punch, row.edge, row.desat, row.haptic = r1.trauma, r1.dir, r1.punch, r1.edge, r1.desat, r1.haptic
	end
end

-- 3. The bag answers every huss; chained bursts amplify it (N10). Numbers are beat 3 at chain 1; beats 1 and 2 x BEAT_MULT.
Feel.BAG_HIT = {
	BEAT_MULT = { 0.5, 0.75, 1.0 },
	FLASH_S = 0.08, FLASH_IN_S = 0.02,
	GRADE = { -- beat 3, chain 1 (grade keys: the Hold release's tap | near | perfect = hussTap | hussNear | hussThree)
		tap = { flash = 0.35, shake = 0.06, swing = 4, dust = 0, cubes = 0, trauma = 0 },
		near = { flash = 0.50, shake = 0.10, swing = 7, dust = 1, cubes = 0, trauma = 0 },
		perfect = { flash = 0.70, shake = 0.16, swing = 11, dust = 2, cubes = 4, trauma = 0.12 },
	} :: { [string]: any },
	SHAKE_HZ = 22, SHAKE_S = 0.12,
	SWING = { PERIOD_S = 1.1, HALF_S = 0.6, MAX_DEG = 18 },
	CAPS = { flash = 0.85, shake = 0.28, dustPerBeat = 8, trauma = 0.20 },
	OTHERS_STUDS = 60, OTHERS_SOUND_STUDS = 40,
}
Feel.BAG_CHAIN = {
	WINDOW_S = 2.0, DECAY_STEP_S = 0.5,
	STEP = 0.15, CAP = 6, -- amp 1.75 at the cap
	AUTO_CAP_AMP = 1.30,
	SOUND_LAYERS = { { 1, 2, 1 }, { 3, 4, 2 }, { 5, math.huge, 3 } }, -- chain from, to, layers
	SOUND_PITCH_STEP = 0.02, SOUND_PITCH_MAX = 0.10,
}

-- The info fields the M6 events carry (FE-1 fills them where it calls Feel.play; every Feel.onEvent listener, Audio included,
-- receives the same table). Field lists only (checks/ContractM6 reads them; FeelM6 asserts each event carries them):
--   playerHit (rows `hit` and `lastHeart`, own fight) and bossImpact (a NEW row FE-1 adds: another player's fight boss lands a
--   blow within HIT_WEIGHT.WATCH_STUDS): Shared/Weights.hit(creatureId, variant) = { weight, tier, rarity, sizeRatio, titan }
--   bagHit / bagHitBig: + chain (int >= 0, after this burst), amp (Weights.bagAmp), grade ('tap'|'near'|'perfect'), beat (1..3),
--   auto (Auto Punch burst), own (the player's own bag; false = another player's, 3D only)
Feel.INFO_M6 = {
	playerHit = { "weight", "tier", "rarity", "sizeRatio", "titan" },
	bossImpact = { "weight", "tier", "rarity", "sizeRatio", "titan" },
	bagHit = { "chain", "amp", "grade", "beat", "auto", "own" },
}

return Feel
