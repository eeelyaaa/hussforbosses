if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "sp_champ",
 "name": "Champ Roo",
 "cube": 0.29,
 "cubes": 3952,
 "bbox_cubes": [
  -14,
  -12,
  0,
  14,
  22,
  31
 ],
 "tris": 6488,
 "tris_main": 6424,
 "tris_neon": 64,
 "target": 11000,
 "hard_cap": 18000,
 "meshes": [
  [
   "Body",
   2908,
   2
  ],
  [
   "Head",
   1068,
   2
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
   "Sig",
   696,
   1
  ]
 ],
 "neon_meshes": [
  [
   "Body_Neon",
   56
  ],
  [
   "Head_Neon",
   8
  ]
 ],
 "size_studs_roblox_xyz": [
  8.12,
  8.99,
  9.86
 ],
 "tier_height_studs": 9,
 "neon_share_of_surface_cubes": 0.0062,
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
    20
   ],
   "pivot_studs_blender": [
    0.0,
    -0.29,
    5.8
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    5.8,
    -0.29
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.644,
    -0.032
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    5,
    -1,
    15
   ],
   "pivot_studs_blender": [
    1.45,
    -0.29,
    4.35
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.45,
    4.35,
    -0.29
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.161,
    0.483,
    -0.032
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -5,
    -1,
    15
   ],
   "pivot_studs_blender": [
    -1.45,
    -0.29,
    4.35
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.45,
    4.35,
    -0.29
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.161,
    0.483,
    -0.032
   ]
  },
  "Sig": {
   "pivot_cubes_blender": [
    0,
    -6,
    13
   ],
   "pivot_studs_blender": [
    0.0,
    -1.74,
    3.77
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.77,
    -1.74
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.419,
    -0.193
   ]
  }
 }
}
]==]
