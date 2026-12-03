if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z7_t1b",
 "name": "Munch Fern",
 "tier": "Common",
 "body_type": 2,
 "body_type_name": "squat",
 "cube": 0.2,
 "cubes": 1265,
 "bbox_cubes": [
  -8,
  -8,
  0,
  8,
  7,
  22
 ],
 "tris": 3256,
 "tris_main": 3256,
 "tris_neon": 0,
 "target": 5000,
 "hard_cap": 6600,
 "meshes": [
  [
   "Body",
   888,
   1
  ],
  [
   "Head",
   800,
   1
  ],
  [
   "Sig",
   1032,
   1
  ],
  [
   "FistL",
   268,
   1
  ],
  [
   "FistR",
   268,
   1
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  3.2,
  4.4,
  3.0
 ],
 "height_studs_built": 4.4,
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
  "fern": 13,
  "fern2": 14,
  "fern3": 15,
  "trap": 16,
  "trap2": 17,
  "inside": 18,
  "spike": 19,
  "stalk": 20,
  "stalk2": 21,
  "root": 22,
  "root2": 23,
  "moss": 24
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
    2,
    9
   ],
   "pivot_studs_blender": [
    0.0,
    0.4,
    1.8
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.8,
    0.4
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.45,
    0.1
   ]
  },
  "Sig": {
   "pivot_cubes_blender": [
    0,
    2,
    13
   ],
   "pivot_studs_blender": [
    0.0,
    0.4,
    2.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    2.6,
    0.4
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.65,
    0.1
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    2,
    0,
    7
   ],
   "pivot_studs_blender": [
    0.4,
    0.0,
    1.4
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.4,
    1.4,
    0.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.1,
    0.35,
    0.0
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -2,
    0,
    7
   ],
   "pivot_studs_blender": [
    -0.4,
    0.0,
    1.4
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    0.4,
    1.4,
    0.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.1,
    0.35,
    0.0
   ]
  }
 }
}
]==]
