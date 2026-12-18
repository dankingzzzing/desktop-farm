extends "res://tests/casino_staff_lift.gd"
## Round 03. No presentation camera: enter via the Visitor capsule from the car.
## Replays use an empty synthetic slot. On native windows A/B/A proves the mesh
## is genuinely visible; projection alone cannot detect a cup buried in a rail.
const RULES:=preload("res://scripts/casino_economy.gd")

func _initialize() -> void:
	print("CASINO_DICE_ROUND03_PID ",OS.get_process_id())
	create_timer(115.).timeout.connect(func():quit(90))
	call_deferred("_run")

func clear_of_dock(position:Vector3,tag:String) -> bool:
	var view:=visit.view as Camera3D
	var pt:Vector2=view.unproject_position(position)*root.get_visible_rect().size/Vector2(visit.room.size)
	var dock:=visit.screen._card as Control
	var area:=dock.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,dock.size)
	print("DICE03_DOCK ",tag," screen=",pt," dock=",area," room=",visit.room.size)
	return verify(not view.is_position_behind(position) and root.get_visible_rect().grow(-4.).has_point(pt)
		and not area.grow(3.).has_point(pt),tag+" visible in the original first-person frame with the right dock open")

func test_tour() -> bool:
	root.size=Vector2i(900,600) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,800)
	if not verify(farm.set_casino_wallet(505,60),"isolated fictional wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","parked car to real lobby"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,6.40)) and await leg(Vector2(0.,2.50)) and visit._target()=="table","public walking route to 1F dice table"):return false
	var staff:Node=visit.set_piece.get_node("CasinoStaff")
	var dealer:=staff.get_node("CrewDiceDealer") as Node3D
	var task:Node=dealer.get_node("RoleMotion")
	var prop:=dealer.get_node("WorkProp_dice_dealer") as MeshInstance3D
	var wrist:=dealer.find_child("WorkGripSocket",true,false) as Node3D
	var eye:=dealer.find_child("MotionCrown",true,false) as Node3D
	var live:Node3D=visit.set_piece.get_node("CasinoLiveTable")
	var die_a:=live.get_node("Dice1/PolishedBody") as MeshInstance3D
	var die_b:=live.get_node("Dice2/PolishedBody") as MeshInstance3D
	var occupant:Transform3D=dealer.global_transform
	var eye_cam:=visit.view as Camera3D
	look_at_crown(dealer)
	await settle()
	if not await wardrobe_pixels(dealer,eye_cam,visit.room):return false
	if not await visible_pixels([prop],"turned cup on approach",eye_cam,visit.room):return false
	await record_frame("03_approach",true)
	var walking_eye:=eye_cam.transform
	var player:Transform3D=visit.body.transform
	await invoke_world()
	if not verify(visit.screen.is_open() and visit._table_target=="table" and not live.get_meta("recorded_play",false)
		and task._attention==0. and visit.screen._history.is_empty(),"E opens table and acknowledges without starting a roll or charging"):return false
	# This historical presentation review exercises the explicit keyboard
	# fallback. The new primary spatial input has a separate real-world test.
	if not verify(visit.handle_input(key_down(KEY_TAB)),"explicit keyboard fallback opened"):return false
	await settle()
	if not clear_of_dock(eye.to_global(Vector3(.0,.16,.30)),"dealer eyes") or not clear_of_dock(prop.to_global(prop.get_aabb().get_center()),"cup"):return false
	if not await visible_pixels([prop],"working cup with dock",eye_cam,visit.room):return false
	if not await wardrobe_pixels(dealer,eye_cam,visit.room):return false
	await record_frame("03_ready",true)
	var on_disk:=FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))
	var pending:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"intercept only test slot atomic write"):return false
	var packet:={"wager":5,"choice":RULES.floor_rules(1).choices[0]}
	visit._rng.seed=6503
	var prior_rng:int=visit._rng.state
	visit.screen.action.emit("bet",packet)
	visit._sync_world_frame()
	task.advance_pose(.1)
	var rejected:bool=farm.casino_chips==60 and visit.screen._history.is_empty() and visit._rng.state==prior_rng and task._attention==0. and FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))==on_disk
	if not verify(DirAccess.remove_absolute(pending)==OK and rejected,"rejected save prompts neither an acted roll nor a payout"):return false
	var reference:=RandomNumberGenerator.new()
	reference.seed=6503
	var expected:Dictionary=RULES.settle(1,505,60,5,packet.choice,reference)
	var tableau:Control=visit.screen._tableau
	staff._process(0.)
	var wrist_offset:=prop.position-dealer.to_local(wrist.global_position)
	var ready_pose:=prop.basis
	visit.screen.action.emit("bet",packet)
	if not verify(tableau.busy and visit.screen._history.size()==1 and visit.screen._record.values==expected.values and farm.casino_chips==int(expected.chips) and FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))!=on_disk,"recorded round and exact new wallet before the gesture"):return false
	visit.screen.action.emit("bet",packet)
	if not verify(visit.screen._history.size()==1 and visit._rng.state==reference.state,"input during roll does not settle again"):return false
	# Advance the real tableau's clock only, then freeze that actual frame.
	# Identical pose sampling makes native wide/narrow captures comparable.
	tableau.set_process(false)
	task.set_process(false)
	visit.set_process(false)
	for i in 8:
		tableau._process(.016)
		visit._sync_world_frame()
		task.advance_pose(.016)
		staff._process(0.)
	var dev:=ready_pose.get_rotation_quaternion().angle_to(prop.quaternion)
	print("DICE_WRIST_DIAG attention=",task._attention," recorded=",live.get_meta("recorded_play",false)," planted=",dealer.global_transform.is_equal_approx(occupant)," offset=",prop.position-dealer.to_local(wrist.global_position)," expected=",wrist_offset," tool=",prop.position," hand=",dealer.to_local(wrist.global_position))
	if not verify(task._attention>.5 and dev>.20 and live.get_meta("recorded_play",false) and dealer.global_transform.is_equal_approx(occupant)
		and (prop.position-dealer.to_local(wrist.global_position)).distance_to(wrist_offset)<.002,"committed wrist turns a planted, attached cup (%.2f deg)"%rad_to_deg(dev)):return false
	for item in [die_a,die_b]:
		if not clear_of_dock(item.global_position,str(item.get_parent().name)):return false
	await record_frame("03_tip",true)
	visit.screen._set_direct_results(true)
	visit._sync_world_frame()
	task.advance_pose(.55)
	staff._process(0.)
	if not verify(not tableau.busy and task._attention==0. and farm.casino_chips==int(expected.chips) and visit.screen._history.size()==1 and visit.screen._table_result.text.contains(str(expected.outcome)),"fast finish yields the same receipt and does not repeat the wrist display"):return false
	for item:MeshInstance3D in [die_a,die_b]:
		if not clear_of_dock(item.global_position,str(item.get_parent().name)+" settled") or not await visible_pixels([item],str(item.get_parent().name)+" upper face",eye_cam,visit.room):return false
	await record_frame("03_result",true)
	visit.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not verify(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and visit.screen._history.size()==1,"focus loss releases input without changing receipt"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit.screen.is_open() and eye_cam.transform.is_equal_approx(walking_eye)
		and visit.body.transform.is_equal_approx(player) and farm.casino_chips==int(expected.chips),"Esc restores first-person eye and body; no extra debit")
