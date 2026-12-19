extends SceneTree
## Run with --headless --script res://tests/farm_irrigation_regulator.gd
## -- --test --save-dir=<new empty directory>.
const Pipes:=preload("res://scripts/farm_irrigation_pipes.gd")
const Custom:=preload("res://scripts/farm_pipe_network_scene.gd")
const Grid:=preload("res://scripts/farm_pipe_grid.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
var passed:=0
var failed:=0

func _initialize() -> void:
	print("REGULATOR_PID ",OS.get_process_id())
	create_timer(30.).timeout.connect(func():quit(90))
	call_deferred("_run")

func check(ok:bool,why:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(why)

func _check_hardware(pipe:Node3D) -> void:
	var gate:=pipe.get_node("GateValve") as Node3D
	var valve_at:Vector3=pipe.valve_target()
	check(pipe.get_node_or_null("PressureDistribution")==null,"base keeps original silhouette")
	pipe.set_automation_level(2)
	var cabinet:=pipe.get_node("PressureDistribution") as Node3D
	var needle:=cabinet.get_node("PressureGauge/Needle") as Node3D
	check(cabinet.position==gate.position and pipe.valve_target()==valve_at,"retrofit stays on valve without moving hit target")
	var copper:=cabinet.get_node("CopperChannels") as MeshInstance3D
	check(copper.get_aabb().grow(.002).has_point(Vector3.ZERO),"channel begins at physical feed")
	var ceramic:=cabinet.get_node("GlazedCeramicFilters") as MeshInstance3D
	check(ceramic.get_aabb().size.z>.24 and ceramic.get_aabb().size.x<.08,"two separated slim ceramic filters")
	for mesh:MeshInstance3D in cabinet.find_children("*","MeshInstance3D",true,false):
		var bound:=AABB()
		var local:Transform3D=cabinet.global_transform.affine_inverse()*mesh.global_transform
		for corner in 8:
			var point:=local*mesh.get_aabb().get_endpoint(corner)
			if corner==0:bound=AABB(point,Vector3.ZERO)
			else:bound=bound.expand(point)
		check(bound.end.x<.239 and bound.position.x>-.061 and bound.end.y<.54,"retrofit stays within existing apron envelope: %s %s"%[mesh.name,bound])
	check(cabinet.find_children("*","CollisionObject3D",true,false).is_empty() and not pipe.is_processing(),"pure geometry, no additional movement or idle tick")
	var closed:=needle.rotation.z
	pipe.set_valve_open(true)
	check(not is_equal_approx(closed,needle.rotation.z) and pipe.get_meta("valve_open"),"mechanical needle reflects valve open")
	pipe.set_automation_level(2)
	check(pipe.get_node("PressureDistribution")==cabinet,"idempotence preserves same hardware")
	pipe.set_valve_open(false)
	check(is_equal_approx(closed,needle.rotation.z),"needle returns to closed position")
	pipe.set_automation_level(1)
	check(pipe.get_node_or_null("PressureDistribution")==null,"base hides upgrade immediately")
	pipe.set_valve_open(true)
	pipe.set_automation_level(2)
	needle=pipe.get_node("PressureDistribution/PressureGauge/Needle")
	check(not is_equal_approx(closed,needle.rotation.z),"upgrade while open honors saved valve pose")

func _run() -> void:
	var farm:=root.get_node("Farm")
	var isolated:=Array(OS.get_cmdline_user_args()).any(func(a:String)->bool:return a.begins_with("--save-dir=") and a.length()>11)
	if not isolated or not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():
		quit(2)
		return
	var trunk:=PackedVector3Array([Vector3.ZERO,Vector3(.1,0,0),Vector3(.2,0,0),Vector3(.2,0,1)])
	var rows:Array[PackedVector3Array]=[PackedVector3Array([trunk[2],Vector3(.9,0,0)])]
	var mounts:Array[PackedVector3Array]=[PackedVector3Array([Vector3(.9,.22,0)])]
	var old:=Pipes.build(trunk,rows,1,mounts)
	root.add_child(old)
	var preset_path:PackedVector3Array=old.flow_path(0,0)
	_check_hardware(old)
	check(old.flow_path(0,0)==preset_path,"old route unchanged")
	var world:Node3D=load("res://scripts/world_builder.gd").new()
	root.add_child(world)
	var state:={"source":"6:2","open":false,"pipes":["5:2","4:2","4:1","4:0","5:0"],"nozzles":["5:0"],"connected":["6:2","5:2","4:2","4:1","4:0","5:0"]}
	for section in Layout.FIELD_SECTIONS.size():
		var user:=Custom.new()
		root.add_child(user)
		user.assemble(world,section,state)
		var custom_path:=user.route_for(state.connected)
		_check_hardware(user)
		check(custom_path.size()>6 and user.route_for(state.connected)==custom_path,"custom route unchanged in section %s"%section)
		var origin:=Grid.rail(world,section,Grid.SOURCE)
		check(user.to_global(user.get_node("PressureDistribution").position).is_equal_approx(origin),"existing water source in section %s"%section)
	print("REGULATOR_RESULT ",passed,"/",passed+failed)
	quit(0 if failed==0 else 1)
