extends SceneTree
## Shipping garden/field scene with a fresh explicit save; no fake work emitters.
const Layout := preload("res://scripts/ranch_layout.gd")
const INTERVAL := 8.0
var checks := 0
var failures := 0

func _initialize() -> void:
 print("FARM_AUTOMATION_WORLD_PID ",OS.get_process_id())
 create_timer(115.).timeout.connect(func():quit(90))
 call_deferred("_run")

func verify(condition:bool,what:String) -> bool:
 checks+=1
 print("WORLD_AUTOMATION ",condition," ",what)
 if not condition:
  failures+=1
  push_error(what)
 return condition

func frames() -> void:
 await process_frame
 await process_frame

func stopped(worker:Node3D) -> bool:
 var latch:=worker.get_node_or_null("MachineryBody/StandbyLatch") as Node3D
 if latch:return bool(latch.get_meta("blocked",false))
 var flag:=worker.get_node_or_null("SeedWorkerDock/BlockedFlag") as Node3D
 return is_instance_valid(flag) and flag.is_visible_in_tree()

func all_stopped(workers:Array[Node3D],want:bool) -> bool:
 for worker:Node3D in workers:
  if stopped(worker)!=want:return false
 return true

func replace_fixture_main(path:String,content:PackedByteArray) -> bool:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if file==null:return false
 var success:=file.store_buffer(content)
 file.close()
 return success

