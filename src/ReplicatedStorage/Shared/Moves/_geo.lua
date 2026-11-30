--!nonstrict
-- Moves/_geo: the pivot layout of each boss in fractions of its tier height H, from assets-src/models/<id>.groups.json
-- ("pivot_studs_roblox_offset_from_model_pivot" divided by the tier height in Skins Models heightStuds). Structure, not
-- skin. Needed only where one group rides another on flat joints (Moves/_lib.lua `expand`): TailB on TailA, and Head
-- and the fists on Upper. `lie` is how far up the Body must sit (fraction of H) when it flops 85 degrees onto its
-- back so no part of the mesh goes under the pad (the extreme corner of the group bounding boxes, plus 0.01).
-- `back` is how far behind the feet any group reaches (fraction of H): the hit that tilts the body 12 degrees back lifts it
-- by back x sin 12 so the rear of the mesh does not go under the pad.
-- `guard` is the tail's guard pose, degrees about x (or z when tailAxis = 3) for TailA and TailB (the overlays are authored from it).
-- A creature with no entry uses its body type's reference (the first boss of the type); the other creatures of a
-- type add an entry when they are modelled (M3).
local Geo = {}

Geo.creatures = {
	z2_t2 = { -- Snap Scorpion, H 5.3 (tier 2)
		Head = { 0, 0.3585, -0.0358 }, FistL = { -0.1792, 0.3226, -0.0358 }, FistR = { 0.1792, 0.3226, -0.0358 },
		TailA = { 0, 0.3943, 0.2868 }, TailB = { 0, 0.717, 0.4481 }, lie = 0.518, back = 0.538,
		guard = { A = { 8, 0, 0 }, B = { 6, 0, 0 } },
	},
	z3_t3 = { -- Bit Shark, H 6.8 (tier 3)
		Upper = { 0, 0.2912, 0 }, Head = { 0, 0.5824, -0.0647 }, FistL = { -0.1941, 0.55, -0.0647 },
		FistR = { 0.1941, 0.55, -0.0647 }, lie = 0.61, back = 0.582,
	},
	z4_t4 = { -- Frost Byte, H 8.3 (tier 4)
		Head = { 0, 0.6578, -0.0313 }, FistL = { -0.3133, 0.5952, 0 }, FistR = { 0.3133, 0.5952, 0 }, lie = 0.175, back = 0.188,
	},
	z5_t5 = { -- Ember Drake, H 10.9 (tier 5); the tail runs round the right side (+x) and lies low: it lifts about z
		Head = { 0, 0.6679, -0.0514 }, FistL = { -0.2055, 0.5908, -0.0257 }, FistR = { 0.2055, 0.5908, -0.0257 },
		TailA = { 0, 0.2826, 0.1284 }, TailB = { 0.3339, 0.1079, 0.2569 }, lie = 0.364, back = 0.36,
		tailAxis = 3, flop = { 0, 0 }, guard = { A = { 0, 0, 8 }, B = { 0, 0, 6 } },
		slam = { 0, 0 }, -- pad2: the low tail slams from +25 back to rest, never below it (it lies on the pad)
	},
	z6_t6 = { -- Star Golem, H 14 (tier 6); Sig is the halo, centre (0, 1.1143, 0)
		Head = { 0, 0.7143, 0 }, FistL = { -0.3429, 0.6, 0 }, FistR = { 0.3429, 0.6, 0 }, Sig = { 0, 1.1143, 0 }, lie = 0.181, back = 0.257,
	},
	-- M5-F-4: the punching-bag boss, a swayer (z1_t0, H 4.05; studio/data/z1_t0.groups.lua pivots / 4.05). Upper is the lower bag that rears
	-- from the base; Head and the fists ride Upper; Sig (the chain stub and hook) rides the HEAD (swayer.lua `followAll`). lie / back are
	-- estimated from the mesh box (3.78 x 4.05 x 2.70: half the depth behind the feet); M5-B-2 measures them when it writes the defeat.
	z1_t0 = {
		Upper = { 0, 0.1333, 0 }, Head = { 0, 0.5333, 0.0667 }, FistL = { -0.2667, 0.3333, -0.1333 },
		FistR = { 0.2667, 0.3333, -0.1333 }, Sig = { 0, 0.8667, 0 }, lie = 0.28, back = 0.34,
		-- M5-B-2 MEASURED on the imported meshes. lie: the defeat's 85 degree flop puts the rear (1.08 studs = 0.267 H behind the feet) 0.266 H under the
		-- pad, so lie = 0.266 + 0.01 = 0.28 (the flop is keyed in steps in sig/z1_t0.lua: the rear's depth is sin of the angle, not linear). back feeds
		-- the 12 degree hit's lift (back x sin 12 = 0.07 H): the mesh reaches only 0.267 H behind the feet, but the hit widens the base 1.1 and the stagger
		-- holds 14 degrees, so 0.34 (play mode: hitBig +0.00 studs at the peak, staggered -0.06 studs = 0.015 H, checks/BagBoss.lua).
	},
	-- M6-MO-1 batch A (assets-src/models/m6/a/<id>.groups.json, "pivot_fraction_of_tier_height_roblox"). lie / back: the rear reach behind the feet from the
	-- groups.json bbox (back = y max cubes x cube / H), lie = back + 0.01; the chargers lie on their SIDE (the half width + 0.02, the bbox x). `trail` is the
	-- trailing part's recipe (legged.lua): which group it rides, its axis (1 x, 2 y, 3 z), amplitude in degrees, lag in cycles, squash on contact.
-- `feet` (M6-MO-FIX-1, G1 FAIL 3): the box of every group that stands on the pad, from that group's pivot, fractions of H (Lib.plantFeet: the walk keeps the
-- lowest CORNER of each foot on the pad, not its centre). Measured on the imported templates (Boss_<id> in Zones) with the joint frames, 2026-11-30.
	z1_t2 = { -- Bop Bunny, H 5.3 (tier 2); Sig = the bent ear, rides Head
		feet = { -- M6-MO-FIX-1: each foot group's box from its pivot (x0, x1, y0, y1, z0, z1; measured on the imported template)
			LegL = { -0.083, 0.083, -0.208, 0, -0.208, 0.125 }, LegR = { -0.083, 0.083, -0.208, 0, -0.208, 0.125 },
		},
		LegL = { -0.125, 0.208, 0 }, LegR = { 0.125, 0.208, 0 }, Head = { 0, 0.457, 0 }, Sig = { -0.125, 0.872, 0.042 },
		FistL = { -0.208, 0.457, 0 }, FistR = { 0.208, 0.457, 0 }, lie = 0.176, back = 0.166,
		trail = { rides = "Head", axis = 3, amp = 20, lag = 0.12 },
	},
	z1_t3 = { -- Bumble Brute, H 6.8 (tier 3), the flyer's reference
		Head = { 0, 0.612, -0.115 }, WingL = { -0.076, 0.688, 0.229 }, WingR = { 0.076, 0.688, 0.229 },
		FistL = { -0.268, 0.535, -0.076 }, FistR = { 0.268, 0.535, -0.076 }, lie = 0.584, back = 0.574,
	},
	z1_t4 = { -- Headbutt Ram, H 8.3 (tier 4), the charger's reference; FistL/FistR are the FRONT legs, LegL/LegR the hind
		feet = { -- M6-MO-FIX-1: each foot group's box from its pivot (x0, x1, y0, y1, z0, z1; measured on the imported template)
			LegL = { -0.094, 0.063, -0.407, 0, -0.063, 0.094 }, LegR = { -0.063, 0.094, -0.407, 0, -0.063, 0.094 },
			FistL = { -0.094, 0.094, -0.564, -0.063, -0.125, 0.063 }, FistR = { -0.094, 0.094, -0.564, -0.063, -0.125, 0.063 },
		},
		FistL = { -0.188, 0.564, -0.125 }, FistR = { 0.188, 0.564, -0.125 }, LegL = { -0.157, 0.407, 0.313 }, LegR = { 0.157, 0.407, 0.313 },
		Head = { 0, 0.689, -0.157 }, hind = 0.313, lie = 0.46, back = 0.501,
	},
	z1_t5 = { -- Timber Bear, H 10.9 (tier 5); Sig = the leaf mantle, rides Body
		feet = { -- M6-MO-FIX-1: each foot group's box from its pivot (x0, x1, y0, y1, z0, z1; measured on the imported template)
			LegL = { -0.083, 0.110, -0.275, 0, -0.165, 0.110 }, LegR = { -0.110, 0.083, -0.275, 0, -0.165, 0.110 },
		},
		LegL = { -0.138, 0.275, 0 }, LegR = { 0.138, 0.275, 0 }, Head = { 0, 0.743, -0.055 }, Sig = { 0, 0.716, 0.055 },
		FistL = { -0.275, 0.688, 0 }, FistR = { 0.275, 0.688, 0 }, lie = 0.203, back = 0.193,
		trail = { rides = "Body", axis = 3, amp = 3, lag = 0.12, squash = 0.95 },
	},
	z1_t6 = { -- Bloom Stag, H 14 (tier 6); Sig = the antlers, ride Head, heavy
		feet = { -- M6-MO-FIX-1: each foot group's box from its pivot (x0, x1, y0, y1, z0, z1; measured on the imported template)
			LegL = { -0.057, 0.086, -0.343, 0, -0.086, 0.086 }, LegR = { -0.086, 0.057, -0.343, 0, -0.086, 0.086 },
		},
		LegL = { -0.114, 0.343, 0 }, LegR = { 0.114, 0.343, 0 }, Head = { 0, 0.743, -0.029 }, Sig = { 0, 1.0, 0 },
		FistL = { -0.229, 0.686, 0 }, FistR = { 0.229, 0.686, 0 }, lie = 0.153, back = 0.143,
		trail = { rides = "Head", axis = 3, amp = 4, lag = 0.15 },
	},
	z2_t4 = { -- Thump Camel, H 8.3 (tier 4); Sig = the humps and blanket, ride Body
		feet = { -- M6-MO-FIX-1: each foot group's box from its pivot (x0, x1, y0, y1, z0, z1; measured on the imported template)
			LegL = { -0.063, 0.094, -0.345, 0, -0.157, 0.094 }, LegR = { -0.094, 0.063, -0.345, 0, -0.157, 0.094 },
		},
		LegL = { -0.125, 0.345, 0.031 }, LegR = { 0.125, 0.345, 0.031 }, Sig = { 0, 0.47, 0.188 }, Head = { 0, 0.752, -0.094 },
		FistL = { -0.219, 0.72, 0 }, FistR = { 0.219, 0.72, 0 }, lie = 0.386, back = 0.376,
		trail = { rides = "Body", axis = 2, amp = 8, lag = 0.12 },
	},
	z2_t5 = { -- Dune Cobra, H 10.9 (tier 5): a swayer; Sig = the hood, rides Upper
		Upper = { 0, 0.248, -0.055 }, Head = { 0, 0.716, -0.083 }, Sig = { 0, 0.661, 0.028 }, FistL = { -0.248, 0.55, 0 }, FistR = { 0.248, 0.55, 0 },
		sigRides = "Upper", lie = 0.368, back = 0.358,
	},
	z2_t6 = { -- Sun Sphinx, H 14 (tier 6): a charger; Sig = the detached sun disc
		feet = { -- M6-MO-FIX-1: each foot group's box from its pivot (x0, x1, y0, y1, z0, z1; measured on the imported template)
			LegL = { -0.057, 0.114, -0.400, 0, -0.114, 0.086 }, LegR = { -0.114, 0.057, -0.400, 0, -0.114, 0.086 },
			FistL = { -0.114, 0.114, -0.571, 0, -0.171, 0.086 }, FistR = { -0.114, 0.114, -0.571, 0, -0.171, 0.086 },
		},
		FistL = { -0.171, 0.571, -0.114 }, FistR = { 0.171, 0.571, -0.114 }, LegL = { -0.171, 0.4, 0.429 }, LegR = { 0.171, 0.4, 0.429 },
		Head = { 0, 0.686, -0.114 }, Sig = { 0, 1.0, 0 }, hind = 0.429, lie = 0.34, back = 0.714,
	},
}

