extends SceneTree
## With an empty isolated slot: --headless --script res://tests/farm_automation_machinery.gd
## -- --test --save-dir=<empty directory>. No farm work is dispatched.
const Machines:=preload("res://scripts/farm_automation_machinery.gd")
var failures:=0
var count:=0

func _initialize() -> void:
	print("MACHINERY_TEST_PID ",OS.get_process_id())
	create_timer(15.).timeout.connect(func():quit(90))
	call_deferred("_run")

func expect(ok:bool, cue:String) -> void:
	count+=1
	if ok:
		print("MACH_OK ",cue)
	else:
		failures+=1
		push_error(cue)

func latch_raised(machine: Node3D, expected: bool) -> bool:
	var latch:=machine.get_node("MachineryBody/StandbyLatch") as Node3D
	var paddle:=latch.get_node("StopPaddle") as Node3D
	var cross:=paddle.get_node("CarvedCross") as Node3D
	var pose_matches:=is_equal_approx(paddle.rotation.z,0.0 if expected else -PI*.5)
	return bool(latch.get_meta("blocked",false))==expected and cross.visible==expected and pose_matches

func _run() -> void:
	var farm:=root.get_node("Farm")
	var isolated:=Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--save-dir=") and a.length()>11)
	if not farm.test_mode or not isolated or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():
		push_error("Use -- --test --save-dir=<empty directory>")
		quit(2)
		return
	var water:=Machines.build("irrigation",Vector3.LEFT)
	var same:=Machines.build("irrigation",Vector3.LEFT)
	var harvest:=Machines.build("harvest",Vector3.LEFT)
	expect(Machines.build("invalid")==null,"unknown station cannot be mounted")
	root.add_child(water)
	root.add_child(same)
	root.add_child(harvest)
	expect(water.get_node("MachineryBody/SourceChassis").find_children("*","MeshInstance3D",true,false).size()>=8,"CC0 cart mesh")
	expect(same.get_node("MachineryBody/SourceChassis").find_children("*","MeshInstance3D",true,false).size()>=8,"CC0 repeat instance retains cart mesh")
	expect(harvest.get_node("MachineryBody/SourceChassis").find_children("*","MeshInstance3D",true,false).size()>=16,"CC0 combine mesh")
	var water_body:=water.get_node("MachineryBody") as Node3D
	var harvest_body:=harvest.get_node("MachineryBody") as Node3D
	expect((water_body.basis*Vector3.RIGHT).is_equal_approx(Vector3.LEFT),"parked facing plot")
	var water_fx:=water.get_node("WorkFx") as Node3D
	var haul_fx:=harvest.get_node("WorkFx") as Node3D
	var reel:=harvest_body.get_node("PickUpReel") as Node3D
	expect(water.position.is_zero_approx() and not water_fx.visible and not water.is_processing(),"no idle spray")
	expect(latch_raised(water,false) and latch_raised(harvest,false),
		"both parked machines stow the physical paddle")
	water.call("set_standby_blocked",true)
	expect(latch_raised(water,true) and latch_raised(harvest,false) and not water.is_processing() and not water_fx.visible,
		"physical blocked indication raises only its own paddle and starts no work")
	var points:Array[Vector3]=[Vector3(-1,0,0),Vector3(-3,0,0),Vector3(-3,0,0),Vector3(-5,0,0),Vector3(-20,0,0)]
	water.call("play",points)
	expect(water.get("_targets").size()==3 and water_fx.visible and water.is_processing(),"dedup and range cap")
	expect(latch_raised(water,false),"preexisting stop indication cannot obscure already accepted playback")
	water.call("set_standby_blocked",false)
	water.call("set_standby_blocked",true)
	expect(water.get("_targets").size()==3 and water.is_processing() and latch_raised(water,false),
		"mid-work block notification preserves the exact ongoing spray")
	water.call("_process",.31)
	expect((water_fx.get_node("Jet0") as MeshInstance3D).visible and water_body.position.is_zero_approx(),"spray leaves grounded cart stationary")
	water.call("_process",1.3)
	expect(not water_fx.visible and not water.is_processing(),"stops silently after the actual targets")
	expect(latch_raised(water,true),"on the first idle frame the previously requested block becomes visible")
	water.call("set_standby_blocked",false)
	expect(latch_raised(water,false) and not water.is_processing(),"cleared block folds the paddle silently")
	harvest.call("play",points)
	harvest.call("set_standby_blocked",true)
	harvest.call("_process",.44)
	expect(latch_raised(harvest,false) and harvest.is_processing(),"combine continues work with a requested block")
	expect(harvest_body.position.length()>.25 and reel.rotation.z!=0 and haul_fx.visible,"active header drives and collects")
	harvest.call("_process",4.0)
	expect(harvest_body.position.is_zero_approx() and is_zero_approx(reel.rotation.z) and not haul_fx.visible and not harvest.is_processing(),"harvester returns to its stall")
	expect(latch_raised(harvest,true),"combine shows its own block after docking")
	water.call("play",[] as Array[Vector3])
	expect(not water.is_processing(),"empty events are dark and idle")
	var beds:Array[Vector3]=[Vector3(-1,0,-1),Vector3(-3,0,1),Vector3(-5,0,-1)]
	harvest.call("play",beds,.3)
	var route:Array[Vector3]=harvest.get("_route")
	var tasks:Array[int]=harvest.get("_leg_targets")
	var from:=Vector3.ZERO
	var safe:=true
	var assigned:=0
	for i in route.size():
		var to:=route[i]
		if not is_equal_approx(to.x,from.x):
			safe=safe and is_equal_approx(to.z,.3) and is_equal_approx(from.z,.3)
		if tasks[i]>=0:
			assigned+=1
			var bed:=beds[tasks[i]]
			safe=safe and is_equal_approx(to.x,bed.x) and is_equal_approx(from.z,.3)
			safe=safe and absf(to.z-bed.z)<.40 and absf(to.z-bed.z)>.39
		from=to
	expect(safe and assigned==beds.size() and from.is_zero_approx(),"aisle-only travel with final visits to exact accepted beds, then return")
	harvest.call("stop")
	expect(harvest_body.position.is_zero_approx() and not haul_fx.visible and not harvest.is_processing(),"explicit stop interrupts without leftovers")
	print("MACHINERY_TEST_RESULT ",count-failures,"/",count)
	quit(0 if failures==0 else 1)
