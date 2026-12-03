if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t6",
 "name": "Rumble Rex",
 "tier": "Mythic",
 "body_type": 1,
 "body_type_name": "biped",
 "cube": 0.4,
 "cubes": 8468,
 "bbox_cubes": [
  -11,
  -20,
  0,
  11,
  38,
  38
 ],
 "tris": 10380,
 "tris_main": 10196,
 "tris_neon": 184,
 "target": 13000,
 "hard_cap": 14000,
 "meshes": [
  [
   "Body",
   4228,
   1
  ],
  [
   "Head",
   2768,
   1
  ],
  [
   "FistL",
   460,
   1
  ],
  [
   "FistR",
   460,
   1
  ],
  [
   "LegL",
   1140,
   1
  ],
  [
   "LegR",
   1140,
   1
  ]
 ],
 "neon_meshes": [
  [
   "Body_Neon",
   80
  ],
  [
   "Head_Neon",
   104
  ]
 ],
 "size_studs_roblox_xyz": [
  8.8,
  15.2,
  23.2
 ],
 "height_studs_built": 15.2,
 "tier_height_studs": 14.0,
 "H": 14.0,
 "neon_share_of_surface_cubes": 0.0111,
 "glow_cap": 0.15,
 "atlas": "m75-atlas.png (512, 32 px cells, registry tools/blender/m75_atlas_cells.json)",
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "yellow": 4,
  "cream": 5,
  "x1": 62,
  "x2": 63,
  "x3": 64,
  "bel": 65,
  "st": 66,
  "glv": 67,
  "glv2": 68,
  "cuff": 69,
  "amb": 57,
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
  "Head": {
   "pivot_cubes_blender": [
    0,
    -3,
    23
   ],
   "pivot_studs_blender": [
    0.0,
    -1.2,
    9.2
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    9.2,
    -1.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.657,
    -0.086
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    6,
    -5,
    19
   ],
   "pivot_studs_blender": [
    2.4,
    -2.0,
    7.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -2.4,
    7.6,
    -2.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.171,
    0.543,
    -0.143
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -6,
    -5,
    19
   ],
   "pivot_studs_blender": [
    -2.4,
    -2.0,
    7.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    2.4,
    7.6,
    -2.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.171,
    0.543,
    -0.143
   ]
  },
  "LegL": {
   "pivot_cubes_blender": [
    5,
    1,
    13
   ],
   "pivot_studs_blender": [
    2.0,
    0.4,
    5.2
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -2.0,
    5.2,
    0.4
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.143,
    0.371,
    0.029
   ]
  },
  "LegR": {
   "pivot_cubes_blender": [
    -5,
    1,
    13
   ],
   "pivot_studs_blender": [
    -2.0,
    0.4,
    5.2
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    2.0,
    5.2,
    0.4
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.143,
    0.371,
    0.029
   ]
  }
 }
}
]==]
