extends SceneTree
## The real desk route already checks persistence; here we inspect all twelve
## complementary surfaces for coordinate continuity and resource reuse.
const Cleave=preload("res://scripts/lapidary_cleave.gd")
const Lapis=preload("res://scripts/lapidary_optics.gd")
var checks:=0
var failures:=0

func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error("K36_OPTICS_FAIL "+what)

func _initialize()->void:call_deferred("run")

func run()->void:
 print("K36_OPTICS_PID ",OS.get_process_id())
 var farm:=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 var keys:Dictionary={}
 var palette:Dictionary={}
 for lot:String in ["dew","apricot","violet"]:
  var rough:=Node3D.new()
  var at:=Vector3(-.82,.94,.30)
  const Art=preload("res://scripts/lapidary_carpentry.gd")
  Art.stock(rough,at,Color.WHITE,false,lot)
  check(rough.get_child_count()==2 and rough.has_node("Rind") and rough.has_node("OuterVein"),lot+" no exposed surface at selection")
  var r:=rough.get_node("Rind") as MeshInstance3D
  var trace:=rough.get_node("OuterVein") as MeshInstance3D
  var raw:Dictionary=Lapis.raw(["dew","apricot","violet"].find(lot))
  check(r.material_override==raw.Rind and trace.material_override==raw.OuterVein,lot+" shared original stock surfaces")
  check(r.position==at and trace.position==at and r.get_aabb().get_center().length()<.03,lot+" bought/preview position with local stone origin")
  check(raw.Rind.get_shader_parameter("surface_kind")==1 and raw.OuterVein.get_shader_parameter("surface_kind")==3,lot+" exterior shader branches only")
  rough.free()
  for face:String in ["along","across"]:
   var key:=lot+"/"+face
   var parts:Dictionary=Cleave._pieces(lot,face)
   var front:ShaderMaterial
   for side:int in 2:
    var by_key:Dictionary={}
    var materials:Dictionary={}
    for p:Dictionary in (parts.slice if side==0 else parts.cap):
     by_key[p.key]=p.material
     materials[p.material.get_instance_id()]=true
    var core:ShaderMaterial=by_key["LithicCore"]
    check(core.shader==Lapis.OPTIC,key+" original opaque shader")
    check(core==by_key["NaturalLip"] and core==by_key["MineralBand"],key+" seamless contact across three submeshes")
    check(core.get_shader_parameter("surface_kind")==0 and by_key["StoneRind"].get_shader_parameter("surface_kind")==1,key+" sawn versus weathered response")
    check(core.get_shader_parameter("lengthwise")==bool(face=="along") and core.get_shader_parameter("lithology")==["dew","apricot","violet"].find(lot),key+" optical family and cut axis")
    check(is_equal_approx(core.get_shader_parameter("offcut"),float(side)),key+" side-specific finish")
    var span:Vector2=core.get_shader_parameter("half_span")
    var u:Vector3=core.get_shader_parameter("plane_u")
    var v:Vector3=core.get_shader_parameter("plane_v")
    check(span.x>.04 and span.y>.04 and absf(u.dot(v))<.0001 and is_equal_approx(u.length(),1.0) and is_equal_approx(v.length(),1.0),key+" physical normalized plane")
    check(materials.size()<=5,key+" max five material responses per side")
    if side==0:
     front=core
     keys[core.get_instance_id()]=true
     palette[core.get_shader_parameter("depths")]=true
    else:
     check(span.is_equal_approx(front.get_shader_parameter("half_span")) and u==front.get_shader_parameter("plane_u") and v==front.get_shader_parameter("plane_v"),key+" mating surfaces sample identical space")
   var rebuilt:Dictionary=Cleave._pieces(lot,face)
   check(parts.slice[0].material==rebuilt.slice[0].material and parts.slice[0].mesh==rebuilt.slice[0].mesh,key+" revisits reuse mesh and optics")
 check(keys.size()==6 and palette.size()==3,"six sawn structures and three host families")
 print("K36_OPTICS_RESULT ",checks-failures,"/",checks)
 quit(1 if failures else 0)
