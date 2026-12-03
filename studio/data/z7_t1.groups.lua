if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t1",
 "name": "Nip Raptor",
 "tier": "Common",
 "body_type": 1,
 "body_type_name": "biped",
 "cube": 0.2,
 "cubes": 1680,
 "bbox_cubes": [
  -7,
  -15,
  0,
  7,
  25,
  21
 ],
 "tris": 3648,
 "tris_main": 3648,
 "tris_neon": 0,
 "target": 5000,
 "hard_cap": 6600,
 "meshes": [
  [
   "Body",
   1468,
   1
  ],
  [
   "LegL",
   420,
   1
  ],
  [
   "LegR",
   420,
   1
  ],
  [
   "Head",
   852,
   1
  ],
  [
   "FistL",
   244,
   1
  ],
  [
   "FistR",
   244,
   1
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  2.8,
  4.2,
  8.0
 ],
 "height_studs_built": 4.2,
 "tier_height_studs": 4.0,
 "H": 4.0,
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
  "m1": 6,
  "m2": 7,
  "m3": 8,
  "st": 9,
  "st2": 10,
  "bel": 11,
  "claw": 12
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
    0.6,
    0.2,
    1.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.6,
    1.6,
    0.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.15,
    0.4,
    0.05
   ]
  },
  "LegR": {
   "pivot_cubes_blender": [
    -3,
    1,
    8
   ],
   "pivot_studs_blender": [
    -0.6,
    0.2,
    1.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    0.6,
    1.6,
    0.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.15,
    0.4,
    0.05
   ]
  },
  "Head": {
   "pivot_cubes_blender": [
    0,
    -5,
    14
   ],
   "pivot_studs_blender": [
    0.0,
    -1.0,
    2.8
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    2.8,
    -1.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.7,
    -0.25
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    4,
    -6,
    11
   ],
   "pivot_studs_blender": [
    0.8,
    -1.2,
    2.2
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.8,
    2.2,
    -1.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.2,
    0.55,
    -0.3
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -4,
    -6,
    11
   ],
   "pivot_studs_blender": [
    -0.8,
    -1.2,
    2.2
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    0.8,
    2.2,
    -1.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.2,
    0.55,
    -0.3
   ]
  }
 }
}
]==]
