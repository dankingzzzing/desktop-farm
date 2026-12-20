extends SceneTree
## --headless --script res://tests/farm_classic_art.gd -- --test --save-dir=<empty temp>
const Crops:=preload("res://scripts/crop_meshes.gd")
const Art:=preload("res://scripts/crop_classic_art.gd")
const CROP_MATERIALS:={
 "carrot":["MAT_Carrot_pinna","MAT_Carrot_thin_root","MAT_Produce_carrot"],
 "cabbage":["MAT_Cabbage_open_rosette","MAT_Cabbage_folding_leaf","MAT_Produce_cabbage_fold"],
 "pumpkin":["MAT_Squash_pumpkin_blossom","MAT_Produce_Pumpkin_set","MAT_Produce_Pumpkin_ribs"],
 "wheat":["MAT_Wheat_flag_leaf","MAT_Wheat_green_head","MAT_Produce_Wheat_grain"],
 "strawberry":["MAT_Strawberry_flower","MAT_Produce_Strawberry_set","MAT_Produce_Strawberry_flesh"]
}
var checks:=0
var failures:=0
func _initialize() -> void:
 print("FARM_CLASSIC_ART_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,desc:String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(desc)

func part_with(parts:Array,tag:String) -> Mesh:
 for part:Dictionary in parts:
  if part.key==tag:return part.mesh
 return null

func child_bounds(parts:Array) -> AABB:
 var box:=AABB()
 for part:Dictionary in parts:
  var local:AABB=part.transform*part.mesh.get_aabb()
  box=local if box==AABB() else box.merge(local)
 return box

func triangles(mesh:Mesh) -> int:
 var data:Array=mesh.surface_get_arrays(0)
 return data[Mesh.ARRAY_INDEX].size()/3

func count(parts:Array) -> int:
 var n:=0
 for part:Dictionary in parts:n+=triangles(part.mesh)
 return n

func shell_outward(mesh:Mesh) -> bool:
 var data:Array=mesh.surface_get_arrays(0)
 var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var checks_here:=0
 var center:=mesh.get_aabb().get_center()
 # Squash is a single ribbed shell. Test the radial normal at its equator;
 # bowls and petals may face in both directions by design.
 for i in range(0,indices.size(),3):
  var v:=points[indices[i]]
  if absf(v.y-center.y)>mesh.get_aabb().size.y*.18:continue
  var radial:=Vector3(v.x-center.x,0.,v.z-center.z)
  if radial.length_squared()<.001:continue
  checks_here+=1
  if normals[indices[i]].dot(radial)<=.0:return false
 return checks_here>10

func run() -> void:
 var farm:=root.get_node("Farm")
 var path:String=farm.save_dir
 if not farm.test_mode or not path.is_absolute_path() or path==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+path) or not DirAccess.get_files_at(path).is_empty() or not DirAccess.get_directories_at(path).is_empty():
  quit(2);return
 var check_dispatch:=Array(OS.get_cmdline_user_args()).has("--check-classic-dispatch")
 for key:String in CROP_MATERIALS:
  for stage:int in range(1,4):
   var tag:String=CROP_MATERIALS[key][stage-1]
   var high:=Art.build(key,true,false,stage)
   var low:=Art.build(key,false,false,stage)
   var basis:="%s stage %d "%[key,stage]
   for poses:Array in [high,low]:
    check(part_with(poses,tag)!=null,basis+"recognizable stage landmark")
    check(stage==3 or part_with(poses,CROP_MATERIALS[key][2])==null,basis+"mature fruit not shown early")
    if stage==3:
     check(poses.any(func(part:Dictionary):return String(part.key).begins_with("MAT_Produce_")),basis+"shaded ripe form")
    for part:Dictionary in poses:
     var bounds:AABB=part.mesh.get_aabb()
     check(bounds.is_finite() and bounds.get_longest_axis_size()>.0 and triangles(part.mesh)>0,basis+"nonempty renderable "+part.key)
   var big:=child_bounds(high)
   var small:=child_bounds(low)
   print("MODEL_BUDGET ",basis,count(high),"/",count(low))
   check(big.size.distance_to(small.size)<.128 and big.get_center().distance_to(small.get_center())<.074,basis+"LOD shares silhouette")
   check(count(low)<count(high) and count(low)<=3000 and count(high)<=15000,basis+"bounded lower distant triangle budget %d vs %d"%[count(low),count(high)])
   if check_dispatch:
    check(part_with(Crops.parts(key,true,false,stage),tag)!=null,basis+"production dispatch")
    check(count(Crops.parts(key,true,false,stage))==count(high),basis+"production uses actual new meshes")
   if key=="pumpkin" and stage>1:
    check(shell_outward(part_with(high,tag)),basis+"outer rind faces the viewer")
    check(shell_outward(part_with(low,tag)),basis+"distant rind faces the viewer")
 for key:String in ["pumpkin","strawberry"]:
  var tag:String=CROP_MATERIALS[key][2]
  var regular:=part_with(Art.build(key,true,false,3),tag).get_aabb()
  var giant:=part_with(Art.build(key,true,true,3),tag).get_aabb()
  check(giant.size.length()>regular.size.length()*1.21,key+" giant visibly changes physical size")
 var young_carrot:=part_with(Art.build("carrot",false,false,1),"MAT_Carrot_basal_collar").get_aabb()
 check(young_carrot.position.y<.105 and young_carrot.end.y>.18,"soil-anchored seedling crown despite buried root pose")
 var carrot:=part_with(Art.build("carrot",true,false,3),"MAT_Produce_carrot").get_aabb()
 var cabbage_stem:=part_with(Art.build("cabbage",false,false,1),"MAT_Cabbage_petiole").get_aabb()
 check(cabbage_stem.position.y<.005 and cabbage_stem.end.y>.030,"juvenile rosette tied to the soil instead of floating")
 var cabbage:=part_with(Art.build("cabbage",true,false,3),"MAT_Produce_cabbage").get_aabb()
 check(is_equal_approx(carrot.end.y,.20) and carrot.position.y<.0,"retained mature carrot shoulder/burial anchor")
 check(cabbage.position.y>.0 and cabbage.end.y>.25,"retained cabbage inner lining stays above soil")
 print("FARM_CLASSIC_ART_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
