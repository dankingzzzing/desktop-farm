extends "res://tests/casino_staff_lift.gd"
## Actual visitor-eye captures. Only the capsule route and gaze are scripted.
## A/B/A hides one palm for one rendered frame. It is never hidden in the saved photo.
var flags: Array
var old := false
var seen_roles := {}
var witnesses := {}
var game: Node
var min_readable := 24

func _initialize() -> void:
	print("K29_VISUAL_PID ",OS.get_process_id())
	create_timer(141.).timeout.connect(func():quit(90))
	call_deferred("_run")

func walk_mark(x: float, z: float) -> bool:
	return verify(await leg(Vector2(x,z)),"F%d corridor to (%.2f, %.2f)"%[visit.floor_index,x,z])

func tap(key:Key) -> void:
	var down:=key_down(key)
	root.push_input(down,true)
	var up:=down.duplicate() as InputEventKey
	up.pressed=false
	root.push_input(up,true)

func marked_photo(id:String) -> void:
	if not "--shots" in flags:return
	var cam:Camera3D=visit.view
	print("K29_EYE ",id," origin=",cam.global_position," toward=",-cam.global_basis.z," fov=",cam.fov)
	await record_frame(id,false)

func rgbdiff(a:Color,b:Color) -> float:
	return maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))

func isolate(palm:MeshInstance3D) -> int:
	var cam:Camera3D=visit.view
	if palm==null or palm.mesh==null or not palm.is_visible_in_tree():return -1
	var vp:SubViewport=visit.room
	var bounds:=Rect2()
	var seeded:=false
	for i in 8:
		var p:=palm.to_global(palm.get_aabb().get_endpoint(i))
		if cam.is_position_behind(p):continue
		var pixel:=cam.unproject_position(p)
		if not seeded:bounds=Rect2(pixel,Vector2.ZERO);seeded=true
		else:bounds=bounds.expand(pixel)
	if not seeded:return 0
	var sample:=Rect2i(bounds.grow(2.).intersection(Rect2(Vector2.ZERO,Vector2(vp.size))))
	if not sample.has_area():return 0
	# Freeze the scene before the three exposures. The same camera, outfits, tool
	# and table stay present in all frames. Only the tested hand is toggled.
	var was_paused:=paused
	paused=true
	for _i in 2:await RenderingServer.frame_post_draw
	var a:=vp.get_texture().get_image()
	palm.hide()
	for _i in 2:await RenderingServer.frame_post_draw
	var b:=vp.get_texture().get_image()
	palm.show()
	for _i in 2:await RenderingServer.frame_post_draw
	var c:=vp.get_texture().get_image()
	paused=was_paused
	var pixels:=0
	for y in range(sample.position.y,sample.end.y):
		for x in range(sample.position.x,sample.end.x):
			var ab:=rgbdiff(a.get_pixel(x,y),b.get_pixel(x,y))
			if ab>.045 and rgbdiff(a.get_pixel(x,y),c.get_pixel(x,y))<ab*.35:pixels+=1
	return pixels

func staff_shot(n:int,role:String,frame:String) -> void:
	var cast:Node=visit.set_piece.get_node("CasinoStaff")
	var actor:Node3D
	for item in cast.get_children():
		if item.get_meta("role","")==role:actor=item;break
	if not verify(actor!=null,"shipping actor exists "+role):return
	var motion:Node=actor.get_node("RoleMotion")
	var base:Transform3D=actor.transform
	# Hold a known production-rest pose for matched K28/K29. This changes
	# presentation for the photographs only, not the walk camera or interaction.
	motion.set_motion_enabled(false)
	cast._process(0.)
	var eye:Camera3D=visit.view
	eye.look_at(actor.global_position+Vector3.UP*(1.33 if role in ["dice_dealer","croupier","cashier"] else 1.04),Vector3.UP)
	await settle()
	await marked_photo(frame)
	seen_roles[role]=true
	for side:String in ["MotionLeft","MotionRight"]:
		var part:=actor.get_node_or_null(side+"/TaskPalm") as MeshInstance3D
		if old and part==null:continue
		if not verify(part!=null and part.get_world_3d()==eye.get_world_3d(),role+" shipping wrist mesh "+side):continue
		var amount:=await isolate(part)
		var key:=role+"/"+side
		witnesses[key]=maxi(int(witnesses.get(key,0)),amount)
		print("K29_HAND ",frame," ",role," ",side," stable_pixels=",amount," size=",visit.room.size)
	verify(actor.transform.is_equal_approx(base),role+" presentation did not move real worker's feet")
	motion.set_motion_enabled(true)

