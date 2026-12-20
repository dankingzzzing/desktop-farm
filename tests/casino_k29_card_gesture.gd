extends "res://tests/casino_staff_lift.gd"
## Travel on the real visitor capsule to the 2F public table. An isolated wallet
## unlocks the lift; watching the card worker never places a wager.

func _initialize() -> void:
	print("CASINO_K29_FAN_PID ",OS.get_process_id())
	create_timer(100.).timeout.connect(func():quit(90))
	call_deferred("_run")

func test_tour() -> bool:
	farm.casino_membership_tier=2
	if not verify(farm.set_casino_wallet(9990,10),"isolated wallet meets 2F threshold"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","public exterior door"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,12.)) and await leg(EYE_STOP) and await face(2),"1F on foot to physical 2F key"):return false
	await invoke_world()
	if not verify(await await_floor(2) and await from_lift_through_foyer() and await leg(Vector2(0.,6.4)) and await leg(Vector2(0.,2.45)),"2F promenade to card table"):return false
	var staff:=visit.set_piece.get_node("CasinoStaff") as Node3D
	var actor:=staff.get_node("CrewCardDealer") as Node3D
	var motion:Node=actor.get_node("RoleMotion")
	var fan:=actor.get_node("WorkProp_card_dealer") as MeshInstance3D
	var grip:=actor.get_node("MotionRight/WorkGripSocket") as Node3D
	var desk:=visit.set_piece.get_node("CasinoLiveTable") as Node3D
	var public_view:=visit.view as Camera3D
	var planted:=actor.global_transform
	look_at_crown(actor)
	await settle()
	motion.set_process(false)
	motion._clock=.04*motion._period
	motion.advance_pose(0.)
	staff.call("_process",0.)
	var initial:=fan.basis
	var delta_pos:=fan.position-actor.to_local(grip.global_position)
	var near_front:=fan.global_basis.y.normalized().dot(fan.global_position.direction_to(public_view.global_position))
	if not await visible_pixels([fan],"2F decorative fan at rest",public_view,visit.room):return false
	await record_frame("k29_card_rest")
	motion.advance_pose(.36*motion._period)
	staff.call("_process",0.)
	var shown:=fan.basis
	var shown_front:=fan.global_basis.y.normalized().dot(fan.global_position.direction_to(public_view.global_position))
	print("K29_FAN_VIEW dot-rest=",near_front," dot-shown=",shown_front," angle=",rad_to_deg(initial.get_rotation_quaternion().angle_to(shown.get_rotation_quaternion())))
	# This flag is used only to capture the K28 checkout with the same test,
	# visitor route, view, and same normalized time in the old work cycle.
	if "--k28-baseline" in OS.get_cmdline_user_args():
		if not verify(initial.is_equal_approx(shown),"K28 worker moved but the card fan had no rotation"):return false
		await record_frame("k28_card_old_display")
		return verify(farm.coins==9990 and farm.casino_chips==10 and visit.screen._history.is_empty(),"baseline watch unchanged")
	if not verify(initial.get_rotation_quaternion().angle_to(shown.get_rotation_quaternion())>.65 and shown_front>near_front+.25,"idle fan actually turns its patterned face towards the player's eye"):return false
	if not verify(actor.global_transform.is_equal_approx(planted) and (fan.position-actor.to_local(grip.global_position)).is_equal_approx(delta_pos),"held fan stays on the same working hand"):return false
	if not await visible_pixels([fan],"2F decorative fan presented",public_view,visit.room):return false
	await record_frame("k29_card_present")
	motion.advance_pose(.03*motion._period)
	if not verify(fan.basis.is_equal_approx(shown),"presented face holds still, no perpetual wrist twitch"):return false
	motion.advance_pose(.53*motion._period)
	if not verify(initial.is_equal_approx(fan.basis),"period recovers to rest without restarting or drawing a card"):return false
	if not verify(visit._target()=="table","watcher still stands beside playable card table"):return false
	await invoke_world()
	if not verify(visit.screen.is_open() and visit._table_target=="table" and motion._cue_age>=0.,"real table entry cues the dealer"):return false
	motion.advance_pose(.74)
	staff.call("_process",0.)
	if not verify(fan.global_basis.y.normalized().dot(fan.global_position.direction_to(public_view.global_position))>.55 and not desk.get_meta("recorded_play",false),"greeting presents a patterned fan without starting a round"):return false
	if not verify(farm.coins==9990 and farm.casino_chips==10 and visit.screen._history.is_empty(),"no wallet, receipt, or result on watching"):return false
	# A presentation-only replay fixture, explicitly not a real wager. Native
	# table-entry checks above verify no round was started by the encounter.
	desk.set_meta("replay_progress",.31)
	desk.set_meta("recorded_play",true)
	motion.advance_pose(.15)
	if not verify(is_equal_approx(float(motion._attention),1.) and initial.is_equal_approx(fan.basis),"decorative display parks during matching recorded-table presentation"):return false
	desk.set_meta("recorded_play",false)
	desk.set_meta("replay_progress",1.)
	motion.advance_pose(.4)
	if not verify(is_zero_approx(float(motion._attention)),"no decorative attention after presentation ends"):return false
	motion.set_motion_enabled(false)
	if not verify(fan.basis.is_equal_approx(Basis.IDENTITY),"disabled staff motion restores exact original prop pose"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit.screen.is_open(),"Esc returns to the public aisle")
