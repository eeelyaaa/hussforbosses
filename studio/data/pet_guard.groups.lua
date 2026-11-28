if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "pet_guard",
 "cube": 0.25,
 "cubes": 682,
 "bbox_cubes": [
  -6,
  -8,
  0,
  6,
  7,
  13
 ],
 "tris": 1736,
 "meshes": [
  [
   "Body",
   1084
  ],
  [
   "Head",
   468
  ],
  [
   "Sig",
   184
  ]
 ],
 "neon_meshes": [],
 "size_studs_roblox_xyz": [
  3.0,
  3.25,
  3.75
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
    -2,
    3
   ],
   "pivot_studs_blender": [
    0.0,
    -0.5,
    0.75
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    0.75,
    -0.5
   ]
  },
  "Sig": {
   "pivot_cubes_blender": [
    0,
    3,
    8
   ],
   "pivot_studs_blender": [
    0.0,
    0.75,
    2.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    2.0,
    0.75
   ]
  }
 }
}
]==]
