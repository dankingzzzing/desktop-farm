extends SceneTree
const Guard=preload("res://scripts/road_clearance.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
var checks:=0
var failures:=0
var farm:Node
var game:Node3D
var field:Node3D
func _initialize():
 create_timer(125.).timeout.connect(func():quit(90))
 call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;push_error("ROAD: "+label)
 print("ROAD_CHECK ",ok," ",label)
func at(p:Vector2,dir:Vector2)->void:
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO;field.airborne=false;field.avatar.reset_feet()
 game._camera_yaw=rad_to_deg(atan2(-dir.x,-dir.y))
 field.first_person.pitch=8.
 field.first_person.sync_camera()
func walk(a:Vector2,b:Vector2,label:String)->void:
 var dir:=a.direction_to(b)
 at(a,dir)
 var jump:=0.
 var last:Vector3=field.position
 var went:=false
 for i in ceili(a.distance_to(b)/2.48*60.)+65:
  field.step(Vector2(0,1),1./60.)
  jump=maxf(jump,last.distance_to(field.position));last=field.position
  var p:=Vector2(last.x,last.z)
  if p.distance_to(b)<.13:
   went=true;break
 print("ROAD_WALK ",label," ",a," -> ",Vector2(field.position.x,field.position.z)," target=",b," max_step=",jump)
 check(went and jump<.16 and not field.shore.wet(),label+" uninterrupted actual first-person walking")
func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not OS.get_cmdline_user_args().has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 for id in farm.construction.ORDER:farm.construction.data().levels[id]=farm.construction.max_level(id)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control
 var world:Node3D=game.world
 if not field.active:game.toggle_field_mode()
 if not field.first_person.active:field.first_person.toggle()
 check(field.first_person.active and root.get_camera_3d()==world.camera,"normal production first-person camera")
 for side in [-.35,0.,.35]:
  for segment in [[Vector2(-5.3,.9+side),Vector2(-.5,.9+side)],[Vector2(-.5,.9+side),Vector2(4.3,.9+side)]]:
   var a:Vector2=segment[0];var b:Vector2=segment[1]
   var blocked:=0
   for i in 48:
    var p:=a.lerp(b,float(i+1)/48.)
    if not field._clear(p,p-a.direction_to(b)*.11,field.floor_height(p)):blocked+=1
   check(blocked==0,"cross road 48 points, lateral "+str(side)+", blocked="+str(blocked)+" "+str(a))
 walk(Vector2(-5.3,1.25),Vector2(-.5,1.25),"western cross-road shoulder")
 walk(Vector2(-.5,1.25),Vector2(4.3,1.25),"eastern cross-road shoulder")
 walk(Vector2(7.95,6.80),Vector2(7.95,-5.95),"garden route")
 walk(Vector2(-.5,10.70),Vector2(-.5,-6.10),"main road")
 walk(Vector2(7.57,16.0),Vector2(7.57,27.95),"public street parked-truck bypass")
 walk(Vector2(7.57,27.95),Vector2(10.08,25.55),"walking connection to rear pickup bay")
 var link:PackedVector4Array=world.ground_material.get_shader_parameter("reclaimed_path")
 check(link.size()==3 and world.ground_material.get_shader_parameter("reclaimed_path_half")==Layout.RECLAIMED_PATH_WIDTH*.5,"terrain shader uses the same new lane as the collision/placement policy")
 for i in Layout.RECLAIMED_PATH.size()-1:
  var a:Vector2=Layout.RECLAIMED_PATH[i];var b:Vector2=Layout.RECLAIMED_PATH[i+1]
  walk(a,b,"reclaimed meadow connection "+str(i+1))
 var truck_point:=Layout.PICKUP
 check(not field._clear(truck_point,truck_point-Vector2(0,3.),field.floor_height(truck_point)),"actual parked truck remains solid")
 for row in [["feed_counter",Vector2(1.19,0.)],["egg_cabinet",Vector2(0.,1.17)]]:
  var id:String=row[0]
  var station:Node3D=world.homestead.workstations.models[id]
  var box:AABB=world._geometry_bounds(station)
  var rect:=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
  check(station.visible and not Guard.intersects(rect),"max-tier "+id+" mesh is outside full public travel band")
  var p:=Vector2(station.position.x,station.position.z)+Vector2(row[1])
  at(p,Vector2(row[1]).normalized()*-1.)
  var item:Dictionary=world.homestead.interaction(id)
  var direction:Vector3=world.camera.global_position.direction_to(item.point)
  game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.z));field.first_person.pitch=-rad_to_deg(asin(direction.y));field.first_person.sync_camera()
  field._update_prompt()
  check(field._interactable.get("id","")==id and field._interactable.get("kind","")=="farm_work",id+" keeps real first-person interaction prompt")
 check(world.buildings.yard_space(Vector2(-.5+.70,5.5),.30,false).contains("通行"),"new decor cannot obstruct road shoulder")
 check(Guard.edge_distance(Vector2(-.5,5.5))<-.99,"main road full width not just narrow centreline")
 check(not world.buildings.yard_space(Vector2(-.5,5.5),.30,true).contains("通行"),"valid paving still allowed by public clearance rule")
 check(farm.save_game() and farm.load_game(false,false) and farm.coins==1000,"isolated save round-trip keeps economy")
 print("RESULT J12_ROAD_CLEARANCE ",checks-failures,"/",checks)
 quit(int(failures>0))