func tour(n:int) -> bool:
	if n>1 and not verify(await from_lift_through_foyer(),"leaves actual upper lift corridor"):return false
	if not await walk_mark(0.,11.9):return false
	visit.view.look_at(Vector3(-1.4,1.35,-2.),Vector3.UP)
	await marked_photo("f%d-entry"%n)
	if not await walk_mark(0.,6.4):return false
	if n==1:
		if not await walk_mark(-4.8,4.45) or not await walk_mark(-8.74,2.86):return false
		await staff_shot(n,"cashier","f1-cashier")
		if not await walk_mark(-4.8,4.45):return false
	elif n==2:
		if not await walk_mark(-2.65,6.35):return false
		await staff_shot(n,"usher","f2-usher")
	else:
		if not await walk_mark(-4.75,2.96) or not await walk_mark(-5.57,-2.79):return false
		await staff_shot(n,"curator","f3-curator")
		if not await walk_mark(-5.57,-1.08) or not await walk_mark(-3.50,-1.08):return false
		await staff_shot(n,"curator","f3-curator-front")
		if not await walk_mark(-5.57,-1.08):return false
		if not await walk_mark(-4.75,2.96):return false
	if not await walk_mark(0.,6.4) or not await walk_mark(0.,2.50):return false
	var dealer:=str(["dice_dealer","card_dealer","croupier"][n-1])
	await staff_shot(n,dealer,"f%d-dealer"%n)
	if not verify(visit._target()=="table","real main table approach F%d"%n):return false
	if not await walk_mark(0.,5.50) or not await walk_mark(6.5,-1.25):return false
	var assistant:=str(["mechanic","tea_server","steward"][n-1])
	await staff_shot(n,assistant,"f%d-secondary"%n)
	# All main camera poses above use their actual visitor positions without
	# FOV changes. This second cue is an observation from the side of the desk.
	if n==1:
		if not await walk_mark(4.36,-1.12):return false
		await staff_shot(n,assistant,"f1-mechanic-quarter")
		if not await walk_mark(4.30,-4.95) or not await walk_mark(5.60,-5.04):return false
		await staff_shot(n,assistant,"f1-mechanic-service")
		if not await walk_mark(4.30,-4.95) or not await walk_mark(4.36,-1.12) or not await walk_mark(6.5,-1.25):return false
	else:
		if not await walk_mark(8.62,-1.45) or not await walk_mark(8.62,-4.18):return false
		await staff_shot(n,assistant,"f%d-secondary-side"%n)
		if not await walk_mark(8.62,-1.45) or not await walk_mark(6.5,-1.25):return false
	if not verify(visit._target()=="secondary","real cabinet reachable F%d"%n):return false
	var ctrls=visit._spatial_controls_for("secondary")
	visit.view.rotation.x=.48
	visit._capture(true);tap(KEY_E)
	await settle()
	if not verify(visit._spatial_mode and visit._table_target=="secondary","real E opens adjacent physical game F%d"%n):return false
	if n==1:
		for key:String in ["left","middle","right","stake","launch"]:
			visit.view.look_at(ctrls.control_target(key),Vector3.UP)
			await physics_frame
			verify(visit._looked_spatial_action("secondary")==key,"F1 dressed staff does not mask "+key+" hit ray")
	tap(KEY_ESCAPE)
	if not await walk_mark(0.,5.5) or not await walk_mark(0.,12.2) or not await walk_mark(8.1,12.2) or not await walk_mark(9.75,9.65):return false
	var dest:=n+1 if n<3 else 1
	if not verify(await face(dest),"clear normal lift button ray F%d"%n):return false
	tap(KEY_E)
	return verify(await await_floor(dest),"actual lift transfers to F%d"%dest)

func _run() -> void:
	flags=Array(OS.get_cmdline_user_args())
	old="--baseline" in flags
	farm=root.get_node("Farm")
	if not farm.test_mode or not farm.save_dir.is_absolute_path() or not flags.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty() or DisplayServer.get_name()=="headless":
		push_error("K29 native fixture requires empty explicit isolated test save");quit(2);return
	root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	farm.muted=false
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,0),"test visitor has card and no usable stake"):quit(2);return
	game._visit_casino();visit=game.casino_visit
	tap(KEY_ENTER);visit.set_physics_process(false)
	var ok:=await walk_mark(0.,7.60) and await walk_mark(0.,1.28)
	if ok:
		tap(KEY_E);await settle()
		ok=verify(visit.floor_index==1 and visit.body.position.z>12.8,"actual foyer from farm route")
	if ok:
		for n in [1,2,3]:
			if not await tour(n):ok=false;break
	verify(ok and seen_roles.size()==9 and walked>120.,"all nine real workstations reached across three floors")
	if not old:
		var live:=0
		for key:String in witnesses:
			if int(witnesses[key])>=min_readable:live+=1
		print("K29_HANDS_OBSERVED ",live,"/",witnesses.size()," detail=",witnesses)
		verify(witnesses.size()==18,"sampled every service worker hand individually")
		verify(live==18,"each hand separately contributes at least %d stable pixels at one or more reachable visitor stations"%min_readable)
	verify(farm.coins==100500 and farm.casino_chips==0 and visit.screen._history.is_empty(),"no wallet or round mutation")
	visit._leave();await settle()
	verify(game.casino_visit==null and game.hud.visible,"left by normal farm return")
	print("K29_CAST_RESULT ",checks-failures,"/",checks," walked=",snappedf(walked,.1)," baseline=",old)
	quit(1 if failures else 0)
