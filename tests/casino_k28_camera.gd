extends "res://tests/casino_staff_lift.gd"
## Headless geometry regression, not a substitute for walking the native input route.
## Both entry paths use real table colliders. A synthetic ceiling probes a rejected lift.
const EXPECTED := [[1.83,1.78],[1.83,1.81],[1.86,1.80]]

func _initialize() -> void:
	print("K28_CAMERA_PID ",OS.get_process_id())
	create_timer(90.).timeout.connect(func():quit(90))
	call_deferred("_camera_suite")

func _at_station(level:int, station:String, compact:bool) -> void:
	var lane:=int(station=="secondary")
	var station_id:="%dF/%s/%s"%[level,station,"compact" if compact else "normal"]
	var expected:float=EXPECTED[level-1][lane]
	var body:CharacterBody3D=visit.body
	var cam:Camera3D=visit.view
	body.position=Vector3(6.5,.02,-1.25) if lane else Vector3(0,.02,2.50)
	body.rotation=Vector3.ZERO
	cam.rotation=Vector3.ZERO
	await physics_frame
	var body_before:=body.transform
	var camera_before:=cam.transform
	var aperture:=cam.fov
	var cash:int=farm.casino_chips
	var rng_before:int=visit._rng.state
	var cfg:Dictionary=visit._station_config(station)
	var controls:Node3D=visit._spatial_controls_for(station)
	var target:Vector3=controls.call("control_target",cfg.commit)
	visit._interact(visit._target())
	verify(visit._table_target==station and visit._spatial_mode and absf(cam.position.y-expected)<.01,"nearby entry raises eye "+station_id)
	var uv:=cam.unproject_position(target)/Vector2(visit.room.size)
	verify(not cam.is_position_behind(target) and uv.x>.03 and uv.x<.97 and uv.y>.04 and uv.y<.92,"commit on screen "+station_id+" "+str(uv))
	verify(is_equal_approx(cam.fov,aperture) and body.transform.is_equal_approx(body_before),"body and FOV stable "+station_id)
	visit.handle_input(key_down(KEY_ESCAPE))
	verify(cam.transform.is_equal_approx(camera_before),"nearby exit restores exact frame "+station_id)
	cam.look_at(target)
	var aimed_before:=cam.transform
	var hit:Dictionary=visit._station_control_hit(controls,cfg.tag,visit.STATION_PICK_LAYER,visit.STATION_CONTROL_REACH)
	if not verify(not hit.is_empty() and str(hit.collider.get_meta(cfg.tag,""))==str(cfg.commit),"actual cold control contact "+station_id):return
	visit._table(station,hit)
	var after:Dictionary=visit._station_control_hit(controls,cfg.tag,visit.STATION_PICK_LAYER,visit.STATION_CONTROL_REACH)
	verify(absf(cam.position.y-expected)<.011 and after.get("collider")==hit.collider,"cold pose raises eye and pins exactly same control "+station_id)
	verify(visit._spatial_choice.is_empty() and body.transform.is_equal_approx(body_before) and is_equal_approx(aperture,cam.fov) and cash==farm.casino_chips and rng_before==visit._rng.state,"no guess, body move, wager, or RNG "+station_id)
	print("K28_EYE ",station_id," walking=",camera_before.origin.y," active=",cam.position.y," commit_uv=",uv)
	visit.handle_input(key_down(KEY_ESCAPE))
	verify(cam.transform.is_equal_approx(aimed_before),"cold exit restores exact frame "+station_id)
	if level==1 and lane==0 and compact:
		var beam:=StaticBody3D.new()
		var collision:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(.47,.05,.47)
		collision.shape=box
		beam.add_child(collision)
		visit.room.add_child(beam)
		beam.global_position=cam.global_position+Vector3.UP*.28
		await physics_frame
		visit._table(station,hit)
		verify(absf(cam.position.y-camera_before.origin.y)<.001 and visit._looked_spatial_action(station)==str(cfg.commit),"overhead solid rejects eye lift without stealing cold button")
		visit.handle_input(key_down(KEY_ESCAPE))
		beam.queue_free()
		await physics_frame

func _camera_suite() -> void:
	farm=root.get_node("Farm")
	var args:=Array(OS.get_cmdline_user_args())
	if not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or farm.save_dir==OS.get_user_data_dir() or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		push_error("Fresh isolated --test --save-dir required");quit(2);return
	farm.muted=true
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	root.mode=Window.MODE_WINDOWED
	for n in [1,2,3]:
		visit._switch_room(n)
		await physics_frame
		await physics_frame
		for narrow:bool in [false,true]:
			root.size=Vector2i(900,600) if narrow else Vector2i(1280,800)
			await process_frame
			for station:String in ["table","secondary"]:
				await _at_station(n,station,narrow)
	visit._leave();visit=null
	for i in 7:await process_frame
	print("K28_CAMERA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
