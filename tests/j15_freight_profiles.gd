extends SceneTree
## Cheap isolated contract, no Main scene or native renderer. The independent
## full-game suite still owns E interaction, actual deliveries and screenshots.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Service:=preload("res://scripts/farm_service_roads.gd")
const Rules:=preload("res://scripts/pickup_service.gd")
var total:=0
var failed:=0
var signal_count:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
 total+=1
 if not ok:
  failed+=1
  push_error(label)
 print("J15 FREIGHT ",ok," ",label)

func run()->void:
 var farm:=root.get_node("Farm")
 var run_dir:=OS.get_environment("DESKTOP_FARM_QA_RUN").replace("\\","/").simplify_path()
 if not farm.test_mode or not run_dir.to_lower().begins_with("d:/") or not FileAccess.file_exists(run_dir.path_join("qa-owner.txt")) or not str(farm.save_dir).replace("\\","/").begins_with(run_dir+"/"):
  push_error("requires D: isolated QA runner")
  quit(11);return
 # SceneTree command-line scripts parse before autoloads. Load the real
 # scene scripts only once Farm exists, exactly like the Main fixture.
 await process_frame
 var visual:=load("res://scripts/pickup_visual.gd") as Script
 var shelter:=load("res://scripts/home_pickup_shelter.gd") as Script
 var actor:Node3D=visual.new()
 if not is_instance_valid(actor) or not is_instance_valid(shelter):
  push_error("real pickup/shelter script failed to load");quit(12);return
 root.add_child(actor)
 actor.parking_profile_changed.connect(func():signal_count+=1)
 var counts:=[2,3,4,4]
 var locations:=[
  [Vector2(0,.70),Vector2(0,-.65)],
  [Vector2(0,.70),Vector2(-.51,-.65),Vector2(.51,-.65)],
  [Vector2(-.735,.99),Vector2(-.735,-1.03),Vector2(.735,.99),Vector2(.735,-1.03)]
 ]
 for tier in 4:
  actor.configure(Rules.PAINTS["sage"],0,0,tier)
  var rects:Array[Rect2]=actor.parking_wheel_rects()
  check(actor.displayed_tier()==tier and rects.size()==counts[tier],"real selected variant and wheel count %d"%tier)
  var shown:=0
  for mesh:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
   if mesh.mesh and mesh.is_visible_in_tree():shown+=1
  check(shown>0 and actor._pickup.visible==(tier==2) and (not is_instance_valid(actor._other) or actor._other.visible==(tier!=2)),"only active chassis %d"%tier)
  for i in rects.size():
   var actual:Rect2=rects[i]
   check(Rect2(-Layout.PICKUP_HALF,Layout.PICKUP_HALF*2.).encloses(actual),"wheel guide lies in existing parked bounds %d/%d"%[tier,i])
   if tier<3:check(actual.get_center().is_equal_approx(locations[tier][i]),"actual authored axle coordinate %d/%d"%[tier,i])
  actor.position=Vector3(12.,3.0,-9.)
  actor.rotation.y=.73
  var moved:Array[Rect2]=actor.parking_wheel_rects()
  check(rects.size()==moved.size(),"profile stable with vehicle movement %d"%tier)
  for i in mini(rects.size(),moved.size()):
   check(rects[i].get_center().distance_to(moved[i].get_center())<.001,"local wheel centre remains stable %d/%d"%[tier,i])
  actor.position=Vector3.ZERO
  actor.rotation.y=0.
  var before:=signal_count
  actor.configure(Rules.PAINTS["sage"],0,0,tier)
  check(signal_count==before,"unchanged active profile does not rebuild guides %d"%tier)
 check(signal_count==4,"one notification per real change")
 actor.configure(Rules.PAINTS["sage"],0,0,2)
 check(signal_count==5 and actor.parking_wheel_rects().size()==4,"return to cached pickup still refreshes its guides")
 check(Layout.PICKUP.is_equal_approx(Vector2(5.25,12.35)) and Layout.PICKUP_EXIT_MOUTH.is_equal_approx(Vector2(7.10,18.70)),"actual compact westward bay and short exit")
 check(is_equal_approx(Service.HALF*2.,3.20),"real road width remains suitable for maximum upgraded truck")
 var rows:=Service.route_sections()
 check(rows.size()==1 and is_equal_approx(rows[0][1],3.20) and not rows[0][0][0].is_equal_approx(rows[0][0][-1]),"one open route, no race loop")
 for former:Vector2 in [Vector2(18.,11.6),Vector2(27.1,14.9),Vector2(21.,18.2)]:
  check(Service.edge(former)>0.5,"old ring centreline is meadow, not service pavement %s"%str(former))
 var poses:=Layout.pickup_route()
 check(poses.size()>=17 and poses[0].is_equal_approx(Layout.PICKUP) and poses[-1].is_equal_approx(Layout.PICKUP_EXIT_MOUTH),"actual pickup route joins parked bay to street")
 var obstacles:Array[Rect2]=[]
 var spec:Dictionary=shelter.get_script_constant_map()
 var half:Vector2=spec["POST_HALF"]
 for foot:Vector2 in spec["POSTS"]:obstacles.append(Rect2(Layout.PICKUP+foot-half,half*2.))
 var board:Rect2=spec["BOARD_LOCAL"]
 obstacles.append(Rect2(Layout.PICKUP+board.position,board.size))
 var clear:=true
 for i in 97:
  var pose:=Layout.pickup_pose(i/96.)
  var points:=PackedVector2Array()
  for x:float in [-1.155,1.155]:
   for z:float in [-2.155,2.155]:points.append(Vector2(x,z).rotated(-pose.z)+Vector2(pose.x,pose.y))
  var hull:=Rect2(points[0],Vector2.ZERO)
  for point:Vector2 in points:hull=hull.expand(point)
  for obstacle:Rect2 in obstacles:
   if hull.intersects(obstacle):clear=false
 check(clear,"97 actual path poses clear all support rects at maximum vehicle envelope")
 var roof:Rect2=spec["ROOF_LOCAL"]
 check(roof.get_area()<3.83*5.22*.85 and roof.encloses(Rect2(-.884,-1.915,1.768,3.83)),"compact roof area reduced without rescaling truck")
 actor.configure(Rules.PAINTS["sage"],2,2,3)
 var max_edge:=-INF
 for i in 97:
  var pose:=Layout.pickup_pose(i/96.)
  for box:AABB in actor.contact.boxes:
   for x:float in [box.position.x,box.end.x]:
    for z:float in [box.position.z,box.end.z]:
     var p1:=Vector2(x,z).rotated(-pose.z)+Vector2(pose.x,pose.y)
     max_edge=maxf(max_edge,Service.edge(p1))
 check(max_edge<-.20,"actual maximum truck contact corners remain at least 20cm within paved surface: %f"%max_edge)
 actor.queue_free()
 await process_frame
 print("J15 FREIGHT RESULT ",total-failed,"/",total)
 quit(1 if failed else 0)
