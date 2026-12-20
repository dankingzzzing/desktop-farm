extends "res://tests/casino_k26_space_review.gd"
## K27 matched walk: keep K26's real collision routes, six operating stations,
## three membership-controlled lift journeys, original camera and isolated wallet.
## --shots records the actual viewport, or the root window at an operating table.
var midpoint_seen: Dictionary = {}

func walk_to(x:float, z:float) -> bool:
	var n := int(visit.floor_index)
	if n>0 and is_equal_approx(x,0.) and is_equal_approx(z,6.4) and not midpoint_seen.has(n):
		if not await super.walk_to(0.,7.7): return false
		midpoint_seen[n]=true
		await frame_scene("f%d-middle"%n,Vector3(0.,1.15,-2.25))
	var ok:=await super.walk_to(x,z)
	if ok and n==1 and is_equal_approx(x,0.) and is_equal_approx(z,12.20):
		var world:World3D=visit.body.get_world_3d()
		var start:=Vector3(0.,0.,12.)
		var end:=Vector3(-9.,0.,3.)
		var side:=(end-start).normalized().cross(Vector3.UP)*.30
		var clear:=true
		for k:float in [-1.,0.,1.]:
			for h:float in [.16,1.05]:
				var offset:=Vector3.UP*h+side*k
				var query:=PhysicsRayQueryParameters3D.create(start+offset,end+offset,1,[visit.body.get_rid()])
				clear=world.direct_space_state.intersect_ray(query).is_empty() and clear
		ok=verify(clear,"F1 diagonal from foyer to real exchange counter clear at six calf/torso probes") and ok
	return ok

func lift_landing(level:int) -> bool:
	await physics_frame
	var body:CharacterBody3D=visit.body
	var eye:Camera3D=visit.view
	var at:=body.global_position
	var expected_yaw:=68. if Array(OS.get_cmdline_user_args()).has("--k27-depth") else 90.
	var expected_forward:=Vector3(-sin(deg_to_rad(expected_yaw)),0.,-cos(deg_to_rad(expected_yaw)))
	var heading:=-eye.global_basis.z
	var ok:=verify(visit.floor_index==level and at.x>8. and at.x<9. and at.z>9. and at.z<9.7 and visit._target()=="lift","unchanged upper lift landing F"+str(level))
	ok=verify(heading.dot(expected_forward)>.999,"native arrival heading "+str(expected_yaw)+" F"+str(level)) and ok
	var shape:=body.get_child(0) as CollisionShape3D
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape.shape
	query.transform=shape.global_transform
	query.exclude=[body.get_rid()]
	query.collision_mask=1
	var space:=body.get_world_3d().direct_space_state
	ok=verify(space.intersect_shape(query,1).is_empty(),"real capsule fits at upper door F"+str(level)) and ok
	# Horizontal clearance uses full capsule, not only an eye ray. Lift 1 cm above
	# the floor so resting floor contact cannot be mistaken for a forward obstacle.
	var above:=body.global_transform
	above.origin.y+=.01
	ok=verify(not body.test_move(above,heading.normalized(),null,.001),"first metre forward clear at actual exit heading F"+str(level)) and ok
	if ok:await frame_scene("f%d-arrival"%level,eye.global_position+heading*10.)
	return ok

func six_station(target:String) -> bool:
	var id:="f%d-%s"%[visit.floor_index,target]
	if not verify(visit._target()==target,"on-foot station approach "+id):return false
	visit._interact(visit._target())
	if not verify(visit._spatial_mode and visit._spatial_table_open() and visit._table_target==target and is_instance_valid(visit._world_actor),"in-world station active "+id):return false
	var panel:Node3D=visit._spatial_controls_for(target)
	var world:Node3D=visit._world_actor
	verify(panel!=null and panel.is_visible_in_tree() and world.is_visible_in_tree(),"shipping control model and table actor visible "+id)
	if native_shots:
		await record_frame(id+"-hud",true)
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit._table_view_active and not visit.screen.is_open(),"escape closes "+id)
