extends "res://tests/lapidary_street_native.gd"
## Compare actual weather receiver geometry to actual drip-edge positions through upgrades.
func _initialize()->void:
 create_timer(110.).timeout.connect(func():quit(90));call_deferred("run")
func mesh_distance(p:Vector3,t:PackedVector3Array)->float:
 var nearest:=INF
 for i in range(0,t.size(),3):
  var a:=t[i];var b:=t[i+1];var c:=t[i+2]
  nearest=minf(nearest,p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,a,b)))
  nearest=minf(nearest,p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,b,c)))
  nearest=minf(nearest,p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,c,a)))
 return sqrt(nearest)
func run()->void:
 farm=root.get_node("Farm");var d:String=farm.save_dir
 if not farm.test_mode or not d.is_absolute_path() or d==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+d) or not DirAccess.get_files_at(d).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.coins=1500;farm.weather="rain";farm.weather_mode="rain"
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var hall:Node3D=game.world.lapidary_workshop
 var fx=game.weather_fx
 for tier in range(1,6):
  if tier>1:
   if not checked(farm.lapidary.workshop_upgrade(tier-1),"real paid tier"):quit(4);return
   game.world.update_state();await settle(3)
  for i in 12:fx.tick(.1)
  var roof:Node3D=hall.architecture
  var triangles:=PackedVector3Array()
  for child in roof.find_children("*","MeshInstance3D",true,false):
   if not child.get_meta("weather_roof",false):continue
   var geo:MeshInstance3D=child
   var fac:=geo.mesh.get_faces()
   for v in fac:triangles.append(geo.global_transform*v)
  check(triangles.size()>0,"actual tagged roof geometry exists tier "+str(tier))
  var seams:=0;var worst:=0.
  for edge in fx.roof_drips.edges:
   if edge.role!="j8_lapidary":continue
   seams+=1;check(edge.anchor==roof and is_instance_valid(edge.anchor),"edge reference refreshed at tier "+str(tier))
   var a:Vector3=edge.anchor.to_global(edge.local_a);var b:Vector3=edge.anchor.to_global(edge.local_b)
   for i in 9:
    var p:Vector3=a.lerp(b,float(i)/8.)
    worst=maxf(worst,mesh_distance(p,triangles))
  print("J85_SPOUT tier=",tier," edges=",seams," max_m_to_actual_roof_edge=",snappedf(worst,.0001))
  check(seams>0 and worst<.12,"every sampled eave emission is within 12cm of actual roof geometry")
 print("RESULT J85_RUNOFF ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
