extends "res://tests/casino_k29_cast_native.gd"
## A normal visitor walks from the farm to the observatory display. Only the
## demonstrator's presentation clock is sampled. Nothing is wagered.
const HANDLE:=Vector3(0,0,-.05)
const TIP:=Vector3(-.071,.091,.28)

func _initialize() -> void:
	print("K30_CURATOR_PID ",OS.get_process_id())
	create_timer(115.).timeout.connect(func():quit(90))
	call_deferred("_run")

func _run() -> void:
	flags=Array(OS.get_cmdline_user_args())
	farm=root.get_node("Farm")
	if not farm.test_mode or not farm.save_dir.is_absolute_path() or not flags.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty() or DisplayServer.get_name()=="headless":
		push_error("K30 curator fixture requires an empty explicit isolated save and native renderer");quit(2);return
	root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
	change_scene_to_file("res://scenes/main.tscn");await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,0),"isolated observatory member, zero chips"):quit(2);return
	game._visit_casino();visit=game.casino_visit
	tap(KEY_ENTER);visit.set_physics_process(false)
	var ok:=await at_exhibit()
	if ok:ok=await probe_curator()
	verify(farm.coins==100500 and farm.casino_chips==0 and visit.screen._history.is_empty(),"visit never placed a stake or wrote a receipt")
	visit._leave();await settle()
	verify(game.casino_visit==null and game.hud.visible,"back at farm")
	print("K30_CURATOR_RESULT ",checks-failures,"/",checks," walked=",snappedf(walked,.1))
	quit(0 if ok and failures==0 else 1)

func at_exhibit() -> bool:
	if not await walk_mark(0.,7.60) or not await walk_mark(0.,1.28):return false
	tap(KEY_E);await settle()
	if not verify(visit.floor_index==1,"actual first-floor entrance"):return false
	if not await walk_mark(0.,12.) or not await leg(EYE_STOP) or not await face(3):return false
	tap(KEY_E)
	if not verify(await await_floor(3) and await from_lift_through_foyer(),"third-floor member key and foyer"):return false
	for dest:Vector2 in [Vector2(0.,6.4),Vector2(-4.75,2.96),Vector2(-5.57,-1.08),Vector2(-3.5,-1.08)]:
		if not await walk_mark(dest.x,dest.y):return false
	return true

func probe_curator() -> bool:
	var suite:=visit.set_piece as Node3D
	var staff:=suite.get_node("CasinoStaff")
	var actor:=staff.get_node("CrewCurator") as Node3D
	var motion:=actor.get_node("RoleMotion")
	var tool:=actor.get_node("WorkProp_curator") as MeshInstance3D
	var wrist:=actor.get_node("MotionRight/WorkGripSocket") as Node3D
	var heel:=actor.get_node("MotionRight/TaskPalm") as MeshInstance3D
	var exhibit:=suite.find_child("CollectionSextant",true,false) as MeshInstance3D
	if not verify(exhibit!=null and exhibit.is_visible_in_tree() and tool!=null and heel!=null,"real sextant, pointer and working palm share the room"):return false
	var player_cam:=visit.view as Camera3D
	var center:=exhibit.to_global(exhibit.get_aabb().get_center())
	player_cam.look_at((actor.global_position+Vector3.UP*1.22).lerp(center,.40),Vector3.UP)
	await settle()
	var planted:=actor.global_transform
	var fixed:=exhibit.global_transform
	# Model the palm/wood contact from the actual render triangles, not merely
	# coincident node origins. Use a local BVH without instantiating SceneTree.
	var bvh:=TriangleMesh.new()
	bvh.create_from_faces(tool.mesh.get_faces())
	var faces:=heel.mesh.get_faces()
	var instrument_bvh:=TriangleMesh.new()
	instrument_bvh.create_from_faces(exhibit.mesh.get_faces())
	var instrument_inv:=exhibit.global_transform.affine_inverse()
	motion.set_process(false)
	var orig_dot:=0.
	var orig_basis:=Basis.IDENTITY
	var held_basis:=Basis.IDENTITY
	var last_dir:=0.
	var min_clearance:=INF
	for s in 33:
		motion._clock=float(s)/32.*motion._period
		motion.advance_pose(0.)
		staff._process(0.)
		var handle3:=tool.to_global(HANDLE)
		var tip3:=tool.to_global(TIP)
		var direction:=(tip3-handle3).normalized()
		last_dir=direction.dot((center-tool.global_position).normalized())
		var rel:=tool.global_transform.affine_inverse()*heel.global_transform
		if not verify(prop_contacts(rel*faces,bvh),"working palm on pointer %d"%s):return false
		if not verify(instrument_bvh.intersect_segment(instrument_inv*handle3,instrument_inv*tip3).is_empty(),"shaft does not touch real instrument surface %d"%s):return false
		var dist_to_object:=tip3.distance_to(center)
		min_clearance=minf(min_clearance,dist_to_object)
		if not verify(tip3.y>1.01 and dist_to_object>.22,"pointer outside chart top and instrument centre %d"%s):return false
		if s==1:
			orig_dot=last_dir;orig_basis=tool.basis
			await record_frame("k30-curator-rest")
			if not await pointer_readable(tool,player_cam):return false
		if s==14:
			held_basis=tool.basis
			print("K30_CURATOR_DATA rest_dot=",orig_dot," show_dot=",last_dir," angle=",rad_to_deg(orig_basis.get_rotation_quaternion().angle_to(held_basis.get_rotation_quaternion()))," tip=",tip3," center=",center)
			await record_frame("k30-curator-show")
			if not await pointer_readable(tool,player_cam):return false
			if not "--k29-baseline" in flags:
				if not verify(last_dir>.995 and last_dir>orig_dot+.10,"brass point now aims along true instrument bearing"):return false
				if not verify(orig_basis.get_rotation_quaternion().angle_to(held_basis.get_rotation_quaternion())>.32,"bearing changes independently of forearm"):return false
			elif not verify(orig_basis.is_equal_approx(held_basis),"comparable K29 pointer remained rigid"):return false
		if s==16 and not "--k29-baseline" in flags:
			if not verify(tool.basis.get_rotation_quaternion().angle_to(held_basis.get_rotation_quaternion())<.015,"brief steady display hold"):return false
	verify(actor.global_transform.is_equal_approx(planted) and exhibit.global_transform.is_equal_approx(fixed),"worker stays planted and artifact stays fixed")
	motion.set_motion_enabled(false)
	verify(tool.basis.is_equal_approx(Basis.IDENTITY),"motion toggle restores authored pointer")
	print("K30_CURATOR_MIN_CENTER_DISTANCE ",min_clearance)
	return true

func pointer_readable(tool:MeshInstance3D,cam:Camera3D) -> bool:
	# A thin rod at a diagonal fills only a small fraction of its transformed
	# axis-aligned model bounds. Measure the rod's projected length and genuine
	# native-visible pixel count instead of the inherited solid-garment fill.
	var n:=await isolate(tool)
	var length:=cam.unproject_position(tool.to_global(HANDLE)).distance_to(cam.unproject_position(tool.to_global(TIP)))
	print("K30_CURATOR_VISIBLE ",n," pixels, projected length ",length)
	return verify(n>=80 and length>=18.,"slender pointer is visible in the unmodified first-person image")

func prop_contacts(v:PackedVector3Array,bvh:TriangleMesh) -> bool:
	for i in range(0,v.size(),3):
		for j in 3:
			if not bvh.intersect_segment(v[i+j],v[i+(j+1)%3]).is_empty():return true
	return false
