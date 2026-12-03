if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t3b",
 "name": "Sail Back",
 "tier": "Rare",
 "body_type": 1,
 "body_type_name": "biped",
 "cube": 0.26,
 "cubes": 2178,
 "bbox_cubes": [
  -10,
  -12,
  0,
  10,
  19,
  29
 ],
 "tris": 4536,
 "tris_main": 4452,
 "tris_neon": 84,
 "target": 8000,
 "hard_cap": 11200,
 "meshes": [
  [
   "Body",
   1616,
   1
  ],
  [
   "LegL",
   476,
   1
  ],
  [
   "LegR",
   476,
   1
  ],
  [
   "Head",
   680,
   1
  ],
  [
   "Sig",
   444,
   1
  ],
  [
   "FistL",
   380,
   1
  ],
  [
   "FistR",
   380,
   1
  ]
 ],
 "neon_meshes": [
  [
   "Sig_Neon",
   84
  ]
 ],
 "size_studs_roblox_xyz": [
  5.2,
  7.54,
  8.06
 ],
 "height_studs_built": 7.54,
 "tier_height_studs": 6.8,
 "H": 6.8,
 "neon_share_of_surface_cubes": 0.012,
 "glow_cap": 0.06,
 "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "yellow": 4,
  "cream": 5,
  "b1": 44,
  "b2": 45,
  "b3": 46,
  "bel": 11,
  "s1": 37,
  "s2": 47,
  "sp": 30,
  "sg": 48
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
    0.78,
    0.26,
    2.08
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.78,
    2.08,
    0.26
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.115,
    0.306,
    0.038
   ]
  },
  "LegR": {
   "pivot_cubes_blender": [
    -3,
    1,
    8
   ],
   "pivot_studs_blender": [
    -0.78,
    0.26,
    2.08
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    0.78,
    2.08,
    0.26
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.115,
    0.306,
    0.038
   ]
  },
  "Head": {
   "pivot_cubes_blender": [
    0,
    -3,
    16
   ],
   "pivot_studs_blender": [
    0.0,
    -0.78,
    4.16
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    4.16,
    -0.78
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.612,
    -0.115
   ]
  },
  "Sig": {
   "pivot_cubes_blender": [
    0,
    2,
    17
   ],
   "pivot_studs_blender": [
    0.0,
    0.52,
    4.42
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    4.42,
    0.52
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.65,
    0.076
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    5,
    -2,
    14
   ],
   "pivot_studs_blender": [
    1.3,
    -0.52,
    3.64
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.3,
    3.64,
    -0.52
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.191,
    0.535,
    -0.076
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -5,
    -2,
    14
   ],
   "pivot_studs_blender": [
    -1.3,
    -0.52,
    3.64
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.3,
    3.64,
    -0.52
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.191,
    0.535,
    -0.076
   ]
  }
 }
}
]==]
