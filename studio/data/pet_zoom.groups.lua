if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "pet_zoom",
 "cube": 0.25,
 "cubes": 611,
 "bbox_cubes": [
  -5,
  -7,
  0,
  5,
  6,
  14
 ],
 "tris": 1628,
 "meshes": [
  [
   "Body",
   668
  ],
  [
   "Head",
   664
  ],
  [
   "Sig",
   248
  ],
  [
   "SigFlame",
   48
  ]
 ],
 "neon_meshes": [
  "SigFlame"
 ],
 "size_studs_roblox_xyz": [
  2.5,
  3.5,
  3.25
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
  "Sig": {
   "pivot_cubes_blender": [
    0,
    4,
    6
   ],
   "pivot_studs_blender": [
    0.0,
    1.0,
    1.5
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.5,
    1.0
   ]
  },
  "SigFlame": {
   "pivot_cubes_blender": [
    0,
    4,
    6
   ],
   "pivot_studs_blender": [
    0.0,
    1.0,
    1.5
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.5,
    1.0
   ]
  }
 }
}
]==]
