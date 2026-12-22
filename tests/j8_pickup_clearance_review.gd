extends "res://tests/lapidary_street_native.gd"
## Independent dry clearance survey. No vehicle/input is simulated by moving a farmer.
## Sample production pickup hulls on the actual default road and analytic collision set.


func _initialize()->void:
 print("J82_SWEEP_PID ",OS.get_process_id())
 create_timer(140.).timeout.connect(func():quit(90))
 call_deferred("run")
func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.minute=760.;farm.weather="sun";farm.weather_mode="sun"
 for i in [1,2,3,4]:
  if not checked(farm.lapidary.workshop_upgrade(i),"real upgrade"):quit(4);return
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;truck=game.world.pickup_model
 await settle(3)
 var net:Node3D=game.world.service_roads
 if not checked(net.installed,"default road installed"):quit(5);return
 var path:Array[Vector2]=net.loop_points(80)
 var samples:Array[Vector2]=[];var tangents:Array[Vector2]=[]
 for i in path.size()-1:
  var f:Vector2=path[i];var t:Vector2=path[i+1];var dir:=f.direction_to(t)
  var n:=ceili(f.distance_to(t)/.16)
  for j in n:
   samples.append(f.lerp(t,float(j)/n));tangents.append(dir)
 var hull:RefCounted=truck.contact.get_script().new(truck)
 var probes:=0
 for tier in [0,1,2,3]:
  hull.configure(tier,2,2)
  var worst:=-INF;var blocked:=0;var first:Vector2;var offroad:=0
  for i in samples.size():
   var centre:=samples[i];var dir:=tangents[i];var right:=Vector2(-dir.y,dir.x)
   for b:AABB in hull.boxes:
    for x in [b.position.x,0.,b.end.x]:
     for z in [b.position.z,b.get_center().z,b.end.z]:
      var sample:Vector2=centre+right*float(x)+dir*float(z)
      var edge:float=net.edge(sample);worst=maxf(worst,edge);probes+=1
      if edge>0.:offroad+=1
      # A distant prior point prevents spawn-inside permissiveness for static solids.
      # Uses player's extra radius .245m as a positive margin; excludes parked truck itself.
      if not field._clear(sample,sample+Vector2(0,55),game.world.walk_height_at(sample.x,sample.y)+.075,true):
       if blocked==0:first=sample
       blocked+=1
  print("J82_HULL tier=",tier," poses=",samples.size()," rim_clearance_m=", -worst," offroad=",offroad," blocked=",blocked," first_blocker_xz=",first)
  check(offroad==0,"all sampled production hull points stay on pavement for tier "+str(tier))
  check(blocked==0,"obstacle clearance and farmer-radius margin for tier "+str(tier))
 print("RESULT J82_SWEEP ",checks-failures,"/",checks," probes=",probes," (geometric envelope; not player driving)")
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
