extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(62.).timeout.connect(func():quit(9))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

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
 var meshes:=world.find_children("RoadEdgePebbles*","MultiMeshInstance3D",true,false)
 check(meshes.size()==6,"road stones still batch 3 shared shapes for ranch and 3 for moving garden")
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
 check(world.path_curves.size()==Layout.road_sections().size(),"the real route network is unchanged")
 for p in [Vector2(-.5,7.8),Vector2(-.5,.9),Vector2(2.8,-6.35),Vector2(7.95,-.70)]:
  check(world._path_mask.has(Vector2i(floori(p.x/.16),floori(p.y/.16))),"unchanged intersection and walking center "+str(p))
 print("ORGANIC_ROAD ",checks-failures,"/",checks," stones=",total," pockets=",accent," garden=",garden_points," main=",lane_points," occupied_lanes=",covered_road_sections.size()," outside_shoulder=",outliers)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
