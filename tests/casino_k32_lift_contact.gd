extends "res://tests/casino_staff_lift.gd"
## Reuses the production capsule route, real surface ray and empty save guard.
## Only the photographic sampling pauses a contact tween, never game state.

func contact_input() -> void:
	if DisplayServer.get_name()=="headless":
		var n:int=visit._looked_lift_floor()
		if n>0:visit._press_lift_button(n)
	else:
		visit._capture(true)
		visit.handle_input(key_down(KEY_E))

func cap_image(id:String) -> void:
	if not "--shots" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var frame:Image=visit.room.get_texture().get_image()
	var target:=OS.get_environment("FARM_QA_IMAGE_DIR")
	verify(not target.is_empty() and frame!=null and not frame.is_empty() and frame.save_png(target.path_join(id+".png"))==OK,"native same-camera "+id)

func test_tour() -> bool:
	farm.casino_membership_tier=2
	if not verify(farm.set_casino_wallet(9990,10),"isolated wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0.,7.6)) and visit._target()=="entrance","walks from actual parking to entrance"):return false
	visit._interact(visit._target())
	await physics_frame
	if not verify(await leg(Vector2(0.,12.)) and await leg(EYE_STOP) and visit._target()=="lift","walks from entrance to real control bank"):return false
	if not verify(visit.set_piece.has_node("CasinoLiveTable") and visit.set_piece.has_node("CasinoLiveSecondary"),"room built both real stations before acceptance"):return false
	var bank:Node3D=visit.set_piece.get_node("LiftControl")
	var cap:Node3D=bank.get_node("Keycap1")
	var hit:Area3D=bank.get_node("LiftButton1")
	var home:=hit.global_transform
	var geometry:MeshInstance3D=cap.get_child(0)
	var digits:Label3D=cap.get_child(1)
	var state:Label3D=cap.get_child(2)
	var g:=geometry.global_position
	var d:=digits.global_position
	var s:=state.global_position
	var reduce:=DisplayServer.accessibility_should_reduce_animation()==1
	if not verify(await face(1) and state.text=="本层","production aim targets current floor"):return false
	print("LIFT_CONTACT_UV ",visit.view.unproject_position(geometry.global_position)," reduced_motion=",reduce)
	await cap_image("lift-key-rest")
	contact_input()
	if not verify(visit.floor_index==1 and hit.global_transform.is_equal_approx(home) and visit._looked_lift_floor()==1,"input does not move current floor or pick volume"):return false
	if not reduce:
		var travel:=Vector3(0,0,-.008)
		if not verify((geometry.global_position-g).is_equal_approx(travel) and (digits.global_position-d).is_equal_approx(travel) and (state.global_position-s).is_equal_approx(travel),"cap, numeral and legend physically travel 8 mm together"):return false
		var first:Tween=bank._springs[1]
		first.pause()
		await cap_image("lift-key-pressed")
		contact_input()
		if not verify(not first.is_valid() and is_equal_approx(cap.position.z,-.008),"repeated current-floor press cannot accumulate travel"):return false
		await create_timer(.30).timeout
		if not verify(is_zero_approx(cap.position.z) and digits.global_position.is_equal_approx(d),"quiet spring returns fully"):return false
	else:
		if not verify(is_zero_approx(cap.position.z),"actual system reduced motion leaves cap stationary"):return false
	# Explicitly verify the opted-out alternative independent of the test host's OS.
	bank.press(1,false)
	bank.press(1,true)
	if not verify(is_zero_approx(cap.position.z) and not bank._springs[1].is_valid(),"switch to reduced motion clears active travel immediately"):return false
	if not verify(await face(3),"locked button acquired by the real eye ray"):return false
	contact_input()
	if not verify(visit.floor_index==1 and visit._pending_floor==0 and (reduce or bank.get_node("Keycap3").position.z<0.) and bank.get_node("Keycap3").get_child(2).text=="锁定","locked cap acknowledges input only, same access result"):return false
	if not verify(await face(2),"accessible second floor acquired by eye ray"):return false
	contact_input()
	if not verify(visit._pending_floor==2,"allowed press uses the original escort"):return false
	contact_input()
	if not verify(visit._pending_floor==2,"rapid repeat while escort is pending is ignored"):return false
	# Esc cancels the escort. A missing native mouse capture has different Escape
	# semantics headlessly, so test the actual Escape route on the graphics host.
	if DisplayServer.get_name()!="headless":
		visit.handle_input(key_down(KEY_ESCAPE))
		visit._advance_doorman(1.)
		if not verify(visit.floor_index==1 and visit._pending_floor==0,"native Escape cancels without a floor switch"):return false
		contact_input()
	if not verify(await await_floor(2),"authorized entry still completes in its original window"):return false
	if not verify(await leg(EYE_STOP) and await face(1),"down key on newly built room targets floor one"):return false
	contact_input()
	return verify(visit.floor_index==1 and visit._pending_floor==0 and farm.coins==9990 and farm.casino_chips==10,"down is instantaneous, with no animation barrier or wallet change")
