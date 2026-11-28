if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "pet_brawler",
 "cube": 0.25,
 "cubes": 616,
 "bbox_cubes": [
  -6,
  -7,
  0,
  6,
  3,
  13
 ],
 "tris": 1488,
 "meshes": [
  [
   "Body",
   480
  ],
  [
   "Head",
   624
  ],
  [
   "FistL",
   192
  ],
  [
   "FistR",
   192
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  3.0,
  3.25,
  2.5
 ],
 "model_pivot": "middle of the feet (floaters: middle of the base); front = Roblox -Z",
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
  "Head": {
   "pivot_cubes_blender": [
    0,
    -1,
    6
   ],
   "pivot_studs_blender": [
    0.0,
    -0.25,
    1.5
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.5,
    -0.25
   ]
  },
  "FistL": {
   "pivot_cubes_blender": [
    4,
    -3,
    5
   ],
   "pivot_studs_blender": [
    1.0,
    -0.75,
    1.25
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.0,
    1.25,
    -0.75
   ]
  },
  "FistR": {
   "pivot_cubes_blender": [
    -4,
    -3,
    5
   ],
   "pivot_studs_blender": [
    -1.0,
    -0.75,
    1.25
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.0,
    1.25,
    -0.75
   ]
  }
 }
}
]==]
