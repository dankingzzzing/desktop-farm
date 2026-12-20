extends "res://tests/casino_staff_lift.gd"
## K29/K30 matched on the production visitor eye via existing exterior and lift.
## No real wallet is opened and the observer never starts a round.

func _initialize() -> void:
	print("K30_OBSERVATORY_PID ",OS.get_process_id())
	create_timer(100.).timeout.connect(func():quit(90))
	call_deferred("_run")

func test_tour() -> bool:
	var old:=Array(OS.get_cmdline_user_args()).has("--baseline")
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,0),"isolated member admitted without buying chips"):return false
	visit=load(VISIT_RESOURCE).new();root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER));visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","outdoor entrance on foot"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,12.)) and await leg(EYE_STOP) and await face(3),"aim actual F1 lift button"):return false
	await invoke_world()
	if not verify(await await_floor(3) and await from_lift_through_foyer() and await leg(Vector2(0.,11.9)),"actual east lift into public F3 foyer"):return false
	var room:Node3D=visit.set_piece
	var eye:Camera3D=visit.view
	var vp:SubViewport=visit.room
	var lamps:=room.find_children("*","Light3D",true,false)
	var shadows:=lamps.filter(func(l:Light3D)->bool:return l.shadow_enabled).size()
	print("K30_LIGHT_BUDGET ",lamps.size()," shadows=",shadows)
	verify(lamps.size()==18 and shadows==1,"F3 light budget: 18 sources including one shadow caster")
	var rings:=room.get_node_or_null("ArmillaryPrismFringe") as MeshInstance3D
	verify((rings==null)==old,"native reference/candidate art boundary")

	for loc:Vector2 in [Vector2(0.,11.9),Vector2(0.,6.4)]:
		if not verify(await leg(loc),"centre route in public walkable area"):return false
		var arrival:=loc.y>9.
		eye.look_at(Vector3(-1.4,1.35,-2.) if arrival else Vector3(0,2.30,-.7),Vector3.UP)
		await settle()
		print("K30_EYE ",loc," origin=",eye.global_position," forward=",-eye.global_basis.z," fov=",eye.fov)
		if not old and not verify(rings.mesh.get_surface_count()==1 and rings.cast_shadow==0 and rings.get_aabb().position.y>3.8,"one fixed opaque overhead prism surface"):return false
		if not old:
			if not await prism_visible(rings,eye,vp):return false
		var suffix:="arrival" if arrival else "promenade"
		await record_frame("k30_glass_"+suffix)
	if not verify(await leg(Vector2(0.,2.46)) and visit._target()=="table","wheel reached, accepted by shipping interaction"):return false
	eye.look_at(Vector3(0,1.,-.4),Vector3.UP)
	visit._capture(true)
	visit.handle_input(key_down(KEY_E))
	await settle()
	if not verify(visit.screen.is_open() and visit._table_target=="table","real wheel interface remains accessible"):return false
	await record_frame("k30_glass_wheel",true)
	visit.handle_input(key_down(KEY_ESCAPE))
	if not verify(not visit.screen.is_open() and await leg(Vector2(0.,5.5)) and await leg(Vector2(6.5,-1.25)) and visit._target()=="secondary","race reached from wheel via public aisle"):return false
	eye.look_at(Vector3(6.5,1.21,-3.1),Vector3.UP)
	visit._capture(true);visit.handle_input(key_down(KEY_E));await settle()
	if not verify(visit.screen.is_open() and visit._table_target=="secondary","real race interface remains accessible"):return false
	await record_frame("k30_glass_race",true)
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit.screen.is_open() and farm.coins==100500 and not farm.casino_chips and visit.screen._history.is_empty(),"walking and looking do not submit rounds")

func prism_visible(glass:MeshInstance3D, eye:Camera3D, vp:SubViewport) -> bool:
	var box:=glass.get_aabb()
	var bound:=Rect2(eye.unproject_position(glass.to_global(box.get_endpoint(0))),Vector2.ZERO)
	for i in range(1,8):bound=bound.expand(eye.unproject_position(glass.to_global(box.get_endpoint(i))))
	var roi:=Rect2i(bound.grow(2).intersection(Rect2(Vector2.ZERO,Vector2(vp.size))))
	if not verify(roi.has_area(),"fixture in player's field of view"):return false
	var initial:=paused;paused=true
	await RenderingServer.frame_post_draw
	var a:=vp.get_texture().get_image();glass.hide()
	await RenderingServer.frame_post_draw
	var b:=vp.get_texture().get_image();glass.show()
	await RenderingServer.frame_post_draw
	var c:=vp.get_texture().get_image();paused=initial
	var changed:=0
	for y in range(roi.position.y,roi.end.y):
		for x in range(roi.position.x,roi.end.x):
			var p:=a.get_pixel(x,y);var q:=b.get_pixel(x,y);var u:=c.get_pixel(x,y)
			var ab:=maxf(absf(p.r-q.r),maxf(absf(p.g-q.g),absf(p.b-q.b)))
			var ac:=maxf(absf(p.r-u.r),maxf(absf(p.g-u.g),absf(p.b-u.b)))
			if ab>.045 and ac<ab*.35:changed+=1
	# A ring is hollow. Filling it to meet a solid character-body percentage
	# would erase the negative space. Require an actual amount of screen area.
	print("K30_PRISM_VISIBLE ",changed,"/",roi.get_area()," viewport=",vp.size)
	return verify(float(changed)/float(vp.size.x*vp.size.y)>.001,"visible stable crystal pixels exceed 0.1 percent of the viewport")
