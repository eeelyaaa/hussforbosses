if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t4b",
 "name": "Spike Stego",
 "tier": "Epic",
 "body_type": 3,
 "body_type_name": "tailed striker",
 "cube": 0.26,
 "cubes": 4608,
 "bbox_cubes": [
  -9,
  -15,
  0,
  9,
  28,
  28
 ],
 "tris": 6780,
 "tris_main": 6548,
 "tris_neon": 232,
 "target": 9500,
 "hard_cap": 10300,
 "meshes": [
  [
   "Body",
   3628,
   1
  ],
  [
   "Head",
   564,
   1
  ],
  [
   "FistL",
   488,
   1
  ],
  [
   "FistR",
   488,
   1
  ],
  [
   "LegL",
   284,
   1
  ],
  [
   "LegR",
   284,
   1
  ],
  [
   "TailA",
   380,
   1
  ],
  [
   "TailB",
   432,
   1
  ]
 ],
 "neon_meshes": [
  [
   "Body_Neon",
   192
  ],
  [
   "TailB_Neon",
   40
  ]
 ],
 "size_studs_roblox_xyz": [
  4.68,
  7.28,
  11.18
 ],
 "height_studs_built": 7.28,
 "tier_height_studs": 8.3,
 "H": 8.3,
 "neon_share_of_surface_cubes": 0.0142,
 "glow_cap": 0.06,
 "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "yellow": 4,
  "cream": 5,
  "g1": 53,
  "g2": 54,
  "g3": 55,
  "bel": 56,
  "pl": 11,
  "pl2": 29,
  "tip": 57,
  "sp": 12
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
    -9,
    10
   ],
   "pivot_studs_blender": [
    0.0,
    -2.34,
    2.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    2.6,
    -2.34
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.313,
    -0.282
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    6,
    -4,
    9
   ],
   "pivot_studs_blender": [
    1.56,
    -1.04,
    2.34
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.56,
    2.34,
    -1.04
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.188,
    0.282,
    -0.125
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -6,
    -4,
    9
   ],
   "pivot_studs_blender": [
    -1.56,
    -1.04,
    2.34
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.56,
    2.34,
    -1.04
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.188,
    0.282,
    -0.125
   ]
  },
  "LegL": {
   "pivot_cubes_blender": [
    6,
    10,
    7
   ],
   "pivot_studs_blender": [
    1.56,
    2.6,
    1.82
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.56,
    1.82,
    2.6
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.188,
    0.219,
    0.313
   ]
  },
  "LegR": {
   "pivot_cubes_blender": [
    -6,
    10,
    7
   ],
   "pivot_studs_blender": [
    -1.56,
    2.6,
    1.82
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.56,
    1.82,
    2.6
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.188,
    0.219,
    0.313
   ]
  },
  "TailA": {
   "pivot_cubes_blender": [
    0,
    14,
    13
   ],
   "pivot_studs_blender": [
    0.0,
    3.64,
    3.38
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.38,
    3.64
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.407,
    0.439
   ]
  },
  "TailB": {
   "pivot_cubes_blender": [
    0,
    21,
    15
   ],
   "pivot_studs_blender": [
    0.0,
    5.46,
    3.9
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.9,
    5.46
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.47,
    0.658
   ]
  }
 }
}
]==]
