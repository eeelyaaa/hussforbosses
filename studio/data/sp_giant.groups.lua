if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "sp_giant",
 "name": "Grumble Hill (look A, provisional)",
 "cube": 0.7,
 "cubes": 14183,
 "bbox_cubes": [
  -26,
  -11,
  0,
  26,
  10,
  41
 ],
 "tris": 11752,
 "tris_main": 11724,
 "tris_neon": 28,
 "ceiling": 12000,
 "under_ceiling": true,
 "meshes": [
  [
   "Body",
   8192
  ],
  [
   "FistL",
   1472
  ],
  [
   "FistR",
   1472
  ],
  [
   "Sig",
   588
  ]
 ],
 "neon_meshes": [
  [
   "Body_Neon",
   28
  ]
 ],
 "size_studs_roblox_xyz": [
  36.4,
  28.7,
  14.7
 ],
 "height_studs_to_top_grass": 21.7,
 "height_studs_with_tree": 28.7,
 "palette_cells": {
  "white": 0,
  "ink": 1,
  "mouth": 2,
  "pink": 3,
  "grass": 4,
  "grass2": 5,
  "lime": 6,
  "dirt": 7,
  "dirt2": 8,
  "dirt3": 9,
  "slate": 10,
  "slate2": 11,
  "slate3": 12,
  "leaf": 13,
  "leaf2": 14,
  "trunk": 15,
  "flower": 16,
  "eye": 17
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
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    13,
    -1,
    20
   ],
   "pivot_studs_blender": [
    9.1,
    -0.7,
    14.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -9.1,
    14.0,
    -0.7
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -13,
    -1,
    20
   ],
   "pivot_studs_blender": [
    -9.1,
    -0.7,
    14.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    9.1,
    14.0,
    -0.7
   ]
  },
  "Sig": {
   "pivot_cubes_blender": [
    0,
    0,
    30
   ],
   "pivot_studs_blender": [
    0.0,
    0.0,
    21.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    21.0,
    0.0
   ]
  }
 }
}
]==]
