if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "z2_t1",
 "name": "Roll Beetle",
 "cube": 0.2,
 "cubes": 4726,
 "bbox_cubes": [
  -11,
  -12,
  0,
  11,
  11,
  20
 ],
 "tris": 6404,
 "tris_main": 6404,
 "tris_neon": 0,
 "target": 5000,
 "hard_cap": 6600,
 "meshes": [
  [
   "Body",
   2152,
   1
  ],
  [
   "Sig",
   2752,
   1
  ],
  [
   "Head",
   900,
   1
  ],
  [
   "FistL",
   300,
   1
  ],
  [
   "FistR",
   300,
   1
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  4.4,
  4.0,
  4.6
 ],
 "tier_height_studs": 4,
 "neon_share_of_surface_cubes": 0.0,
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
  "Sig": {
   "pivot_cubes_blender": [
    0,
    -6,
    16
   ],
   "pivot_studs_blender": [
    0.0,
    -1.2,
    3.2
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    3.2,
    -1.2
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.8,
    -0.3
   ]
  },
  "Head": {
   "pivot_cubes_blender": [
    0,
    -5,
    7
   ],
   "pivot_studs_blender": [
    0.0,
    -1.0,
    1.4
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.4,
    -1.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.0,
    0.35,
    -0.25
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    6,
    -5,
    8
   ],
   "pivot_studs_blender": [
    1.2,
    -1.0,
    1.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.2,
    1.6,
    -1.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    -0.3,
    0.4,
    -0.25
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -6,
    -5,
    8
   ],
   "pivot_studs_blender": [
    -1.2,
    -1.0,
    1.6
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.2,
    1.6,
    -1.0
   ],
   "pivot_fraction_of_tier_height_roblox": [
    0.3,
    0.4,
    -0.25
   ]
  }
 }
}
]==]
