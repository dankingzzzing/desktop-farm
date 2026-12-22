extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
 print("ORGANIC_ROAD_PID ",OS.get_process_id())
 create_timer(62.).timeout.connect(func():quit(9))
 call_deferred("run")

func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 return ok

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 var game: Node3D=load("res://scenes/main.tscn").instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 var world: Node3D=game.world
 var distance_map:=preload("res://assets/terrain/road_distance.png").get_image()
 # Measure the shipping sampled field, not only the logical path width.
 # Lines avoid cross-streets and tolerate the irregular signed dirt edge.
 for transect in [[Vector2(-.5,6.8),Vector2.RIGHT,Layout.ROAD_WIDTH],[Vector2(4.,.9),Vector2.DOWN,Layout.CROSS_ROAD_WIDTH],[Vector2(5.,-6.35),Vector2.DOWN,Layout.REAR_LANE_WIDTH],[Vector2(7.95,3.9),Vector2.RIGHT,Layout.GARDEN_ROAD_WIDTH]]:
  var measured:=0.
  for sample in range(-150,151):
   var at:Vector2=transect[0]+transect[1]*(.01*sample)
   var uv:Vector2=(at-Vector2(-16.5,-13.2))/Vector2(33.,26.4)
   if distance_map.get_pixelv(Vector2i(uv*Vector2(distance_map.get_size()))).r<.5:measured+=.01
  check(absf(measured-float(transect[2]))<.11,"imported road skin matches its widened travel band: "+str(measured))
 var meshes:=world.find_children("RoadEdgePebbles*","MultiMeshInstance3D",true,false)
 check(meshes.size()==6,"road stones still batch 3 shared shapes for ranch and 3 for moving garden")
 var full_shapes: Dictionary={}
 var attached:=0
 for node:MultiMeshInstance3D in meshes:
  var mesh:=node.multimesh.mesh as ArrayMesh
  if not check(mesh!=null and mesh.get_surface_count()==1,"each actual batch uses a single bevelled mesh"):continue
  var arrays:Array=mesh.surface_get_arrays(0)
  var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  var box:=mesh.get_aabb()
  var volumes:=box.size
  check(vertices.size()==61 and indices.size()==324,"five real bevel rings instead of a tinted decal")
  check(box.position.y<-.025 and box.end.y>.070 and volumes.y<.17 and maxf(volumes.x,volumes.z)<.38,"buried collar and low rounded shoulder silhouette")
  check(node.find_children("*","CollisionObject3D",true,false).is_empty() and node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shoulder art adds no physical obstacle or new shadow caster")
  full_shapes[mesh.resource_name]=mesh
  attached+=int(node.get_meta("ranch_building","")=="farm")
 check(full_shapes.size()==3 and attached==3,"three physical silhouettes and three garden-owned batches")
 if full_shapes.has("Baked clay pebble") and full_shapes.has("Rounded creek stone"):
  var clay:PackedVector3Array=full_shapes["Baked clay pebble"].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var creek:PackedVector3Array=full_shapes["Rounded creek stone"].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  check(not clay.is_empty() and not creek.is_empty() and clay!=creek,"bevelled art is actual geometry variation not palette alone")
 var close_shoulder:=0
 var total:=0
 var accent:=0
 var outliers:=0
 var garden_points:=0
 var lane_points:=0
 var covered_road_sections: Dictionary={}
 # Read transforms before they are submitted to RenderingServer: its headless
 # dummy can report each instance as identity while still retaining counts.
 var placements: Array=world._road_verge_instances(distance_map)
 var count_in_batches:=0
 for mesh in meshes:count_in_batches+=mesh.multimesh.instance_count
 for band in placements.size():
  for group in placements[band]:
   for instance: Transform3D in group:
    total+=1
    var p: Vector3=instance.origin
    var xz:=Vector2(p.x,p.z)
    var uv:=(xz-Vector2(-16.5,-13.2))/Vector2(33.,26.4)
    var ix:=clampi(int(uv.x*distance_map.get_width()),0,distance_map.get_width()-1)
    var iz:=clampi(int(uv.y*distance_map.get_height()),0,distance_map.get_height()-1)
    var d: float=(distance_map.get_pixel(ix,iz).r-.5)*.8
    if d<-.026 or d>.252:outliers+=1
    if d<=.145:close_shoulder+=1
    if world._verge_pocket(xz)>.18:accent+=1
    if band==1:garden_points+=1
    if absf(xz.x+.5)<1.30 and xz.y>0.0 and xz.y<11.6:
     lane_points+=1
     covered_road_sections[Vector2i(1 if xz.x>-.5 else -1,floori(xz.y/.70))]=true
 check(count_in_batches==total,"the renderer uses all and only the sampled placements")
 check(total>=32 and total<=185,"enough visual pebbles but never a full continuous border")
 check(outliers==0,"every rock base stays on the dirt shoulder, not in the walking line or pasture")
 check(close_shoulder>total*.44,"the gravel still belongs to the road")
 check(accent>=total*.26,"placed pockets account for a substantial portion of accents")
 check(garden_points>0 and garden_points<total,"field stones still follow their original movable building group")
 check(lane_points>4 and covered_road_sections.size()<23,"the main lane retains broad gaps")
 check(world._verge_pocket(Vector2(.31,4.43))>.98 and world._verge_pocket(Vector2(-.5,6.75))<.06,"accent and deliberately quiet positions stay distinct")
 var authoritative:=Layout.road_sections()
 check(world.path_curves.size()==authoritative.size(),"the real route network is unchanged")
 for i in mini(world.path_curves.size(),authoritative.size()):
  var original:Array=authoritative[i][0]
  var curve:Curve3D=world.path_curves[i].curve
  var width:float=world.path_curves[i].width
  check(is_equal_approx(width,float(authoritative[i][1])) and curve.get_point_count()==original.size(),"real route width and point count stay authored")
  for k in mini(curve.get_point_count(),original.size()):
   var original_point:Vector2=original[k]
   check(curve.get_point_position(k).is_equal_approx(Vector3(original_point.x,0.,original_point.y)),"route centre did not move")
 for p in [Vector2(-.5,7.8),Vector2(-.5,.9),Vector2(2.8,-6.35),Vector2(7.95,-.70)]:
  check(world._path_mask.has(Vector2i(floori(p.x/.16),floori(p.y/.16))),"unchanged intersection and walking center "+str(p))
 print("ORGANIC_ROAD ",checks-failures,"/",checks," stones=",total," pockets=",accent," garden=",garden_points," main=",lane_points," occupied_lanes=",covered_road_sections.size()," outside_shoulder=",outliers)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
