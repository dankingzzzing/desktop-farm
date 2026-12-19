extends SceneTree

# Run headless with --script res://tests/crop_geometry.gd -- --test --save-dir=<empty-dir>.
const Craft=preload("res://scripts/mesh_craft.gd")
const Crops=preload("res://scripts/crop_meshes.gd")
const Catalog=preload("res://scripts/crop_catalog.gd")
const LEAF_KEYS=["MAT_Wheat_flag_leaf","MAT_Tomato_compound_leaves","MAT_Tomato_calyx",
 "MAT_Corn_blade","MAT_Corn_husk","MAT_Pumpkin_heart_leaf","MAT_Strawberry_trifoliate",
 "MAT_Strawberry_calyx"]
var failures:=0

func check(ok: bool,message: String) -> void:
 if not ok:
  failures+=1
  push_error(message)

func faces_outward(data: Array) -> bool:
 var v: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var n: PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
 for i in range(0,indices.size(),3):
  var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
  var normal:=(v[c]-v[a]).cross(v[b]-v[a])
  if not normal.is_finite() or normal.length_squared()<1e-16:return false
  for id in [a,b,c]:
   if not n[id].is_normalized() or normal.dot(n[id])<=0.:return false
 return true

func check_blade() -> void:
 var craft=Craft.new()
 craft.leaf(Vector3.ZERO,Vector3(.17,.2,0),Vector3(.37,.07,0),.055,"test",Color.WHITE)
 var data: Array=craft.surfaces()[0].mesh.surface_get_arrays(0)
 check(faces_outward(data),"leaf has a collapsed or inverted face")
 var up:=0;var down:=0
 var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
 for i in range(0,indices.size(),3):
  if data[Mesh.ARRAY_NORMAL][indices[i]].y>0:up+=1
  else:down+=1
 check(up==24 and down==24,"leaf must remain double sided")

func check_corn(parts: Array,near_view: bool,giant: bool) -> void:
 var faces:=0;var kernels:=0
 var size:=1.40 if giant else 1.
 var silk_top:=0.
 for part in parts:
  var data: Array=part.mesh.surface_get_arrays(0)
  var key: String=part.key
  var count: int=data[Mesh.ARRAY_INDEX].size()/3
  faces+=count
  if key.begins_with("MAT_Produce_Corn_kernels_"):
   kernels+=count
   check(faces_outward(data),"inverted grain: "+key)
  if key=="MAT_Produce_Corn_cob":
   var left:=false;var right:=false
   for v in data[Mesh.ARRAY_VERTEX]:
    # Both ears stay clear of the trunk and point out from opposite sides.
    check(absf(v.x)>.014,"ear intersects stalk")
    if v.x<-.15*size:left=true
    if v.x>.15*size:right=true
   check(left and right,"ears lean towards the stem")
  if key=="MAT_Corn_silk":silk_top=part.mesh.get_aabb().end.y
 check(silk_top>.66+.24*size,"silks must project past the upper ear")
 check(kernels==(288*24 if near_view else 0),"unexpected kernel budget")
 check(faces<=(11000 if near_view else 2200),"corn face budget exceeded")
 check(parts.size()==(9 if near_view else 6),"corn surface count changed")
 print("corn near=%s giant=%s triangles=%d surfaces=%d"%[near_view,giant,faces,parts.size()])

func check_corn_stages() -> void:
 for near_view in [false,true]:
  var young:=Crops.parts("corn",near_view,false,1)
  var early_ears:=Crops.parts("corn",near_view,false,2)
  var ripe:=Crops.parts("corn",near_view,false,3)
  var young_keys:=young.map(func(part):return part.key)
  var ear_keys:=early_ears.map(func(part):return part.key)
  var ripe_keys:=ripe.map(func(part):return part.key)
  check(young_keys.size()==2 and young_keys.has("MAT_Corn_blade"),"Vegetative corn should have only stalk and leaves")
  check(ear_keys.has("MAT_Corn_closed_ear") and ear_keys.has("MAT_Corn_fresh_silk"),"Silking corn needs a closed husk and silk")
  check(not ear_keys.any(func(key):return key.begins_with("MAT_Produce_")),"Silking corn must not render mature grains")
  check(ripe_keys.has("MAT_Produce_Corn_cob") and not ripe_keys.has("MAT_Corn_closed_ear"),"Ripe corn should reveal its cob")
  for part in early_ears:
   if part.key=="MAT_Corn_young_husk":check(faces_outward(part.mesh.surface_get_arrays(0)),"Young husk normals are inverted")

func check_tomato_stages() -> void:
 for near_view in [false,true]:
  var flowers:=Crops.parts("tomato",near_view,false,1)
  var green:=Crops.parts("tomato",near_view,false,2)
  var ripe:=Crops.parts("tomato",near_view,false,3)
  var flower_keys:=flowers.map(func(part):return part.key)
  var green_keys:=green.map(func(part):return part.key)
  var ripe_keys:=ripe.map(func(part):return part.key)
  check("MAT_Tomato_blossom" in flower_keys and not flower_keys.any(func(key):return key.begins_with("MAT_Produce_")),"flower stage never depicts mature produce")
  check("MAT_Produce_Tomato_set" in green_keys and "MAT_Produce_Tomato_shoulder" not in green_keys,"young stage has physically small green fruit rather than ripe silhouette")
  check("MAT_Produce_Tomato_shoulder" in ripe_keys and "MAT_Produce_Tomato_set" not in ripe_keys,"ripe stage uses full fruit geometry")
  for part:Dictionary in flowers:
   if part.key=="MAT_Tomato_blossom":check(faces_outward(part.mesh.surface_get_arrays(0)),"tomato blossom normals")

func _initialize() -> void:
 check_blade()
 check_corn_stages()
 check_tomato_stages()
 for key:String in Catalog.DATA:
  if key in ["carrot","cabbage"]:
   check(ResourceLoader.exists("res://assets/environment/crop_"+key+".glb","PackedScene"),"missing modeled crop: "+key)
   continue
  for near_view in [false,true]:
   for giant in [false,true]:
    var parts:=Crops.parts(key,near_view,giant)
    check(not parts.is_empty(),"missing crop: "+key)
    if key=="corn":check_corn(parts,near_view,giant)
    for part in parts:
     var label: String=part.key
     if label in LEAF_KEYS or label.ends_with("_leaf"):
      check(faces_outward(part.mesh.surface_get_arrays(0)),"bad leaf surface: "+label)
 print("crop geometry: 14 catalogue crops (12 procedural 2 LODs/2 sizes + 2 authored GLB); failures=",failures)
 quit(1 if failures else 0)
