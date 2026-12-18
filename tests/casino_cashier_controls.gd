extends "res://tests/casino_staff_lift.gd"
## Independent viewport/input test. Never advances a pose by hand or uses a real save.
func counter_control(id:String) -> Control:
	return visit.screen.find_child(id,true,false) as Control

func put_amount(input:String) -> void:
	var edit:=counter_control("CasinoCounterAmount") as LineEdit
	edit.grab_focus()
	edit.text=input
	edit.text_changed.emit(input)
	await settle()

func as_root_rect(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,c.size)

func real_drag(clerk:Node3D) -> bool:
	var cam:Camera3D=visit.view
	var panel:Control=visit.screen._card
	var inside:=as_root_rect(panel).get_center()
	var outside:=root.get_visible_rect().size*Vector2(.25,.49)
	if not verify(visit.screen.counter_pointer_available(outside) and not visit.screen.counter_pointer_available(inside),"panel and free room route pointer separately"):return false
	var pose:=cam.transform
	var body_pose:Transform3D=visit.body.transform
	var clerk_pose:=clerk.transform
	var held:=InputEventMouseButton.new()
	held.button_index=MOUSE_BUTTON_RIGHT;held.pressed=true
	held.position=inside;held.global_position=inside
	Input.parse_input_event(held);Input.flush_buffered_events()
	var move:=InputEventMouseMotion.new()
	move.position=inside;move.global_position=inside;move.screen_relative=Vector2(19.,4.)
	var over:bool=visit.handle_input(move)
	move.position=outside;move.global_position=outside
	var before_outside:=cam.transform
	var routed:bool=visit.handle_input(move)
	var released:=held.duplicate() as InputEventMouseButton
	released.pressed=false;Input.parse_input_event(released);Input.flush_buffered_events()
	return verify(not over and pose.is_equal_approx(before_outside) and routed and not cam.transform.is_equal_approx(before_outside)
		and body_pose.is_equal_approx(visit.body.transform) and clerk_pose.is_equal_approx(clerk.transform),"actual right-drag over dock leaves view alone; right-drag outside turns eyes only")

func test_tour() -> bool:
	var native:=DisplayServer.get_name()!="headless"
	if native and "--compact" in OS.get_cmdline_user_args():
		root.size=Vector2i(900,600);await settle()
	if not verify(farm.set_casino_wallet(12_000,0),"new isolated service account without membership"):return false
	visit=load(VISIT_RESOURCE).new();root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER));visit.set_physics_process(false)
	if not await leg(Vector2(0.,7.60)):return false
	await invoke_world()
	for dest:Vector2 in [Vector2(0.,6.4),Vector2(-4.8,4.45),Vector2(-8.74,2.86)]:
		if not await leg(dest):return false
	var clerk:=visit.set_piece.get_node("CasinoStaff/CrewCashier") as Node3D
	var motion:Node=clerk.get_node("RoleMotion")
	var ledger:=clerk.get_node("WorkProp_cashier") as MeshInstance3D
	var start:Transform3D=visit.view.transform
	var body_start:Transform3D=visit.body.transform
	await invoke_world();await settle()
	if not verify(visit.screen.is_open() and visit.screen.counter_is_open() and visit.screen._veil.color.a<.10 and motion._service_kind=="","opening does not impersonate a completed service"):return false
	var doc:=counter_control("CasinoCounterAmount") as LineEdit
	if not verify(doc!=null and doc.accessibility_name!="" and doc.focus_mode!=Control.FOCUS_NONE,"amount input can be located and focused without a pointer"):return false
	if native:
		var visible:=root.get_visible_rect()
		var panel:=as_root_rect(visit.screen._card)
		var eye:Vector2=visit.view.unproject_position(clerk.global_position+Vector3.UP*1.39)*visible.size/Vector2(visit.room.size)
		var book:Vector2=visit.view.unproject_position(ledger.to_global(ledger.get_aabb().get_center()))*visible.size/Vector2(visit.room.size)
		if not verify(panel.position.x>=visible.size.x*.53 and panel.size.x/visible.size.x<.46 and visible.encloses(panel)
			and visible.grow(-8.).has_point(eye) and visible.grow(-8.).has_point(book) and not panel.has_point(eye) and not panel.has_point(book),
			"actual wide/narrow dock clears face and ledger at first-person eye"):return false
		await record_frame("02_service_dock",true)
		if not await real_drag(clerk):return false
	for invalid in ["","0","-5","1.5","12xx"]:
		await put_amount(invalid)
		if not verify((counter_control("CasinoBuyChips") as Button).disabled and (counter_control("CasinoRedeemChips") as Button).disabled and motion._service_kind=="" and farm.coins==12_000 and farm.casino_chips==0,"invalid amount never initiates a handover: "+invalid):return false
	await put_amount("12")
	var submit:=counter_control("CasinoBuyChips") as Button
	if not verify(not submit.disabled and await mouse_on(submit),"real exchange button accepts a positive affordable quantity"):return false
	await settle()
	if not verify(motion._service_kind=="buy" and farm.coins==11_988 and farm.casino_chips==12 and farm.load_game(false) and farm.coins==11_988 and farm.casino_chips==12,"physical handover begins only after both balances persist"):return false
	var first:=ledger.global_transform
	var moved:=false
	var timer:=create_timer(.62)
	while timer.time_left>0.:
		await process_frame
		moved=moved or not ledger.global_transform.is_equal_approx(first)
	if not verify(moved and motion._service_kind=="buy" and motion._service_age>.4,"ledger moves with the genuine service clock instead of a staged test pose"):return false
	await record_frame("02_service_receipt",true)
	if not verify(visit.body.transform.is_equal_approx(body_start) and root.gui_get_focus_owner()==counter_control("CasinoCounterAmount"),"after repaint the same visitor stays at the desk and focus returns to editable amount"):return false
	await create_timer(2.0).timeout
	if not verify(motion._service_kind=="" and farm.casino_chips==12,"hand settles naturally; service presentation cannot duplicate the purchase"):return false
	visit.handle_input(key_down(KEY_ESCAPE));await settle()
	return verify(not visit.screen.is_open() and start.is_equal_approx(visit.view.transform) and body_start.is_equal_approx(visit.body.transform),"leaving the desk restores exact arrival view")
