extends SceneTree
## Real CC0 skin + real modifier callbacks; headless only, no player run/save.
const Guests := preload("res://scripts/casino_guests.gd")
var checks := 0
var failed := 0
var observed := {}

func _initialize() -> void:
	print("K27_GUEST_PID ",OS.get_process_id())
	call_deferred("_run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(description)

func _capture(key: String, skel: Skeleton3D) -> void:
	var bones := {}
	for j in skel.get_bone_count():
		bones[skel.get_bone_name(j)] = skel.get_bone_global_pose(j)
	observed[key] = bones

func _sample(cast: Node, elapsed: float) -> Array:
	observed.clear()
	cast.advance_attention(elapsed)
	for guest in cast.get_children():
		var look := guest.find_child("DestinationGlance",true,false) as SkeletonModifier3D
		if look == null:continue
		var skel := look.get_skeleton()
		look.modification_processed.connect(_capture.bind(String(guest.name),skel),CONNECT_ONE_SHOT)
		# The explicit manual skeleton tick uses the production modifier chain,
		# and the signal captures the real output BEFORE Godot restores Idle.
		skel.advance(.016)
	await process_frame
	await process_frame
	return [observed.get("JuniorAttendant",{}),observed.get("HouseGuest",{})]

func _run() -> void:
	var farm := root.get_node("Farm")
	if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir):
		quit(2);return
	farm.set_process(false)
	for level in range(1,4):
		var cast := Guests.new()
		cast.build(level)
		root.add_child(cast)
		cast.set_process(false)
		cast.rotation.y = .37 # exercise model-frame conversion in a rotated room
		var roots: Array[Transform3D] = []
		var hulls: Array[Transform3D] = []
		for i in 2:
			var a := cast.get_child(i) as Node3D
			var hull := a.get_node("OffAisleFootprint") as StaticBody3D
			var anim := a.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
			check(a.position == Guests.MARKS[level-1][i] and absf(angle_difference(a.rotation.y,deg_to_rad(Guests.BEARINGS[level-1][i]))) < .0001,
				"old approach coordinates/yaw F%d/%d"%[level,i])
			check(a.get_meta("role") == Guests.ROLES[level-1][i] and hull.get_child(0) is CollisionShape3D,
				"same speaking role and collision F%d/%d"%[level,i])
			check(a.find_children("*","MeshInstance3D",true,false).size()>0 and anim.is_playing(),"native mesh and living Idle")
			roots.append(a.global_transform)
			hulls.append(hull.global_transform)
			anim.speed_scale=0.0
			anim.seek(.27,true)
		var rest: Array = await _sample(cast,0.0)
		var ask: Array = await _sample(cast,1.55)
		var show: Array = await _sample(cast,4.81)
		var settle: Array = await _sample(cast,6.0)
		for i in 2:
			var a := cast.get_child(i) as Node3D
			var hull := a.get_node("OffAisleFootprint") as StaticBody3D
			check(not rest[i].is_empty() and not ask[i].is_empty() and not show[i].is_empty() and not settle[i].is_empty(),
				"rendered skin admits before/attend/guide/settle samples F%d/%d"%[level,i])
			if rest[i].is_empty() or ask[i].is_empty() or show[i].is_empty() or settle[i].is_empty():continue
			var neutral: Transform3D = rest[i]["Head"]
			var early: Transform3D = ask[i]["Head"]
			var peak: Transform3D = show[i]["Head"]
			var later: Transform3D = settle[i]["Head"]
			var early_turn := neutral.basis.get_rotation_quaternion().angle_to(early.basis.get_rotation_quaternion())
			var peak_turn := neutral.basis.get_rotation_quaternion().angle_to(peak.basis.get_rotation_quaternion())
			print("K27_POSE floor=",level," actor=",a.name," early_deg=",rad_to_deg(early_turn)," guided_deg=",rad_to_deg(peak_turn))
			check((early_turn>.15 if i==0 else early_turn<.005),"asynchronous first gesture F%d/%d"%[level,i])
			check(peak_turn>.11 and peak_turn<1.0 and neutral.origin.distance_to(peak.origin)<.004,
				"articulated bounded head on planted neck F%d/%d"%[level,i])
			var model := a.get_node("CharacterModel") as Node3D
			var skel := a.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
			var home := model.global_basis.z.normalized()
			var delta_in_rig := peak.basis*neutral.basis.inverse()
			var after := (skel.global_basis*delta_in_rig*skel.global_basis.inverse()*home).normalized()
			var actual_eye := skel.to_global(neutral.origin)
			var toward := (cast.to_global(Guests.LANDMARKS[level-1])-actual_eye).normalized()
			check(after.angle_to(toward)+.10 < home.angle_to(toward),
				"actual skinned head turns TOWARDS the floor landmark F%d/%d"%[level,i])
			check(neutral.is_equal_approx(later),"natural unmodified neutral on long hold F%d/%d"%[level,i])
			var anchors := [&"Body",&"Foot.L",&"Tail2"]
			for key in anchors:
				if rest[i].has(key):
					var fixed: Transform3D=rest[i][key]
					check(fixed.is_equal_approx(show[i][key]),"actual non-head skin stays planted: "+String(key))
			check(a.global_transform.is_equal_approx(roots[i]) and hull.global_transform.is_equal_approx(hulls[i]),
				"neither role root nor physical footprint moves F%d/%d"%[level,i])
		cast.queue_free()
		await process_frame
	print("K27_GUEST_CHECKS ",checks-failed,"/",checks)
	quit(1 if failed else 0)
