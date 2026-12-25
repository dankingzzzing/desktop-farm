extends "res://tests/farm_native_route.gd"
const Network=preload("res://scripts/farm_service_roads.gd")
func _initialize()->void:
 print("ROAD_QA_PID ",OS.get_process_id())
 create_timer(180.).timeout.connect(func():quit(90))
 call_deferred("run")
func finish()->void:
 print("RESULT J82_ROADS ",checks-failures,"/",checks," photos=",stages)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame;quit(int(failures>0))
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var conflict:=flags.has("--conflict")
 pictures=flags.has("--shots");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or DisplayServer.get_name()=="headless"):quit(3);return
 prefix="J82-";root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 if conflict:
  var tile:=Yard.cell(Network.lane_points()[-1]);farm.progress_data.yard.roads=[[tile.x,tile.y,"stone"]]
  farm.yard.setup(farm)
 var before:Dictionary=farm.yard.cells.duplicate(true)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;truck=game.world.pickup_model
 var net:Node3D=game.world.service_roads
 check(is_instance_valid(net.orchard),"home garden no longer depends on freight lane installation")
 if conflict:
  check(not net.installed and not net.withheld.is_empty() and net.get_child_count()==0,"existing paved cell vetoes road before mesh, physics or nav are added")
  check(farm.save_game() and farm.load_game(false,false) and farm.yard.cells==before and farm.coins==1000,"real save/reload preserves homeowner paving and wallet")
  await finish();return
 if not checked(net.installed and net.surface and net.region and net.body,"service lane has real visual, nav and collider"):await finish();return
 check(net.surface.surface_get_array_index_len(0)==net.body.get_child(0).shape.get_faces().size(),"identical visible / physics triangles")
 await physics_frame;await physics_frame;await physics_frame
 var map:RID=game.world.get_world_3d().navigation_map
 var from:Vector2=Network.lane_points()[0];var to:Vector2=Network.lane_points()[-1]
 var origin:Vector3=game.world.walk_position(from)
 for i in 120:
  if NavigationServer3D.map_get_closest_point_owner(map,origin).is_valid():break
  await physics_frame
 print("J82_NAV ",NavigationServer3D.map_get_iteration_id(map)," active=",NavigationServer3D.map_is_active(map)," region=",NavigationServer3D.region_get_map(net.region.get_rid())," closest=",NavigationServer3D.map_get_closest_point(map,origin))
 var nav_path:=NavigationServer3D.map_get_path(map,origin,game.world.walk_position(to),true)
 check(nav_path.size()>=2 and Vector2(nav_path[-1].x,nav_path[-1].z).distance_to(to)<.2,"Godot query finds the single connected dispatch lane")
 var hit_count:=0
 for p:Vector2 in Network.lane_points():
  var at:Vector3=game.world.walk_position(p)
  var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.3,at-Vector3.UP*.3)
  var hit:Dictionary=game.world.get_world_3d().direct_space_state.intersect_ray(query)
  if hit.get("collider")==net.body and absf(at.y-hit.position.y)<.04:hit_count+=1
 check(hit_count==Network.lane_points().size(),"independent physics rays verify actual delivery and apron surface height: "+str(hit_count))
 for point:Vector2 in [Network.lane_points()[0],Network.lane_points()[-1]]:
  check(absf(Network.edge(point+Vector2(-Network.HALF,0)))<.02 and absf(Network.edge(point+Vector2(Network.HALF,0)))<.02,"real 3.20m wide driveway at straight end %s"%str(point))
 for former:Vector2 in [Vector2(18.,11.6),Vector2(27.1,14.9),Vector2(21.,18.2)]:
  var ground:Vector3=game.world.ground_position(former)
  var hit:Dictionary=game.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ground+Vector3.UP*.3,ground-Vector3.UP*.3))
  check(Network.edge(former)>.5 and hit.get("collider")!=net.body,"retired oval has no paved surface or service collider %s"%str(former))
 print("J82_MESH ",net.vertices.size()," vertices; ",net.indices.size()/3," triangles; nav cells ",net.region.navigation_mesh.get_polygon_count()," nav path ",nav_path.size())
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 check(field.active and field.first_person.active,"native player entered first person through F7 / C")
 var initial:=Vector2(7.57,14.)
 field.position=Vector3(initial.x,field.floor_height(initial),initial.y);field.velocity=Vector2.ZERO;field.airborne=false
 field.avatar.reset_feet();field.step(Vector2.ZERO,1./60.);field.first_person.sync_camera()
 if not await path_walk([Vector2(7.57,15.7),Vector2(6.55,17.1),Vector2(7.1,18.7),Vector2(7.1,20.65)]):await finish();return
 await record("inside-real-driveway")
 await camera_photo("freight-overview",Vector3(29,13.8,36),Vector3(17,.1,20),64.)
 await camera_photo("compact-loading",Vector3(3,4.5,19),Vector3(5.25,1.,12.35),65.)
 check(farm.save_game() and farm.load_game(false,false) and farm.yard.cells==before and farm.coins==1000,"ledger, estate, receipt and old controls survive the direct route")
 await finish()
