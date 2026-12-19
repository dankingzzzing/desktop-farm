extends "res://tests/casino_fitout_walk.gd"
## Real floor rigs, real presentation metadata; never creates a wager or mutates Farm.
const ART := preload("res://scripts/casino_art.gd")

func _initialize() -> void:
	print("CASINO_STAFF_ATTENTION_PID ", OS.get_process_id())
	call_deferred("_run")

func _run() -> void:
	var safe := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir=") and not arg.trim_prefix("--save-dir=").is_empty():safe=true
	if not safe or not "--test" in OS.get_cmdline_user_args():quit(2);return
	var art := ART.new()
	root.add_child(art)
	for n in range(1,4):
		var floor_node := art.build_floor(n)
		art.add_child(floor_node)
		await physics_frame
		await physics_frame
		var cast := floor_node.get_node("CasinoStaff")
		var desks := [floor_node.get_node("CasinoLiveTable"),floor_node.get_node("CasinoLiveSecondary")]
		for i in 2:
			var desk: Node3D=desks[i]
			var own: Node
			var other: Node
			for actor in cast.get_children():
				var station: String=actor.get_meta("station","")
				if station=="table" or station=="secondary":
					if (station=="table")==(i==0):own=actor.get_node("RoleMotion")
					else: other=actor.get_node("RoleMotion")
			if not verify(is_instance_valid(own) and is_instance_valid(other),"both real station workers F%d desk%d"%[n,i]):continue
			var cap: Node3D=own.get_parent().find_child("MotionCrown",true,false)
			var worker:=own.get_parent() as Node3D
			var initial_actor: Transform3D=worker.global_transform
			verify(own._surface_is_near,"work surface is within the actual station and in front")
			var eye:=worker.global_position+Vector3.UP*1.45
			var task_top:=desk.global_position+Vector3.UP*.22
			# Layer 7 is a pick target, not a wall that blocks the worker's view.
			var ray:=PhysicsRayQueryParameters3D.create(eye,task_top,1)
			var own_body:=worker.get_node("StaffFootprint") as StaticBody3D
			ray.exclude=[own_body.get_rid()]
			var hit:=worker.get_world_3d().direct_space_state.intersect_ray(ray)
			verify(hit.is_empty(),"floor does not block actual worker-to-table sightline F%d desk%d"%[n,i])
			desk.set_meta("replay_progress",.3)
			desk.set_meta("recorded_play",false)
			own.advance_pose(.15)
			verify(own._attention==0.,"free observation does not mimic a recorded round")
			var before: Basis=cap.basis.orthonormalized()
			desk.set_meta("recorded_play",true)
			own.advance_pose(.15)
			other.advance_pose(.15)
			verify(own._attention==1. and other._attention==0.,"only matching nearby body watches its own live world table")
			var shift:=before.get_rotation_quaternion().angle_to(cap.basis.orthonormalized().get_rotation_quaternion())
			verify(shift>.035 and own.get_parent().global_transform.is_equal_approx(initial_actor),"visible crown turns; planted roots do not move")
			desk.set_meta("replay_progress",1.)
			own.advance_pose(.11)
			verify(own._attention>0. and own._attention<1.,"on settle gaze eases back")
			own.advance_pose(.3)
			verify(own._attention==0.,"finished round never loops attention")
			own.set_motion_enabled(false)
			desk.set_meta("replay_progress",.45)
			own.advance_pose(.2)
			verify(own._attention==0.,"disabled motion remains neutral")
			desk.set_meta("replay_progress",1.)
			own.set_motion_enabled(true)
			# A future remodel/reassigned station must not connect from across a room.
			worker.position+=Vector3(0.,0.,15.)
			own._bind_work_surface()
			desk.set_meta("replay_progress",.3)
			own.cue()
			own.advance_pose(.2)
			verify(not own._surface_is_near and own._attention==0. and own._cue_age<0.,"distant staff cannot respond remotely")
			worker.global_transform=initial_actor
			own._bind_work_surface()
			desk.set_meta("replay_progress",1.)
		for actor in cast.get_children():
			var motion:=actor.get_node_or_null("RoleMotion")
			if motion==null or not motion.CONTACT_PHASE.has(actor.get_meta("role","")):continue
			var beats: Array[int]=[0]
			motion.work_contact.connect(func():beats[0]+=1)
			var threshold:=float(motion.CONTACT_PHASE[actor.get_meta("role")])*float(motion._period)
			motion._clock=threshold-.04
			motion.advance_pose(.08)
			motion.advance_pose(.04)
			verify(beats[0]==1,"exactly one foley contact per idle-work pose F%d"%n)
			motion._clock=threshold-.04
			motion.cue()
			motion.advance_pose(.08)
			verify(beats[0]==1,"station greeting has no idle contact")
		floor_node.free()
	art.free()
	print("CASINO_STAFF_ATTENTION ",checks-failures,"/",checks)
	quit(1 if failures else 0)
