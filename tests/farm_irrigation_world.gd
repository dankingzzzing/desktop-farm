extends SceneTree
## Real shipping farm and committed work, bounded headless temporary save.
const Layout := preload("res://scripts/ranch_layout.gd")
const INTERVAL := 8.
const PIPE_LAYOUT := preload("res://scripts/farm_irrigation_layout.gd")
const PIPE_MODEL := preload("res://scripts/farm_irrigation_pipes.gd")
const FLOW := preload("res://scripts/farm_irrigation_flow.gd")
var _checks:=0
var _failures:=0

func _initialize() -> void:
 print("FARM_IRRIGATION_WORLD_PID ",OS.get_process_id())
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok:bool,what:String) -> bool:
 _checks+=1
 if not ok:
  _failures+=1
  push_error(what)
 print("IRRIGATION_WORLD ",ok," ",what)
 return ok

func frames() -> void:
 await process_frame
 await process_frame

func survey_authored_map(land:Node3D,helpers:Node3D) -> void:
 # Build directly from all authored coordinates, including locked parcels.
 # This adds no actors to the world and touches no farm state or saved data.
 for section in Layout.FIELD_SECTIONS.size():
  var full:=PackedInt32Array(Layout.field_plots(section))
  var design:=PIPE_LAYOUT.draw(land,section,helpers.berth(section,"water"),helpers.service_lane_z(section),full)
  var model:=PIPE_MODEL.build(design.trunk,design.branches,design.valve_index,design.nozzles) if not design.is_empty() else null
  if not check(model!=null and design.columns.size()==6,"full six-bed authored fixture on section %d"%section):
   if model!=null:model.free()
   continue
  var pipe:=model as Node3D
  var anchor:Vector3=design.anchor+land.buildings.displacement(Layout.field_building(section))
  for row in 2:
   var path:PackedVector3Array=pipe.flow_path(row,2)
   var fits:=path.size()>=2 and path.size()<=FLOW.MAX_PIPE_POINTS
   var far:Vector3=pipe.nozzle(row,2)
   var distance:=0.
   if fits:
    fits=path[0].is_equal_approx(design.trunk[0]) and path[-1].is_equal_approx(far)
    for j in range(1,path.size()):
     var hop:=path[j].distance_to(path[j-1])
     distance+=hop
     fits=fits and path[j].is_finite() and hop>.001 and hop<.28
   check(fits and distance<=FLOW.MAX_PIPE_LENGTH,"continuous far-mouth route fits actual flow buffer: section %d row %d (%d waypoints, %.2f m)"%[section,row,path.size(),distance])
   var correct:=true
   for index in range(section*6+row*3,section*6+row*3+3):
    var address:Vector2i=design.columns.get(index,Vector2i(-1,-1))
    var mouth:Vector3=pipe.nozzle(address.x,address.y)
    if not mouth.is_finite():
     correct=false
     continue
    var bed:Vector2=Layout.plot_center(index)+land.buildings.horizontal(Layout.field_building(section))
    var world_mouth:=land.to_global(anchor+mouth)
    var ground:Vector3=land.plot_position(index)
    var soil:=land.to_global(ground+Vector3.UP*float(land.garden.surface_height(0.,0.)))
    var expected_mouth:=Vector2(bed.x,bed.y+(PIPE_LAYOUT.ROW_OFFSET if row==0 else -PIPE_LAYOUT.ROW_OFFSET))
    var local_mouth:=land.to_local(world_mouth)
    var under_mouth:=false
    for p:Vector3 in path:
     if Vector2(p.x,p.z).is_equal_approx(Vector2(mouth.x,mouth.z)) and absf(p.y-mouth.y)<.20:
      under_mouth=true
      break
    correct=correct and address.x==row and under_mouth and Vector2(local_mouth.x,local_mouth.z).is_equal_approx(expected_mouth) and Vector2(ground.x,ground.z).is_equal_approx(bed) and world_mouth.distance_to(soil)<FLOW.MAX_REACH
   check(correct,"three physical mouths terminate at their authored world bed centers: section %d row %d"%[section,row])
  pipe.free()

