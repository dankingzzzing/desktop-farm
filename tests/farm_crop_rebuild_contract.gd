extends SceneTree
const Art=preload("res://scripts/crop_meshes.gd")
const Catalog=preload("res://scripts/crop_catalog.gd")
const HUGE=["corn","tomato","pumpkin","moonpumpkin","strawberry"]
var checks:=0
var misses:=0

func _initialize()->void:
 print("CROP_REBUILD_CONTRACT_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(condition:bool,name:String)->void:
 checks+=1
 if not condition:
  misses+=1
  push_error(name)

func mesh_stats(parts:Array,label:String)->Dictionary:
 var count:=0
 var bounds:=AABB()
 var started:=false
 var keys:={}
 var finite:=true
 var identity:Array=[]
 for part:Dictionary in parts:
  var mesh:Mesh=part.get("mesh")
  var key:String=part.get("key","")
  if mesh==null or mesh.get_surface_count()!=1 or keys.has(key) or key.is_empty():
   finite=false
   continue
  keys[key]=true
  var t:Transform3D=part.get("transform",Transform3D.IDENTITY)
  var box:=t*mesh.get_aabb()
  bounds=bounds.merge(box) if started else box
  started=true
  var data:=mesh.surface_get_arrays(0)
  var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
  var indices:Variant=data[Mesh.ARRAY_INDEX]
  var triangles:=floori(float(indices.size() if indices!=null and indices.size()>0 else vertices.size())/3.)
  count+=triangles
  finite=finite and box.is_finite() and t.is_finite() and triangles>0 and normals.size()==vertices.size()
  if finite:
   for j in vertices.size():
    if not vertices[j].is_finite() or not normals[j].is_finite() or normals[j].length_squared()<.10:
     finite=false
     break
  identity.append([box,vertices.size(),triangles])
 check(finite and started,label+" finite unit-source meshes and unique materials")
 return {"bounds":bounds,"triangles":count,"produce":keys.keys().any(func(k:String):return k.begins_with("MAT_Produce_")),"identity":identity,"count":parts.size()}

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not ("--save-dir="+slot in OS.get_cmdline_user_args()) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 var identities:={}
 check(Catalog.DATA.size()==14,"14 real catalogue entries")
 for key:String in Catalog.DATA:
  check(Art.supports(key),key+" routes actual new 3D model")
  var former:Array=[]
  for stage in 4:
   var near:=Art.parts(key,true,false,stage)
   var far:=Art.parts(key,false,false,stage)
   var name:="%s/%d"%[key,stage]
   var hi:=mesh_stats(near,name+" near")
   var lo:=mesh_stats(far,name+" far")
   var box:AABB=hi.bounds
   check(box.position.y<=.20 and box.end.y>.02 and box.end.y<1.90,name+" useful soil-relative height")
   check(int(lo.triangles)<=int(hi.triangles) and int(hi.triangles)<=11000 and int(lo.triangles)<=3000,name+" geometry budget "+str([hi.triangles,lo.triangles]))
   check(int(hi.count)<=20 and int(lo.count)<=20,name+" bounded draw surfaces")
   check((stage!=0 or not hi.produce and not lo.produce) and (stage!=3 or hi.produce and lo.produce),name+" root stages do not disclose mutation; mature produce is tintable")
   check(is_same(near,Art.parts(key,true,false,stage)),name+" production mesh cached")
   if stage==0:
    identities[hi.identity]=true
   else:
    check(hi.identity!=former,name+" actual 3D geometry differs from preceding stage")
   former=hi.identity
   if stage<3 or not key in HUGE:
    check(is_same(near,Art.parts(key,true,true,stage)),name+" ignores premature/unsupported giant")
   else:
    var giant:=mesh_stats(Art.parts(key,true,true,stage),name+" mature giant")
    check(giant.produce and giant.identity!=hi.identity,name+" actual supported giant gets different edible geometry")
 check(identities.size()==14,"each emergence profile has its own geometry")
 check(not Art.supports("unknown_test_crop") and Art.parts("unknown_test_crop").is_empty(),"unknown crop has no synthetic asset")
 print("CROP_REBUILD_CONTRACT_RESULT ",checks-misses,"/",checks)
 quit(int(misses>0))
