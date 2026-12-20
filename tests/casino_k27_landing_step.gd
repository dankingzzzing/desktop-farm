extends "res://tests/casino_k27_depth_review.gd"
## Short secondary photograph: move the real capsule 1 m along the shipping
## upper landing heading, rather than staging a better view or moving the spawn.
func _run() -> void:
	farm=root.get_node("Farm")
	var flags:=Array(OS.get_cmdline_user_args())
	if not farm.test_mode or not farm.save_dir.is_absolute_path() or not flags.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():quit(2);return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,800)
	native_shots=flags.has("--shots") and DisplayServer.get_name()!="headless"
	farm.muted=true
	var balance:=Vector2i(farm.coins,farm.casino_chips)
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	for n in [2,3]:
		# The full tour tests qualifying and travelling through the lift. This
		# bounded photographic fixture instantiates the shipping arrival directly.
		visit._switch_room(n,true)
		await physics_frame
		await physics_frame
		var b:CharacterBody3D=visit.body
		var camera:Camera3D=visit.view
		var heading:Vector3=-camera.global_basis.z
		var pose:=b.global_position
		verify(absf(rad_to_deg(b.rotation.y)-68.)<.01 and (pose-visit.LIFT_LANDING).length()<.03,"original upper lift 68 degree position F"+str(n))
		# leg() accepts a real on-foot stopping tolerance; request an extra 0.04m
		# to bring completed travel close to 1m without teleport or camera edits.
		var end:=Vector2(pose.x,pose.z)+Vector2(heading.x,heading.z).normalized()*1.04
		if not verify(await leg(end),"walk forward from upper lift F"+str(n)):break
		var actual:=Vector2(b.position.x-pose.x,b.position.z-pose.z).length()
		verify(actual>.96 and actual<1.05 and heading.dot(-camera.global_basis.z)>.999,"actual one metre without reframing F"+str(n))
		await frame_scene("f%d-after-step"%n,camera.global_position+heading*10.)
		# Aiming a ray at the table top is a supplemental physical witness; the
		# actual screenshots also show non-colliding scenery that a ray could miss.
		var target:=Vector3(0.,1.05,-1.05)
		var ray:=PhysicsRayQueryParameters3D.create(camera.global_position,target,1,[b.get_rid()])
		var hit:=b.get_world_3d().direct_space_state.intersect_ray(ray)
		var distance:=0. if hit.is_empty() else camera.global_position.distance_to(hit.position)
		var name_hit:=""
		if not hit.is_empty():
			var ob:=hit.collider as CollisionObject3D
			var node:=ob.shape_owner_get_owner(ob.shape_find_owner(int(hit.shape))) as Node
			name_hit=str(node.name) if node else str(ob.name)
		var px:=camera.unproject_position(target)/Vector2(visit.room.size)
		verify(name_hit=="Table" and Rect2(0.,0.,1.,1.).has_point(px),"after one metre the main table is visible in frame with no solid in front F"+str(n))
		print("K27_EXIT_STEP floor=",n," metres=",actual," position=",b.global_position," target_px_normalized=",px," first_hit_metres=",distance," first_hit=",name_hit)
	verify(balance==Vector2i(farm.coins,farm.casino_chips),"no wallet mutation")
	visit._leave()
	for i in 6:await process_frame
	print("K27_EXIT_STEP_RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))
