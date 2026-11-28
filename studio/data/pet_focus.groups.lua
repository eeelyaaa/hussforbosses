if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
--[==[
{
 "id": "pet_focus",
 "cube": 0.25,
 "cubes": 644,
 "bbox_cubes": [
  -7,
  -6,
  0,
  7,
  6,
  13
 ],
 "tris": 1676,
 "meshes": [
  [
   "Body",
   668
  ],
  [
   "Head",
   624
  ],
  [
   "Sig",
   384
  ]
 ],
 "neon_meshes": [
  "Sig"
 ],
 "size_studs_roblox_xyz": [
  3.5,
  3.25,
  3.0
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
    0,
    6
   ],
   "pivot_studs_blender": [
    0.0,
    0.0,
    1.5
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.5,
    0.0
   ]
  },
  "Sig": {
   "pivot_cubes_blender": [
    0,
    0,
    4
   ],
   "pivot_studs_blender": [
    0.0,
    0.0,
    1.0
   ],
   "pivot_studs_roblox_offset_from_model_pivot": [
    -0.0,
    1.0,
    0.0
   ]
  }
 }
}
]==]
