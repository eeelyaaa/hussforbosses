if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "pet_cash",
 "cube": 0.25,
 "cubes": 665,
 "bbox_cubes": [
  -8,
  -5,
  0,
  8,
  8,
  13
 ],
 "tris": 1604,
 "meshes": [
  [
   "Body",
   632
  ],
  [
   "Head",
   796
  ],
  [
   "WingL",
   88
  ],
  [
   "WingR",
   88
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  4.0,
  3.25,
  3.25
 ],
 "model_pivot": "middle of the feet (floaters: middle of the base); front = Roblox -Z",
 "groups": {
  "Body": {
   "pivot_cubes_blender": [
    0,
    2,
    0
   ],
   "pivot_studs_blender": [
    0.0,
    0.5,
    0.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    0.0,
    0.5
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
  "WingL": {
   "pivot_cubes_blender": [
    4,
    1,
    7
   ],
   "pivot_studs_blender": [
    1.0,
    0.25,
    1.75
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -1.0,
    1.75,
    0.25
   ]
  },
  "WingR": {
   "pivot_cubes_blender": [
    -4,
    1,
    7
   ],
   "pivot_studs_blender": [
    -1.0,
    0.25,
    1.75
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    1.0,
    1.75,
    0.25
   ]
  }
 }
}
]==]
