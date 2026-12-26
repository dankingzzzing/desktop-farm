extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
const Roads=preload("res://scripts/road_clearance.gd")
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

func field_edge(field:Dictionary,p:Vector2)->float:
 var b:Vector4=field.bounds
 var img:Image=field.image
 var coord:Vector2=(p-Vector2(b.x,b.y))/Vector2(b.z,b.w)
 if coord.x<0. or coord.y<0. or coord.x>1. or coord.y>1.:return .5
 coord*=Vector2(img.get_size());coord-=Vector2.ONE*.5
 var x:=clampi(floori(coord.x),0,img.get_width()-2)
 var y:=clampi(floori(coord.y),0,img.get_height()-2)
 var t:=Vector2(clampf(coord.x-x,0.,1.),clampf(coord.y-y,0.,1.))
 var low:=lerpf(img.get_pixel(x,y).r,img.get_pixel(x+1,y).r,t.x)
 var high:=lerpf(img.get_pixel(x,y+1).r,img.get_pixel(x+1,y+1).r,t.x)
 return lerpf(low,high,t.y)-.5

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 var game: Node3D=load("res://scenes/main.tscn").instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 var world: Node3D=game.world
 var raster:Dictionary=world._public_road_field
 # Measure the shipping sampled field, not only the logical path width.
 # Lines avoid cross-streets and tolerate the irregular signed dirt edge.
 for transect in [[Vector2(Layout.MAIN_ROAD[0].x,3.7),Vector2.RIGHT,Layout.ROAD_WIDTH],[Vector2(-4.,Layout.CROSS_ROAD[0].y),Vector2.DOWN,Layout.CROSS_ROAD_WIDTH],[Vector2(6.60,Layout.REAR_LANE[0].y),Vector2.DOWN,Layout.REAR_LANE_WIDTH],[Vector2(Layout.GARDEN_ROAD[0].x,3.95),Vector2.RIGHT,Layout.GARDEN_ROAD_WIDTH]]:
  var measured:=0.
  for sample in range(-150,151):
   var at:Vector2=transect[0]+transect[1]*(.01*sample)
   if field_edge(raster,at)<0.:measured+=.01
  check(absf(measured-float(transect[2]))<.11,"runtime road skin matches its widened travel band: "+str(measured))
 # The west end now intersects the farmhouse ring. Check connectivity separately.
 for step in 20:
  var along:Vector2=Layout.REAR_LANE[0].lerp(Layout.REAR_LANE[1],float(step)/19.)
  check(field_edge(raster,along)<0.,"rear lane connects the ring to the garden")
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
 var placements: Array=world._road_verge_instances()
 var count_in_batches:=0
 for mesh in meshes:count_in_batches+=mesh.multimesh.instance_count
 for band in placements.size():
  for group in placements[band]:
   for instance: Transform3D in group:
    total+=1
    var p: Vector3=instance.origin
    var xz:=Vector2(p.x,p.z)
    var d:float=Roads.edge_for(xz,Layout.road_sections(false,false))
    check(Roads.all_edge(xz)>=.025,"authored pebble is outside every active travel band")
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
 check(garden_points==0,"widened private field aisles deliberately contain no loose gravel batches")
 check(lane_points>4 and covered_road_sections.size()<23,"the main lane retains broad gaps")
 check(world._verge_pocket(Vector2(.31,4.43))>.98 and world._verge_pocket(Vector2(-.5,6.75))<.06,"accent and deliberately quiet positions stay distinct")
 var authoritative:=Layout.road_sections(true,world.pickup_uses_street)
 check(world.path_curves.size()==authoritative.size(),"the rendered public route network matches the current authored network")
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
 var field_raster:Dictionary=world._field_road_field
 var width:=0.
 # Sample the actual current row lane, perpendicular to the crop row and
 # away from the intersecting column lanes. Retain the original tolerance.
 var routes=preload("res://scripts/farm_field_routes.gd")
 var center:=Vector2(Layout.plot_center(0).x,routes.lane_z(Layout,0))
 for sample in range(-110,111):
  if field_edge(field_raster,center+Vector2.DOWN*.01*sample)<0.:width+=.01
 check(absf(width-Layout.FIELD_LANE_WIDTH)<.11,"actual GPU source field establishes the widened picking aisle")
 print("ORGANIC_ROAD ",checks-failures,"/",checks," stones=",total," pockets=",accent," garden=",garden_points," main=",lane_points," occupied_lanes=",covered_road_sections.size()," outside_shoulder=",outliers)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
