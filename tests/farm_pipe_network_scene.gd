extends SceneTree
## Subterranean walks, authentic valve, bends/couplers and isolated dead pipes
## are checked without opening a game window or editing a saved farm.
const Actor := preload("res://scripts/farm_pipe_network_scene.gd")
const Flow := preload("res://scripts/farm_irrigation_flow.gd")
const Grid := preload("res://scripts/farm_pipe_grid.gd")
const Graph := preload("res://scripts/farm_pipe_network.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
var checks:=0
var fails:=0

class Offsets extends RefCounted:
	func displacement(_building) -> Vector3:return Vector3(4.3,.55,-2.1)

class Terrain extends Node3D:
	var buildings:=Offsets.new()
	func height_at(x:float,z:float)->float:return sin(x*.19)*.06+z*.004

func expect(ok:bool,why:String) -> void:
	checks+=1
	if not ok:
		fails+=1
		push_error(why)

func _initialize() -> void:
	print("FARM_PIPE_NETWORK_SCENE_PID ",OS.get_process_id())
	call_deferred("_run")

func _run() -> void:
	var world:=Terrain.new()
	root.add_child(world)
	world.position=Vector3(14.,1.5,5.)
	var pipes:=["6:1","6:0","5:0","6:3","5:2","4:2","3:2","4:1","1:4","0:4"]
	var heads:=["5:0","1:4"]
	var graph:=Graph.topology(0,pipes,heads)
	graph.merge({"source":Graph.SOURCE,"pipes":pipes,"nozzles":heads,"open":false})
	var actor:=Actor.new()
	world.add_child(actor)
	actor.global_transform=Transform3D(Basis.IDENTITY,Grid.point(world,0,Grid.SOURCE))
	actor.assemble(world,0,graph)
	expect(actor.get_meta("authored_cells").size()==11,"source plus exactly ten author-chosen cells")
	expect(actor.get_meta("edge_count")==9 and actor.get_meta("elbow_count")==1,"dry network and service branches use the intended number of segments and one bend")
	for name:String in ["VerdigrisTube","DryTube","ServiceCap","CompressionRings","CastJunctions","CastElbows","GlazedNozzleCollar"]:
		expect(actor.has_node("PlayerLaidHardware/"+name),"has separate merged mesh for "+name)
	expect(actor.find_children("*","CollisionObject3D",true,false).is_empty(),"world hardware never blocks walking")
	expect(actor.get_node("GateValve").get_meta("uses_cc0_body"),"existing licensed cast handwheel model is actually mounted")
	expect(not actor.is_processing(),"closed static line has no per-frame work")
	var wheel:=actor.get_node("GateValve/Handwheel") as Node3D
	var closed_y:=wheel.position.y
	actor.set_valve_open(true)
	expect(wheel.position.y>closed_y and actor.valve_hit_half_extents().y>.20,"open source lifts its stem without changing hit box")
	var route:=actor.route_for(graph.paths[2])
	var start:=Grid.rail(world,0,Grid.SOURCE)
	var mouth:=Grid.nozzle(world,0,Vector2i(5,0))
	expect(route.size()>10 and actor.to_global(route[0]).distance_to(start)<.001 and actor.to_global(route[-1]).distance_to(mouth)<.001,"route starts at source, ends at the physical nozzle after following terrain")
	var corner:=actor.to_local(Grid.rail(world,0,Vector2i(6,0)))
	var nearest:=INF
	var biggest:=0.
	for i in route.size():
		nearest=minf(nearest,route[i].distance_to(corner))
		if i:biggest=maxf(biggest,route[i].distance_to(route[i-1]))
	expect(nearest>.020 and nearest<.055,"flow bends around the fitting rather than through its square corner")
	expect(biggest<.25,"no diagonal jumps through internal corners")
	expect(actor.route_for(["6:2","5:0"]).is_empty() and actor.route_for(["0:4","1:4"]).is_empty() and not graph.paths.has(3),"disconnected or diagonal route is never visualized")
	var replay:=Flow.new()
	actor.add_child(replay)
	var points:Array[Vector3]=[]
	for p:Vector3 in route:points.append(actor.to_global(p))
	var landing:=mouth+Vector3(0,-.20,.64)
	expect(replay.present_laid_water(points,mouth,landing) and replay.target_points().size()==1,"only the exact connected lip releases a single jet")
	expect(not replay.present_laid_water(points,mouth+Vector3.LEFT,.5*mouth+.5*landing),"a different lip cannot reuse this path")
	replay.cancel()
	expect(not replay.is_playing() and not replay.is_processing() and replay.target_points().is_empty(),"closure has no lingering droplets")
	world.free()
	await process_frame
	print("FARM_PIPE_NETWORK_SCENE_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
