if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t2b",
 "name": "Swoop Ptero",
 "tier": "Uncommon",
 "body_type": 6,
 "body_type_name": "flyer",
 "cube": 0.22,
 "cubes": 1932,
 "bbox_cubes": [
  -23,
  -15,
  0,
  23,
  11,
  24
 ],
 "tris": 4768,
 "tris_main": 4768,
 "tris_neon": 0,
 "target": 6500,
 "hard_cap": 9600,
 "meshes": [
  [
   "Body",
   1184,
   1
  ],
  [
   "Head",
   1016,
   1
  ],
  [
   "WingL",
   1004,
   1
  ],
  [
   "WingR",
   1004,
   1
  ],
  [
   "FistL",
   280,
   1
  ],
  [
   "FistR",
   280,
   1
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  10.12,
  5.28,
  5.72
 ],
 "height_studs_built": 5.28,
 "tier_height_studs": 5.3,
 "H": 5.3,
 "neon_share_of_surface_cubes": 0.0,
 "glow_cap": 0.03,
 "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "yellow": 4,
  "cream": 5,
  "s1": 32,
  "s2": 33,
  "s3": 34,
  "bel": 11,
  "mem": 35,
  "mem2": 36,
  "crest": 37,
  "crest2": 38,
  "beak": 12,
  "claw": 30
 },
 "pivot_rule": "Blender (x,y,z) -> Roblox (-x,z,y); model origin = middle of the feet, front = Blender -y (Roblox -Z); group pivots are numbers here, not in the FBX",
 "groups": {
  "Body": {
   "pivot_cubes_blender": [
    0,
    0,
    0
   ],
   "pivot_studs_blender": [
    0.0,
    0.0,
    0.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    0.0,
    0.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.0,
    0.0
   ]
  },
  "Head": {
   "pivot_cubes_blender": [
    0,
    -1,
    14
   ],
   "pivot_studs_blender": [
    0.0,
    -0.22,
    3.08
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.08,
    -0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.581,
    -0.042
   ]
  },
  "WingL": {
   "pivot_cubes_blender": [
    3,
    1,
    14
   ],
   "pivot_studs_blender": [
    0.66,
    0.22,
    3.08
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.66,
    3.08,
    0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.125,
    0.581,
    0.042
   ]
  },
  "WingR": {
   "pivot_cubes_blender": [
    -3,
    1,
    14
   ],
   "pivot_studs_blender": [
    -0.66,
    0.22,
    3.08
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    0.66,
    3.08,
    0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.125,
    0.581,
    0.042
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    9,
    -1,
    19
   ],
   "pivot_studs_blender": [
    1.98,
    -0.22,
    4.18
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.98,
    4.18,
    -0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.374,
    0.789,
    -0.042
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -9,
    -1,
    19
   ],
   "pivot_studs_blender": [
    -1.98,
    -0.22,
    4.18
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.98,
    4.18,
    -0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.374,
    0.789,
    -0.042
   ]
  }
 }
}
]==]