-- M6-CR-S2 batch B (assets-src/models/m6/b/<id>.groups.json "pivot_fraction_of_tier_height_roblox"). `boxes` = each group's mesh box from its pivot (x0, x1, y0, y1, z0,
-- z1, fractions of H, Roblox axes), measured from the FBX in headless Blender 2026-11-30: with it Moves makes every key of every move pad-safe (Lib.padSafe, the
-- corner rule), so `lie` / `back` below only shape the moves, they no longer have to be exact. `trail` as batch A's. `flapStep`: seconds per wing pose in the guard.
do
	local C = Geo.creatures
	C.z3_t1 = { -- Pinch Crab, H 4 (squat); Sig = the eye stalks (ride Head); FistR (+x) is the BIG claw
		Head = { 0, 0.35, -0.3 }, Sig = { 0, 0.55, -0.2 }, FistL = { -0.4, 0.35, -0.15 }, FistR = { 0.4, 0.35, -0.15 }, lie = 0.36, back = 0.35,
		boxes = {
			Body = { -0.6, 0.6, 0, 0.55, -0.3, 0.35 }, Head = { -0.3, 0.3, -0.15, 0.15, -0.1, 0 }, Sig = { -0.25, 0.25, -0.05, 0.45, -0.15, 0.1 },
			FistR = { -0.05, 0.3, -0.15, 0.2, -0.55, -0.1 }, FistL = { -0.25, 0.05, -0.1, 0.2, -0.45, -0.1 },
		},
	}
	C.z3_t2 = { -- Plunder Parrot, H 5.3 (flyer); Sig = the tail, rides Body
		Head = { 0, 0.623, -0.083 }, WingL = { -0.125, 0.623, 0.249 }, WingR = { 0.125, 0.623, 0.249 }, FistL = { -0.249, 0.54, -0.042 },
		FistR = { 0.249, 0.54, -0.042 }, Sig = { 0, 0.249, 0.249 }, lie = 0.633, back = 0.623,
		trail = { rides = "Body", axis = 2, amp = 10, lag = 0.12 },
		boxes = {
			Body = { -0.249, 0.249, 0, 0.623, -0.166, 0.249 }, Head = { -0.249, 0.249, -0.083, 0.374, -0.415, 0.208 },
			WingL = { -0.291, 0, -0.374, 0.125, 0, 0.083 }, WingR = { 0, 0.291, -0.374, 0.125, 0, 0.083 },
			FistL = { -0.249, 0, -0.249, 0, -0.332, 0 }, FistR = { 0, 0.249, -0.249, 0, -0.332, 0 }, Sig = { -0.125, 0.125, -0.208, 0.083, 0, 0.374 },
		},
	}
	C.z3_t4 = { -- Tangle Squid, H 8.3 (tentacled floater, the type's reference); Legs = the tentacle skirt, Sig = the mantle top (rides Head)
		Legs = { 0, 0.282, 0 }, Head = { 0, 0.533, 0 }, Sig = { 0, 0.814, 0 }, FistL = { -0.157, 0.407, -0.094 }, FistR = { 0.157, 0.407, -0.094 },
		lie = 0.26, back = 0.25,
		boxes = {
			Legs = { -0.407, 0.407, -0.282, 0.031, -0.188, 0.251 }, Body = { -0.188, 0.188, 0.282, 0.501, -0.157, 0.157 },
			Head = { -0.188, 0.188, -0.031, 0.282, -0.251, 0.188 }, Sig = { -0.313, 0.313, -0.157, 0.188, -0.125, 0.094 },
			FistL = { -0.313, -0.031, -0.094, 0.125, -0.282, 0.031 }, FistR = { 0.031, 0.313, -0.094, 0.125, -0.282, 0.031 },
		},
	}
	C.z3_t5 = { -- Cannon Turtle, H 10.9 (squat); Sig = the cannon on its carriage mount (rides Body, it yaws)
		Head = { 0, 0.358, -0.275 }, Sig = { 0, 0.771, 0.11 }, FistL = { -0.303, 0.33, -0.165 }, FistR = { 0.303, 0.33, -0.165 }, lie = 0.48, back = 0.47,
		boxes = {
			Body = { -0.33, 0.33, 0, 0.743, -0.275, 0.468 }, Head = { -0.165, 0.165, -0.11, 0.165, -0.303, 0 }, Sig = { -0.11, 0.11, -0.028, 0.193, -0.11, 0.248 },
			FistL = { -0.22, 0.028, -0.193, 0, -0.33, 0 }, FistR = { -0.028, 0.22, -0.193, 0, -0.33, 0 },
		},
	}
	C.z3_t6 = { -- Tidal Kraken, H 14 (tentacled floater + the lower arms FistL2 / FistR2)
		Legs = { 0, 0.229, 0.057 }, Head = { 0, 0.4, -0.257 }, FistL = { -0.314, 0.6, -0.086 }, FistR = { 0.314, 0.6, -0.086 },
		FistL2 = { -0.286, 0.343, -0.086 }, FistR2 = { 0.286, 0.343, -0.086 }, lie = 0.47, back = 0.457,
		legsLag = 0.15, -- the skirt is heavy: its curl lags the bob 0.15 of a cycle
		guardBob = 0.01, weave = 3, -- a Mythic's weight in the guard (half the bob and the fist weave)
		boxes = {
			Legs = { -0.657, 0.657, -0.229, 0.057, -0.286, 0.4 }, Body = { -0.314, 0.314, 0.286, 1.086, -0.257, 0.371 },
			Head = { -0.229, 0.229, -0.114, 0.286, -0.143, 0 }, FistL = { -0.257, 0.029, -0.086, 0.143, -0.314, -0.029 },
			FistR = { -0.029, 0.257, -0.086, 0.143, -0.314, -0.029 }, FistL2 = { -0.286, 0, -0.171, 0.057, -0.314, -0.029 },
			FistR2 = { 0, 0.286, -0.171, 0.057, -0.314, -0.029 },
		},
	}
	C.z4_t1 = { -- Waddle Penguin, H 4 (squat); Sig = the cowlick (rides Head)
		Head = { 0, 0.6, 0.1 }, Sig = { 0, 0.9, -0.05 }, FistL = { -0.4, 0.65, -0.05 }, FistR = { 0.4, 0.65, -0.05 }, lie = 0.46, back = 0.45,
		boxes = {
			Body = { -0.4, 0.4, 0, 0.9, -0.35, 0.45 }, Head = { -0.4, 0.4, -0.15, 0.3, -0.65, 0 }, Sig = { -0.05, 0.05, 0, 0.1, -0.15, 0.1 },
			FistL = { -0.25, 0, -0.45, 0.05, -0.4, 0.05 }, FistR = { 0, 0.25, -0.45, 0.05, -0.4, 0.05 },
		},
	}
	C.z4_t2 = { -- Tusk Walrus, H 5.3 (squat); Sig = the moustache and tusks (ride Head)
		Head = { 0, 0.581, -0.083 }, Sig = { 0, 0.664, -0.374 }, FistL = { -0.332, 0.415, -0.083 }, FistR = { 0.332, 0.415, -0.083 }, lie = 0.63, back = 0.623,
		boxes = {
			Body = { -0.332, 0.332, 0, 0.664, -0.249, 0.623 }, Head = { -0.291, 0.291, -0.083, 0.415, -0.332, 0.208 }, Sig = { -0.332, 0.332, -0.54, 0.125, -0.125, 0 },
			FistL = { -0.291, 0.042, -0.291, 0, -0.374, 0 }, FistR = { -0.042, 0.291, -0.291, 0, -0.374, 0 },
		},
	}
	C.z4_t3 = { -- Flurry Fox, H 6.8 (tailed, the scorpion's rig: its pivots are the scorpion's x 26/28 within 0.02 H, its guard is the scorpion's)
		Head = { 0, 0.344, -0.038 }, FistL = { -0.191, 0.306, -0.038 }, FistR = { 0.191, 0.306, -0.038 }, TailA = { 0, 0.382, 0.268 }, TailB = { 0, 0.726, 0.459 },
		lie = 0.7, back = 0.69, guard = { A = { 8, 0, 0 }, B = { 6, 0, 0 } },
		boxes = {
			Body = { -0.268, 0.268, 0, 0.421, -0.191, 0.344 }, Head = { -0.268, 0.268, -0.115, 0.497, -0.612, -0.076 },
			FistL = { -0.268, 0, -0.076, 0.115, -0.421, -0.076 }, FistR = { 0, 0.268, -0.076, 0.115, -0.421, -0.076 },
			TailA = { -0.115, 0.153, -0.191, 0.191, 0, 0.344 }, TailB = { -0.038, 0.421, -0.268, 0.268, -0.153, 0.229 },
		},
	}
	C.z4_t5 = { -- Glacier Mammoth, H 10.9 (biped with legs: legged); Sig = the tusks (ride Head, heavy)
		feet = { LegL = { -0.11, 0.11, -0.303, 0, -0.138, 0.11 }, LegR = { -0.11, 0.11, -0.303, 0, -0.138, 0.11 } },
		LegL = { -0.138, 0.303, 0 }, LegR = { 0.138, 0.303, 0 }, Head = { 0, 0.743, -0.055 }, Sig = { 0, 0.661, -0.275 },
		FistL = { -0.303, 0.716, 0 }, FistR = { 0.303, 0.716, 0 }, lie = 0.203, back = 0.193,
		trail = { rides = "Head", axis = 3, amp = 4, lag = 0.15 },
		boxes = {
			Body = { -0.275, 0.275, 0.248, 0.771, -0.193, 0.193 }, LegL = { -0.11, 0.11, -0.303, 0, -0.138, 0.11 }, LegR = { -0.11, 0.11, -0.303, 0, -0.138, 0.11 },
			Head = { -0.248, 0.248, -0.193, 0.248, -0.385, 0.138 }, Sig = { -0.165, 0.165, -0.083, 0.028, -0.11, 0.028 },
			FistL = { -0.193, 0.028, -0.358, 0.028, -0.22, 0 }, FistR = { -0.028, 0.193, -0.358, 0.028, -0.22, 0 },
		},
	}
	C.z4_t6 = { -- Aurora Owl, H 14 (flyer); the wings beat slower (a pose every 0.1 s: two poses every 0.2 s)
		Head = { 0, 0.657, -0.029 }, WingL = { -0.286, 0.686, 0.114 }, WingR = { 0.286, 0.686, 0.114 }, FistL = { -0.286, 0.571, -0.057 },
		FistR = { 0.286, 0.571, -0.057 }, lie = 0.381, back = 0.371, flapStep = 0.1,
		guardBob = 0.01, -- a Mythic's weight: half the flyer's guard bob (0.14 studs at H 14; FightBackFx's held wind-up read the 0.28 stud bob)
		boxes = {
			Body = { -0.314, 0.314, 0, 0.657, -0.257, 0.371 }, Head = { -0.286, 0.286, -0.029, 0.343, -0.343, 0.229 },
			WingL = { -0.143, 0.057, -0.4, -0.029, -0.171, 0.114 }, WingR = { -0.057, 0.143, -0.4, -0.029, -0.171, 0.114 },
			FistL = { -0.229, 0.029, -0.286, 0, -0.314, 0.029 }, FistR = { -0.029, 0.229, -0.286, 0, -0.314, 0.029 },
		},
	}
end

Geo.types = { [1] = "z4_t4", [3] = "z2_t2", [4] = "z1_t4", [5] = "z3_t3", [6] = "z1_t3", [7] = "z3_t4" }

function Geo.of(creatureId: string?, bodyType: number?)
	local g = creatureId and Geo.creatures[creatureId]
	if g then
		return g
	end
	local ref = bodyType and Geo.types[bodyType]
	return ref and Geo.creatures[ref] or nil
end

return Geo