func _run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 # Expand in the fixture before the scene loads: both real home fields allow
 # checking that a manual hold belongs to exactly one six-tile parcel.
 farm.construction.data()["levels"]["fields"]=2
 var game:Node3D=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 var land:Node3D=game.world
 var garden:Node3D=land.garden
 var automation:=garden.get_node("FarmAutomationWorld") as Node3D
 var field:Node3D=game.field_control
 var lane:=Vector2(13.6,-.70)
 var y:float=field.floor_height(lane)
 var clear_before:bool=field._clear(lane,lane+Vector2.LEFT*.10,y)
 verify(automation.get_child_count()==0,"fresh farm has no installed automation models")
 farm.weather="sun"
 for i in 3:
  farm.plots[i].merge({"crop":"carrot","last_crop":"carrot","last_style":0,"progress":.33,"watered":false,"moisture":0.,"reserve":farm.cultivation.RESERVE_EMPTY},true)
 farm.plots[3].merge({"crop":"carrot","last_crop":"carrot","last_style":0,"progress":1.},true)
 farm.plots[4].merge({"crop":"","last_crop":"carrot","last_style":0,"progress":0.},true)
 for kind:String in ["water","harvest","sow"]:
  verify(farm.set_automation_option(0,kind,true),"enabled real setting: "+kind)
 await frames()
 var water:Node3D=automation.worker(0,"water")
 var harvester:Node3D=automation.worker(0,"harvest")
 var bee:Node3D=automation.worker(0,"sow")
 if not verify(water!=null and harvester!=null and bee!=null and automation.get_child_count()==3,"one model per installed tool, no remote/spurious actors"):
  quit(1)
  return
 var groups:Array[Node3D]=[water,harvester,bee]
 var kinds:=["water","harvest","sow"]
 for i in groups.size():
  var worker:=groups[i]
  var expected:Vector2=automation.berth(0,kinds[i])
  var at:=worker.global_position
  verify(absf(at.x-expected.x)<.001 and absf(at.z-expected.y)<.001 and absf(at.y-land.height_at(at.x,at.z))<.02,"real prop at authored terrain apron: "+kinds[i])
  verify(not worker.find_children("*","MeshInstance3D",true,false).is_empty() and worker.find_children("*","CollisionObject3D",true,false).is_empty(),"visible 3D mesh and no obstruction: "+kinds[i])
 verify(clear_before and field._clear(lane,lane+Vector2.LEFT*.10,y),"east gate approach and walking routes still pass")
 field.first_person.toggle()
 verify(field.first_person.active and land.camera.get_world_3d()==water.get_world_3d() and land.camera.get_world_3d()==bee.get_world_3d(),"first-person camera shares actual machinery scene")
 field.first_person.leave()
 verify(all_stopped(groups,false),"waiting assets stand ready; no invented work")
 verify(farm.set_automation_option(1,"water",true),"installed one comparison worker on the other field")
 await frames()
 var south:Node3D=automation.worker(1,"water")
 if not verify(is_instance_valid(south),"south comparison worker exists"):
  quit(1)
  return
 verify(farm.automation.set_manual_hold(0,true),"manual handoff accepted for north field")
 await frames()
 verify(all_stopped(groups,true) and not stopped(south),"only north parked models fold in their real stop marks")
 farm.automation.tick(INTERVAL)
 await frames()
 verify(not water.has_meta("last_work_indices") and not bee.has_meta("last_work_indices"),"north field hold launches no work")
 verify(farm.automation.set_manual_hold(0,false),"north field can resume")
 await frames()
 verify(all_stopped(groups,false),"field resume lifts all three stop latches before the next job")
 farm.paused=true
 await frames()
 verify(all_stopped(groups,true) and stopped(south),"direct HUD-style farm pause stops both fields without a settings write")
 farm.paused=false
 await frames()
 verify(all_stopped(groups,false) and not stopped(south),"farm resume clears both fields")
 verify(farm.set_automation_option(1,"water",false),"removed the south comparison tool")
 await frames()
 var saved_path:String=farm.save_dir.path_join("farm.json")
 var persisted:=FileAccess.get_file_as_bytes(saved_path)
 if not verify(not persisted.is_empty() and replace_fixture_main(saved_path,"external fixture generation".to_utf8_buffer()),"observe a real conflict confined to the isolated fixture"):
  quit(1)
  return
 verify(not farm.save_game() and farm.save_blocked(),"real save-slot guard rejects changed generation")
 await frames()
 verify(all_stopped(groups,true),"save-status signal folds the three physical stop marks")
 verify(replace_fixture_main(saved_path,persisted) and farm.load_game(false) and not farm.save_blocked(),"reopen validated isolated generation to regain writes")
 await frames()
 verify(all_stopped(groups,false),"cleared save protection returns all workers to ready")
 var supplies:int=farm.seeds
 farm.seeds=0
 farm.weather="rain"
 automation.sync()
 verify(all_stopped(groups,false),"weather and supplies are ordinary waiting, not the stopped marker")
 farm.seeds=supplies
 farm.weather="sun"
 # Initiate a real tick; all dry beds on the north row should hit the
 # physical sprinkler as exact soil centers, not just the first index.
 farm.automation.tick(INTERVAL)
 verify(farm.automation.set_manual_hold(0,true),"hold after commit, before deferred visual playback")
 await frames()
 verify(water.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([0,1,2]),"all three durable north-row operations reach one model despite later handoff")
 verify(not stopped(water) and stopped(harvester) and stopped(bee),"idle models announce hold; committed sprinkler finishes its replay")
 var targets:Array[Vector3]=water.get("_targets")
 verify(targets.size()==3 and water.get_node("WorkFx").visible,"sprinkler staged three separate actual destinations")
 for i in targets.size():
  var destination:Vector3=water.to_global(targets[i])
  var center:Vector2=Layout.plot_center(i)
  verify(Vector2(destination.x,destination.z).is_equal_approx(center) and absf(destination.y-land.height_at(center.x,center.y)-garden.surface_height(0.,0.))<.01,"spray %d lands on bed surface rather than the path"%i)
 verify(not harvester.has_meta("last_work_indices") and not bee.has_meta("last_work_indices"),"idle workers do not fake planting or harvest")
 await create_timer(2.).timeout
 verify(all_stopped(groups,true) and not water.is_processing(),"sprinkler folds latch only after completed work")
 verify(farm.automation.set_manual_hold(0,false),"complete takeover ends without replay")
 await frames()
 verify(all_stopped(groups,false),"physical flags return before next real job")
 farm.automation.tick(INTERVAL)
 await frames()
 verify(harvester.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([3]) and harvester.is_processing(),"harvester moves for recorded ripe bed")
 var route:Array[Vector3]=harvester.get("_route")
 var touched_aisle:=false
 var route_safe:=not route.is_empty()
 var accepted:=Layout.plot_center(3)
 var parked:=harvester.global_position.x
 for local:Vector3 in route:
  var point:=harvester.to_global(local)
  var in_aisle:=absf(point.z-automation.service_lane_z(0))<.02
  touched_aisle=touched_aisle or in_aisle
  route_safe=route_safe and (in_aisle or absf(point.x-accepted.x)<.02 or absf(point.x-parked)<.02)
 verify(route_safe and touched_aisle,"harvester drives the service lane, not untouched beds")
 await create_timer(.26).timeout
 verify(harvester.get_node("MachineryBody").position.length()>.05,"harvester body departs its parked position in 3D")
 farm.automation.tick(INTERVAL)
 await frames()
 verify(bee.has_meta("last_work_indices") and not bee.get_meta("last_work_indices").is_empty(),"bee launched for a committed sow")
 var last:int=bee.get_meta("last_work_indices")[0] if bee.has_meta("last_work_indices") else -1
 verify(last>=0 and str(farm.plots[last].crop)=="carrot","flight target received a real planted crop")
 for i in 4: automation.sync()
 verify(automation.get_child_count()==3 and automation.worker(0,"water")==water and automation.worker(0,"sow")==bee,"refresh cannot recreate or multiply workers")
 verify(farm.set_automation_option(0,"water",false),"switched irrigation off")
 await frames()
 verify(automation.worker(0,"water")==null and not is_instance_valid(water) and automation.get_child_count()==2,"off removes the parked worker and effects")
 print("FARM_AUTOMATION_WORLD_RESULT ",checks-failures,"/",checks)
 quit(1 if failures else 0)
