extends "res://tests/casino_staff_lift.gd"
## Verify a real approach, a clean collision boundary and a limited wall treatment.
## The same script accepts an absolute path on K29, so both builds walk the same route.
func test_tour() -> bool:
	var previous := "--k29-baseline" in OS.get_cmdline_user_args()
	farm.muted=true
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walk to actual street entrance"):return false
	await invoke_world()
	var eye:=visit.view as Camera3D
	var wall:=visit.set_piece.get_node_or_null("RetroArcadeFloor1/ArcadeFitOutCollision/WestReceiptRegister") as CollisionShape3D
	if not verify((wall==null)==previous,"expected test branch and first-floor fitout"):return false
	for end:Vector2 in [Vector2(0.,6.4),Vector2(-4.8,4.45)]:
		if not verify(await leg(end),"walk natural aisle to cashier "+str(end)):return false
	eye.look_at(Vector3(-8.88,1.55,1.44),Vector3.UP)
	await settle()
	await record_frame("register-approach",true)
	var uv:=eye.unproject_position(Vector3(-14.46,1.9,1.34))
	if not verify(not eye.is_position_behind(Vector3(-14.46,1.9,1.34)) and Rect2(Vector2.ZERO,Vector2(visit.room.size)).has_point(uv),"west plaster and clerk share shipping approach view"):return false
	print("WALL_REG_APPROACH projected=",uv," eye=",eye.global_position)
	if not verify(await leg(Vector2(-8.80,2.9)) and visit._target()=="cashier","cashier still first from usual aisle"):return false
	if not verify(await leg(Vector2(-8.80,4.8)) and await leg(Vector2(-12.3,4.8)) and await leg(Vector2(-12.1,1.88)),"player approaches register by west side of desk"):return false
	eye.look_at(Vector3(-14.55,1.89,1.34),Vector3.UP)
	await settle()
	await record_frame("register-detail",true)
	if not previous:
		var shape:=wall.shape as BoxShape3D
		if not verify(shape!=null and not wall.disabled and wall.position.x+shape.size.x/2 < -14.36 and wall.position.y-shape.size.y/2>.85,"no floor base: shallow hung cabinet within 45cm of west wall"):return false
		var start:=Vector3(-12.9,1.89,1.34)
		var query:=PhysicsRayQueryParameters3D.create(start,Vector3(-15.4,1.89,1.34))
		var hit:=eye.get_world_3d().direct_space_state.intersect_ray(query)
		if not verify(not hit.is_empty() and hit.collider==wall.get_parent(),"first solid contact is the register at its surface"):return false
		var idx:int=hit.collider.shape_find_owner(hit.shape)
		if not verify(hit.collider.shape_owner_get_owner(idx)==wall and absf(hit.position.x-(wall.position.x+shape.size.x/2))<.008,"rendered rack has an exact attached collision surface"):return false
		var down:=PhysicsRayQueryParameters3D.create(Vector3(-13.90,2.70,1.34),Vector3(-13.90,-.2,1.34))
		var ground:=eye.get_world_3d().direct_space_state.intersect_ray(down)
		if not verify(not ground.is_empty() and ground.position.y<.09,"open floor continues to the foot of the register"):return false
	return verify(visit.floor_index==1 and not visit.screen.is_open() and visit.screen._history.is_empty(),"set dressing never opens a game or adds a receipt")
