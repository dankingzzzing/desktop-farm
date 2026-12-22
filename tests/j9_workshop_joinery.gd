extends SceneTree
## Narrow structural gate. Screenshots and independent art review are separate.
const Hall=preload("res://scripts/lapidary_craft_hall.gd")
const Carpentry=preload("res://scripts/lapidary_carpentry.gd")
class PlanOwner extends Node3D:
 var large_hall:=true
var pass_n:=0
var fail_n:=0
func check_(ok:bool,meaning:String)->void:
 if ok:pass_n+=1
 else:fail_n+=1;printerr("J9_JOINERY_FAIL ",meaning)
func hits(node:MeshInstance3D,x:float,y:float)->bool:
 # Test triangles, not node bounds (one batch contains real openings).
 var fs:=node.mesh.get_faces()
 var a:=Vector3(x,y,-3.30);var b:=Vector3(x,y,-3.77)
 for i in range(0,fs.size(),3):
  if Geometry3D.segment_intersects_triangle(a,b,fs[i],fs[i+1],fs[i+2])!=null:return true
 return false
func _initialize()->void:call_deferred("run")
func run()->void:
 var farm=root.get_node("Farm");var d:String=farm.save_dir
 if not farm.test_mode or not d.is_absolute_path() or d==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+d):quit(2);return
 for i in range(1,6):
  var building:=Node3D.new();root.add_child(building)
  Hall.build(building,i,null)
  var plaster:=building.get_node("Plaster") as MeshInstance3D
  check_(hits(plaster,.21,1.68),"wall pier is solid between two working windows, I-V")
  check_(not hits(plaster,-1.95,1.68) and not hits(plaster,2.10,1.68),"two real rear daylight apertures, I-V")
  check_(building.has_node("LinedSoffit") and building.has_node("Timber"),"genuine inside roof surfaces and solid frame")
  check_(building.get_node("Roof").get_meta("weather_roof",false),"actual external roof remains rain receiver")
  check_(i==1 or building.has_node("CabinetPaint"),"two fitted banks where tier permits")
  if i>1:
   var glass:=building.get_node("Glass").material_override as StandardMaterial3D
   check_(glass.albedo_color.a<.065 and glass.cull_mode==BaseMaterial3D.CULL_BACK,"thin pane not milky double-sided cover")
  building.free()
 for modern:bool in [true,false]:
  var station:=Node3D.new();root.add_child(station);Carpentry.build(station,false,true,modern)
  var wheel:=station.get_node("Wheel/AbrasiveStone") as MeshInstance3D
  var span:=wheel.mesh.get_aabb().size
  print("J9_IDLE_SAW modern=",modern," disc_m=",span)
  check_(absf(span.x-(.005 if modern else .074))<.001,"idle disk thickness/older wheel preserved")
  check_(absf(span.y-(.296 if modern else .514))<.001,"idle disk diameter/older wheel preserved")
  var top:=station.get_node("HoneyOak") as MeshInstance3D
  check_((top.material_override is ShaderMaterial)==modern,"only new hall receives grained top")
  check_(station.has_node("UncutStock")!=modern,"new hall cannot offer deceptive pebble props; compact preserved")
  var found_contact:=false;var fs:=top.mesh.get_faces()
  for i in range(0,fs.size(),3):
   if Geometry3D.segment_intersects_triangle(Vector3(0,.47,1.),Vector3(0,.47,-.85),fs[i],fs[i+1],fs[i+2])!=null:
    found_contact=true;break
  check_(found_contact!=modern,"large hall has a genuine central knee bay, original compact solid counter unchanged")
  var building:=PlanOwner.new();building.large_hall=modern;root.add_child(building)
  var code:=load("res://scripts/lapidary_workshop_plans.gd") as GDScript
  if not is_instance_valid(code) or not code.can_instantiate():check_(false,"project loads blueprints station");quit(1);return
  var plans=code.new();building.add_child(plans);plans.install(building)
  var caption:=plans.entry.get_children().filter(func(n):return n is Label3D)[0] as Label3D
  check_(plans.entry_point().is_equal_approx(plans.entry.global_position) and caption.text=="工坊蓝图","authentic target tracks the actual legible plan plaque")
  check_(caption.shaded==modern and absf(plans.entry.position.y-(.900 if modern else 1.039))<.001,"small matte plaque rests at worktop in expanded hall; old anchor preserved")
  building.free()
  station.free()
 print("RESULT J9_JOINERY ",pass_n,"/",pass_n+fail_n)
 quit(int(fail_n>0))
