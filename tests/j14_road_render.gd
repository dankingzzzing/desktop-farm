extends "res://tests/j13_paving_quality.gd"
## Native, fixed-camera J14 dry/rain and 384-cell stress fixture.
## Isolated save only. No profile change to the user's project or formal save.
var metrics:Dictionary={}
var fx:Node3D
var stress_cam:Camera3D
func _initialize()->void:
 create_timer(240.).timeout.connect(func():quit(90))
 call_deferred("run")

func climate(rain:bool)->void:
 farm.minute=1260. if rain else 760.
 farm.weather="rain" if rain else "sun"
 farm.weather_mode=farm.weather
 farm.paused=false
 for i in 72:
  game.world.tick(.1)
  fx.tick(1.)
 farm.changed.emit()
 await process_frame
 check(is_equal_approx(fx.wetness,1. if rain else 0.),"actual weather wetness "+str(rain))
 for i in 35:await process_frame

func scaled_patch(live:Dictionary)->Dictionary:
 var visited:Dictionary={}
 var all:Dictionary=live.duplicate()
 var frontier:Array[Vector2i]=[]
 for p:Vector2i in live:
  frontier.append(p)
  visited[p]=true
 var index:=0
 while index<frontier.size() and all.size()<384:
  var at:=frontier[index];index+=1
  for dir:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var next:=at+dir
   if visited.has(next):continue
   visited[next]=true
   if not farm.yard.road_error(next).is_empty():continue
   all[next]=["stone","bluestone","cobble"][posmod(next.x+next.y*2,3)]
   frontier.append(next)
   if all.size()==384:break
 var added:Dictionary={}
 for at:Vector2i in all:
  if not live.has(at):added[at]=all[at]
 return added

func quantiles(values:Array)->Array:
 values.sort()
 return [values[floori((values.size()-1)*.50)],values[floori((values.size()-1)*.95)]]

func measure(tag:String,show_roads:bool)->void:
 game.decorating.roads.visible=show_roads
 for i in 24:await process_frame
 var cpu:Array=[];var gpu:Array=[];var frame:Array=[];var calls:Array=[];var tris:Array=[]
 var rid:=root.get_viewport_rid()
 var then:=Time.get_ticks_usec()
 for i in 45:
  await process_frame
  var now:=Time.get_ticks_usec()
  cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
  gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
  frame.append((now-then)/1000.);then=now
  calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  tris.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 metrics[tag]={"gpu_ms_p50_p95":quantiles(gpu),"render_cpu_ms_p50_p95":quantiles(cpu),"frame_ms_p50_p95":quantiles(frame),"draws_p50_p95":quantiles(calls),"primitives_p50_p95":quantiles(tris),"samples":45}
 print("J14_MEASURE ",tag," ",JSON.stringify(metrics[tag]))
 check(gpu.max()>0. and cpu.max()>0.,"native renderer timings are reported "+tag)

