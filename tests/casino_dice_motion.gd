extends "res://tests/casino_fitout_walk.gd"
## F1 motion is an observer of the real table presentation, not a settlement
## handler. Exercise the actual art, sockets and pips without a live save.
const ART := preload("res://scripts/casino_art.gd")

func _initialize() -> void:
	print("CASINO_DICE_MOTION_PID ",OS.get_process_id())
	call_deferred("_run")

func _angle(a: Basis,b: Basis) -> float:
	return rad_to_deg(a.orthonormalized().get_rotation_quaternion().angle_to(b.orthonormalized().get_rotation_quaternion()))

func _run() -> void:
	var safe:=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir=") and not arg.trim_prefix("--save-dir=").is_empty():safe=true
	if not safe or not "--test" in OS.get_cmdline_user_args():quit(2);return
	var art:=ART.new()
	root.add_child(art)
	var floor_node:=art.build_floor(1)
	art.add_child(floor_node)
	await physics_frame
	var cast:=floor_node.get_node("CasinoStaff")
	var worker:=cast.get_node("CrewDiceDealer") as Node3D
	var motion:=worker.get_node("RoleMotion")
	motion.set_process(false)
	var table:=floor_node.get_node("CasinoLiveTable")
	var side:=floor_node.get_node("CasinoLiveSecondary")
	var right:=worker.get_node("MotionRight") as Node3D
	var left:=worker.get_node("MotionLeft") as Node3D
	var socket:=right.get_node("WorkGripSocket") as Node3D
	var cup:=worker.get_node("WorkProp_dice_dealer") as Node3D
	var blocker:=worker.get_node("StaffFootprint") as StaticBody3D
	var root_start:=worker.global_transform
	var collider_start:=blocker.global_transform
	motion._clock=motion._period*.78
	motion.advance_pose(0.)
	var idle:=cup.basis
	var palm:=left.basis
	verify(motion._surface_is_near and motion._dice_cup==cup,"assigned actor owns the real dice cup and matching work surface")
	motion.cue()
	motion.advance_pose(motion.CUE_TIME*.5)
	verify(_angle(palm,left.basis)>12. and _angle(idle,cup.basis)<4.,"greeting opens the free hand without feigning a throw")
	motion.advance_pose(motion.CUE_TIME)
	var phase_clock:float=motion._period*.78
	motion._clock=phase_clock
	table.set_meta("recorded_play",false)
	table.set_meta("replay_progress",.16)
	side.set_meta("recorded_play",true)
	side.set_meta("replay_progress",.16)
	motion.advance_pose(.15)
	verify(motion._attention==0. and _angle(idle,cup.basis)<2.,"free observation and adjacent table never arm the cup")
	table.set_meta("recorded_play",true)
	for invalid:float in [1.,NAN,INF,-.3,1.3]:
		table.set_meta("replay_progress",invalid)
		motion.advance_pose(.15)
		verify(motion._attention==0.,"already-settled or invalid progress has no false start")
	var poses:Array[Basis]=[]
	for faces:Array in [[1,1],[6,6]]:
		motion.set_motion_enabled(false)
		motion.set_motion_enabled(true)
		motion.set_process(false)
		motion._clock=phase_clock
		table.present({"ok":true,"values":faces},.16)
		table.set_meta("replay_progress",.16)
		var pieces:Array=table._pieces
		var before_a:Transform3D=pieces[0].transform
		var before_b:Transform3D=pieces[1].transform
		motion.advance_pose(.15)
		cast._process(0.) # binding normally runs after the motion node
		verify(before_a.is_equal_approx(pieces[0].transform) and before_b.is_equal_approx(pieces[1].transform),"motion never writes either physical die")
		poses.append(cup.basis)
		verify(_angle(idle,cup.basis)>32. and motion._attention==1.,"committed replay visibly tilts the real cup")
		verify(cup.global_position.distance_to(socket.global_position)<.085,"tool stays attached to the working tip")
		table.set_meta("replay_progress",.89)
		motion.advance_pose(.15)
		verify(_angle(cup.basis,poses[-1])>28.,"cup draws aside as results settle")
		table.set_meta("replay_progress",1.)
		motion.advance_pose(.11)
		verify(motion._attention>0. and motion._attention<1.,"exit mid-replay blends instead of snapping")
		motion.advance_pose(.35)
		verify(motion._attention==0.,"finished receipt cannot replay the dealer on its own")
	verify(_angle(poses[0],poses[1])<.02,"opposite dice results have identical release timing and gesture")
	motion.set_motion_enabled(false)
	verify(_angle(cup.basis,motion._cup_rest_basis)<.02,"disabled motion restores the exact authored cup basis")
	verify(root_start.is_equal_approx(worker.global_transform) and collider_start.is_equal_approx(blocker.global_transform),"actor and collision remained planted")
	# Measure the end of real SceneTree frames: neither script is manually
	# ticked here, so a one-frame-late grip binding cannot pass.
	cast._process(0.)
	var offset:=cup.position-worker.to_local(socket.global_position)
	var still:=socket.global_position
	motion.set_motion_enabled(true)
	var error:=0.0
	var travel:=0.0
	for i in 34:
		table.set_meta("replay_progress",float(i)/30.0)
		await process_frame
		error=maxf(error,(cup.position-worker.to_local(socket.global_position)).distance_to(offset))
		travel=maxf(travel,socket.global_position.distance_to(still))
	verify(error<.0001 and travel>.065,"real frames keep the moving cup on its grip; max offset error %.7fm"%error)
	var nearby:=cast.get_node("CrewCashier/RoleMotion")
	verify(motion.process_priority<cast.process_priority and nearby.process_priority==0,"cup render ordering is explicit and other roles are unchanged")
	floor_node.free()
	art.free()
	print("CASINO_DICE_MOTION ",checks-failures,"/",checks)
	quit(1 if failures else 0)
