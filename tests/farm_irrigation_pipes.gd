extends SceneTree
## Run with --headless --script res://tests/farm_irrigation_pipes.gd
## -- --test --save-dir=<empty directory>. Tests only the presentation asset.
const Pipes:=preload("res://scripts/farm_irrigation_pipes.gd")
var checked:=0
var failed:=0

func _initialize() -> void:
	print("FARM_PIPES_PID ",OS.get_process_id())
	create_timer(12.).timeout.connect(func():quit(90))
	call_deferred("_run")

func check(ok: bool, line:String) -> void:
	checked+=1
	print("PIPE_", "OK " if ok else "FAIL ", line)
	if not ok:failed+=1

func _run() -> void:
	var farm:=root.get_node("Farm")
	var isolated:=Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--save-dir=") and a.length()>11)
	if not farm.test_mode or not isolated or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():
		quit(2)
		return
	var trunk:=PackedVector3Array([Vector3(0,.04,0),Vector3(1,.04,0),Vector3(2,.04,0),Vector3(2,.04,2)])
	var two_rows:Array[PackedVector3Array]=[
		PackedVector3Array([trunk[2],Vector3(3,.04,0),Vector3(4,.04,0),Vector3(5,.04,0)]),
		PackedVector3Array([trunk[3],Vector3(3,.04,2),Vector3(4,.04,2),Vector3(5,.04,2)]),
	]
	var mouths:Array[PackedVector3Array]=[
		PackedVector3Array([Vector3(3,.19,0),Vector3(4,.19,0),Vector3(5,.19,0)]),
		PackedVector3Array([Vector3(3,.19,2),Vector3(4,.19,2),Vector3(5,.19,2)]),
	]
	var actor:=Pipes.build(trunk,two_rows,1,mouths)
	root.add_child(actor)
	check(actor.get_node("GateValve").get_meta("uses_cc0_body",false),"installed valve uses original CC0 body")
	check(actor.get_node("GateValve/KernelGateBody").find_children("*","MeshInstance3D",true,false).size()>=5,"asset retains multi-part cast valve")
	check(actor.get_node("ConnectedPipes").get_child_count()>=3,"merged pipe/connector batches")
	check(actor.find_children("*","CollisionObject3D",true,false).is_empty() and not actor.is_processing(),"idle model has no collision or extra process")
	check((actor.get_node("ConnectedPipes/SupplyPipe") as MeshInstance3D).get_aabb().encloses(AABB(Vector3(0,.04,0),Vector3(1.98,0,1.98))),"supply mesh truly spans the complete route")
	var p:PackedVector3Array=actor.flow_path(1,2)
	check(p.size()==8 and p[0]==trunk[0] and p[3]==trunk[3] and p[4]==two_rows[1][1] and p[7]==mouths[1][2],"connected path to far authored nozzle, exact endpoints/turns")
	var q:PackedVector3Array=actor.flow_path(0,0)
	check(q.size()==5 and q[2]==trunk[2] and q[3]==two_rows[0][1] and q[4]==mouths[0][0],"partial branch prefix paths do not touch extra plots")
	check(actor.nozzle(1,2)==mouths[1][2] and actor.get_node("Nozzle1_2").position==mouths[1][2],"water origin agrees with physical nozzle")
	var wheel:=actor.get_node("GateValve/Handwheel") as Node3D
	var closed_y:=wheel.position.y
	var closed_angle:=wheel.rotation.y
	actor.set_valve_open(true)
	check(actor.get_meta("valve_open",false) and wheel.rotation.y!=closed_angle and wheel.position.y>closed_y+.06,"open state visibly raises and turns the actual wheel")
	check(actor.valve_target().is_equal_approx(trunk[1]+Vector3.UP*.344) and not actor.is_processing(),"valve target on author centerline, no idle work")
	actor.set_valve_open(false)
	check(is_equal_approx(wheel.position.y,closed_y) and is_equal_approx(wheel.rotation.y,closed_angle),"closed pose restores the knob")
	check(actor.nozzle(-1,2)==Vector3.INF and actor.flow_path(0,3).is_empty(),"invalid identifiers do not fake emitters")
	two_rows[1]=PackedVector3Array()
	var partial:=Pipes.build(trunk,two_rows,1,mouths)
	root.add_child(partial)
	check(partial.flow_path(1,0).is_empty() and partial.get_node_or_null("Manifold/Branch1Junction")==null,"locked row draws no fittings")
	print("PIPE_RESULT ",checked-failed,"/",checked)
	quit(0 if failed==0 else 1)
