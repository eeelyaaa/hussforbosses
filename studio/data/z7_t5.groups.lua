if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t5",
 "name": "Tower Neck",
 "tier": "Legendary",
 "body_type": 5,
 "body_type_name": "rearing swayer",
 "cube": 0.3,
 "cubes": 6698,
 "bbox_cubes": [
  -11,
  -16,
  0,
  11,
  37,
  36
 ],
 "tris": 8808,
 "tris_main": 8732,
 "tris_neon": 76,
 "target": 11000,
 "hard_cap": 14000,
 "meshes": [
  [
   "Body",
   4556,
   1
  ],
  [
   "Upper",
   812,
   1
  ],
  [
   "Head",
   564,
   1
  ],
  [
   "FistL",
   876,
   1
  ],
  [
   "FistR",
   876,
   1
  ],
  [
   "LegL",
   524,
   1
  ],
  [
   "LegR",
   524,
   1
  ]
 ],
 "neon_meshes": [
  [
   "Body_Neon",
   72
  ],
  [
   "Upper_Neon",
   4
  ]
 ],
 "size_studs_roblox_xyz": [
  6.6,
  10.8,
  15.9
 ],
 "height_studs_built": 10.8,
 "tier_height_studs": 10.9,
 "H": 10.9,
 "neon_share_of_surface_cubes": 0.0052,
 "glow_cap": 0.1,
 "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "yellow": 4,
  "cream": 5,
  "t1": 58,
  "t2": 59,
  "t3": 60,
  "bel": 11,
  "spt": 61,
  "amb": 57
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
  "Upper": {
   "pivot_cubes_blender": [
    0,
    -6,
    16
   ],
   "pivot_studs_blender": [
    0.0,
    -1.8,
    4.8
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    4.8,
    -1.8
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.44,
    -0.165
   ]
  },
  "Head": {
   "pivot_cubes_blender": [
    0,
    -11,
    30
   ],
   "pivot_studs_blender": [
    0.0,
    -3.3,
    9.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    9.0,
    -3.3
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.826,
    -0.303
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    6,
    -4,
    12
   ],
   "pivot_studs_blender": [
    1.8,
    -1.2,
    3.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.8,
    3.6,
    -1.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.165,
    0.33,
    -0.11
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -6,
    -4,
    12
   ],
   "pivot_studs_blender": [
    -1.8,
    -1.2,
    3.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.8,
    3.6,
    -1.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.165,
    0.33,
    -0.11
   ]
  },
  "LegL": {
   "pivot_cubes_blender": [
    6,
    12,
    9
   ],
   "pivot_studs_blender": [
    1.8,
    3.6,
    2.7
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.8,
    2.7,
    3.6
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.165,
    0.248,
    0.33
   ]
  },
  "LegR": {
   "pivot_cubes_blender": [
    -6,
    12,
    9
   ],
   "pivot_studs_blender": [
    -1.8,
    3.6,
    2.7
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.8,
    2.7,
    3.6
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.165,
    0.248,
    0.33
   ]
  }
 }
}
]==]