func run()->void:
 print("J14_ROAD_PID ",OS.get_process_id())
 farm=root.get_node("Farm")
 if not farm.test_mode or not OS.get_cmdline_user_args().has("--save-dir="+farm.save_dir) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):quit(2);return
 if DisplayServer.get_name()=="headless":quit(6);return
 capture_dir=OS.get_environment("FARM_YARD_DIR")
 if not capture_dir.is_absolute_path():quit(7);return
 preload("res://tests/established_farm.gd").prepare(farm)
 for id in farm.construction.ORDER:farm.construction.data().levels[id]=farm.construction.max_level(id)
 farm.coins=15000;farm.minute=760.;farm.muted=true;farm.weather="sun";farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1280,800)
 Engine.max_fps=60
 fx=game.weather_fx
 studio=game.building_editor.yard
 _key(KEY_G);await process_frame
 studio.set_process(false)
 studio.find_child("RoadWidth1",true,false).pressed.emit()
 var anchor:=_board()
 check(anchor.x!=999,"real 5x5 legal board")
 if anchor.x==999:quit(4);return
 print("J14_ANCHOR ",anchor)
 studio.focus(Yard.center(anchor+Vector2i(2,2)),8.4);await process_frame
 _stroke_kind("stone",anchor,anchor+Vector2i(4,0))
 _stroke_kind("cobble",anchor+Vector2i(0,4),anchor+Vector2i(4,4))
 _stroke_kind("bluestone",anchor+Vector2i(2,0),anchor+Vector2i(2,4))
 _stroke_kind("bluestone",anchor+Vector2i(0,2),anchor+Vector2i(4,2))
 check(farm.yard.cells.size()==17,"actual G places 17 tiles")
 _key(KEY_G);await process_frame
 var field:Node3D=game.field_control
 if not field.active:game.toggle_field_mode()
 if not field.first_person.active:field.first_person.toggle()
 check(field.first_person.active,"actual first-person walk camera")
 var pos:=Yard.center(anchor+Vector2i(2,4))+Vector2(1.9,1.9)
 var goal:=Yard.center(anchor+Vector2i(2,2))
 field.position=Vector3(pos.x,field.floor_height(pos),pos.y)
 field.velocity=Vector2.ZERO;field.airborne=false;field.avatar.reset_feet()
 var d:=pos.direction_to(goal)
 game._camera_yaw=rad_to_deg(atan2(-d.x,-d.y));field.first_person.pitch=20.
 game.set_process(false)
 field.first_person.sync_camera()
 await climate(false)
 await _shot("01-sun-player")
 await climate(true)
 await _shot("02-rain-night-player")
 # Stress exercise uses the same actual purchased, checked production geometry.
 var live:Dictionary=farm.yard.cells.duplicate()
 var patch:=scaled_patch(live)
 check(patch.size()==367,"367 further real legal cells found")
 if patch.size()!=367:quit(8);return
 var start:=Time.get_ticks_usec()
 var sale:Dictionary=farm.yard.pave(patch)
 metrics["commit_ms"]=(Time.get_ticks_usec()-start)/1000.
 check(not sale.has("error") and farm.yard.cells.size()==384,"real purchase to 384 cell cap")
 if sale.has("error"):quit(9);return
 var min_at:=Vector2i(999,999);var max_at:=-min_at
 for at:Vector2i in farm.yard.cells:
  min_at=min_at.min(at);max_at=max_at.max(at)
 var centre:=Yard.center((min_at+max_at)/2)
 var extent:=maxi(max_at.x-min_at.x,max_at.y-min_at.y)*Yard.TILE
 stress_cam=Camera3D.new();game.world.add_child(stress_cam)
 stress_cam.cull_mask=game.world.camera.cull_mask;stress_cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 stress_cam.size=maxf(24.,extent*1.25+3.)
 var look:Vector3=game.world.walk_position(centre)
 stress_cam.look_at_from_position(look+Vector3(3.5,35.,9.),look);stress_cam.make_current()
 game.hud.root.hide()
 # A and B are taken alternately in the same run and repeated, measuring
 # total viewport rendering. Hidden road rendering changes no game state.
 RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
 metrics["resolution"]=str(root.get_texture().get_size())
 metrics["adapter"]=RenderingServer.get_video_adapter_name()
 metrics["road_range"]=str(min_at)+" to "+str(max_at)
 metrics["fixed_camera"]=str(stress_cam.global_transform)
 var clear_count:=0
 var edge_count:=0
 for bed:MeshInstance3D in game.decorating.roads.find_children("ConnectedRoadbed","MeshInstance3D",true,false):
  for s in bed.mesh.get_surface_count():
   var mat:ShaderMaterial=bed.mesh.surface_get_material(s)
   var arrays:Array=bed.mesh.surface_get_arrays(s)
   var count:int=arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not arrays[Mesh.ARRAY_INDEX].is_empty() else arrays[Mesh.ARRAY_VERTEX].size()/3
   if mat.shader.resource_path.ends_with("j14_roadbed_core.gdshader"):clear_count+=count
   else:edge_count+=count
 metrics["opaque_bed_triangles"]=clear_count
 metrics["alpha_bed_triangles"]=edge_count
 check(clear_count+edge_count==384*72,"same unmodified footprint/roadbed triangles after partition")
 if "--j14-upgraded" in OS.get_cmdline_user_args():
  check(clear_count>edge_count and edge_count>0,"actual large area uses opaque majority and narrow transparent fringe")
 print("J14_STRESS_META ",JSON.stringify(metrics))
 for raining in [true,false]:
  await climate(raining)
  for i in 2:
   var tag:="wet" if raining else "dry"
   if i==0:
    await measure(tag+"-visible-1",true)
    await measure(tag+"-hidden-1",false)
   else:
    await measure(tag+"-hidden-2",false)
    await measure(tag+"-visible-2",true)
  await _shot("03-384-wet" if raining else "04-384-dry")
 var spare:=Vector2i(999,999)
 for at:Vector2i in farm.yard.cells:
  for dir:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var next:=at+dir
   if not farm.yard.cells.has(next) and farm.yard.road_error(next).is_empty():spare=next;break
  if spare.x!=999:break
 var cap:Dictionary=farm.yard.quote({spare:"stone"}) if spare.x!=999 else {}
 check(spare.x!=999 and str(cap.get("error","")).contains("384"),"385th legal tile rejected by limit, not obstruction")
 var cash:int=farm.coins
 var all:Dictionary=farm.yard.cells.duplicate()
 check(farm.save_game() and farm.load_game(false) and farm.yard.cells==all and farm.coins==cash,"384 real roads and balance persist")
 var report:=FileAccess.open(capture_dir.path_join("measure.json"),FileAccess.WRITE)
 report.store_string(JSON.stringify(metrics,"  "));report.close()
 print("J14_ROAD_RESULT ",total-failed,"/",total)
 quit(int(failed!=0))
