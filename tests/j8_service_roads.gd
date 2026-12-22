extends "res://tests/lapidary_street_native.gd"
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
 farm.progress_data.lapidary_site=7
 if conflict:
  var tile:=Yard.cell(Vector2(21,19.6));farm.progress_data.yard.roads=[[tile.x,tile.y,"stone"]]
  farm.yard.setup(farm)
 var before:Dictionary=farm.yard.cells.duplicate(true)
 for t in [1,2,3,4]:check(farm.lapidary.workshop_upgrade(t),"existing transaction to level "+str(t+1))
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;bench=game.world.lapidary_workshop;truck=game.world.pickup_model
 var net:Node3D=game.world.service_roads
 if conflict:
  check(not net.installed and not net.withheld.is_empty() and net.get_child_count()==0,"existing paved cell vetoes road before mesh, physics or nav are added")
  check(farm.save_game() and farm.load_game(false,false) and farm.yard.cells==before and farm.coins==385,"real save/reload preserves homeowner paving and wallet")
  await finish();return
 if not checked(net.installed and net.surface and net.region and net.body,"service lane has real visual, nav and collider"):await finish();return
 check(net.surface.surface_get_array_index_len(0)==net.body.get_child(0).shape.get_faces().size(),"identical visible / physics triangles")
 await physics_frame;await physics_frame;await physics_frame
 var map:RID=game.world.get_world_3d().navigation_map
 var origin:Vector3=game.world.walk_position(Vector2(8.,27.95))
 for i in 120:
  if NavigationServer3D.map_get_closest_point_owner(map,origin).is_valid():break
  await physics_frame
 print("J82_NAV ",NavigationServer3D.map_get_iteration_id(map)," active=",NavigationServer3D.map_is_active(map)," region=",NavigationServer3D.region_get_map(net.region.get_rid())," closest=",NavigationServer3D.map_get_closest_point(map,origin))
 var nav_path:=NavigationServer3D.map_get_path(map,game.world.walk_position(Vector2(8.,27.95)),game.world.walk_position(Vector2(Network.RIGHT+Network.RADIUS-.5,Network.Z)),true)
 check(nav_path.size()>=2 and Vector2(nav_path[-1].x,nav_path[-1].z).distance_to(Vector2(Network.RIGHT+Network.RADIUS-.5,Network.Z))<.2,"Godot query finds a joined path from shipping drive to far turn")
 var hit_count:=0
 for p:Vector2 in Network.loop_points():
  var at:Vector3=game.world.walk_position(p)
  var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.3,at-Vector3.UP*.3)
  var hit:Dictionary=game.world.get_world_3d().direct_space_state.intersect_ray(query)
  if hit.get("collider")==net.body and absf(at.y-hit.position.y)<.04:hit_count+=1
 check(hit_count==Network.loop_points().size(),"independent physics ray verifies every ring station and actual terrain height: "+str(hit_count))
 for x in [Network.LEFT+1.35,lerpf(Network.LEFT,Network.RIGHT,.35),lerpf(Network.LEFT,Network.RIGHT,.66),Network.RIGHT-.4]:
  check(absf(Network.edge(Vector2(x,17.5)))<.02 and absf(Network.edge(Vector2(x,21.7)))<.02,"main straight is actually 4.20m wide at X="+str(x))
 print("J82_MESH ",net.vertices.size()," vertices; ",net.indices.size()/3," triangles; nav cells ",net.region.navigation_mesh.get_polygon_count()," nav path ",nav_path.size())
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 check(field.active and field.first_person.active,"native player entered first person through F7 / C")
 var route:Array[Vector2]=[Vector2(-.5,10.7),Vector2(-.5,13.7),Vector2(-.5,18.64),Vector2(7.57,18.64),Vector2(7.57,27.85)]
 for q:Vector3 in Network.LINKS:route.append(Vector2(q.x,q.y))
 if not await path_walk(route):await finish();return
 var circuit:=Network.loop_points(5)
 circuit.remove_at(circuit.size()-1)
 var k:=circuit.find(Vector2(18.,26.2))
 if not checked(k>=0,"known ring start at shipping join"):await finish();return
 var lap:Array[Vector2]=[]
 for i in range(1,circuit.size()+1):lap.append(circuit[(k+i)%circuit.size()])
 if not await path_walk(lap):await finish();return
 await camera_photo("freight-loop",Vector3(29,13.8,36),Vector3(17,.1,20),64.)
 await record("player-return")
 if not await path_walk([Vector2(14.7,22.9),Vector2(15.67,20.57),Vector2(18,19.6),Vector2(17.2,17.5),Vector2(17.1,13.75),Vector2(18.85,13.28)]):await finish();return
 check(farm.save_game() and farm.load_game(false,false) and farm.yard.cells==before and farm.coins==385 and farm.lapidary.workshop_tier()==5,"ledger, estate, receipt and old controls survive a complete lap")
 await finish()