func _run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 farm.construction.data()["levels"]["fields"]=2
 farm.coins=500
 farm.weather="sun"
 for i in 6:
  farm.plots[i].merge({"crop":"carrot","progress":.28,"watered":false,"moisture":0.,"reserve":farm.cultivation.RESERVE_EMPTY},true)
 farm.plots[1]["moisture"]=96.
 var game:Node3D=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 var land:=game.world as Node3D
 var helpers:=land.garden.get_node("FarmAutomationWorld") as Node3D
 for section in 2:check(farm.set_automation_option(section,"water",true),"deployed real water setting for section "+str(section))
 await frames()
 var south:Node3D=helpers.worker(1,"water")
 check(is_instance_valid(helpers.worker(0,"water")) and is_instance_valid(south) and helpers.irrigation_pipe(0)==null,"without pipes both sections retain their legacy cart")
 check(farm.build_irrigation(0),"paid installed pipe on first plot section")
 await frames()
 var pipe:Node3D=helpers.irrigation_pipe(0)
 if not check(is_instance_valid(pipe) and helpers.worker(0,"water")==null and helpers.worker(1,"water")==south and helpers.irrigation_pipe(1)==null,"replaces only fitted field's cart"):
  quit(1)
  return
 var north:Node3D=helpers.irrigation_flow(0,0)
 var second:Node3D=helpers.irrigation_flow(0,1)
 if not check(is_instance_valid(north) and is_instance_valid(second) and pipe.find_children("*","CollisionObject3D",true,false).is_empty(),"two bounded row players and no walking collider"):
  quit(1)
  return
 var handle:Vector3=helpers.irrigation_valve_position(0)
 var toward:=handle+Vector3(-.12,1.15,1.)
 var contact:Dictionary=helpers.irrigation_valve_trace(toward,toward.direction_to(handle),toward)
 check(contact.get("section",-1)==0 and contact.point.is_equal_approx(handle) and contact.distance<toward.distance_to(handle),"shape contact and the visible valve center are returned for nearest-hit ordering")
 check(helpers.irrigation_valve_hit(toward,toward.direction_to(handle),toward+Vector3.BACK*4)==-1 and helpers.irrigation_valve_hit(toward,toward.direction_to(handle),Vector3.INF)==0,"first-person interaction has range; orbit can aim at the geometry")
 check(helpers.irrigation_valve_hit(toward,handle.direction_to(toward),toward)==-1 and helpers.irrigation_valve_hit(toward,Vector3.ZERO,toward)==-1,"valid direction required; no hit behind the player")
 check(helpers.irrigation_valve_position(1)==Vector3.INF,"uninstalled plot has no valve hit target")
 var below_horizontal:=true
 var seen_horizontal:=false
 var below_vertical:Dictionary={}
 var road_z:float=helpers.service_lane_z(0)
 var routes:=preload("res://scripts/farm_field_routes.gd")
 var crosses:=routes.column_crossings(Layout,0)
 # Survey the complete authored road width, not old world-x literals from
 # the rectangular plot (11.2/13.6). Every sample must retain the old depth.
 var half:float=routes.WIDTH*.5
 for local:Vector3 in pipe.flow_path(1,2):
  var point:Vector3=land.to_local(pipe.to_global(local))-land.buildings.displacement(Layout.field_building(0))
  var roof:float=land.height_at(point.x,point.z)
  if absf(point.z-road_z)<half:
   seen_horizontal=true
   below_horizontal=below_horizontal and point.y<roof-.09
  for x:float in crosses:
   if absf(point.x-x)<half:
    below_vertical[x]=bool(below_vertical.get(x,true)) and point.y<roof-.09
 var buried:=seen_horizontal and below_horizontal
 for x:float in crosses:buried=buried and bool(below_vertical.get(x,false))
 check(buried,"continuous pipes bury each physical walking-lane crossing over its full current width")
 check(not bool(pipe.get_meta("valve_open",true)) and not north.is_playing() and not second.is_playing(),"installed closed valve is silent and inert")
 farm.automation.tick(INTERVAL)
 await frames()
 check(not pipe.has_meta("last_work_indices") and float(farm.plots[0].moisture)==0.,"closed line launches no presentation or water mutation")
 check(farm.set_irrigation_valve(0,true),"explicit persisted valve opening")
 await frames()
 check(bool(pipe.get_meta("valve_open",false)) and not north.is_playing() and not second.is_playing(),"opening raises the handle only; no speculative jet")
 farm.automation.tick(INTERVAL)
 await frames()
 check(pipe.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([0,2]) and north.is_playing() and not second.is_playing(),"one active row with already-wet middle bed omitted")
 var centers:Array[Vector3]=north.get("_centers")
 var nozzles:Array[Vector3]=north.get("_nozzles")
 var exact:=centers.size()==2 and nozzles.size()==2
 if exact:
  for i in 2:
   var n:=i*2
   var desired:Vector2=Layout.plot_center(n)+land.buildings.horizontal(Layout.field_building(0))
   var wetted:=north.to_global(centers[i])
   var outlet:=north.to_global(nozzles[i])
   exact=exact and Vector2(wetted.x,wetted.z).is_equal_approx(desired) and outlet.is_equal_approx(pipe.to_global(pipe.nozzle(0,2-n))) and wetted.distance_to(outlet)<1.
 check(exact,"each authorized tile has its own close exact mouth, never crossing neighboring tile")
 var before:Dictionary=farm.plots[0].duplicate(true)
 check(farm.set_irrigation_valve(0,false),"committed close while cosmetic replay is visible")
 await frames()
 check(not north.is_playing() and not second.is_playing() and farm.plots[0]==before,"close clears all replay without undoing durable water")
 for i in 4:helpers.sync()
 check(helpers.irrigation_pipe(0)==pipe and helpers.worker(1,"water")==south,"state refresh does not recreate pipes or duplicate other workers")
 survey_authored_map(land,helpers)
 print("FARM_IRRIGATION_WORLD_RESULT ",_checks-_failures,"/",_checks)
 quit(1 if _failures else 0)
