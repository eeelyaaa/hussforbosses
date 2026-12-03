if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "sp_scrap",
 "name": "Rascal Ringtail",
 "tier": "Special (earns like a Rare)",
 "body_type": 1,
 "body_type_name": "biped",
 "cube": 0.26,
 "cubes": 2033,
 "bbox_cubes": [
  -9,
  -9,
  0,
  11,
  11,
  23
 ],
 "tris": 4448,
 "tris_main": 4448,
 "tris_neon": 0,
 "target": 8000,
 "hard_cap": 11200,
 "meshes": [
  [
   "Body",
   1108,
   1
  ],
  [
   "Head",
   1312,
   1
  ],
  [
   "FistL",
   432,
   1
  ],
  [
   "FistR",
   432,
   1
  ],
  [
   "TailA",
   396,
   1
  ],
  [
   "TailB",
   768,
   1
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  5.2,
  5.98,
  5.2
 ],
 "height_studs_built": 5.98,
 "tier_height_studs": 6.8,
 "H": 6.8,
 "neon_share_of_surface_cubes": 0.0,
 "glow_cap": 0.06,
 "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "yellow": 4,
  "cream": 5,
  "r1": 70,
  "r2": 71,
  "r3": 72,
  "dk": 73,
  "dk2": 74,
  "msk": 75,
  "ring": 76,
  "mit": 12,
  "mit2": 77,
  "tape": 78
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
    13
   ],
   "pivot_studs_blender": [
    0.0,
    -0.26,
    3.38
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.38,
    -0.26
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.497,
    -0.038
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    4,
    -1,
    10
   ],
   "pivot_studs_blender": [
    1.04,
    -0.26,
    2.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.04,
    2.6,
    -0.26
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.153,
    0.382,
    -0.038
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -4,
    -1,
    10
   ],
   "pivot_studs_blender": [
    -1.04,
    -0.26,
    2.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.04,
    2.6,
    -0.26
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.153,
    0.382,
    -0.038
   ]
  },
  "TailA": {
   "pivot_cubes_blender": [
    1,
    4,
    7
   ],
   "pivot_studs_blender": [
    0.26,
    1.04,
    1.82
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.26,
    1.82,
    1.04
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.038,
    0.268,
    0.153
   ]
  },
  "TailB": {
   "pivot_cubes_blender": [
    5,
    8,
    8
   ],
   "pivot_studs_blender": [
    1.3,
    2.08,
    2.08
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.3,
    2.08,
    2.08
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.191,
    0.306,
    0.306
   ]
  }
 }
}
]==]
