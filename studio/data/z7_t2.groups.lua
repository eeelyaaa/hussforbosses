if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t2",
 "name": "Bonk Dome",
 "tier": "Uncommon",
 "body_type": 4,
 "body_type_name": "charger",
 "cube": 0.22,
 "cubes": 3064,
 "bbox_cubes": [
  -10,
  -15,
  0,
  10,
  18,
  27
 ],
 "tris": 4876,
 "tris_main": 4876,
 "tris_neon": 0,
 "target": 6500,
 "hard_cap": 9600,
 "meshes": [
  [
   "Body",
   1716,
   1
  ],
  [
   "LegL",
   468,
   1
  ],
  [
   "LegR",
   468,
   1
  ],
  [
   "Head",
   1656,
   1
  ],
  [
   "FistL",
   284,
   1
  ],
  [
   "FistR",
   284,
   1
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  4.4,
  5.94,
  7.26
 ],
 "height_studs_built": 5.94,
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
  "v1": 25,
  "v2": 26,
  "v3": 27,
  "bel": 28,
  "dome": 11,
  "dome2": 29,
  "frk": 30,
  "knob": 31,
  "beak": 30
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
  "LegL": {
   "pivot_cubes_blender": [
    3,
    1,
    8
   ],
   "pivot_studs_blender": [
    0.66,
    0.22,
    1.76
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.66,
    1.76,
    0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.125,
    0.332,
    0.042
   ]
  },
  "LegR": {
   "pivot_cubes_blender": [
    -3,
    1,
    8
   ],
   "pivot_studs_blender": [
    -0.66,
    0.22,
    1.76
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    0.66,
    1.76,
    0.22
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.125,
    0.332,
    0.042
   ]
  },
  "Head": {
   "pivot_cubes_blender": [
    0,
    -4,
    16
   ],
   "pivot_studs_blender": [
    0.0,
    -0.88,
    3.52
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.52,
    -0.88
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.664,
    -0.166
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    6,
    -3,
    13
   ],
   "pivot_studs_blender": [
    1.32,
    -0.66,
    2.86
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.32,
    2.86,
    -0.66
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.249,
    0.54,
    -0.125
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -6,
    -3,
    13
   ],
   "pivot_studs_blender": [
    -1.32,
    -0.66,
    2.86
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.32,
    2.86,
    -0.66
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.249,
    0.54,
    -0.125
   ]
  }
 }
}
]==]
